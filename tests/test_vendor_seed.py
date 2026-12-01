"""The Classic vendor seed: which profession goods a vendor of each side sells, from the pinned CMaNGOS dump."""
import importlib.util
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('generate_vendor_seed', ROOT / 'tools/generate_vendor_seed.py')
seed = importlib.util.module_from_spec(spec)
spec.loader.exec_module(seed)

# Faction templates: 1 Alliance (player|alliance, enemies horde|monster), 2 Horde, 120 neutral, 14 hostile monster.
FACTIONS = {1: (3, 2, 12), 2: (5, 4, 10), 120: (0, 0, 0), 14: (8, 0, 1)}


def tables(vendors, goods, items=None, spawns=None, template_goods=()):
    creature_template = [{'Entry': str(e), 'Faction': str(f), 'VendorTemplateId': str(t)} for e, f, t in vendors]
    creature = [{'guid': str(i), 'id': str(e), 'map': str(m)} for i, (e, m) in enumerate(spawns or [(v[0], 0) for v in vendors])]
    npc_vendor = [{'entry': str(e), 'item': str(i), 'maxcount': str(c), 'condition_id': str(k)} for e, i, c, k in goods]
    npc_vendor_template = [{'entry': str(e), 'item': str(i), 'maxcount': str(c), 'condition_id': str(k)}
                           for e, i, c, k in template_goods]
    item_template = [{'entry': str(i), 'BuyPrice': str(p), 'RequiredReputationFaction': str(r)}
                     for i, p, r in (items or [(2320, 10, 0), (3371, 20, 0), (9999, 5, 0), (2880, 100, 0)])]
    return {'creature_template': creature_template, 'creature': creature, 'npc_vendor': npc_vendor,
            'npc_vendor_template': npc_vendor_template, 'item_template': item_template}


CATALOGUE = {2320, 3371, 2880}


class VendorSeedTest(unittest.TestCase):
    def test_side_of_a_faction_template(self):
        self.assertEqual(seed.side_mask(*FACTIONS[1]), 1)
        self.assertEqual(seed.side_mask(*FACTIONS[2]), 2)
        self.assertEqual(seed.side_mask(*FACTIONS[120]), 3)
        self.assertEqual(seed.side_mask(*FACTIONS[14]), 0)

    def test_alliance_horde_and_neutral_vendors(self):
        built = seed.build(tables([(10, 1, 0), (11, 2, 0), (12, 120, 0)],
                                  [(10, 2320, 0, 0), (11, 3371, 0, 0), (10, 2880, 0, 0), (11, 2880, 0, 0), (12, 3371, 0, 0)]),
                           FACTIONS, CATALOGUE)
        self.assertEqual(built, {2320: [1, 10], 3371: [3, 20], 2880: [3, 100]})

    def test_limited_conditional_reputation_foreign_and_unspawned_goods_are_left_out(self):
        built = seed.build(tables([(10, 1, 0), (13, 1, 0), (14, 14, 0)],
                                  [(10, 2320, 3, 0), (10, 3371, 0, 7), (10, 9999, 0, 0), (13, 2880, 0, 0),
                                   (14, 2320, 0, 0), (10, 2880, 0, 0)],
                                  items=[(2320, 10, 0), (3371, 20, 0), (9999, 5, 0), (2880, 100, 59)],
                                  spawns=[(10, 0), (13, 30), (14, 1)]),
                           FACTIONS, CATALOGUE)
        self.assertEqual(built, {})

    def test_vendor_template_goods_count(self):
        built = seed.build(tables([(10, 2, 55)], [], template_goods=[(55, 2320, 0, 0)]), FACTIONS, CATALOGUE)
        self.assertEqual(built, {2320: [2, 10]})


if __name__ == '__main__':
    unittest.main()
