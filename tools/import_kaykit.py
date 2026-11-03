#!/usr/bin/env python3
"""Import the author's FREE 2.0 ZIP; merge selected clips into Knight.glb by bone name.

No Blender or network required. Download: https://kaylousberg.itch.io/kaykit-adventurers
Usage: python3 tools/import_kaykit.py /path/to/KayKit_Adventurers_2.0_FREE.zip
"""
import copy
import hashlib
import json
from pathlib import Path
import struct
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'godot/assets/characters/kaykit'
SOURCE = ROOT / 'source/清新冒险风/角色/KayKit'
PREFIX = 'KayKit_Adventurers_2.0_FREE/'


def read_glb(data):
    magic, version, total = struct.unpack_from('<4sII', data)
    assert magic == b'glTF' and version == 2 and total == len(data)
    size, kind = struct.unpack_from('<II', data, 12)
    assert kind == 0x4E4F534A
    doc = json.loads(data[20:20 + size])
    offset = 20 + size
    size, kind = struct.unpack_from('<II', data, offset)
    assert kind == 0x004E4942
    return doc, bytearray(data[offset + 8:offset + 8 + size])


def main(archive):
    z = ZipFile(archive)
    doc, binary = read_glb(z.read(PREFIX + 'Characters/gltf/Knight.glb'))
    nodes = {n['name']: i for i, n in enumerate(doc['nodes'])}
    doc['animations'] = []
    for library, clips in [('General', {'Idle_A', 'Idle_B', 'Interact'}),
                           ('MovementBasic', {'Running_B', 'Walking_A'})]:
        source, raw = read_glb(z.read(PREFIX + f'Animations/gltf/Rig_Medium/Rig_Medium_{library}.glb'))
        accessors = {}

        def copy_accessor(index):
            if index in accessors:
                return accessors[index]
            accessor = copy.deepcopy(source['accessors'][index])
            assert 'sparse' not in accessor
            view = copy.deepcopy(source['bufferViews'][accessor['bufferView']])
            begin, length = view.get('byteOffset', 0), view['byteLength']
            binary.extend(b'\x00' * (-len(binary) % 4))
            view.update(buffer=0, byteOffset=len(binary))
            binary.extend(raw[begin:begin + length])
            accessor['bufferView'] = len(doc['bufferViews'])
            doc['bufferViews'].append(view)
            accessors[index] = len(doc['accessors'])
            doc['accessors'].append(accessor)
            return accessors[index]

        for original in source['animations']:
            if original['name'] not in clips:
                continue
            animation = copy.deepcopy(original)
            for channel in animation['channels']:
                bone = source['nodes'][channel['target']['node']]['name']
                channel['target']['node'] = nodes[bone]
            for sampler in animation['samplers']:
                sampler['input'] = copy_accessor(sampler['input'])
                sampler['output'] = copy_accessor(sampler['output'])
            doc['animations'].append(animation)
    doc['buffers'] = [{'byteLength': len(binary)}]
    binary.extend(b'\x00' * (-len(binary) % 4))
    encoded = json.dumps(doc, separators=(',', ':')).encode()
    encoded += b' ' * (-len(encoded) % 4)
    glb = (struct.pack('<4sII', b'glTF', 2, 28 + len(encoded) + len(binary))
           + struct.pack('<II', len(encoded), 0x4E4F534A) + encoded
           + struct.pack('<II', len(binary), 0x004E4942) + binary)
    DEST.mkdir(parents=True, exist_ok=True)
    SOURCE.mkdir(parents=True, exist_ok=True)
    (DEST / 'Knight.glb').write_bytes(glb)
    (SOURCE / 'Knight.glb').write_bytes(glb)
    for asset in ['sword_1handed.gltf', 'sword_1handed.bin',
                  'shield_badge_color.gltf', 'shield_badge_color.bin', 'knight_texture.png']:
        (DEST / asset).write_bytes(z.read(PREFIX + 'Assets/gltf/' + asset))
    license_text = z.read(PREFIX + 'License.txt')
    (DEST / 'LICENSE.txt').write_bytes(license_text)
    (SOURCE / 'LICENSE.txt').write_bytes(license_text)
    (SOURCE / 'KayKit_Adventurers_2.0_FREE.zip').write_bytes(Path(archive).read_bytes())
    metadata = dict(author='Kay Lousberg', license='CC0-1.0', version='2.0 FREE',
                    source='https://kaylousberg.itch.io/kaykit-adventurers',
                    archive_sha256=hashlib.sha256(Path(archive).read_bytes()).hexdigest(),
                    clips=[a['name'] for a in doc['animations']],
                    modifications='Selected animations merged by bone name; geometry and textures unchanged.')
    (SOURCE / 'provenance.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + '\n')
    print('Imported Knight, sword, shield and five clips:', len(glb), 'bytes')


if __name__ == '__main__':
    main(sys.argv[1])
