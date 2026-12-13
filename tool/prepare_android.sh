#!/usr/bin/env bash
set -euo pipefail

# The repository contains Flutter/Dart sources but the Android platform folder
# is incomplete. Let the installed Flutter SDK generate its matching Gradle
# wrapper and Android project files, without overwriting lib/ or pubspec.yaml.
flutter create \
  --platforms=android \
  --org com.novaorigin \
  --project-name novasocialai \
  .

python3 - <<'PY'
from pathlib import Path

settings = Path("android/settings.gradle.kts")
app_gradle = Path("android/app/build.gradle.kts")
manifest = Path("android/app/src/main/AndroidManifest.xml")

if not settings.exists() or not app_gradle.exists() or not manifest.exists():
    raise SystemExit("Flutter did not generate the expected Android Gradle files.")

s = settings.read_text()
plugin_line = '    id("com.google.gms.google-services") version "4.4.2" apply false'
if plugin_line not in s:
    marker = 'plugins {'
    if marker not in s:
        raise SystemExit("Could not find plugins block in android/settings.gradle.kts")
    s = s.replace(marker, marker + "\n" + plugin_line, 1)
settings.write_text(s)

g = app_gradle.read_text()
apply_line = '    id("com.google.gms.google-services")'
if apply_line not in g:
    marker = 'plugins {'
    if marker not in g:
        raise SystemExit("Could not find plugins block in android/app/build.gradle.kts")
    g = g.replace(marker, marker + "\n" + apply_line, 1)

# Keep the application ID exactly aligned with the registered Firebase app.
import re
g, count = re.subn(r'applicationId\s*=\s*"[^"]+"',
                   'applicationId = "com.novaorigin.novasocialai"', g, count=1)
if count == 0:
    raise SystemExit("Could not set Android applicationId.")
g, count = re.subn(r'namespace\s*=\s*"[^"]+"',
                   'namespace = "com.novaorigin.novasocialai"', g, count=1)
if count == 0:
    raise SystemExit("Could not set Android namespace.")
app_gradle.write_text(g)

m = manifest.read_text()
m = m.replace('<manifest xmlns:android="http://schemas.android.com/apk/res/android">',
'''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />''', 1)
m = re.sub(r'android:label="[^"]+"', 'android:label="NOVA SOCIAL AI"', m, count=1)

# Register the Supabase OAuth callback so Google sign-in returns to the app.
if "io.supabase.flutter" not in m:
    callback = """            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="io.supabase.flutter" android:host="login-callback" />
            </intent-filter>
"""
    m = m.replace("        </activity>", callback + "        </activity>", 1)
manifest.write_text(m)

# flutter create generates a sample test that imports a placeholder app.
# This repository has no maintained tests yet, so remove that template to
# avoid analyzing/running an unrelated generated test.
Path("test/widget_test.dart").unlink(missing_ok=True)

# Verify the Firebase config targets the same application ID.
import json
config = json.loads(Path("android/app/google-services.json").read_text())
packages = {
    item.get("client_info", {}).get("android_client_info", {}).get("package_name")
    for item in config.get("client", [])
}
expected = "com.novaorigin.novasocialai"
if expected not in packages:
    raise SystemExit(f"google-services.json does not contain {expected}; found {sorted(packages)}")

print("Android Gradle scaffold ready for " + expected)
PY
