#!/usr/bin/env bash
# Adhan recordings: downloaded on request rather than shipped with the plugin.
#
#   prayer-adhan.sh install   download and unpack the recordings
#   prayer-adhan.sh remove    delete them (the alert falls back to the chime)
#   prayer-adhan.sh status    print "installed" or "missing"
#   prayer-adhan.sh offer     ask once, by notification, whether to download
#
# The recordings live outside the plugin folder, so a plugin update or
# reinstall keeps them and `omarchy plugin update` sees no stray files.
# Credits and licenses: CREDITS.md next to the recordings.

set -u

data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/omarchy-prayer-times"
sounds_dir="$data_dir/sounds"
offer_file="$data_dir/adhan-offer"

version=1
url="${PRAYER_ADHAN_URL:-https://github.com/husamemadH/omarchy-quattro-prayer-times/releases/download/adhan-v$version/adhan-sounds-v$version.tar.gz}"
sha256="50f2295690fa6685f399a29a654deb83bb2a5509f00dfbf51f7981ddd7b81596"

notify() {
  notify-send -a "Prayer times" -u normal "$@" 2>/dev/null
}

installed() {
  [ "$(cat "$sounds_dir/VERSION" 2>/dev/null)" = "$version" ]
}

install_sounds() {
  if installed; then
    echo "Adhan recordings already installed in $sounds_dir"
    return 0
  fi

  mkdir -p "$data_dir"
  local tmp
  tmp=$(mktemp -d "$data_dir/download.XXXXXX") || return 1
  trap 'rm -rf "$tmp"' RETURN

  echo "Downloading adhan recordings..."
  if ! curl -fsSL --retry 3 --max-time 300 -o "$tmp/sounds.tar.gz" "$url"; then
    echo "Download failed: $url" >&2
    notify "Adhan download failed" "Check your connection, then run prayer-adhan.sh install"
    return 1
  fi

  if ! echo "$sha256  $tmp/sounds.tar.gz" | sha256sum -c --status; then
    echo "Checksum mismatch, refusing to install" >&2
    notify "Adhan download failed" "The download didn't match its checksum"
    return 1
  fi

  # Unpack beside the old folder and swap, so a half-written download never
  # replaces a working one.
  tar -xzf "$tmp/sounds.tar.gz" -C "$tmp" sounds || return 1
  rm -rf "$sounds_dir.old"
  [ -d "$sounds_dir" ] && mv "$sounds_dir" "$sounds_dir.old"
  mv "$tmp/sounds" "$sounds_dir"
  rm -rf "$sounds_dir.old"

  echo "accepted" >"$offer_file"
  echo "Installed adhan recordings in $sounds_dir"
  notify "Adhan ready" "Pick it under Sound in the prayer times popup"
}

remove_sounds() {
  rm -rf "$sounds_dir"
  echo "declined" >"$offer_file"
  echo "Removed adhan recordings"
}

# Every monitor's copy of the widget calls this at startup; the lock keeps it
# to one toast. Only a button press is an answer: a toast dismissed without
# one, or filed straight into history by Do Not Disturb, asks again at the
# next shell start, up to three times. `install` works whatever was answered.
offer() {
  installed && return 0
  mkdir -p "$data_dir"
  exec 9>"$data_dir/offer.lock"
  flock -n 9 || return 0

  local state asked
  state=$(cat "$offer_file" 2>/dev/null)
  case "$state" in
    accepted | declined) return 0 ;;
    asked-*) asked=${state#asked-} ;;
    *) asked=0 ;;
  esac
  [ "$asked" -ge 3 ] 2>/dev/null && return 0
  echo "asked-$((asked + 1))" >"$offer_file"

  local action
  # Critical, so the question waits for an answer instead of timing out in 8s.
  action=$(notify-send -a "Prayer times" -u critical \
    -A "download=Download (2.6 MB)" -A "later=Not now" --wait \
    "Play the adhan at prayer time?" \
    "Downloads the Madinah and Fajr adhans. Later: Sound in the popup, or prayer-adhan.sh install")
  case "$action" in
    download) install_sounds ;;
    later) echo "declined" >"$offer_file" ;;
  esac
}

case "${1:-}" in
  install) install_sounds ;;
  remove) remove_sounds ;;
  status) installed && echo installed || echo missing ;;
  offer) offer ;;
  *)
    echo "usage: $0 install | remove | status | offer" >&2
    exit 2
    ;;
esac
