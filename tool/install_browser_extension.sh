#!/bin/sh
# macOS: builds the native messaging host and registers it with Chrome and Edge.
set -eu
cd "$(dirname "$0")/.."
ID=haodijcmmpbaidhphahmhheblijoioon
DIR="$HOME/Library/Application Support/dev.kavach.kavach"
BIN="$DIR/kavach-native-host"
mkdir -p "$DIR"
dart compile exe tool/kavach_native_host.dart -o "$BIN"
for BROWSER in "Google/Chrome" "Microsoft Edge"; do
  [ -d "$HOME/Library/Application Support/$BROWSER" ] || continue
  HOSTS="$HOME/Library/Application Support/$BROWSER/NativeMessagingHosts"
  mkdir -p "$HOSTS"
  cat > "$HOSTS/dev.kavach.host.json" <<JSON
{
  "name": "dev.kavach.host",
  "description": "Kavach",
  "path": "$BIN",
  "type": "stdio",
  "allowed_origins": ["chrome-extension://$ID/"]
}
JSON
  echo "Registered with $BROWSER"
done
