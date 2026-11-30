import hashlib
import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('generate_quest_seed', ROOT / 'tools/generate_quest_seed.py')
gen = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gen)

FIXTURE = """-- fixture dump
CREATE TABLE `quest_template` (
  `entry` mediumint unsigned NOT NULL DEFAULT '0',
  `MinLevel` tinyint unsigned NOT NULL DEFAULT '0',
  `QuestLevel` smallint NOT NULL
) ENGINE=MyISAM;
INSERT INTO `quest_template` VALUES (7,5,6),(8,1,4),(9,10,12),(10,1,1);
CREATE TABLE `creature_questrelation` (
  `id` mediumint unsigned NOT NULL DEFAULT '0',
  `quest` mediumint unsigned NOT NULL DEFAULT '0'
) ENGINE=MyISAM;
INSERT INTO `creature_questrelation` VALUES (197,7),(197,8);
CREATE TABLE `creature_involvedrelation` (
  `id` mediumint unsigned NOT NULL DEFAULT '0',
  `quest` mediumint unsigned NOT NULL DEFAULT '0'
) ENGINE=MyISAM;
INSERT INTO `creature_involvedrelation` VALUES (198,7),(197,8),(300,9);
CREATE TABLE `gameobject_questrelation` (
  `id` mediumint unsigned NOT NULL DEFAULT '0',
  `quest` mediumint unsigned NOT NULL DEFAULT '0'
) ENGINE=MyISAM;
INSERT INTO `gameobject_questrelation` VALUES (55,9);
CREATE TABLE `gameobject_involvedrelation` (
  `id` mediumint unsigned NOT NULL DEFAULT '0',
  `quest` mediumint unsigned NOT NULL DEFAULT '0'
) ENGINE=MyISAM;
INSERT INTO `gameobject_involvedrelation` VALUES (56,8);
CREATE TABLE `creature_template` (
  `Entry` mediumint unsigned NOT NULL DEFAULT '0',
  `Name` char(100) NOT NULL DEFAULT ''
) ENGINE=MyISAM;
INSERT INTO `creature_template` VALUES (197,'Marshal McBride'),(198,'Deputy Willem'),(300,'Dungeon Boss'),(400,'Unrelated');
CREATE TABLE `creature` (
  `guid` int unsigned NOT NULL AUTO_INCREMENT,
  `id` mediumint unsigned NOT NULL DEFAULT '0',
  `map` smallint unsigned NOT NULL DEFAULT '0',
  `position_x` float NOT NULL DEFAULT '0',
  `position_y` float NOT NULL DEFAULT '0'
) ENGINE=MyISAM;
INSERT INTO `creature` VALUES (2,197,0,-8902.6,-162.6),(1,198,0,-8933.5,-136.5),(3,300,36,1,2),(4,400,0,5,5);
CREATE TABLE `gameobject_template` (
  `entry` mediumint unsigned NOT NULL DEFAULT '0',
  `name` varchar(100) NOT NULL DEFAULT ''
) ENGINE=MyISAM;
INSERT INTO `gameobject_template` VALUES (55,'Wanted Poster'),(56,'Old Chest');
CREATE TABLE `gameobject` (
  `guid` int unsigned NOT NULL AUTO_INCREMENT,
  `id` mediumint unsigned NOT NULL DEFAULT '0',
  `map` smallint unsigned NOT NULL DEFAULT '0',
  `position_x` float NOT NULL DEFAULT '0',
  `position_y` float NOT NULL DEFAULT '0'
) ENGINE=MyISAM;
INSERT INTO `gameobject` VALUES (1,55,1,10.5,20.25);
"""


class QuestSeedTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.dump = Path(self.directory.name) / 'dump.sql'
        self.dump.write_text(FIXTURE)
        self.quests, self.places = gen.build(gen.npc_seed.load_tables(self.dump, gen.TABLES))

    def test_quests_keep_level_givers_and_takers_with_objects_negative(self):
        self.assertEqual(self.quests[7], [6, 5, [197], [198]])
        self.assertEqual(self.quests[8], [4, 1, [197], [197, -56]])
        self.assertEqual(self.quests[9], [12, 10, [-55], [300]])
        self.assertNotIn(10, self.quests)                          # no giver and no taker

    def test_places_have_the_first_continent_spawn_or_only_the_name(self):
        self.assertEqual(self.places[198], {'n': 'Deputy Willem', 'm': 0, 'x': -8933.5, 'y': -136.5})
        self.assertEqual(self.places[300], {'n': 'Dungeon Boss'})  # instance spawn only
        self.assertEqual(self.places[-55], {'n': 'Wanted Poster', 'm': 1, 'x': 10.5, 'y': 20.25})
        self.assertEqual(self.places[-56], {'n': 'Old Chest'})
        self.assertNotIn(400, self.places)

    def test_render_and_check(self):
        source = json.loads((ROOT / 'catalogue/npc-seed-source.json').read_text())
        source['sha256'] = hashlib.sha256(self.dump.read_bytes()).hexdigest()
        output = Path(self.directory.name) / 'QuestSeed.lua'
        self.assertTrue(gen.generate(self.dump, source, output))
        text = output.read_text()
        self.assertIn('[7] = {6,5,{197},{198}},', text)
        self.assertIn('[-55] = {n="Wanted Poster",m=1,x=10.5,y=20.25},', text)
        self.assertTrue(gen.generate(self.dump, source, output, check=True))
        output.write_text(text + '-- stale\n')
        self.assertFalse(gen.generate(self.dump, source, output, check=True))

    def test_real_seed_header_matches_pinned_provenance(self):
        source = json.loads((ROOT / 'catalogue/npc-seed-source.json').read_text())
        seed = ROOT / 'TitanGatheredForever_Quests/QuestSeed.lua'
        self.assertTrue(seed.is_file())
        self.assertTrue(gen.npc_seed.header_matches(seed.read_text(), source))


if __name__ == '__main__':
    unittest.main()
