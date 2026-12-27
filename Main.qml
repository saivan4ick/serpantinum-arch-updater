import QtQuick
import Quickshell
import qs.sdk

PluginMain {
    id: root

    property var packages: []
    property string status: ""
    property bool loading: false
    property bool updating: false
    property bool pacmanFailed: false
    property bool pacmanUnavailable: false
    property bool yayFailed: false
    property bool yayUnavailable: false
    property bool checkFailed: false
    property bool pacmanChecked: false
    property bool yayChecked: false
    property double lastCheck: 0
    property string updateNotice: ""

    function parsePackages(output, source) {
        return output.trim().split("\n").filter(line => line.length > 0 && !line.includes("[ignored]")).map(line => {
            const match = line.match(/^(.+?)\s+([^\s]+)\s+->\s+([^\s]+)$/);
            return match
                ? { name: match[1], current: match[2], next: match[3], source: source }
                : { name: line, current: "", next: "", source: source };
        });
    }

    function commandUnavailable(exitCode, stderr) {
        const error = (stderr || "").toLowerCase();
        return exitCode === -1 || exitCode === 127 || error.includes("not found") || error.includes("no such file");
    }

    function finishCheck() {
        loading = false;
        lastCheck = Date.now();
        if (updateNotice.length > 0)
            status = updateNotice;
        else if (pacmanUnavailable || pacmanFailed || yayUnavailable || yayFailed)
            status = pacmanUnavailable && yayUnavailable
                ? plugin.t("pacman_yay_missing", "Could not check updates. Install pacman-contrib for repository updates and yay for AUR updates.")
                : pacmanUnavailable
                    ? plugin.t("pacman_missing", "Could not check repository updates. Install pacman-contrib and check your network connection.")
                    : pacmanFailed
                        ? plugin.t("pacman_check_error", "Could not check repository updates. Install pacman-contrib and check your network connection.")
                        : yayUnavailable
                            ? plugin.t("yay_missing", "Could not check AUR updates. Install yay to include AUR packages.")
                            : plugin.t("yay_check_error", "Could not check AUR updates. Check yay and your network connection.");
        else if (packages.length === 0)
            status = plugin.t("up_to_date", "System is up to date");
        else
            status = "";
    }

    function refresh(keepUpdateNotice) {
        if (loading || updating) return;
        if (!keepUpdateNotice) updateNotice = "";
        loading = true;
        pacmanFailed = false;
        pacmanUnavailable = false;
        yayFailed = false;
        yayUnavailable = false;
        checkFailed = false;
        pacmanChecked = false;
        yayChecked = false;
        status = plugin.t("checking", "Checking pacman and AUR updates…");
        let foundPackages = [];
        function finishSourceChecks() {
            if (!root.pacmanChecked || !root.yayChecked) return;
            root.packages = foundPackages;
            root.checkFailed = (root.pacmanFailed || root.pacmanUnavailable)
                && (root.yayFailed || root.yayUnavailable);
            root.finishCheck();
        }
        const pacmanRequest = plugin.exec(["checkupdates"], (exitCode, stdout, stderr) => {
            root.pacmanUnavailable = root.commandUnavailable(exitCode, stderr);
            root.pacmanFailed = exitCode !== 0 && exitCode !== 2;
            if (!root.pacmanFailed) foundPackages = foundPackages.concat(root.parsePackages(stdout || "", "pacman"));
            root.pacmanChecked = true;
            finishSourceChecks();
        });
        const yayRequest = plugin.exec(["yay", "-Qua"], (yayExit, yayStdout, yayStderr) => {
            root.yayUnavailable = root.commandUnavailable(yayExit, yayStderr);
            root.yayFailed = yayExit !== 0 && yayExit !== 1 && !root.yayUnavailable;
            if (!root.yayFailed && !root.yayUnavailable)
                foundPackages = foundPackages.concat(root.parsePackages(yayStdout || "", "AUR"));
            root.yayChecked = true;
            finishSourceChecks();
        });
        if (yayRequest === false) {
            yayFailed = true;
            yayChecked = true;
            finishSourceChecks();
        }
        if (pacmanRequest === false) {
            pacmanFailed = true;
            pacmanChecked = true;
            finishSourceChecks();
        }
    }

    function updateAll() {
        if (updating || packages.length === 0) return;
        updating = true;
        updateNotice = plugin.t("update_started", "Update started in the terminal. Review prompts and results there.");
        status = plugin.t("updating", "Updating repository and AUR packages…");
        const terminalRequest = plugin.exec(["sh", "-lc", "for t in \"${TERMINAL:-}\" kitty alacritty foot wezterm gnome-terminal konsole xterm; do [ -n \"$t\" ] || continue; command -v \"$t\" 2>/dev/null && exit 0; done; exit 1"], (exitCode, stdout, stderr) => {
            const terminal = (stdout || "").trim().split("\n")[0];
            if (exitCode !== 0 || !terminal) {
                root.updating = false;
                root.updateNotice = "";
                root.status = plugin.t("terminal_missing", "No supported terminal found. Set $TERMINAL or install kitty, alacritty, foot, wezterm, gnome-terminal, konsole, or xterm.");
                return;
            }
            const command = root.yayUnavailable
                ? "sudo pacman -Syu"
                : "yay -Syu";
            const script = command + "; result=$?; echo; if [ $result -eq 0 ]; then echo 'Update completed.'; else echo \"Update failed (exit code $result).\"; fi; serpantinum plugin ipc archupdater.packages refresh; echo 'Press any key to close this terminal.'; IFS= read -r -n 1 _; exit $result";
            let args;
            if (terminal.endsWith("kitty")) args = [terminal, "--title", "Arch Updates", "bash", "-lc", script];
            else if (["gnome-terminal"].some(name => terminal.endsWith(name))) args = [terminal, "--", "bash", "-lc", script];
            else args = [terminal, "-e", "bash", "-lc", script];
            Quickshell.execDetached(args);
            root.updating = false;
            root.updateNotice = plugin.t("update_started", "Update started in the terminal. Review prompts and results there.");
            root.status = root.updateNotice;
        });
        if (terminalRequest === false) {
            updating = false;
            updateNotice = "";
            status = plugin.t("command_permission_error", "Permission to run update commands was denied.");
        }
    }

    Timer {
        interval: 3 * 60 * 60 * 1000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Ipc {
        function refresh() { root.refresh(); }
        function updateAll() { root.updateAll(); }
        function status(): string { return root.status; }
    }

    Component.onCompleted: refresh()
}
