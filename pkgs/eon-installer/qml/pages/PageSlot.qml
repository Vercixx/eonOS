import QtQuick
import qs
import qs.modules.common

Item {
    id: root

    required property int index
    readonly property int offset: index - Installer.page

    width: parent.width
    height: parent.height
    x: offset * 48
    opacity: offset === 0 ? 1 : 0
    visible: opacity > 0
    enabled: offset === 0

    Behavior on x {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
}
