# Christmas fireplace home screen for the Nvidia Shield

A crackling fireplace behind a single row of apps, made with [Projectivy Launcher](https://github.com/spocky/miproja1). The app names are white until you select one, then they show their real colours.

![The finished home screen with YouTube selected](images/home-youtube.jpg)

| iPlayer selected | Moonlight selected |
| --- | --- |
| ![iPlayer selected](images/home-iplayer.jpg) | ![Moonlight selected](images/home-moonlight.jpg) |

Projectivy can't draw a dock behind the apps. The frosted bar is part of the wallpaper video, and the app row is lined up on top of it.

## What's here

- `build-wallpaper.sh` downloads one minute of the fireplace video, makes it loop without a visible jump, and draws the dock.
- `icons/` has ten app icons, each named after its app's Android package.

The fireplace video isn't included because it isn't mine to share. It's [Christmas Eve Fireplace 10 Hours 4K](https://www.youtube.com/watch?v=J1xbHuZEUgE) by Alpine Fireplace. The script downloads it for you.

## What you need

- An Nvidia Shield with [Projectivy Launcher](https://play.google.com/store/apps/details?id=com.spocky.projengmenu). Custom wallpapers and icons may need its premium upgrade. I used version 4.74 on a 2019 Shield TV Pro.
- A Mac or Linux computer. On Windows, use WSL.
- [ffmpeg](https://ffmpeg.org/download.html), [yt-dlp](https://github.com/yt-dlp/yt-dlp#installation) and [adb](https://developer.android.com/tools/releases/platform-tools).

On a Mac with [Homebrew](https://brew.sh), this installs all three:

```bash
brew install ffmpeg yt-dlp && brew install --cask android-platform-tools
```

## 1. Build the wallpaper

Download this repo, open a terminal in its folder and run:

```bash
./build-wallpaper.sh
```

This makes `fireplace-dock-4k.mp4`. It can take several minutes.

The dock is sized for ten apps. If you have a different number, say how many:

```bash
APPS=8 ./build-wallpaper.sh
```

More than ten won't fit across the screen at this size. To use your own video, pass it to the script:

```bash
./build-wallpaper.sh my-clip.mp4
```

## 2. Connect to the Shield

1. On the Shield, open Settings > Device Preferences > About and press **Build** seven times.
2. Go back to Device Preferences > Developer options and turn on **Network debugging**.
3. Find the Shield's IP address in its network settings.
4. Connect from your computer, using that address, and accept the prompt on the TV:

```bash
adb connect YOUR_SHIELD_IP:5555
```

## 3. Copy the files over

```bash
adb shell mkdir -p /sdcard/Pictures/AppIcons /sdcard/Android/data/com.spocky.projengmenu/files/wallpapers
```

```bash
adb push icons/. /sdcard/Pictures/AppIcons/
```

```bash
adb push fireplace-dock-4k.mp4 /sdcard/Android/data/com.spocky.projengmenu/files/wallpapers/
```

Keep the video as the only file in the wallpapers folder, or Projectivy will switch between them.

## 4. Set up Projectivy

Make a backup in Projectivy's settings first, so you can go back.

**Wallpaper** (Appearance > Wallpaper)

| Setting | Value |
| --- | --- |
| Source | Folder |
| Ignore timer | Off. When it's on, the video fades on every loop |
| Volume | 0 |
| Tunneling | On |
| Update delay | 60 minutes |

**App row** (side panel > Edit categories > your apps category)

| Setting | Value |
| --- | --- |
| Grid | Off |
| Advanced settings > Start margin | 6% |

Hide the other categories so only this row is left.

**Cards** (Appearance > Cards)

| Setting | Value |
| --- | --- |
| Show title | Off |
| Background colour | Transparent |
| Custom icon tint | White, about 45% |
| Focused card > Size | 1, so it doesn't grow |
| Focused card > Effect | None |
| Focused card > Colours override | Custom, with no background and the **X** swatch as the icon tint |

Also turn on **Tint customised icons** under Appearance > Categories / Channels. The **X** swatch means no tint, which is what lets the real colours show.

**Everything else** (Appearance)

- Status Bar: turn off the clock and any icons you don't want.
- Launcher Idle Mode: set UI Opacity to 100%, or the apps fade and leave an empty dock.

If you hide the settings icon, you can still open settings by pressing up, right, down, left, up, right, down, left on the remote.

## 5. Add the icons

Long-press an app, choose **Change icon** and pick its file from `Pictures/AppIcons`.

| File | App |
| --- | --- |
| `com.nvidia.bbciplayer.png` | BBC iPlayer |
| `com.disney.disneyplus.png` | Disney+ |
| `com.nuvio.app.png` | Nuvio |
| `com.amazon.amazonvideo.livingroom.png` | Prime Video |
| `com.limelight.png` | Moonlight |
| `org.smarttube.beta.png` | YouTube (I use it for SmartTube) |
| `com.s0und.s0undtv.png` | Twitch (I use it for S0undTV) |
| `com.spotify.tv.android.png` | Spotify |
| `air.ITVMobilePlayer.png` | ITVX |
| `com.netflix.ninja.png` | Netflix |

To make your own, use a 960x540 PNG with a transparent background. The tint turns every colour white, so cut details out as holes instead of drawing them in white.

If you replace an icon file later, pick it again from the **Change icon** menu. Projectivy doesn't notice the change by itself.

## 6. Line the row up with the dock

Adjust the top margin, card size and card spacing until the row sits in the dock. These are the positions I ended up with, on a 1920x1080 grid:

- The first card starts 96 px from the left.
- Each card starts 170 px after the one before it.
- The middle of the row is about 892 px from the top.

Layout changes only show after Projectivy restarts:

```bash
adb shell am force-stop com.spocky.projengmenu
```

Then press Home on the remote.

If it's easier to move the dock than the row, rebuild the video with new numbers. They're in 4K pixels, so double anything you measure on the 1080p grid:

```bash
DOCK_X=140 DOCK_Y=1672 DOCK_W=3464 DOCK_H=232 ./build-wallpaper.sh
```

## Optional: a fireplace screensaver

This plays the same fireplace, without the dock, when the Shield is idle. It uses the free [Aerial Views](https://github.com/theothernt/AerialViews) app.

1. Install Aerial Views from the Play Store. If it appears in your app row, hide it from its card menu, because it pushes the other icons out of line.
2. Download 30 minutes of the video. It's about 1.7 GB, so check the Shield has room.

```bash
yt-dlp --download-sections "*0-1800" -f 313 -o fireplace-30min-4k.webm "https://www.youtube.com/watch?v=J1xbHuZEUgE"
```

3. Copy it to the Shield:

```bash
adb shell mkdir -p /sdcard/AerialViews
```

```bash
adb push fireplace-30min-4k.webm /sdcard/AerialViews/
```

4. In Aerial Views, turn off every online source. Turn on the local source, set it to folder access, and choose the internal volume and `/AerialViews`.
5. Set all the overlays to Empty and turn Loop on.
6. Note your current screensaver, in case you want it back:

```bash
adb shell settings get secure screensaver_components
```

7. Switch to Aerial Views:

```bash
adb shell settings put secure screensaver_components com.neilturner.aerialviews/.ui.screensaver.DreamActivity
```

Use a long clip here. Aerial Views fades to black each time a video restarts, so a short loop would keep blinking.

## Undo it

Restore your Projectivy backup. If you changed the screensaver, run the command from step 7 with the value you noted in step 6.

When you've finished, turn **Network debugging** off again on the Shield.

## Credits

The fireplace video belongs to Alpine Fireplace. App names and logos are trademarks of their owners, and this project isn't connected to any of them.
