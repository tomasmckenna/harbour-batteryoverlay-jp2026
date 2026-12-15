// Qt Quick supplies the cover scene.
import QtQuick 2.1
// Use the standard Sailfish app-switcher components.
import Sailfish.Silica 1.0

// The cover represents settings, not another battery bar.
CoverBackground {
    // Use the platform’s placeholder layout for the title.
    CoverPlaceholder {
        // Break the title into short lines so it fits the small cover.
        text: "Battery\nOverlay\nSettings"
    }
}
