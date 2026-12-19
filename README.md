# LUNA CARE — Vercel deployment

Flutter Web app (Firebase project `luna-care-9aa2c`) deployed as a static site on Vercel.

## Vercel project settings

| Setting | Value |
|---|---|
| Root Directory | the folder that contains `pubspec.yaml`, `vercel.json` and `vercel-build.sh` (`./` if they are at the top of the repository) |
| Framework Preset | `Other` |
| Build Command | `bash vercel-build.sh` (already set in `vercel.json`) |
| Output Directory | `build/web` (already set in `vercel.json`) |
| Install Command | leave as set in `vercel.json` |
| Node.js Version | any supported version (Node is not used by the build) |

`vercel.json` sets the build, install and output values, so they override the dashboard fields.

## What the build does

`vercel-build.sh`:
1. Checks for `git`, `curl`, `unzip` and `which`, and installs any that are missing with `dnf`.
2. Marks git directories as trusted (`safe.directory`). This fixes the earlier exit code 128.
3. Clones Flutter **3.47.9** (stable; ships Dart 3.13.x, matching `sdk: ^3.13.4` and `pubspec.lock`).
4. Checks that the Dart version is >= 3.13.4.
5. Runs `flutter pub get` and `flutter build web --release --base-href /`.
6. Verifies that `build/web/index.html`, `flutter_bootstrap.js`, `main.dart.js` and `assets/` exist.

To use a different Flutter release, add a Vercel environment variable `FLUTTER_VERSION` (for example `3.47.5`).

`scripts/vercel-build.sh` only forwards to the root script, so older settings that point at it still work.

## Firebase

`lib/firebase_options.dart`, `firebase.json` and `firestore.rules` are unchanged.
After the first deployment, add your Vercel domain (for example `luna-care.vercel.app`) in
Firebase Console → Authentication → Settings → Authorized domains, or sign-in will be blocked on the live site.
