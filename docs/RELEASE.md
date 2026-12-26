# Releasing Labra

## Make a release

1. Raise the version in `app/pubspec.yaml`, for example `0.9.1+2`, and in `app/lib/app.dart`. The number after `+` must go up every time, or Android refuses the update.
2. If the package `pdfium_dart` changed, look up its version of PDFium, write it in `tool/pdfium_licences.py`, and run that.
3. Run the checks in the [README](../README.md#building).
4. Run `pwsh tool/release.ps1`. Add `-Only Windows` or `-Only Android` to build one of them.
5. Install both on top of the version before, and check that a project is still there.
6. Push the tag `v<version>`. Then make a release from it on GitHub's website, signed in, and add the installer and the APK there. Mark versions below 1.0 as a pre-release.
7. In [Labra-site](https://github.com/MrLeitexxx/Labra-site), put the new version in the download links in `index.html`. If the help changed, run `python tool/build_help.py <folder of the website>` here.

Publish the release before the website, or its download links lead nowhere.

The files appear in `build/release/`:

| File | For |
|---|---|
| `Labra-<version>-windows-setup.exe` | Windows 10 and 11, 64-bit. Installs for the current user, without administrator rights |
| `Labra-<version>-android.apk` | Installing on Android directly |
| `Labra-<version>-play-store.aab` | Uploading to Google Play. Can't be installed directly |

The script needs Flutter in the PATH, the release key below, Visual Studio with C++, and Inno Setup 6 (`winget install JRSoftware.InnoSetup`).

## The release key

The Android build needs `app/android/key.properties` and `app/android/labra-release.jks`. Git ignores both. Labra has its own key, not Bizzilla's.

**Keep a copy of both files somewhere safe, such as a password manager.** Without them, nobody can update the installed app: people would have to uninstall it, which deletes their projects. Never publish them.

Fingerprint (SHA-256), which is not secret:

`5B:FB:AC:09:E2:E8:4B:4A:8B:64:25:FE:02:E6:5C:60:C5:95:E4:8B:18:D7:3F:A5:51:5D:88:3C:01:EF:89:E3`

## Windows

The installer isn't signed, so Windows may warn about an unknown publisher (**More info → Run anyway**). A code-signing certificate can help, but costs money.

A double-click opens `.labra` files in Labra. Charts of other programs keep opening in the program that opened them before, and Labra is one more choice under **Open with**.

To test the installer apart from the real app, give Inno Setup another `AppName` and `AppGuid`, as in `/DAppName="Labra Test"`.

## Android outside Google Play

Google is introducing [developer verification](https://developer.android.com/developer-verification): Android will make it harder to install or update apps from developers who haven't confirmed their identity and registered the app. Checked on 26 December 2026:

- Since 30 September 2026 it applies to certain app stores in Brazil, Indonesia, Singapore and Thailand. It doesn't apply yet to an APK that people install themselves. Google plans it worldwide, for all apps, in 2027, and gives no month.
- To register, use a verified Google Play Console account, which can also hold apps that aren't on Google Play, or an Android Developer Console account ($25, with ID and proof of address). A free account without ID covers 50 devices.
- Registering needs the package name `com.leitex.labra` and the fingerprint above. Google may also ask for an APK signed with the release key, with a piece of text from Google in its `assets` folder.
- Without registration, people must first go through Android's "advanced flow", which includes a restart and a one-day wait.

## Before version 1.0

- [x] The app has its own icon (`python branding/render.py` makes all sizes).
- [x] The app shows the licences of everything in it, also of PDFium.
- [x] The app links to the source code. The licence requires that people can get it.
- [x] Make the release key.
- [x] The installer was tested: install, double-click, update while Labra runs, and uninstall.
- [ ] Back up the two key files.
- [ ] Search the trademark registers for the name: [TMview](https://www.tmdn.org/tmview/) covers Europe and many other countries, and the [USPTO](https://tmsearch.uspto.gov/) the United States. A web search on 26 December 2026 found no software called Labra, but doesn't cover the registers.
- [ ] Register the app for developer verification.
- [ ] A few stitchers have tried it with their own patterns ([how](TESTING.md)).
- [ ] Someone who uses a screen reader has tried it.
- [ ] A native speaker has read the Italian texts.
- [ ] On a real phone: marking with a finger, sharing a chart to Labra, a large chart, and moving a project to the PC.
- [ ] Set the version to 1.0.0. Take the text about an early version off the first screen, and the text about a test version off the website.
