# LUNA CARE — Flutter Hospital Management System

## Deploy to Vercel

1. Push the contents of this folder to the **root** of your GitHub repository.
2. In Vercel, import that repository.
3. Set **Root Directory** to `./` (the repository root containing `vercel.json` and `scripts/`).
4. Set **Framework Preset** to `Other`.
5. Use these build settings:
   - Build Command: `sh scripts/vercel-build.sh`
   - Output Directory: `build/web`
6. Deploy. The build script downloads the latest stable Flutter SDK when Flutter is not already available, runs `flutter pub get`, and creates the production web build.

## Firebase

The existing Firebase project configuration is preserved in `lib/firebase_options.dart` and `firebase.json`.
After deployment, ensure the Vercel production domain is listed in Firebase Console → Authentication → Settings → Authorized domains.

Publish the included `firestore.rules` to the existing Firebase project if those rules are intended for production. Do not create a new Firebase project.

## Build verification

The script checks for the Flutter Web output files. A complete Flutter compilation must run in Vercel (or another machine with Flutter and network access); this repair environment does not have the Flutter SDK or external network access, so a production compile could not be executed here.
