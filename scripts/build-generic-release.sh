#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ARTIFACT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="${1:-$PWD}"

if [[ ! -d "$REPO_ROOT" ]]; then
  echo "Repo root does not exist: $REPO_ROOT" >&2
  exit 1
fi

if [[ ! -f "$REPO_ROOT/gradlew" ]]; then
  echo "Not a Tasks repo root (missing gradlew): $REPO_ROOT" >&2
  exit 1
fi

MANIFEST_DIR="$REPO_ROOT/app/src/genericRelease"
XML_DIR="$REPO_ROOT/app/src/genericRelease/res/xml"
MANIFEST_FILE="$MANIFEST_DIR/AndroidManifest.xml"
XML_FILE="$XML_DIR/network_security_config.xml"
KEY_DIR="$REPO_ROOT/.keys"
DIST_DIR="$REPO_ROOT/dist"
KEYSTORE="$KEY_DIR/tasks-cleartext-release.jks"
ENV_FILE="$KEY_DIR/release-signing.env"

mkdir -p "$MANIFEST_DIR" "$XML_DIR" "$KEY_DIR" "$DIST_DIR"

cat > "$MANIFEST_FILE" <<'MANIFESTEOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:networkSecurityConfig="@xml/network_security_config" />
</manifest>
MANIFESTEOF

cat > "$XML_FILE" <<'XMLEOF'
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="true" />
</network-security-config>
XMLEOF

echo "Wrote release-only cleartext override files under app/src/genericRelease/"

if [[ ! -f "$ENV_FILE" ]]; then
STORE_PASSWORD="$(python3 - <<'PY'
import secrets
print(secrets.token_urlsafe(24))
PY
)"
KEY_PASSWORD="$STORE_PASSWORD"
KEY_ALIAS="taskscleartext"

  cat > "$ENV_FILE" <<EOF2
export TASKS_STORE_FILE="$KEYSTORE"
export TASKS_STORE_PASSWORD="$STORE_PASSWORD"
export TASKS_KEY_ALIAS="$KEY_ALIAS"
export TASKS_KEY_PASSWORD="$KEY_PASSWORD"
EOF2

  chmod 600 "$ENV_FILE"
  echo "Created signing env: $ENV_FILE"
fi

# shellcheck disable=SC1090
source "$ENV_FILE"

if [[ ! -f "$KEYSTORE" ]]; then
  keytool -genkeypair \
    -keystore "$KEYSTORE" \
    -storepass "$TASKS_STORE_PASSWORD" \
    -keypass "$TASKS_STORE_PASSWORD" \
    -alias "$TASKS_KEY_ALIAS" \
    -keyalg RSA \
    -keysize 4096 \
    -validity 36500 \
    -dname "CN=Tasks Cleartext, OU=Local Build, O=Local Build, L=Local, ST=Local, C=US"

  chmod 600 "$KEYSTORE"
  echo "Created keystore: $KEYSTORE"
fi

pushd "$REPO_ROOT" >/dev/null
chmod +x ./gradlew

export ORG_GRADLE_PROJECT_tasksStoreFile="$TASKS_STORE_FILE"
export ORG_GRADLE_PROJECT_tasksStorePassword="$TASKS_STORE_PASSWORD"
export ORG_GRADLE_PROJECT_tasksKeyAlias="$TASKS_KEY_ALIAS"
export ORG_GRADLE_PROJECT_tasksKeyPassword="$TASKS_KEY_PASSWORD"

echo "Building assembleGenericRelease..."
./gradlew --no-daemon assembleGenericRelease

APK_PATH="$(find "$REPO_ROOT/app/build/outputs/apk" -type f -name '*generic*release*.apk' -print -quit)"
if [[ -z "$APK_PATH" ]]; then
  echo "Build completed, but APK was not found under app/build/outputs/apk" >&2
  exit 1
fi

cp -f "$APK_PATH" "$DIST_DIR/tasks-cleartext-generic-release.apk"
popd >/dev/null

echo "APK ready: $REPO_ROOT/dist/tasks-cleartext-generic-release.apk"
