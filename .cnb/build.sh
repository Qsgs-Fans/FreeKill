#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
platform=${1:?linux-x64 or android-arm64}
version=$(sed -n 's/^project(FreeKill VERSION \([0-9.]*\))$/\1/p' CMakeLists.txt)
[[ -n $version && ( $CNB_BRANCH == master || $CNB_BRANCH == "v$version" ) ]]
grep -Fq "android:versionName=\"$version\"" android/AndroidManifest.xml
grep -Fq "android:versionCode=\"$((10#${version//./}))\"" android/AndroidManifest.xml
mkdir -p dist
printf '%s\n' "$version" > build-version
printf '%s\n' "$platform" > build-platform

export DEBIAN_FRONTEND=noninteractive
apt-get -o Acquire::Retries=3 update
apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
  ca-certificates curl git python3-venv cmake ninja-build g++ swig unzip libgl-dev \
  libxkbcommon-dev libxkbcommon-x11-0 libxcb-cursor0 libfontconfig1 libdbus-1-3 \
  libpulse0 libegl-dev libvulkan-dev libx11-xcb1 libsm6 libice6 libssl-dev libgit2-dev liblua5.4-dev libreadline-dev libsqlite3-dev
fetch() {
  curl -fsSL --retry 4 --connect-timeout 20 "$1" -o "$2"
}
work=$(mktemp -d)
if [[ ! -f include/lua/lua.h ]]; then
  headers=$(git rev-parse HEAD:include)
  fetch "https://codeload.github.com/Notify-ctrl/fk_headers/tar.gz/$headers" "$work/headers.tar.gz"
  mkdir -p include
  tar -xzf "$work/headers.tar.gz" --strip-components=1 -C include
fi
fetch https://raw.githubusercontent.com/Qsgs-Fans/freekill-server-list/master/server-list.json "$work/server-list.json"
python3 -m json.tool "$work/server-list.json" >/dev/null

qt=6.10.3
python3 -m venv "$work/venv"
"$work/venv/bin/pip" install --disable-pip-version-check aqtinstall==3.3.0
install_qt() {
  "$work/venv/bin/aqt" install-qt linux "$1" "$qt" "$2" -O "$work/Qt" -m qtmultimedia qt5compat qtshadertools
}
install_qt desktop linux_gcc_64
export QT_HOST_PATH="$work/Qt/$qt/gcc_64"
export PATH="$QT_HOST_PATH/bin:$PATH"
export LD_LIBRARY_PATH="$QT_HOST_PATH/lib:${LD_LIBRARY_PATH:-}"

if [[ $platform == linux-x64 ]]; then
  qt-cmake -G Ninja -S . -B build -DCMAKE_BUILD_TYPE=MinSizeRel
  cmake --build build --parallel 4
  dest=build/FreeKill-release
  mkdir -p "$dest/lib"
  cp -r audio fonts image lua Fk ltk LunarLtk packages server client LICENSE waiting_tips.txt \
    build/FreeKill build/*.qm fk_ver "$work/server-list.json" "$dest"
  cp -a build/src/libsoloud.so* "$QT_HOST_PATH"/lib/*.so* "$dest/lib/"
  cp -r "$QT_HOST_PATH"/{plugins,qml} "$dest"
  cat > "$dest/start.sh" <<'EOF'
#!/bin/sh
cd "$(dirname "$0")" || exit 1
export LD_LIBRARY_PATH="$PWD/lib:${LD_LIBRARY_PATH:-}"
export QT_PLUGIN_PATH="$PWD/plugins"
export QML_IMPORT_PATH="$PWD/qml"
exec ./FreeKill "$@"
EOF
  chmod +x "$dest/start.sh"
  QT_QPA_PLATFORM=offscreen "$dest/start.sh" --version 2>&1 | grep -F "$version"
  tar -C build -czf "dist/FreeKill-v$version-linux-x64.tar.gz" FreeKill-release
  exit 0
fi

[[ $platform == android-arm64 ]]
apt-get install -y --no-install-recommends openjdk-17-jdk-headless
export ANDROID_SDK_ROOT="$work/sdk"
export ANDROID_NDK_ROOT="$ANDROID_SDK_ROOT/ndk/27.2.12479018"
fetch https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip "$work/sdk.zip"
unzip -q "$work/sdk.zip" -d "$ANDROID_SDK_ROOT"
sdkmanager="$ANDROID_SDK_ROOT/cmdline-tools/bin/sdkmanager"
# yes 在 sdkmanager 关闭输入后会收到 SIGPIPE，只检查 sdkmanager 的退出状态。
( set +o pipefail; yes | "$sdkmanager" --sdk_root="$ANDROID_SDK_ROOT" \
  platform-tools 'platforms;android-36' 'build-tools;36.0.0' 'ndk;27.2.12479018' )
install_qt android android_arm64_v8a

# 使用 Qt Android 规定的 OpenSSL 3 库名，并针对相同 ABI 构建 libgit2。
export FK_ANDROID_SSL_DIR="$work/ssl"
mkdir -p "$FK_ANDROID_SSL_DIR" "$work/git2"
fetch https://codeload.github.com/KDAB/android_openssl/tar.gz/b71f1470962019bd89534a2919f5925f93bc5779 "$work/ssl.tar.gz"
tar -xzf "$work/ssl.tar.gz" --strip-components=2 -C "$FK_ANDROID_SSL_DIR" --wildcards '*/ssl_3/*'
cp "$FK_ANDROID_SSL_DIR"/arm64-v8a/lib{ssl,crypto}_3.so "$FK_ANDROID_SSL_DIR/"
cp -r "$FK_ANDROID_SSL_DIR/include/openssl" include/
fetch https://codeload.github.com/libgit2/libgit2/tar.gz/338e6fb681369ff0537719095e22ce9dc602dbf0 "$work/git2.tar.gz"
tar -xzf "$work/git2.tar.gz" --strip-components=1 -C "$work/git2"
cmake -G Ninja -S "$work/git2" -B "$work/git2-build" \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_ROOT/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-29 -DCMAKE_BUILD_TYPE=MinSizeRel \
  -DBUILD_SHARED_LIBS=ON -DBUILD_TESTS=OFF -DBUILD_CLI=OFF -DUSE_HTTPS=OpenSSL \
  -DOPENSSL_INCLUDE_DIR="$FK_ANDROID_SSL_DIR/include" \
  -DOPENSSL_CRYPTO_LIBRARY="$FK_ANDROID_SSL_DIR/libcrypto_3.so" \
  -DOPENSSL_SSL_LIBRARY="$FK_ANDROID_SSL_DIR/libssl_3.so"
cmake --build "$work/git2-build" --parallel 4
cp "$work/git2-build/libgit2.so" "$FK_ANDROID_SSL_DIR/"
cp -r "$work/git2/include/." include/libgit2/

for lang in zh_CN en_US vi_VN; do lrelease "lang/$lang.ts" -qm "$lang.qm"; done
cp build-version fk_ver
(cd android && bash -e copy_assets.sh)
cp "$work/server-list.json" android/assets/res/
"$work/Qt/$qt/android_arm64_v8a/bin/qt-cmake" -G Ninja -S . -B build \
  -DCMAKE_BUILD_TYPE=MinSizeRel -DQT_HOST_PATH="$QT_HOST_PATH" -DQT_ANDROID_BUILD_ALL_ABIS=OFF
cmake --build build --target apk --parallel 3
apk=build/android-build/build/outputs/apk/release/android-build-release-unsigned.apk
"$ANDROID_SDK_ROOT/build-tools/36.0.0/aapt" dump badging "$apk" > "$work/badging"
grep -F "versionName='$version'" "$work/badging"
grep -F "native-code: 'arm64-v8a'" "$work/badging"
cp "$apk" "dist/FreeKill-v$version-android-arm64-unsigned.apk"
