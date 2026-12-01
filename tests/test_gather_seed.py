"""The Classic gathering seed: the Mining or Herbalism skill each ore and herb needs, from the pinned dump and Lock table."""
import importlib.util
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('generate_gather_seed', ROOT / 'tools/generate_gather_seed.py')
seed = importlib.util.module_from_spec(spec)
spec.loader.exec_module(seed)

# lock ID -> (lock type, skill): 2 herbalism, 3 mining
LOCKS = {10: (3, 245), 11: (3, 275), 12: (2, 0), 13: (2, 50), 14: (3, 65)}


def tables(objects, loot, spawns=None, references=()):
    gameobject_template = [{'entry': str(e), 'type': str(t), 'name': n, 'data0': str(lock), 'data1': str(l)}
                           for e, t, n, lock, l in objects]
    gameobject = [{'guid': str(i), 'id': str(e), 'map': str(m)}
                  for i, (e, m) in enumerate(spawns or [(o[0], 0) for o in objects])]
    def rows(entries):
        return [{'entry': str(r[0]), 'item': str(r[1]), 'ChanceOrQuestChance': str(r[2]),
                 'mincountOrRef': str(r[3] if len(r) > 3 else 1)} for r in entries]
    return {'gameobject_template': gameobject_template, 'gameobject': gameobject,
            'gameobject_loot_template': rows(loot), 'reference_loot_template': rows(references)}


class GatherSeedTest(unittest.TestCase):
    def test_an_item_lists_every_node_that_always_yields_it_with_the_skill(self):
        built = seed.build(tables([(1, 3, 'Small Thorium Vein', 10, 100), (2, 3, 'Rich Thorium Vein', 11, 101),
                                   (3, 3, 'Small Thorium Vein', 10, 100)],
                                  [(100, 10620, 100), (100, 7910, 0.8), (101, 10620, 100)]),
                           LOCKS, {10620, 7910})
        self.assertEqual(built, {10620: [[245, 'Small Thorium Vein', 'Mining'], [275, 'Rich Thorium Vein', 'Mining']]})

    def test_herbs_chance_drops_other_locks_unspawned_and_foreign_items_are_left_out(self):
        built = seed.build(tables([(4, 3, 'Peacebloom', 12, 200), (5, 3, 'Mageroyal', 13, 201), (6, 3, 'Chest', 99, 202),
                                   (7, 3, 'Tin Vein', 14, 203), (8, 10, 'Goober', 14, 203)],
                                  [(200, 2447, 100), (201, 785, 100), (201, 2452, 20), (202, 2447, 100), (203, 2771, 100),
                                   (203, 9999, 100)],
                                  spawns=[(4, 1), (5, 0), (6, 0), (7, 33), (8, 0)]),
                           LOCKS, {2447, 785, 2452, 2771})
        self.assertEqual(built, {2447: [[0, 'Peacebloom', 'Herbs']], 785: [[50, 'Mageroyal', 'Herbs']]})

    def test_an_item_reached_through_a_reference_that_always_drops_counts(self):
        built = seed.build(tables([(9, 3, 'Purple Lotus', 13, 300)], [(300, 8153, 10), (300, 12009, 100, -12009)],
                                  references=[(12009, 8831, 100), (12009, 8153, 5)]),
                           LOCKS, {8831, 8153})
        self.assertEqual(built, {8831: [[50, 'Purple Lotus', 'Herbs']]})


if __name__ == '__main__':
    unittest.main()
