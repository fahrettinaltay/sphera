#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Sphera"
BUNDLE_ID="com.sphera.app"
APP_BUNDLE="$HOME/Applications/$APP_NAME.app"
PLIST_PATH="$HOME/Library/LaunchAgents/$BUNDLE_ID.plist"
APP_SUPPORT_DIR="$HOME/Library/Application Support/$APP_NAME"
LOGS_DIR="$HOME/Library/Logs/$APP_NAME"
UID_NUM="$(id -u)"

echo "==> Stopping $APP_NAME..."
launchctl bootout "gui/$UID_NUM/$BUNDLE_ID" 2>/dev/null || true
pkill -x "$APP_NAME" 2>/dev/null || true

echo "==> Removing LaunchAgent and app bundle..."
rm -f "$PLIST_PATH"
rm -rf "$APP_BUNDLE"

if [[ "${1:-}" == "--purge" ]]; then
  echo "==> Purging config, cache, and logs..."
  rm -rf "$APP_SUPPORT_DIR" "$LOGS_DIR"
  defaults delete "$BUNDLE_ID" 2>/dev/null || true
fi

echo "Done! $APP_NAME has been uninstalled."
