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

The implementation files of this layer are on the development device
(`/var/lib/s22-efs/README-audio` and `s22-audio-hal.service`) and could not be
copied while preparing this repository (device offline).
