pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var palettes: ({
        Graphite:  { pill: "#27282C", panel: "#1F2023", raised: "#323338", deep: "#141517", accent: "#E9DECC", ink: "#17181A", dim: "#ADA9A2", off: "#66645F", text: "#F2EFEA", second: "#9FB4C2", warn: "#D99C8C" },
        Aubergine: { pill: "#2C2136", panel: "#231B2B", raised: "#3B2D47", deep: "#17111C", accent: "#E6BCCB", ink: "#20151F", dim: "#B9AABF", off: "#715F7A", text: "#F4EEF4", second: "#AFADE6", warn: "#E3A58C" },
        Pine:      { pill: "#212E28", panel: "#1A2420", raised: "#2C3D35", deep: "#111815", accent: "#CDDCBB", ink: "#141D18", dim: "#A8B8AD", off: "#5D7066", text: "#EEF3ED", second: "#96C2BA", warn: "#DDA98B" },
        Midnight:  { pill: "#202A37", panel: "#1A212B", raised: "#2C3746", deep: "#10151C", accent: "#C3D4E6", ink: "#131A23", dim: "#A6B3C2", off: "#5C6A7A", text: "#EEF2F6", second: "#8FC1D9", warn: "#DBA291" },
        Ember:     { pill: "#2B211C", panel: "#231B17", raised: "#3D2F28", deep: "#17110E", accent: "#EDC4A2", ink: "#22170F", dim: "#BBA99D", off: "#75645A", text: "#F6EFEA", second: "#B3BFA6", warn: "#E29A88" },
        Bordeaux:  { pill: "#2D1D22", panel: "#24181C", raised: "#40292F", deep: "#180F12", accent: "#EBBDB9", ink: "#241316", dim: "#BDA6AA", off: "#775F65", text: "#F6EEEF", second: "#B4B2D6", warn: "#E5A77F" }
    })
    // The greeter puts a frame of its video here, to match colours to it.
    property string picture: ""
    readonly property var names: Object.keys(palettes)

    // Builds a dark palette from the strongest colour in the wallpaper.
    function fromWallpaper(colours) {
        let best = null;
        let top = 0;
        for (let i = 0; i < colours.length; i++) {
            const c = colours[i];
            const s = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.5) * 1.6);
            if (s > top) {
                top = s;
                best = c;
            }
        }
        if (!best || top < 0.1 || best.hslHue < 0)
            return palettes.Graphite;
        const h = best.hslHue;
        const s = 0.1 + 0.13 * Math.min(1, best.hslSaturation);
        return {
            pill: Qt.hsla(h, s, 0.165, 1),
            panel: Qt.hsla(h, s, 0.125, 1),
            raised: Qt.hsla(h, s, 0.215, 1),
            deep: Qt.hsla(h, s, 0.075, 1),
            accent: Qt.hsla(h, 0.35 + 0.3 * Math.min(1, best.hslSaturation), 0.83, 1),
            ink: Qt.hsla(h, 0.25, 0.1, 1),
            dim: Qt.hsla(h, 0.1, 0.71, 1),
            off: Qt.hsla(h, 0.09, 0.42, 1),
            text: Qt.hsla(h, 0.2, 0.95, 1),
            second: Qt.hsla((h + 0.45) % 1, 0.35, 0.73, 1),
            warn: Qt.hsla(0.035, 0.6, 0.72, 1)
        };
    }

    readonly property var current: Settings.match && quantizer.colors.length > 0
        ? fromWallpaper(quantizer.colors)
        : palettes[Settings.palette] ?? palettes.Graphite

    property color pill: current.pill
    property color panel: current.panel
    property color raised: current.raised
    property color deep: current.deep
    property color accent: current.accent
    property color ink: current.ink
    property color dim: current.dim
    property color off: current.off
    property color text: current.text
    property color second: current.second
    property color warn: current.warn

    component Fade: ColorAnimation { duration: 450; easing.type: Easing.OutCubic }
    Behavior on pill { Fade {} }
    Behavior on panel { Fade {} }
    Behavior on raised { Fade {} }
    Behavior on deep { Fade {} }
    Behavior on accent { Fade {} }
    Behavior on ink { Fade {} }
    Behavior on dim { Fade {} }
    Behavior on off { Fade {} }
    Behavior on text { Fade {} }
    Behavior on second { Fade {} }
    Behavior on warn { Fade {} }

    ColorQuantizer {
        id: quantizer
        source: root.picture !== "" ? "file://" + root.picture : Wallpapers.current !== "" ? "file://" + Wallpapers.current : ""
        depth: 4
        rescaleSize: 64
    }

    // Every text size goes through here, so "textScale" changes them all.
    function px(size) { return Math.round(size * Config.textScale); }

    // Shared measurements.
    readonly property int barTop: 8
    readonly property int pillHeight: 35
    readonly property int barBottom: 43
    readonly property int reserved: 44
}
