# Solitaire Collection

Phone app that holds solitaire Variants. Felt-banner chrome (Collection start pages, About, win, loss) plus layout A table and a bottom thumb dock (**Hint**, **Undo**, **New Game**, **Start**). When a Tableau pile would sit under the dock, the dock auto-hides and **Menu** brings it back. Klondike and Spider are playable.

## Run

```bash
cd src/solitaire-collection-flutter
flutter run                 # connected Android device
flutter build apk           # sideload: build/app/outputs/flutter-apk/app-release.apk
flutter run -d linux        # desktop, for layout checks
open -a Simulator && flutter run -d ios
flutter build ios --simulator
# Simulator app: build/ios/iphonesimulator/Runner.app
flutter build ipa --export-method development
# Device IPA: build/ios/ipa/solitaire_collection.ipa
flutter devices
flutter install -d <UDID> --use-application-binary=build/ios/ipa/solitaire_collection.ipa
```

iOS needs **macOS and Xcode**. This tree has no iOS plugins, so CocoaPods is not required (Flutter doctor may still warn).

**Physical iPhone, connected debug:** USB-connect and tap Trust This Computer; turn on Developer Mode (Settings → Privacy & Security); add your Apple ID in Xcode → Settings → Accounts; in `ios/Runner.xcworkspace`, Runner target → Signing & Capabilities, leave Automatically manage signing on and pick that Team; then `flutter run`.

**Physical iPhone, unplug and play** (the APK-sideload counterpart): same signing as above, then `flutter build ipa --export-method development` and USB `flutter install --use-application-binary=build/ios/ipa/solitaire_collection.ipa`. Do not use plain `flutter build ipa` (App Store export). Wireless install is unreliable; use USB. The first time on a **new** phone, if it will not launch: Settings → General → VPN & Device Management → trust the developer. Then unplug and tap **Solitaire Collection**. A free Apple ID is enough. The development profile expires after **7 days** — rebuild and reinstall. The paid Apple Developer Program is only for TestFlight / App Store. Details: [ios-disconnected-device-install.md](../../docs/research/ios-disconnected-device-install.md).

First launch: the **Collection screen** on the **Klondike** start page. After that the app opens on the last Variant that was played. Swipe or tap the page dots to move between **Klondike** and **Spider**. **New Game**, **Winning deal**, **Settings**, and **About** appear on each Variant start page. **New Game** deals a Game. Klondike **Winning deal** uses a shipped pool. Spider **Winning deal** uses a shipped pool for **1-suit** and **2-suit**. **4-suit** still deals from a seed the same way as **New Game** until a 4-suit pool ships. **Resume** appears after you leave an unfinished Game via **Start**. Each Variant keeps its own unfinished Game. Win/loss end the Game (no Resume). New Game confirms when it would discard an unfinished Game. Spider Settings choose **1-suit**, **2-suit**, or **4-suit**. **2-suit** uses Spades and Hearts. Version **0.1.0**.

Cards are still placeholder faces/backs; About already credits Fomin/Atlas. Portrait and landscape both put Foundations on the left and Stock/Waste on the right; **Left-handed** in Settings restores that pair on the left and puts Hint, Undo, New Game, and Start on the left of the screen. **Waste on left** puts Waste to the left of Stock in both layouts.

## Analyze / format / test

```bash
flutter pub get
flutter analyze
dart format .
flutter test
```
