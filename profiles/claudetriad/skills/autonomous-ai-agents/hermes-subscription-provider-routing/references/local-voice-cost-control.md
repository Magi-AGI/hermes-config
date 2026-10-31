# Local/free voice cost-control pattern for Hermes

Use this reference when configuring Hermes voice for a user who wants to avoid paid STT/TTS APIs.

## Goal

Avoid OpenAI Whisper, OpenAI TTS, ElevenLabs, Mistral, MiniMax, xAI, or other metered voice API calls unless the user explicitly accepts them.

Recommended first-pass setup:

```text
Microphone / voice message
  -> local faster-whisper STT
  -> Hermes model response
  -> Edge TTS for no-key/no-paid-API voice output
  -> ffplay/local playback or gateway audio delivery
```

Important distinction: Edge TTS is free/no API key, but **not offline/local**. It sends the response text to Microsoft's Edge neural voice service. If the user requires fully local/offline output, choose Piper, KittenTTS, or NeuTTS instead.

## Configuration audit

Always check both halves:

```yaml
stt:
  enabled: true
  provider: local      # not openai/groq/mistral/xai/elevenlabs
  local:
    model: medium      # tiny/base/small/medium/large-v3

tts:
  provider: edge       # no API key; network Microsoft service
  edge:
    voice: en-US-AriaNeural
    speed: 1.0
```

Pitfall: Switching only STT to local can still leave `tts.provider: openai`, causing paid voice output.

## Windows / Hermes venv setup commands

Install local STT and CLI microphone dependencies into the Hermes venv, not an unrelated Python
(the version pins below were current in 2026-06; check for newer ones):

```bash
uv pip install --python "C:/Users/<user>/AppData/Local/hermes/hermes-agent/venv/Scripts/python.exe" \
  faster-whisper==1.2.1 sounddevice==0.5.5 numpy==2.4.3
```

Then configure:

```bash
hermes config set stt.enabled true
hermes config set stt.provider local
hermes config set stt.local.model medium

hermes config set tts.provider edge
hermes config set tts.edge.voice en-US-AriaNeural
hermes config set tts.edge.speed 1.0
```

Restart Hermes CLI/Desktop or the gateway after changing config or installing packages.

## Components and what they do

- `faster-whisper`: local STT engine.
- `ctranslate2`: faster-whisper runtime dependency; uses GPU/CPU where available.
- Whisper model weights: downloaded on first use (`medium`, `large-v3`, etc.).
- `sounddevice` + `numpy`: microphone capture for Hermes CLI/TUI voice mode.
- `ffmpeg`: audio conversion for incoming platform voice/audio and Telegram OGG/Opus conversion.
- `ffplay`: local audio playback fallback for CLI voice responses.
- `edge-tts`: Python package for Microsoft Edge neural voices; no API key.

## Model choice

- `base`: fastest, lower accuracy.
- `small`: good low-latency default.
- `medium`: good starting point on strong local GPUs.
- `large-v3`: best quality, larger download/load and more compute.

## Edge TTS smoke test

Independent of Hermes, verify Edge TTS can synthesize and local playback works:

```bash
python -m edge_tts \
  --voice en-US-AriaNeural \
  --text "Hermes Edge TTS smoke test." \
  --write-media "$TEMP/hermes-edge-test.mp3"

ffplay -nodisp -autoexit "$TEMP/hermes-edge-test.mp3"
```

List voices:

```bash
python -m edge_tts --list-voices | grep -E 'en-US|en-GB'
```

## Privacy/cost matrix

| Component | Local? | Paid voice API? | Sends data externally? |
|---|---:|---:|---:|
| Microphone capture | yes | no | no |
| faster-whisper STT | yes | no | no |
| Edge TTS | no | no | yes, response text to Microsoft |
| Piper/KittenTTS/NeuTTS | yes | no | no |
| Playback/ffplay | yes | no | no |

## Fully local TTS alternative

If the user says "offline", "fully local", or objects to sending response text to Microsoft, do not recommend Edge as end-to-end private. Route to a local TTS provider:

- `piper`: lightweight local neural TTS, good practical default.
- `kittentts`: small local CPU model.
- `neutts`: local but heavier setup.

Keep Edge as the minimal no-paid-API option, not the fully local option.
