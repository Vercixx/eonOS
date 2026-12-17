import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
    spacing: 12

    PageTitle {
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        icon: "person"
        title: "Create your account"
        subtitle: "This account will have administrator (sudo) priviliges."
    }

    LabeledField {
        Layout.fillWidth: true
        label: "Username"
        hint: "Lowercase letters, digits, - and _; must not start with a digit"
        invalid: !Installer.usernameValid
        text: Installer.username
        onTextChanged: Installer.username = text
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        LabeledField {
            Layout.fillWidth: true
            label: "Password"
            password: true
            text: Installer.password
            onTextChanged: Installer.password = text
        }
        LabeledField {
            Layout.fillWidth: true
            label: "Confirm password"
            hint: "Passwords don't match"
            invalid: Installer.password !== Installer.passwordConfirm
            password: true
            text: Installer.passwordConfirm
            onTextChanged: Installer.passwordConfirm = text
        }
    }

    LabeledField {
        Layout.fillWidth: true
        label: "Computer name"
        hint: "Letters, digits and -"
        invalid: !Installer.hostnameValid
        text: Installer.hostname
        onTextChanged: Installer.hostname = text
    }

    Item {
        Layout.fillHeight: true
    }
}
