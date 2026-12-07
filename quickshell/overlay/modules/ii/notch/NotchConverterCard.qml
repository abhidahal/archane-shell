pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// archane: the converter from the old sidebar (URL, Base64, Hex, UUID, Time),
// extended with everyday dev tools, as an end4-pC dashboard card.
// Converts live as you type; Copy puts the result on the clipboard, and
// "Use as input" chains conversions.
DashboardCard {
    id: card

    property string mode: "base64"
    property bool reverse: false // decode / minify / … for two-way modes
    property string output: ""
    property string asyncOutput: "" // hash / password results from processes

    readonly property var modes: [
        { id: "base64", name: "Base64", icon: "lock", fwd: Translation.tr("Encode"), rev: Translation.tr("Decode") },
        { id: "url", name: "URL", icon: "link", fwd: Translation.tr("Encode"), rev: Translation.tr("Decode") },
        { id: "hex", name: "Hex", icon: "tag", fwd: Translation.tr("Encode"), rev: Translation.tr("Decode") },
        { id: "json", name: "JSON", icon: "data_object", fwd: Translation.tr("Format"), rev: Translation.tr("Minify") },
        { id: "jwt", name: "JWT", icon: "key", hint: Translation.tr("Paste a token to decode it") },
        { id: "hash", name: Translation.tr("Hash"), icon: "fingerprint", hint: Translation.tr("MD5, SHA-1 and SHA-256 of the input") },
        { id: "case", name: Translation.tr("Case"), icon: "match_case", hint: Translation.tr("Words in any case → every case") },
        { id: "base", name: Translation.tr("Number"), icon: "calculate", hint: Translation.tr("Decimal, 0x hex, 0b binary or 0o octal") },
        { id: "color", name: Translation.tr("Color"), icon: "palette", hint: Translation.tr("#hex, rgb(…) or hsl(…)") },
        { id: "time", name: Translation.tr("Time"), icon: "schedule", hint: Translation.tr("Unix seconds/ms or a date; empty = now") },
        { id: "uuid", name: "UUID", icon: "badge", generator: true },
        { id: "password", name: Translation.tr("Password"), icon: "password", generator: true },
        { id: "count", name: Translation.tr("Count"), icon: "format_list_numbered", hint: Translation.tr("Characters, words, lines, bytes") },
    ]
    readonly property var current: modes.find(m => m.id === mode) ?? modes[0]
    readonly property bool twoWay: current.fwd !== undefined
    readonly property bool isAsync: mode === "hash" || mode === "password"
    readonly property string shownOutput: isAsync ? asyncOutput : output

    // ── Converters ──────────────────────────────────────────────────────
    // Base64 over byte strings (Qt's string overloads for this are deprecated)
    readonly property string b64chars: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    function btoaBytes(b) {
        let out = "";
        for (let i = 0; i < b.length; i += 3) {
            const n = (b.charCodeAt(i) << 16) | ((b.charCodeAt(i + 1) || 0) << 8) | (b.charCodeAt(i + 2) || 0);
            out += b64chars[(n >> 18) & 63] + b64chars[(n >> 12) & 63]
                + (i + 1 < b.length ? b64chars[(n >> 6) & 63] : "=") + (i + 2 < b.length ? b64chars[n & 63] : "=");
        }
        return out;
    }
    function atobBytes(s) {
        const clean = s.replace(/[\s=]/g, "");
        if (/[^A-Za-z0-9+/]/.test(clean)) throw new Error(Translation.tr("not valid Base64"));
        let out = "", bits = 0, acc = 0;
        for (const c of clean) {
            acc = ((acc << 6) | b64chars.indexOf(c)) & 0xffffff;
            bits += 6;
            if (bits >= 8) { bits -= 8; out += String.fromCharCode((acc >> bits) & 255); }
        }
        return out;
    }
    function utf8Bytes(s) { return unescape(encodeURIComponent(s)); }
    function fromUtf8Bytes(b) { return decodeURIComponent(escape(b)); }
    function b64urlDecode(s) {
        let t = s.replace(/-/g, "+").replace(/_/g, "/");
        while (t.length % 4) t += "=";
        return fromUtf8Bytes(atobBytes(t));
    }
    function words(s) {
        return s.replace(/([a-z0-9])([A-Z])/g, "$1 $2").replace(/[_\-.\/]+/g, " ")
            .trim().split(/\s+/).filter(w => w.length > 0).map(w => w.toLowerCase());
    }
    function cap(w) { return w.charAt(0).toUpperCase() + w.slice(1); }
    function parseColor(s) {
        const t = s.trim().toLowerCase();
        let m = t.match(/^#?([0-9a-f]{3}|[0-9a-f]{6})$/);
        if (m) {
            let h = m[1];
            if (h.length === 3) h = h.split("").map(c => c + c).join("");
            return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
        }
        m = t.match(/^rgba?\(\s*(\d+)[\s,]+(\d+)[\s,]+(\d+)/);
        if (m) return [+m[1], +m[2], +m[3]].map(v => Math.max(0, Math.min(255, v)));
        m = t.match(/^hsla?\(\s*([\d.]+)[\s,]+([\d.]+)%?[\s,]+([\d.]+)%?/);
        if (m) {
            const h = (+m[1] % 360) / 360, sat = +m[2] / 100, l = +m[3] / 100;
            const f = n => { const k = (n + h * 12) % 12; const a = sat * Math.min(l, 1 - l);
                return Math.round(255 * (l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)))); };
            return [f(0), f(8), f(4)];
        }
        return null;
    }
    function toHsl(r, g, b) {
        r /= 255; g /= 255; b /= 255;
        const max = Math.max(r, g, b), min = Math.min(r, g, b), l = (max + min) / 2;
        let h = 0, s = 0;
        if (max !== min) {
            const d = max - min;
            s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
            h = max === r ? (g - b) / d + (g < b ? 6 : 0) : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
            h /= 6;
        }
        return [Math.round(h * 360), Math.round(s * 100), Math.round(l * 100)];
    }
    function uuid() {
        return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, c => {
            const r = Math.random() * 16 | 0;
            return (c === "x" ? r : (r & 0x3 | 0x8)).toString(16);
        });
    }

    function convert(input) {
        const s = input ?? "";
        try {
            switch (card.mode) {
            case "base64": return card.reverse ? fromUtf8Bytes(atobBytes(s.trim())) : btoaBytes(utf8Bytes(s));
            case "url": return card.reverse ? decodeURIComponent(s) : encodeURIComponent(s);
            case "hex":
                if (!card.reverse)
                    return utf8Bytes(s).split("").map(c => c.charCodeAt(0).toString(16).padStart(2, "0")).join("");
                {
                    const clean = s.replace(/\s+/g, "").replace(/^0x/i, "");
                    if (clean.length % 2 !== 0 || /[^0-9a-f]/i.test(clean)) return Translation.tr("Not valid hex");
                    let b = "";
                    for (let i = 0; i < clean.length; i += 2) b += String.fromCharCode(parseInt(clean.substr(i, 2), 16));
                    return fromUtf8Bytes(b);
                }
            case "json":
                if (s.trim() === "") return "";
                return JSON.stringify(JSON.parse(s), null, card.reverse ? 0 : 2);
            case "jwt": {
                const parts = s.trim().split(".");
                if (parts.length < 2) return s.trim() === "" ? "" : Translation.tr("Not a JWT");
                const header = JSON.parse(b64urlDecode(parts[0]));
                const payload = JSON.parse(b64urlDecode(parts[1]));
                let out = `// header\n${JSON.stringify(header, null, 2)}\n\n// payload\n${JSON.stringify(payload, null, 2)}`;
                if (payload.exp) out += `\n\n// expires ${new Date(payload.exp * 1000).toLocaleString()}${payload.exp * 1000 < Date.now() ? "  (EXPIRED)" : ""}`;
                return out;
            }
            case "case": {
                const w = words(s);
                if (w.length === 0) return "";
                return [
                    `camelCase    ${w[0] + w.slice(1).map(cap).join("")}`,
                    `PascalCase   ${w.map(cap).join("")}`,
                    `snake_case   ${w.join("_")}`,
                    `kebab-case   ${w.join("-")}`,
                    `CONSTANT     ${w.join("_").toUpperCase()}`,
                    `Title Case   ${w.map(cap).join(" ")}`,
                    `lower        ${w.join(" ")}`,
                    `UPPER        ${w.join(" ").toUpperCase()}`,
                ].join("\n");
            }
            case "base": {
                const t = s.trim().toLowerCase().replace(/[_\s]/g, "");
                if (t === "") return "";
                let n;
                if (/^-?0x[0-9a-f]+$/.test(t)) n = parseInt(t.replace("0x", ""), 16) * (t.startsWith("-") ? -1 : 1);
                else if (/^-?0b[01]+$/.test(t)) n = parseInt(t.replace("0b", ""), 2) * (t.startsWith("-") ? -1 : 1);
                else if (/^-?0o[0-7]+$/.test(t)) n = parseInt(t.replace("0o", ""), 8) * (t.startsWith("-") ? -1 : 1);
                else if (/^-?\d+$/.test(t)) n = parseInt(t, 10);
                else return Translation.tr("Not a number");
                if (!Number.isSafeInteger(n)) return Translation.tr("Too large (max 2^53)");
                const sign = n < 0 ? "-" : "", m = Math.abs(n);
                return `dec  ${n}\nhex  ${sign}0x${m.toString(16)}\nbin  ${sign}0b${m.toString(2)}\noct  ${sign}0o${m.toString(8)}`;
            }
            case "color": {
                const c = parseColor(s);
                if (!c) return s.trim() === "" ? "" : Translation.tr("Unrecognized color");
                const [h, sat, l] = toHsl(c[0], c[1], c[2]);
                return `#${c.map(v => v.toString(16).padStart(2, "0")).join("")}\nrgb(${c.join(", ")})\nhsl(${h}, ${sat}%, ${l}%)`;
            }
            case "time": {
                const t = s.trim();
                if (t === "") return `unix  ${Math.floor(Date.now() / 1000)}\nms    ${Date.now()}\niso   ${new Date().toISOString()}`;
                if (/^-?\d+$/.test(t)) {
                    const n = parseInt(t, 10), d = new Date(n < 1e11 ? n * 1000 : n);
                    return `iso    ${d.toISOString()}\nlocal  ${d.toLocaleString()}`;
                }
                const d = new Date(t);
                if (isNaN(d.getTime())) return Translation.tr("Unrecognized time");
                return `unix  ${Math.floor(d.getTime() / 1000)}\nms    ${d.getTime()}\niso   ${d.toISOString()}`;
            }
            case "uuid": return card.output; // generated by generate()
            case "count": {
                const lines = s === "" ? 0 : s.split("\n").length;
                return `characters  ${[...s].length}\nwords       ${s.trim() === "" ? 0 : s.trim().split(/\s+/).length}\nlines       ${lines}\nbytes       ${utf8Bytes(s).length}`;
            }
            }
        } catch (e) {
            return Translation.tr("Can't convert: %1").arg(e.message ?? e);
        }
        return "";
    }

    function recompute() {
        if (card.mode === "hash") { hashProc.run(input.text); return; }
        if (card.mode === "password") return;
        card.output = card.convert(input.text);
    }
    function generate() {
        if (card.mode === "uuid") card.output = Array.from({ length: 5 }, () => card.uuid()).join("\n");
        else if (card.mode === "password") passwordProc.running = true;
    }

    onModeChanged: { card.reverse = false; card.asyncOutput = ""; if (current.generator) generate(); else recompute(); }
    onReverseChanged: recompute()
    Component.onCompleted: recompute()

    Process {
        id: hashProc
        property string pending: ""
        function run(text) {
            if (text === "") { card.asyncOutput = ""; return; }
            pending = text;
            if (!running) { environment = { "ARCHANE_HASH_INPUT": text }; running = true; }
        }
        command: ["bash", "-c", 'printf %s "$ARCHANE_HASH_INPUT" | md5sum | cut -d" " -f1; printf %s "$ARCHANE_HASH_INPUT" | sha1sum | cut -d" " -f1; printf %s "$ARCHANE_HASH_INPUT" | sha256sum | cut -d" " -f1']
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                card.asyncOutput = `md5     ${l[0] ?? ""}\nsha1    ${l[1] ?? ""}\nsha256  ${l[2] ?? ""}`;
            }
        }
        onExited: if (pending !== environment["ARCHANE_HASH_INPUT"]) run(pending)
    }
    Process {
        id: passwordProc
        // cryptographically random, from the kernel
        command: ["bash", "-c", "for i in 1 2 3 4 5; do LC_ALL=C tr -dc 'A-Za-z0-9!@#%^&*_+=-' </dev/urandom | head -c 24; echo; done"]
        stdout: StdioCollector { onStreamFinished: card.asyncOutput = text.trim() }
    }

    // ── UI ──────────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            MaterialShapeWrappedMaterialSymbol {
                shape: MaterialShape.Shape.Cookie6Sided
                text: "swap_horiz"
                iconSize: 20
                fill: 1
                padding: 8
                color: Appearance.colors.colPrimary
                colSymbol: Appearance.colors.colOnPrimary
            }
            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Converter")
                font.pixelSize: Appearance.font.pixelSize.larger
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer1
            }
        }

        // Mode pills
        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: card.modes
                delegate: RippleButton {
                    id: pill
                    required property var modelData
                    implicitHeight: 30
                    implicitWidth: pillRow.implicitWidth + 20
                    buttonRadius: 15
                    toggled: card.mode === modelData.id
                    colBackground: Appearance.colors.colLayer2
                    colBackgroundHover: Appearance.colors.colLayer2Hover
                    colBackgroundToggled: Appearance.colors.colPrimary
                    colBackgroundToggledHover: Appearance.colors.colPrimaryHover
                    onClicked: card.mode = modelData.id
                    contentItem: RowLayout {
                        id: pillRow
                        spacing: 4
                        MaterialSymbol {
                            Layout.leftMargin: 10
                            text: pill.modelData.icon
                            iconSize: 15
                            color: pill.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                        }
                        StyledText {
                            Layout.rightMargin: 10
                            text: pill.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: pill.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                        }
                    }
                }
            }
        }

        // Input (hidden for generators)
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 70
            visible: !card.current.generator
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            ScrollView {
                anchors.fill: parent
                anchors.margins: 6
                StyledTextArea {
                    id: input
                    wrapMode: TextEdit.Wrap
                    background: null
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.small
                    placeholderText: card.current.hint ?? Translation.tr("Type or paste text…")
                    onTextChanged: card.recompute()
                }
            }
        }

        // Direction / generate / actions
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: card.twoWay ? [false, true] : []
                delegate: RippleButton {
                    required property bool modelData
                    implicitHeight: 30
                    implicitWidth: dirText.implicitWidth + 24
                    buttonRadius: 15
                    toggled: card.reverse === modelData
                    colBackground: Appearance.colors.colLayer2
                    colBackgroundToggled: Appearance.colors.colSecondaryContainer
                    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                    onClicked: card.reverse = modelData
                    contentItem: StyledText {
                        id: dirText
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData ? card.current.rev : card.current.fwd
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnLayer2
                    }
                }
            }
            DialogButton {
                visible: card.current.generator ?? false
                buttonText: Translation.tr("Generate")
                onClicked: card.generate()
            }
            Item { Layout.fillWidth: true }
            DialogButton {
                visible: !card.current.generator && card.shownOutput !== ""
                buttonText: Translation.tr("Use as input")
                onClicked: input.text = card.shownOutput
            }
            DialogButton {
                enabled: card.shownOutput !== ""
                buttonText: Translation.tr("Copy")
                onClicked: Quickshell.clipboardText = card.mode === "uuid" || card.mode === "password"
                    ? card.shownOutput.split("\n")[0] : card.shownOutput
            }
        }

        // Output
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 70
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            RowLayout {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 8
                Rectangle {
                    readonly property var rgb: card.mode === "color" ? card.parseColor(input.text) : null
                    visible: rgb !== null
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    Layout.alignment: Qt.AlignTop
                    radius: Appearance.rounding.small
                    color: rgb ? Qt.rgba(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1) : "transparent"
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    TextArea {
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.WrapAnywhere
                        background: null
                        text: card.shownOutput
                        font.family: Appearance.font.family.monospace
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnLayer2
                        selectionColor: Appearance.colors.colSecondaryContainer
                        selectedTextColor: Appearance.colors.colOnSecondaryContainer
                        placeholderText: Translation.tr("Result")
                        placeholderTextColor: Appearance.colors.colSubtext
                    }
                }
            }
        }
    }
}
