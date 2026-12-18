# Habits

A personal iPhone app for tracking habits, organized into **Spaces**. Gym is the first space: build workout templates, log sets fast, and keep a full history. Food and Daily come later.

Native SwiftUI for iOS 26+, with SwiftData stored on the device only. The design is dark, Apple-style, and uses Liquid Glass controls.

## Requirements

- A Mac with Xcode 26 or newer
- An iPhone on iOS 26+ (built and tested on an iPhone 15 Pro)
- An Apple ID. The free Personal Team is enough to run on your own phone.

## Build and run

1. Clone the repo and open `Habits.xcodeproj` in Xcode.
2. Select the **Habits** target, open **Signing & Capabilities**, and set **Team** to your Personal Team.
3. Pick a destination from the device picker in the toolbar: an iPhone simulator, or your iPhone over a cable.
4. Press ⌘R.

The first install on a phone needs **Developer Mode** turned on (Settings → Privacy & Security → Developer Mode). You also need to trust your developer certificate (Settings → General → VPN & Device Management).

### Free account limits

- The app stops opening **7 days** after each install. Run it from Xcode again to reinstall. Reinstalling over the app keeps your data. **Deleting the app deletes everything that wasn't exported.**
- At most 3 self-built apps can be installed at once.
- App Store, TestFlight, iCloud sync and server-pushed Live Activities need the paid Apple Developer Program.

### Reinstall before it expires

The **Debug menu** (ladybug button, top right of the home screen) shows when this build was made, the day the install expires, and how many days are left. On the phone the date comes from the provisioning profile. In the simulator it's an estimate.

To reinstall, which keeps your data:

1. **Connect the phone.** Either plug it in with a cable, or use Wi-Fi: the phone and the Mac must be on the same network, and the phone must have been paired once over a cable with **Connect via network** turned on (Xcode → Window → Devices and Simulators).
2. **Unlock the phone.** If it asks, tap **Trust**.
3. In Xcode, **select the phone** in the device picker in the toolbar.
4. Press **⌘R** (Run).

Don't delete the app to "fix" an expired install. Running from Xcode again is enough, and deleting it erases all data that hasn't been exported.

### Debug tools

Debug builds have a ladybug button that opens the Debug menu:

- **Seed sample data**: fills an empty store with 4 templates and 8 weeks of workouts at launch and after a reset. Off by default, because a phone build signed with the free team is a Debug build that holds your real data. To seed for one run only, add the launch argument `-debug.seedSampleData YES`.
- **Design catalog**: every design token and shared component on one screen.
- **Reset data**: deletes all gym data, then reseeds if seeding is on.

None of this is compiled into Release builds.

### Tests

Press ⌘U to run the unit tests (Swift Testing) and the UI tests (XCUITest). CI runs the unit tests on every pull request.

## Project layout

```
Habits/
├── App/            App entry point, root view, assets
├── Core/           Shared models and services used by every space
├── DesignSystem/   Tokens and shared components (no raw values in screens)
└── Spaces/
    └── Gym/        The Gym space feature module
```

The folders are Xcode synchronized folders, so files added on disk show up in the project automatically.

## Workflow

Work is tracked in [GitHub Issues](https://github.com/ryanradtke03/habits/issues). Each issue maps to one task in the build plan (I1–I6, M0–M11) and lists its acceptance criteria as checkboxes.

### Branches

One branch per issue, named `<task-id>-<short-description>` in lowercase:

```
i3a-models
0-1-color-tokens
5-4a-exercise-picker
```

Branch off `main`, open a pull request back into `main`, and merge when every acceptance box is ticked.

### Commits

Start each commit message with the task ID so history maps to the plan:

```
I3a: add SwiftData models
5.4a: exercise picker search
```

Put `Closes #<issue>` in the pull request description so merging closes the issue.

### Definition of done

- Every acceptance criterion is checked on the iPhone, not only the simulator
- Works in Dark Mode, with Reduce Transparency, and at the largest Dynamic Type size
- Every button has an accessibility label and a touch target of at least 44 pt
- Data survives force-quitting and relaunching the app
- Unit tests cover any model logic added
