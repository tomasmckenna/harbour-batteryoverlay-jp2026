// Use Qt Quick for property bindings and layout.
import QtQuick 2.1
// Use the same controls as the Sailfish Settings application.
import Sailfish.Silica 1.0
// Load the shared charge-limit reader and reusable color rows.
import "../components"

// The settings page writes preferences that overlay.qml observes.
Page {
    id: page
    // Expose a stable object name to Qt tools.
    objectName: "mainPage"

    // Show the actual charging limit in the switch description.
    ChargeLimit { id: chargeLimit }

    // Wait for the local or remote overlay to announce itself.
    property bool overlayRunning: false
    // The helper is the C++ object registered by showSettings().
    Connections {
        target: helper
        // A positive reply enables the Close overlay action.
        onOverlayRunning: {
            // This diagnostic also helps distinguish local and remote launch problems.
            console.log("Received overlay pong")
            // The pull-down label is bound to this flag.
            overlayRunning = true
        }
    }

    // Allow the full settings list to scroll on smaller displays.
    SilicaFlickable {
        id: flick
        // Use the available page area as the viewport.
        anchors.fill: page
        // Hidden controls are excluded from the column’s natural height.
        contentHeight: content.height

        // Pull down from the top of settings to reach actions and credits.
        PullDownMenu {
            // Use a single action for both starting and closing the overlay.
            MenuItem {
                text: overlayRunning ? "Close overlay" : "Start overlay"
                onClicked: {
                    // Update the displayed state immediately when the user requests closure.
                    if (overlayRunning) {
                        overlayRunning = false
                        // The helper decides whether the bar belongs to this process.
                        helper.closeOverlay()
                    }
                    else {
                        // The native start path checks the shared lock before drawing.
                        helper.startOverlay()
                    }
                }
            }

            // Keep About on the same navigation stack as settings.
            MenuItem {
                text: "About"
                // Resolve the page relative to this file so it also works in a staged install.
                onClicked: pageStack.push(Qt.resolvedUrl("AboutPage.qml"))
            }
        }

        // Stack visible settings in their display order.
        Column {
            id: content
            width: parent.width

            // The page header scrolls with the controls.
            PageHeader {
                title: "Battery Overlay"
            }

            // The daemon reads this preference once at login.
            TextSwitch {
                text: "Start automatically"
                description: "Show the battery bar when you sign in. Use the pull-down menu to start or close it now."
                enabled: !!configuration
                checked: configuration ? configuration.autostart : true
                onClicked: configuration.autostart = checked
            }

            // Choose between automatic rotation and a fixed screen edge.
            TextSwitch {
                text: "Follow orientation"
                // Use the saved value once configuration initialization has finished.
                checked: configuration ? configuration.followOrientation : false
                // Save the state after the switch has toggled.
                onClicked: configuration.followOrientation = checked
            }

            // Keep the battery line below the standard pull-down affordance.
            Slider {
                width: parent.width
                label: "Top offset"
                minimumValue: 0
                maximumValue: 20
                stepSize: 1
                value: configuration ? configuration.topOffset : 10
                valueText: Math.round(value) + " px"
                onReleased: configuration.topOffset = Math.round(value)
            }

            // The camera option only makes sense on a display with a cutout.
            TextSwitch {
                visible: Screen.hasCutouts
                text: "Follow notch"
                description: "Curve the top bar around the camera. Turn off to leave a gap."
                // A new JP26 installation follows the camera by default.
                checked: configuration ? configuration.followNotch : true
                // The bar recomputes its geometry when this preference changes.
                onClicked: configuration.followNotch = checked
            }

            // Increasing side trim moves both bends toward the camera.
            Slider {
                // Hide calibration when the user deliberately leaves a gap.
                visible: Screen.hasCutouts && configuration && configuration.followNotch
                width: parent.width
                label: "Notch side trim"
                // Zero keeps the original untrimmed horizontal placement.
                minimumValue: 0
                // Allow adjustment beyond the original 20 px limit.
                maximumValue: 60
                // Whole pixels keep the calibration repeatable.
                stepSize: 1
                // Use a tighter fit for fresh installs and preserve saved values.
                value: configuration ? configuration.notchSideTrim : 24
                // Include units so this value is distinct from battery percentages.
                valueText: Math.round(value) + " px"
                // Commit once after dragging to avoid rapid configuration writes.
                onReleased: configuration.notchSideTrim = Math.round(value)
            }

            // The bottom adjustment controls the depth of the curve.
            Slider {
                visible: Screen.hasCutouts && configuration && configuration.followNotch
                width: parent.width
                label: "Notch bottom trim"
                minimumValue: 0
                maximumValue: 20
                // Use the same one-pixel increments as the side control.
                stepSize: 1
                // The original JP26 calibration lifts the bottom by two pixels.
                value: configuration ? configuration.notchBottomTrim : 2
                valueText: Math.round(value) + " px"
                // Write only the vertical adjustment.
                onReleased: configuration.notchBottomTrim = Math.round(value)
            }

            // The fixed edge selector disappears while following orientation.
            ComboBox {
                id: fixedOrientationCombo
                visible: !configuration.followOrientation
                label: "Fixed orientation:"
                // Keep this order synchronized with the quarter-turn calculation in overlay.qml.
                menu: ContextMenu {
                    MenuItem { text: "top" }
                    MenuItem { text: "right" }
                    MenuItem { text: "bottom" }
                    MenuItem { text: "left" }
                }
                // Save the numeric position rather than the displayed English text.
                onCurrentIndexChanged: configuration.fixedOrientation = currentIndex
            }

            // The charging limit belongs to Sailfish. This switch only controls its appearance.
            TextSwitch {
                text: "Show charging limit"
                // Explain the detected maximum or tell the user why no third section appears.
                description: chargeLimit.maximum < 100
                             ? "Sailfish limits charging to " + chargeLimit.maximum + "%. The unused range above it has its own color."
                             : "No charging limit detected. The color applies when a limit is active."
                checked: configuration ? configuration.showChargeLimit : true
                // Disabling this passes a 100 percent maximum to the renderer.
                onClicked: configuration.showChargeLimit = checked
            }

            // Allow the cap swatch even when the ordinary colors follow the theme.
            ColorItem {
                title: "Above-limit color"
                visible: configuration && configuration.showChargeLimit
                // Use neutral gray until preferences have loaded.
                selectedColor: configuration ? configuration.limitColor : "#909090"
                onClicked: {
                    // Open a copy of the current limit color in the picker.
                    var dialog = pageStack.push(Qt.resolvedUrl("ColorDialog.qml"), {"color": configuration.limitColor})
                    // Cancel leaves the saved color alone.
                    dialog.accepted.connect(function() {
                        // Persist the accepted color, including its alpha byte.
                        configuration.limitColor = dialog.selectedColor
                    })
                }
            }

            // The original visibility test includes the selected percentage.
            Slider {
                width: parent.width
                label: "Show at or below"
                // A minimum of one still allows a nearly empty battery warning.
                minimumValue: 1
                // At 100 the overlay remains visible at any charge.
                maximumValue: 100
                value: configuration ? configuration.threshold : 100
                valueText: parseInt(value) + "%"
                // Store the integer displayed in the slider.
                onReleased: configuration.threshold = parseInt(value)
            }

            // Thickness is measured perpendicular to the selected edge.
            Slider {
                width: parent.width
                label: "Line height"
                // Allow a one-pixel line without permitting a zero-width stroke.
                minimumValue: 1
                maximumValue: 20
                value: configuration ? configuration.lineHeight : 5
                valueText: parseInt(value) + "px"
                // Changing thickness also recomputes the notch shoulders.
                onReleased: configuration.lineHeight = parseInt(value)
            }

            // Global opacity is multiplied by each color’s own alpha.
            Slider {
                width: parent.width
                label: "Global opacity"
                minimumValue: 1
                maximumValue: 100
                value: configuration ? configuration.opacityPercentage : 50
                valueText: parseInt(value) + "%"
                // The renderer converts this percentage to the Qt opacity range.
                onReleased: configuration.opacityPercentage = parseInt(value)
            }

            // Use theme colors for the charged and uncharged sections.
            TextSwitch {
                text: "Use system colors"
                checked: configuration ? configuration.useSystemColors : false
                // Switch palettes without erasing any custom swatches.
                onClicked: configuration.useSystemColors = checked
            }

            // This softens the line across its thickness without starting an animation.
            TextSwitch {
                text: "Apply gradient opacity fade"
                checked: configuration ? configuration.gradientOpacity : true
                onClicked: configuration.gradientOpacity = checked
            }

            // Choose the normal color for the battery level already reached.
            ColorItem {
                title: "Charged color"
                selectedColor: configuration.normalChargedColor
                visible: !configuration.useSystemColors

                onClicked: {
                    // Open a copy of the current normal filled color in the picker.
                    var dialog = pageStack.push(Qt.resolvedUrl("ColorDialog.qml"), {"color": configuration.normalChargedColor})
                    // Cancel leaves the saved color alone.
                    dialog.accepted.connect(function() {
                        // Persist the accepted color, including its alpha byte.
                        configuration.normalChargedColor = dialog.selectedColor
                    })
                }
            }

            // Choose the normal color for the range still available.
            ColorItem {
                title: "Uncharged color"
                selectedColor: configuration.normalUnchangedColor
                visible: !configuration.useSystemColors

                onClicked: {
                    // Open a copy of the current normal remaining color in the picker.
                    var dialog = pageStack.push(Qt.resolvedUrl("ColorDialog.qml"), {"color": configuration.normalUnchangedColor})
                    // Cancel leaves the saved color alone.
                    dialog.accepted.connect(function() {
                        // Persist the accepted color, including its alpha byte.
                        configuration.normalUnchangedColor = dialog.selectedColor
                    })
                }
            }

            // The charging palette applies only while the battery actually charges.
            TextSwitch {
                text: "Different colors for charging status"
                checked: configuration ? configuration.displayChargingStatus : false
                onClicked: configuration.displayChargingStatus = checked
            }

            // Customize the filled section of the charging palette.
            ColorItem {
                title: "Charged color (charging)"
                selectedColor: configuration.chargingChargedColor
                visible: !configuration.useSystemColors && configuration.displayChargingStatus

                onClicked: {
                    // Open a copy of the current charging filled color in the picker.
                    var dialog = pageStack.push(Qt.resolvedUrl("ColorDialog.qml"), {"color": configuration.chargingChargedColor})
                    // Cancel leaves the saved color alone.
                    dialog.accepted.connect(function() {
                        // Persist the accepted color, including its alpha byte.
                        configuration.chargingChargedColor = dialog.selectedColor
                    })
                }
            }

            // Customize capacity still available during charging.
            ColorItem {
                title: "Uncharged color (charging)"
                selectedColor: configuration.chargingUnchargedColor
                visible: !configuration.useSystemColors && configuration.displayChargingStatus

                onClicked: {
                    // Open a copy of the current charging remaining color in the picker.
                    var dialog = pageStack.push(Qt.resolvedUrl("ColorDialog.qml"), {"color": configuration.chargingUnchargedColor})
                    // Cancel leaves the saved color alone.
                    dialog.accepted.connect(function() {
                        // Persist the accepted color, including its alpha byte.
                        configuration.chargingUnchargedColor = dialog.selectedColor
                    })
                }
            }
        }
    }

    // The configuration reference is initially empty, so early bindings use fallbacks.
    property QtObject configuration
    // Wait for the page and its controls before restoring the selected edge.
    Component.onCompleted: {
        // This quoted component is evaluated as QML. Match the names and defaults in overlay.qml.
        configuration = Qt.createQmlObject("import org.nemomobile.configuration 1.0;" +
        "ConfigurationGroup {
            path: \"/apps/harbour-battery-overlay\"
            property string limitColor: \"#909090\"
            property bool autostart: true
            property bool showChargeLimit: true
            property bool followNotch: true
            property int topOffset: 10
            property int notchSideTrim: 24
            property int notchBottomTrim: 2
            property bool followOrientation: false
            property int lineHeight: 5
            property int opacityPercentage: 50
            property string normalChargedColor: \"green\"
            property string normalUnchangedColor: \"red\"
            property string chargingChargedColor: \"cyan\"
            property string chargingUnchargedColor: \"blue\"
            property bool useSystemColors: false
            property bool displayChargingStatus: false
            property int fixedOrientation: 0
            property bool gradientOpacity: true
            property int threshold: 100
        }", page)

        // Set the combo directly. Newer Silica releases have no private _updating flag.
        fixedOrientationCombo.currentIndex = configuration.fixedOrientation

        // Request status after connecting the signal handler above.
        helper.checkOverlay();
    }
}
