import QtQuick
import QtQuick.Layouts

// Setup Assistant: create the first account: an administrator, or a standard account plus a separate
// administrator account (always in the Secure edition).
ColumnLayout {
    id: page
    readonly property string title: I18n.tr("Create Your Account")
    readonly property string subtitle: SetupState.adminAccount
        ? I18n.tr("Your everyday account, and an administrator account for changes to the system.")
        : I18n.tr("This account can install apps and change settings.")
    readonly property bool ready: SetupState.fullName.trim() !== "" && nameOk && SetupState.password.length >= 4 && SetupState.password === confirm.text
                                  && (!SetupState.adminAccount || adminOk)
    readonly property bool nameOk: /^[a-z_][a-z0-9_-]{0,31}$/.test(SetupState.userName) && !["root", "admin", "_greetd"].includes(SetupState.userName)
    readonly property bool adminOk: SetupState.adminPassword.length >= SetupState.minAdminPassword
                                    && SetupState.adminPassword === adminConfirm.text && SetupState.adminPassword !== SetupState.password
    property bool nameEdited: false

    spacing: 10

    // Avatar: initial in a circle (like the login screen). Hidden for the administrator's fields: no room.
    Rectangle {
        visible: !SetupState.adminAccount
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
    // Automatic login is for the person's account only, never the administrator.
    Choice {
        visible: !SetupState.secure          // the Secure edition's policy forbids it (autoLogin: false)
        Layout.fillWidth: true
        Layout.topMargin: 6
        implicitHeight: 44
        title: I18n.tr("Log in automatically")
        detail: I18n.tr("Skip the login screen when the computer starts.")
        selected: SetupState.autologin
        onClicked: SetupState.autologin = !SetupState.autologin
    }
    Choice {
        Layout.fillWidth: true
        implicitHeight: 44
        title: I18n.tr("Use a separate administrator account")
        detail: SetupState.secure ? I18n.tr("Required in the Secure edition.") : I18n.tr("Your account can't change the system by itself.")
        selected: SetupState.adminAccount
        enabled: !SetupState.secure
        onClicked: SetupState.separateAdmin = !SetupState.separateAdmin
    }
    ColumnLayout {
        visible: SetupState.adminAccount
        Layout.fillWidth: true
        spacing: 6
        Text {
            Layout.fillWidth: true
            text: I18n.tr("Administrator (account name admin). You'll type the administrator's name and password when installing apps or changing system settings.")
            color: Style.dim
            wrapMode: Text.Wrap
            font { family: Style.font; pixelSize: 12 }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Field { Layout.fillWidth: true; password: true; placeholder: I18n.tr("Administrator password"); onTextChanged: SetupState.adminPassword = text }
            Field { id: adminConfirm; Layout.fillWidth: true; password: true; placeholder: I18n.tr("Verify") }
        }
        Text {
            readonly property string problem: SetupState.adminPassword === "" ? ""
                : SetupState.adminPassword.length < SetupState.minAdminPassword ? I18n.tr("Use at least %1 characters.", SetupState.minAdminPassword)
                : SetupState.adminPassword === SetupState.password ? I18n.tr("Use a different password from your own.")
                : adminConfirm.text !== "" && adminConfirm.text !== SetupState.adminPassword ? I18n.tr("The passwords don't match.")
                : ""
            visible: problem !== ""
            text: problem
            color: Style.red
            font { family: Style.font; pixelSize: 12 }
        }
    }
    Item { Layout.fillHeight: true }
}
