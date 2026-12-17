//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import QtQuick
import QtQuick.Controls
import qs.services

ApplicationWindow {
    visible: true
    title: "Install eonOS"
    minimumWidth: 700
    minimumHeight: 520
    width: 900
    height: 640
    onClosing: close => {
        if (Installer.running)
            close.accepted = false;
        else
            Qt.quit();
    }

    Component.onCompleted: MaterialThemeLoader.reapplyTheme()

    InstallerView {
        anchors.fill: parent
    }
}
