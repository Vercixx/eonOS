import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

Item {
    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width, 560)
        spacing: 16

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 72
            implicitHeight: 72
            radius: Appearance.rounding.full
            color: Appearance.colors.colPrimaryContainer

            MaterialSymbol {
                anchors.centerIn: parent
                text: "waving_hand"
                iconSize: 36
                fill: 1
                color: Appearance.colors.colOnPrimaryContainer
            }
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Welcome to eonOS installer"
            font {
                family: Appearance.font.family.title
                pixelSize: Appearance.font.pixelSize.title
            }
            color: Appearance.colors.colOnLayer0
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "This installer will help you install eonOS on this computer. You can explore the live system before install."
            color: Appearance.colors.colSubtext
            wrapMode: Text.Wrap
        }
    }
}
