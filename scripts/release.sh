#!/bin/zsh
# Makes a release ready to upload: build/release/Cheeks-<version>.zip and build/release/appcast.xml.
# Uploads nothing. Attach both files to the GitHub release tagged v<version>; that is where the app looks.
#
#   ./scripts/release.sh 0.2.0
#
# Needs, in the keychain of whoever runs it:
#   - a Developer ID Application certificate
#   - a notary profile:  xcrun notarytool store-credentials cheeks-notary   (NOTARY_PROFILE names another)
#   - Sparkle's signing key, the private half of UPDATE_PUBLIC_KEY in build-app.sh. Lose it and nobody can be updated.
#     UPDATE_KEY_FILE names a file holding it instead, for a machine without that keychain.
# Notes for the update window: write them in build/release/Cheeks-<version>.md before running,
# Chinese first, then a line of ---, then English. Each reader is shown their own half.
set -euo pipefail
cd "${0:A:h}/.."

readonly version="${1:?Which version? For example: ./scripts/release.sh 0.2.0}"
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || { echo "The version is three numbers, like 0.2.0." >&2; exit 1 }
readonly profile="${NOTARY_PROFILE:-cheeks-notary}"
readonly feed_url="${FEED_URL:-https://github.com/sz-ws/cheeks/releases/latest/download/appcast.xml}"
readonly downloads="${DOWNLOAD_URL_PREFIX:-https://github.com/sz-ws/cheeks/releases/download/v$version/}"
readonly app=build/Cheeks.app
readonly out=build/release
readonly archive="$out/Cheeks-$version.zip"
readonly sparkle_tools=.build-app/artifacts/sparkle/Sparkle/bin
# Only this release's files go in here, so nothing left over from an earlier run can end up in the feed.
readonly work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

stop() { echo "$1" >&2; exit 1 }

# Everything that can refuse is asked first. Apple's answer takes minutes; none of this should fail after it.
xcrun notarytool history --keychain-profile "$profile" >/dev/null 2>"$work/notary-check" || {
  cat "$work/notary-check" >&2
  stop "Could not use the notary profile $profile. If it doesn't exist yet: xcrun notarytool store-credentials $profile"
}

readonly feed_status=$(curl --silent --location --output "$work/appcast.xml" --write-out '%{http_code}' "$feed_url" || true)
case "$feed_status" in
  200) grep -q "<sparkle:version>$version</sparkle:version>" "$work/appcast.xml" \
         && stop "$version is already in the feed at $feed_url. A version that is out can't be replaced: release the next one." ;;
  # The first release has no feed to carry on from.
  404) rm -f "$work/appcast.xml" ;;
  *) stop "Could not read the current feed at $feed_url (HTTP $feed_status). Without it the earlier versions would drop out of the new one." ;;
esac

RELEASE=1 VERSION="$version" FEED_URL="$feed_url" ./scripts/build-app.sh

key_options=()
if [[ -n "${UPDATE_KEY_FILE:-}" ]]; then
  key_options=(--ed-key-file "$UPDATE_KEY_FILE")
else
  readonly wanted_key=$(plutil -extract SUPublicEDKey raw "$app/Contents/Info.plist")
  readonly held_key=$("$sparkle_tools/generate_keys" -p 2>/dev/null || true)
  [[ "$held_key" == "$wanted_key" ]] || stop "This keychain doesn't hold the Sparkle key the app trusts ($wanted_key). Updates signed here would be refused."
fi

ditto -c -k --keepParent "$app" "$work/upload.zip"
echo "Waiting for Apple to notarize it. Usually a few minutes."
xcrun notarytool submit "$work/upload.zip" --keychain-profile "$profile" --wait --output-format json > "$work/notary.json" \
  || { cat "$work/notary.json" >&2; stop "Could not reach Apple's notary service." }
if ! grep -q '"status" *: *"Accepted"' "$work/notary.json"; then
  cat "$work/notary.json" >&2
  echo >&2
  stop "Apple did not accept it. The reasons: xcrun notarytool log <the id above> --keychain-profile $profile"
fi

# The ticket goes into the app, so Gatekeeper accepts it offline too. The archive is made after that.
xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute "$app"
ditto -c -k --sequesterRsrc --keepParent "$app" "$work/Cheeks-$version.zip"

mkdir -p "$out"
[[ -f "$out/Cheeks-$version.md" ]] && cp "$out/Cheeks-$version.md" "$work/"
rm -f "$work/upload.zip" "$work/notary.json" "$work/notary-check"
"$sparkle_tools/generate_appcast" "${key_options[@]}" --download-url-prefix "$downloads" --link https://sz.ws/cheeks \
  --embed-release-notes --maximum-deltas 0 "$work"
cp "$work/Cheeks-$version.zip" "$archive"
cp "$work/appcast.xml" "$out/appcast.xml"

echo
echo "Ready in $out:"
echo "  Cheeks-$version.zip"
echo "  appcast.xml"
echo "Attach both to the GitHub release v$version. The app finds the update once that release is the latest."
