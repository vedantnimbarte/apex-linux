import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "logic.js" as Logic

// Spotlight (Cmd+Space): apps, calculator, system actions, installs, files in ~, web search, Ask AI.
// Ask mode (Cmd+Shift+Space, Cmd+Shift+6, or a query starting with "?"): ask Claude or a local model,
// optionally about the selected text or a screenshot.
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
    property var meaning: []           // documents found by meaning (apex-index), when that's set up
    property bool hasIndex: false
    property int current: 0

    property string mode: "search"      // search | ask
    property string context: ""         // selected text attached to the question
    property string image: ""           // screenshot attached to the question
    property var catalog: []
    property var installed: ({})
    property var themes: []             // apex-theme list --json
    readonly property string currentTheme: Theme.chosenTheme

    readonly property bool answering: Ai.busy || Ai.answer !== "" || Ai.error !== ""
    readonly property var textTasks: [
        ["explain", "Explain", "help-about"], ["rewrite", "Rewrite", "document-edit"],
        ["fix", "Fix Spelling and Grammar", "tools-check-spelling"], ["summarize", "Summarize", "view-list-text"],
        ["translate", "Translate to English", "preferences-desktop-locale"]]
    readonly property var imageTasks: [
        ["describe", "Describe This", "image-x-generic"], ["ocr", "Copy the Text", "edit-copy"],
        ["debug", "Explain This Error", "dialog-warning"]]

    readonly property bool live: Apps.byId("apex-install") !== null
    readonly property var actions: [
        { title: "Lock Screen", icon: "system-lock-screen", run: () => Session.lock() },
        { title: "Sleep", icon: "system-suspend", run: () => Session.sleep() },
        { title: "Restart", icon: "system-reboot", run: () => Session.ask("restart") },
        { title: "Shut Down", icon: "system-shutdown", run: () => Session.ask("shutdown") },
        { title: "Log Out", icon: "system-log-out", run: () => Session.ask("logout") },
        { title: "Mission Control", icon: "preferences-system-windows", run: () => mission() },
        { title: "Tile This Desktop", icon: "view-grid", run: () => Hypr.lua("apex.toggle_tiling()") },
        { title: "Next Wallpaper", icon: "preferences-desktop-wallpaper", run: () => Quickshell.execDetached(["apex-theme", "wallpaper", "next"]) },
        { title: "Software Update", icon: "system-software-update", run: () => Quickshell.execDetached(["apex-terminal", "--title", "Software Update", "--", "apex-update"]) },
        { title: "Ask AI", icon: "starred", keep: true, run: () => spot.open("ask") },
        { title: "New Agent Session", icon: "utilities-terminal", run: () => Quickshell.execDetached(["apex-agent", "--here"]) },
        { title: "Undo Last Agent Session", icon: "edit-undo", run: () => Quickshell.execDetached(["apex-terminal", "--hold", "--title", "Undo Agent Session", "--", "apex-agent", "undo"]) },
        { title: "API Keys", icon: "dialog-password", run: () => Quickshell.execDetached(["apex-terminal", "--title", "API Keys", "--", "apex-agent", "keys"]) },
        { title: "AI Doctor", icon: "utilities-system-monitor", run: () => Quickshell.execDetached(["apex-terminal", "--hold", "--title", "AI Doctor", "--", "apex-doctor"]) },
        { title: "About This Computer", icon: "help-about", run: () => About.show() },
        { title: "App Store", icon: "system-software-install", run: () => Quickshell.execDetached(["apex-store"]) },
        { title: "Screenshot and Recording", icon: "camera-photo", run: () => Hypr.sh(Theme.ipc + "capture toggle") },
    ]
    // System Settings pages, found by name or by a few words people search for.
    readonly property var settingsPages: [
        ["wifi", "Wi-Fi", "network internet wireless", "network-wireless"], ["bluetooth", "Bluetooth", "headphones mouse pair", "bluetooth"],
        ["phone", "Phone", "android iphone kde connect airdrop localsend", "phone"], ["appearance", "Appearance", "theme themes dark light mode wallpaper background colors", "preferences-desktop-theme"],
        ["desktop", "Desktop & Dock", "hot corners windows tiling", "user-desktop"], ["displays", "Displays", "monitor resolution scale night shift", "video-display"],
        ["sound", "Sound", "volume speakers microphone output input", "audio-volume-high"], ["focus", "Focus", "do not disturb notifications", "notifications-disabled"],
        ["keyboard", "Keyboard", "shortcuts layout repeat command key", "input-keyboard"], ["trackpad", "Trackpad & Mouse", "scroll tap pointer speed", "input-touchpad"],
        ["password", "Fingerprint & Password", "touch id login", "dialog-password"], ["printers", "Printers & Scanners", "print scan", "printer"],
        ["ai", "AI Settings", "claude ollama agents model api keys dictation", "starred"], ["backup", "Time Machine", "backup restore external disk", "document-open-recent"],
        ["snapshots", "Snapshots", "restore rollback system", "drive-harddisk"], ["update", "Software Update", "upgrade atomic", "system-software-update"],
    ]
    signal mission()

    function open(m) {
        Ai.stop()
        Ai.answer = ""; Ai.error = ""; Ai.source = ""
        mode = m
        context = ""; image = ""
        query = ""; input.text = ""
        current = 0
        visible = true
        if (m === "search") { installedProc.running = true; indexProbe.running = true; themeProc.running = true }
    }
    function close() { visible = false; Ai.stop() }
    function toggle() { if (visible) close(); else open("search") }
    function askSelection() { primary.running = true }   // opens Ask with the selected text attached
    function askImage(path) { open("ask"); image = path }
    function askNow(task) { Ai.ask(query.trim().replace(/^\?\s*/, ""), context, image, task || ""); current = 0 }

    // Focus the field once the surface exists (doing it in toggle() is too early).
    onVisibleChanged: if (visible) Qt.callLater(() => input.forceActiveFocus())

    function installRows(q) {
        const name = q.replace(/^(install|get)\s+/, "")
        if (name.length < 2) return []
        return catalog
            .map(i => ({ i, s: Math.max(Logic.score(name, i.name), Logic.score(name, i.id) * 0.9) * (q !== name ? 1.2 : 0.7) }))
            .filter(x => x.s > 0)
            .sort((a, b) => b.s - a.s)
            .slice(0, 3)
            .map(x => installed[x.i.id]
                ? { title: x.i.name, subtitle: "Installed · " + x.i.detail, icon: x.i.icon, kind: "Installed", run: () => {} }
                : { title: "Install " + x.i.name, subtitle: x.i.detail, icon: x.i.icon, kind: "Install",
                    run: () => Quickshell.execDetached(["apex-get", "install", x.i.id]) })
    }

    // Results: [{ title, subtitle, icon, kind, run, keep }]
    readonly property var results: {
        const q = query.trim().toLowerCase()
        if (mode === "ask") {
            if (answering) return []
            const out = []
            if (q) out.push({ title: "Ask “" + query.trim() + "”", subtitle: "", icon: "starred", kind: "AI", keep: true, run: () => askNow("") })
            for (const t of (image ? imageTasks : context ? textTasks : []))
                out.push({ title: t[1], subtitle: q ? "with your note" : "", icon: t[2], kind: "AI", keep: true, run: () => askNow(t[0]) })
            return out
        }
        if (!q) return []
        if (q.startsWith("?"))
            return [{ title: "Ask “" + query.trim().slice(1).trim() + "”", subtitle: "", icon: "starred", kind: "AI", keep: true,
                      run: () => { mode = "ask"; askNow("") } }]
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
            out.push({ title: a.title, subtitle: "", icon: a.icon, kind: "System", run: a.run, keep: a.keep })

        // Themes: "theme" lists them all (⌃⇧⌘Space opens Spotlight with it), or match one by name.
        const tq = q.replace(/^themes?\b\s*/, "")
        for (const t of (themes.concat([{ id: "auto", name: "Auto" }]))
                 .filter(t => tq !== q ? (!tq || Logic.score(tq, t.name) > 0) : q.length >= 3 && Logic.score(q, t.name) > 0)
                 .slice(0, tq !== q ? 12 : 2))
            out.push({ title: t.name + (t.id === currentTheme ? "  ✓" : ""), subtitle: t.id === "auto" ? "Apex Light by day, Apex Dark at night" : "",
                       icon: "preferences-desktop-theme", kind: "Theme", run: () => Quickshell.execDetached(["apex-theme", "set", t.id]) })

        for (const p of settingsPages.filter(p => Logic.score(q, p[1]) > 0 || (q.length >= 3 && p[2].split(" ").some(w => w.startsWith(q)))).slice(0, 2))
            out.push({ title: p[1], subtitle: "System Settings", icon: p[3], kind: "Settings", run: () => Quickshell.execDetached(["apex-settings", p[0]]) })

        for (const r of installRows(q)) out.push(r)

        for (const f of files)
            out.push({ title: f.split("/").pop(), subtitle: f.replace(Quickshell.env("HOME"), "~"), icon: "text-x-generic", kind: "File",
                       run: () => Quickshell.execDetached(["xdg-open", f]) })
        for (const d of meaning.filter(d => !files.includes(d.path)))
            out.push({ title: d.path.split("/").pop(), subtitle: d.snippet, icon: "x-office-document", kind: "Document",
                       run: () => Quickshell.execDetached(["xdg-open", d.path]) })

        out.push({ title: "Ask AI “" + query.trim() + "”", subtitle: "", icon: "starred", kind: "AI", keep: true,
                   run: () => { mode = "ask"; askNow("") } })
        out.push({ title: "Search the web for “" + query.trim() + "”", subtitle: "", icon: "web-browser", kind: "Web",
                   run: () => Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(query.trim())]) })
        return out
    }

    function run(i) {
        const r = results[i]
        if (!r) {
            if (mode === "ask" && !answering && (query.trim() || context || image)) askNow("")
            return
        }
        if (!r.keep) visible = false
        r.run()
    }

    function copyAnswer() { Quickshell.clipboardText = Ai.answer; close() }
    function replaceSelection() {
        Quickshell.clipboardText = Ai.answer
        close()
        paste.restart()
    }
    Timer { id: paste; interval: 200; onTriggered: Hypr.cmd("V") }   // Cmd+V into the app that had the selection

    IpcHandler {
        target: "spotlight"
        function toggle(): void { spot.toggle() }
        function ask(): void { spot.askSelection() }
        function askImage(path: string): void { spot.askImage(path) }
        // Voice commands: a question (asked right away), or a search.
        function askText(q: string): void { spot.open("ask"); input.text = q; spot.askNow("") }
        function search(q: string): void { spot.open("search"); input.text = q }
    }

    Process {
        id: primary
        command: ["wl-paste", "--primary", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                spot.open("ask")
                spot.context = text.length > 20000 ? text.slice(0, 20000) : text
            }
        }
    }
    Process {
        id: installedProc
        command: ["apex-get", "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const items = JSON.parse(text)
                    spot.catalog = items
                    const m = {}
                    for (const i of items) m[i.id] = i.installed
                    spot.installed = m
                } catch (e) {}
            }
        }
    }

    Process {
        id: themeProc
        command: ["apex-theme", "list", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { spot.themes = JSON.parse(text) } catch (e) {} } }
    }

    // Search by meaning: a slower, smarter search once the query looks like a description.
    Process {
        id: indexProbe
        command: ["test", "-f", Quickshell.env("HOME") + "/.local/share/apex/index.npy"]
        onExited: code => spot.hasIndex = code === 0
    }
    Timer {
        id: meaningDebounce
        interval: 450
        onTriggered: {
            meaningProc.running = false
            const q = spot.query.trim()
            if (spot.hasIndex && spot.mode === "search" && q.length >= 8 && q.includes(" ") && !q.startsWith("?")) meaningProc.running = true
        }
    }
    Process {
        id: meaningProc
        command: ["apex-index", "search", spot.query.trim(), "--json", "-n", "4"]
        stdout: StdioCollector { onStreamFinished: { try { spot.meaning = JSON.parse(text).filter(d => d.score > 0.3) } catch (e) { spot.meaning = [] } } }
    }

    // File search in ~ (fd), debounced, newest query wins.
    Timer {
        id: debounce
        interval: 150
        onTriggered: {
            finder.running = false
            if (spot.mode === "search" && spot.query.trim().length >= 2 && !spot.query.trim().startsWith("?")) finder.running = true
        }
    }
    Process {
        id: finder
        command: ["fdfind", "--ignore-case", "--max-results", "6", "--max-depth", "5", "--type", "f", "--", spot.query.trim(), Quickshell.env("HOME")]
        stdout: StdioCollector { onStreamFinished: spot.files = text.split("\n").filter(Boolean) }
    }

    // Click outside closes.
    MouseArea { anchors.fill: parent; onClicked: spot.close() }

    Rectangle {
        id: box
        x: (parent.width - width) / 2
        y: parent.height * 0.2
        width: 680
        height: search.height + attach.height + (spot.results.length ? list.height + 8 : 0) + (spot.answering ? answerView.height + 12 : 0)
        radius: Theme.r(14)
        color: Theme.panel
        border.color: Theme.stroke
        GlassEdge {}
        MouseArea { anchors.fill: parent }    // swallow clicks inside

        Item {
            id: search
            width: parent.width
            height: 54
            SymIcon {
                x: 18
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 22
                source: Quickshell.iconPath(spot.mode === "ask" ? "starred-symbolic" : "system-search-symbolic", "edit-find")
                opacity: spot.mode === "ask" ? 0.9 : 0.6
            }
            TextInput {
                id: input
                anchors { left: parent.left; leftMargin: 52; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                color: Theme.text
                selectionColor: Theme.accent
                font { family: Theme.font; pixelSize: 22 }
                clip: true
                onTextChanged: { spot.query = text; spot.current = 0; spot.files = []; spot.meaning = []; debounce.restart(); meaningDebounce.restart() }
                Keys.onEscapePressed: spot.close()
                Keys.onReturnPressed: e => spot.answering && !Ai.busy && Ai.answer ? spot.copyAnswer() : spot.run(spot.current)
                Keys.onEnterPressed: e => spot.answering && !Ai.busy && Ai.answer ? spot.copyAnswer() : spot.run(spot.current)
                Keys.onUpPressed: spot.current = Math.max(0, spot.current - 1)
                Keys.onDownPressed: spot.current = Math.min(spot.results.length - 1, spot.current + 1)
                Keys.onTabPressed: spot.current = (spot.current + 1) % Math.max(1, spot.results.length)
                Keys.onPressed: e => {
                    // Backspace in an empty field removes the attachment.
                    if (e.key === Qt.Key_Backspace && !input.text && (spot.context || spot.image)) { spot.context = ""; spot.image = ""; e.accepted = true }
                }
                Text {
                    visible: !input.text
                    anchors.verticalCenter: parent.verticalCenter
                    text: spot.mode === "ask" ? (spot.context || spot.image ? "Ask about this, or pick an action" : "Ask anything") : "Spotlight Search"
                    color: Theme.textDim
                    font: input.font
                }
            }
        }

        // Attached selection or screenshot.
        Item {
            id: attach
            anchors.top: search.bottom
            width: parent.width
            height: spot.context || spot.image ? 40 : 0
            visible: height > 0
            Rectangle {
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                width: Math.min(chipRow.implicitWidth + 20, parent.width - 28)
                height: 30
                radius: Theme.r(8)
                color: Theme.tile
                RowLayout {
                    id: chipRow
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8
                    Image {
                        visible: spot.image !== ""
                        source: spot.image ? "file://" + spot.image : ""
                        sourceSize: Qt.size(40, 22)
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: 40
                        fillMode: Image.PreserveAspectFit
                    }
                    Text {
                        Layout.maximumWidth: 560
                        text: spot.image ? "Screenshot" : "“" + spot.context.replace(/\s+/g, " ").slice(0, 90) + (spot.context.length > 90 ? "…" : "") + "”"
                        elide: Text.ElideRight
                        color: Theme.textDim
                        font { family: Theme.font; pixelSize: 12 }
                    }
                }
            }
        }

        Rectangle {
            visible: spot.results.length > 0 || spot.answering
            anchors.top: attach.bottom
            width: parent.width; height: 1
            color: Theme.stroke
        }

        ListView {
            id: list
            visible: spot.results.length > 0
            anchors { top: attach.bottom; topMargin: 4; left: parent.left; right: parent.right; margins: 6 }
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
                radius: Theme.r(8)
                color: index === spot.current ? Theme.accent : (rowMouse.containsMouse ? Theme.hover : "transparent")
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 12 }
                    spacing: 10
                    Item {      // apps on an Apex tile; actions, files and settings as plain icons
                        implicitWidth: 28; implicitHeight: 28
                        AppTile {
                            visible: modelData.kind === "Application"
                            size: 28
                            source: visible ? Quickshell.iconPath(modelData.icon || "", "application-x-executable") : ""
                        }
                        IconImage {
                            visible: modelData.kind !== "Application"
                            anchors.centerIn: parent
                            implicitSize: 26
                            source: visible ? Quickshell.iconPath(modelData.icon || "", "application-x-executable") : ""
                        }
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

        // The answer, streamed in.
        ColumnLayout {
            id: answerView
            visible: spot.answering
            anchors { top: attach.bottom; topMargin: 12; left: parent.left; right: parent.right; leftMargin: 20; rightMargin: 20 }
            height: implicitHeight + 16
            spacing: 10

            Text {
                text: Ai.busy && !Ai.answer ? "Thinking…" : Ai.source
                color: Theme.textDim
                font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
            }
            Flickable {
                Layout.fillWidth: true
                implicitHeight: Math.min(answerText.implicitHeight, 380)
                contentHeight: answerText.implicitHeight
                clip: true
                visible: Ai.answer !== ""
                onContentHeightChanged: if (Ai.busy) contentY = Math.max(0, contentHeight - height)
                TextEdit {
                    id: answerText
                    width: parent.width
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.MarkdownText
                    text: Ai.answer
                    color: Theme.text
                    selectionColor: Theme.accent
                    font { family: Theme.font; pixelSize: 14 }
                }
            }
            Text {
                visible: Ai.error !== ""
                Layout.fillWidth: true
                text: Ai.error
                wrapMode: Text.Wrap
                color: Theme.red
                font { family: Theme.font; pixelSize: 13 }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                PushButton { visible: Ai.needsSetup; text: "API Keys"; onClicked: { spot.close(); Quickshell.execDetached(["apex-terminal", "--title", "API Keys", "--", "apex-agent", "keys"]) } }
                PushButton { visible: Ai.needsSetup; text: "Install Local AI"; onClicked: { spot.close(); Quickshell.execDetached(["apex-get", "install", "ollama"]) } }
                PushButton { visible: Ai.busy; text: "Stop"; onClicked: Ai.stop() }
                Item { Layout.fillWidth: true }
                PushButton { visible: !Ai.busy && Ai.answer !== "" && spot.context !== ""; text: "Replace Selection"; onClicked: spot.replaceSelection() }
                PushButton { visible: !Ai.busy && Ai.answer !== ""; text: "Copy"; primary: true; onClicked: spot.copyAnswer() }
            }
        }
    }
}
