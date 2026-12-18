# Contributing

Issues and pull requests are welcome, in English or Chinese.

- **No GPL code.** Cheeks is Apache-2.0. Do not copy or port code from Ice, Thaw or any other menu bar app under the GPL, and don't keep their source open while you write yours. Describing what macOS does is fine; say how you measured it.
- **No new dependencies, no private API, no new use of the network.** Sparkle, which updates a downloaded release, is the one dependency and the one thing that connects. A change that needs more should start as an issue.
- **Run the tests:** `NO_COLOR=1 swift test`. They use fake bars and throwaway settings, so your own menu bar stays as it is. Logic that can be tested without macOS gets a test.
- **Trying things live:** quit your own copy of Cheeks first. Use a throwaway status item of your own rather than someone else's icon, and leave the menu bar and the switches in System Settings › Menu Bar as you found them.
- **Text** goes through `tr("繁體中文", "English")`, both languages at once. Controls need a VoiceOver label.
- **Bug reports:** include the macOS version, whether the display has a notch, and how many displays are connected. `--dump` helps, but it lists the apps in your menu bar; remove what you don't want to share.
