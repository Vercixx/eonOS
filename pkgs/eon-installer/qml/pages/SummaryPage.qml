pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    spacing: 16

    PageTitle {
        Layout.fillWidth: true
        icon: "checklist"
        title: "Ready to install"
        subtitle: "Check everything before you start."
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: rows.implicitHeight + 32
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer1

        ColumnLayout {
            id: rows
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            Repeater {
                model: [
                    ["hard_drive", "Disk", Installer.diskLabel],
                    ["person", "Account", Installer.username],
                    ["computer", "Computer name", Installer.hostname],
                    ["schedule", "Time zone", Installer.timezone],
                    ["language", "Language", Installer.locale],
                    ["keyboard", "Keyboard layout", Installer.keyboard]
                ]
                delegate: RowLayout {
                    id: row
                    required property var modelData
                    spacing: 12
                    MaterialSymbol {
                        text: row.modelData[0]
                        iconSize: 20
                        color: Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        Layout.preferredWidth: 140
                        text: row.modelData[1]
                        color: Appearance.colors.colSubtext
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: row.modelData[2]
                        color: Appearance.colors.colOnLayer1
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        opacity: Installer.online ? 0 : 1
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        MaterialSymbol {
            text: "wifi_off"
            iconSize: 20
            color: Appearance.colors.colOnLayer0
        }
        StyledText {
            Layout.fillWidth: true
            text: "Cannot proceed without internet connection. Press SUPER+N to open the right sidebar and connect to the internet."
            color: Appearance.colors.colOnLayer0
            wrapMode: Text.Wrap
        }
    }

    RippleButton {
        Layout.fillWidth: true
        horizontalPadding: 12
        verticalPadding: 10
        buttonRadius: Appearance.rounding.small
        colBackground: Appearance.colors.colLayer1
        Accessible.role: Accessible.CheckBox
        Accessible.checked: Installer.eraseConfirmed
        onClicked: Installer.eraseConfirmed = !Installer.eraseConfirmed

        contentItem: RowLayout {
            spacing: 12
            MaterialSymbol {
                text: Installer.eraseConfirmed ? "check_box" : "check_box_outline_blank"
                iconSize: 22
                fill: Installer.eraseConfirmed ? 1 : 0
                color: Appearance.colors.colError
            }
            StyledText {
                Layout.fillWidth: true
                text: `I agree that everything on ${Installer.diskLabel} will be erased and that this cannot be undone.`
                color: Appearance.colors.colError
                wrapMode: Text.Wrap
            }
        }
    }

    Item {
        Layout.fillHeight: true
    }
}
