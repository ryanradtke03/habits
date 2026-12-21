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

- The app stops opening when its provisioning profile expires. That's **7 days after Xcode created the profile**, which can be sooner than 7 days after your latest install. Run it from Xcode again to renew and reinstall. Reinstalling over the app keeps your data. **Deleting the app deletes everything that wasn't exported.**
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

#### Automatic reinstall (L9)

`scripts/reinstall-phone.sh` rebuilds `origin/main` in its own copy (`~/Library/Caches/habits-reinstall`) and installs it over the app on the phone, keeping its data. It only does this when the free profiles expire within 2 days, so it is safe to run daily; `--force` rebuilds anyway. It logs to `~/Library/Logs/habits-reinstall.log` and shows a notification on success or failure.

```bash
scripts/install-reinstall-job.sh
```

runs a copy of it every day at 10:00 (or on the next wake) through launchd, building from the main checkout; run it again after changing the script, and `--remove` takes the job down. Xcode must be signed in to the Apple ID under Settings → Accounts, or new profiles can't be made. The Mac must be awake and logged in, and the phone reachable on the same Wi-Fi. Not needed with the paid developer program.

### Debug tools

Debug builds have a ladybug button that opens the Debug menu:

- **Seed sample data**: fills an empty store with 4 templates and 8 weeks of workouts at launch and after a reset. Off by default, because a phone build signed with the free team is a Debug build that holds your real data. To seed for one run only, add the launch argument `-debug.seedSampleData YES`.
- **Design catalog**: every design token and shared component on one screen.
- **Reset data**: deletes all gym data, then reseeds if seeding is on.

None of this is compiled into Release builds.

### Tests

Press ⌘U to run the unit tests (Swift Testing) and the UI tests (XCUITest). CI runs the unit tests on every pull request.

## Device spike results

Checked on the iPhone 15 Pro (iOS 26) with the **free Personal Team** on Dec 17, 2026. The throwaway spike code is on the [`i6-device-spikes`](https://github.com/ryanradtke03/habits/tree/i6-device-spikes) branch.

### I6b: Live Activity on the free Personal Team: works

- A widget extension (`HabitsWidgets`) signs and installs with the free team. Xcode creates a provisioning profile for the extension's own bundle ID automatically.
- `Activity.request` starts a Live Activity from the app. It shows on the Lock Screen and in the Dynamic Island, with a running timer.
- `activity.update(_:)` from the app updates it locally: the set count changed on each "Log set".
- What it needs: `NSSupportsLiveActivities = YES` in the app's Info.plist, and the `ActivityAttributes` type compiled into both the app and the extension (a shared folder that belongs to both targets).
- Not tested and not needed: server push updates, which do require the paid program. The plan only uses local updates, so **L1–L4 can go ahead without paying**.

### I6c: Liquid Glass button: works

- A button with `.glassEffect(.regular.interactive(), in: .capsule)` renders as Liquid Glass over a colorful background.
- With **Reduce Transparency** on, the fallback (`@Environment(\.accessibilityReduceTransparency)` → solid capsule) shows a solid button. M0's glass modifiers (0.4) should use the same pattern.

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
