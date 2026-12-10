# Developing Audio Keep-Alive

## Layout

```
bin/audio-keepalive               the helper (Python, stdlib only): status,
                                  enable/disable, set-level, and `run`, which
                                  the service uses to play the noise
systemd/audio-keepalive.service   the noise service
package/                          the widget (what kpackagetool6 installs)
  metadata.json                   id, name, version, system tray entry
  contents/ui/main.qml            everything: runs the helper, tray icon, popup
install.sh / uninstall.sh         install or remove helper, service and widget
build.sh                          makes dist/audio-keepalive-<version>.plasmoid
docs/screenshots/                 README images (light and dark popup, 2x)
```

## How it works

- The widget never talks to PipeWire itself. It runs the helper through
  Plasma's `executable` data engine: `status` every 2 s while the popup is
  open (30 s otherwise), and `enable`/`disable`/`set-level` on clicks.
- On/off is whether `audio-keepalive.service` is enabled. The level is in
  `~/.config/audio-keepalive.json`.
- `run` pipes `ffmpeg`'s `anoisesrc` (pink noise, amplitude 0.0003 × level%)
  into `pw-cat`. The stream deliberately has **no target**, so WirePlumber
  links it to the default output and moves it when the default changes
  (`linking.follow-default-target`). It sets `state.restore-target/props =
  false` so WirePlumber doesn't restore a saved output (which would pin it to
  one device) or a saved volume (which would change the level).
- 100% was chosen from testing: 0.003 kept a Jabra Link 390 awake, and so did
  a tenth of that, which became the new 100%.
- Failure detection: systemd retries a crashing service every `RestartSec`
  forever, so it rarely reaches `failed`. `status` therefore also reports an
  `"health": "failing"` once `NRestarts >= 2` and the service is
  either waiting to restart (`SubState=auto-restart`) or has been up for less
  than 30 s. `"error"` is the newest meaningful line the service logged
  (ffmpeg's follow-on "Broken pipe" lines are skipped). `enable` runs
  `reset-failed` first, which clears the restart count.
- The widget is `PassiveStatus` (hidden in the tray) normally,
  `NeedsAttentionStatus` while the noise is failing, and `ActiveStatus`
  while its popup is open.
- Changing the level restarts the service (a gap of a fraction of a
  second), so the slider applies the change once it settles.

## Testing changes

```sh
./install.sh
systemctl --user restart plasma-plasmashell   # Plasma caches widget QML
```

To try failure detection without breaking anything real, give the service a
broken `PATH` with a drop-in, then turn it on:

```sh
mkdir -p ~/.config/systemd/user/audio-keepalive.service.d
printf '[Service]\nEnvironment=PATH=/nonexistent\n' > ~/.config/systemd/user/audio-keepalive.service.d/crash.conf
systemctl --user daemon-reload
# ...watch it, then remove the drop-in, daemon-reload, and toggle it.
```

Helper only (no Plasma restart needed): edit, `./install.sh`, then
`audio-keepalive status`. Service logs:

```sh
journalctl --user -u audio-keepalive -f
```
