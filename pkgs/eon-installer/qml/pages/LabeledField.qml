import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: root

    property string label
    property string hint
    property bool invalid: false
    property bool password: false
    property alias text: field.text

    spacing: 4

    StyledText {
        text: root.label
        color: Appearance.colors.colSubtext
        font.pixelSize: Appearance.font.pixelSize.smaller
    }

    ToolbarTextField {
        id: field
        Layout.fillWidth: true
        Layout.fillHeight: false
        implicitHeight: 44
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        colBackground: Appearance.colors.colLayer1
    }

    StyledText {
        text: root.hint
        color: Appearance.colors.colError
        font.pixelSize: Appearance.font.pixelSize.smaller
        opacity: root.invalid && field.text.length > 0 ? 1 : 0
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
    }
}
