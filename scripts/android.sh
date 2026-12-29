#!/bin/sh
# Пакет для Станций на Android (Яндекс Станция 1): dist/jarvis-plugin-android-arm64.zip.
# Берётся готовый jarvis-plugin-arm64.zip, программа в нём заменяется сборкой под
# Android (bionic), остальной состав пакета не меняется.
#
#   sh scripts/android.sh путь/к/jarvis-plugin-arm64.zip
#
# Нужен Android NDK r25 или новее (ANDROID_NDK_HOME).
set -eu
src=${1:?использование: sh scripts/android.sh jarvis-plugin-arm64.zip}
src=$(cd "$(dirname "$src")" && pwd)/$(basename "$src")
cd "$(dirname "$0")/.."
ndk=${ANDROID_NDK_HOME:-${ANDROID_NDK_LATEST_HOME:?нужен Android NDK r25 или новее: задайте ANDROID_NDK_HOME}}
bin=$(echo "$ndk"/toolchains/llvm/prebuilt/*/bin)
CGO_ENABLED=1 GOOS=android GOARCH=arm64 CC="$bin/aarch64-linux-android23-clang" \
    go build -trimpath -buildvcs=false -ldflags="-s -w" -o target/android/awg-connect .
mkdir -p dist
python3 - "$src" dist/jarvis-plugin-android-arm64.zip <<'PY'
import json, sys, zipfile
programs = {"awg-connect": "target/android/awg-connect"}
src, out = sys.argv[1:]
with zipfile.ZipFile(src) as old, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as new:
    missing = set(programs) - set(old.namelist())
    if missing:
        sys.exit("в исходном пакете нет файлов: %s" % ", ".join(sorted(missing)))
    for item in old.infolist():
        data = old.read(item)
        if item.filename == "plugin.json":
            manifest = json.loads(data)
            manifest["arch"] = "android-arm64"
            data = json.dumps(manifest, ensure_ascii=False, indent=2).encode()
        elif item.filename in programs:
            with open(programs[item.filename], "rb") as program:
                data = program.read()
        new.writestr(item, data)
PY
echo dist/jarvis-plugin-android-arm64.zip
