import QtQuick
import QtMultimedia

// One silent, looping video. Kept in its own file: if video support is
// missing, only this part fails and you can still log in.
Item {
    id: root
    property string file: ""
    property bool ready: false        // stays true when the video starts over
    signal failed()

    MediaPlayer {
        id: player
        source: root.file !== "" ? "file://" + root.file.split("/").map(encodeURIComponent).join("/") : ""
        videoOutput: screen
        loops: MediaPlayer.Infinite
        onSourceChanged: {
            root.ready = false;
            if (root.file !== "")
                play();
        }
        onPositionChanged: if (position > 0) root.ready = true
        onErrorOccurred: (error, text) => {
            console.warn("Video:", root.file, text);
            root.failed();
        }
    }
    VideoOutput {
        id: screen
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
    Component.onCompleted: if (file !== "") player.play()
}
