# Smart Study

Focus timer with distraction control (Focus Guard), subjects, statistics and live campus updates.

## Changes in this version

1. Blue logo (no orange): `assets/icon/` and the Android app icon.
2. Separate Student and Teacher login: choose the tab on Sign up and on Login.
3. A new update from a teacher rings at once with the phone's alarm tone.

## Run

```
flutter clean
flutter pub get
flutter run -d CPH2687
```

Firebase console > Firestore Database > Rules: paste `firestore.rules` and Publish.

If the app stops on start after the earlier test version, uninstall Smart Study from the phone once and run again.
