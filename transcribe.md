# How to Transcribe `.mp4` Videos to `.vtt` Subtitles (macOS)

This guide covers all the steps to generate `.vtt` (WebVTT) subtitle files for every `.mp4` video in a folder using `ffmpeg` and `whisper-cpp` (`whisper-cli`).

---

## 1. Install Required Tools

Install `ffmpeg` (for audio extraction) and `whisper-cpp` (for local transcription) via Homebrew:

```bash
brew install ffmpeg whisper-cpp
```

Verify both are available:

```bash
ffmpeg -version
whisper-cli --help
```

---

## 2. Download a Whisper Model

`whisper-cpp` requires a GGML model file (`.bin`). For English lectures, `ggml-small.en.bin` (~488 MB) offers a strong balance of speed and technical accuracy:

```bash
mkdir -p ~/whisper-models
curl -fL --progress-bar \
  "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-small.en.bin" \
  -o ~/whisper-models/ggml-small.en.bin
```

> **Other model sizes** (from [ggerganov/whisper.cpp](https://huggingface.co/ggerganov/whisper.cpp/tree/main)):
> - `ggml-base.en.bin` (~148 MB) — faster, slightly lower accuracy
> - `ggml-small.en.bin` (~488 MB) — recommended for technical content
> - `ggml-medium.en.bin` (~1.5 GB) — higher accuracy, slower

---

## 3. Extract 16 kHz Mono WAV Audio

`whisper-cli` expects 16 kHz mono PCM WAV audio (or flac/mp3/ogg). Create a temporary folder for the extracted audio and convert all `.mp4` files in your target folder:

```bash
TARGET_DIR="/Users/bidur/Downloads/rl-2026-4/2 - Preliminaries (Concepts)"
WAV_DIR="/tmp/whisper-wav"
mkdir -p "$WAV_DIR"

for f in "$TARGET_DIR"/*.mp4; do
  base="$(basename "$f" .mp4)"
  ffmpeg -y -i "$f" -vn -ar 16000 -ac 1 -c:a pcm_s16le "$WAV_DIR/${base}.wav"
done
```

---

## 4. Transcribe WAV Files to `.vtt`

Run `whisper-cli` with `-ovtt` to output `.vtt` files directly alongside the `.mp4` files. When run in Terminal on Apple Silicon, `whisper-cli` automatically uses Metal GPU acceleration:

```bash
MODEL="$HOME/whisper-models/ggml-small.en.bin"

for f in "$TARGET_DIR"/*.mp4; do
  base="$(basename "$f" .mp4)"
  whisper-cli \
    -m "$MODEL" \
    -f "$WAV_DIR/${base}.wav" \
    -ovtt \
    -of "$TARGET_DIR/$base"
done
```

### Useful Options
- `-ng`: Disable GPU and run on CPU only (useful if GPU acceleration is unavailable in a restricted environment).
- `-t 8`: Set CPU thread count (mainly relevant with `-ng`).
- `-l en`: Force spoken language (`auto` for auto-detection).
- `-np`: Suppress extra logs and print only transcription results.
- `-ml 80 -sow`: Limit cue length to 80 characters and split on word boundaries for shorter subtitle lines.

---

## 5. Verify `.vtt` Output and Clean Up

Check that every `.mp4` has a matching `.vtt` starting with `WEBVTT`:

```bash
for f in "$TARGET_DIR"/*.mp4; do
  vtt="${f%.mp4}.vtt"
  if [ -f "$vtt" ] && head -n 1 "$vtt" | grep -q "^WEBVTT"; then
    echo "OK: $(basename "$vtt")"
  else
    echo "MISSING OR INVALID: $(basename "$vtt")"
  fi
done
```

Remove the temporary `.wav` files once verified:

```bash
rm -rf "$WAV_DIR"
```

---

## All-in-One Script

Save this as `transcribe_folder.sh` and pass any folder path as the argument:

```bash
#!/usr/bin/env zsh
set -euo pipefail

TARGET_DIR="${1:?Usage: $0 <folder-with-mp4s>}"
MODEL="${WHISPER_MODEL:-$HOME/whisper-models/ggml-small.en.bin}"
WAV_DIR="$(mktemp -d /tmp/whisper-wav.XXXXXX)"
trap 'rm -rf "$WAV_DIR"' EXIT

for f in "$TARGET_DIR"/*.mp4; do
  [ -e "$f" ] || continue
  base="$(basename "$f" .mp4)"
  echo "Extracting audio: $base"
  ffmpeg -y -loglevel error -i "$f" -vn -ar 16000 -ac 1 -c:a pcm_s16le "$WAV_DIR/${base}.wav"

  echo "Transcribing: $base"
  whisper-cli -m "$MODEL" -f "$WAV_DIR/${base}.wav" -ovtt -of "$TARGET_DIR/$base" -np
done

echo "Done."
```

Run it with:

```bash
chmod +x transcribe_folder.sh
./transcribe_folder.sh "/Users/bidur/Downloads/rl-2026-4/2 - Preliminaries (Concepts)"
```
