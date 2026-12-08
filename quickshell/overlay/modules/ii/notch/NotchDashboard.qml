pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.settings
import qs.modules.ii.sidebarLeft

// archane: the notch's expanded content. Built from end4-pC's dashboard-settings
// pieces (DashboardGroupRail, DashboardCard pages, DashboardHomePage,
// DashboardMediaPage) so it follows pC's design and picks up its updates.
//
// Pages animate like pC's dashboard: pageExitRequested() springs the current
// cards out, then the new page's cards spring in with a stagger.
Item {
    id: root

    signal pageExitRequested()

    readonly property real speed: Math.max(0.5, Config.options.settings.animationSpeed ?? 1)
    readonly property int staggerMs: 45 / speed
    readonly property string requestedTab: GlobalStates.notchTab
    property string shownTab: requestedTab

    readonly property bool mediaVisible: shownTab === "media" && mediaState.displayedArtFilePath !== ""
    readonly property var mediaColors: mediaVisible ? mediaState.blendedColors : Appearance.colors

    function mix(a, b) { return ColorUtils.mix(a, b, 0.5); }
    readonly property var tabs: {
        const c = Appearance.colors;
        return [
            { id: "home", count: 0, name: Translation.tr("Home"), icon: "space_dashboard",
              container: c.colPrimaryContainer, onContainer: c.colOnPrimaryContainer, accent: c.colPrimary, onAccent: c.colOnPrimary },
            { id: "media", count: 0, name: Translation.tr("Media"), icon: "music_note",
              container: c.colSecondaryContainer, onContainer: c.colOnSecondaryContainer, accent: c.colSecondary, onAccent: c.colOnSecondary },
            { id: "quick", count: 0, name: Translation.tr("Quick"), icon: "tune",
              container: c.colTertiaryContainer, onContainer: c.colOnTertiaryContainer, accent: c.colTertiary, onAccent: c.colOnTertiary },
            { id: "tools", count: 0, name: Translation.tr("Tools"), icon: "handyman",
              container: mix(c.colPrimaryContainer, c.colTertiaryContainer), onContainer: mix(c.colOnPrimaryContainer, c.colOnTertiaryContainer),
              accent: mix(c.colPrimary, c.colTertiary), onAccent: mix(c.colOnPrimary, c.colOnTertiary) },
            { id: "notes", name: Translation.tr("Notes"), icon: "sticky_note_2", count: Notes.list.length,
              container: mix(c.colPrimaryContainer, c.colSecondaryContainer), onContainer: mix(c.colOnPrimaryContainer, c.colOnSecondaryContainer),
              accent: mix(c.colPrimary, c.colSecondary), onAccent: mix(c.colOnPrimary, c.colOnSecondary) },
            { id: "ai", count: 0, name: Translation.tr("AI"), icon: "neurology",
              container: mix(c.colSecondaryContainer, c.colTertiaryContainer), onContainer: mix(c.colOnSecondaryContainer, c.colOnTertiaryContainer),
              accent: mix(c.colSecondary, c.colTertiary), onAccent: mix(c.colOnSecondary, c.colOnTertiary) },
            // GitHub PR reviews: only when enabled (Settings > Services > PR reviews)
            { id: "reviews", count: root.reviewsEnabled ? DevReviews.counts.needsReview : 0, name: Translation.tr("PRs"), icon: "rate_review",
              container: c.colTertiaryContainer, onContainer: c.colOnTertiaryContainer, accent: c.colTertiary, onAccent: c.colOnTertiary },
        ].filter(t => t.id !== "reviews" || root.reviewsEnabled)
         .sort((a, b) => root.tabOrder.indexOf(a.id) - root.tabOrder.indexOf(b.id));
    }
    // Rail order
    readonly property var tabOrder: ["home", "ai", "quick", "tools", "notes", "media", "reviews"]
    readonly property bool reviewsEnabled: Config.options.dev?.reviews?.enable ?? false
    // Disabling reviews while on that tab: go home
    onReviewsEnabledChanged: if (!reviewsEnabled && GlobalStates.notchTab === "reviews") GlobalStates.notchTab = "home"

    onRequestedTabChanged: {
        if (requestedTab === shownTab) return;
        root.pageExitRequested();
        switchTimer.restart();
    }

    Timer {
        id: switchTimer
        interval: (260 / root.speed) + 6 * (root.staggerMs - 4)
        onTriggered: root.shownTab = root.requestedTab
    }

    focus: true
    Keys.onEscapePressed: GlobalStates.notchOpen = false

    DashboardMediaState {
        id: mediaState
    }

    // Album-art backdrop for the media page, exactly like pC's dashboard.
    Image {
        id: artSource
        anchors.fill: parent
        source: mediaState.displayedArtFilePath
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(800, 800)
        visible: false
    }
    FastBlur {
        id: art
        anchors.fill: parent
        source: artSource
        radius: 64
        opacity: root.mediaVisible ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        anchors.fill: parent
        color: mediaState.blendedColors.colLayer0
        opacity: root.mediaVisible ? 0.6 : 0
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 14

        // Wrapped like pC's dashboard (anchored, not laid out): a ColumnLayout can't
        // be stretched past its children's sizes, which squashed the tiles together.
        Item {
            Layout.fillHeight: true
            Layout.preferredWidth: 72
            DashboardGroupRail {
                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                groups: root.tabs
                current: root.requestedTab
                onPicked: id => GlobalStates.notchTab = id
            }
        }

        Loader {
            id: page
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: {
                switch (root.shownTab) {
                case "media": return mediaPage;
                case "quick": return quickPage;
                case "tools": return toolsPage;
                case "notes": return notesPage;
                case "ai": return aiPage;
                case "reviews": return reviewsPage;
                default: return homePage;
                }
            }
        }
    }

    // Detail panels (Wi-Fi, mixers, power profile, layout, …) over the page area,
    // whichever tab opened them.
    NotchDetailHost {
        anchors {
            fill: parent
            leftMargin: 14 + 72 + 14
            topMargin: 14
            rightMargin: 14
            bottomMargin: 14
        }
        z: 10
    }

    Component {
        id: homePage
        // pC's dashboard home, with Docker / Keep awake / layout / power as
        // icons at the end of its header line
        DashboardHomePage {
            pager: root
            staggerMs: root.staggerMs
            headerTrailing: Component { NotchHeaderToggles {} }
        }
    }
    Component {
        id: mediaPage
        // pC's media page + full audio output / input mixers beside it
        RowLayout {
            spacing: 12
            DashboardMediaPage {
                Layout.fillWidth: true
                Layout.fillHeight: true
                media: mediaState
                colors: root.mediaColors
                pager: root
                blurSource: art
                staggerMs: root.staggerMs
            }
            ColumnLayout {
                Layout.fillHeight: true
                Layout.preferredWidth: 340
                Layout.maximumWidth: 340
                spacing: 12
                NotchMixerCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    isSink: true
                    pager: root
                    staggerMs: root.staggerMs
                    animIndex: 3
                    travelX: 300
                }
                NotchMixerCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    isSink: false
                    pager: root
                    staggerMs: root.staggerMs
                    animIndex: 4
                    travelX: 300
                }
            }
        }
    }
    Component {
        id: quickPage
        NotchQuickSettingsPage {
            pager: root
            staggerMs: root.staggerMs
        }
    }
    Component {
        id: toolsPage
        NotchToolsPage {
            pager: root
            staggerMs: root.staggerMs
        }
    }
    Component {
        id: notesPage
        NotchNotesPage {
            pager: root
            staggerMs: root.staggerMs
        }
    }
    Component {
        id: reviewsPage
        // The PR-review queue from the old cheatsheet (DevReviews + gh)
        DashboardCard {
            pager: root
            staggerMs: root.staggerMs
            travelY: 40
            clip: true
            ReviewsView {
                anchors.fill: parent
                anchors.margins: 8
            }
        }
    }

    Component {
        id: aiPage
        DashboardCard {
            pager: root
            staggerMs: root.staggerMs
            travelY: 40
            clip: true
            AiChat {
                anchors.fill: parent
                anchors.margins: 6
            }
        }
    }
}
