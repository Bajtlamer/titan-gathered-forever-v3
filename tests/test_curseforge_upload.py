import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('curseforge_upload', ROOT / 'tools' / 'curseforge_upload.py')
upload = importlib.util.module_from_spec(spec)
spec.loader.exec_module(upload)


class UploadLedgerTests(unittest.TestCase):
    def test_a_file_that_was_sent_is_never_sent_again(self):
        with tempfile.TemporaryDirectory() as folder:
            ledger = Path(folder) / 'ledger.json'
            self.assertFalse(upload.already_sent(ledger, 1810955, 'a-0.5.151-core.zip'))
            upload.record_sent(ledger, 1810955, 'a-0.5.151-core.zip', 9777064)
            self.assertTrue(upload.already_sent(ledger, 1810955, 'a-0.5.151-core.zip'))
            self.assertFalse(upload.already_sent(ledger, 1811017, 'a-0.5.151-core.zip'))
            self.assertFalse(upload.already_sent(ledger, 1810955, 'a-0.5.152-core.zip'))
            self.assertEqual(json.loads(ledger.read_text())['1810955']['a-0.5.151-core.zip'], 9777064)

    def test_a_module_with_its_own_notes_gets_them_and_the_others_the_short_note(self):
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / 'release-notes').mkdir()
            (Path(folder) / 'release-notes' / 'ref-9.9.9-TitanGatheredForever_AuctionItems.md').write_text('Auction house notes')
            self.assertEqual(upload.changelog('TitanGatheredForever_AuctionItems', '9.9.9', 'core', root=folder), 'Auction house notes')
            self.assertIn('Version number aligned', upload.changelog('TitanGatheredForever_Mining', '9.9.9', 'core', root=folder))
            self.assertEqual(upload.changelog('TitanGatheredForever', '9.9.9', 'core', root=folder), 'core')
        self.assertIn('Auction house', upload.changelog('TitanGatheredForever_AuctionItems', '0.6.0', 'core'))


class UploadMetadataTests(unittest.TestCase):
    def test_display_names_read_like_the_projects(self):
        self.assertEqual(upload.display_name('TitanGatheredForever'), 'Titan Gathered Forever')
        self.assertEqual(upload.display_name('TitanGatheredForever_Quests'), 'Titan Gathered Forever: Quests')
        self.assertEqual(upload.display_name('TitanGatheredForever_EquipAssistant'), 'Titan Gathered Forever: Equip Assistant')

    def test_modules_require_the_core_and_equip_assistant_also_the_auction_house(self):
        self.assertIsNone(upload.relations('TitanGatheredForever'))
        self.assertEqual(upload.relations('TitanGatheredForever_Mining'),
                         {'projects': [{'slug': 'titan-gathered-forever', 'type': 'requiredDependency'}]})
        self.assertEqual(upload.relations('TitanGatheredForever_EquipAssistant'),
                         {'projects': [{'slug': 'titan-gathered-forever', 'type': 'requiredDependency'},
                                       {'slug': 'titan-gathered-forever-auction-items', 'type': 'requiredDependency'}]})

    def test_equip_assistant_has_its_project(self):
        self.assertEqual(upload.PROJECTS['TitanGatheredForever_EquipAssistant'],
                         (1848907, 'titan-gathered-forever-equip-assistant'))
        self.assertNotIn('TitanGatheredForever_EquipAssistant', upload.PENDING)


    def test_instances_has_its_project_and_requires_the_core(self):
        self.assertEqual(upload.PROJECTS['TitanGatheredForever_Instances'], (1873433, 'titan-gathered-forever-instances'))
        self.assertEqual(upload.display_name('TitanGatheredForever_Instances'), 'Titan Gathered Forever: Instances')
        self.assertEqual(upload.relations('TitanGatheredForever_Instances'),
                         {'projects': [{'slug': 'titan-gathered-forever', 'type': 'requiredDependency'}]})

    def test_groups_has_its_project_and_requires_the_core(self):
        # Created by the owner on 2026-12-27 (project 1909773).
        self.assertEqual(upload.PROJECTS['TitanGatheredForever_Groups'], (1909773, 'titan-gathered-forever-groups'))
        self.assertNotIn('TitanGatheredForever_Groups', upload.PENDING)
        self.assertEqual(upload.relations('TitanGatheredForever_Groups'),
                         {'projects': [{'slug': 'titan-gathered-forever', 'type': 'requiredDependency'}]})

    def test_discovery_has_its_project_and_requires_the_core(self):
        self.assertEqual(upload.PROJECTS['TitanGatheredForever_Discovery'], (1823303, 'titan-gathered-discovery'))
        self.assertEqual(upload.relations('TitanGatheredForever_Discovery'),
                         {'projects': [{'slug': 'titan-gathered-forever', 'type': 'requiredDependency'}]})


    def test_token_and_ledger_live_in_the_repository_curseforge_folder(self):
        self.assertEqual(upload.ENV, upload.ROOT / 'curseforge' / '.env')
        self.assertEqual(upload.LEDGER, upload.ROOT / 'curseforge' / 'ref-uploaded-files.json')


if __name__ == '__main__':
    unittest.main()
