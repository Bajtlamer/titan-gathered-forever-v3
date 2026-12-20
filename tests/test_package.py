import importlib.util
import hashlib
import re
import json
import tempfile
import struct
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('packager', ROOT / 'tools/package.py')
packager = importlib.util.module_from_spec(spec)
spec.loader.exec_module(packager)


class PackageTests(unittest.TestCase):
    def test_each_standalone_addon_resolves_its_own_icon_without_core_artwork(self):
        with tempfile.TemporaryDirectory() as directory:
            for addon in packager.addon_names(ROOT):
                target = packager.package(ROOT, Path(directory) / (addon + '.zip'), addons=[addon])
                with zipfile.ZipFile(target) as archive:
                    manifest = archive.read(f'{addon}/{addon}.toc').decode()
                    texture = re.search(r'^## IconTexture: (.+)$', manifest, re.M).group(1)
                    self.assertEqual(texture, f'Interface\\AddOns\\{addon}\\Artwork\\AddonIcon')
                    raw = archive.read(texture.removeprefix('Interface\\AddOns\\').replace('\\', '/') + '.tga')
                    self.assertEqual(raw[2], 2, 'Use uncompressed true-color TGA')
                    self.assertEqual(struct.unpack_from('<HHB', raw, 12), (64, 64, 32))
                    self.assertEqual(len(raw), 18 + 64 * 64 * 4)
                    self.assertGreater(len(set(raw[18:])), 100, 'Texture must contain artwork')

    def test_discovery_is_part_of_the_complete_collection_with_the_core_version(self):
        self.assertEqual(packager.standalone_names(ROOT), ['TitanGatheredForever_Discovery'])
        self.assertEqual(packager.collection_standalone_names(ROOT), ['TitanGatheredForever_Discovery'])
        self.assertEqual(packager.module_version(ROOT, 'TitanGatheredForever_Discovery'),
                         packager.module_version(ROOT, 'TitanGatheredForever'))
        self.assertNotIn('TitanGatheredForever_Discovery', packager.addon_names(ROOT))
        self.assertIn('TitanGatheredForever_Discovery', packager.collection_names(ROOT))
        with tempfile.TemporaryDirectory() as directory:
            target = packager.package(ROOT, Path(directory) / 'collection.zip')
            with zipfile.ZipFile(target) as archive:
                self.assertTrue([name for name in archive.namelist() if name.startswith('TitanGatheredForever_Discovery/')])

    def test_the_standalone_module_package_holds_only_its_manifest_files_icon_and_license(self):
        name = 'TitanGatheredForever_Discovery'
        with tempfile.TemporaryDirectory() as directory:
            target = packager.package(ROOT, Path(directory) / 'discovery.zip', addons=[name])
            with zipfile.ZipFile(target) as archive:
                names = set(archive.namelist())
                manifest = archive.read(f'{name}/{name}.toc').decode()
                self.assertEqual({n.split('/')[0] for n in names}, {name})
                self.assertIn(f'{name}/Core/Main.lua', names)
                self.assertIn(f'{name}/Start.lua', names)
                self.assertIn(f'{name}/LICENSE', names)
                self.assertIn(f'{name}/NOTICE', names)              # Classic data from the GPL-3 dump since 0.1.10
                self.assertIn(f'{name}/Data/ClassicSeed.lua', names)
                self.assertFalse([n for n in names if n.startswith(f'{name}/tests') or n.endswith('.md') or n.endswith('.py')])
                self.assertIn('## Dependencies: TitanGatheredForever', manifest)
                self.assertRegex(manifest, r'(?m)^## Version: \d+\.\d+\.\d+$')
                self.assertEqual(re.search(r'^## IconTexture: (.+)$', manifest, re.M).group(1),
                                 f'Interface\\AddOns\\{name}\\Artwork\\AddonIcon')
                raw = archive.read(f'{name}/Artwork/AddonIcon.tga')
                self.assertEqual(struct.unpack_from('<HHB', raw, 12), (64, 64, 32))
                self.assertGreater(len(set(raw[18:])), 100)
                for line in manifest.splitlines():
                    if line.endswith('.lua'):
                        self.assertIn(f"{name}/{line.replace(chr(92), '/')}", names)

    def test_unknown_addons_are_still_refused(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(ValueError):
                packager.package(ROOT, Path(directory) / 'x.zip', addons=['TitanGatheredForever_Unknown'])

    def test_a_standalone_release_directory_has_the_zip_an_index_and_checksums(self):
        name = 'TitanGatheredForever_Discovery'
        with tempfile.TemporaryDirectory() as directory:
            target = packager.stage_standalone_release(ROOT, name, Path(directory) / 'release')
            version = re.search(r'^## Version: (\S+)$', (ROOT / name / f'{name}.toc').read_text(), re.M).group(1)
            archive = target / f'{name}-{version}.zip'
            self.assertTrue(archive.is_file())
            index = json.loads((target / 'downloads.json').read_text())
            self.assertEqual(index['version'], version)
            self.assertEqual(index['interface'], 16001)
            row = index['downloads'][0]
            self.assertEqual((row['id'], row['type'], row['file']), (name, 'diagnostic', archive.name))
            self.assertEqual(row['requires'], ['Titan', 'TitanGatheredForever'])
            self.assertEqual(row['sha256'], hashlib.sha256(archive.read_bytes()).hexdigest())
            self.assertEqual(row['bytes'], archive.stat().st_size)
            sums = (target / 'SHA256SUMS').read_text().splitlines()
            self.assertIn(f"{row['sha256']}  {archive.name}", sums)
            with self.assertRaises(ValueError):
                packager.stage_standalone_release(ROOT, 'TitanGatheredForever_Mining', Path(directory) / 'other')

    def test_the_standalone_artwork_is_complete_and_listed(self):
        folder = ROOT / 'artwork/v1/TitanGatheredForever_Discovery'
        for file, size in (('master.png', 2048), ('logo-1024.png', 1024), ('avatar-400.png', 400), ('icon-64.png', 64)):
            raw = (folder / file).read_bytes()
            self.assertEqual(raw[:8], b'\x89PNG\r\n\x1a\n')
            self.assertEqual(struct.unpack('>II', raw[16:24]), (size, size), file)
        self.assertEqual(struct.unpack_from('<HHB', (folder / 'Icon.tga').read_bytes(), 12), (64, 64, 32))
        index = json.loads((ROOT / 'artwork/index.json').read_text())
        self.assertIn('TitanGatheredForever_Discovery', index['addons'])
        prompts = json.loads((ROOT / 'artwork/v1/prompts.json').read_text())
        self.assertIn('TitanGatheredForever_Discovery', [row['folder'] for row in prompts['assets']])
        runtime = ROOT / 'TitanGatheredForever_Discovery/Artwork/AddonIcon.tga'
        self.assertTrue(runtime.is_file())

    def test_every_build_goes_to_the_one_release_folder_of_its_version(self):
        bundle = packager.default_target(ROOT, '0.2.0')
        core = packager.default_target(ROOT, '0.2.0', 'TitanGatheredForever')
        module = packager.default_target(ROOT, '0.2.0', 'TitanGatheredForever_Instances')
        self.assertNotEqual(bundle, core)
        self.assertEqual(bundle, ROOT / 'dist/releases/0.2.0/TitanGatheredForever-0.2.0.zip')
        self.assertEqual(core, ROOT / 'dist/releases/0.2.0/TitanGatheredForever-0.2.0-core.zip')
        self.assertEqual(module, ROOT / 'dist/releases/0.2.0/TitanGatheredForever_Instances-0.2.0.zip')
        self.assertEqual(packager.standalone_target(ROOT, 'TitanGatheredForever_Discovery', '0.1.10'),
                         ROOT / 'dist/releases/TitanGatheredForever_Discovery-0.1.10')

    def test_the_changelogs_are_copied_beside_the_zips(self):
        with tempfile.TemporaryDirectory() as directory:
            root, target = Path(directory) / 'root', Path(directory) / 'release'
            (root / 'release-notes').mkdir(parents=True); target.mkdir()
            (root / 'release-notes/ref-0.2.0.md').write_text('core notes')
            (root / 'release-notes/ref-0.2.0-TitanGatheredForever_Instances.md').write_text('instances notes')
            (root / 'release-notes/ref-0.2.1.md').write_text('another version')
            copied = packager.copy_changelogs(root, '0.2.0', target)
            self.assertEqual(sorted(p.name for p in copied), ['CHANGELOG-TitanGatheredForever_Instances.md', 'CHANGELOG.md'])
            self.assertEqual((target / 'CHANGELOG.md').read_text(), 'core notes')
            self.assertEqual((target / 'CHANGELOG-TitanGatheredForever_Instances.md').read_text(), 'instances notes')
            # one module only: its own notes
            other = Path(directory) / 'one'; other.mkdir()
            copied = packager.copy_changelogs(root, '0.2.0', other, addons=['TitanGatheredForever_Instances'])
            self.assertEqual([p.name for p in copied], ['CHANGELOG-TitanGatheredForever_Instances.md'])

    def test_package_contains_only_new_addon_and_manifest_dependencies(self):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / 'addon.zip'
            packager.package(ROOT, target)
            with zipfile.ZipFile(target) as archive:
                names = set(archive.namelist())
                self.assertIn('TitanGatheredForever/Core.lua', names)
                self.assertIn('TitanGatheredForever/Artwork/TitanOre.tga', names)
                self.assertNotIn('TitanGatheredForever/TitanGatheredForever.lua', names)
                self.assertFalse(any('.work' in name or name.startswith('catalogue/') for name in names))
                self.assertNotIn('TitanGatheredForever/Data/Items.lua', names)
                self.assertNotIn('TitanGatheredForever/Data/Recipes.lua', names)
                self.assertIn('TitanGatheredForever/Data/Metadata.lua', names)
                for module in json.loads((ROOT / 'catalogue/modules.json').read_text()):
                    folder = module['folder']
                    self.assertIn(f'{folder}/Data.lua', names)
                    module_toc = archive.read(f'{folder}/{folder}.toc').decode()
                    self.assertIn('## Dependencies: TitanGatheredForever\n', module_toc)
                manifest = archive.read('TitanGatheredForever/TitanGatheredForever.toc').decode()
                self.assertIn('## Interface: 16001', manifest)
                self.assertNotIn('## OptionalDeps:', manifest)   # no tie to Titan Panel: the AddOns list hung the core under it
                self.assertNotIn('## Dependencies:', manifest)
                self.assertIn('## SavedVariables: TitanGatheredForeverV3DB', manifest)
                for line in manifest.splitlines():
                    if line and not line.startswith('#'):
                        self.assertIn('TitanGatheredForever/' + line, names)

    def test_core_only_package_has_no_profession_database(self):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / 'core.zip'
            packager.package(ROOT, target, addons=['TitanGatheredForever'])
            with zipfile.ZipFile(target) as archive:
                self.assertTrue(all(name.startswith('TitanGatheredForever/') for name in archive.namelist()))
                self.assertNotIn('TitanGatheredForever/Data/Items.lua', archive.namelist())

    def test_core_package_carries_license_and_notice_but_professions_do_not(self):
        with tempfile.TemporaryDirectory() as directory:
            core = packager.package(ROOT, Path(directory) / 'core.zip', addons=['TitanGatheredForever'])
            with zipfile.ZipFile(core) as archive:
                names = archive.namelist()
                self.assertIn('TitanGatheredForever/LICENSE', names)
                self.assertIn('TitanGatheredForever/NOTICE', names)
                self.assertIn('TitanGatheredForever/Data/NpcSeed.lua', names)
                self.assertEqual(archive.read('TitanGatheredForever/LICENSE'), (ROOT / 'LICENSE').read_bytes())
                self.assertEqual(archive.read('TitanGatheredForever/NOTICE'), (ROOT / 'NOTICE').read_bytes())
            quests = packager.package(ROOT, Path(directory) / 'quests.zip', addons=['TitanGatheredForever_Quests'])
            with zipfile.ZipFile(quests) as archive:                # the quest seed is GPL-3 data
                self.assertIn('TitanGatheredForever_Quests/LICENSE', archive.namelist())
                self.assertIn('TitanGatheredForever_Quests/NOTICE', archive.namelist())
            mining = packager.package(ROOT, Path(directory) / 'mining.zip', addons=['TitanGatheredForever_Mining'])
            with zipfile.ZipFile(mining) as archive:
                self.assertFalse([name for name in archive.namelist() if name.endswith(('LICENSE', 'NOTICE'))])

    def test_single_profession_download_contains_only_that_optional_addon(self):
        with tempfile.TemporaryDirectory() as directory:
            target = Path(directory) / 'herbs.zip'
            packager.package(ROOT, target, addons=['TitanGatheredForever_Herbalism'])
            with zipfile.ZipFile(target) as archive:
                self.assertEqual(set(archive.namelist()), {
                    'TitanGatheredForever_Herbalism/Artwork/AddonIcon.tga',
                    'TitanGatheredForever_Herbalism/Data.lua', 'TitanGatheredForever_Herbalism/TitanGatheredForever_Herbalism.toc'})

    def test_package_is_deterministic(self):
        with tempfile.TemporaryDirectory() as directory:
            first, second = Path(directory) / 'a.zip', Path(directory) / 'b.zip'
            packager.package(ROOT, first)
            packager.package(ROOT, second)
            self.assertEqual(first.read_bytes(), second.read_bytes())

    def test_release_folder_contains_only_current_downloads_and_verified_metadata(self):
        with tempfile.TemporaryDirectory() as directory:
            version = re.search(r'^## Version: (.+)$', (ROOT / 'TitanGatheredForever/TitanGatheredForever.toc').read_text(), re.M).group(1)
            staging = packager.stage_release(ROOT, version, output=Path(directory) / 'release')
            files = {p.name for p in staging.iterdir() if not p.name.startswith('CHANGELOG')}
            self.assertEqual(len(files), 22)
            # the written notes of this version sit beside the downloads, outside the checksums
            notes = sorted((ROOT / 'release-notes').glob(f'ref-{version}-*.md'))
            for note in notes:
                folder = note.stem[len(f'ref-{version}-'):]
                self.assertEqual((staging / f'CHANGELOG-{folder}.md').read_text(), note.read_text())
            self.assertEqual((staging / 'CHANGELOG.md').is_file(), (ROOT / f'release-notes/ref-{version}.md').is_file())
            self.assertNotIn('CHANGELOG', (staging / 'SHA256SUMS').read_text())
            self.assertEqual(len([name for name in files if name.endswith('.zip')]), 20)
            index = json.loads((staging / 'downloads.json').read_text())
            self.assertEqual(index['version'], version)
            self.assertEqual(len(index['downloads']), 20)
            discovery = next(item for item in index['downloads'] if item['id'] == 'TitanGatheredForever_Discovery')
            self.assertEqual(discovery['file'], 'TitanGatheredForever_Discovery-' + packager.module_version(ROOT, 'TitanGatheredForever_Discovery') + '.zip')
            for item in index['downloads']:
                path = staging / item['file']
                self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), item['sha256'])
                self.assertEqual(path.stat().st_size, item['bytes'])
                self.assertIn('Titan', item['requires'])
                if item['type'] not in ('core', 'collection'):
                    self.assertIn('TitanGatheredForever', item['requires'])
            equip = next(item for item in index['downloads'] if item['id'] == 'TitanGatheredForever_EquipAssistant')
            self.assertIn('TitanGatheredForever_AuctionItems', equip['requires'])
            for line in (staging / 'SHA256SUMS').read_text().splitlines():
                digest, name = line.split('  ', 1)
                self.assertEqual(hashlib.sha256((staging / name).read_bytes()).hexdigest(), digest)

    def test_catalogue_inputs_are_separate_from_runtime_data(self):
        self.assertTrue((ROOT / 'catalogue/forever-recipes.json').is_file())
        self.assertEqual(list((ROOT / 'TitanGatheredForever/Data').glob('*.json')), [])


if __name__ == '__main__':
    unittest.main()
