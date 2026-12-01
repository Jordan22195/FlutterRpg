"""Builds the junk and tiered-meat item icons from greyscale family sprites.

design/MONSTER_LOOT_ICONS.md: many items share one greyscale sprite, each
tinted its own colour, so painting one family sprite redraws every item in
it. Run from the repo root after changing a sprite in families/ or a tint in
junk_manifest.json / MEAT below:

    python3 tool/loot_icons/generate.py

Writes assets/icons/items/<id in lower case>.png. Revived junk items keep
their own hand-drawn icons and are skipped.

The sprites in families/ are placeholders: greyscale copies of existing
icons (see SOURCES). Replace them with real art and re-run.
"""
import json
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join('assets', 'icons', 'items')

# the existing icon each placeholder family sprite was greyed from
SOURCES = {
    'fur': 'fur_pelt', 'feather': 'small_feather', 'scale': 'scale',
    'shell': 'small_shell', 'bone': 'bone_coral', 'horn': 'small_horn',
    'stone': 'dull_geode', 'crystal': 'crystal_geode',
    'dust': 'enchanting_dust', 'goo': 'small_ichor', 'metal': 'tin_can',
    'trinket': 'mood_ring', 'cloth': 'tattered_wraps',
    'paper': 'scouting_map', 'twig': 'dry_twigs',
    'meat_raw': 'cow_meat', 'meat_cooked': 'cooked_beef',
}

# tiered meat (MeatTier) raw and cooked, plus the cooked species
# meats: (asset name, family sprite, tint)
MEAT_TIERS = [
    ('scrawny', '#e8a8a0'), ('gamey', '#c88a78'), ('lean', '#e07c74'), ('marbled', '#d65a5a'),
    ('hearty', '#c43c3c'), ('prime', '#a82a36'), ('wild', '#8c3a2a'),
    ('ancient', '#6e2a3c'), ('primal', '#4e1e3a'), ('mythic', '#5a2a7a'),
]
COOKED_TIERS = [
    ('scrawny', '#f0d090'), ('gamey', '#d8b07a'), ('lean', '#e6b870'), ('marbled', '#d89c58'),
    ('hearty', '#c88444'), ('prime', '#b06a34'), ('wild', '#985428'),
    ('ancient', '#7c4222'), ('primal', '#62341c'), ('mythic', '#6a3a5a'),
]
MEAT = (
    [(f'{n}_meat', 'meat_raw', t) for n, t in MEAT_TIERS]
    + [(f'cooked_{n}_meat', 'meat_cooked', t) for n, t in COOKED_TIERS]
    + [
        ('cooked_bear_rump', 'meat_cooked', '#b8784a'),
        ('cooked_toad_legs', 'meat_cooked', '#c8b070'),
        ('cooked_crab_meat', 'meat_cooked', '#f09070'),
        ('cooked_turtle_meat', 'meat_cooked', '#a89060'),
        ('cooked_hippo_rump', 'meat_cooked', '#c08070'),
    ]
)


def tint(sprite, colour):
    """Multiplies [colour] into a greyscale sprite, keeping its alpha."""
    r, g, b = (int(colour[i:i + 2], 16) for i in (1, 3, 5))
    grey, _, _, alpha = sprite.split()
    # lift the mid-tones a little so a dark tint does not go muddy
    def channel(c):
        return grey.point(lambda v: min(255, int(v * c / 255 * 1.15)))
    return Image.merge('RGBA', (channel(r), channel(g), channel(b), alpha))


def main():
    sprites = {}

    def sprite(family):
        if family not in sprites:
            path = os.path.join(HERE, 'families', f'{family}.png')
            sprites[family] = Image.open(path).convert('RGBA')
        return sprites[family]

    with open(os.path.join(HERE, 'junk_manifest.json')) as f:
        junk = json.load(f)
    jobs = [
        (item['id'].lower(), item['family'], item['tint'])
        for item in junk
        if not item.get('revived')
    ] + MEAT
    for name, family, colour in jobs:
        tint(sprite(family), colour).save(os.path.join(OUT, f'{name}.png'))
    print(f'wrote {len(jobs)} icons')


if __name__ == '__main__':
    main()
