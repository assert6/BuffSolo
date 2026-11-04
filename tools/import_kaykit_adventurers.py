#!/usr/bin/env python3
"""Import three lobby previews from the author's official Adventurers 2.0 FREE ZIP.

Offline and deterministic; does not touch the existing Knight assets.
Download the FREE tier at https://kaylousberg.itch.io/kaykit-adventurers
Usage: python3 tools/import_kaykit_adventurers.py /path/to/KayKit_Adventurers_2.0_FREE.zip
Subsequent imports can omit the argument after the archive is preserved in source/.
"""
from __future__ import annotations

import argparse
import copy
import hashlib
import json
from pathlib import Path, PurePosixPath
import struct
from zipfile import ZipFile

from import_kaykit import read_glb

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'godot/assets/characters/kaykit_adventurers'
SOURCE = ROOT / 'source/清新冒险风/角色/KayKitAdventurers'
ARCHIVE_NAME = 'KayKit_Adventurers_2.0_FREE.zip'
PREFIX = 'KayKit_Adventurers_2.0_FREE/'
ORIGINAL_SHA256 = 'abe48f4763fba0896bab486ee9e6d08ca6b5b3884b9601f235c8847ae94dc479'
CHARACTERS = {'Mage': 'Mage', 'Rogue': 'Rogue_Hooded', 'Ranger': 'Ranger'}
CLIPS = {'General': ('Idle_A', 'Idle_B', 'Interact'),
         'MovementBasic': ('Running_B', 'Walking_A')}
ACCESSORIES = ('staff', 'wand', 'dagger', 'bow_withString', 'quiver', 'arrow_bow_bundle')


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def encode_glb(doc: dict, binary: bytearray) -> bytes:
    doc['buffers'] = [{'byteLength': len(binary)}]
    binary.extend(b'\x00' * (-len(binary) % 4))
    encoded = json.dumps(doc, separators=(',', ':')).encode()
    encoded += b' ' * (-len(encoded) % 4)
    return (struct.pack('<4sII', b'glTF', 2, 28 + len(encoded) + len(binary))
            + struct.pack('<II', len(encoded), 0x4E4F534A) + encoded
            + struct.pack('<II', len(binary), 0x004E4942) + binary)


def merge_selected_animations(archive: ZipFile, character: str) -> tuple[bytes, dict]:
    original_bytes = archive.read(PREFIX + f'Characters/gltf/{character}.glb')
    doc, binary = read_glb(original_bytes)
    original_doc = copy.deepcopy(doc)
    original_binary = bytes(binary)
    nodes = {node['name']: i for i, node in enumerate(doc['nodes'])}
    if len(nodes) != len(doc['nodes']):
        raise ValueError(f'{character}: ambiguous duplicate node names')
    doc['animations'] = []
    animation_bytes = 0
    for library, names in CLIPS.items():
        animation_path = PREFIX + f'Animations/gltf/Rig_Medium/Rig_Medium_{library}.glb'
        source, raw = read_glb(archive.read(animation_path))
        accessors: dict[int, int] = {}

        def copy_accessor(index: int) -> int:
            nonlocal animation_bytes
            if index in accessors:
                return accessors[index]
            accessor = copy.deepcopy(source['accessors'][index])
            if 'sparse' in accessor:
                raise ValueError('Sparse animation accessors are not supported')
            view = copy.deepcopy(source['bufferViews'][accessor['bufferView']])
            begin, length = view.get('byteOffset', 0), view['byteLength']
            if view.get('buffer', 0) != 0 or begin + length > len(raw):
                raise ValueError('Invalid animation buffer range')
            binary.extend(b'\x00' * (-len(binary) % 4))
            view.update(buffer=0, byteOffset=len(binary))
            binary.extend(raw[begin:begin + length])
            animation_bytes += length
            accessor['bufferView'] = len(doc['bufferViews'])
            doc['bufferViews'].append(view)
            accessors[index] = len(doc['accessors'])
            doc['accessors'].append(accessor)
            return accessors[index]

        available = {animation['name']: animation for animation in source['animations']}
        for name in names:
            animation = copy.deepcopy(available[name])
            for channel in animation['channels']:
                bone = source['nodes'][channel['target']['node']]['name']
                if bone not in nodes:
                    raise ValueError(f'{character}: missing animation target {bone}')
                channel['target']['node'] = nodes[bone]
            for sampler in animation['samplers']:
                sampler['input'] = copy_accessor(sampler['input'])
                sampler['output'] = copy_accessor(sampler['output'])
            doc['animations'].append(animation)
    # Prove that neither geometry/skin/texture data nor their indices were rewritten.
    for key in ('nodes', 'meshes', 'skins', 'materials', 'images', 'textures', 'samplers', 'scenes', 'scene'):
        if doc.get(key) != original_doc.get(key):
            raise ValueError(f'{character}: original {key} changed')
    if bytes(binary[:len(original_binary)]) != original_binary:
        raise ValueError(f'{character}: original vertex/skin/texture buffer changed')
    for key in ('accessors', 'bufferViews'):
        if doc[key][:len(original_doc[key])] != original_doc[key]:
            raise ValueError(f'{character}: original {key} changed')
    result = encode_glb(doc, binary)
    return result, {
        'source_character': character + '.glb',
        'source_sha256': sha256(original_bytes),
        'output_sha256': sha256(result),
        'source_bytes': len(original_bytes),
        'output_bytes': len(result),
        'selected_animation_buffer_bytes': animation_bytes,
        'clips': [animation['name'] for animation in doc['animations']],
        'attachment_bones': [name for name in nodes if 'slot' in name],
        'geometry_skin_material_texture_preserved': True,
    }


def main(archive_path: Path) -> None:
    archive_bytes = archive_path.read_bytes()
    archive_hash = sha256(archive_bytes)
    if archive_hash != ORIGINAL_SHA256:
        raise ValueError('Archive differs from the verified official FREE 2.0 package; inspect it before updating the locked SHA-256')
    outputs: dict[str, bytes] = {}
    models = {}
    with ZipFile(archive_path) as archive:
        for output_name, source_name in CHARACTERS.items():
            outputs[output_name + '.glb'], models[output_name] = merge_selected_animations(archive, source_name)
        for accessory in ACCESSORIES:
            relative = accessory + '.gltf'
            raw = archive.read(PREFIX + 'Assets/gltf/' + relative)
            outputs[relative] = raw
            document = json.loads(raw)
            for record in document.get('buffers', []) + document.get('images', []):
                uri = record.get('uri', '')
                if not uri or uri.startswith('data:'):
                    continue
                if PurePosixPath(uri).name != uri:
                    raise ValueError(f'Unexpected accessory dependency path: {uri}')
                outputs[uri] = archive.read(PREFIX + 'Assets/gltf/' + uri)
        outputs['LICENSE.txt'] = archive.read(PREFIX + 'License.txt')
    provenance = {
        'author': 'Kay Lousberg', 'license': 'CC0-1.0', 'version': '2.0 FREE',
        'source': 'https://kaylousberg.itch.io/kaykit-adventurers',
        'free_ranger_release_note': 'https://itch.io/e/35257060/kay-lousberg-updated-kaykit-character-pack-adventurers',
        'archive_filename': ARCHIVE_NAME, 'archive_sha256': archive_hash,
        'archive_bytes': len(archive_bytes), 'models': models,
        'accessories': list(ACCESSORIES),
        'accessory_dependencies': sorted(name for name in outputs if not name.endswith('.glb')),
        'runtime_asset_sha256': {name: sha256(data) for name, data in sorted(outputs.items())},
        'modifications': 'Only five Rig_Medium animation clips merged by target node name. Original mesh geometry, nodes, skinning, materials, embedded textures and accessory bytes unchanged. Rogue.glb is the official Rogue_Hooded.glb variant. No paid content.',
        'rig_notes': 'All three characters expose handslot.r and handslot.l; there is no backslot. A quiver needs an explicit chest-relative attachment transform in presentation code.',
        'reimport': 'python3 tools/import_kaykit_adventurers.py',
    }
    outputs['provenance.json'] = (json.dumps(provenance, ensure_ascii=False, indent=2) + '\n').encode()
    DEST.mkdir(parents=True, exist_ok=True)
    SOURCE.mkdir(parents=True, exist_ok=True)
    for name, data in outputs.items():
        (DEST / name).write_bytes(data)
    (SOURCE / ARCHIVE_NAME).write_bytes(archive_bytes)
    (SOURCE / 'provenance.json').write_bytes(outputs['provenance.json'])
    (SOURCE / 'LICENSE.txt').write_bytes(outputs['LICENSE.txt'])
    for name, metadata in models.items():
        print(f'{name}.glb: {metadata["output_bytes"]:,} bytes; five selected clips; original geometry/skin/textures verified unchanged')
    print(f'{len(outputs)} runtime files; {sum(map(len, outputs.values())):,} bytes; destination: {DEST}')
    print(f'Original FREE ZIP preserved at {SOURCE / ARCHIVE_NAME}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', nargs='?', type=Path, default=SOURCE / ARCHIVE_NAME)
    main(parser.parse_args().archive)
