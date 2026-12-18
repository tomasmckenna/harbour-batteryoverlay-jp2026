# Battery Overlay changes for the Jolla Phone 2026

## RPM 0.2.7-20 · 18 December 2026

- Fixed startup on phones without ContextKit by reading the percentage and charger status from the existing BatteryStatus object.
- Charging colors now indicate a connected charger below the configured maximum. They may also appear while charging is paused below that level.

## JP26 v0.1 · 15 December 2026

The v0.1 build was **harbour-batteryoverlay-0.2.7-19.aarch64.rpm**. It is based on [CODeRUS’s original 0.2.7 application](https://github.com/CODeRUS/harbour-batteryoverlay). The About page shows the original application version. The final number in the RPM filename identifies the package revision.

### Display and camera cutout

- The renderer reads the size and position of the top cutout from Sailfish. The development phone reported a 1032 × 2272 screen and a 414 × 66 cutout starting at x = 310.
- **Follow notch** draws a continuous path with four rounded turns. Charge follows distance along that path. The section between the curve and the top edge takes the corresponding battery colors so a light background does not show through around the camera.
- **Notch side trim** moves both bends inward by 0–60 px per side. **Notch bottom trim** raises the bottom by 0–20 px. New installs default to 24 px and 2 px respectively. Saved values take precedence.
- With **Follow notch** off, the renderer skips the camera area. On the test phone the two visible sections total 618 px. The gap contributes zero length to the percentage scale.
- The other three edges remain continuous. Fixed edge selection and automatic orientation remain available. Automatic rotation respects the system rotation lock.
- The canvas follows the selected line height, opacity and fade. A solid color uses one stroke per section. The fade reuses the same path for progressively narrower strokes.

### Charge and color behavior

- Charge percentage comes from `Battery.ChargePercentage`. The app subscribes to `Battery.ChargingState` for the separate charging palette. A live test returned `false` for the legacy `Battery.IsCharging` property during active charging.
- **Show charging limit** reads the upper threshold from the Sailfish `BatteryStatus` component. It recognizes the two threshold-based modes. If the limit is missing, invalid, disabled or 100%, the ordinary two-color bar remains.
- **Above-limit color** replaces the dashed tail from the early test builds. Its default is gray (`#909090`). The same swatch applies while charging and discharging, including when system colors are enabled.
- Actual charge always takes precedence. If the user lowers the limit to 85% with the battery at 90%, the filled section still reaches 90% and the last 10% receives the third color. The app never changes the charging policy.
- **Show at or below** is the original battery threshold with a clearer label. The inclusive comparison is unchanged. This control determines visibility independently of the charging limit.

### Startup, duplicate windows and resource use

- The launcher opens settings unless the explicit `daemon` argument is present. The background service requests the overlay only.
- An unsuccessful D-Bus registration could make the original launcher exit silently. The app distinguishes an existing owner from a failed registration and can create a local view when Sailjail denies the request. QML load failures include diagnostics.
- The renderer takes a nonblocking, exclusive lock on the shared, read-only `qml/overlay.qml` file. Different Sailjail launches can see separate executable files. Tests on the phone confirmed that the shared QML file has a common identity. Settings can open while the service owns the bar.
- The bar redraws when its inputs change. The geometry is cached between updates. The orientation sensor is inactive when the bar is hidden, the edge is fixed or the system orientation is locked.
- **Start automatically** controls whether the login service draws the overlay. The RPM supplies the service and its login link. Older per-user units that launch the same daemon also respect the preference. The launcher no longer writes systemd files.
- There is no new polling loop. The original About animation and removal prompt have their own timers. A one-minute development sample on revision 10 recorded 0.22 CPU seconds for the background process, about 0.37% of one core. This is a single observation on an earlier build, not a battery-life estimate.

### Settings and credits

- Removed a write to the obsolete private Silica ComboBox property `_updating`.
- **Top offset** reserves 10 px for the Sailfish pull-down indicator, adjustable from 0 to 20 px. The bar stays in place across apps. The curve gets shallower as the bar moves down so its bottom stays aligned with the camera.
- The settings page shows the standard menu indicator again. No system patch is required.
- The About page adds “vibe coded for the jp26 by Beethoven” below “by coderus in 0x7DF”. It now says “Coderus accepts donations via”. The first-person donation appeal was removed to avoid implying that donations go to the JP26 contributor. The original PayPal URL and kimmoli credit remain.
- The C++ and QML sources include detailed comments on startup, the coordinate system, percentage calculations, input handling, settings and the color editor.

### Build and distribution

- Added a Docker build script for the Sailfish Platform SDK on Apple Silicon. It selects the installed AArch64 target and runs `mb2`.
- Removed unused mlite5 references. The RPM declares Qt GUI and D-Bus build requirements and the Sailfish system settings runtime plugin.
- The spec lists only the application binary under `/usr/bin`, includes a changelog and uses a shorter description. The build removes Finder metadata from the temporary QML copy.
- The source distribution excludes local files, generated RPMs and earlier preview images. The optional lock-screen patch is separate from application installation.

### Package revision history

| Revision | Change |
| --- | --- |
| 0.2.7-1 | First JP26 ARM64 build with the Docker SDK and updated dependencies. |
| 0.2.7-2 | Corrected RPM file ownership and package metadata. |
| 0.2.7-3 | Added local startup fallback, explicit daemon detection and QML diagnostics. |
| 0.2.7-4 | Removed the obsolete ComboBox assignment and excluded Finder metadata. |
| 0.2.7-5 | Split the top bar around the cutout and measured only visible length. |
| 0.2.7-6 | Added the continuous curved path and Follow notch switch. |
| 0.2.7-7 | Cached geometry, reused fade paths and reduced sensor use. |
| 0.2.7-8 | Switched to the active charging state for color changes. |
| 0.2.7-9 | Introduced automatic limit detection with an experimental dashed tail. |
| 0.2.7-10 | Tried an executable lock. Sailjail gave separate launches distinct files. |
| 0.2.7-11 | Moved the lock to the shared QML file. |
| 0.2.7-12 | Replaced dashes with a third swatch and clarified the visibility threshold. |
| 0.2.7-13 | Hid the idle pull-down highlight in the settings window. |
| 0.2.7-14 | Added notch fill, independent side and bottom trim, and both sliders. |
| 0.2.7-15 | Added the JP26 credit and developer comments. |
| 0.2.7-16 | Clarified that donations go to Coderus. |
| 0.2.7-17 | Removed the first-person donation appeal for the JP26 v0.1 release. |
| 0.2.7-18 | Restored the menu indicator, added top offset and expanded side trim to 60 px. |
| 0.2.7-19 | Added a per-user startup switch and packaged the systemd user service. |

### Source guide

| File | Start here to understand |
| --- | --- |
| [main.cpp](src/main.cpp) | How the same executable starts from the launcher or systemd. |
| [viewhelper.cpp](src/viewhelper.cpp) | Window ownership, the overlay lock, touch handling, D-Bus and legacy service cleanup. |
| [overlay.qml](qml/overlay.qml) | Battery subscriptions, visibility, rotation and the active palette. |
| [NotchBar.qml](qml/components/NotchBar.qml) | How points, cumulative distance, color sections and the camera fill fit together. |
| [ChargeLimit.qml](qml/components/ChargeLimit.qml) | When an upper charging threshold applies. |
| [MainPage.qml](qml/pages/MainPage.qml) | Controls and persisted preferences under `/apps/harbour-battery-overlay`. Keep the defaults in sync with overlay.qml. |
| [ColorSelector.qml](qml/components/ColorSelector.qml) and [colorhelper.cpp](src/colorhelper.cpp) | How sampled colors retain their opacity. |
| [AboutPage.qml](qml/pages/AboutPage.qml) | Author credits, the original animated illustration and donation link. |
| [Build script](build-jp2026.sh) and [RPM spec](rpm/harbour-batteryoverlay.spec) | SDK target selection, package dependencies and installed files. |

### Verification and limitations

Run `node tests/bar-geometry.js` from the project directory for 145,440 geometry and color boundary checks. The test uses Node.js built-ins and a mock drawing context. It checks distances and trim calculations. Use the phone to check actual pixels, touch input and charging signals.

1. Open settings with the daemon running. Check for a straight menu highlight above the curved bar at the default offset. Pull down to verify that About opens.
2. Try all four edges. Compare the curve and the gap. On a white background, check the two shoulders and bottom edge against the physical camera.
3. Choose 85% in Sailfish battery settings. Check the third section, then disable **Show charging limit** and confirm the usual two colors return.
4. Select distinct charging colors. Compare active charging, unplugging and a pause at the charging limit.
5. Set **Show at or below** to the current percentage, then one point below it. The bar should appear in the first case and hide in the second.
6. Reopen settings after an upgrade. If old windows remain, close them and restart the phone before evaluating the new build.

The renderer lock prevents duplicate bars from processes using the same installed QML file. It does not merge multiple settings cards. If Sailjail blocks communication with the daemon, the settings menu can report the wrong start or stop action. The app uses private Qt APIs, and other phone models, SDK versions and Sailfish releases may differ.
