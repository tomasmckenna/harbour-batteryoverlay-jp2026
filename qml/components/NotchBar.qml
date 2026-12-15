// Canvas and its drawing context come from Qt Quick.
import QtQuick 2.1

// Draw only a narrow strip at the chosen edge of the transparent window.
Canvas {
    id: bar
    // Sailfish supplies a rectangle in screen pixels. Zero width means no cutout.
    property rect cutout
    // With curves off, leave a gap rather than drawing behind the camera.
    property bool curved
    // Larger values pull both side tangents toward the camera.
    property int sideTrim
    // Larger values lift the bottom of the curve toward the top edge.
    property int bottomTrim
    // Mirror the direction of increasing charge on selected fixed edges.
    property bool inverted
    // A limit of 100 disables the third color.
    property int limit: 100
    // The stroke is centered on the path, half on either side.
    property int thickness
    // The actual battery level always uses the full zero to 100 scale.
    property int percentage
    // Color from zero to the real charge.
    property color filled
    // Color for the unused range above the system limit.
    property color capped
    // Color between the real charge and the limit.
    property color empty
    // Blend narrower strokes to soften the outside edges.
    property bool fade
    // Reserve enough space for the bend, the stroke and antialiasing.
    height: cutout.y + cutout.height + thickness + 2

    // Geometry depends only on the display and line size.
    readonly property var pathPoints: visible && width > 0 ? buildPath(width, thickness, cutout, curved, sideTrim, bottomTrim, y) : null
    // A changed geometry needs a new frame as soon as the path exists.
    onPathPointsChanged: if (pathPoints) requestPaint()
    // A direction change can reuse the same points.
    onInvertedChanged: if (visible) requestPaint()
    // A new limit moves the start of the third color.
    onLimitChanged: if (visible) requestPaint()
    // Battery updates change the split point without rebuilding the curve.
    onPercentageChanged: if (visible) requestPaint()
    // The charging state can change colors at a constant percentage.
    onFilledChanged: if (visible) requestPaint()
    // Refresh the tail when the user chooses another swatch.
    onCappedChanged: if (visible) requestPaint()
    // Update the remaining range independently of the charged range.
    onEmptyChanged: if (visible) requestPaint()
    // The fade switch changes the number of strokes.
    onFadeChanged: if (visible) requestPaint()

    // Store a cumulative length at every point so the fill travels around bends.
    function buildPath(width, thickness, cutout, curved, sideTrim, bottomTrim, offset) {
        // Offset the centerline to keep the top of a straight stroke on screen.
        var half = thickness / 2
        // Allow one pixel below the reported rectangle before applying trim.
        var depth = cutout.y + cutout.height + 1
        // Start with the unmodified left edge for gap mode.
        var left = cutout.x
        // The right boundary is measured from the same screen origin.
        var right = left + cutout.width
        // Each entry holds x, y and the distance traveled so far.
        var points = []
        // The first point is at distance zero.
        var length = 0
        // Append one point and account for the segment leading into it.
        function add(x, y) {
            // There is no previous segment for the first point.
            if (points.length) {
                // Measure from the last point rather than the origin.
                var last = points[points.length - 1]
                // Get the horizontal and vertical differences in pixels.
                var dx = x - last.x, dy = y - last.y
                // Pythagoras gives the length even when a segment is nearly vertical.
                var distance = Math.sqrt(dx * dx + dy * dy)
                // Neighboring arcs can meet at the same point. Ignore rounding noise.
                if (distance < 0.0001) return
                // Add only visible travel to the percentage scale.
                length += distance
            }
            // Remember the cumulative distance before moving to the next point.
            points.push({x:x, y:y, distance:length})
        }
        // An arc starts at a multiple of 90 degrees and turns in the requested direction.
        function turn(cx, cy, start, direction) {
            // Use 24 small segments per quarter circle, including both endpoints.
            for (var i = 0; i <= 24; ++i) {
                // Convert the fraction of a quarter turn to radians.
                var a = (start + direction * i / 24) * Math.PI / 2
                // Project the radius onto the two screen axes.
                add(cx + radius * Math.cos(a), cy + radius * Math.sin(a))
            }
        }
        // Begin at the physical left edge before applying any mirror transform.
        add(0, half)
        // Flat edges and deliberately skipped cutouts need no curved samples.
        if (!cutout.width || !curved) {
            // For a real notch, end the first visible part at its left boundary.
            if (cutout.width) {
                // Count the horizontal distance up to the gap.
                add(left, half)
                // Reuse the distance on the far side. A zero span tells the painter to lift the pen.
                points.push({x:right, y:half, distance:length})
            }
            // Complete the visible path to the screen edge.
            add(width, half)
            // Skip the more expensive arc calculations on this branch.
            return points
        }
        // Keep the side tangent independent of the depth adjustment.
        // Fit two quarter turns into the depth and the available side margins.
        var originalRadius = Math.min(depth / 2, (Math.min(left, width - right) - half) / 2)
        // The canvas moved down, but the physical camera did not. Shorten
        // the drop by the same amount to preserve the calibrated bottom.
        depth = Math.max(1, depth - bottomTrim - offset)
        // A shallower notch may require smaller corner radii.
        var radius = Math.min(originalRadius, depth / 2)
        // Compensate for that radius change so the side slider remains independent.
        var shift = Math.min(cutout.width / 2, sideTrim + radius - originalRadius)
        // Move the left shoulder inward.
        left += shift
        // Move the right shoulder by the same amount.
        right -= shift
        // Leave the horizontal bar and curve downward.
        turn(left - 2 * radius, half + radius, -1, 1)
        // Turn toward the center under the left corner.
        turn(left, half + depth - radius, 2, -1)
        // Travel across the bottom and turn up at the right corner.
        turn(right, half + depth - radius, 1, -1)
        // Return to horizontal at the top right.
        turn(right + 2 * radius, half + radius, 2, 1)
        // Extend the last straight run to the edge of the view.
        add(width, half)
        // QML caches these points until a geometry dependency changes.
        return points
    }

    // Canvas calls this handler on demand. No recurring animation is needed.
    onPaint: {
        // Take a local reference for this frame.
        var points = pathPoints
        // A hidden or zero-width view may not have geometry yet.
        if (!points) return
        // The filled shoulder tapers back to the stroke center.
        var half = thickness / 2
        // The cumulative distance of the last point is the total visible length.
        var length = points[points.length - 1].distance
        // Request the same two-dimensional context on each repaint.
        var ctx = getContext("2d")
        // Remove the old picture so a falling level cannot leave stale pixels.
        ctx.clearRect(0, 0, width, height)

        // Clamp the reading and convert the percentage to a distance along the curve.
        var stop = length * Math.max(0, Math.min(100, percentage)) / 100
        // Convert the system charging limit to the same units.
        var cap = length * limit / 100
        // Keep mirroring, opacity and line styles local to this frame.
        ctx.save()
        // Mirror the canvas only when the selected edge requires it.
        if (inverted) {
            // Move the origin so negative x coordinates stay on screen after scaling.
            ctx.translate(width, 0)
            // Reverse horizontal direction while leaving y unchanged.
            ctx.scale(-1, 1)
        }
        // Round the joins between adjacent arc samples.
        ctx.lineJoin = "round"
        // Flat ends keep neighboring colors from extending past their boundary.
        ctx.lineCap = "butt"

        // Clip each segment by distance along the bar. A skipped notch has zero length.
        // Reuse this cursor because the three ranges are painted in ascending order.
        var index = 1
        // Trace just the part of the polyline between two distances.
        function interval(start, end) {
            // Save horizontal endpoints for the camera fill below.
            var firstX, lastX
            // Start a fresh subpath at the first included point.
            var move = true
            // Process segments in order until the end of this color range.
            while (index < points.length) {
                // A and B bracket the current segment.
                var a = points[index - 1], b = points[index]
                // Later segments cannot contribute once their start passes the end.
                if (a.distance >= end) break
                // Use stored distance rather than horizontal width on bends.
                var span = b.distance - a.distance
                // A gap has no visible length. Resume on its far side without drawing a bridge.
                if (span <= 0) move = true
                // Skip segments entirely before the start of this color.
                else if (b.distance > start) {
                    // Find the fraction of this segment where the color begins.
                    var t = Math.max(0, (start - a.distance) / span)
                    // Stop at the earlier of the color boundary and the segment end.
                    var u = Math.min(1, (end - a.distance) / span)
                    // Move without drawing at the beginning of each continuous section.
                    if (move) {
                        // Interpolate x for the starting point.
                        firstX = a.x + t * (b.x - a.x)
                        // Interpolate y with the same fraction to stay on the curve.
                        ctx.moveTo(firstX, a.y + t * (b.y - a.y))
                    }
                    // Record the end of the piece being drawn.
                    lastX = a.x + u * (b.x - a.x)
                    // Connect to that point with a straight, short line.
                    ctx.lineTo(lastX, a.y + u * (b.y - a.y))
                    // Continue drawing until a gap requires another move.
                    move = false
                }
                // Keep a partly used segment available for the next color.
                if (b.distance > end) break
                // Advance only after consuming the entire segment.
                ++index
            }
            // The filled interior needs the same color boundaries as the stroke.
            return [firstX, lastX]
        }
        // Build one path for each nonempty color range.
        function stroke(color, start, end) {
            // Forget the previous color’s path without erasing its pixels.
            ctx.beginPath()
            // Trace the path once and retain the ends for the interior fill.
            var edges = interval(start, end)
            // The selected color can include its own alpha channel.
            ctx.strokeStyle = color
            // Reuse the same path for every layer of the fade.
            // A solid line needs just one pass.
            var layers = fade ? thickness : 1
            // Work from the widest, faintest layer toward the middle.
            for (var k = 0; k < layers; ++k) {
                // Narrow the stroke by one pixel per pass.
                ctx.lineWidth = thickness - k
                // Increase opacity toward the center. The last pass has full global alpha.
                ctx.globalAlpha = 1 / (layers - k)
                // Paint the existing path without repeating the geometry calculations.
                ctx.stroke()
            }
            // Never flood a deliberate gap or an edge without a notch.
            if (curved && cutout.width > 0) {
                // Close this color's section back to the screen edge. Keep the
                // straight portions unchanged by clipping to the two shoulders.
                // The point after the origin is the start of the left bend.
                var left = points[1].x
                // The point before the screen edge ends the right bend.
                var right = points[points.length - 2].x
                // Match the transition length to the chosen stroke thickness.
                var ramp = Math.max(1, thickness)
                // Ignore color ranges that lie completely outside the notch shoulders.
                if (edges[1] > left - ramp && edges[0] < right + ramp) {
                    // Taper into the straight stroke before either bend starts.
                    // Return the height of the interior boundary at a given x coordinate.
                    function innerY(x) {
                        // Use zero under the camera and rise to half the thickness outside the ramps.
                        return half * Math.min(1, Math.max(0, left - x, x - right) / ramp)
                    }
                    // Return from the end of this stroke to its inside edge.
                    ctx.lineTo(edges[1], innerY(edges[1]))
                    // Follow the polygon back toward the left in reverse order.
                    var corners = [right + ramp, right, left, left - ramp]
                    // Consider each endpoint of the two ramps.
                    for (var c = 0; c < corners.length; ++c) {
                        var x = corners[c]
                        // Clip the return path to this color’s range to avoid overwriting its neighbor.
                        if (x > edges[0] && x < edges[1]) ctx.lineTo(x, innerY(x))
                    }
                    // Finish at the inside edge of the starting point.
                    ctx.lineTo(edges[0], innerY(edges[0]))
                    // Connect the polygon back to the first point of the stroke.
                    ctx.closePath()
                    // Continue the same battery color into the camera area.
                    ctx.fillStyle = color
                    // Cover the gap between the physical camera and the curved stroke.
                    ctx.fill()
                }
            }
        }
        // The actual charge always has priority over the limit.
        if (stop > 0) stroke(filled, 0, stop)
        // Paint the ordinary uncharged range only when the battery is below the cap.
        if (stop < cap) stroke(empty, stop, cap)
        // Keep real charge visible if the limit was lowered or overridden.
        // Begin the third color after whichever is greater, actual charge or cap.
        if (Math.max(stop, cap) < length) stroke(capped, Math.max(stop, cap), length)
        // Undo transforms so repeated redraws do not accumulate a mirror or offset.
        ctx.restore()
    }
}
