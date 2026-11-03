#!/usr/bin/env python3
"""Copy selected original CC0 plants and dependencies from KayKit's FREE forest ZIP."""
import hashlib
import json
from pathlib import Path
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ['Grass_1_B_Color1', 'Grass_1_C_Color1', 'Grass_2_B_Color1',
          'Grass_2_C_Color1', 'Bush_1_E_Color1', 'Bush_3_A_Color1']
PREFIX = 'KayKit_Forest_Nature_Pack_1.0_FREE/'


def main(archive):
    raw = Path(archive).read_bytes()
    dest = ROOT / 'godot/assets/styles/fresh_adventure/kaykit_forest'
    source = ROOT / 'source/清新冒险风/装饰/KayKitForest'
    dest.mkdir(parents=True, exist_ok=True)
    source.mkdir(parents=True, exist_ok=True)
    with ZipFile(archive) as z:
        for stem in ASSETS:
            for suffix in ['.gltf', '.bin']:
                (dest / (stem + suffix)).write_bytes(z.read(PREFIX + 'Assets/gltf/' + stem + suffix))
        (dest / 'forest_texture.png').write_bytes(z.read(PREFIX + 'Assets/gltf/forest_texture.png'))
        for directory in [dest, source]:
            (directory / 'LICENSE.txt').write_bytes(z.read(PREFIX + 'License.txt'))
    (source / 'KayKit_Forest_Nature_Pack_1.0_FREE.zip').write_bytes(raw)
    record = dict(author='Kay Lousberg', version='Forest Nature Pack 1.0 FREE', license='CC0-1.0',
                  source='https://kaylousberg.itch.io/kaykit-forest',
                  archive_sha256=hashlib.sha256(raw).hexdigest(), assets=ASSETS,
                  runtime='godot/assets/styles/fresh_adventure/kaykit_forest/',
                  modifications='Original meshes/texture unchanged. Runtime shader adds wind and mild instance tint.')
    (source / 'provenance.json').write_text(json.dumps(record, ensure_ascii=False, indent=2) + '\n')
    print('Imported four grass clusters, two bushes, atlas and license.')


if __name__ == '__main__':
    main(sys.argv[1])
