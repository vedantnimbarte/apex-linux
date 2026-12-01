pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Everything the user chooses in the installer; turned into the engine's plan at the end.
Singleton {
    property string language: "English (US)"
    property string locale: "en_US.UTF-8"
    property string layout: "us"
    property string layoutName: "English (US)"

    property string mode: ""          // "erase" | "alongside" | "manual"
    property var disk: null           // probe entry
    property var gap: null            // alongside
    property string root: ""          // manual
    property string home: ""
    property bool formatHome: false
    property string efi: ""

    // Encrypted unless you turn it off; always in the Secure edition (build.sh --secure), where the engine
    // refuses a plan without it too.
    readonly property bool secure: edition.text().trim() === "secure"
    FileView { id: edition; path: "/etc/osprey/edition"; blockLoading: true; printErrors: false }
    property bool encrypt: true
    property string passphrase: ""
    readonly property int minPassphrase: 8
    // Also unlock with the TPM and a PIN (settings-root tpm on does the same after installing); the disk
    // password stays the recovery key. Offered by DiskPage only with a TPM 2.0 and Secure Boot on.
    property bool usePin: false
    property string tpmPin: ""

    function toEngine() {
        const p = {
            mode: mode, locale: locale, keyboard: { layout: layout, variant: "" },
            timezone: "UTC", hostname: "osprey", encrypt: encrypt, passphrase: encrypt ? passphrase : ""
        }
        if (encrypt && usePin) p.tpmPin = tpmPin
        if (mode === "erase" || mode === "alongside") p.disk = disk.path
        if (mode === "alongside") p.gap = { start: gap.start, end: gap.end }
        if (mode === "manual") { p.root = root; p.efi = efi; p.home = home || null; p.formatHome = formatHome }
        return p
    }
}
