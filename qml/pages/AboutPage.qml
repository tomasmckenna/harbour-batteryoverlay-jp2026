// Qt Quick supplies the image, timers and shader effect.
import QtQuick 2.1
// Use Sailfish controls for the credits and donation button.
import Sailfish.Silica 1.0

// Preserve the original About page and its animated Sailfish illustration.
Page {
    id: page

    // This clipped region sits above the scrollable credits.
    Item {
        id: mainItem
        width: parent.width
        // Keep the animation area square as the screen width changes.
        height: width
        // Position the artwork relative to the top of the scroll view.
        anchors.bottom: flick.top
        // Reveal the artwork as the user pulls down past the start of the page.
        anchors.bottomMargin: flick.contentY + 150
        // Hide the part of the rotating image outside the square.
        clip: true

        // Rotate the image around the center of this wide container.
        Item {
            id: item

            // Use the natural image height as the rotation arm’s height.
            x: Theme.paddingLarge
            height: img.height
            // Place the center of rotation on the lower boundary of the clipped area.
            width: parent.width - (Theme.paddingLarge * 2)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 0 - height / 2

            // Load the original Sailfish artwork from the application package.
            Image {
                id: img
                source: "../images/sailfish.png"
                property color color: Theme.highlightColor
                // Apply an animated tint without changing the source PNG.
                layer.effect: ShaderEffect {
                    id: shaderItem
                    // Combine the timer’s four channels into the shader uniform.
                    property color color: Qt.rgba(colorTimer.cr, colorTimer.cg, colorTimer.cb, colorTimer.ca)

                    // The shader samples the original pixel and protects division near zero alpha.
                    // It blends the tint into RGB while keeping the original image silhouette.
                    fragmentShader: "
                        varying mediump vec2 qt_TexCoord0;
                        uniform highp float qt_Opacity;
                        uniform lowp sampler2D source;
                        uniform highp vec4 color;
                        void main() {
                            highp vec4 pixelColor = texture2D(source, qt_TexCoord0);
                            gl_FragColor = vec4(mix(pixelColor.rgb/max(pixelColor.a, 0.00390625), color.rgb/max(color.a, 0.00390625), color.a) * pixelColor.a, pixelColor.a) * qt_Opacity;
                        }
                    "
                }
                // Render the image into a layer so the shader can sample it.
                layer.enabled: true
                // Match the sampler uniform declared in the fragment shader.
                layer.samplerName: "source"

                // This animation belongs to About and does not drive the battery bar.
                Timer {
                    id: colorTimer
                    running: true
                    // Update the tint every 50 milliseconds while this timer is running.
                    interval: 50
                    repeat: true

                    // The first three channels start at red.
                    property real cr: 1.0
                    property real cg: 0.0
                    property real cb: 0.0
                    // The fourth channel controls the tint blend.
                    property real ca: 0.5

                    // Each direction flag switches at the ends of its channel’s range.
                    property bool cru: true
                    property bool cgu: true
                    property bool cbu: true
                    property bool cau: true

                    // Different step sizes prevent all four channels from changing in lockstep.
                    onTriggered: {
                        // Increase or decrease the red channel according to its direction.
                        if (cru) {
                            cr += 0.11
                        }
                        else {
                            cr -= 0.11
                        }
                        // Reverse at the upper end of the range.
                        if (cr >= 1) {
                            cru = false
                        }
                        // Start rising again at the lower end.
                        else if (cr <= 0) {
                            cru = true
                        }

                        // Increase or decrease the green channel according to its direction.
                        if (cgu) {
                            cg += 0.12
                        }
                        else {
                            cg -= 0.12
                        }
                        // Reverse at the upper end of the range.
                        if (cg >= 1) {
                            cgu = false
                        }
                        // Start rising again at the lower end.
                        else if (cg <= 0) {
                            cgu = true
                        }

                        // Increase or decrease the blue channel according to its direction.
                        if (cbu) {
                            cb += 0.13
                        }
                        else {
                            cb -= 0.13
                        }
                        // Reverse at the upper end of the range.
                        if (cb >= 1) {
                            cbu = false
                        }
                        // Start rising again at the lower end.
                        else if (cb <= 0) {
                            cbu = true
                        }

                        // Increase or decrease the alpha channel according to its direction.
                        if (cau) {
                            ca += 0.05
                        }
                        else {
                            ca -= 0.05
                        }
                        // Reverse at the upper end of the range.
                        if (ca >= 1) {
                            cau = false
                        }
                        // Start rising again at the lower end.
                        else if (ca <= 0.1) {
                            cau = true
                        }
                    }
                }
            }

            // Rotate the artwork independently of the changing tint.
            Timer {
                // The timer requests a step every 20 milliseconds.
                interval: 20
                repeat: true
                running: true
                onTriggered: {
                    // Advance by two degrees until the next step would complete a circle.
                    if (item.rotation + 2 < 360)
                        item.rotation += 2
                    else
                        // Restart at zero after a full turn.
                        item.rotation = 0
                }
            }

        }
    }

    // The first glow follows the image near its starting position.
    GlassItem {
        anchors.verticalCenter: mainItem.bottom
        height: 2*Theme.paddingLarge
        width: img.width*4
        // Place the center of the glow over the left side of the rotation arm.
        x: 0 - (width / 2) + (img.width / 2) + Theme.paddingLarge
        radius: 0.7
        // Match the glow to the current shader tint.
        color: Qt.rgba(colorTimer.cr, colorTimer.cg, colorTimer.cb, colorTimer.ca)
        falloffRadius: 0.2
        brightness: 1.0
        // Show this glow only as the image crosses the left end.
        visible: (item.rotation >= 0 && item.rotation < 30) || item.rotation > 330
    }

    // Repeat the effect on the opposite side of the screen.
    GlassItem {
        anchors.verticalCenter: mainItem.bottom
        height: 2*Theme.paddingLarge
        width: img.width*4
        x: parent.width - (img.width / 2) - (width / 2) - Theme.paddingLarge
        radius: 0.7
        color: Qt.rgba(colorTimer.cr, colorTimer.cg, colorTimer.cb, colorTimer.ca)
        falloffRadius: 0.2
        brightness: 1.0
        // The opposite crossing occurs around half a rotation.
        visible: item.rotation > 150 && item.rotation < 210
    }

    // Allow the full credit and donation text to scroll on smaller displays.
    SilicaFlickable {
        id: flick
        anchors.fill: page
        // Overscroll makes the original illustration visible above the text.
        boundsBehavior: Flickable.DragAndOvershootBounds
        // Use the height of the laid-out labels rather than a fixed page height.
        contentHeight: column.height

        Column {
            id: column
            width: flick.width

            // Use the standard translated page heading.
            PageHeader {
                title: qsTr("About")
            }

            // Keep the credits inside the normal Sailfish page margins.
            Column {
                anchors {
                    left: parent.left
                    right: parent.right
                    margins: Theme.paddingLarge
                }
                spacing: Theme.paddingLarge

                // Start the credit block with the original title.
                Label {
                    text: "Battery Overlay"
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // Qt receives this version from the RPM spec through qmake.
                Label {
                    text: "v" + Qt.application.version
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // Preserve the original author and hexadecimal year exactly as supplied.
                Label {
                    text: "by coderus in 0x7DF"
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // Keep the JP26 credit separate from the original attribution.
                Label {
                    text: "vibe coded for the jp26 by Beethoven"
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                Label {
                    text: "Simple colored line on top of everything to display battery charge percentage"
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // The original donation section still belongs to the upstream author.
                Label {
                    text: "Coderus accepts donations via"
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }

                // Keep the existing PayPal destination and open it only in response to a tap.
                Button {
                    text: "PayPal"
                    width: 300
                    anchors.horizontalCenter: parent.horizontalCenter
                    onClicked: {
                        Qt.openUrlExternally("https://www.paypal.com/cgi-bin/webscr?cmd=_donations&business=ovi.coderus%40gmail%2ecom&lg=en&lc=US&item_name=Donation%20for%20coderus%20battery-overlay%20EUR&no_note=0&currency_code=EUR&bn=PP%2dDonationsBF%3abtn_donate_LG%2egif%3aNonHostedGuest")
                    }
                }

                // Acknowledge the contributor who provided the color selector.
                Label {
                    text: "Thanks to kimmoli for color selector component."
                    font.pixelSize: Theme.fontSizeMedium
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Show the relative scroll position beside the credits.
        VerticalScrollDecorator {}
    }
}
