// Qt Quick supplies the canvas, geometry and pointer events.
import QtQuick 2.1
// Silica supplies themed controls for the picker.
import Sailfish.Silica 1.0

// Stack the preview, color editor and opacity control.
Column
{
    id: root

    width: parent.width

    // Choose the continuous palette or the grid of preset colors.
    property bool isColorWheel: false
    // The preview is the RGB input to the opacity calculation.
    property string previewColor: "#000000"
    // Convert the slider to a fraction and save the result as #AARRGGBB through C++.
    property string selectedColor: colorHelper.colorString(Theme.rgba(previewColor, colorOpacity.value / 100.0))
    // Track which preset is being edited.
    property int currentColor: 0

    // Recover opacity when returning to a saved color.
    function getColorAlpha(color) {
        // An eight-digit hexadecimal color includes a leading alpha pair.
        if (color.length == 9 && color.charAt(0) == "#") {
            // Skip the hash and read the first two hexadecimal digits.
            var alphaStr = color.substr(1, 2)
            // Scale a byte from 0 through 255 to Qt’s zero to one range.
            return parseInt(alphaStr, 16) / 255
        }
        else {
            // Names and six-digit RGB values are opaque by default.
            return 1.0
        }
    }

    // Put the mode switch and current preview side by side.
    Row
    {
        id: editColorRow
        width: parent.width

        // This switch controls which of the two editor layouts is visible.
        TextSwitch
        {
            id: tsColorWheel
            anchors.verticalCenter: parent.verticalCenter
            // Insert the current color into the translated label.
            text: qsTr("Edit color %1").arg(previewColor)
            // The click handler manages the mode itself.
            automaticCheck: false
            // Keep the switch appearance in sync with the current layout.
            checked: isColorWheel
            // Leave the right quarter of the row for the sample.
            width: parent.width*(3/4)-Theme.paddingLarge
            // Only allow editing when a valid preset is available.
            enabled: currentColor < colors.length

            onClicked:
            {
                // Swap between the grid and the canvas.
                isColorWheel = !isColorWheel

                // When entering the editor, start at the selected preset.
                if (isColorWheel)
                {
                    // The colors array is defined in settings.qml.
                    previewColor = colors[currentColor]
                }
                else
                {
                    // Refresh the grid so it reflects edits made on the canvas.
                    colorSelectorRepeater.model = colors
                    // Hide the cursor until the next press.
                    colorCursor.visible = false
                }
            }
        }
        // This sample shows the final color including the selected alpha.
        Rectangle
        {
            id: colorWheelRect
            anchors.verticalCenter: parent.verticalCenter
            // Match the quarter of the row reserved above.
            width: parent.width*(1/4)
            height: parent.height - Theme.paddingLarge
            radius: 5
            // Use the serialized value to show exactly what the dialog will return.
            color: selectedColor
        }
    }

    // The alternative layout shows the preset palette.
    Grid
    {
        //anchors.top: editColorRow.bottom
        id: colorSelector
        // Only one editor should take space in the column.
        visible: !isColorWheel
        // Twelve default colors form three rows of four.
        columns: 4

        // Create one tappable rectangle for each palette entry.
        Repeater
        {
            id: colorSelectorRepeater
            // Changing the model refreshes all the swatches.
            model: colors
            Rectangle
            {
                // Divide the dialog column equally among the grid columns.
                width: col.width/colorSelector.columns
                // Keep each grid cell square.
                height: col.width/colorSelector.columns
                radius: 10
                // A colored outer frame identifies the currently selected preset.
                color: (index == currentColor) ? colors[index] : "transparent"
                // Inset a smaller square so the selection frame remains visible.
                Rectangle
                {
                    width: parent.width - 20
                    height: parent.height - 20
                    radius: 5
                    // Use the repeater index to look up this preset.
                    color: colors[index]
                    anchors.centerIn: parent
                }
                // Make the full inner swatch a touch target.
                BackgroundItem
                {
                    anchors.fill: parent
                    onClicked:
                    {
                        // Remember this cell when the user switches to the continuous palette.
                        currentColor = index
                        // Update the sample and the opacity control together.
                        previewColor = colors[currentColor]
                    }
                }
            }
        }
    }

    // The cursor and pointer handler sit above the same color canvas.
    Item
    {
        id: colorWheelPlaceHolder
        // Collapse this item when the grid is active.
        visible: isColorWheel

        //anchors.top: editColorRow.bottom

        // The palette is three quarters as tall as it is wide.
        height: parent.width*(3/4)
        width: parent.width

        anchors.horizontalCenter: parent.horizontalCenter

        // A small ring marks the sampled pixel.
        Rectangle
        {
            id: colorCursor
            // Do not show a cursor before the first touch.
            visible: false
            x: 50
            y: 50
            width: 10
            height: 10
            // Draw the ring above the canvas.
            z: 2
            // Keep the center clear so the selected color remains visible.
            color: "transparent"
            border.color: "White"
            border.width: 2
            // Half the width turns the square border into a circle.
            radius: width*0.5
        }


        // The original picker combines a hue field with a grayscale strip.
        Canvas
        {
            id: colorWheelCanvas
            anchors.fill: parent
            // Smooth edges where supported by the canvas backend.
            antialiasing: true
            // Draw synchronously so the touch handler can sample the updated image.
            renderStrategy: Canvas.Immediate

            onPaint:
            {
                // Use a two-dimensional context for gradients and pixel reads.
                var ctx = getContext('2d')

                // Reserve twice this many pixels on the right for grayscale.
                var border = 20

                // Discard old pixels when the editor changes size.
                ctx.clearRect(0, 0, width, height);

                /* RGB gradient */
                // Sweep the hue across the available width.
                var grd = ctx.createLinearGradient(0, 0, width-2*border, 0);
                // Start and finish with red to make the hue scale wrap.
                grd.addColorStop(0,   "red");
                grd.addColorStop(1/6, "magenta");
                grd.addColorStop(2/6, "blue");
                // Cyan lies halfway across the spectrum.
                grd.addColorStop(3/6, "cyan");
                grd.addColorStop(4/6, "lime");
                grd.addColorStop(5/6, "yellow");
                grd.addColorStop(1,   "red");
                // Select the horizontal gradient as the brush.
                ctx.fillStyle = grd;
                // Leave the strip at the right untouched for now.
                ctx.fillRect(0, 0, width-2*border, height);

                /* Brightness gradient on top of RGB gradient */
                // A second gradient controls lightness down the screen.
                var grd2 = ctx.createLinearGradient(0,0,0,height);
                // Blend toward white along the top edge.
                grd2.addColorStop(0,   "white");
                // Reveal the underlying hue across the central band.
                grd2.addColorStop(2/5, "transparent");
                grd2.addColorStop(3/5, "transparent");
                // Darken the lower edge to black.
                grd2.addColorStop(1,   "black");
                ctx.fillStyle = grd2;
                // Apply the shading only to the colored part of the canvas.
                ctx.fillRect(0, 0, width-2*border, height);

                /* Grey-scale gradient at right edge */
                // The narrow right strip offers neutral colors.
                var grd3 = ctx.createLinearGradient(0,0,0,height);
                grd3.addColorStop(0,   "white");
                // A short white plateau makes pure white easier to select.
                grd3.addColorStop(border/height, "white")
                // Reserve the same touch margin for pure black.
                grd3.addColorStop((height-border)/height, "black")
                grd3.addColorStop(1,   "black");
                ctx.fillStyle = grd3;
                // Fill the two border widths left free by the hue field.
                ctx.fillRect(width-2*border, 0, 2*border, height);

            }
        }

        // Translate touch coordinates directly to canvas pixels.
        MouseArea
        {
            id: area
            // Align the hit area exactly with the drawn palette.
            anchors.fill: colorWheelCanvas

            // Pack three eight-bit color channels into a single hexadecimal number.
            function rgbToHex(r, g, b)
            {
                // Reject values too large for an RGB byte.
                if (r > 255 || g > 255 || b > 255)
                    throw "Invalid color component"
                // Place red in the high byte, green in the middle and blue in the low byte.
                return ((r << 16) | (g << 8) | b).toString(16)
            }

            // Use a complementary color for a cursor that stands out against the sample.
            function rgbToHexInverse(r, g, b)
            {
                if (r > 255 || g > 255 || b > 255)
                    throw "Invalid color component"
                // Invert each byte before packing it into the same RGB layout.
                return (((255-r) << 16) | ((255-g) << 8) | (255-b)).toString(16)
            }


            // Keep a drag on the picker from turning into a page scroll.
            preventStealing: true

            // Dragging updates the swatch continuously.
            onPositionChanged: getColorAtPosition()
            onPressed:
            {
                // Show the ring only after the user touches the palette.
                colorCursor.visible = true
                // A single tap should select a color without requiring movement.
                getColorAtPosition()
            }

            // Read one canvas pixel and update the swatch and cursor.
            function getColorAtPosition()
            {
                // Exclude the border so the sample stays inside the image.
                if (mouseX > 0 && mouseY > 0 && mouseX < width-1 && mouseY < height-1)
                {
                    var ctx = colorWheelCanvas.getContext('2d')
                    // The returned array contains red, green, blue and alpha in that order.
                    var p = ctx.getImageData(mouseX, mouseY, 1, 1).data;
                    // Prefix zeros before slicing to preserve leading zero bytes.
                    var hex = "#" + ("000000" + rgbToHex(p[0], p[1], p[2])).slice(-6)

                    /* Just set them all ... */
                    // Replace the active preset in the shared palette.
                    colors[currentColor] = hex
                    // Trigger the selectedColor binding used by the dialog.
                    previewColor = hex

                    // Subtract half the cursor diameter to center it under the finger.
                    colorCursor.x = (mouseX) - 5
                    colorCursor.y = (mouseY) - 5
                    // Choose a contrasting ring without changing the selected color.
                    colorCursor.border.color = "#" + ("000000" + rgbToHexInverse(p[0], p[1], p[2])).slice(-6)
                }
            }

        }
    }

    // Opacity is independent of the sampled RGB channels.
    Slider {
        id: colorOpacity

        // Zero means fully transparent.
        minimumValue: 0
        // One hundred means fully opaque.
        maximumValue: 100

        // Recover the alpha of the incoming swatch as a percentage.
        value: getColorAlpha(previewColor) * 100
        // Show the integer percentage alongside the slider.
        valueText: parseInt(value) + "%"

        label: "Color opacity"
        width: parent.width
    }
}
