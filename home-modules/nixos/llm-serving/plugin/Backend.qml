pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common

Singleton {
    id: root

    property var models: []
    property string nvidiaSmi: ""
    property int pollSeconds: 2

    property var states: ({})
    property var startedAt: ({})
    property var failureReasons: ({})

    property var gpu: null
    property var usageHistory: []
    property var vramHistory: []
    property real lastSampleAt: 0

    property int gpuViewers: 0
    property int popoutViewers: 0

    property var queuedActions: []
    property int actionGeneration: 0

    // Some light themes keep the pale dark-mode error colour.
    readonly property color errorColor: Theme.isLightMode ? "#b3261e" : Theme.error
    readonly property color warningColor: Theme.isLightMode ? "#8a5000" : Theme.warning
    readonly property int historyLength: 60
    readonly property var statKinds: [
        {
            "value": "usage",
            "label": "GPU",
            "icon": "speed"
        },
        {
            "value": "vram",
            "label": "VRAM",
            "icon": "memory"
        },
        {
            "value": "temperature",
            "label": "Temp",
            "icon": "thermostat"
        },
        {
            "value": "power",
            "label": "Power",
            "icon": "bolt"
        }
    ]

    readonly property var currentModel: models.find(m => isBusy(m.key)) ?? models.find(m => stateOf(m.key) === "deactivating") ?? null
    readonly property var failedModel: models.find(m => stateOf(m.key) === "failed") ?? null
    readonly property bool transitioning: models.some(m => ["activating", "deactivating"].includes(stateOf(m.key)))

    function stateOf(key) {
        return states[key] ?? "inactive";
    }

    function isBusy(key) {
        return ["active", "activating", "reloading"].includes(stateOf(key));
    }

    function statText(kind, compact) {
        if (!gpu)
            return "–";
        switch (kind) {
        case "usage":
            return Math.round(gpu.usage) + (compact ? "" : "%");
        case "vram":
            return Math.round(gpu.memoryUsed / gpu.memoryTotal * 100) + (compact ? "" : "%");
        case "temperature":
            return Math.round(gpu.temperature) + "°";
        case "power":
            return Math.round(gpu.power) + (compact ? "" : " W");
        }
        return "";
    }

    function start(model) {
        const next = {};
        for (const other of models)
            next[other.key] = other.key === model.key ? "activating" : (isBusy(other.key) ? "deactivating" : stateOf(other.key));
        applyStates(next);
        runAction(["sh", "-c", "systemctl --user reset-failed \"$1\"; systemctl --user start --no-block \"$1\"", "sh", model.unit]);
    }

    function stop(model) {
        applyStates(Object.assign({}, states, {
            [model.key]: "deactivating"
        }));
        runAction(["systemctl", "--user", "stop", "--no-block", model.unit]);
    }

    // A state query from before an action would overwrite the state that the action sets.
    function runAction(command) {
        actionGeneration += 1;
        queuedActions = queuedActions.concat([command]);
        runNextAction();
    }

    function runNextAction() {
        if (actionProcess.running || queuedActions.length === 0)
            return;
        actionProcess.command = queuedActions[0];
        queuedActions = queuedActions.slice(1);
        actionProcess.running = true;
    }

    function refreshStates() {
        if (stateQuery.running || actionProcess.running || queuedActions.length > 0)
            return;
        stateQuery.generation = actionGeneration;
        stateQuery.running = true;
    }

    function finishAction() {
        runNextAction();
        refreshStates();
    }

    function applyStates(next) {
        const started = Object.assign({}, startedAt);
        for (const model of models) {
            const state = next[model.key];
            if (state === "activating" && stateOf(model.key) !== "activating")
                started[model.key] = Date.now();
            if (state === "failed" && stateOf(model.key) !== "failed")
                readFailureReason(model);
        }
        startedAt = started;
        states = next;
    }

    function parseStates(output) {
        const next = {};
        for (const block of output.trim().split("\n\n")) {
            const fields = {};
            for (const line of block.split("\n")) {
                const split = line.indexOf("=");
                fields[line.slice(0, split)] = line.slice(split + 1);
            }
            const model = models.find(m => m.unit === fields.Id);
            if (!model)
                continue;
            let state = fields.ActiveState;
            if (fields.Job && ["inactive", "failed"].includes(state))
                state = "activating";
            else if (fields.Job && state === "active")
                state = "deactivating";
            next[model.key] = state;
        }
        applyStates(next);
    }

    function readFailureReason(model) {
        reasonQueries.objectAt(models.indexOf(model)).running = true;
    }

    function addSample(line) {
        const fields = line.split(",").map(Number);
        if (fields.length < 4 || !(fields[2] > 0))
            return;
        const sample = {
            "usage": fields[0] || 0,
            "memoryUsed": fields[1],
            "memoryTotal": fields[2],
            "temperature": fields[3] || 0,
            "power": fields[4] || 0
        };
        const now = Date.now();
        const stale = now - lastSampleAt > pollSeconds * 5000;
        const append = (history, value) => (stale ? [] : history.slice(1 - historyLength)).concat([value]);
        usageHistory = append(usageHistory, sample.usage);
        vramHistory = append(vramHistory, sample.memoryUsed / sample.memoryTotal * 100);
        lastSampleAt = now;
        gpu = sample;
    }

    onPollSecondsChanged: samplerRestart.restart()
    Timer {
        id: samplerRetry
        interval: 5000
    }

    onGpuViewersChanged: {
        if (gpuViewers === 0)
            gpu = null;
    }

    Timer {
        id: samplerRestart
        interval: 200
    }

    Process {
        running: root.gpuViewers > 0 && !samplerRestart.running && !samplerRetry.running && root.nvidiaSmi !== ""
        onExited: {
            if (root.gpuViewers === 0 || samplerRestart.running)
                return;
            root.gpu = null;
            samplerRetry.restart();
        }
        command: [root.nvidiaSmi, "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw", "--format=csv,noheader,nounits", "--id=0", "--loop-ms=" + root.pollSeconds * 1000]
        stdout: SplitParser {
            onRead: line => root.addSample(line)
        }
    }

    Process {
        id: actionProcess
        onExited: Qt.callLater(root.finishAction)
    }

    Process {
        id: stateQuery

        property int generation: 0

        command: ["systemctl", "--user", "show", "--property=Id,ActiveState,Job"].concat(root.models.map(m => m.unit))
        stdout: StdioCollector {
            onStreamFinished: {
                if (stateQuery.generation === root.actionGeneration)
                    root.parseStates(text);
            }
        }
        onExited: {
            if (generation !== root.actionGeneration)
                Qt.callLater(root.refreshStates);
        }
    }

    Instantiator {
        id: reasonQueries

        model: root.models

        Process {
            id: reasonQuery

            required property var modelData

            command: ["journalctl", "--user", "_SYSTEMD_USER_UNIT=" + modelData.unit, "--lines=1", "--output=cat", "--quiet"]
            stdout: StdioCollector {
                onStreamFinished: root.failureReasons = Object.assign({}, root.failureReasons, {
                    [reasonQuery.modelData.key]: text.trim()
                })
            }
        }
    }

    Timer {
        id: poll
        interval: root.popoutViewers > 0 || root.transitioning ? 1000 : 3000
        running: root.models.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshStates()
    }
}
