# ShiftHalf

![ShiftHalf app icon](docs/icon.png)

[繁體中文](README.zh-Hant.md) · [Privacy](PRIVACY.md) · [Test results](docs/TESTING.md)

Hold **Shift** in Apple Traditional Zhuyin to type half-width capital letters such as `MBP`. Release Shift to continue typing Chinese. Chinese punctuation keeps its normal width.

ShiftHalf is a native Swift menu-bar utility for Apple Silicon. The minimum build target is macOS 13. Version 1.0.0 was tested on **macOS 27.3 (26C62), Apple M5 Pro (Mac17,13)**. See the test results for coverage and limitations.

## Install

1. Download `ShiftHalf-v1.0.0-macOS-arm64.zip` and `SHA256SUMS.txt` from this repository’s Releases page. Run `shasum -a 256 -c SHA256SUMS.txt` from the download directory to check the archive.
2. Extract the ZIP and drag ShiftHalf to Applications. Open the app and look for **⇧A** in the menu bar. **Open Typing Test** lets you try it in its own window before granting access to other apps.
3. Select **Open … Settings** from the menu. macOS 27.3 calls the permission **System & App Protection Override**. macOS 27.0–27.2 uses **Device Control and Data Access**, and earlier systems use **Accessibility**. Add ShiftHalf and, where offered, select the apps you want to use. Use **Refresh Permissions and Input Source**, then try Shift + M, B, P in an allowed text editor with Apple Traditional Zhuyin active.

### Signing and first launch

The provided ZIP uses an **ad hoc** signature. Local signature validation passed. Gatekeeper rejected this build in an explicit assessment. The app has no Developer ID signature or Apple notarization, and macOS may block a downloaded copy. You can build locally from the reviewed source using the steps below. [Apple’s distribution documentation](https://developer.apple.com/macos/distribution/)

### Permission scope

Access lets ShiftHalf adjust the original event as it reaches a foreground app. On macOS 27.3, per-app authorization can limit this to selected apps. The event tap may be unavailable for some apps or permission configurations. Full control is optional and gives an app broad access to windows, keystrokes, and personal data. Review the scope in System Settings before granting access. [Apple’s permission guidance](https://support.apple.com/en-us/149699)

## Use

- **Enable Conversion** toggles conversion and remembers your choice. **Quit ShiftHalf** ends the background process.
- **Launch at Login** is off initially. It uses the system login item mechanism. System Settings may request approval.
- **Exclude** disables conversion in the current app. ShiftHalf automatically skips known game launchers, game categories, and secure keyboard input. For apps outside its built-in typing list, ShiftHalf requires an identifiable text field.
- Shift-only presses, other modifier combinations such as Command–Shift, and punctuation follow their normal paths. A custom shortcut using only Shift and a letter may see the modified flag. Use **Exclude** in affected apps.
- A capital letter can commit the current Zhuyin composition. Incomplete syllables may commit as Zhuyin symbols. Input layout positions follow ANSI A–Z. Eten Zhuyin and other input sources are outside the conversion rules.

Use one Shift utility at a time. When upgrading from the original ShiftZhuyin utility, quit it and turn off its login item before opening ShiftHalf. ShiftHalf uses a new bundle identifier. Grant permissions for it separately.

## Build and test

Install the Xcode Command Line Tools on an Apple Silicon Mac with `xcode-select --install`, then run:

```sh
./Scripts/build.sh
open build/ShiftHalf.app
./Scripts/test.sh --unit
./Scripts/test.sh
./Scripts/package.sh
```

The build creates an optimized `arm64` app in `build/`. The integration test opens a temporary AppKit window and requires Apple Traditional Zhuyin and an interactive desktop. Packaging writes the ZIP and SHA-256 list to `dist/`.

- `Sources/` contains the app and input rules.
- `Resources/` contains localization, bundle metadata, and the icon.
- `Tests/` and `Scripts/` contain local tests and build tools.
- `docs/` contains verification notes and release copy.

## Remove

1. Turn off **Launch at Login** in ShiftHalf and choose **Quit ShiftHalf**.
2. Remove the ShiftHalf entry from its permission panel in **System Settings → Privacy & Security**.
3. Move ShiftHalf.app to Trash. To remove its saved preferences, run `defaults delete app.shifthalf.ShiftHalf` as your user.

ShiftHalf uses standard macOS APIs. SIP can stay enabled.

## License

MIT © 2026 Willy Lin（林其緯）. The project includes no third-party libraries, fonts, or artwork. Builds use Apple SDK frameworks supplied with macOS. [License](LICENSE)
