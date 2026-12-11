import QtQuick

// A logo aparece girando e crescendo; depois o nome sobe logo abaixo.
Rectangle {
    color: "#0f1624"
    property int stage

    Image {
        id: logo
        source: "logo.svg"
        sourceSize: Qt.size(160, 160)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -50
        opacity: 0
        scale: 0.2
        rotation: -120
    }
    Text {
        id: name
        text: "Bem-vindo ao ArOS"
        color: "#f5f4ef"
        font.pixelSize: 40
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: logo.bottom
        anchors.topMargin: 28
        opacity: 0
        transform: Translate { id: slide; y: 20 }
    }
    SequentialAnimation {
        running: true
        ParallelAnimation {
            NumberAnimation { target: logo; property: "opacity"; to: 1; duration: 600 }
            NumberAnimation { target: logo; property: "scale"; to: 1; duration: 900; easing.type: Easing.OutBack }
            NumberAnimation { target: logo; property: "rotation"; to: 0; duration: 900; easing.type: Easing.OutCubic }
        }
        ParallelAnimation {
            NumberAnimation { target: name; property: "opacity"; to: 1; duration: 500 }
            NumberAnimation { target: slide; property: "y"; to: 0; duration: 500; easing.type: Easing.OutCubic }
        }
    }
}
