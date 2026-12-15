# Battery Overlay for the Jolla Phone 2026

**JP26 v0.1** · Sailfish OS · ARM64 · RPM `0.2.7-19`

Battery Overlay draws a thin, touch-through battery gauge along a screen edge. On the Jolla Phone 2026, the top bar can follow the camera notch. It can also show the unused range above the charging limit set in Sailfish.

This is a community adaptation of [CODeRUS’s Battery Overlay](https://github.com/CODeRUS/harbour-batteryoverlay). The JP26 release number starts at v0.1. The package keeps the original name and version so users of earlier test builds can upgrade in place.

## Screenshots

| Normal | Charging |
|:---:|:---:|
| [![Green battery bar following the notch above a playlist](screenshots/normal.png)](screenshots/normal.png?raw=true) | [![Cyan battery bar following the notch above the music player](screenshots/charging.png)](screenshots/charging.png?raw=true) |

Select either screenshot to view it at full resolution (1032 × 2272). Both previews simulate the black camera cutout because Sailfish captures the coloured fill behind it.

## Install

1. Download [`harbour-batteryoverlay-0.2.7-19.aarch64.rpm`](https://github.com/tomasmckenna/harbour-batteryoverlay-jp2026/releases/download/v0.1/harbour-batteryoverlay-0.2.7-19.aarch64.rpm) to the phone.
2. Open the RPM in Downloads and approve installation. Sailfish may ask you to allow software from other sources.
3. Launch **Battery Overlay**. Pull down for **About** and the overlay controls.

The app uses the same package name and settings path as the original. Installing this build replaces the existing package. If a previous bar stays on screen after an upgrade, close the old settings windows and restart the phone.

## Try it

- **Start automatically** is on by default. Turn it off to skip the bar at your next login. Opening the app manually still starts the bar. Pull down and choose **Close overlay** to stop it now.
- **Top offset** leaves room for the Sailfish pull-down menu indicator. It defaults to 10 px in every app and adjusts from 0 to 20 px. Choose 0 for a flush top edge. The other three edges stay unchanged.
- Set **Fixed orientation** to **top** and enable **Follow notch**. Increase **Notch side trim** to move both bends inward. Increase **Notch bottom trim** to raise the bottom of the curve. Side trim now covers 0–60 px and bottom trim covers 0–20 px. New installs start at 24 px and 2 px respectively. Updates keep saved values. A light background makes small gaps easier to see.
- Enable **Show charging limit** and choose an **Above-limit color**. At 75% charge with an 85% limit, the first 75% shows the charge, the next 10% shows available capacity, and the final 15% uses the third color. Change the limit in Sailfish battery settings.
- Set **Show at or below** to 100% to keep the bar visible, or 30% to show it only at 30% and below.
- Enable **Different colors for charging status** to change the palette during active charging. When charging pauses at the system limit, the normal palette can return while the cable is still connected.

## Build from source

On a Mac with Apple Silicon, start Docker Desktop with Linux AMD64 emulation available. From the project directory run

```sh
./build-jp2026.sh
```

The script uses the community image `coderus/sailfishos-platform-sdk:5.0.0.43`. Docker needs network access for the initial image and package repositories. The script mounts the project read-only, builds an AArch64 RPM inside a temporary container and copies it into `RPMS/`. Use `SDK_VERSION` to try another compatible image tag. Other targets have not been verified.

## Compatibility and support

Development testing used a Jolla Phone 2026 running Sailfish OS 5.2.0.22. The app uses private Qt window properties and Sailfish-specific services. Check compatibility before deploying to other devices. Sailjail remains enabled. The RPM supplies a systemd user service. It checks the startup preference once per login. When the switch is off, the service exits immediately.

Read the [JP26 changelog](CHANGELOG.md) for all changes, known limitations, source layout and test instructions.

## Credits

- Original app and donation recipient — **CODeRUS**
- JP26 adaptation — **vibe coded for the jp26 by Beethoven**
- Original color selector — **kimmoli**

The About page retains the original PayPal link. Donations go to Coderus. The upstream RPM spec lists the license as WTFPL.
