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
}
