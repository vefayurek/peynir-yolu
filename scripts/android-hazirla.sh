#!/usr/bin/env bash
# Android projesini sıfırdan üretir ve oyuna uyarlar. GitHub Actions bunu çalıştırır.
set -euo pipefail

# 1) Oyun dosyalarını www klasörüne koy (sw.js APK'da gerekmez)
rm -rf www
mkdir -p www
cp index.html manifest.webmanifest www/
cp -r icons www/icons

# 2) Android şablonunu üret ve dosyaları eşitle
npx cap add android
npx cap sync android

APP=android/app/src/main
RES=$APP/res

# 3) Simgeler (adaptif ön plan + eski stil)
for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  mkdir -p "$RES/mipmap-$d"
  cp android-res/mipmap-$d/*.png "$RES/mipmap-$d/"
done
mkdir -p "$RES/values"
cat > "$RES/values/ic_launcher_background.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#6B4025</color>
</resources>
XML

# 4) Yalnız dikey ekran
python3 - "$APP/AndroidManifest.xml" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if 'android:screenOrientation' not in s:
    s, n = re.subn(r'(<activity\b)', r'\1 android:screenOrientation="portrait"', s, count=1)
    assert n == 1, 'activity etiketi bulunamadi'
open(p, 'w', encoding='utf-8').write(s)
print('dikey ekran ayari eklendi')
PY

# 5) Titreşim izni (navigator.vibrate Android'de bu izin olmadan çalışmaz)
python3 - "$APP/AndroidManifest.xml" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
izin = '<uses-permission android:name="android.permission.VIBRATE" />'
if 'android.permission.VIBRATE' not in s:
    assert '<application' in s, 'application etiketi bulunamadi'
    s = s.replace('<application', izin + '\n    <application', 1)
open(p, 'w', encoding='utf-8').write(s)
print('titresim izni eklendi')
PY

echo "Android projesi hazir."
