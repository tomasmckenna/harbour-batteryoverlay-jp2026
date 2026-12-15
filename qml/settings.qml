// Load the basic Qt Quick types.
import QtQuick 2.1
// Silica provides the Sailfish application window and page stack.
import Sailfish.Silica 1.0
// Make the settings, color dialog and About pages available by name.
import "pages"

// This is the interactive window. The transparent overlay has its own QML engine.
ApplicationWindow
{
    // Construct the settings page when the window opens.
    initialPage: Component { MainPage { } }
    // Show the small settings cover in the Sailfish app switcher.
    cover: Qt.resolvedUrl("cover/CoverPage.qml")

    // The original color selector reads this shared grid of preset colors.
    property var colors : [ "#ff0080", "#ff0000", "#ff8000", "#ffff00", "#00ff00",
                            "#00ff80", "#00ffff", "#0000ff", "#8000ff", "#ff00ff",
                            "#000000", "#ffffff" ]

    // Refresh overlay status when returning to the app or leaving it.
    onApplicationActiveChanged: helper.checkOverlay()
}


