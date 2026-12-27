import QtQuick
import qs.sdk

BarFace {
    id: root

    tooltip: plugin.t("bar_tooltip", "Click to view and update packages")
    onClicked: root.togglePopup("packages")

    Row {
        spacing: root.s(5)
        PluginIcon {
            text: "󰏖"
            font.pixelSize: root.s(14)
            anchors.verticalCenter: parent.verticalCenter
        }
        PluginText {
            text: plugin.main ? plugin.main.packages.length : "—"
            font.pixelSize: root.s(13)
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
