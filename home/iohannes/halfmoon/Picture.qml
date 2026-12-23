import QtQuick

// A picture that fills its box, loaded no larger than needed.
Image {
    property real ratio: 1
    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    sourceSize.width: width * ratio
    sourceSize.height: height * ratio
}
