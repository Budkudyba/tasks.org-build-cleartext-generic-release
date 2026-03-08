# [Tasks.org](https://github.com/tasks/tasks) cleartext `genericRelease` fork
*NOTE: this and all code is assisted by my pal chetjeepuhtea. It works for me. I have moderate ideas of what's going on, and there will be no guarantee of maintenance*

This bundle gives you the smallest release-only fork I could make for `tasks/tasks`:

- a **2-file patch** that enables app-wide cleartext traffic only for the `genericRelease` variant
- a `shell.nix` that provides a JDK 17 + Android SDK command-line toolchain
- a build script that applies the patch, generates a local signing key, builds the APK, and copies it to `dist/`

## What changes

The patch adds only these files:

- `app/src/genericRelease/AndroidManifest.xml`
- `app/src/genericRelease/res/xml/network_security_config.xml`

That means:

- upstream `main` stays untouched
- `googleplay` stays untouched
- `debug` stays untouched
- only **`genericRelease`** gets `android:networkSecurityConfig="@xml/network_security_config"`
- only **`genericRelease`** gets `<base-config cleartextTrafficPermitted="true" />`

## Why this should solve your issue

Tasks issue [`#2105`](https://github.com/tasks/tasks/issues/2105) is the Android cleartext policy block that happens when the APK does not opt into cleartext. Your forked `genericRelease` APK will opt in at the app level, so Android should allow HTTP for this app.

## Build requirements assumed here

This setup was written against the current upstream build metadata:

- JDK 17
- Gradle wrapper 9.3.1
- AGP 8.13.2
- compileSdk 36
- targetSdk 35
- minSdk 26

## Use it

Keep this bundle in its own working directory. The script expects this layout:

- `shell.nix`
- `cleartext-generic-release.patch`
- `scripts/build-generic-release.sh`

Then do everything from **this bundle directory**.

1. Enter the bundle directory
2. Start the toolchain shell:

```bash
nix-shell
```

3. Clone the Tasks repo from inside the shell:

```bash
git clone https://github.com/tasks/tasks.git
```

That creates `./tasks` under the current directory.

4. Build the release APK by passing the repo path explicitly:

```bash
./scripts/build-generic-release.sh "$PWD/tasks"
```

If you already cloned the repo earlier and just want to rebuild with upstream updates:

```bash
git -C "$PWD/tasks" pull --ff-only
./scripts/build-generic-release.sh "$PWD/tasks"
```

The script will:

- apply the patch if needed
- create `.keys/tasks-cleartext-release.jks` if needed
- save the signing secrets in `.keys/release-signing.env` if needed
- build `assembleGenericRelease`
- copy the final APK to `dist/tasks-cleartext-generic-release.apk`

## Install without adb

After the build:

1. uninstall the existing F-Droid Tasks app
2. copy `dist/tasks-cleartext-generic-release.apk` to the phone
3. open it from your browser or file manager
4. allow installs from that source if Android prompts you
5. install it

## Important note about updates

Keep the `.keys/` directory if you ever want to build future updates for this fork. If you lose that signing key, Android will treat future APKs as a different signer and you will need to uninstall/reinstall again.

## If nixpkgs is too old

This shell expects Android SDK packages new enough for platform/build-tools 36.0.0. If your current `nixpkgs` channel is older and does not provide them, switch to a newer `nixpkgs` / `nixpkgs-unstable` first.
