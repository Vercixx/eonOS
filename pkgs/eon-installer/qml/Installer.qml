pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string backendOverride: Quickshell.env("EON_INSTALLER_BACKEND") ?? ""
    readonly property bool mock: backendOverride.length > 0
    // Technically speaking, system only uses abt 9GB
    // 32GB is a minimum to ensure users have headroom for their data
    // This should be the same in py backend
    readonly property real minDiskBytes: 32e9

    property int page: 0

    property string disk: ""
    property bool eraseConfirmed: false
    onDiskChanged: eraseConfirmed = false
    property string username: ""
    property string password: ""
    property string passwordConfirm: ""
    property string hostname: "eonos"
    property string timezone: "UTC"
    property string locale: "en_US.UTF-8"
    property string keyboard: "us"

    property var disks: []
    property var timezones: []
    property var locales: []
    property var keyboards: []

    property bool online: mock

    property var steps: []
    property var doneSteps: []
    property string currentStep: ""
    property string error: ""
    property bool running: false
    property bool finished: false
    readonly property ListModel log: ListModel {}

    readonly property bool usernameValid: /^[a-z_][a-z0-9_-]{0,31}$/.test(username)
    readonly property bool hostnameValid: /^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(hostname)
    readonly property bool passwordValid: password.length > 0 && password === passwordConfirm
    readonly property var diskEntry: disks.find(d => d.path === disk)
    readonly property string diskLabel: !diskEntry ? disk : diskEntry.label === diskEntry.path ? diskEntry.detail : `${diskEntry.label} (${diskEntry.detail})`

    function formatSize(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1000 && i < units.length - 1) {
            bytes /= 1000;
            i++;
        }
        return `${bytes.toFixed(i > 2 ? 1 : 0)} ${units[i]}`;
    }

    function hasMounts(dev) {
        return (dev.mountpoints ?? []).some(m => m !== null) || (dev.children ?? []).some(c => hasMounts(c));
    }

    function start() {
        steps = [];
        doneSteps = [];
        currentStep = "";
        error = "";
        finished = false;
        log.clear();
        running = true;
        installProc.running = true;
    }

    function handle(event) {
        if (event.steps) {
            steps = event.steps;
            return;
        }
        if (event.state === "start") {
            if (currentStep)
                doneSteps = [...doneSteps, currentStep];
            currentStep = event.step;
        } else if (event.state === "finished") {
            if (currentStep)
                doneSteps = [...doneSteps, currentStep];
            currentStep = "";
            finished = true;
        } else if (event.state === "error") {
            error = event.msg || "Installation failed";
        }
    }

    function reboot() {
        if (mock)
            Qt.quit();
        else
            Quickshell.execDetached(["systemctl", "reboot"]);
    }

    Process {
        running: true
        command: ["lsblk", "-J", "-b", "-o", "PATH,SIZE,MODEL,TYPE,RO,MOUNTPOINTS"]
        stdout: StdioCollector {
            onStreamFinished: {
                const devices = JSON.parse(text).blockdevices ?? [];
                root.disks = devices
                    .filter(d => d.type === "disk" && !d.ro && (root.mock || !root.hasMounts(d)))
                    .map(d => ({
                        path: d.path,
                        label: `${d.model?.trim() || d.path}`,
                        detail: `${d.path} · ${root.formatSize(d.size)}`,
                        warning: d.size < root.minDiskBytes ? `eonOS cannot be installed on this disk. ${root.minDiskBytes / 1e9} GB of space is required.` : ""
                    }));
            }
        }
    }

    Timer {
        running: !root.mock && !root.running && root.page < 5
        interval: 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: connectivityProc.running = true
    }

    Process {
        id: connectivityProc
        command: ["nmcli", "networking", "connectivity", "check"]
        stdout: StdioCollector {
            onStreamFinished: root.online = text.trim() === "full"
        }
    }

    Process {
        running: true
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: root.timezones = text.split("\n").filter(l => l.length > 0)
        }
    }

    Process {
        running: true
        command: ["localectl", "list-x11-keymap-layouts"]
        stdout: StdioCollector {
            onStreamFinished: root.keyboards = text.split("\n").filter(l => l.length > 0)
        }
    }

    FileView {
        path: "/usr/share/i18n/SUPPORTED"
        onLoaded: root.locales = text().split("\n").filter(l => l.endsWith(" UTF-8")).map(l => l.split(" ")[0])
    }

    Process {
        id: installProc
        command: root.mock ? [root.backendOverride] : ["sudo", "-n", "/usr/lib/eon-installer/eon_install.py"]
        stdinEnabled: true
        onStarted: write(JSON.stringify({
            disk: root.disk,
            username: root.username,
            password: root.password,
            hostname: root.hostname,
            timezone: root.timezone,
            locale: root.locale,
            keyboard: root.keyboard
        }) + "\n")
        stdout: SplitParser {
            onRead: data => {
                try {
                    root.handle(JSON.parse(data));
                } catch (e) {
                    console.warn(`eon-installer: unparsable backend line: ${data}`);
                }
            }
        }
        stderr: SplitParser {
            onRead: data => {
                const line = data.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/\s+$/, "").split("\r").pop();
                if (line.length === 0)
                    return;
                root.log.append({ line });
            }
        }
        onExited: (exitCode, exitStatus) => {
            root.running = false;
            if (exitCode !== 0 && !root.error)
                root.error = `Installer backend exited with code ${exitCode}`;
        }
    }
}
