#!/usr/bin/env python3
"""Align every entity sprite: centred horizontally, resting on the canvas bottom.

Each image is cropped to its visible pixels (alpha > threshold) and pasted back
onto a transparent canvas of the same size, centred left/right and with its
lowest visible pixel `--margin` pixels above the bottom edge. Sprites are only
translated, never scaled, so pixel art stays crisp.

Usage:
    python3 tool/align_entities.py              # rewrite images in place
    python3 tool/align_entities.py --dry-run    # report what would move
    python3 tool/align_entities.py --check      # exit 1 if any image is misaligned
    python3 tool/align_entities.py --margin 4   # leave 4px under every sprite
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DIR = ROOT / "assets" / "images" / "entities"


def visible_bbox(img: Image.Image, threshold: int) -> tuple[int, int, int, int] | None:
    alpha = img.getchannel("A").point(lambda v: 255 if v > threshold else 0)
    return alpha.getbbox()


def aligned(img: Image.Image, margin: int, threshold: int) -> tuple[Image.Image, tuple[int, int]] | None:
    """Returns the aligned image and the (dx, dy) shift, or None if the image is empty."""
    bbox = visible_bbox(img, threshold)
    if bbox is None:
        return None
    left, top, right, bottom = bbox
    w, h = img.size
    sprite_w = right - left
    sprite_h = bottom - top
    if sprite_h + margin > h:
        raise ValueError(f"sprite is {sprite_h}px tall; a {margin}px margin does not fit in {h}px")

    new_left = (w - sprite_w) // 2
    new_top = h - margin - sprite_h
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img.crop(bbox), (new_left, new_top))
    return out, (new_left - left, new_top - top)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("directory", nargs="?", type=Path, default=DEFAULT_DIR,
                        help=f"folder of PNGs (default: {DEFAULT_DIR.relative_to(ROOT)})")
    parser.add_argument("--margin", type=int, default=0, help="pixels left under each sprite (default 0)")
    parser.add_argument("--threshold", type=int, default=0,
                        help="alpha at or below this counts as empty (default 0)")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--dry-run", action="store_true", help="report shifts without writing")
    group.add_argument("--check", action="store_true", help="exit 1 if any image needs moving")
    args = parser.parse_args()

    files = sorted(args.directory.rglob("*.png"))
    if not files:
        print(f"no PNGs under {args.directory}", file=sys.stderr)
        return 1

    moved = 0
    for path in files:
        with Image.open(path) as src:
            img = src.convert("RGBA")
        result = aligned(img, args.margin, args.threshold)
        rel = path.relative_to(args.directory)
        if result is None:
            print(f"skip   {rel} (fully transparent)")
            continue
        out, (dx, dy) = result
        if dx == 0 and dy == 0:
            continue
        moved += 1
        print(f"{'would move' if args.dry_run or args.check else 'moved'} {rel}: dx={dx:+d} dy={dy:+d}")
        if not (args.dry_run or args.check):
            out.save(path, optimize=True)

    verb = "need moving" if args.dry_run or args.check else "moved"
    print(f"{moved}/{len(files)} images {verb}")
    return 1 if args.check and moved else 0


if __name__ == "__main__":
    sys.exit(main())
