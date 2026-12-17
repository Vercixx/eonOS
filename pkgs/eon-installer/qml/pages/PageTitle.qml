import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

RowLayout {
    id: root

    property string icon
    property string title
    property string subtitle

    spacing: 16

    Rectangle {
        implicitWidth: 56
        implicitHeight: 56
        radius: Appearance.rounding.full
        color: Appearance.colors.colPrimaryContainer

        MaterialSymbol {
            anchors.centerIn: parent
            text: root.icon
            iconSize: 28
            fill: 1
            color: Appearance.colors.colOnPrimaryContainer
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        StyledText {
            Layout.fillWidth: true
            text: root.title
            font {
                family: Appearance.font.family.title
                pixelSize: Appearance.font.pixelSize.title
            }
            color: Appearance.colors.colOnLayer0
            animateChange: true
        }
        StyledText {
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.subtitle
            color: Appearance.colors.colSubtext
            wrapMode: Text.Wrap
        }
    }
}
