# Audio Keep-Alive

**Stop your headset from swallowing the first second of every sound.**

[![Plasma 6](https://img.shields.io/badge/KDE_Plasma-6-1d99f3?logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![PipeWire](https://img.shields.io/badge/audio-PipeWire-4a86cf)](https://pipewire.org/)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)

A KDE Plasma 6 widget that keeps **headsets and speakers that sleep during
silence** awake, so they stop **cutting off the start of sounds**: the first
word someone says on Discord, the beginning of a notification, and so on.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/popup-dark.png">
    <img alt="The Audio Keep-Alive popup: a switch to keep the default output awake, showing it playing faint noise on a Jabra Link 390, with a level slider at 100%" src="docs/screenshots/popup-light.png" width="436">
  </picture>
</p>

One switch, no configuration. It lives in your system tray, follows whatever
output is your default, and gets out of the way.

## Does your device need this?

With the headset as your default output, put it on, stay silent for about
30 seconds, then run:

```sh
pw-play /usr/share/sounds/freedesktop/stereo/audio-channel-front-center.oga
```

If you hear "…center" without "front", your device sleeps on silence and
this widget will fix it.

## The problem

Many wireless headsets (and their USB dongles), Bluetooth devices and HDMI
monitor speakers mute themselves after a moment of silence and take about
0.5–1 s to wake up when sound starts again. Whatever plays during that time is
lost.

Keeping the output open in PipeWire isn't enough on its own: the device still
receives *digital silence* and sleeps. It needs a real signal. This widget
plays a **very faint pink noise** to your **default output**, quiet enough to
be inaudible, which keeps it awake.

## Features

- **One switch:** keep the default output awake. The noise **follows the
  default output**: switch from your headset to your speakers and it moves
  with you.
- A **level slider** (10–500%). 100% is the default and is very quiet (pink
  noise at amplitude 0.0003, about −70 dBFS). Raise it if a device still cuts
  off the start of sounds, or lower it if you can hear a hiss.
- **Set and forget:** on or off is remembered. It's a systemd user service
  that starts with PipeWire on every login.
- **Stays out of the way:** in the system tray it sits in the hidden area
  (behind the arrow). It only comes out onto the panel, with a warning
  badge, if the noise **keeps failing** (its service has had to restart
  twice and still isn't running steadily). The popup then shows the reason;
  turning it off and on again retries.
- **Nothing hidden:** the noise shows up in Plasma's volume mixer as
  *Keep-alive noise*, so you can see it's playing.
- **Lightweight:** `ffmpeg` piped into `pw-cat`, plus a small Python helper
  with no dependencies beyond the standard library.

## Install

Needs Plasma 6, PipeWire (with `pipewire-pulse`), `ffmpeg` and `python3`.

```sh
git clone https://github.com/MakrisJr/plasma-audio-keepalive.git
cd plasma-audio-keepalive
./install.sh
```

Then turn on **Audio Keep-Alive** under *System Tray Settings → Entries*
(leave its visibility at *Shown when relevant* so it hides until needed), or
add it to a panel.

This installs:

| What | Where |
| --- | --- |
| helper | `~/.local/bin/audio-keepalive` |
| service | `~/.config/systemd/user/audio-keepalive.service` |
| widget | `~/.local/share/plasma/plasmoids/io.github.makrisjr.audiokeepalive` |
| saved level | `~/.config/audio-keepalive.json` (created when you change the level) |

To remove it all: `./uninstall.sh`.

**Not on Plasma?** On GNOME or another desktop with PipeWire, `install.sh`
installs the helper and its service and skips the widget; turn it on and
off [from a terminal](#from-a-terminal) instead. Plasma isn't required then,
only PipeWire (with `pipewire-pulse`), `ffmpeg`, `python3` and systemd.

## From a terminal

Everything the widget does is also available from the command line, so it
works without Plasma too:

```sh
audio-keepalive status          # on/off, level, default output, as JSON
audio-keepalive enable
audio-keepalive disable
audio-keepalive set-level 150
```

## FAQ

**Will I hear it?**
Not at the default level: it's around −70 dBFS. If your device is unusually
sensitive and you can hear a faint hiss, lower the level.

**Does it end up in my calls or recordings?**
No. It only plays to your output and never touches your microphone. A
recording of your desktop audio would technically contain it, far below
anything audible.

**How much does it cost to run?**
Very little: about 0.4% of one CPU core and around 30 MB of memory.

**What about battery life?**
To your computer it's like playing very quiet audio. A wireless headset, on
the other hand, stays fully awake while it's on, and may not reach its own
idle power-off timer. Turn keep-alive off when you're done, or let the
headset's power switch do it.

**Can't I just turn off node suspension in WirePlumber?**
That (`session.suspend-timeout-seconds = 0`) keeps the output open in
PipeWire, but the device then receives digital silence, and many devices
still go to sleep on silence. They need an actual signal, which is what
this widget sends.

**Which devices need it?**
It's been tested with a Jabra Link 390. Many wireless gaming headsets,
Bluetooth headphones and HDMI/DisplayPort monitor speakers behave the same
way. If it fixes (or doesn't fix) your device, please
[open an issue](https://github.com/MakrisJr/plasma-audio-keepalive/issues)
so others can find it.

## Contributing

Bug reports and pull requests are welcome. See
[DEVELOPMENT.md](DEVELOPMENT.md) for how it's put together and how to test
changes.

## License

GPL-3.0-only. See [LICENSE](LICENSE).
