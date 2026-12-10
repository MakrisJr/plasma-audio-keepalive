/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // Parsed `audio-keepalive status`:
    // {enabled, active, health, error, level, minLevel, maxLevel,
    //  default: {name, description}, playingOn: {name, description} | null}
    property var info: null
    property string lastStatus: ""
    property bool helperMissing: false
    property string errorText: ""

    readonly property bool isOn: info !== null && info.enabled
    readonly property bool isFailing: isOn && info.health === "failing"

    // The helper is installed by install.sh; the executable engine runs
    // commands through a shell, so $HOME is expanded.
    readonly property string helper: '"$HOME/.local/bin/audio-keepalive"'

    Plasmoid.icon: "audio-headphones-symbolic"
    // Tucked into the system tray's hidden area unless something's wrong, or
    // while its popup is open (so it doesn't vanish from under the pointer).
    Plasmoid.status: root.isFailing ? PlasmaCore.Types.NeedsAttentionStatus
                   : root.expanded ? PlasmaCore.Types.ActiveStatus
                   : PlasmaCore.Types.PassiveStatus

    toolTipMainText: i18n("Audio Keep-Alive")
    toolTipSubText: {
        if (helperMissing)
            return i18n("Helper not installed");
        if (!isOn)
            return i18n("Off");
        if (isFailing)
            return i18n("Not working: %1", info.error);
        if (info.playingOn)
            return i18n("Keeping %1 awake", info.playingOn.description);
        return i18n("On, waiting for an audio output");
    }

    // --- running the helper -------------------------------------------------

    P5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []

        property var callbacks: ({})
        property int counter: 0

        function exec(args, callback) {
            // A unique trailing comment keeps identical commands from being
            // merged into one source while the first is still running.
            const cmd = root.helper + " " + args + " #" + (++counter);
            callbacks[cmd] = callback;
            connectSource(cmd);
        }

        onNewData: (source, data) => {
            disconnectSource(source);
            const callback = callbacks[source];
            delete callbacks[source];
            if (callback)
                callback(data["exit code"], data["stdout"] || "", data["stderr"] || "");
        }
    }

    function refresh() {
        executable.exec("status", (code, stdout, stderr) => {
            // 127: the shell couldn't find the helper.
            root.helperMissing = code === 127;
            if (code !== 0) {
                root.errorText = stderr.trim();
                return;
            }
            root.errorText = "";
            // Only update when something changed, so a slider being dragged
            // isn't reset under the pointer.
            if (stdout === root.lastStatus)
                return;
            try {
                root.info = JSON.parse(stdout);
                root.lastStatus = stdout;
            } catch (e) {
                root.errorText = String(e);
            }
        });
    }

    function run(args) {
        executable.exec(args, (code, stdout, stderr) => {
            root.errorText = code === 0 ? "" : stderr.trim();
            // Update even if nothing changed, so a switch or slider the user
            // moved snaps back when the change didn't take.
            root.lastStatus = "";
            root.refresh();
        });
    }

    Component.onCompleted: refresh()

    Timer {
        // Quick while the popup is open (default output changing, service
        // starting), slow otherwise (just the icon and tooltip).
        interval: root.expanded ? 2000 : 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    onExpandedChanged: {
        if (root.expanded)
            root.refresh();
    }

    // --- panel / tray icon --------------------------------------------------

    compactRepresentation: MouseArea {
        id: compact

        property bool wasExpanded: false

        hoverEnabled: true
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.icon
            active: compact.containsMouse
            opacity: root.isOn ? 1 : 0.5
        }

        Kirigami.Icon {
            // Warning badge while the noise keeps failing.
            anchors {
                right: parent.right
                bottom: parent.bottom
            }
            width: Math.round(parent.width * 0.5)
            height: width
            visible: root.isFailing
            source: "emblem-warning"
        }
    }

    // --- popup --------------------------------------------------------------

    fullRepresentation: PlasmaExtras.Representation {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight

        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            PlasmaExtras.Heading {
                anchors.fill: parent
                level: 1
                text: i18n("Audio Keep-Alive")
            }
        }

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            PlasmaExtras.PlaceholderMessage {
                Layout.fillWidth: true
                Layout.margins: Kirigami.Units.largeSpacing
                visible: root.helperMissing
                iconName: "dialog-warning"
                text: i18n("Helper not installed")
                explanation: i18n("Run install.sh from the plasma-audio-keepalive checkout.")
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.largeSpacing
                Layout.rightMargin: Kirigami.Units.largeSpacing
                Layout.topMargin: Kirigami.Units.largeSpacing
                // The level row below carries the bottom margin while it's shown.
                Layout.bottomMargin: root.isOn ? 0 : Kirigami.Units.largeSpacing
                visible: !root.helperMissing
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    Layout.alignment: Qt.AlignTop
                    source: "audio-headphones"
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        text: i18n("Keep the default output awake")
                        wrapMode: Text.Wrap
                    }
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        font: Kirigami.Theme.smallFont
                        color: root.isFailing ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                        opacity: root.isFailing ? 1 : 0.7
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        text: {
                            const s = root.info;
                            if (!s)
                                return "";
                            if (!s.enabled)
                                return i18n("Off. The default output is %1.", s.default.description);
                            if (s.health === "failing")
                                return s.error ? i18n("Keeps failing: %1", s.error) : i18n("Keeps failing to start");
                            if (s.active === "activating")
                                return i18n("Starting…");
                            if (s.playingOn)
                                return i18n("Playing faint noise on %1", s.playingOn.description);
                            return i18n("Waiting for an audio output");
                        }
                    }
                }

                PlasmaComponents3.Switch {
                    Layout.alignment: Qt.AlignTop
                    checked: root.isOn
                    enabled: root.info !== null
                    onToggled: root.run(checked ? "enable" : "disable")

                    Accessible.name: i18n("Keep the default output awake")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                // Line the slider up with the text, past the icon.
                Layout.leftMargin: Kirigami.Units.largeSpacing * 2 + Kirigami.Units.iconSizes.medium
                Layout.rightMargin: Kirigami.Units.largeSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                visible: root.isOn
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Label {
                    text: i18n("Level")
                    font: Kirigami.Theme.smallFont
                }

                PlasmaComponents3.Slider {
                    id: slider

                    Layout.fillWidth: true
                    from: root.info ? root.info.minLevel : 10
                    to: root.info ? root.info.maxLevel : 500
                    stepSize: 10
                    snapMode: PlasmaComponents3.Slider.SnapAlways
                    value: root.info ? root.info.level : 100
                    // Mouse drags and keyboard steps both land here; wait until
                    // they settle, since each change restarts the noise.
                    onMoved: applyTimer.restart()

                    Accessible.name: i18n("Noise level")
                }

                PlasmaComponents3.Label {
                    // Fixed width so the slider doesn't jump between 90% and 100%.
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 2.5
                    horizontalAlignment: Text.AlignRight
                    font: Kirigami.Theme.smallFont
                    text: i18nc("noise level, 100% is the default", "%1%", Math.round(slider.value))
                }

                PlasmaComponents3.ToolButton {
                    icon.name: "edit-reset"
                    // Keep its space when hidden so the slider doesn't resize.
                    opacity: Math.round(slider.value) !== 100 ? 1 : 0
                    enabled: opacity > 0
                    display: PlasmaComponents3.AbstractButton.IconOnly
                    text: i18n("Reset to 100%")
                    onClicked: {
                        slider.value = 100;
                        applyTimer.stop();
                        root.run("set-level 100");
                    }
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                    PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }

                Timer {
                    id: applyTimer
                    interval: 600
                    onTriggered: {
                        if (slider.pressed)
                            restart();
                        else
                            root.run("set-level " + Math.round(slider.value));
                    }
                }
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                Layout.margins: Kirigami.Units.largeSpacing
                visible: root.errorText !== "" && !root.helperMissing
                wrapMode: Text.Wrap
                color: Kirigami.Theme.negativeTextColor
                text: root.errorText
            }
        }
    }
}
