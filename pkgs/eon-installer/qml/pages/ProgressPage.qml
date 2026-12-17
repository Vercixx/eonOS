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
        icon: Installer.error ? "error" : Installer.finished ? "task_alt" : "downloading"
        title: Installer.error ? "Installation failed" : Installer.finished ? "eonOS is installed!" : "Installing eonOS"
        subtitle: Installer.error ? "Check error log."
            : Installer.finished ? "Remove the installation medium and reboot."
            : "This can take a while. Make yourself a cup of tea while you wait."
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: stepList.implicitHeight + 24
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer1

        ColumnLayout {
            id: stepList
            anchors {
                fill: parent
                margins: 12
            }
            spacing: 4

            Repeater {
                model: Installer.steps
                delegate: RowLayout {
                    id: stepRow
                    required property var modelData
                    readonly property bool done: Installer.doneSteps.includes(modelData.id)
                    readonly property bool current: Installer.currentStep === modelData.id
                    readonly property bool failed: current && Installer.error.length > 0

                    Layout.fillWidth: true
                    spacing: 12

                    MaterialSymbol {
                        id: stepIcon
                        Layout.margins: 4
                        iconSize: 22
                        fill: stepRow.done || stepRow.failed ? 1 : 0
                        animateChange: true
                        text: stepRow.failed ? "error" : stepRow.done ? "check_circle" : stepRow.current ? "progress_activity" : "radio_button_unchecked"
                        color: stepRow.failed ? Appearance.colors.colError
                            : stepRow.done || stepRow.current ? Appearance.colors.colPrimary
                            : Appearance.colors.colSubtext

                        RotationAnimation on rotation {
                            running: stepRow.current && !stepRow.failed
                            from: 0
                            to: 360
                            duration: 1000
                            loops: Animation.Infinite
                            onStopped: stepIcon.rotation = 0
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: stepRow.modelData.label
                        color: stepRow.current || stepRow.done ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                        font.weight: stepRow.current ? Font.Medium : Font.Normal
                    }
                }
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        text: Installer.error
        color: Appearance.colors.colError
        wrapMode: Text.Wrap
        opacity: Installer.error ? 1 : 0
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer1
        clip: true

        ListView {
            id: logView
            property bool follow: true

            anchors {
                fill: parent
                margins: 12
            }
            model: Installer.log
            boundsBehavior: Flickable.StopAtBounds
            onMovementEnded: follow = atYEnd
            onCountChanged: if (follow) Qt.callLater(positionViewAtEnd)

            delegate: StyledText {
                required property string line
                width: ListView.view.width
                text: line
                wrapMode: Text.WrapAnywhere
                defaultFont: Appearance.font.family.monospace
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
            }
        }
    }
}
