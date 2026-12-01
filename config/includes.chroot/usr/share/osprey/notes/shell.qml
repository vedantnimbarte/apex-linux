//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
//@ pragma AppId osprey-notes
// Notes: plain Markdown files in ~/Notes, so Files, Search, editors and backups see them too. A note's first
// line is its title. Saves as you type; Delete moves a note to the Trash. One window; quits when it closes.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import "ui"

ShellRoot {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/Notes"
    property var notes: []              // [{file, mtime, title, snippet}], newest first
    property var found: null            // files whose text matches the search, or null when not searching
    property string current: ""         // the open note's file name
    property bool dirty: false
    property bool loading: false        // the editor's text is being set, not typed
    property bool started: false        // the first listing is in
    readonly property var shown: found === null ? notes : notes.filter(n => found.includes(n.file))

    function title(text) { return (text.split("\n").find(l => l.trim()) ?? "").replace(/^#+\s*/, "").trim() }
    function when(mtime) {
        const d = new Date(mtime * 1000), today = new Date()
        if (d.toDateString() === today.toDateString()) return Qt.formatTime(d, "hh:mm")
        return Qt.formatDate(d, d.getFullYear() === today.getFullYear() ? "d MMM" : "d MMM yyyy")
    }
    function save() {
        if (!dirty || !current) return
        dirty = false
        file.setText(editor.text)
        const t = editor.text   // update the list now; the next listing confirms it
        notes = [Object.assign({}, notes.find(n => n.file === current) ?? { file: current },
                               { mtime: Date.now() / 1000, title: title(t), snippet: t.slice(0, 200) })]
                .concat(notes.filter(n => n.file !== current))
    }
    function show(text) { loading = true; editor.text = text; loading = false; dirty = false }
    function open(name) {
        save()
        show("")                // the note's text arrives with file.onLoaded
        current = name
    }
    function create() {
        save()
        const name = Qt.formatDateTime(new Date(), "yyyy-MM-dd hh.mm.ss") + ".md"
        notes = [{ file: name, mtime: Date.now() / 1000, title: "", snippet: "" }].concat(notes)
        show("")                // written to disk once you type
        current = name
        editor.forceActiveFocus()
    }
    function remove() {
        if (!current) return
        dirty = false
        const gone = current
        Quickshell.execDetached(["gio", "trash", dir + "/" + gone])
        notes = notes.filter(n => n.file !== gone)
        current = notes.length ? notes[0].file : ""
    }

    Process {
        id: lister
        running: true
        // name, mtime and the first 200 characters of every note, newest first
        command: ["python3", "-c", "import json,os,sys\nd=sys.argv[1]\nos.makedirs(d,exist_ok=True)\nout=[]\nfor f in os.listdir(d):\n"
            + " p=os.path.join(d,f)\n if f.endswith('.md') and os.path.isfile(p):\n  t=open(p,errors='replace').read(400)\n"
            + "  out.append({'file':f,'mtime':os.path.getmtime(p),'text':t})\nprint(json.dumps(sorted(out,key=lambda n:-n['mtime'])))", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.notes = JSON.parse(text || "[]").map(n => ({ file: n.file, mtime: n.mtime, title: root.title(n.text), snippet: n.text.slice(0, 200) }))
                if (Quickshell.env("OSPREY_NOTES_NEW") && !root.started) root.create()
                else if (!root.current && root.notes.length) root.current = root.notes[0].file
                root.started = true
            }
        }
    }
    Process {
        id: searcher
        stdout: StdioCollector { onStreamFinished: root.found = text.split("\n").filter(l => l).map(l => l.split("/").pop()) }
    }
    Timer {
        id: searchDelay
        interval: 200
        onTriggered: {
            if (!search.text.trim()) { root.found = null; return }
            searcher.command = ["grep", "-rilF", "--include=*.md", "--", search.text.trim(), root.dir]
            searcher.running = true
        }
    }

    FileView {
        id: file
        path: root.current ? root.dir + "/" + root.current : ""
        printErrors: false
        atomicWrites: true
        onLoaded: root.show(text())
    }
    Timer { id: saveDelay; interval: 700; onTriggered: root.save() }

    IpcHandler {
        target: "notes"
        function open(): void {}
        function create(): void { root.create() }
    }

    FloatingWindow {
        id: win
        visible: true
        title: I18n.tr("Notes")
        implicitWidth: 860
        implicitHeight: 560
        minimumSize: Qt.size(560, 360)
        color: Theme.window
        onVisibleChanged: if (!visible) { root.save(); Qt.quit() }

        Shortcut { sequence: "Ctrl+N"; onActivated: root.create() }
        Shortcut { sequence: "Ctrl+F"; onActivated: search.input.forceActiveFocus() }
        Shortcut { sequence: "Ctrl+S"; onActivated: root.save() }

        TitleDrag {}

        // ---------------- the list of notes
        Rectangle {
            id: sidebar
            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 8 }
            width: 250
            radius: Theme.r(14)
            color: Theme.sidebar
            border.color: Theme.stroke

            WindowDots { window: win; x: 14; y: 14 }
            Field {
                id: search
                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 40; leftMargin: 10; rightMargin: 10 }
                placeholder: I18n.tr("Search")
                input.onTextChanged: searchDelay.restart()
            }
            ListView {
                anchors { left: parent.left; right: parent.right; top: search.bottom; bottom: parent.bottom; margins: 6; topMargin: 8 }
                clip: true
                spacing: 2
                model: root.shown
                delegate: Rectangle {
                    id: item
                    required property var modelData
                    readonly property bool on: modelData.file === root.current
                    width: ListView.view.width
                    height: 58
                    radius: Theme.r(8)
                    color: on ? Theme.a(Theme.accent, 0.28) : pick.containsMouse ? Theme.hover : "transparent"
                    Column {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 10; rightMargin: 10 }
                        spacing: 2
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: item.modelData.title || I18n.tr("New Note")
                            color: Theme.text
                            font { family: Theme.font; pixelSize: Theme.t(13); weight: Font.DemiBold }
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            // the date, then the line after the title
                            text: root.when(item.modelData.mtime) + "   " + (item.modelData.snippet.split("\n").filter(l => l.trim()).slice(1, 2)[0] ?? "")
                            color: Theme.textDim
                            font { family: Theme.font; pixelSize: Theme.t(11) }
                        }
                    }
                    MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; onClicked: root.open(item.modelData.file) }
                }
                Text {
                    anchors.centerIn: parent
                    visible: !root.shown.length
                    text: root.found === null ? I18n.tr("No notes yet") : I18n.tr("No matches")
                    color: Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.t(12) }
                }
            }
        }

        // ---------------- toolbar and the note
        RowLayout {
            id: toolbar
            anchors { left: sidebar.right; right: parent.right; top: parent.top; leftMargin: 16; rightMargin: 12; topMargin: 12 }
            spacing: 6
            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.current ? root.when((root.notes.find(n => n.file === root.current) ?? { mtime: Date.now() / 1000 }).mtime) : ""
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(12) }
            }
            ToolIcon { icon: "user-trash-symbolic"; tip: I18n.tr("Delete Note"); enabled: !!root.current; onClicked: root.remove() }
            ToolIcon { icon: "document-new-symbolic"; tip: I18n.tr("New Note (⌘N)"); onClicked: root.create() }
        }
        ScrollView {
            anchors { left: sidebar.right; right: parent.right; top: toolbar.bottom; bottom: parent.bottom; leftMargin: 8; topMargin: 6 }
            visible: !!root.current
            TextArea {
                id: editor
                leftPadding: 16
                rightPadding: 24
                topPadding: 8
                bottomPadding: 24
                wrapMode: TextArea.Wrap
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.onAccent
                background: null
                font { family: Theme.font; pixelSize: Theme.t(15) }
                placeholderText: I18n.tr("Start typing. The first line is the title.")
                placeholderTextColor: Theme.textDim
                onTextChanged: if (!root.loading) { root.dirty = true; saveDelay.restart() }
            }
        }
        Column {
            anchors { centerIn: parent; horizontalCenterOffset: sidebar.width / 2 }
            visible: !root.current
            spacing: 12
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.tr("Notes are kept in your Notes folder as plain text.")
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.t(13) }
            }
            Button { anchors.horizontalCenter: parent.horizontalCenter; text: I18n.tr("New Note"); primary: true; onClicked: root.create() }
        }
    }

    component ToolIcon: Rectangle {
        id: tool
        property string icon
        property string tip
        property bool enabled: true
        signal clicked()
        implicitWidth: 30
        implicitHeight: 26
        radius: Theme.r(6)
        opacity: enabled ? 1 : 0.35
        color: area.containsMouse && enabled ? Theme.hover : "transparent"
        Icon { anchors.centerIn: parent; name: tool.icon; implicitSize: 16; color: Theme.text }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; enabled: tool.enabled; onClicked: tool.clicked() }
        ToolTip.visible: area.containsMouse
        ToolTip.text: tool.tip
        ToolTip.delay: 600
    }
}
