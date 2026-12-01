import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

// Internet Accounts: GNOME Online Accounts, which Calendar and Contacts (evolution-data-server) read.
// Adding and removing accounts happens in its own window (gnome-online-accounts-gtk).
Page {
    title: I18n.tr("Internet Accounts")

    Group {
        SRow {
            label: I18n.tr("Online accounts")
            icon: "x-office-address-book-symbolic"
            detail: I18n.tr("Sign in to Google, Microsoft 365, Nextcloud, IMAP mail or a CalDAV server once, and Calendar and Contacts use it.")
            Button { text: I18n.tr("Add or Remove Accounts…"); primary: true; onClicked: Quickshell.execDetached(["gnome-online-accounts-gtk"]) }
        }
    }
    Caption { text: I18n.tr("Mail (Thunderbird) has its own accounts: add them in Mail.") }
}
