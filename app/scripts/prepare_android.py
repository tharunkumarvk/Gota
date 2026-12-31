"""
prepare_android.py - adds the Android project folder and the few settings
the app needs. Run it from the app/ folder after `flutter create`:

    flutter create . --platforms=android --project-name moneyproof --org com.gota
    python scripts/prepare_android.py

Why not keep the android/ folder in git? Flutter generates it, and a fresh
one always matches your Flutter version. We only need to change a few lines:

  - INTERNET permission: to load news and ask the coach.
  - usesCleartextTraffic: lets the app talk to a backend on your laptop
    over plain http (like http://192.168.1.5:8000) while you're learning.
    Turn this off before going public and use an https server.
  - android:label: the app's name under the icon, read from lib/app_info.dart.
  - <queries>: Android 11+ needs these so the app can find the phone's
    text-to-speech engine and a browser to open news links.
"""

import re
from pathlib import Path

APP = Path(__file__).resolve().parent.parent
MANIFEST = APP / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
APP_INFO = APP / "lib" / "app_info.dart"

QUERIES = """    <queries>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
    </queries>
"""


def main() -> None:
    app_name = re.search(r"appName = '([^']+)'", APP_INFO.read_text()).group(1)
    text = MANIFEST.read_text()

    if "android.permission.INTERNET" not in text:
        text = text.replace(
            "<application",
            '<uses-permission android:name="android.permission.INTERNET" />\n    <application',
            1,
        )
    text = re.sub(r'android:label="[^"]*"', f'android:label="{app_name}"', text, count=1)
    if "usesCleartextTraffic" not in text:
        text = text.replace("<application", '<application\n        android:usesCleartextTraffic="true"', 1)
    if "TTS_SERVICE" not in text:
        # Flutter's template may already have a <queries> block; add ours next to it.
        text = text.replace("</manifest>", QUERIES + "</manifest>", 1)

    MANIFEST.write_text(text)

    # flutter create adds a sample test that doesn't match our app.
    sample_test = APP / "test" / "widget_test.dart"
    if sample_test.exists():
        sample_test.unlink()
    print(f"Android project ready: label={app_name!r}")


if __name__ == "__main__":
    main()
