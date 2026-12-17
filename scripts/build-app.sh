#!/bin/zsh
# Builds build/Cheeks.app. Does not install or launch it.
# VERSION and BUNDLE_ID can be set in the environment.
# A stable signature matters: macOS ties the Accessibility permission to it, so an ad-hoc build asks again every time.
set -euo pipefail
cd "${0:A:h}/.."

readonly version="${VERSION:-0.1.0}"
readonly bundle_id="${BUNDLE_ID:-com.kuosuko.Cheeks}"
readonly scratch=.build-app
readonly app=build/Cheeks.app

swift build -c release --product Cheeks --scratch-path "$scratch"
readonly binary="$(swift build -c release --product Cheeks --scratch-path "$scratch" --show-bin-path)/Cheeks"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/zh-Hant.lproj" "$app/Contents/Resources/en.lproj"
cp "$binary" "$app/Contents/MacOS/Cheeks"

icon_entry=""
if [[ -f Resources/AppIcon.icns ]]; then
  cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
  icon_entry="<key>CFBundleIconFile</key><string>AppIcon</string>"
fi

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>$bundle_id</string>
  <key>CFBundleName</key><string>Cheeks</string>
  <key>CFBundleDisplayName</key><string>Cheeks</string>
  <key>CFBundleExecutable</key><string>Cheeks</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleDevelopmentRegion</key><string>zh-Hant</string>
  <key>CFBundleLocalizations</key><array><string>zh-Hant</string><string>en</string></array>
  <key>LSMinimumSystemVersion</key><string>27.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  $icon_entry
</dict>
</plist>
PLIST
plutil -lint -s "$app/Contents/Info.plist"

identity=$(security find-identity -v -p codesigning | awk '/"Apple Development/ { print $2; exit }')
if [[ -n "$identity" ]] && codesign --force --options runtime --timestamp=none --sign "$identity" "$app"; then
  echo "Signed with an Apple Development identity."
else
  codesign --force --options runtime --sign - "$app"
  echo "No Apple Development identity could sign. Signed ad hoc: grant Accessibility again after every build."
fi
codesign --verify --strict "$app"
echo "Built $app"
