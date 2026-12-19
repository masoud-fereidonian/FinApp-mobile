#!/bin/bash
set -euo pipefail

mode=${1:-check}
case "$mode" in
  check|upload) ;;
  *) echo "Expected check or upload" >&2; exit 2 ;;
esac

xcodebuild -version
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
echo "iPhoneOS SDK $sdk"
[[ ${sdk%%.*} -ge 26 ]] || { echo "Select Xcode 26 or newer"; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
archive="$work/CashVoya.xcarchive"
build_number="${GITHUB_RUN_NUMBER:-1}.${GITHUB_RUN_ATTEMPT:-1}.0"
bundle=com.finapp.mobile
signing=(CODE_SIGNING_ALLOWED=NO)
if [[ "$mode" == upload ]]; then
  [[ "${GITHUB_REF:-}" == refs/heads/main && "${GITHUB_EVENT_NAME:-}" == workflow_dispatch ]]
  : "${APPLE_TEAM_ID:?}" "${APPLE_BUNDLE_ID:?}" "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}" "${ASC_PRIVATE_KEY:?}"
  [[ "$APPLE_TEAM_ID" =~ ^[A-Z0-9]{10}$ && "$APPLE_BUNDLE_ID" =~ ^[A-Za-z0-9.-]+$ ]]
  bundle=$APPLE_BUNDLE_ID
  umask 077
  key="$work/AuthKey_${ASC_KEY_ID}.p8"
  printf '%s\n' "$ASC_PRIVATE_KEY" > "$key"
  unset ASC_PRIVATE_KEY
  auth=(-allowProvisioningUpdates -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
  signing=("DEVELOPMENT_TEAM=$APPLE_TEAM_ID" CODE_SIGN_STYLE=Automatic "${auth[@]}")
fi

xcodebuild -quiet -project ios/FinAppMobile.xcodeproj -scheme FinAppMobile \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$archive" "CURRENT_PROJECT_VERSION=$build_number" \
  "PRODUCT_BUNDLE_IDENTIFIER=$bundle" "${signing[@]}" archive

app="$archive/Products/Applications/FinAppMobile.app"
test -s "$app/Assets.car"
test -s "$app/Sample.json"
xcrun lipo -verify_arch arm64 "$app/FinAppMobile"
plist="$app/Info.plist"
[[ $(plutil -extract CFBundleIdentifier raw "$plist") == "$bundle" ]]
[[ $(plutil -extract CFBundleVersion raw "$plist") == "$build_number" ]]
[[ $(plutil -extract CFBundleDisplayName raw "$plist") == CashVoya ]]
plutil -extract CFBundleIcons.CFBundlePrimaryIcon xml1 -o /dev/null "$plist"
echo "CashVoya archive checks passed for $bundle, build $build_number"

if [[ "$mode" == upload ]]; then
  opts="$work/ExportOptions.plist"
  plutil -create xml1 "$opts"
  plutil -insert method -string app-store-connect "$opts"
  plutil -insert destination -string upload "$opts"
  plutil -insert signingStyle -string automatic "$opts"
  plutil -insert teamID -string "$APPLE_TEAM_ID" "$opts"
  plutil -insert manageAppVersionAndBuildNumber -bool NO "$opts"
  xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$opts" \
    -exportPath "$work/export" "${auth[@]}"
fi
