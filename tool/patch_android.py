"""Run after `flutter create`: sets the app name and the permissions KlipLab needs."""
import pathlib
import re

m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
s = m.read_text()

perm = (
    '    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" '
    'android:maxSdkVersion="29"/>\n'
)
if "WRITE_EXTERNAL_STORAGE" not in s:
    s = s.replace("<application", perm + "    <application", 1)
mic = ('    <uses-permission android:name="android.permission.RECORD_AUDIO"/>\n'
       '    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>\n')
if "RECORD_AUDIO" not in s:
    s = s.replace("    <application", mic + "    <application", 1)

s = re.sub(r'android:label="[^"]*"', 'android:label="KlipLab"', s, count=1)
if "requestLegacyExternalStorage" not in s:
    s = s.replace("<application", '<application\n        android:requestLegacyExternalStorage="true"', 1)

m.write_text(s)
print("AndroidManifest.xml patched")
