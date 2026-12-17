pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: root

    property var model: []
    property string selected: ""
    property bool filterable: false
    property string placeholder: "Search"
    signal picked(string value)

    readonly property var items: model
        .map(m => typeof m === "string" ? { value: m, label: m, detail: "", warning: "" } : { value: m.path, label: m.label, detail: m.detail, warning: m.warning ?? "" })
        .filter(m => !filterable || m.label.toLowerCase().includes(filterField.text.toLowerCase()))

    spacing: 8

    ToolbarTextField {
        id: filterField
        visible: root.filterable
        Layout.fillWidth: true
        Layout.fillHeight: false
        implicitHeight: 44
        placeholderText: root.placeholder
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer1
        clip: true

        StyledText {
            anchors.centerIn: parent
            visible: root.items.length === 0
            text: root.filterable ? "Nothing matches" : "Nothing found"
            color: Appearance.colors.colSubtext
        }

        ListView {
            anchors {
                fill: parent
                margins: 6
            }
            spacing: 2
            model: root.items
            boundsBehavior: Flickable.DragOverBounds
            maximumFlickVelocity: 3500

            delegate: RippleButton {
                id: option
                required property var modelData

                width: ListView.view.width
                horizontalPadding: 16
                verticalPadding: 10
                buttonRadius: Appearance.rounding.small
                toggled: modelData.value === root.selected
                enabled: !modelData.warning
                opacity: 1
                onClicked: root.picked(modelData.value)

                property color colText: toggled ? Appearance.colors.colOnPrimary : enabled ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                Behavior on colText {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }

                contentItem: ColumnLayout {
                    spacing: 2
                    StyledText {
                        Layout.fillWidth: true
                        text: option.modelData.label
                        color: option.colText
                        elide: Text.ElideRight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: option.modelData.detail
                        color: option.colText
                        opacity: 0.7
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: option.modelData.warning
                        color: Appearance.colors.colError
                        wrapMode: Text.Wrap
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                }
            }
        }
    }
}
