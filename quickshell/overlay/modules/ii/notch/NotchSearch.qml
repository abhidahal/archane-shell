pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.overview

// archane: the launcher search inside the notch (dynamic island mode).
// Same search as end4-pC's overview (LauncherSearch, SearchBar, SearchItem),
// laid out to fill the notch: the bar on top, results below. The notch grows
// with the results (implicitHeight). Alt+Space, the launcher button and the
// clipboard / emoji / symbol / shell-command shortcuts all open it here.
Item {
    id: root
    signal closeRequested()

    readonly property int typingDebounceInterval: 200
    readonly property int typingResultLimit: 15
    property string searchingText: LauncherSearch.query
    readonly property bool showResults: searchingText !== ""

    implicitHeight: column.implicitHeight

    function focusFirstItem() { appResults.currentIndex = 0; }
    function focusSearchInput() { searchBar.forceFocus(); }

    Component.onCompleted: {
        searchBar.searchInput.Layout.fillWidth = true;
        const prefix = GlobalStates.notchSearchPrefix;
        searchBar.searchInput.text = prefix;
        LauncherSearch.query = prefix;
        searchBar.searchInput.cursorPosition = prefix.length;
        root.focusSearchInput();
    }
    Component.onDestruction: LauncherSearch.query = ""

    // A new prefixed shortcut while already open (e.g. Super+V, then Super+.)
    Connections {
        target: GlobalStates
        function onNotchSearchPrefixChanged() {
            searchBar.searchInput.text = GlobalStates.notchSearchPrefix;
            LauncherSearch.query = GlobalStates.notchSearchPrefix;
            root.focusSearchInput();
        }
    }

    Keys.onEscapePressed: root.closeRequested()
    // Typing while a result has focus goes back to the search field
    Keys.onPressed: event => {
        if (searchBar.searchInput.activeFocus) return;
        if (event.key === Qt.Key_Backspace) {
            root.focusSearchInput();
            const t = searchBar.searchInput.text;
            searchBar.searchInput.text = t.slice(0, -1);
            event.accepted = true;
        } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 0x20
                   && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Return && event.key !== Qt.Key_Delete) {
            root.focusSearchInput();
            searchBar.searchInput.text += event.text;
            searchBar.searchInput.cursorPosition = searchBar.searchInput.text.length;
            root.focusFirstItem();
            event.accepted = true;
        }
    }

    ColumnLayout {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        spacing: 0

        SearchBar {
            id: searchBar
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 2
            searchingText: root.searchingText // the field writes LauncherSearch.query itself
            Keys.onEscapePressed: root.closeRequested()
        }

        Rectangle {
            visible: root.showResults
            Layout.fillWidth: true
            Layout.topMargin: 6
            implicitHeight: 1
            color: Appearance.colors.colOutlineVariant
        }

        ListView { // named like the overview's, SearchBar's Enter handler uses it
            id: appResults
            visible: root.showResults
            Layout.fillWidth: true
            implicitHeight: visible ? Math.min(520, contentHeight + topMargin + bottomMargin) : 0
            clip: true
            topMargin: 8
            bottomMargin: 4
            spacing: 2
            KeyNavigation.up: searchBar
            highlightMoveDuration: 100
            onFocusChanged: if (focus) appResults.currentIndex = 1

            TouchpadScrollArea { flickable: appResults }

            Connections {
                target: root
                function onSearchingTextChanged() {
                    if (appResults.count > 0) appResults.currentIndex = 0;
                }
            }
            Timer {
                id: debounceTimer
                interval: root.typingDebounceInterval
                onTriggered: resultModel.values = LauncherSearch.results ?? []
            }
            Connections {
                target: LauncherSearch
                function onResultsChanged() {
                    resultModel.values = LauncherSearch.results.slice(0, root.typingResultLimit);
                    root.focusFirstItem();
                    debounceTimer.restart();
                }
            }

            model: ScriptModel {
                id: resultModel
                objectProp: "key"
            }

            delegate: SearchItem {
                id: searchItem
                required property var modelData
                anchors.left: parent?.left
                anchors.right: parent?.right
                entry: modelData
                query: StringUtils.cleanOnePrefix(root.searchingText, [Config.options.search.prefix.action, Config.options.search.prefix.app, Config.options.search.prefix.clipboard, Config.options.search.prefix.emojis, Config.options.search.prefix.symbols, Config.options.search.prefix.math, Config.options.search.prefix.shellCommand, Config.options.search.prefix.webSearch])

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Tab) {
                        if (LauncherSearch.results.length === 0) return;
                        const tabbedText = searchItem.modelData.name;
                        LauncherSearch.query = tabbedText;
                        searchBar.searchInput.text = tabbedText;
                        event.accepted = true;
                        root.focusSearchInput();
                    }
                }
            }
        }
    }
}
