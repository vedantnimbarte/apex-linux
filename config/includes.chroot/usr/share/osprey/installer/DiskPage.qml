import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Step 4: where to install. Erase a disk, use free space next to Windows, or assign partitions.
Flickable {
    id: page
    readonly property string title: I18n.tr("Where do you want to install Osprey?")
    readonly property string subtitle: I18n.tr("Choose a disk and how to use it.")
    readonly property bool ready: {
        if (!Engine.uefi || !Plan.mode) return false
        if (Plan.mode === "erase" && !Plan.disk) return false
        if (Plan.mode === "alongside" && !(Plan.disk && Plan.gap)) return false
        if (Plan.mode === "manual" && !(Plan.root && Plan.efi)) return false
        if (Plan.secure && !Plan.encrypt) return false
        if (Plan.encrypt && (Plan.passphrase.length < Plan.minPassphrase || Plan.passphrase !== confirm.text)) return false
        if (pinOffered && Plan.usePin && !pinOk) return false
        return true
    }

    // Unlock with the TPM and a PIN: only with a TPM 2.0 and Secure Boot on (as settings-root tpm on needs).
    property bool tpmReady: false
    readonly property bool pinOffered: tpmReady && Plan.encrypt
    readonly property bool pinOk: Plan.tpmPin.length >= 6 && Plan.tpmPin.length <= 64 && Plan.tpmPin === pin2.text
    Process {
        running: true
        command: ["sh", "-c", "[ -e /dev/tpmrm0 ] && [ \"$(od -An -t u1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | tr -d ' ')\" = 1 ] && echo yes; true"]
        stdout: StdioCollector { onStreamFinished: page.tpmReady = text.trim() === "yes" }
    }

    // (QML lists lack flatMap, hence concat.)
    readonly property var allParts: [].concat(...Engine.disks.map(d => d.partitions.map(p => Object.assign({ disk: d }, p))))

    function enter() { if (!Engine.disks.length) Engine.probe() }
    function pickDisk(d) {
        Plan.disk = d
        Plan.gap = d.gaps[0] ?? null
        Plan.mode = d.gaps.length && d.hasWindows ? "alongside" : "erase"
    }

    contentHeight: col.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Connections {
        target: Engine
        function onDisksChanged() { if (!Plan.disk && Engine.disks.length) page.pickDisk(Engine.disks[0]) }
    }

    ColumnLayout {
        id: col
        width: page.width
        spacing: 8

        Text {
            visible: Engine.probing
            text: I18n.tr("Looking for disks…")
            color: Style.dim
            font { family: Style.font; pixelSize: 13 }
        }
        Text {
            Layout.fillWidth: true
            visible: !Engine.uefi
            wrapMode: Text.Wrap
            text: "This computer started in legacy BIOS mode. Osprey needs UEFI: restart, open your firmware settings, enable UEFI boot (disable CSM/Legacy), and start from the USB drive again."
            color: Style.red
            font { family: Style.font; pixelSize: 13 }
        }
        Text {
            visible: !Engine.probing && Engine.uefi && Engine.disks.length === 0
            text: Engine.probeError || "No disk to install on was found."
            color: Style.red
            font { family: Style.font; pixelSize: 13 }
        }

        // Disks.
        Repeater {
            model: Engine.disks
            delegate: Choice {
                required property var modelData
                Layout.fillWidth: true
                icon: modelData.removable ? "drive-removable-media" : "drive-harddisk"
                title: modelData.model
                detail: [Style.size(modelData.size), modelData.transport.toUpperCase(),
                         modelData.hasWindows ? "Windows is installed" : modelData.partitions.length ? modelData.partitions.length + " partitions" : "Empty"]
                        .filter(Boolean).join(" · ")
                selected: Plan.disk?.path === modelData.path
                onClicked: page.pickDisk(modelData)
            }
        }

        Text {
            visible: Plan.disk !== null
            Layout.topMargin: 10
            text: I18n.tr("How to use ") + (Plan.disk?.model ?? "")
            color: Style.text
            font { family: Style.font; pixelSize: 13; weight: Font.DemiBold }
        }

        Choice {
            Layout.fillWidth: true
            visible: Plan.disk !== null
            icon: "edit-delete"
            title: I18n.tr("Erase disk and install Osprey")
            detail: Plan.disk?.hasWindows
                ? "Windows and everything else on this disk will be deleted."
                : "Everything on this disk (" + Style.size(Plan.disk?.size ?? 0) + ") will be deleted."
            detailColor: Plan.disk?.partitions.length ? Style.red : Style.dim
            selected: Plan.mode === "erase"
            onClicked: Plan.mode = "erase"
        }

        Choice {
            Layout.fillWidth: true
            visible: Plan.disk !== null
            enabled: (Plan.disk?.gaps.length ?? 0) > 0 && (Plan.disk?.gpt ?? false)
            icon: "windows"
            title: Plan.disk?.hasWindows ? "Install alongside Windows" : "Install in free space"
            detail: {
                const d = Plan.disk
                if (!d) return ""
                if (!d.gpt && d.partitions.length) return "This disk uses the old MBR layout; installing alongside needs GPT (UEFI)."
                if (d.gaps.length) return "Uses " + Style.size(d.gaps[0].bytes) + " of free space. Nothing else on the disk is changed."
                return d.hasWindows
                    ? "No free space. In Windows, open Disk Management, shrink C: by at least 20 GB, then restart this installer."
                    : "Needs at least 20 GB of unpartitioned space."
            }
            selected: Plan.mode === "alongside"
            onClicked: { Plan.mode = "alongside"; Plan.gap = Plan.disk.gaps[0] }
        }

        Choice {
            Layout.fillWidth: true
            visible: Plan.disk !== null && page.allParts.length > 0
            icon: "preferences-system"
            title: I18n.tr("Choose partitions (advanced)")
            detail: I18n.tr("Use partitions you prepared with another tool. Osprey formats the one you choose for the system.")
            selected: Plan.mode === "manual"
            onClicked: { Plan.mode = "manual"; Plan.encrypt = false }
        }

        // Manual: assign roles to existing partitions.
        ColumnLayout {
            visible: Plan.mode === "manual"
            Layout.fillWidth: true
            Layout.leftMargin: 12
            spacing: 4
            Text {
                text: I18n.tr("Assign: System (formatted), Home (optional, kept unless you format it), EFI (boot files).")
                color: Style.dim
                font { family: Style.font; pixelSize: 12 }
            }
            Repeater {
                model: page.allParts
                delegate: Rectangle {
                    id: prow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: 10
                    color: Style.row
                    opacity: modelData.mounted ? 0.4 : 1
                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
                        spacing: 6
                        Text {
                            Layout.fillWidth: true
                            text: prow.modelData.path + "   " + Style.size(prow.modelData.size) + "   " +
                                  (prow.modelData.fstype || "unformatted") + (prow.modelData.label ? "   “" + prow.modelData.label + "”" : "") +
                                  (prow.modelData.mounted ? "   (in use)" : "")
                            color: Style.text
                            elide: Text.ElideRight
                            font { family: Style.font; pixelSize: 12 }
                        }
                        Repeater {
                            model: [["System", "root"], ["Home", "home"], ["EFI", "efi"]]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool on: Plan[modelData[1]] === prow.modelData.path
                                implicitWidth: chip.implicitWidth + 18
                                implicitHeight: 26
                                radius: 13
                                visible: modelData[1] !== "efi" || prow.modelData.efi || prow.modelData.fstype === "vfat"
                                color: on ? Style.accent : Qt.rgba(1, 1, 1, 0.1)
                                Text { id: chip; anchors.centerIn: parent; text: parent.modelData[0]; color: Style.text; font { family: Style.font; pixelSize: 12 } }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !prow.modelData.mounted
                                    onClicked: {
                                        const role = parent.modelData[1]
                                        for (const r of ["root", "home", "efi"]) if (Plan[r] === prow.modelData.path) Plan[r] = ""
                                        Plan[role] = parent.on ? "" : prow.modelData.path
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Choice {
                Layout.fillWidth: true
                visible: Plan.home !== ""
                implicitHeight: 40
                title: I18n.tr("Format the Home partition (deletes its files)")
                selected: Plan.formatHome
                onClicked: Plan.formatHome = !Plan.formatHome
            }
        }

        // Encryption.
        Choice {
            Layout.fillWidth: true
            Layout.topMargin: 10
            visible: Plan.disk !== null
            enabled: Plan.mode !== "manual" && !Plan.secure
            icon: "security-high"
            title: I18n.tr("Encrypt Osprey")
            detail: Plan.secure && Plan.mode === "manual" ? I18n.tr("The Secure edition is always encrypted: erase a disk or install into free space instead.")
                  : Plan.mode === "manual" ? I18n.tr("Not available with manually chosen partitions.")
                  : Plan.secure ? I18n.tr("Always on in the Secure edition. You'll enter this password every time Osprey starts. If you forget it, the data can't be recovered.")
                  : I18n.tr("Protects your files if the computer is lost or stolen. You'll enter this password every time Osprey starts. If you forget it, the data can't be recovered.")
            selected: Plan.encrypt
            onClicked: Plan.encrypt = !Plan.encrypt
        }
        RowLayout {
            visible: Plan.encrypt
            Layout.fillWidth: true
            spacing: 8
            Field { Layout.fillWidth: true; password: true; placeholder: I18n.tr("Encryption password"); onTextChanged: Plan.passphrase = text }
            Field { id: confirm; Layout.fillWidth: true; password: true; placeholder: I18n.tr("Verify password") }
        }
        Text {
            visible: Plan.encrypt && Plan.passphrase !== "" && Plan.passphrase.length < Plan.minPassphrase
            text: I18n.tr("Use at least 8 characters. A few words together are easy to remember and hard to guess.")
            color: Style.dim
            font { family: Style.font; pixelSize: 12 }
        }
        Text {
            visible: Plan.encrypt && confirm.text !== "" && confirm.text !== Plan.passphrase
            text: I18n.tr("The passwords don't match.")
            color: Style.red
            font { family: Style.font; pixelSize: 12 }
        }

        Choice {
            Layout.fillWidth: true
            visible: page.pinOffered
            title: I18n.tr("Unlock with a PIN at start")
            detail: I18n.tr("Type a short PIN at start instead of the long disk password. The TPM chip only releases the key to this computer, unchanged, and locks after too many wrong PINs. The disk password keeps working.")
            selected: Plan.usePin
            onClicked: Plan.usePin = !Plan.usePin
        }
        RowLayout {
            visible: page.pinOffered && Plan.usePin
            Layout.fillWidth: true
            spacing: 8
            Field { Layout.fillWidth: true; password: true; placeholder: I18n.tr("PIN"); onTextChanged: Plan.tpmPin = text }
            Field { id: pin2; Layout.fillWidth: true; password: true; placeholder: I18n.tr("Verify PIN") }
        }
        Text {
            visible: page.pinOffered && Plan.usePin && Plan.tpmPin !== "" && (Plan.tpmPin.length < 6 || Plan.tpmPin.length > 64)
            text: I18n.tr("The PIN needs 6 to 64 characters.")
            color: Style.dim
            font { family: Style.font; pixelSize: 12 }
        }
        Text {
            visible: page.pinOffered && Plan.usePin && pin2.text !== "" && pin2.text !== Plan.tpmPin
            text: I18n.tr("The PINs don't match.")
            color: Style.red
            font { family: Style.font; pixelSize: 12 }
        }
    }
}
