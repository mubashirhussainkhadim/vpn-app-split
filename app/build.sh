#!/bin/zsh
# Builds "TikTok VPN Split.app" (SwiftUI, needs Xcode command line tools).
cd "${0:A:h}"; APP="TikTok VPN Split.app"; rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
swiftc -parse-as-library -O -target arm64-apple-macos14.0 -o "$APP/Contents/MacOS/TikTokVPNSplit" main.swift
cp Info.plist "$APP/Contents/"; cp AppIcon.icns "$APP/Contents/Resources/"
codesign --force -s - "$APP" && echo "Built: $PWD/$APP"
