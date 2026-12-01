import QtQuick
import QtQuick.Layouts

// Step 5: summary before anything is written to disk.
ColumnLayout {
    readonly property string title: I18n.tr("Ready to install")
    readonly property string subtitle: I18n.tr("Check your choices. Nothing has been changed yet.")
    readonly property bool ready: true

    readonly property string where: {
        if (Plan.mode === "erase") return "Erase " + Plan.disk.model + " (" + Style.size(Plan.disk.size) + ") and use the whole disk"
        if (Plan.mode === "alongside") return "Use " + Style.size(Plan.gap.bytes) + " of free space on " + Plan.disk.model + (Plan.disk.hasWindows ? ", next to Windows" : "")
        if (Plan.mode === "manual") return "System on " + Plan.root + (Plan.home ? ", Home on " + Plan.home + (Plan.formatHome ? " (formatted)" : " (kept)") : "") + ", EFI on " + Plan.efi
        return ""
    }

    spacing: 8

    Repeater {
        model: [
            ["Language", Plan.language],
            ["Keyboard", Plan.layoutName],
            ["Install", parent.where],
            ["Encryption", !Plan.encrypt ? "Off"
                : Plan.usePin ? I18n.tr("On — a PIN at every start (the TPM chip checks it); the password still works")
                : "On — password needed at every start"],
            ["Your account", "Created when Osprey first starts"],
        ]
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: row.implicitHeight + 20
            radius: 10
            color: Style.row
            RowLayout {
                id: row
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 14 }
                Text {
                    Layout.preferredWidth: 120
                    text: modelData[0]
                    color: Style.dim
                    font { family: Style.font; pixelSize: 13 }
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData[1]
                    color: Style.text
                    wrapMode: Text.Wrap
                    font { family: Style.font; pixelSize: 13; weight: Font.Medium }
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        Layout.topMargin: 8
        visible: Plan.mode === "erase" || (Plan.mode === "manual")
        wrapMode: Text.Wrap
        text: Plan.mode === "erase"
            ? "All data on " + Plan.disk.model + " will be permanently erased."
            : "The partition " + Plan.root + " will be erased" + (Plan.formatHome ? ", and so will " + Plan.home : "") + "."
        color: Style.red
        font { family: Style.font; pixelSize: 13; weight: Font.DemiBold }
    }
    Item { Layout.fillHeight: true }
}
