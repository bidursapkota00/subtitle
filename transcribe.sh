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

# chmod +x transcribe.sh
# ./transcribe.sh "/Users/bidur/.../folder with mp4s"
