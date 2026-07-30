/*
    SPDX-FileCopyrightText: 2026 Joshua Ezenwa Carrasco
    SPDX-License-Identifier: MIT
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    readonly property string dbusPrefix: "timeout 5s qdbus6 --system com.yyl.hpmanager /com/yyl/hpmanager com.yyl.hpmanager."
    readonly property string queryCommand: dbusPrefix + "GetCoolingInfo"
    readonly property var coolingLevels: ["cool", "balanced", "performance", "max"]
    readonly property var coolingLabels: ["Frío", "Equilibrado", "Rendimiento", "MAX"]
    readonly property var coolingDescriptions: [
        "Reduce la carga térmica y deja que el firmware ajuste los ventiladores.",
        "Equilibra temperatura, ruido y rendimiento para uso diario.",
        "Usa la curva térmica de alto rendimiento administrada por OMEN.",
        "Fuerza ambos ventiladores a su velocidad máxima."
    ]

    property bool available: false
    property bool fanAvailable: false
    property bool thermalAvailable: false
    property bool busy: false
    property bool queryInFlight: false
    property string coolingLevel: "balanced"
    property string fanMode: "auto"
    property int selectedIndex: 1
    property int fan1Rpm: 0
    property int fan2Rpm: 0
    property int fan1MaxRpm: 6000
    property int fan2MaxRpm: 6000
    property string requestedLevel: ""
    property string activeCommand: ""
    property string errorMessage: ""

    readonly property bool maxFanEnabled: coolingLevel === "max"
    readonly property string selectedLevel: coolingLevels[
        Math.max(0, Math.min(coolingLevels.length - 1, selectedIndex))
    ]
    readonly property string selectedLabel: coolingLabels[
        Math.max(0, Math.min(coolingLabels.length - 1, selectedIndex))
    ]
    readonly property string selectedDescription: coolingDescriptions[
        Math.max(0, Math.min(coolingDescriptions.length - 1, selectedIndex))
    ]
    readonly property string iconName: {
        if (maxFanEnabled) {
            return "temperature-warm";
        }
        if (coolingLevel === "performance") {
            return "speedometer";
        }
        return coolingLevel === "cool"
            ? "temperature-cold"
            : "temperature-normal";
    }
    readonly property string statusText: {
        if (busy) {
            return "Aplicando " + levelLabel(requestedLevel) + "…";
        }
        if (!fanAvailable) {
            return "Control de ventiladores no disponible";
        }
        if (!thermalAvailable) {
            return "Reinicio necesario para activar los perfiles";
        }
        if (maxFanEnabled) {
            return "MAX Fan activado";
        }
        return "Perfil " + levelLabel(coolingLevel);
    }

    function levelIndex(level) {
        const index = coolingLevels.indexOf(level);
        return index >= 0 ? index : 1;
    }

    function levelLabel(level) {
        return coolingLabels[levelIndex(level)];
    }

    function refresh() {
        if (queryInFlight || busy) {
            return;
        }
        queryInFlight = true;
        commandSource.connectSource(queryCommand);
    }

    function setCoolingLevel(level) {
        if (!available || busy || coolingLevels.indexOf(level) < 0) {
            return;
        }
        requestedLevel = level;
        busy = true;
        errorMessage = "";
        activeCommand = dbusPrefix + "SetCoolingLevel " + level;
        commandSource.connectSource(activeCommand);
    }

    function commandSucceeded(data) {
        return data["exit code"] === 0 && data.stdout.trim() === "OK";
    }

    function finishAction() {
        busy = false;
        requestedLevel = "";
        activeCommand = "";
        Qt.callLater(root.refresh);
    }

    function handleQuery(data) {
        queryInFlight = false;

        if (data["exit code"] !== 0) {
            available = false;
            fanAvailable = false;
            thermalAvailable = false;
            errorMessage = "No se pudo conectar con el servicio de OMEN.";
            return;
        }

        try {
            const info = JSON.parse(data.stdout.trim());
            fanAvailable = info.fan_available === true;
            thermalAvailable = info.thermal_available === true;
            available = info.available === true;
            fanMode = String(info.fan_mode || "auto");
            coolingLevel = String(info.level || "balanced");

            if (!busy) {
                selectedIndex = levelIndex(coolingLevel);
            }

            const fans = info.fans || {};
            const fan1 = fans["1"] || {};
            const fan2 = fans["2"] || {};
            fan1Rpm = Number(fan1.current || 0);
            fan2Rpm = Number(fan2.current || 0);
            fan1MaxRpm = Number(fan1.max || 6000);
            fan2MaxRpm = Number(fan2.max || 6000);

            if (!fanAvailable) {
                errorMessage = "El controlador OMEN no expone ventiladores compatibles.";
            } else if (!thermalAvailable) {
                errorMessage = "Reinicia el equipo para cargar el controlador con los perfiles térmicos.";
            } else {
                errorMessage = "";
            }
        } catch (error) {
            available = false;
            errorMessage = "OMEN devolvió una respuesta que el widget no pudo interpretar.";
        }
    }

    function handleAction(data) {
        if (commandSucceeded(data)) {
            coolingLevel = requestedLevel;
            fanMode = requestedLevel === "max" ? "max" : "auto";
            selectedIndex = levelIndex(requestedLevel);
            available = true;
            errorMessage = "";
        } else {
            errorMessage = "No se pudo aplicar " + levelLabel(requestedLevel)
                + ". El nivel anterior continúa activo.";
        }
        finishAction();
    }

    Plasmoid.icon: iconName
    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground

    preferredRepresentation: compactRepresentation

    toolTipMainText: "OMEN Cooling"
    toolTipSubText: statusText

    onExpandedChanged: {
        if (expanded) {
            refresh();
        }
    }

    Component.onCompleted: refresh()

    Plasma5Support.DataSource {
        id: commandSource

        engine: "executable"

        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);

            if (sourceName === root.queryCommand) {
                root.handleQuery(data);
            } else if (sourceName === root.activeCommand) {
                root.handleAction(data);
            }
        }
    }

    Timer {
        interval: root.expanded ? 5000 : 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    compactRepresentation: QQC2.ToolButton {
        id: compactButton

        icon.name: root.iconName
        display: QQC2.AbstractButton.IconOnly
        flat: true

        Accessible.name: "OMEN Cooling"
        Accessible.description: root.statusText

        onClicked: root.expanded = !root.expanded

        QQC2.ToolTip.visible: hovered
        QQC2.ToolTip.text: root.statusText

        Rectangle {
            width: Kirigami.Units.smallSpacing * 2
            height: width
            radius: width / 2
            color: {
                if (!root.available) {
                    return Kirigami.Theme.negativeTextColor;
                }
                if (root.maxFanEnabled) {
                    return Kirigami.Theme.neutralTextColor;
                }
                return root.coolingLevel === "performance"
                    ? Kirigami.Theme.highlightColor
                    : Kirigami.Theme.positiveTextColor;
            }
            border.width: 1
            border.color: Kirigami.Theme.backgroundColor

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Kirigami.Units.smallSpacing
        }
    }

    fullRepresentation: Item {
        implicitWidth: Kirigami.Units.gridUnit * 19
        implicitHeight: content.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: content

            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    source: root.iconName
                    Layout.preferredWidth: Kirigami.Units.iconSizes.large
                    Layout.preferredHeight: Kirigami.Units.iconSizes.large
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Kirigami.Heading {
                        Layout.fillWidth: true
                        level: 3
                        text: "OMEN Cooling"
                        elide: Text.ElideRight
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: root.statusText
                        color: root.maxFanEnabled
                            ? Kirigami.Theme.neutralTextColor
                            : Kirigami.Theme.textColor
                        elide: Text.ElideRight
                    }
                }

                QQC2.BusyIndicator {
                    visible: root.busy || root.queryInFlight
                    running: visible
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                }
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Kirigami.Units.largeSpacing
                rowSpacing: Kirigami.Units.smallSpacing

                QQC2.Label {
                    text: "Ventilador CPU"
                    color: Kirigami.Theme.disabledTextColor
                }

                QQC2.Label {
                    Layout.alignment: Qt.AlignRight
                    text: root.fan1Rpm > 0 ? root.fan1Rpm + " RPM" : "—"
                    font.weight: Font.DemiBold
                }

                QQC2.Label {
                    text: "Ventilador GPU"
                    color: Kirigami.Theme.disabledTextColor
                }

                QQC2.Label {
                    Layout.alignment: Qt.AlignRight
                    text: root.fan2Rpm > 0 ? root.fan2Rpm + " RPM" : "—"
                    font.weight: Font.DemiBold
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                visible: root.errorMessage.length > 0
                text: root.errorMessage
                color: Kirigami.Theme.negativeTextColor
                wrapMode: Text.WordWrap
                Accessible.role: Accessible.AlertMessage
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true

                Kirigami.Heading {
                    Layout.fillWidth: true
                    level: 4
                    text: "Nivel de refrigeración"
                }

                QQC2.Label {
                    text: root.selectedLabel
                    font.weight: Font.DemiBold
                }
            }

            QQC2.Slider {
                id: coolingSlider

                Layout.fillWidth: true
                from: 0
                to: 3
                stepSize: 1
                snapMode: QQC2.Slider.SnapAlways
                value: root.selectedIndex
                enabled: root.available && !root.busy

                Accessible.name: "Nivel de refrigeración OMEN"
                Accessible.description: "Selecciona Frío, Equilibrado, Rendimiento o MAX"

                onMoved: root.selectedIndex = Math.round(value)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: root.coolingLabels

                    delegate: QQC2.Label {
                        required property int index
                        required property string modelData

                        Layout.fillWidth: true
                        text: modelData
                        horizontalAlignment: index === 0
                            ? Text.AlignLeft
                            : (index === root.coolingLabels.length - 1
                                ? Text.AlignRight
                                : Text.AlignHCenter)
                        color: root.selectedIndex === index
                            ? Kirigami.Theme.highlightColor
                            : Kirigami.Theme.disabledTextColor
                        font.weight: root.selectedIndex === index ? Font.DemiBold : Font.Normal
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                text: root.selectedDescription
                color: Kirigami.Theme.disabledTextColor
                wrapMode: Text.WordWrap
            }

            QQC2.Button {
                Layout.fillWidth: true
                enabled: root.available
                    && !root.busy
                    && root.selectedLevel !== root.coolingLevel
                text: root.busy
                    ? "Aplicando…"
                    : (root.selectedLevel === root.coolingLevel
                        ? "Nivel activo: " + root.selectedLabel
                        : "Aplicar " + root.selectedLabel)
                icon.name: root.selectedLevel === "max"
                    ? "temperature-warm"
                    : "dialog-ok-apply"

                Accessible.description: "Aplica el nivel " + root.selectedLabel

                onClicked: root.setCoolingLevel(root.selectedLevel)
            }

            QQC2.Label {
                Layout.fillWidth: true
                text: "Los tres primeros niveles usan curvas dinámicas del firmware; MAX fuerza la velocidad máxima. No se fijan RPM inseguras."
                color: Kirigami.Theme.neutralTextColor
                wrapMode: Text.WordWrap
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }
    }
}
