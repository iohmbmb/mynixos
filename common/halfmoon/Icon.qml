import QtQuick
import QtQuick.Shapes

Item {
    id: icon

    property string name: ""
    property color color: Theme.text
    property real size: 18

    readonly property var paths: ({
        apps: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z",
        back: "M18 6l-8 6 8 6zM6 6v12",
        bat: "M3 8h15v8H3zM21 11v2M6 11v2M9 11v2M12 11v2",
        bell: "M6 17V11a6 6 0 0 1 12 0v6l1.5 1.5H4.5zM10 21h4",
        bolt: "M13 3L5 14h6l-1 7 8-11h-6z",
        bt: "M7 7l10 10-5 4V3l5 4L7 17",
        cal: "M4 6h16v14H4zM4 10h16M8 3v4M16 3v4",
        calc: "M5 3h14v18H5zM8 7h8M8 12h.01M12 12h.01M16 12h.01M8 16h.01M12 16h.01M16 16h.01",
        chat: "M4 5h16v11H10l-4 4v-4H4z",
        chip: "M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4",
        clip: "M8 5H5v16h14V5h-3M8 3h8v4H8z",
        cloud: "M7 18a4.5 4.5 0 1 1 .8-8.9A6 6 0 0 1 19 11.5a3.3 3.3 0 0 1-.5 6.5z",
        cup: "M5 9h12v5a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5zM17 10h1.5a2 2 0 0 1 0 5H17M9 3v3M13 3v3",
        down: "M6 9l6 6 6-6",
        eye: "M2.5 12C5 7.5 8.3 5.5 12 5.5s7 2 9.5 6.5c-2.5 4.5-5.8 6.5-9.5 6.5S5 16.5 2.5 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z",
        eyeOff: "M2.5 12C5 7.5 8.3 5.5 12 5.5s7 2 9.5 6.5c-2.5 4.5-5.8 6.5-9.5 6.5S5 16.5 2.5 12zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6zM4 3l16 18",
        file: "M3 6h6l2 2h10v11H3z",
        flake: "M12 3v18M4.2 7.5l15.6 9M19.8 7.5l-15.6 9",
        focus: "M12 3.5a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17zM12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z",
        fwd: "M6 6l8 6-8 6zM18 6v12",
        gear: "M4 7h9M17 7h3M4 17h3M11 17h9M15 4.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5zM9 14.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z",
        grid: "M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z",
        head: "M4 15v-3a8 8 0 0 1 16 0v3M4 14h3v6H5a1 1 0 0 1-1-1zM20 14h-3v6h2a1 1 0 0 0 1-1z",
        image: "M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4",
        key: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 8a2 2 0 0 0-1 3.7V16h2v-4.3A2 2 0 0 0 12 8z",
        keys: "M3 6h18v12H3zM6.5 9.5h.01M10 9.5h.01M14 9.5h.01M17.5 9.5h.01M6.5 12.2h.01M10 12.2h.01M14 12.2h.01M17.5 12.2h.01M8.5 15h7",
        leaf: "M5 19C5 9 11 5 20 4c0 10-5 15-13 14M5 20c2-5 5-8 9-10",
        light: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M18.7 5.3l-1.4 1.4M6.7 17.3l-1.4 1.4",
        lock: "M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3",
        mic: "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21",
        micOff: "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M4 3l16 18",
        minus: "M5 12h14",
        moon: "M20 14.5A8.5 8.5 0 1 1 9.5 4a7 7 0 0 0 10.5 10.5z",
        music: "M9 18V5l11-2v13M9 18a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0zM20 16a2.5 2.5 0 1 1-5 0 2.5 2.5 0 0 1 5 0z",
        mute: "M6 17V11a6 6 0 0 1 9-5.2M18 11v6l1.5 1.5H8M10 21h4M4 4l16 16",
        news: "M4 5h13v14H6a2 2 0 0 1-2-2zM17 10h3v7a2 2 0 0 1-2 2h-1M8 9.5h5M8 14.5h5",
        next: "M9 5l7 7-7 7",
        note: "M6 3h9l4 4v14H6zM9 11h7M9 15h7",
        offline: "M2 9a15 15 0 0 1 20 0M5.5 12.8a10 10 0 0 1 13 0M12 20h.01M4 3l16 18",
        out: "M10 4H5v16h5M14 8l4 4-4 4M9 12h9",
        pause: "M8 5v14M16 5v14",
        phone: "M8 3h8a1.5 1.5 0 0 1 1.5 1.5v15A1.5 1.5 0 0 1 16 21H8a1.5 1.5 0 0 1-1.5-1.5v-15A1.5 1.5 0 0 1 8 3zM11 18h2",
        pin: "M12 21s7-6 7-11a7 7 0 0 0-14 0c0 5 7 11 7 11zM12 8a2 2 0 1 0 0 4 2 2 0 0 0 0-4z",
        play: "M8 5l11 7-11 7z",
        print: "M7 9V3.5h10V9M7 17.5H4.5v-6A2.5 2.5 0 0 1 7 9h10a2.5 2.5 0 0 1 2.5 2.5v6H17M7 14.5h10v6H7z",
        plug: "M9 3v5M15 3v5M6 8h12v4a6 6 0 0 1-12 0zM12 18v3",
        plus: "M12 5v14M5 12h14",
        power: "M12 3v9M7 6.5a8 8 0 1 0 10 0",
        prev: "M15 5l-7 7 7 7",
        rain: "M7 15a4 4 0 1 1 .7-7.9A5.5 5.5 0 0 1 18 9a3 3 0 0 1 0 6zM9 18.5l-1 2M13 18.5l-1 2M17 18.5l-1 2",
        rec: "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z",
        restart: "M19 12a7 7 0 1 1-2.5-5.4M19 3v5h-5",
        screen: "M3 4h18v12H3zM9 20h6M12 16v4",
        search: "M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM16 16l5 5",
        send: "M5 12h14M13 6l6 6-6 6",
        snow: "M7 15a4 4 0 1 1 .7-7.9A5.5 5.5 0 0 1 18 9a3 3 0 0 1 0 6zM8 19h.01M12 21h.01M16 19h.01",
        sound: "M4 9.5v5h3.5L12 18.5V5.5L7.5 9.5zM15.5 9a4 4 0 0 1 0 6M18.3 6.5a8 8 0 0 1 0 11",
        soundOff: "M4 9.5v5h3.5L12 18.5V5.5L7.5 9.5zM16 9.5l5 5M21 9.5l-5 5",
        spark: "M12 3l2.2 6.8L21 12l-6.8 2.2L12 21l-2.2-6.8L3 12l6.8-2.2z",
        speaker: "M4 9.5v5h3.5L12 18.5V5.5L7.5 9.5zM15.5 9a4 4 0 0 1 0 6M18.3 6.5a8 8 0 0 1 0 11",
        stop: "M7 7h10v10H7z",
        sun: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M18.7 5.3l-1.4 1.4M6.7 17.3l-1.4 1.4",
        term: "M4 5h16v14H4zM7 9l3 3-3 3M12 15h4",
        unlock: "M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 6.7-1.4",
        user: "M12 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM4.5 20a7.5 7.5 0 0 1 15 0",
        wifi: "M2 9a15 15 0 0 1 20 0M5.5 12.8a10 10 0 0 1 13 0M9 16.5a5 5 0 0 1 6 0M12 20h.01",
        win: "M3 5h18v14H3zM3 9h18",
        wired: "M9 3h6v5H9zM12 8v4M5 16v-4h14v4M3 16h4v5H3zM17 16h4v5h-4z",
        x: "M6 6l12 12M18 6L6 18"
    })

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: icon.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: icon.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: icon.paths[icon.name] ?? "" }
        }
    }
}
