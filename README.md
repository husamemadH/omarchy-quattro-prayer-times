# Prayer times

An [Omarchy](https://omarchy.org/) shell bar widget: a mosque icon that shows
the next prayer and a live countdown on hover, with a click-to-open popup
listing today's five prayer times.

## Install

```
omarchy plugin add https://github.com/husamemadH/omarchy-quattro-prayer-times.git --enable
```
PS run 'omarchy restart shell' if you reinstalled to get the latest update 

## Uninstall

```
omarchy plugin remove local.prayer-times
```
<img width="210" height="544" alt="image" src="https://github.com/user-attachments/assets/6de88ef1-8ca2-4679-9abb-917b39dab199" />


## Configuration

Everything is set from the popup, left-click the mosque icon to open it.
Preferences are stored in `~/.local/state/omarchy/settings/prayer-alerts.json`,
separately from the cached times, which are rewritten on every refresh.

**The city name** — click it to search for somewhere else. The location is
shared with the built-in weather widget (both read `weather.json`), so changing
it here moves the weather too. Worth doing if IP geolocation puts you in the
wrong place, which it will behind a VPN.

**Alerts** — a desktop notification as each prayer time lands, which clears
itself after 8 seconds. With several monitors you still get one toast and one
sound, not one per screen.

**Sound** — what plays with the toast: the adhan (the default), a short chime,
or nothing. Picking one plays it, so you can choose by ear. While the adhan
plays, the toast has a **Stop adhan** button, and the popup a **Stop sound**
button. Hidden while Alerts is off, since it would control nothing.

**Fajr adhan** — at Fajr, plays Fajr's own adhan (with *as-salatu khayrun min
an-nawm*) instead of the regular one. Shown only when the adhan is picked.

**Bar countdown** — paints the next prayer beside the icon (`Dhuhr in 1h 20m`)
instead of keeping it on hover. It turns the bar's urgent colour with ten
minutes or less to go, and is left out on a vertical bar, where there is no room
for it — the tooltip still has it there.

**Hanafi Asr** — starts Asr when an object's shadow is twice its length rather
than once. The times come from the API rather than being shifted locally, so flipping this re-fetches, if that fetch fails the popup says so in red.

### Calculation method

Calculation method defaults to Muslim World League (Aladhan method `3`).
Change it by editing `METHOD` in `prayer-fetch.sh`, or override per-run with
`PRAYER_METHOD=<id>`. See the
[Aladhan docs](https://aladhan.com/calculation-methods) for method IDs.


### The adhan

The recordings (2.6 MB) aren't part of the plugin; they're downloaded only if
you want them. The first time the widget loads it asks, in a notification. Say
**Not now** and it won't ask again — until then (or if the download fails) the
alert plays the chime. To get them later, pick the adhan under Sound and click
the download line beneath it, or run:

```
~/.config/omarchy/plugins/local.prayer-times/prayer-adhan.sh install
```

`prayer-adhan.sh remove` deletes them again. They're kept in
`~/.local/share/omarchy-prayer-times/sounds`, outside the plugin, so updates
and reinstalls don't download them twice. Both are freely licensed (CC BY 3.0);
the credits are in `CREDITS.md` in that folder:

- **Madinah** — the adhan at the Prophet's Mosque, recorded by
  [ejaz215](https://freesound.org/people/ejaz215/sounds/33937/)
- **Fajr** — the Eid al-Fitr Fajr adhan at
  [Malmö Mosque](https://commons.wikimedia.org/wiki/File:Eid_al-Fitr_Fajr_azan_at_Malm%C3%B6_Mosque_-_19_August_2012.webm),
  Islamic Center Malmö

The chime is freedesktop's `/usr/share/sounds/freedesktop/stereo/bell.oga`;
change `CHIME_PATH` in `Model.js` to use another file — `ls
/usr/share/sounds/freedesktop/stereo/` for what ships with freedesktop's sound
theme.

## License

[MIT](LICENSE)
