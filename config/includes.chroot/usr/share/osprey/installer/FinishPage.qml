import QtQuick
import QtQuick.Layouts

// Setup Assistant, last step: save everything, then sign in.
ColumnLayout {
    readonly property string title: SetupState.error ? "Something went wrong" : "Setting up Osprey…"
    readonly property string subtitle: SetupState.error ? SetupState.error : "Creating your account and applying your choices."
    readonly property bool ready: false

    function enter() { SetupState.apply() }

    spacing: 20
    Item { Layout.fillHeight: true; Layout.fillWidth: true }   // fillWidth: else the page shrinks to the bar's width
    Image {
        Layout.alignment: Qt.AlignHCenter
        source: Style.share + "/branding/logo.svg"
        sourceSize: Qt.size(96, 96)
    }
    // Indeterminate progress.
    Rectangle {
        visible: SetupState.working
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 260
        implicitHeight: 4
        radius: 2
        color: Qt.rgba(1, 1, 1, 0.15)
        clip: true
        Rectangle {
            width: 80; height: parent.height; radius: 2; color: SetupState.accent
            SequentialAnimation on x {
                running: SetupState.working
                loops: Animation.Infinite
                NumberAnimation { from: -80; to: 260; duration: 1100; easing.type: Easing.InOutQuad }
            }
        }
    }
    Item { Layout.fillHeight: true }
}
