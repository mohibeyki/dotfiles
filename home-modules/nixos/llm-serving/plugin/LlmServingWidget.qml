pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets
import "."

PluginComponent {
    id: root

    property var overrides: ({})
    property int openPopouts: 0

    readonly property var settings: Object.assign({
        "pillStats": [],
        "popoutStats": [],
        "pollSeconds": 2,
        "statsWhenStopped": false
    }, pluginData, overrides)
    readonly property var model: Backend.currentModel ?? Backend.failedModel
    readonly property string status: model ? Backend.stateOf(model.key) : "inactive"
    readonly property color accent: {
        if (status === "failed")
            return Backend.errorColor;
        if (status === "activating" || status === "deactivating")
            return Backend.warningColor;
        return model ? Theme.primary : Theme.widgetIconColor;
    }
    readonly property var pillStats: Backend.currentModel || settings.statsWhenStopped ? Backend.statKinds.filter(k => settings.pillStats.includes(k.value)) : []
    readonly property bool needsGpu: pillStats.length > 0 || openPopouts > 0
    property bool holdsGpu: false

    function syncGpu() {
        if (needsGpu === holdsGpu)
            return;
        holdsGpu = needsGpu;
        Backend.gpuViewers += needsGpu ? 1 : -1;
    }

    function configureBackend() {
        if (!pluginData.models)
            return;
        Backend.nvidiaSmi = pluginData.nvidiaSmi;
        Backend.pollSeconds = settings.pollSeconds;
        if (JSON.stringify(Backend.models) !== JSON.stringify(pluginData.models))
            Backend.models = pluginData.models;
    }

    function loadOverrides() {
        if (pluginService && pluginId)
            overrides = Object.assign({}, pluginService.loadPluginState(pluginId, "settings", {}));
    }

    function saveSetting(key, value) {
        overrides = Object.assign({}, overrides, {
            [key]: value
        });
        pluginService?.savePluginState(pluginId, "settings", overrides);
    }

    function resetSettings() {
        overrides = {};
        pluginService?.removePluginStateKey(pluginId, "settings");
    }

    function start(target) {
        pluginService?.savePluginState(pluginId, "lastModel", target.key);
        Backend.start(target);
    }

    function toggleLastModel() {
        if (Backend.currentModel) {
            Backend.stop(Backend.currentModel);
            return;
        }
        const last = pluginService?.loadPluginState(pluginId, "lastModel", "");
        const target = Backend.models.find(m => m.key === last) ?? Backend.models[0];
        if (target)
            start(target);
    }

    onNeedsGpuChanged: syncGpu()
    onSettingsChanged: configureBackend()
    onPluginServiceChanged: loadOverrides()
    onPluginIdChanged: loadOverrides()
    Component.onCompleted: {
        loadOverrides();
        configureBackend();
        syncGpu();
    }
    Component.onDestruction: {
        if (holdsGpu)
            Backend.gpuViewers -= 1;
    }

    Connections {
        target: root.pluginService
        function onPluginStateChanged(changedId) {
            if (changedId === root.pluginId)
                root.loadOverrides();
        }
    }

    popoutWidth: 420
    pillMiddleClickAction: () => toggleLastModel()

    readonly property string iconName: status === "failed" ? "error" : (model?.icon ?? "neurology")

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS

            Row {
                spacing: Theme.spacingXS
                anchors.verticalCenter: parent.verticalCenter

                ModelIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: root.iconName
                    size: root.iconSize
                    color: root.accent
                    pulsing: root.status === "activating"
                }

                StyledText {
                    visible: root.model !== null
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.status === "failed" ? root.model.label + " failed" : (root.model?.label ?? "")
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    color: root.status === "failed" ? Backend.errorColor : Theme.widgetTextColor
                }
            }

            Repeater {
                model: root.pillStats

                StatReadout {
                    required property var modelData

                    kind: modelData
                    y: ((parent?.height ?? height) - height) / 2
                }
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            ModelIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: root.iconName
                size: root.iconSize
                color: root.accent
                pulsing: root.status === "activating"
            }

            Repeater {
                model: root.pillStats

                StatReadout {
                    required property var modelData

                    kind: modelData
                    vertical: true
                    x: ((parent?.width ?? width) - width) / 2
                }
            }
        }
    }

    popoutContent: Component {
        PopoutComponent {
            id: popout

            property bool showSettings: false
            property bool counted: false
            readonly property bool shown: parentPopout?.shouldBeVisible ?? false

            function count(wanted) {
                if (wanted === counted)
                    return;
                counted = wanted;
                root.openPopouts += wanted ? 1 : -1;
                Backend.popoutViewers += wanted ? 1 : -1;
            }

            onShownChanged: count(shown)
            Component.onCompleted: count(shown)
            Component.onDestruction: count(false)

            headerText: showSettings ? "Display settings" : "Local models"
            detailsText: {
                if (showSettings)
                    return "Saved on this computer";
                const current = Backend.currentModel;
                if (!current)
                    return "No model is running.";
                switch (Backend.stateOf(current.key)) {
                case "active":
                    return current.label + " is ready";
                case "deactivating":
                    return current.label + " is stopping";
                default:
                    return current.label + " is starting";
                }
            }
            headerActions: Component {
                DIconButton {
                    iconName: popout.showSettings ? "arrow_back" : "tune"
                    onClicked: popout.showSettings = !popout.showSettings
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingS

                Repeater {
                    model: popout.showSettings ? [] : Backend.models

                    ModelCard {
                        required property var modelData

                        model: modelData
                        width: parent.width
                        onStartRequested: root.start(modelData)
                        onStopRequested: Backend.stop(modelData)
                    }
                }

                GpuPanel {
                    visible: !popout.showSettings && shownStats.length > 0
                    width: parent.width
                    shownStats: root.settings.popoutStats
                }

                SettingsSection {
                    visible: popout.showSettings
                    width: parent.width
                    settings: root.settings
                    customized: Object.keys(root.overrides).length > 0
                    onChanged: (key, value) => root.saveSetting(key, value)
                    onResetRequested: root.resetSettings()
                }
            }
        }
    }
}
