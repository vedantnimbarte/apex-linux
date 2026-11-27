import QtQuick

// One dock tile: icon, running dot, name label on hover, bounce while launching.
// The tile is a fixed-height slot; the icon sits on its bottom edge and grows upward.
Item {
    id: tile
    property real size: Theme.dockIcon
    property string source
    property string label
    property bool running: false
    default property alias overlay: face.data     // extra content drawn over the icon
    signal clicked()
    signal rightClicked()

    function bounce() { bounceAnim.restart() }

    width: size
    height: Theme.dockIcon * 1.6

    Item {
        id: face
        width: tile.size
        height: tile.size
        anchors.bottom: parent.bottom
        transform: Translate { id: lift }

        Image {
            anchors.fill: parent
            visible: tile.source !== ""
            source: tile.source
            sourceSize: Qt.size(128, 128)
            smooth: true
            mipmap: true
        }
    }

    SequentialAnimation {
        id: bounceAnim
        loops: 2
        NumberAnimation { target: lift; property: "y"; to: -Theme.dockIcon * 0.4; duration: 280; easing.type: Easing.OutQuad }
        NumberAnimation { target: lift; property: "y"; to: 0; duration: 280; easing.type: Easing.InQuad }
    }

    Rectangle {
        visible: tile.running
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 2 }
        width: 4; height: 4; radius: 2
        color: Theme.text
        opacity: 0.8
    }

    Rectangle {
        visible: mouse.containsMouse && tile.label !== ""
        anchors { horizontalCenter: face.horizontalCenter; bottom: face.top; bottomMargin: 8 }
        width: name.implicitWidth + 18
        height: 24
        radius: Theme.r(7)
        color: Theme.panel
        border.color: Theme.stroke
        Text {
            id: name
            anchors.centerIn: parent
            text: tile.label
            color: Theme.text
            font { family: Theme.font; pixelSize: 12 }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: face
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? tile.rightClicked() : tile.clicked()
    }
}
