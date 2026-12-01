import QtQuick
import QtQuick.Layouts

// Setup Assistant, step 1: a Mac-style "hello" cycling through languages.
Item {
    id: hello
    readonly property string title: ""
    readonly property string subtitle: ""
    readonly property bool ready: true

    readonly property var words: ["hello", "hola", "bonjour", "नमस्ते", "ciao", "hallo", "こんにちは", "olá", "привет", "안녕하세요", "你好", "merhaba"]
    property int i: 0

    Timer { running: true; interval: 2200; repeat: true; onTriggered: { fade.restart() } }
    SequentialAnimation {
        id: fade
        NumberAnimation { target: word; property: "opacity"; to: 0; duration: 350 }
        ScriptAction { script: i = (i + 1) % words.length }
        NumberAnimation { target: word; property: "opacity"; to: 1; duration: 450 }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: 24
        Text {
            id: word
            Layout.alignment: Qt.AlignHCenter
            text: hello.words[hello.i]
            color: Style.text
            font { family: Style.font; pixelSize: 96; weight: Font.Light; italic: true }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: I18n.tr("Let's set up Osprey.")
            color: Style.dim
            font { family: Style.font; pixelSize: 17 }
        }
    }
}
