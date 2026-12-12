# CLAUDE.md — install English Words on the user's iPhone

You are running on the user's Mac. Your job: get this app built and installed on
their iPhone with as little effort from them as possible.

- Talk to the user in **Ukrainian**, short and friendly. They are not a developer.
- Do the terminal work yourself. Ask the user only for things that need their hands
  (GUI clicks, the phone, passwords). Give one step at a time and wait for "готово".
- Never ask for or type their Apple ID password; they enter it themselves in Xcode.
- Do not modify the Swift code unless a build error requires it; if you do, keep the
  change minimal and tell the user.

## Project facts

- XcodeGen project: `project.yml` → `setup.sh` generates `EnglishWords.xcodeproj`
  and writes `local.yml` (bundle prefix, team, App Group). Both are git-ignored.
- Targets: `EnglishWords` (app) and `EnglishWordsWidget` (widget extension), iOS 17+.
- Bundle id: `$(cat .bundle_prefix).englishwords`, widget `….englishwords.widget`.
- App Group `group.<prefix>.englishwords` shares custom words with the widget.
  Fallback without it: `./setup.sh --no-app-group` (the widget then shows only built-in words).

## Playbook

Run each check, fix what fails, then move on.

### 1. Xcode
```bash
xcode-select -p && xcodebuild -version
```
- Not installed → ask the user to install **Xcode** from the App Store (it is large,
  takes a while) and open it once to install components. Wait.
- `xcode-select` points to CommandLineTools → ask the user to run
  `sudo xcode-select -s /Applications/Xcode.app` (needs their password).
- License not accepted → ask the user to run `sudo xcodebuild -license accept`.
- Make sure the iOS platform is installed: `xcodebuild -showsdks | grep iphoneos`.
  If missing: `xcodebuild -downloadPlatform iOS`.

### 2. Apple ID in Xcode (user does this)
Ask: Xcode → Settings → Accounts → `+` → Apple ID → sign in. A free account is fine.
Then find the team id yourself:
```bash
defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier 2>/dev/null
defaults read com.apple.dt.Xcode IDEProvisioningTeams 2>/dev/null
security find-certificate -c "Apple Development" -p 2>/dev/null | openssl x509 -noout -subject
```
The team id is the 10-character value (`teamID` / `OU=`). A free account shows
"Personal Team". If nothing is found yet, it appears after the first signed build in step 5;
you can also ask the user to open the project once and pick the team under
Signing & Capabilities for both targets.

### 3. Generate the project
```bash
chmod +x setup.sh && ./setup.sh
```
If `local.yml` has an empty `DEVELOPMENT_TEAM`, set it to the team id from step 2
and run `./setup.sh` again (it keeps `.bundle_prefix`). `setup.sh` opens Xcode; that is fine.

### 4. iPhone (user does this)
1. Connect the iPhone with a cable, unlock it, tap **Довіряти / Trust**.
2. Settings → Privacy & Security → **Developer Mode** → On → restart → confirm.
   (The option appears only after the phone has been connected to Xcode once.)

Find the device:
```bash
xcrun devicectl list devices
xcodebuild -project EnglishWords.xcodeproj -scheme EnglishWords -showdestinations
```

### 5. Build, install, launch
```bash
TEAM=<team id>
UDID=<device id from -showdestinations>
xcodebuild -project EnglishWords.xcodeproj -scheme EnglishWords \
  -destination "platform=iOS,id=$UDID" \
  -derivedDataPath build -allowProvisioningUpdates \
  DEVELOPMENT_TEAM=$TEAM build
xcrun devicectl device install app --device "$UDID" build/Build/Products/Debug-iphoneos/EnglishWords.app
xcrun devicectl device process launch --device "$UDID" "$(cat .bundle_prefix).englishwords"
```
Launch fails with an "untrusted developer" / profile error → ask the user:
Settings → General → VPN & Device Management → their Apple ID → **Trust**. Then launch again.

### 6. Widgets (user does this)
Tell them: long-press the home screen → Edit → Add Widget → **English Words**;
for the lock screen: long-press the lock screen → Customize → Lock Screen → widget area → English Words.
Words can be imported in the app: Словник → `+` → Імпорт списку.

## Known errors

| Error | Fix |
|---|---|
| `Personal development teams … do not support the App Groups capability` | `./setup.sh --no-app-group`, rebuild. Tell the user the widget will show only built-in words. |
| `Failed to register bundle identifier` / `is not available` | `rm .bundle_prefix && ./setup.sh`, rebuild. |
| `No Account for Team` / `No profiles for …` | The Apple ID is not added in Xcode (step 2) or the wrong team id. |
| `Maximum number of apps for free development profiles` | Free accounts allow 3 apps at a time: ask the user to delete another sideloaded app from the phone. |
| `Developer Mode disabled` | Step 4.2. |
| Device not listed | Cable, unlock, Trust prompt; then `xcrun devicectl list devices` again. |

## After 7 days

A free Apple ID signs the app for 7 days. When the app stops opening, the user can just
run Claude here again and say "переустанови додаток": repeat step 5. Data on the phone is kept.

## Done

Finish with a short Ukrainian summary: what was installed, how to add the widgets,
and the 7-day reminder.
