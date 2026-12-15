// Qt Quick supplies the swatch rectangle.
import QtQuick 2.1
// Silica supplies the pressable row and theme colors.
import Sailfish.Silica 1.0

// Let the caller handle taps anywhere on the row.
BackgroundItem {
    // Match the height of a compact settings item.
    height: Theme.itemSizeSmall

    // The caller supplies the name of the section being edited.
    property string title
    // Accept a named color or a hexadecimal value with opacity.
    property string selectedColor

    // Place the description at the leading edge.
    Label {
        anchors {
            left: parent.left
            // Use the same inset as other settings labels.
            leftMargin: Theme.paddingLarge
            verticalCenter: parent.verticalCenter
        }
        // Use the theme’s pressed state for touch feedback.
        color: parent.down ? Theme.highlightColor : Theme.primaryColor
        // Keep the text within the width offered by the parent.
        width: Math.min(implicitWidth + Theme.paddingMedium, parent.width)
        // Fade the end of long text instead of wrapping to another row.
        truncationMode: TruncationMode.Fade
        // Display the name given by MainPage.
        text: title
    }

    // Preview the saved color at the opposite edge.
    Rectangle {
        anchors {
            right: parent.right
            // Mirror the inset of the title.
            rightMargin: Theme.paddingLarge
            verticalCenter: parent.verticalCenter
        }
        // Leave a small vertical gap between adjacent swatches.
        height: parent.height - Theme.paddingSmall
        width: Theme.itemSizeLarge
        // Soften the corners without changing the color area’s position.
        radius: 10
        // Let Qt interpret any alpha byte stored with the color.
        color: selectedColor
    }
}
