import QtQuick
import QtQuick.Layouts

// Setup Assistant: create the first account (an administrator).
ColumnLayout {
    id: page
    readonly property string title: I18n.tr("Create Your Account")
    readonly property string subtitle: I18n.tr("This account can install apps and change settings.")
    readonly property bool ready: SetupState.fullName.trim() !== "" && nameOk && SetupState.password.length >= 4 && SetupState.password === confirm.text
    readonly property bool nameOk: /^[a-z_][a-z0-9_-]{0,31}$/.test(SetupState.userName) && !["root", "admin", "_greetd"].includes(SetupState.userName)
    property bool nameEdited: false

    spacing: 10

    // Avatar: initial in a circle (like the login screen).
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 84; implicitHeight: 84; radius: 42
        color: SetupState.accent
        Text {
            anchors.centerIn: parent
            text: (SetupState.fullName.trim()[0] ?? "").toUpperCase()
            color: "white"
            font { family: Style.font; pixelSize: 36; weight: Font.DemiBold }
        }
    }

    Text { text: I18n.tr("Full name"); color: Style.dim; font { family: Style.font; pixelSize: 12 } }
    Field {
        Layout.fillWidth: true
        placeholder: I18n.tr("Ada Lovelace")
        Component.onCompleted: focusField()
        onTextChanged: {
            SetupState.fullName = text
            if (!page.nameEdited) { account.text = SetupState.suggestName(text) }
        }
    }
    Text { text: I18n.tr("Account name"); color: Style.dim; font { family: Style.font; pixelSize: 12 } }
    Field {
        id: account
        Layout.fillWidth: true
        placeholder: "ada"
        onTextChanged: {
            SetupState.userName = text
            page.nameEdited = text !== SetupState.suggestName(SetupState.fullName)
        }
    }
    Text {
        visible: SetupState.userName !== "" && !page.nameOk
        text: I18n.tr("Use lowercase letters and numbers, starting with a letter.")
        color: Style.red
        font { family: Style.font; pixelSize: 12 }
    }
    Text { text: I18n.tr("Password"); color: Style.dim; font { family: Style.font; pixelSize: 12 } }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Field { Layout.fillWidth: true; password: true; placeholder: I18n.tr("Password"); onTextChanged: SetupState.password = text }
        Field { id: confirm; Layout.fillWidth: true; password: true; placeholder: I18n.tr("Verify") }
    }
    Text {
        visible: confirm.text !== "" && confirm.text !== SetupState.password
        text: I18n.tr("The passwords don't match.")
        color: Style.red
        font { family: Style.font; pixelSize: 12 }
    }
    Choice {
        Layout.fillWidth: true
        Layout.topMargin: 6
        implicitHeight: 44
        title: I18n.tr("Log in automatically")
        detail: I18n.tr("Skip the login screen when the computer starts.")
        selected: SetupState.autologin
        onClicked: SetupState.autologin = !SetupState.autologin
    }
    Item { Layout.fillHeight: true }
}
