import QtQuick
import Quickshell.Services.UPower

Column {
    id: root
    width: 328
    spacing: 8

    readonly property var battery: UPower.displayDevice

    function span(seconds) {
        const m = Math.round(seconds / 60);
        return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min";
    }
    readonly property string note: {
        if (!battery) return "";
        if (battery.timeToEmpty > 0) return span(battery.timeToEmpty) + " left";
        if (battery.timeToFull > 0) return span(battery.timeToFull) + " until full";
        return UPower.onBattery ? "On battery" : "Plugged in";
    }

    Item {
        width: parent.width
        height: 52
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: UPower.onBattery ? "bat" : "plug"
            size: 38
        }
        Label {
            x: 50
            mono: true
            font.pixelSize: Theme.px(26)
            font.weight: Font.DemiBold
            text: Math.round((root.battery?.percentage ?? 0) * 100) + "%"
        }
        Label {
            x: 50
            y: 32
            text: root.note
            color: Theme.dim
        }
    }
    Heading { text: "Power mode" }
    Row {
        spacing: 8
        Tile {
            width: 104
            icon: "leaf"
            text: "Saver"
            active: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
        Tile {
            width: 104
            icon: "cup"
            text: "Balanced"
            active: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        Tile {
            width: 104
            icon: "bolt"
            text: "Fast"
            opacity: PowerProfiles.hasPerformanceProfile ? 1 : 0.4
            active: PowerProfiles.profile === PowerProfile.Performance
            onClicked: if (PowerProfiles.hasPerformanceProfile) PowerProfiles.profile = PowerProfile.Performance
        }
    }
    TextButton {
        width: parent.width
        height: 36
        size: 13
        text: "Sleep and lock"
        onClicked: {
            Ui.close();
            Ui.sleepWindow = true;
        }
    }
}
