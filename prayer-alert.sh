#!/usr/bin/env bash
# Prayer-time alert: toast, optional sound, and a way to stop the sound.
#
#   prayer-alert.sh alert <key> <title> <body> [sound-file] [stop-label] [fallback-file]
#   prayer-alert.sh preview <sound-file>
#   prayer-alert.sh stop
#
# The bar loads one copy of the widget per monitor, and every copy notices the
# prayer arriving. `alert` claims <key> (see Model.prayerKey) under a lock, so
# only the first copy to get there toasts and plays; the rest exit quietly.
#
# Only one sound plays at a time: starting a new one, or `stop`, ends the last.
# An adhan that hasn't been downloaded (see prayer-adhan.sh) plays
# [fallback-file] instead, and the toast then has no stop button.

set -u

state_dir="${XDG_RUNTIME_DIR:-/tmp}/omarchy-prayer-times"
mkdir -p "$state_dir"
pid_file="$state_dir/player.pid"
claim_file="$state_dir/last-alert"

stop_sound() {
  local pid
  pid=$(cat "$pid_file" 2>/dev/null) || return 0
  rm -f "$pid_file"
  # The pid outlives the player it named, and pids get reused: only kill it
  # while it is still one of ours.
  case "$(cat "/proc/$pid/comm" 2>/dev/null)" in
    pw-play | pw-cat | paplay) kill "$pid" 2>/dev/null ;;
  esac
  return 0
}

# Plays in the background and records the pid, so `stop` (from the toast's
# button or the popup) can end an adhan that is minutes long.
play_sound() {
  local file="$1"
  [ -r "$file" ] || return 0
  stop_sound
  if command -v pw-play >/dev/null 2>&1; then
    pw-play "$file" &
  else
    paplay "$file" &
  fi
  echo $! >"$pid_file"
}

# The toast for an adhan stays up while it plays, so the stop button is there
# for all of it: critical urgency, which the shell never times out, and taken
# down here once the player exits. Under Do Not Disturb the shell files the toast
# straight into history, but the adhan still plays -- it was asked for -- and
# the popup's Stop sound button ends it.
adhan_toast() {
  local player="$1" out id action
  out=$(mktemp "$state_dir/toast.XXXXXX") || return
  notify-send -a "Prayer times" -u critical -p -A "stop=$stop_label" --wait \
    "$title" "$body" >"$out" &
  local toast=$!

  while kill -0 "$toast" 2>/dev/null; do
    if ! kill -0 "$player" 2>/dev/null; then
      # Closing it as its sender ends the wait below, but Omarchy keeps a
      # card that is already on screen after its sender lets go, and a
      # critical one never times out -- so take the card down as well.
      id=$(head -n1 "$out")
      [ -n "$id" ] && gdbus call --session --dest org.freedesktop.Notifications \
        --object-path /org/freedesktop/Notifications \
        --method org.freedesktop.Notifications.CloseNotification "$id" >/dev/null 2>&1
      omarchy-notification-dismiss "$title" >/dev/null 2>&1
      break
    fi
    sleep 1
  done
  wait "$toast"

  # --print-id puts the id on the first line, the pressed action (if any) on
  # the next. Kill only the player this alert started, in case a later one
  # has replaced it meanwhile.
  action=$(sed -n 2p "$out")
  rm -f "$out"
  if [ "$action" = "stop" ] && [ "$(cat "$pid_file" 2>/dev/null)" = "$player" ]; then
    stop_sound
  fi
}

case "${1:-}" in
  stop)
    stop_sound
    ;;

  preview)
    play_sound "${2:-}"
    ;;

  alert)
    key="${2:-}" title="${3:-}" body="${4:-}" sound="${5:-}" stop_label="${6:-}" fallback="${7:-}"
    [ -n "$key" ] || exit 1

    exec 9>"$state_dir/lock"
    flock 9
    if [ "$(cat "$claim_file" 2>/dev/null)" = "$key" ]; then
      exit 0
    fi
    echo "$key" >"$claim_file"
    flock -u 9
    exec 9>&-

    if [ -n "$sound" ] && [ ! -r "$sound" ]; then
      sound="$fallback" stop_label=""
    fi
    player=""
    if [ -n "$sound" ]; then
      play_sound "$sound"
      player=$(cat "$pid_file" 2>/dev/null)
    fi

    if [ -n "$stop_label" ] && [ -n "$player" ]; then
      adhan_toast "$player"
    else
      # Normal urgency: the shell floors it at 8s and gives it the regular
      # accent. Low urgency would allow a 5s toast, but it also renders in the
      # dim "unimportant" tier -- too easy to miss, which is the whole point
      # of the alert.
      notify-send -a "Prayer times" -u normal "$title" "$body"
    fi
    ;;

  *)
    echo "usage: $0 alert <key> <title> <body> [sound-file] [stop-label] [fallback-file] | preview <file> | stop" >&2
    exit 2
    ;;
esac
