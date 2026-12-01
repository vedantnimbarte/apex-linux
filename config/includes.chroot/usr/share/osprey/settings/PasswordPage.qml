import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "ui"

// Fingerprints (fprintd) and the account password.
Page {
    id: page
    title: I18n.tr("Fingerprint & Password")

    property bool reader: false
    property var fingers: []
    property string status: ""
    readonly property string user: Quickshell.env("USER")

    Process {
        id: list
        running: true
        command: ["fprintd-list", page.user]
        stdout: StdioCollector {
            onStreamFinished: {
                page.reader = /Fingerprints for user|has no fingers enrolled|found \d+ devices/i.test(text) && !/No devices available/i.test(text)
                page.fingers = (text.match(/#\d+: ([a-z-]+)/g) ?? []).map(s => s.replace(/#\d+: /, "").replace(/-/g, " "))
            }
        }
    }
    Process {
        id: enroll
        command: ["fprintd-enroll"]
        stdout: SplitParser {
            onRead: line => {
                if (/enroll-stage-passed/.test(line)) page.status = "Lift your finger and touch the sensor again…"
                else if (/enroll-completed/.test(line)) page.status = "Fingerprint added."
                else if (/enroll-retry|enroll-swipe-too-short|enroll-finger-not-centered/.test(line)) page.status = "Try again: touch the sensor with the whole pad of your finger."
                else if (/enroll-failed|enroll-data-full|enroll-disconnected/.test(line)) page.status = "Couldn't add the fingerprint. Try again."
            }
        }
        onRunningChanged: if (!running) list.running = true
    }
    Process {
        id: remove
        command: ["fprintd-delete", page.user]
        onRunningChanged: if (!running) { page.status = "Fingerprints removed."; list.running = true }
    }

    Header { text: I18n.tr("Fingerprints") }
    Group {
        SRow {
            visible: !page.reader
            label: I18n.tr("No fingerprint reader found")
            detail: I18n.tr("Supported readers work automatically, for unlocking, sudo and administrator prompts.")
        }
        Repeater {
            model: page.reader ? page.fingers : []
            delegate: SRow { required property var modelData; label: modelData.charAt(0).toUpperCase() + modelData.slice(1); icon: "dialog-password-symbolic" }
        }
        SRow {
            visible: page.reader
            label: enroll.running ? "Touch the fingerprint sensor…" : page.fingers.length ? "Add another fingerprint" : "Add a fingerprint"
            detail: page.status
            Button { visible: page.fingers.length > 0 && !enroll.running; text: I18n.tr("Remove All"); destructive: true; onClicked: remove.running = true }
            Button { text: enroll.running ? "Cancel" : "Add Fingerprint…"; primary: !enroll.running; onClicked: { if (enroll.running) enroll.signal(15); else { page.status = "Touch the sensor with your right index finger."; enroll.running = true } } }
        }
    }
    Caption { text: I18n.tr("Use your fingerprint to unlock the screen, and instead of your password for sudo and administrator prompts.") }

    Header { text: I18n.tr("Password") }
    Group {
        SRow {
            label: I18n.tr("Login password")
            detail: I18n.tr("Also unlocks your keyring (saved Wi-Fi and API keys).")
            Button { text: I18n.tr("Change Password…"); onClicked: Theme.terminal("Change Password", "passwd") }
        }
    }

    // ---------------------------------------------------------------- disk encryption: TPM + PIN (settings-root tpm)
    // The disk password stays the recovery key. Last start's result comes from the initramfs (/run/osprey/tpm-unlock).
    property var disk: ({})          // { encrypted, tpm, secureBoot, on, last }
    property bool settingPin: false
    Process {
        id: diskProbe
        running: true
        command: ["sh", "-c", "case $(findmnt -no SOURCE /) in /dev/mapper/*) echo encrypted;; esac; " +
                              "[ -e /dev/tpmrm0 ] && echo tpm; " +
                              "[ \"$(od -An -t u1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>/dev/null | tr -d ' ')\" = 1 ] && echo secureBoot; " +
                              "[ -f /etc/osprey/tpm-unlock ] && echo on; sed 's/^/last=/' /run/osprey/tpm-unlock 2>/dev/null; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                page.disk = { encrypted: l.includes("encrypted"), tpm: l.includes("tpm"), secureBoot: l.includes("secureBoot"),
                              on: l.includes("on"), last: (l.find(x => x.startsWith("last=")) ?? "").slice(5) }
            }
        }
    }
    Command { id: tpmHelper; onDone: ok => { if (ok) { page.settingPin = false; diskPw.text = ""; pin.text = ""; pin2.text = "" } diskProbe.running = true } }
    readonly property bool canTpm: disk.tpm && disk.secureBoot

    Header { visible: page.disk.encrypted ?? false; text: I18n.tr("Disk Encryption") }
    Group {
        visible: page.disk.encrypted ?? false
        SRow {
            label: I18n.tr("Unlock with a PIN")
            icon: "security-high-symbolic"
            detail: !page.disk.tpm ? I18n.tr("Needs a TPM 2.0 chip, which this computer doesn't have or has turned off in its firmware settings.")
                  : !page.disk.secureBoot ? I18n.tr("Turn on Secure Boot in the firmware settings first: the TPM chip relies on it.")
                  : page.disk.on && (page.disk.last ?? "").startsWith("changed") ? I18n.tr("Osprey asked for the disk password at the last start because Secure Boot or the firmware changed. Set your PIN again to go on using it.")
                  : page.disk.on ? I18n.tr("On: type your PIN when Osprey starts. The disk password still works, for example if the PIN is forgotten.")
                  : I18n.tr("Type a short PIN at start instead of the long disk password. The TPM chip only releases the key to this computer, unchanged, and locks after too many wrong PINs. The disk password keeps working.")
            Button {
                visible: page.disk.on ?? false
                text: I18n.tr("Turn Off")
                destructive: true
                enabled: !tpmHelper.running
                onClicked: tpmHelper.root(["tpm", "off"])
            }
            Button {
                visible: page.canTpm && !page.settingPin
                text: page.disk.on ? I18n.tr("Change PIN…") : I18n.tr("Turn On…")
                primary: !page.disk.on || (page.disk.last ?? "").startsWith("changed")
                onClicked: page.settingPin = true
            }
        }
        SRow { visible: page.settingPin; label: I18n.tr("Disk password"); Field { id: diskPw; implicitWidth: 240; echoMode: TextInput.Password } }
        SRow { visible: page.settingPin; label: I18n.tr("New PIN"); Field { id: pin; implicitWidth: 240; echoMode: TextInput.Password; placeholder: I18n.tr("6 or more characters") } }
        SRow { visible: page.settingPin; label: I18n.tr("Verify PIN"); Field { id: pin2; implicitWidth: 240; echoMode: TextInput.Password } }
        SRow {
            visible: page.settingPin
            label: pin2.text !== "" && pin2.text !== pin.text ? I18n.tr("The PINs don't match.") : ""
            Button { text: I18n.tr("Cancel"); onClicked: { page.settingPin = false; diskPw.text = ""; pin.text = ""; pin2.text = "" } }
            Button {
                text: tpmHelper.running ? I18n.tr("Setting Up…") : I18n.tr("Set PIN")
                primary: true
                enabled: !tpmHelper.running && diskPw.text !== "" && pin.text.length >= 6 && pin.text === pin2.text
                // Disk password, then PIN, one per line on stdin (never on a command line).
                onClicked: tpmHelper.root(["tpm", "on"], diskPw.text + "\n" + pin.text)
            }
        }
    }
    Caption { visible: tpmHelper.error !== ""; text: tpmHelper.error; color: Theme.red }
}
