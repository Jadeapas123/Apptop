# KlipLab (Flutter)

A CapCut-style video editor for Android. You can split and trim clips, change their speed, add filters and text, split and extract audio with a waveform view, and export the result to your Gallery.

The app is built in Flutter. The editor screen runs inside a Flutter WebView (`assets/www/index.html`). Flutter handles:
- the phone's file picker for videos, photos and audio
- saving the exported video to the Gallery, in the **KlipLab** album

## Option A: get the APK straight to your phone (no Android Studio)

1. Create a new **empty** repository on GitHub, e.g. `kliplab`.
2. Upload everything in this folder, including the hidden `.github` folder. You can drag the files in with "Add file > Upload files" or use `git push`.
3. Open the **Actions** tab. The **Build APK** job starts on its own and takes about 6–10 minutes. You can also start it with "Run workflow".
4. When it's done, open **Releases** on your phone and tap **KlipLab.apk**.
5. Android will ask you to allow installing from your browser ("Install unknown apps"). Allow it, then tap **Install**.

## Option B: build on your PC

You need the Flutter SDK and the Android SDK (from Android Studio).

```bash
flutter create --platforms=android --org com.liavanta --project-name kliplab .
python3 tool/patch_android.py
flutter pub get
flutter build apk --release
```

The APK is saved to `build/app/outputs/flutter-apk/app-release.apk`. To install it with a USB cable, run `flutter install`.

## Notes
- The release APK is signed with Flutter's debug key. That's fine for installing on your own phone, but not for the Play Store.
- Export runs in real time, so keep the app open until it finishes.
- To change the editor, edit `assets/www/index.html` and push again. A new APK will be built.
