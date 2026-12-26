import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0d1321"

            Image {
                anchors.fill: parent
                source: "welcome.png"
                fillMode: Image.PreserveAspectCrop
            }
        }
    }
}
