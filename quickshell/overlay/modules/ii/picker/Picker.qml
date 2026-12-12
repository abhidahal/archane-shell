// Controller for pick.sh requests. The UI is the center notch's "picker" mode
// (modules/ii/notch/NotchPicker.qml).
// Scripts send a JSON request over IPC and wait for the chosen value on a FIFO.

import qs
import qs.services
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    property string prompt: "> "
    property string fifoPath: ""
    property var items: []
    property var filteredIndices: []
    property string query: ""
    property int currentIndex: 0
    property bool acked: false
    property string _pendingRequestPath: ""

    Component.onCompleted: GlobalStates.pickerController = root
    Component.onDestruction: {
        if (GlobalStates.pickerController === root)
            GlobalStates.pickerController = null
    }
    onQueryChanged: root._rebuildFiltered()

    function _fuzzyMatch(needle, hay) {
        if (needle.length === 0) return true;
        const n = needle.toLowerCase();
        const h = hay.toLowerCase();
        let hi = 0;
        for (let ni = 0; ni < n.length; ni++) {
            const ch = n[ni];
            while (hi < h.length && h[hi] !== ch) hi++;
            if (hi >= h.length) return false;
            hi++;
        }
        return true;
    }

    function _rebuildFiltered() {
        const out = [];
        for (let i = 0; i < root.items.length; i++) {
            if (root._fuzzyMatch(root.query, root.items[i].label)) out.push(i);
        }
        root.filteredIndices = out;
        if (root.currentIndex >= out.length) root.currentIndex = Math.max(0, out.length - 1);
        if (root.currentIndex < 0) root.currentIndex = 0;
    }

    function _writeAndClose(value) {
        if (root.acked || !root.fifoPath) {
            GlobalStates.pickerOpen = false;
            return;
        }
        root.acked = true;
        Quickshell.execDetached(["sh", "-c", `printf '%s\n' "$1" > "$2"`, "sh", value, root.fifoPath]);
        GlobalStates.pickerOpen = false;
    }

    function confirm() {
        if (root.filteredIndices.length === 0) return;
        const item = root.items[root.filteredIndices[root.currentIndex]];
        if (item) root._writeAndClose(item.value ?? item.label);
    }
    function cancel() { root._writeAndClose(""); }

    FileView {
        id: reqView
        path: root._pendingRequestPath
        blockLoading: true
        onLoaded: {
            try {
                const req = JSON.parse(reqView.text());
                if (GlobalStates.pickerOpen && !root.acked)
                    root.cancel();
                root.prompt = req.prompt ?? "> ";
                root.fifoPath = req.fifo ?? "";
                root.items = (req.items || []).map(it =>
                    typeof it === "string" ? { label: it, value: it } : it);
                root.acked = false;
                root.currentIndex = 0;
                root.query = "";
                root._rebuildFiltered();
                GlobalStates.notchOpen = false; // the picker takes over the center notch
                GlobalStates.searchOpen = false;
                GlobalStates.notchSearchOpen = false;
                GlobalStates.overviewOpen = false;
                GlobalStates.pickerOpen = true;
                console.log("[Picker] opened with", root.items.length, "items, fifo=", root.fifoPath);
            } catch (e) {
                console.log("[Picker] failed to parse request:", e);
                root.cancel();
            }
        }
        onLoadFailed: error => {
            console.log("[Picker] request load failed for path", root._pendingRequestPath, "error=", error);
            root.cancel();
        }
    }

    IpcHandler {
        target: "picker"
        // Returns "unavailable" when there's no notch to show it in (dynamic island
        // off); pick.sh then falls back to fuzzel instead of waiting forever.
        function open(requestPath: string): string {
            if (!GlobalStates.notchEnabled) return "unavailable";
            root._pendingRequestPath = "";
            root._pendingRequestPath = requestPath;
            return "ok";
        }
        function close(): void { root.cancel() }
    }
}
