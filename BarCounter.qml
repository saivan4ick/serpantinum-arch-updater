import QtQuick
import qs.sdk

BarFace {
    id: root

    tooltip: plugin.t("bar_tooltip", "Click to view and update packages")
    onClicked: root.togglePopup("packages")

    Column {
        spacing: root.s(5)
        anchors.centerIn: parent
        PluginIcon {
            text: "󰏖"
            font.pixelSize: root.s(14)
            anchors.horizontalCenter: parent.horizontalCenter
        }
        PluginText {
            text: plugin.main ? plugin.main.packages.length : "—"
            font.pixelSize: root.s(13)
            font.bold: true
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
}
