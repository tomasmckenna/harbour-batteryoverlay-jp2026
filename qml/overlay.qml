// Qt Quick supplies the scene, bindings and animation primitives.
import QtQuick 2.1
// Silica supplies the physical screen geometry, colors and prompt controls.
import Sailfish.Silica 1.0
// ContextKit delivers battery changes without an application polling loop.
import org.freedesktop.contextkit 1.0
// Qt Sensors supplies orientation readings when automatic rotation is enabled.
import QtSensors 5.0
// Load the local bar and charging limit components.
import "components"

// The view itself covers the display. Only the battery strip normally paints pixels.
Item {
    id: root

    // Keep the scene in the screen’s native coordinates.
    width: Screen.width
    height: Screen.height
    // The threshold is inclusive. At 100 the overlay remains visible at full charge.
    visible: battery.chargePercentage <= configuration.threshold

    // Observe the same charging policy that the settings page describes.
    ChargeLimit { id: chargeLimit }

    // Connect the signal exposed by ViewHelper to the original removal prompt.
    Connections {
        target: viewHelper
        // The Store reported a package event that the helper treats as removal.
        onApplicationRemoval: {
            // The opacity behavior below fades the prompt in.
            removalOverlay.opacity = 1.0
        }
    }

    // Rotate one container so the drawing math can always use a horizontal path.
    Item {
        id: rotationItem

        // Keep the center fixed while width and height exchange roles.
        anchors.centerIn: root
        // Side edges run along the physical height of the phone.
        width: orientationSensor.angle % 180 == 0 ? Screen.width : Screen.height
        // Use the other dimension for the depth of the rotated scene.
        height: orientationSensor.angle % 180 == 0 ? Screen.height : Screen.width
        // Rotate the children around the center of this item.
        rotation: orientationSensor.angle

        // Apply the global percentage after drawing the individual color alphas.
        opacity: configuration.opacityPercentage / 100.0

        // The right and bottom presets need a reversed fill direction.
        property bool inverted: !configuration.followOrientation && (configuration.fixedOrientation == 1
                                                                     || configuration.fixedOrientation == 2)

        // The same renderer handles straight edges, a gap and a filled curve.
        NotchBar {
            // Span the entire edge selected above.
            width: parent.width
            // Reserve the Silica menu strip on the physical top edge only.
            readonly property bool atTop: rotationItem.rotation % 360 === 0
            y: atTop ? configuration.topOffset : 0
            // Once below the cutout, the full width is available again.
            cutout: atTop && Screen.hasCutouts && y < Screen.topCutout.y + Screen.topCutout.height
                    ? Screen.topCutout : Qt.rect(0, 0, 0, 0)
            // Choose whether the path goes around the cutout or skips it.
            curved: configuration.followNotch
            // Both shoulders receive the same horizontal adjustment in pixels.
            sideTrim: configuration.notchSideTrim
            // Shorten the bend independently of its sides.
            bottomTrim: configuration.notchBottomTrim
            // The renderer mirrors its local coordinates when required.
            inverted: rotationItem.inverted
            // Passing 100 suppresses the above-limit color without changing system policy.
            limit: configuration.showChargeLimit ? chargeLimit.maximum : 100
            // Line height is a pixel count rather than a percentage.
            thickness: configuration.lineHeight
            // Keep the actual charge independent of the maximum charging setting.
            percentage: battery.chargePercentage
            // The third swatch is shared by charging and discharging modes.
            capped: configuration.limitColor
            // The active palette supplies the used portion.
            filled: configuration.chargedColor
            // The remaining chargeable portion has a separate color.
            empty: configuration.unchargedColor
            // Fade is a spatial effect and needs no repeating timer.
            fade: configuration.gradientOpacity
        }
    }

    // Normally invisible and disabled. This area belongs to the removal prompt.
    MouseArea {
        id: removalOverlay

        // Allow dismissal outside the central panel once the prompt is active.
        anchors.fill: parent
        // Wait until the fade completes before accepting input.
        enabled: opacity == 1.0
        onEnabledChanged: {
            // Normal overlay operation intentionally leaves the input region empty.
            if (enabled)
                // Request touches over the full screen only for the removal flow.
                viewHelper.setMouseRegion(0, 0, Screen.width, Screen.height)
        }
        // Start with no prompt, even on a fresh install.
        opacity: 0.0
        // Interpolate the transition rather than switching abruptly.
        Behavior on opacity {
            SmoothedAnimation { duration: 1000 }
        }

        // A tap outside the panel dismisses the prompt.
        onClicked: {
            // Clean up the per-user service before exiting.
            viewHelper.removeService()
            // The C++ view connects this signal to application shutdown.
            Qt.quit()
        }

        // Keep taps inside the panel from reaching the outer dismissal area.
        MouseArea {
            anchors {
                // Size the background around the message and buttons.
                fill: removalContent
                // Negative margins extend the touch area beyond the text.
                margins: -Theme.paddingLarge
            }
            enabled: removalOverlay.enabled

            // Draw a themed backing behind the removal controls.
            Rectangle {
                anchors.fill: parent
                color: Theme.highlightDimmerColor
            }
        }

        // Stack the title, explanation and two responses vertically.
        Column {
            id: removalContent

            anchors {
                centerIn: parent
            }
            // Leave equal horizontal margins on the two sides.
            width: Screen.width - Theme.paddingLarge * 2

            spacing: Theme.paddingLarge

            // Place the heading and animated icon on one line.
            Row {
                spacing: Theme.paddingLarge
                height: iconContent.height
                anchors.horizontalCenter: parent.horizontalCenter

                // Label the reason this normally passive overlay accepts input.
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Application removal"
                }

                // Rotate the icon and the sad face as a single unit.
                Item {
                    id: iconContent

                    // Follow the installed icon’s natural dimensions.
                    width: appIcon.sourceSize.width
                    height: appIcon.sourceSize.height

                    // Start the animation with the application icon visible.
                    Image {
                        id: appIcon
                        anchors.centerIn: parent
                        // This path matches the icon entry in the RPM file list.
                        source: "/usr/share/icons/hicolor/86x86/apps/harbour-batteryoverlay.png"
                    }

                    // The alternate face shares the same position as the icon.
                    Label {
                        id: sadFace
                        anchors.centerIn: parent
                        text: ":("
                        font.bold: true
                        // Hide the alternate face until the first cross-fade.
                        opacity: 0.0
                    }

                    // This timer runs only during removal, never during ordinary battery display.
                    Timer {
                        // Allow three seconds between changes of the icon.
                        interval: 3000
                        // Stop immediately when the prompt becomes inactive.
                        running: removalOverlay.enabled
                        repeat: true
                        onTriggered: {
                            // Use the completed rotation as the state for the next transition.
                            if (iconContent.rotation == 0) {
                                // Spin from the icon to the face.
                                sadAnimation.start()
                            }
                            else {
                                // Reverse the animation to bring the icon back.
                                iconAnimation.start()
                            }
                        }
                    }

                    // Execute rotation and both opacity changes together.
                    ParallelAnimation {
                        id: sadAnimation
                        // One full turn leaves the face upright.
                        NumberAnimation {
                            target: iconContent
                            property: "rotation"
                            from: 0
                            to: 360
                            duration: 1000
                        }
                        // Fade the icon out during the same second.
                        NumberAnimation {
                            target: appIcon
                            property: "opacity"
                            from: 1.0
                            to: 0.0
                            duration: 1000
                        }
                        // Bring the face from transparent to opaque.
                        NumberAnimation {
                            target: sadFace
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: 1000
                        }
                    }

                    // Reverse all three tracks together.
                    ParallelAnimation {
                        id: iconAnimation
                        // Return to the initial rotation for the next cycle.
                        NumberAnimation {
                            target: iconContent
                            property: "rotation"
                            from: 360
                            to: 0
                            duration: 1000
                        }
                        // Make the icon visible again.
                        NumberAnimation {
                            target: appIcon
                            property: "opacity"
                            from: 0.0
                            to: 1.0
                            duration: 1000
                        }
                        // Fade out the face as the icon returns.
                        NumberAnimation {
                            target: sadFace
                            property: "opacity"
                            from: 1.0
                            to: 0.0
                            duration: 1000
                        }
                    }
                }
            }

            // Wrap the original feedback request on narrow screens.
            Label {
                width: parent.width
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter

                text: "I'm sorry You unsatisfied with my application. Please tell me why, and I will try to do my best to improve it."
            }

            // The affirmative action opens the original Jolla Store listing.
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Leave comment in Jolla Store"
                enabled: removalOverlay.enabled
                onClicked: {
                    // Remove autostart even when the user chooses to leave feedback.
                    viewHelper.removeService()
                    // Delegate Store communication to the native helper.
                    viewHelper.openStore()
                    // End the removal flow after handing off to the Store.
                    Qt.quit()
                }
            }

            // The second action dismisses the request without opening another app.
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No, thanks"
                enabled: removalOverlay.enabled
                onClicked: {
                    // Clean up the same user service in either branch.
                    viewHelper.removeService()
                    Qt.quit()
                }
            }
        }
    }

    // Choose a physical edge from the sensor, system lock or fixed preset.
    OrientationSensor {
        id: orientationSensor
        // An empty system value behaves like automatic rotation.
        readonly property bool dynamicRotation: configuration.orientationLock == "dynamic" || configuration.orientationLock == ""
        // Avoid sensor work when hidden, fixed or locked by the system.
        active: root.visible && configuration.followOrientation && dynamicRotation
        // The binding runs when a valid reading changes and updates the remembered angle.
        property var hack: if (reading && reading.orientation) _getOrientation(reading.orientation)
        // Use portrait until the first recognized reading arrives.
        property int sensorAngle: 0
        // Automatic mode still respects the user’s system rotation lock.
        property int angle: configuration.followOrientation
                              ? (dynamicRotation
                                 ? sensorAngle
                                 : (configuration.orientationLock == "portrait" ? 0 : 90))
                              : (configuration.fixedOrientation * 90)
        // Convert the Qt orientation enum to degrees in the overlay coordinate system.
        function _getOrientation(value) {
            switch (value) {
            // Top edge up.
            case 1:
                sensorAngle = 0
                break
            // Top edge down.
            case 2:
                sensorAngle = 180
                break
            // Left edge up.
            case 3:
                sensorAngle = -90
                break
            // Right edge up.
            case 4:
                sensorAngle = 90
                break
            // Ignore unknown and face-up or face-down readings. Keep the last useful angle.
            default:
                return false
            }
            return true
        }
    }

    // Expose battery data through a small object used by the color and visibility bindings.
    QtObject {
        id: battery
        // Start with an empty bar while waiting for the first percentage.
        property int chargePercentage: 0
        // ContextKit's legacy IsCharging can stay false even during charging.
        readonly property bool isCharging: chargingState.value === "charging"
    }

    // Subscribe to the actual charge rather than deriving it from the charging limit.
    ContextProperty {
        id: batteryChargePercentageContextProperty
        key: "Battery.ChargePercentage"
        // An update moves the color boundary and rechecks visibility.
        onValueChanged: battery.chargePercentage = value
    }

    // The string distinguishes active charging from a cable connected at the limit.
    ContextProperty {
        id: chargingState
        key: "Battery.ChargingState"
    }

    // Use fallback values until the configuration objects are available.
    QtObject {
        id: configuration

        // A neutral third color makes the unused range distinct from the ordinary palette.
        property string limitColor: internal ? internal.limitColor : "#909090"
        // This switch affects only the drawing.
        property bool showChargeLimit: internal ? internal.showChargeLimit : true
        // JP26 defaults compensate for the difference between the reported and physical cutout.
        property int topOffset: internal ? Math.max(0, Math.min(20, internal.topOffset)) : 10
        property int notchSideTrim: internal ? internal.notchSideTrim : 24
        property int notchBottomTrim: internal ? internal.notchBottomTrim : 2
        // Turn off the curve to leave an unpainted camera gap.
        property bool followNotch: internal ? internal.followNotch : true
        // A fixed top edge is the default.
        property bool followOrientation: internal ? internal.followOrientation : false
        property int lineHeight: internal ? internal.lineHeight : 5
        // This opacity affects all three colors together.
        property int opacityPercentage: internal ? internal.opacityPercentage : 50
        property string normalChargedColor: internal ? internal.normalChargedColor : "green"
        // Keep the original normalUnchangedColor spelling for saved preferences.
        property string normalUnchangedColor: internal ? internal.normalUnchangedColor : "red"
        // Charging colors only take effect when the separate palette is enabled.
        property string chargingChargedColor: internal ? internal.chargingChargedColor : "cyan"
        property string chargingUnchargedColor: internal ? internal.chargingUnchargedColor : "blue"
        // Use the Sailfish theme in place of custom charged and remaining colors.
        property bool useSystemColors: internal ? internal.useSystemColors : false
        property bool displayChargingStatus: internal ? internal.displayChargingStatus : false
        // Preset numbers count quarter turns clockwise from the top.
        property int fixedOrientation: internal ? internal.fixedOrientation : 0
        property bool gradientOpacity: internal ? internal.gradientOpacity : true
        // The original comparison is at or below this value.
        property int threshold: internal ? internal.threshold : 100

        // Select the theme’s charged color for the current battery state.
        property string systemChargedColor: displayChargingStatus && battery.isCharging
                                            ? Theme.highlightColor
                                            : Theme.highlightBackgroundColor
        // The uncharged part uses its own pair of theme colors.
        property string systemUnchargedColor: displayChargingStatus && battery.isCharging
                                                     ? Theme.secondaryHighlightColor
                                                     : Theme.highlightDimmerColor
        // A custom palette follows the same charging switch as the theme.
        property string settingsChargedColor: displayChargingStatus && battery.isCharging
                                      ? chargingChargedColor
                                      : normalChargedColor
        // Select the color of capacity still available below the limit.
        property string settingsUnchargedColor: displayChargingStatus && battery.isCharging
                                        ? chargingUnchargedColor
                                        : normalUnchangedColor
        // Resolve the final palette once for the canvas.
        property string chargedColor: useSystemColors ? systemChargedColor : settingsChargedColor
        property string unchargedColor: useSystemColors ? systemUnchargedColor : settingsUnchargedColor

        // Follow the same orientation policy as the Sailfish home screen.
        property string orientationLock: orientationConf ? orientationConf.value : "dynamic"

        // Hold the dynamic objects so bindings can observe their changes.
        property QtObject internal
        property QtObject orientationConf
        // Create the two configuration readers after the scene has been constructed.
        Component.onCompleted: {
            // This embedded QML defines the stored keys. Keep the defaults in sync with MainPage.qml.
            internal = Qt.createQmlObject("import org.nemomobile.configuration 1.0;" +
            "ConfigurationGroup {
                path: \"/apps/harbour-battery-overlay\"
                property string limitColor: \"#909090\"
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
            }", configuration)
            // Read the system lock separately so the app never writes it.
            orientationConf = Qt.createQmlObject("import org.nemomobile.configuration 1.0;" +
            "ConfigurationValue {
                key: \"/lipstick/orientationLock\"
                defaultValue: \"dynamic\"
            }", configuration)
        }
    }
}
