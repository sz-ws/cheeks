<div align="center">

<img src="docs/images/icon.png" width="128" height="128" alt="Cheeks app icon: a white hamster with full cheeks">

# Cheeks

**Every menu bar icon, in a shelf that opens under the menu bar.** Click the hamster, click an icon, and its usual menu opens.

When the menu bar is full, macOS hides the icons that don't fit behind the notch. Cheeks shows all of them, and can keep the ones you rarely need out of the bar.

[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-3b82f6?style=flat-square)](LICENSE)
[![macOS 27](https://img.shields.io/badge/runs%20on-macOS%2027-000000?style=flat-square&logo=apple&logoColor=white)](#status)
[![Swift 6.4](https://img.shields.io/badge/Swift-6.4-f05138?style=flat-square&logo=swift&logoColor=white)](#build-from-source)
[![No network](https://img.shields.io/badge/network-none-555555?style=flat-square)](#permissions)

[English](README.md) · [繁體中文](README.zh-TW.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/shelf-dark.png">
  <img src="docs/images/shelf-light.png" width="480" alt="The open shelf: the menu bar's own icons in the top row, ten tucked icons below, and the line “10 tucked”">
</picture>

<sub>The shelf as Cheeks draws it. The menu bar and wallpaper around it are drawn for this picture, and a flat tint stands in for the glass.</sub>

</div>

> [!IMPORTANT]
> Cheeks needs macOS 27. [Download the latest release](https://github.com/sz-ws/cheeks/releases/latest), open the zip and move Cheeks to Applications.

## What it does

- **Shows every icon.** The top row of the shelf is the menu bar, with the same icons in the same order. Below it are the tucked icons: those macOS hid for lack of space, and those you put away.
- **Opens them.** Click an icon in the shelf to get the menu or window you would get in the menu bar.
- **Tidies the bar.** With tidying on, only the icons in the top row stay in the menu bar. [How that works](#how-tidying-works).
- **Keeps count.** The hamster's cheeks fill with the number of tucked icons. At 12 they are full.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hamster-dark.png">
  <img src="docs/images/hamster-light.png" width="482" alt="The hamster with 0, 3, 6, 9 and 12 or more tucked icons, its cheeks rounder each time">
</picture>
</div>

## Status

| | |
|---|---|
| **macOS** | 27 only. Developed and used on one Mac with macOS 27.4 and a notch |
| **External displays** | Not tested. Cheeks reads the menu bar of the main display |
| **Download** | [Latest release](https://github.com/sz-ws/cheeks/releases/latest), signed and notarized. Apple silicon only |
| **Languages** | English and Traditional Chinese, following the system |

## Using it

| Do this | To |
|---|---|
| Click the hamster, or press ⌥⌘B | Open or close the shelf |
| Click an icon in the shelf | Open its menu or window |
| Drag an icon up to the top row | Keep it in the menu bar, and tuck away everything outside that row |
| Drag an icon down from the top row | Tuck it away |
| Drag left or right in the top row | Change the order of the menu bar |
| ⌥-click the hamster | Turn tidying on or off |
| Right-click or ⌃-click the hamster | Settings, tidying, Quit |
| Right-click an icon in the shelf | Move it in or out of the menu bar, pin it, hide it from the shelf, open the app, show it in Finder |

With the shelf open, the keyboard works too: type to search by name, use the arrow keys and Return, or press ⌘1 to ⌘9 for the first nine icons, tucked ones first. Esc steps back. The shortcut can be changed or removed in Settings, where you can also have Cheeks open at login.

Putting icons away never moves the mouse. Changing the order does, because a ⌘-drag is the only way macOS offers. Cheeks waits until your hands are off the mouse and keyboard, then drags for you, which takes one to a few seconds. The clock and Control Center are fixed in place by macOS.

## How tidying works

System Settings › Menu Bar has a switch for each app's icon. To tuck an icon away, Cheeks turns that switch off; to bring it back, it turns it on. An app you have tucked away therefore shows as off in System Settings. The first time you turn tidying on, the icons to the right of the hamster stay; after that, the top row of the shelf decides.

**What is changed.** One value in one file: the list `trackedApplications` in `~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist`. Cheeks writes it through macOS's preferences service.

- It flips `isAllowed` for the apps you tuck away.
- If a switch is linked only to another copy of an app, and so does nothing for the one you are running, Cheeks adds the running app's bundle id to that app's entry. This addition stays.

**What is never changed.**

- Apps you turned off yourself. Cheeks notes every switch it turns off, before doing so, and turns on only those.
- Battery, Wi-Fi and the other icons macOS draws itself. Hide those in System Settings.
- Anything else in the file. If the list isn't in the form Cheeks knows, it stops tidying and writes nothing.

**When it is undone.** Turning tidying off or quitting Cheeks turns every noted switch back on, also when the process is ended with `kill`. After a crash or a force quit the icons come back the next time Cheeks opens. If one can't be restored, Cheeks says so, and you can turn it on in System Settings › Menu Bar.

If you turn a tucked app back on in System Settings while tidying is on, its icon stays in the menu bar.

## Hiding the protection override indicators

Since macOS 27.3, an app that uses System & App Protection Override is announced by a Live Activity, and by a menu bar icon once that is gone. Settings has a separate switch for each. Both are off by default and work only for the apps you select.

- **The Live Activity.** The same as the “Live Activity” switch each app has in System Settings › Privacy & Security › System & App Protection Override. Cheeks writes the same list: `APIUsageLiveActivityHiddenClients` in `com.apple.universalaccess`.
- **The icon.** macOS offers no way to turn it off. Cheeks uses the `trackedApplications` list described above, and adds an entry for `com.apple.accessibility.AXVisualSupportAgent`, which draws the icon, if there is none. That entry stays. The icon stands for all apps at once, so it remains while any app in use isn't selected.

These indicators tell you which apps can control your Mac. Select only apps you recognise. Turning a switch off or quitting Cheeks puts things back. What you turn back on in System Settings, Cheeks leaves on.

## Permissions

**Accessibility**, to read which icons are in the menu bar, press them for you, and drag them into a new order. macOS 27.3 lists it under System Settings › Privacy & Security › System & App Protection Override; before that it was called Accessibility. macOS warns that this lets Cheeks control your Mac. The permission really is that broad. Cheeks uses it for the menu bar only.

**Files.** The first time you tidy, macOS asks you to select `group.com.apple.controlcenter.plist`, described above. Access covers that file and nothing around it. Without it, the shelf works and tidying stays off. Hiding the protection override indicators also needs `~/Library/Preferences/com.apple.universalaccess.plist`, to see which apps are using the permission.

Cheeks does not ask for Screen Recording. It has no analytics. A downloaded release asks GitHub once a day whether a newer version exists, which you can turn off in Settings; that is its only use of the network. A build from source never connects. Its log holds counts and states, not the names of your apps.

## Build from source

You need macOS 27, Xcode 27 and Swift 6.4. One package is fetched: [Sparkle](https://sparkle-project.org), the updater.

```sh
git clone https://github.com/sz-ws/cheeks && cd cheeks
./scripts/build-app.sh
```

This makes `build/Cheeks.app`. Drag it to Applications and open it; the script neither installs nor launches anything.

The script signs with the first Apple Development certificate in your keychain. Without one it signs ad hoc, and macOS asks for the permission again after every build.

| Variable | Default | Meaning |
|---|---|---|
| `VERSION` | `0.2.0` | The version shown in Finder |
| `BUNDLE_ID` | `com.kuosuko.Cheeks` | The app's identity. macOS ties permissions and settings to it |

## Known limitations

- The shelf shows each app's icon, not the live picture from the menu bar. A meter's reading or a badge is not visible there.
- All icons of one app share one switch, so they are tucked away and brought back together.
- A few apps have no switch. Their icons stay in the menu bar.
- If another app uses the same shortcut, Cheeks usually can't tell, and both may respond.
- The format of the switch list is not documented by Apple and may change with a macOS update. So may the way the menu bar presents itself to Accessibility.

## FAQ

**Why did my mouse move by itself?** You changed the order of the menu bar, and Cheeks did the ⌘-drag for you. Moving the mouse meanwhile is safe. If you keep it busy for 30 seconds, Cheeks leaves the order as it was and tells you.

**An app is off in System Settings › Menu Bar. Was that Cheeks?** If tidying is on and the app's icon is in the shelf, yes. Turn tidying off to undo it.

**How do I uninstall it?** Quit Cheeks first, so every switch is turned back on, then move it to the Trash. If you deleted it after a crash, turn the remaining apps on in System Settings › Menu Bar.

**Can I hide an icon from the shelf too?** Yes, right-click a tucked icon and choose Hide from This Panel. Settings lists hidden icons and brings them back.

**Why a hamster?** It keeps things in its cheeks until they are needed.

## Development

```sh
swift build
NO_COLOR=1 swift test
```

The tests run on fake menu bars and throwaway settings. One suite, off by default, reads the real menu bar: `CHEEKS_LIVE=1 swift test --filter LiveBarTests`. It prints the apps it finds.

| Path | What it is |
|---|---|
| `Sources/Cheeks/` | The app: status item, shortcut, menu, and the one place where the other modules meet |
| `Sources/CheeksModel/` | Shared types, preferences, both languages |
| `Sources/CheeksBar/` | Reads the menu bar through Accessibility and presses icons |
| `Sources/CheeksSwitches/` | The switch list: access to the file, reading, writing, the notes for restoring |
| `Sources/CheeksTidy/` | Decides what leaves the bar, and drags icons into order |
| `Sources/CheeksShelf/` | The shelf: layout, search, keyboard, dragging |
| `Sources/CheeksSettings/` | The Settings and welcome windows |
| `Sources/CheeksMark/` | The hamster, as one path used everywhere |
| `scripts/build-app.sh` | Builds and signs `build/Cheeks.app` |
| `scripts/release.sh` | Makes a release: Developer ID signature, notarization, and the signed update feed. Uploads nothing |
| `scripts/make-icon.sh` | Builds the app icon from the hamster and `Resources/icon-background.png` |

Two commands help when something looks wrong:

```sh
build/Cheeks.app/Contents/MacOS/Cheeks --dump
build/Cheeks.app/Contents/MacOS/Cheeks --self-check shelf.png --tidy
```

`--dump` prints the icons and switches Cheeks can read, including the names of your apps. `--self-check` opens the shelf, saves it as a PNG and closes it; with `--tidy` it also tidies your real menu bar and puts it back. Quit Cheeks before running it.

The update window can be looked at without an update: `--update-preview <folder>` saves every state of it as a PNG, in both appearances.

See [CONTRIBUTING.md](CONTRIBUTING.md) before sending a change.

## License

Apache-2.0 (see [LICENSE](LICENSE)).
