// Use Qt bindings to keep the selection and preview synchronized.
import QtQuick 2.1
// Silica supplies the standard accept and cancel gestures.
import Sailfish.Silica 1.0
// The shared picker lives alongside the battery renderer.
import "../components"

// A separate page lets the user cancel without changing the stored swatch.
Dialog
{
    id: dialog
    // An unchanged selection is also a valid result.
    canAccept: true

    // The caller passes the existing color here.
    property string color
    // MainPage reads this result only when the dialog is accepted.
    property string selectedColor

    // Make the controls reachable on a short or rotated screen.
    SilicaFlickable
    {
        id: flick

        anchors.fill: parent
        // Include both the dialog header and the editor in the scroll range.
        contentHeight: dialogHeader.height + col.height
        width: parent.width

        // Show a scroll hint when the picker exceeds the available height.
        VerticalScrollDecorator { flickable: flick }

        // Start with an explanation of what the gesture accepts.
        DialogHeader
        {
            id: dialogHeader
            acceptText: qsTr("Select color")
            // Return to the normal Sailfish action label after the initial hint.
            Timer
            {
                // The delay is in milliseconds.
                interval: 2500
                running: true
                // Restore the localized default rather than hard-coding it.
                onTriggered: dialogHeader.acceptText = dialogHeader.defaultAcceptText
            }
        }

        // Place the picker below the header.
        Column
        {
            id: col
            // Reserve room for theme padding.
            width: parent.width - Theme.paddingLarge
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: dialogHeader.bottom

            // Use the color editor originally contributed by kimmoli.
            ColorSelector
            {
                // Start in continuous color mode rather than the preset grid.
                isColorWheel: true
                // Initialize the preview with the swatch selected in settings.
                previewColor: dialog.color
                // Keep the output property current while the dialog is open.
                onSelectedColorChanged: dialog.selectedColor = selectedColor
            }
        }
    }
}
