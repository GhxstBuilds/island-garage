# Island Garage 4

A pixel garage for the Dynamic Island, Lock Screen, and Home Screen. Choose from 56 cars, trucks and motorcycles. The fuel gauge follows the last battery reading from your iPhone.

## Using the garage

- **Garage** • Swipe the road or use its arrows to change rides. Tap a star to favorite a vehicle. Tap an empty Dream Garage slot to save a snapshot, tap a saved slot to load it, or choose Edit to replace or clear it. The share button makes a 1200 × 1500 build card that includes your plate.
- **Fleet** • Search by make, model, year, engine, or drivetrain. Combine category and favorite filters, or sort by power, speed, mileage, year, or make.
- **Studio** • Choose a preset or mix a custom paint. Set the plate and lights. Each vehicle remembers its last build. Auto scenery uses the local time of day.
- **Settings** • Preview the compact Island, choose your readout and units, schedule a refresh reminder, or save and restore a JSON backup with Files. Restore replaces your garage after confirmation. It keeps this phone’s current session and reminder preference.

Park holds still, Idle gently bobs, and Cruise moves the road in the app. Distance is simulated at 0.6 miles per minute in Cruise. Auto Pit Stop pauses travel when the app detects charging. iOS controls refreshes outside the app. Reopen Island Garage to sync battery, mileage and scenery. A Live Activity lasts up to eight hours and can end earlier. The optional reminder is scheduled for 7 hours and 45 minutes after starting.

Requires iOS 16.2 or later. The compact display needs a Dynamic Island. Home Screen widget customization requires iOS 17 or later and is independent of the in-app build.

## Install the development build

1. Open the [iPhone workflow](https://github.com/GhxstBuilds/island-garage/actions/workflows/ios.yml), choose a successful v4 run and download **IslandGarage-unsigned** while signed in to GitHub.
2. Extract the artifact ZIP once. Keep the resulting `IslandGarage.ipa` intact.
3. In Signulous, upload the IPA for signing and installation. Keep the bundled widget extension enabled. Without it the Live Activity and widgets cannot appear. For alternate signing instructions see [INSTALL.md](INSTALL.md).
4. Allow Live Activities for Island Garage in iPhone Settings. Open Garage and tap **Start Live Activity**.

Back up before deleting or re-signing an existing installation. The app reads v3 saves when iOS preserves the app container. A changed bundle identifier or signing identity can result in a fresh installation. The published [build 10 release](https://github.com/GhxstBuilds/island-garage/releases/tag/v1.0) predates this branch.

## Build and test

On a Mac with Xcode, XcodeGen and Python 3, run `bash build_ipa.sh` from the checkout. The script imports NewSprites, generates the Xcode project, builds for iPhone, checks both bundles, and writes an unsigned IPA. The project and build folder are generated locally.

The GitHub workflow runs the model checks in `Tests/main.swift`, builds the IPA, then launches the Debug app on an iPhone simulator and captures the four tabs. Simulator screenshots do not verify signing or Live Activity presentation on a physical device. Test starting, refreshing and ending an activity on the signed device, including the Lock Screen, compact and expanded Island. Check charging, the widget gallery, and a reminder with notifications enabled.

The original icon, sprites and fonts were recovered from this project's build 10 source archive. The new backgrounds are included as PNG assets. Run `python3 Tools/landscapes.py` with Pillow to regenerate them.

## Credits

Free fan-made toy. Not affiliated with Apple or any car manufacturer. Vehicle makes, models and names are trademarks of their respective manufacturers. The license covers code and original artwork only.

## License

PolyForm Noncommercial 1.0.0 - see the LICENSE file. Free for
personal and other noncommercial use, with credit to
GhxstBuilds. Selling this app or its code, or making
money from them in any way, is not permitted.
