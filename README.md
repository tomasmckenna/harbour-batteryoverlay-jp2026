# Battery Overlay for the Jolla Phone 2026

**JP26 v0.1 (published)** · Sailfish OS · ARM64 · RPM `0.2.7-19`

**JP26 startup fix** — If RPM 0.2.7-19 fails to load because ContextKit is missing, build RPM 0.2.7-20 with `./build-jp2026.sh` and install the package from `RPMS/`.

Battery Overlay draws a thin, touch-through battery gauge along a screen edge. On the Jolla Phone 2026, the top bar can follow the camera notch. It can also show the unused range above the charging limit set in Sailfish.

https://github.com/tomasmckenna/harbour-batteryoverlay-jp2026/releases/download/v0.2.7-20/harbour-batteryoverlay-0.2.7-20.aarch64.rpm

This is a community adaptation of [CODeRUS’s Battery Overlay](https://github.com/CODeRUS/harbour-batteryoverlay). 

## Screenshots

<p align="center">
  <a href="screenshots/playlist-full.png?raw=true"><img src="screenshots/playlist-full.png" width="265" alt="Full playlist screen with the green battery bar around the notch"></a>
  <a href="screenshots/player-full.png?raw=true"><img src="screenshots/player-full.png" width="265" alt="Full music player screen with the cyan charging bar around the notch"></a>
</p>

Left shows the default battery colours. Right shows default charging colours. Both previews simulate the black camera cutout.
## Install

1. Download [`harbour-batteryoverlay-0.2.7-19.aarch64.rpm`](https://github.com/tomasmckenna/harbour-batteryoverlay-jp2026/releases/download/v0.1/harbour-batteryoverlay-0.2.7-19.aarch64.rpm) to the phone.
2. Open the RPM in Downloads and approve installation. 
3. Launch **Battery Overlay**. Pull down for **About** and the overlay controls.

The app uses the same package name and settings path as the original. Installing this build replaces the existing package. 

## Try it

- **Start automatically** is on by default. Turn it off to skip the bar at your next login. Opening the app manually still starts the bar. Pull down and choose **Close overlay** to stop it now.
- **Top offset** leaves room for the Sailfish pull-down menu indicator. It defaults to 10 px in every app and adjusts from 0 to 20 px. Choose 0 for a flush top edge. The other three edges stay unchanged.
- Set **Fixed orientation** to **top** and enable **Follow notch**. Increase **Notch side trim** to move both bends inward. Increase **Notch bottom trim** to raise the bottom of the curve. Side trim now covers 0–60 px and bottom trim covers 0–20 px. New installs start at 24 px and 2 px respectively. 
- Enable **Show charging limit** and choose an **Above-limit color**. At 75% charge with an 85% limit, the first 75% shows the charge, the next 10% shows available capacity, and the final 15% uses the third color. Change the limit in Sailfish battery settings.
- Set **Show at or below** to 100% to keep the bar visible, or 30% to show it only at 30% and below.
- Enable **Different colors for charging status** to use charging colors when the charger is connected below the system limit (RPM 0.2.7-20 onward).

## Build from source

```sh
./build-jp2026.sh
```

The script uses the community image `coderus/sailfishos-platform-sdk:5.0.0.43`. 
## Credits

- Original app — **CODeRUS**
- JP26 adaptation — **vibe coded for the jp26 by Beethoven**
- Original color selector — **kimmoli**

## Related
https://github.com/tomasmckenna/flatbat 
A similar app for Arch ^^
