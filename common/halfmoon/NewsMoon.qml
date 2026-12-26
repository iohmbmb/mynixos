import QtQuick

// Nival reads the paper in the moon, which fills as you read along. When you
// are done it puts the paper away.
MoonPhase {
    id: root
    Mascot {
        id: pal
        visible: Pal.there
        size: root.size * 0.6
        pose: "stand"
        mood: News.stories.length === 0 ? "sleep" : News.left === 0 ? "happy" : "ready"
        x: Math.round((root.size - width) / 2)
        y: Math.round(root.size * 0.53 - height / 2)
    }
    Newspaper {
        visible: Pal.there && News.left > 0
        wide: true
        cell: pal.cell
        x: pal.x + 5 * cell
        y: pal.y + 18 * cell
    }
}
