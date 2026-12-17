import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
    spacing: 16

    PageTitle {
        Layout.fillWidth: true
        icon: "language"
        title: "Regional settings"
        subtitle: "Adjust your timezone, system language and keyboard layout. If you select a non-latin layout, a US layout will be added automatically."
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 12

        OptionList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            filterable: true
            placeholder: "Search time zones"
            model: Installer.timezones
            selected: Installer.timezone
            onPicked: value => Installer.timezone = value
        }
        OptionList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            filterable: true
            placeholder: "Search languages"
            model: Installer.locales
            selected: Installer.locale
            onPicked: value => Installer.locale = value
        }
        OptionList {
            Layout.fillWidth: true
            Layout.fillHeight: true
            filterable: true
            placeholder: "Search keyboard layouts"
            model: Installer.keyboards
            selected: Installer.keyboard
            onPicked: value => Installer.keyboard = value
        }
    }
}
