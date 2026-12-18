#!/bin/zsh
# Builds build/Cheeks.app. Does not install or launch it.
# VERSION and BUNDLE_ID can be set in the environment.
# A stable signature matters: macOS ties the Accessibility permission to it, so an ad-hoc build asks again every time.
#
# RELEASE=1 makes the build people download: signed with Developer ID, and able to update itself.
# scripts/release.sh sets it. Without it the app names no update feed, so your own build stays your own build.
set -euo pipefail
cd "${0:A:h}/.."

readonly version="${VERSION:-0.1.0}"
readonly bundle_id="${BUNDLE_ID:-com.kuosuko.Cheeks}"
[[ "${RELEASE:-}" == 1 ]] && readonly release=1 || readonly release=""
# Where a release looks for the next one, and the public half of the key its updates are signed with.
# A fork that ships its own releases sets both.
readonly feed_url="${FEED_URL:-https://github.com/sz-ws/cheeks/releases/latest/download/appcast.xml}"
readonly update_key="${UPDATE_PUBLIC_KEY:-jXMzM9A78uoF7WUw88sKJuzvKWYiUDK+g9TV20Th/eA=}"
readonly scratch=.build-app
readonly app=build/Cheeks.app
readonly sparkle="$app/Contents/Frameworks/Sparkle.framework"

swift build -c release --product Cheeks --scratch-path "$scratch"
readonly products="$(swift build -c release --product Cheeks --scratch-path "$scratch" --show-bin-path)"
readonly binary="$products/Cheeks"
readonly sparkle_source=("$products"/**/Sparkle.framework(N[1]))
[[ -n "$sparkle_source" ]] || { echo "Sparkle.framework is not among the build products in $products" >&2; exit 1 }

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks" "$app/Contents/Resources/zh-Hant.lproj" "$app/Contents/Resources/en.lproj"
cp "$binary" "$app/Contents/MacOS/Cheeks"

# Sparkle, the updater. ditto keeps the framework's symlinks, and drops the Intel half macOS 27 can't run.
ditto --arch arm64 "$sparkle_source" "$sparkle"
# Its XPC services are for sandboxed apps only.
rm -rf "$sparkle/XPCServices" "$sparkle/Versions/B/XPCServices"
# Headers are for building against it, not for running it.
rm -rf "$sparkle"/{Headers,PrivateHeaders,Modules} "$sparkle"/Versions/B/{Headers,PrivateHeaders,Modules}
install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/Cheeks"

update_entries=""
if [[ -n "$release" ]]; then
  update_entries="<key>SUFeedURL</key><string>$feed_url</string>
  <key>SUPublicEDKey</key><string>$update_key</string>
  <key>SUEnableAutomaticChecks</key><true/>
  <key>SUScheduledCheckInterval</key><integer>86400</integer>
  <key>SUVerifyUpdateBeforeExtraction</key><true/>
  <key>SURequireSignedFeed</key><true/>
  <key>SURequireFeedBundleIdentifier</key><true/>"
  # Rehearsing an update against a server on this Mac: macOS blocks plain http otherwise.
  if [[ "$feed_url" == http://(localhost|127.0.0.1)[:/]* ]]; then
    update_entries+="
  <key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>"
  fi
fi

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
  <key>CFBundleVersion</key><string>$version</string>
  <key>CFBundleDevelopmentRegion</key><string>zh-Hant</string>
  <key>CFBundleLocalizations</key><array><string>zh-Hant</string><string>en</string></array>
  <key>LSMinimumSystemVersion</key><string>27.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  $icon_entry
  $update_entries
</dict>
</plist>
PLIST
plutil -lint -s "$app/Contents/Info.plist"

# Inside out: each thing is signed after everything it contains.
sign() {
  local identity=$1; shift
  local nested
  for nested in "$sparkle/Versions/B/Autoupdate" "$sparkle/Versions/B/Updater.app" "$sparkle" "$app"; do
    codesign --force "$@" --sign "$identity" "$nested" || return 1
  done
}
# Reads to the end rather than stopping at the first match: a closed pipe would fail the whole script under pipefail.
identity_named() { security find-identity -v -p codesigning | awk -v name="\"$1" '!found && index($0, name) { print $2; found = 1 }' }

if [[ -n "$release" ]]; then
  identity=$(identity_named "Developer ID Application")
  [[ -n "$identity" ]] || { echo "A release needs a Developer ID Application certificate in the keychain." >&2; exit 1 }
  sign "$identity" --options runtime --timestamp
  echo "Signed with Developer ID."
elif identity=$(identity_named "Apple Development") && [[ -n "$identity" ]] && sign "$identity" --options runtime --timestamp=none; then
  echo "Signed with an Apple Development identity."
else
  # Without the hardened runtime: under it, macOS refuses to load a framework signed ad hoc.
  sign -
  echo "No Apple Development identity could sign. Signed ad hoc: grant Accessibility again after every build."
fi
codesign --verify --strict --deep "$app"
echo "Built $app"
