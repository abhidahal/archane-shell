#!/usr/bin/env python3
import argparse
import base64
import hashlib
import json
import secrets
import string
import threading
import urllib.parse
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer


def base64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).decode("ascii").rstrip("=")


def build_pkce_pair() -> tuple[str, str]:
    alphabet = string.ascii_letters + string.digits + "-._~"
    verifier = "".join(secrets.choice(alphabet) for _ in range(96))
    challenge = base64url(hashlib.sha256(verifier.encode("ascii")).digest())
    return verifier, challenge


class OAuthCallbackHandler(BaseHTTPRequestHandler):
    code = None
    error = None
    done_event = threading.Event()

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        params = urllib.parse.parse_qs(parsed.query)
        OAuthCallbackHandler.code = params.get("code", [None])[0]
        OAuthCallbackHandler.error = params.get("error", [None])[0]

        body = "Authentication complete. You can close this tab and return to Quickshell."
        if OAuthCallbackHandler.error:
            body = f"Authentication failed: {OAuthCallbackHandler.error}. You can close this tab."

        encoded = body.encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

        OAuthCallbackHandler.done_event.set()

    def log_message(self, format, *args):
        return


def post_form(url: str, data: dict) -> dict:
    body = urllib.parse.urlencode(data).encode("utf-8")
    request = urllib.request.Request(url, data=body, method="POST")
    request.add_header("Content-Type", "application/x-www-form-urlencoded")

    with urllib.request.urlopen(request, timeout=30) as response:
        payload = response.read().decode("utf-8")
        return json.loads(payload)


def fail(message: str):
    print(json.dumps({"ok": False, "error": message}))


def main():
    parser = argparse.ArgumentParser(description="Google OAuth desktop auth helper")
    parser.add_argument("--client-id", required=True)
    parser.add_argument("--client-secret", default="")
    parser.add_argument("--port", type=int, default=53682)
    parser.add_argument("--timeout", type=int, default=180)
    parser.add_argument(
        "--scopes",
        default="https://www.googleapis.com/auth/calendar",
        help="Space-delimited OAuth scopes",
    )
    args = parser.parse_args()

    verifier, challenge = build_pkce_pair()
    redirect_uri = f"http://127.0.0.1:{args.port}"

    OAuthCallbackHandler.code = None
    OAuthCallbackHandler.error = None
    OAuthCallbackHandler.done_event.clear()

    try:
        server = HTTPServer(("127.0.0.1", args.port), OAuthCallbackHandler)
    except OSError as error:
        fail(f"Could not start local callback server on port {args.port}: {error}")
        raise SystemExit(1)

    auth_params = {
        "client_id": args.client_id,
        "redirect_uri": redirect_uri,
        "response_type": "code",
        "scope": args.scopes,
        "code_challenge": challenge,
        "code_challenge_method": "S256",
        "access_type": "offline",
        "prompt": "consent",
        "include_granted_scopes": "true",
    }
    auth_url = "https://accounts.google.com/o/oauth2/v2/auth?" + urllib.parse.urlencode(auth_params)

    opened = webbrowser.open(auth_url)
    if not opened:
        print(json.dumps({"ok": False, "error": "Could not open browser automatically", "auth_url": auth_url}))
        server.server_close()
        raise SystemExit(1)

    server.timeout = 1
    for _ in range(args.timeout):
        server.handle_request()
        if OAuthCallbackHandler.done_event.is_set():
            break

    server.server_close()

    if OAuthCallbackHandler.error:
        fail(f"OAuth error: {OAuthCallbackHandler.error}")
        raise SystemExit(1)

    if not OAuthCallbackHandler.code:
        fail("Timed out waiting for OAuth callback")
        raise SystemExit(1)

    token_request_data = {
        "client_id": args.client_id,
        "code": OAuthCallbackHandler.code,
        "code_verifier": verifier,
        "grant_type": "authorization_code",
        "redirect_uri": redirect_uri,
    }
    if args.client_secret:
        token_request_data["client_secret"] = args.client_secret

    try:
        token_response = post_form("https://oauth2.googleapis.com/token", token_request_data)
    except Exception as error:
        fail(f"Token exchange failed: {error}")
        raise SystemExit(1)

    if "access_token" not in token_response:
        fail(f"Token response did not include access token: {token_response}")
        raise SystemExit(1)

    print(json.dumps({"ok": True, **token_response}))


if __name__ == "__main__":
    main()
