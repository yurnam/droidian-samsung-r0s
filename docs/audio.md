# Audio

Samsung's audio HAL on the S22 is only usable as 32-bit code in this setup and
crashed PulseAudio when used directly. Sound is therefore routed through an
intermediate layer started by `s22-audio-hal.service`, which exposes the audio
path to PulseAudio.

## Status

* Working: loudspeaker output, media playback (e.g. Firefox), ringtone,
  microphone recording.
* Not working: earpiece and microphone during a phone call. When a call is
  answered, the audio path switches to "wired headset" routing.

## How it works

* The Samsung audio HAL only exists as 32-bit
  (`vendor/lib/hw/audio.primary.s5e9925.so`). 64-bit PulseAudio loaded the AOSP
  stub `audio.primary.default.so` and crashed. The Halium GSI also disables the
  vendor audio HAL.
* `s22-audio-hal.service` / `s22-audio-hal.sh` wait for the container boot,
  bind-mount `/android/system/lib64/hw/audio.hidl_compat.default.so` over
  `/android/vendor/lib64/hw/audio.primary.default.so`, start
  `android.hardware.audio.service` in the container, wait until
  `audio@6.0::IDevicesFactory` is registered, restart the user PulseAudio if it
  has no sinks, and set the ports to speaker / built-in mic. Every
  `lxc-attach` uses an explicit `PATH`, because under systemd `/system/bin` is
  missing and `setsid` was not found.
* `/etc/pulse/arm_droid_card_custom.pa` loads `module-droid-card` with
  `use_legacy_stream_set_parameters=true`, because `audio.hidl_compat` has no
  `create_audio_patch` and the microphone did not work without it.
* `s22-amp-dsp.sh` loads the speaker-protection DSP firmware of the two CS35L41
  speaker amplifiers. Without it routing looks fine but the speaker is silent.
* `s22-audio-ports.service` (user unit) watches PulseAudio and switches back to
  speaker / built-in mic whenever the non-existent wired headset port becomes
  active.
* The Settings "Sound" panel shows no devices because of a bug in the
  gnome-control-center version of Droidian rolling at the time
  (`headphone_group` missing from the template). Use the Phosh quick settings,
  `pactl` or `pavucontrol`.

Files: `overlay/etc/systemd/system/s22-audio-hal.service`,
`overlay/usr/local/sbin/s22-audio-hal.sh`, `overlay/usr/local/sbin/s22-amp-dsp.sh`,
`overlay/etc/systemd/user/s22-audio-ports.service`,
`overlay/usr/local/bin/s22-audio-ports.sh`,
`overlay/etc/pulse/arm_droid_card_custom.pa`.
