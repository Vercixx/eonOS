import QtQuick
import QtQuick.Layouts
import qs

ColumnLayout {
    spacing: 16

    PageTitle {
        Layout.fillWidth: true
        icon: "hard_drive"
        title: "Choose a disk"
        subtitle: "The whole disk will be erased."
    }

    OptionList {
        Layout.fillWidth: true
        Layout.fillHeight: true
        model: Installer.disks
        selected: Installer.disk
        onPicked: value => Installer.disk = value
    }
}
