import QtQuick
import QtQuick.Layouts
import qs.sdk

Popup {
    id: root

    onVisibleChanged: {
        if (visible && plugin.main && plugin.main.updateNotice.length > 0 && !plugin.main.loading && !plugin.main.updating)
            plugin.main.refresh();
    }

    PluginCard {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: plugin.s(16)
            spacing: plugin.s(10)

            RowLayout {
                Layout.fillWidth: true
                PluginText {
                    Layout.fillWidth: true
                    text: plugin.t("name", "Arch Updates")
                    font.bold: true
                    font.pixelSize: plugin.s(17)
                }
                PluginButton {
                    text: plugin.t("refresh", "Refresh")
                    enabled: plugin.main && !plugin.main.loading && !plugin.main.updating
                    onClicked: if (plugin.main) plugin.main.refresh()
                }
            }

            PluginText {
                Layout.fillWidth: true
                visible: plugin.main && plugin.main.status.length > 0
                text: plugin.main ? plugin.main.status : ""
                wrapMode: Text.Wrap
                opacity: 0.8
            }

            ListView {
                id: packageList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: plugin.s(4)
                model: plugin.main ? plugin.main.packages : []
                delegate: Rectangle {
                    required property var modelData
                    width: packageList.width
                    height: plugin.s(48)
                    radius: plugin.theme.borderRadius
                    color: plugin.theme.surface1

                    Column {
                        anchors.fill: parent
                        anchors.margins: plugin.s(8)
                        spacing: plugin.s(2)
                        PluginText {
                            width: parent.width
                            text: modelData.name
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        RowLayout {
                            width: parent.width
                            PluginText {
                                Layout.fillWidth: true
                                visible: modelData.current.length > 0
                                text: modelData.current.length > 0 ? modelData.current + "  →  " + modelData.next : ""
                                opacity: 0.7
                                font.pixelSize: plugin.s(11)
                                elide: Text.ElideRight
                            }
                            PluginText {
                                text: modelData.source
                                color: plugin.theme.subtext0
                                font.pixelSize: plugin.s(11)
                            }
                        }
                    }
                }

                PluginText {
                    anchors.centerIn: parent
                    visible: packageList.count === 0 && !(plugin.main && plugin.main.status.length > 0)
                    text: plugin.t("no_packages", "No packages to update")
                    opacity: 0.7
                }
            }

            RowLayout {
                Layout.fillWidth: true
                PluginText {
                    Layout.fillWidth: true
                    text: plugin.main ? String(plugin.main.packages.length) + " " + plugin.t("packages", "packages") : ""
                    opacity: 0.7
                }
                PluginButton {
                    text: plugin.main && plugin.main.updating ? plugin.t("updating", "Updating…") : plugin.t("update_all", "Update all")
                    enabled: plugin.main && plugin.main.packages.length > 0 && !plugin.main.updating && !plugin.main.loading && plugin.main.updateNotice.length === 0
                    onClicked: if (plugin.main) plugin.main.updateAll()
                }
            }
        }
    }
}
