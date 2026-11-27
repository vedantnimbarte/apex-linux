import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "logic.js" as Logic

// Spotlight (Cmd+Space): apps, calculator, system actions, files in ~, web search.
PanelWindow {
    id: spot

    visible: false
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apex-spotlight"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive   // surface only exists while visible

    property string query: ""
    property var files: []
    property int current: 0

    readonly property bool live: Apps.byId("apex-install") !== null
    readonly property var actions: [
        { title: "Lock Screen", icon: "system-lock-screen", run: () => Session.lock() },
        { title: "Sleep", icon: "system-suspend", run: () => Session.sleep() },
        { title: "Restart", icon: "system-reboot", run: () => Session.ask("restart") },
        { title: "Shut Down", icon: "system-shutdown", run: () => Session.ask("shutdown") },
        { title: "Log Out", icon: "system-log-out", run: () => Session.ask("logout") },
        { title: "Mission Control", icon: "preferences-system-windows", run: () => mission() },
        { title: "Tile This Desktop", icon: "view-grid", run: () => Hypr.lua("apex.toggle_tiling()") },
        { title: "Software Update", icon: "system-software-update", run: () => Quickshell.execDetached(["kitty", "--title", "Software Update", "apex-update"]) },
        { title: "Install Steam", icon: "steam", run: () => Quickshell.execDetached(["kitty", "--title", "Install Steam", "apex-install-steam"]) },
        { title: "About This Computer", icon: "help-about", run: () => About.show() },
    ]
    signal mission()

    function toggle() {
        if (visible) { visible = false; return }
        query = ""
        input.text = ""
        current = 0
        visible = true
    }
    // Focus the field once the surface exists (doing it in toggle() is too early).
    onVisibleChanged: if (visible) Qt.callLater(() => input.forceActiveFocus())

    // Results: [{ title, subtitle, icon, kind, run }]
    readonly property var results: {
        const q = query.trim().toLowerCase()
        if (!q) return []
        const out = []
        const value = Logic.calc(query)
        if (value !== null)
            out.push({ title: "= " + value, subtitle: query.trim() + "   (Enter copies)", icon: "accessories-calculator", kind: "Calculator",
                       run: () => Quickshell.clipboardText = String(value) })

        const apps = Apps.all
            .map(e => ({ e, s: Math.max(Logic.score(q, e.name), Logic.score(q, e.genericName) * 0.8, Logic.score(q, String(e.keywords ?? "")) * 0.6) }))
            .filter(x => x.s > 0)
            .sort((a, b) => b.s - a.s)
            .slice(0, 7)
        for (const a of apps)
            out.push({ title: a.e.name, subtitle: a.e.genericName || a.e.comment, icon: a.e.icon, kind: "Application", run: () => Apps.launch(a.e) })

        for (const a of actions.filter(a => Logic.score(q, a.title) > 0).slice(0, 3))
            out.push({ title: a.title, subtitle: "", icon: a.icon, kind: "System", run: a.run })

        for (const f of files)
            out.push({ title: f.split("/").pop(), subtitle: f.replace(Quickshell.env("HOME"), "~"), icon: "text-x-generic", kind: "File",
                       run: () => Quickshell.execDetached(["xdg-open", f]) })

        out.push({ title: "Search the web for “" + query.trim() + "”", subtitle: "", icon: "web-browser", kind: "Web",
                   run: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(query.trim())]) })
        return out
    }

    function run(i) {
        const r = results[i]
        if (!r) return
        visible = false
        r.run()
    }

    IpcHandler {
        target: "spotlight"
        function toggle(): void { spot.toggle() }
    }

    // File search in ~ (fd), debounced, newest query wins.
    Timer {
        id: debounce
        interval: 150
        onTriggered: {
            finder.running = false
            if (spot.query.trim().length >= 2) finder.running = true
        }
    }
    Process {
        id: finder
        command: ["fdfind", "--ignore-case", "--max-results", "6", "--max-depth", "5", "--type", "f", "--", spot.query.trim(), Quickshell.env("HOME")]
        stdout: StdioCollector { onStreamFinished: spot.files = text.split("\n").filter(Boolean) }
    }

    // Click outside closes.
    MouseArea { anchors.fill: parent; onClicked: spot.visible = false }

    Rectangle {
        id: box
        x: (parent.width - width) / 2
        y: parent.height * 0.2
        width: 680
        height: search.height + (spot.results.length ? list.height + 8 : 0)
        radius: 14
        color: Theme.panel
        border.color: Theme.stroke
        MouseArea { anchors.fill: parent }    // swallow clicks inside

        Item {
            id: search
            width: parent.width
            height: 54
            SymIcon {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 22
                source: Quickshell.iconPath("system-search-symbolic", "edit-find")
                opacity: 0.6
            }
            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 52; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                color: Theme.text
                selectionColor: Theme.accent
                font { family: Theme.font; pixelSize: 22 }
                clip: true
                onTextChanged: { spot.query = text; spot.current = 0; spot.files = []; debounce.restart() }
                Keys.onEscapePressed: spot.visible = false
                Keys.onReturnPressed: spot.run(spot.current)
                Keys.onEnterPressed: spot.run(spot.current)
                Keys.onUpPressed: spot.current = Math.max(0, spot.current - 1)
                Keys.onDownPressed: spot.current = Math.min(spot.results.length - 1, spot.current + 1)
                Keys.onTabPressed: spot.current = (spot.current + 1) % Math.max(1, spot.results.length)
                Text {
                    visible: !input.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Spotlight Search"
                    color: Theme.textDim
                    font: input.font
                }
            }
        }

        Rectangle {
            visible: spot.results.length > 0
            anchors.top: search.bottom
            width: parent.width; height: 1
            color: Theme.stroke
        }

        ListView {
            id: list
            anchors { top: search.bottom; topMargin: 4; left: parent.left; right: parent.right; margins: 6 }
            height: Math.min(contentHeight, 420)
            interactive: contentHeight > height
            clip: true
            model: spot.results
            currentIndex: spot.current
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width
                height: 40
                radius: 8
                color: index === spot.current ? Theme.accent : (rowMouse.containsMouse ? Theme.hover : "transparent")
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                    spacing: 10
                    IconImage {
                        implicitSize: 26
                        source: Quickshell.iconPath(modelData.icon || "", "application-x-executable")
                    }
                    Text {
                        text: modelData.title
                        color: Theme.text
                        elide: Text.ElideRight
                        Layout.maximumWidth: 380
                        font { family: Theme.font; pixelSize: 14 }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.subtitle || ""
                        color: Theme.textDim
                        elide: Text.ElideMiddle
                        font { family: Theme.font; pixelSize: 12 }
                    }
                    Text {
                        text: modelData.kind
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: 11 }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: spot.run(index)
                }
            }
        }
    }
}
