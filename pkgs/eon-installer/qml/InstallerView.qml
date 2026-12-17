pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.pages

Rectangle {
    id: root

    readonly property int lastFormPage: 4
    readonly property bool canNext: [
        true,
        Installer.disk.length > 0,
        Installer.usernameValid && Installer.passwordValid && Installer.hostnameValid,
        Installer.timezone.length > 0 && Installer.locale.length > 0 && Installer.keyboard.length > 0,
        Installer.online && Installer.eraseConfirmed
    ][Installer.page] ?? false

    function next() {
        if (!canNext)
            return;
        if (Installer.page === lastFormPage)
            Installer.start();
        Installer.page++;
    }

    color: Appearance.m3colors.m3background

    ColumnLayout {
        anchors {
            fill: parent
            margins: 24
        }
        spacing: 16

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            PageSlot {
                index: 0
                WelcomePage { anchors.fill: parent }
            }
            PageSlot {
                index: 1
                DiskPage { anchors.fill: parent }
            }
            PageSlot {
                index: 2
                AccountPage { anchors.fill: parent }
            }
            PageSlot {
                index: 3
                RegionPage { anchors.fill: parent }
            }
            PageSlot {
                index: 4
                SummaryPage { anchors.fill: parent }
            }
            PageSlot {
                index: 5
                ProgressPage { anchors.fill: parent }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            RippleButton {
                implicitHeight: 44
                horizontalPadding: 20
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colLayer1
                visible: Installer.page > 0 && Installer.page <= root.lastFormPage
                onClicked: Installer.page--
                contentItem: StyledText {
                    text: "Back"
                    color: Appearance.colors.colOnLayer1
                }
            }

            Item {
                Layout.fillWidth: true
            }

            RippleButton {
                id: primaryButton
                readonly property bool inProgress: Installer.page > root.lastFormPage
                readonly property bool closing: inProgress && !Installer.running
                readonly property bool destructive: Installer.page === root.lastFormPage

                implicitHeight: 44
                horizontalPadding: 24
                buttonRadius: Appearance.rounding.full
                enabled: inProgress ? closing : root.canNext
                opacity: enabled ? 1 : 0.4
                visible: !inProgress || closing
                colBackground: destructive ? Appearance.colors.colError : Appearance.colors.colPrimary
                colBackgroundHover: destructive ? Appearance.colors.colErrorHover : Appearance.colors.colPrimaryHover
                colRipple: destructive ? Appearance.colors.colErrorActive : Appearance.colors.colPrimaryActive
                onClicked: {
                    if (!inProgress)
                        root.next();
                    else if (Installer.finished)
                        Installer.reboot();
                    else
                        Qt.quit();
                }

                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                contentItem: StyledText {
                    text: primaryButton.closing ? (Installer.finished ? "Restart" : "Close")
                        : primaryButton.destructive ? "Erase disk and install"
                        : "Next"
                    color: primaryButton.destructive ? Appearance.colors.colOnError : Appearance.colors.colOnPrimary
                    animateChange: true
                }
            }
        }
    }
}
