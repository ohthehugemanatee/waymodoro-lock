#!/usr/bin/env bash
set -euo pipefail

# download-backgrounds.sh — Fetch relaxing break wallpapers for pomodoro-enforcer
#
# Uses Lorem Picsum (https://picsum.photos) — no API key required.
# Images are sourced from Unsplash under the Unsplash License (free for any use).
#
# We use hand-picked IDs that are nature/landscape/calming scenes.
# Resolution: 1920x1080 (suitable for most monitors; swaylock scales with --scaling fill).
#
# Run: ./download-backgrounds.sh [target_dir]
# Default target: ~/.config/pomodoro-enforcer/backgrounds/

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/pomodoro-enforcer"
TARGET_DIR="${1:-$CONFIG_DIR/backgrounds}"
RESOLUTION="1920/1080"

# Curated image IDs from picsum.photos/images — nature, water, mountains, forests, sky
# Browse the full gallery at https://picsum.photos/images to swap any of these.
IMAGE_IDS=(
    10    # forest path
    11    # peaceful lake
    15    # hilltop vista
    16    # ocean waves
    28    # mountain lake reflection
    29    # green hillside
    47    # foggy lake
    51    # mountain and sky
    53    # waterfall
    54    # autumn forest
    57    # purple sky sunset
    65    # desert landscape
    82    # foggy hillside
    100   # mountain meadow
    110   # calm water
    135   # coastal rocks
    142   # starry sky
)

echo "=== Pomodoro Break Backgrounds ==="
echo "Downloading ${#IMAGE_IDS[@]} landscape wallpapers to: $TARGET_DIR"
echo "Source: Lorem Picsum (https://picsum.photos)"
echo ""

mkdir -p "$TARGET_DIR"

DOWNLOADED=0
SKIPPED=0
FAILED=0

for id in "${IMAGE_IDS[@]}"; do
    FILENAME="$TARGET_DIR/picsum_${id}.jpg"

    if [[ -f "$FILENAME" ]]; then
        echo "  [skip] picsum_${id}.jpg (already exists)"
        SKIPPED=$((SKIPPED + 1))
        continue
    fi

    if curl -sS -L -o "$FILENAME" "https://picsum.photos/id/${id}/${RESOLUTION}.jpg" 2>/dev/null; then
        # Verify we got an actual image (not an error page)
        FILE_TYPE=$(file -b --mime-type "$FILENAME" 2>/dev/null || echo "unknown")
        if [[ "$FILE_TYPE" == image/* ]]; then
            SIZE=$(du -h "$FILENAME" | cut -f1)
            echo "  [ok]   picsum_${id}.jpg (${SIZE})"
            DOWNLOADED=$((DOWNLOADED + 1))
        else
            echo "  [fail] picsum_${id}.jpg (not a valid image, removing)"
            rm -f "$FILENAME"
            FAILED=$((FAILED + 1))
        fi
    else
        echo "  [fail] picsum_${id}.jpg (download failed)"
        rm -f "$FILENAME"
        FAILED=$((FAILED + 1))
    fi

    # Be polite to the free service
    sleep 0.5
done

echo ""
echo "Done: ${DOWNLOADED} downloaded, ${SKIPPED} skipped, ${FAILED} failed"
echo "Total backgrounds: $(find "$TARGET_DIR" -maxdepth 1 -type f \( -name '*.jpg' -o -name '*.jpeg' -o -name '*.png' -o -name '*.webp' \) | wc -l)"
echo ""
echo "Browse https://picsum.photos/images to find more."
echo "Add your own images to: $TARGET_DIR"
echo "Remove any you don't like — the daemon picks randomly each break."
