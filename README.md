# LUNA CARE — Vercel deployment

## Required Vercel settings

- Root Directory: `./` (repository root; this folder must contain `vercel.json`, `vercel-build.sh`, and `pubspec.yaml`)
- Framework Preset: `Other`
- Build Command: `sh vercel-build.sh`
- Output Directory: `build/web`
- Install Command: leave the value from `vercel.json` or set it to `echo 'Dependencies are installed by vercel-build.sh'`

The root-level `vercel-build.sh` is intentionally used to avoid a missing nested `scripts/` path. A copy remains at `scripts/vercel-build.sh` for compatibility with older project settings.

The script checks required commands, installs the stable Flutter SDK if necessary, resolves dependencies, builds Flutter Web in release mode, and verifies the expected output files.

## Firebase

Existing Firebase configuration files are preserved. After deployment, ensure the production Vercel domain is authorized in Firebase Authentication settings.

A full Flutter build must run in Vercel because this environment does not have Flutter SDK/network access. If the build fails, copy the first actual `ERROR:` line above the final Vercel exit-code message.
