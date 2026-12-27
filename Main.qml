import QtQuick
import Quickshell.Io
import qs.sdk

PluginMain {
    id: root

    property var packages: []
    property string status: ""
    property bool loading: false
    property bool updating: false
    property bool pacmanFailed: false
    property bool yayFailed: false
    property bool yayUnavailable: false

    function parsePackages(output, source) {
        const lines = output.trim().split("\n").filter(line => line.length > 0);
        return lines.map(line => {
            const match = line.match(/^(.+?)\s+([^\s]+)\s+->\s+([^\s]+)$/);
            return match
                ? { name: match[1], current: match[2], next: match[3], source: source }
                : { name: line, current: "", next: "", source: source };
        });
    }

    function refresh() {
        if (loading || updating) return;
        loading = true;
        pacmanFailed = false;
        yayFailed = false;
        yayUnavailable = false;
        packages = [];
        status = plugin.t("checking", "Checking pacman and AUR updates…");
        pacmanCheck.running = true;
    }

    function updateAll() {
        if (updating || packages.length === 0) return;
        updating = true;
        status = plugin.t("updating", "Updating repository and AUR packages…");
        systemUpdate.running = true;
    }

    Process {
        id: pacmanCheck
        command: ["pacman", "-Qu"]
        stdout: StdioCollector { id: pacmanOutput }
        stderr: StdioCollector { id: pacmanError }
        onExited: (exitCode, exitStatus) => {
            // pacman -Qu returns 1 when there are no upgrades, with no error output.
            root.pacmanFailed = exitCode !== 0 && pacmanError.text.trim().length > 0;
            if (!root.pacmanFailed)
                root.packages = root.parsePackages(pacmanOutput.text, "pacman");
            yayCheck.running = true;
        }
    }

    Process {
        id: yayCheck
        command: ["yay", "-Qua"]
        stdout: StdioCollector { id: yayOutput }
        stderr: StdioCollector { id: yayError }
        onExited: (exitCode, exitStatus) => {
            // yay also returns 1 for an empty upgrade list. Treat only actual stderr as failure.
            root.yayFailed = exitCode !== 0 && yayError.text.trim().length > 0;
            root.yayUnavailable = exitCode === 127;
            if (!root.yayFailed)
                root.packages = root.packages.concat(root.parsePackages(yayOutput.text, "AUR"));
            root.loading = false;
            if (root.yayUnavailable)
                root.status = plugin.t("yay_missing", "Could not check AUR updates. Install yay to include AUR packages.");
            else if (root.yayFailed)
                root.status = plugin.t("yay_check_error", "Could not check AUR updates. Check yay and your network connection.");
            else if (root.pacmanFailed)
                root.status = plugin.t("pacman_check_error", "Could not check repository updates.");
            else if (root.packages.length === 0)
                root.status = plugin.t("up_to_date", "System is up to date");
            else
                root.status = "";
        }
    }

    Process {
        id: systemUpdate
        command: ["kitty", "--title", "Arch Updates", "sh", "-lc",
                  root.yayUnavailable
                    ? "sudo pacman -Syu --noconfirm"
                    : "yay -Syu --noconfirm"]
        onExited: (exitCode, exitStatus) => {
            root.updating = false;
            root.status = exitCode === 0
                ? plugin.t("update_done", "Update completed")
                : plugin.t("update_error", "Update failed; see the terminal for details");
            root.refresh();
        }
    }

    Ipc {
        function refresh() { root.refresh(); }
        function updateAll() { root.updateAll(); }
        function status(): string { return root.status; }
    }

    Component.onCompleted: refresh()
}
