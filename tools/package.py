#!/usr/bin/env python3
"""Build the release files. Everything goes to one folder per version, nothing anywhere else:

    dist/releases/<version>/                        every ZIP of the release (collection, core, each module),
                                                    downloads.json, SHA256SUMS, CHANGELOG.md (release-notes/ref-<version>.md)
                                                    and CHANGELOG-<module>.md for a module with its own notes
    dist/releases/TitanGatheredForever_Discovery-<version>/   the standalone Discovery line (--standalone)
"""
import argparse
import hashlib
import shutil
import tempfile
import importlib.util
import json
import re
import zipfile
from pathlib import Path


def addon_names(root):
    return ['TitanGatheredForever'] + [row['folder'] for row in json.loads((root / 'catalogue/modules.json').read_text())]


def standalone_modules(root):
    """Hand-written modules that are released on their own and are not part of the published set or its collection."""
    return json.loads((root / 'catalogue/standalone-modules.json').read_text())


def standalone_names(root):
    return [row['folder'] for row in standalone_modules(root)]


def collection_standalone_names(root):
    """Standalone modules that ship inside the complete collection (they keep their own version line)."""
    return [row['folder'] for row in standalone_modules(root) if row.get('collection')]


def collection_names(root):
    return addon_names(root) + collection_standalone_names(root)


def module_version(root, name):
    """The version declared by a module's own manifest."""
    toc = (root / name / (name + '.toc')).read_text()
    found = re.search(r'^## Version: ([0-9][a-zA-Z0-9.-]*)$', toc, re.M)
    if not found:
        raise ValueError(f'No version in {name}')
    return found.group(1)


def release_dir(root, version):
    return root / 'dist/releases' / version


def default_target(root, version, addon=None):
    """The ZIP of the collection (no addon), the core or one module, in the release folder of its version."""
    if addon == 'TitanGatheredForever':
        return release_dir(root, version) / f'TitanGatheredForever-{version}-core.zip'
    if addon:
        return release_dir(root, version) / f'{addon}-{version}.zip'
    return release_dir(root, version) / f'TitanGatheredForever-{version}.zip'


def standalone_target(root, name, version):
    return root / 'dist/releases' / f'{name}-{version}'


def copy_changelogs(root, version, target, addons=None):
    """Copy the release notes beside the ZIPs: CHANGELOG.md for the release, CHANGELOG-<module>.md for a module with
    notes of its own. With addons given, only those modules' notes. Notes not written yet are skipped."""
    copied = []
    notes = root / 'release-notes'
    if addons is None:
        source = notes / f'ref-{version}.md'
        if source.is_file():
            copied.append(target / 'CHANGELOG.md')
            shutil.copyfile(source, copied[-1])
    for source in sorted(notes.glob(f'ref-{version}-*.md')):
        folder = source.stem[len(f'ref-{version}-'):]
        if addons is None or folder in addons:
            copied.append(target / f'CHANGELOG-{folder}.md')
            shutil.copyfile(source, copied[-1])
    return copied


def package(root, target, addons=None):
    allowed = collection_names(root)
    standalone = standalone_names(root)
    paths = []  # (source path, archive name)
    for name in (allowed if addons is None else addons):
        if name not in allowed + standalone:
            raise ValueError(f'Unknown addon: {name}')
        addon = root / name
        manifest = addon / (name + '.toc')
        entries = [line.strip() for line in manifest.read_text().splitlines()
                   if line.strip() and not line.startswith('#')]
        entries.append(name + '.toc')
        entries.append('Artwork/AddonIcon.tga')
        if name == 'TitanGatheredForever':
            entries.extend(['Artwork/TitanOre.tga', 'Artwork/PinOutlineCircle.tga', 'Artwork/PinOutlineSquare.tga', 'Artwork/RouteAnchor.tga'])
        for entry in entries:
            path = addon / entry
            if not path.resolve().is_relative_to(addon.resolve()) or not path.is_file():
                raise ValueError(f'Invalid addon file: {entry}')
            paths.append((path, path.relative_to(root).as_posix()))
        if name in standalone:
            if not (root / 'LICENSE').is_file():
                raise ValueError('Missing LICENSE at the repository root')
            paths.append((root / 'LICENSE', f'{name}/LICENSE'))
            # Discovery carries Classic data from the GPL-3 CMaNGOS dump (Data/ClassicSeed.lua, since 0.1.10)
            if (root / 'NOTICE').is_file():
                paths.append((root / 'NOTICE', f'{name}/NOTICE'))
        # The core and the Quests module (its quest seed comes from the GPL-3 CMaNGOS dump) carry the license and the notice.
        if name in ('TitanGatheredForever', 'TitanGatheredForever_Quests', 'TitanGatheredForever_Instances'):
            for notice in ('LICENSE', 'NOTICE'):
                source = root / notice
                if not source.is_file():
                    raise ValueError(f'Missing {notice} at the repository root')
                paths.append((source, f'{name}/{notice}'))
    target.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path, arcname in sorted(set(paths), key=lambda pair: pair[1]):
            info = zipfile.ZipInfo(arcname, (2026, 11, 6, 0, 0, 0))
            info.external_attr = 0o100644 << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, path.read_bytes())
    return target


def stage_release(root, version, output=None):
    """Build a clean upload directory from manifest-allowlisted runtime files."""
    if not re.fullmatch(r'[0-9][a-zA-Z0-9.-]*', version):
        raise ValueError('Invalid release version')
    for name in collection_names(root):
        toc = (root / name / (name + '.toc')).read_text()
        if f'## Version: {version}\n' not in toc:
            raise ValueError(f'Version mismatch in {name}')
    target = output or release_dir(root, version)
    if target.is_symlink():
        raise ValueError('Release directory must not be a symlink')
    target.parent.mkdir(parents=True, exist_ok=True)
    modules = json.loads((root / 'catalogue/modules.json').read_text())
    records = [{'id': 'collection', 'label': 'Complete collection', 'type': 'collection',
                'file': f'TitanGatheredForever-{version}.zip', 'requires': ['Titan']},
               {'id': 'TitanGatheredForever', 'label': 'Shared core', 'type': 'core',
                'file': f'TitanGatheredForever-{version}-core.zip', 'requires': ['Titan']}]
    records.extend({'id': row['folder'], 'label': row['label'],
                    'type': 'profession' if row['kind'] == 'profession' else 'additional',
                    'file': f'{row["folder"]}-{version}.zip',
                    'requires': ['Titan', 'TitanGatheredForever'] +
                        (['TitanGatheredForever_AuctionItems'] if row['id'] == 'EquipAssistant' else [])}
                   for row in modules)
    labels = {row['folder']: row['label'] for row in standalone_modules(root)}
    for name in collection_standalone_names(root):
        records.append({'id': name, 'label': labels[name], 'type': 'additional',
                        'file': f'{name}-{module_version(root, name)}.zip',
                        'requires': ['Titan', 'TitanGatheredForever']})
    with tempfile.TemporaryDirectory(prefix='.release-', dir=target.parent) as directory:
        staged = Path(directory) / 'upload'
        staged.mkdir()
        for row in records:
            archive = staged / row['file']
            package(root, archive, addons=None if row['type'] == 'collection' else [row['id']])
            row['bytes'] = archive.stat().st_size
            row['sha256'] = hashlib.sha256(archive.read_bytes()).hexdigest()
        index = {'schema': 1, 'version': version, 'client': 'WoW Forever', 'interface': 16001,
                 'downloads': records}
        (staged / 'downloads.json').write_text(json.dumps(index, indent=2) + '\n')
        checksums = [hashlib.sha256(path.read_bytes()).hexdigest() + '  ' + path.name
                     for path in sorted(staged.iterdir())]
        (staged / 'SHA256SUMS').write_text('\n'.join(checksums) + '\n')
        copy_changelogs(root, version, staged)
        if target.exists():
            shutil.rmtree(target)
        staged.rename(target)
    return target


def stage_standalone_release(root, name, output=None):
    """Build the upload directory of one standalone module: its ZIP, downloads.json and SHA256SUMS."""
    rows = {row['folder']: row for row in standalone_modules(root)}
    if name not in rows:
        raise ValueError(f'Not a standalone module: {name}')
    toc = (root / name / (name + '.toc')).read_text()
    found = re.search(r'^## Version: ([0-9][a-zA-Z0-9.-]*)$', toc, re.M)
    if not found:
        raise ValueError(f'No version in {name}')
    version = found.group(1)
    target = output or standalone_target(root, name, version)
    if target.is_symlink():
        raise ValueError('Release directory must not be a symlink')
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.release-', dir=target.parent) as directory:
        staged = Path(directory) / 'upload'
        staged.mkdir()
        archive = staged / f'{name}-{version}.zip'
        package(root, archive, addons=[name])
        record = {'id': name, 'label': rows[name]['label'], 'type': rows[name]['kind'], 'file': archive.name,
                  'requires': ['Titan', 'TitanGatheredForever'], 'bytes': archive.stat().st_size,
                  'sha256': hashlib.sha256(archive.read_bytes()).hexdigest()}
        index = {'schema': 1, 'version': version, 'client': 'WoW Forever', 'interface': 16001, 'downloads': [record]}
        (staged / 'downloads.json').write_text(json.dumps(index, indent=2) + '\n')
        checksums = [hashlib.sha256(path.read_bytes()).hexdigest() + '  ' + path.name for path in sorted(staged.iterdir())]
        (staged / 'SHA256SUMS').write_text('\n'.join(checksums) + '\n')
        if target.exists():
            shutil.rmtree(target)
        staged.rename(target)
    return target


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--addon', help='Package only this addon folder; otherwise also build separate downloads.')
    parser.add_argument('--standalone', action='store_true',
                        help='Build only the standalone modules into dist/releases/<module>-<version>/.')
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    spec = importlib.util.spec_from_file_location('generate_catalog', root / 'tools/generate_catalog.py')
    generator = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(generator)
    generator.generate(root, check=True)
    if args.standalone:
        for name in standalone_names(root):
            print(stage_standalone_release(root, name))
        raise SystemExit(0)
    toc = (root / 'TitanGatheredForever/TitanGatheredForever.toc').read_text()
    version = re.search(r'^## Version: ([a-zA-Z0-9.-]+)$', toc, re.M).group(1)
    if args.addon:
        # one ZIP into the release folder of its version, with its own notes when written
        addon_version = module_version(root, args.addon) if args.addon in standalone_names(root) else version
        target = args.output or default_target(root, addon_version, args.addon)
        print(package(root, target, addons=[args.addon]))
        for changelog in copy_changelogs(root, addon_version, target.parent, addons=[args.addon]):
            print(changelog)
    else:
        print('Release folder: ' + str(stage_release(root, version, args.output)))
