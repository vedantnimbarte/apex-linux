pragma Singleton
import QtQuick
import Quickshell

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

    property bool encrypt: false
    property string passphrase: ""

    function toEngine() {
        const p = {
            mode: mode, locale: locale, keyboard: { layout: layout, variant: "" },
            timezone: "UTC", hostname: "opal", encrypt: encrypt, passphrase: encrypt ? passphrase : ""
        }
        if (mode === "erase" || mode === "alongside") p.disk = disk.path
        if (mode === "alongside") p.gap = { start: gap.start, end: gap.end }
        if (mode === "manual") { p.root = root; p.efi = efi; p.home = home || null; p.formatHome = formatHome }
        return p
    }
}
