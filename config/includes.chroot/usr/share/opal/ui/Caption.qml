import QtQuick
import QtQuick.Layouts

// Small explanatory text under a Group.
Text {
    Layout.fillWidth: true
    leftPadding: 4
    rightPadding: 4
    wrapMode: Text.Wrap
    color: Theme.textDim
    font { family: Theme.font; pixelSize: Theme.t(11) }
}
