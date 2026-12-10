#!/usr/bin/env python3
"""Read Discovery saved variables, merge several contributors and compare them with the catalogue files and Classic.

The baseline is what the game module compares with: the catalogue files and the NPC seed, the Classic data of the
Discovery module (creatures with their rank, objects, items, vendor goods, Classic Era maps and areas) and the quest
database of the Quests module.

The saved files are read as data only: a small parser accepts Lua table literals and nothing else, so a file can never
run code. Nothing is downloaded and nothing in the game or the catalogue is changed. The report lists observations with
their evidence; adding anything to catalogue/ stays a manual, reviewed step.
"""
import argparse
import functools
import hashlib
import json
import re
import sys
import tempfile
import zlib
from pathlib import Path

CATEGORIES = ('loot', 'npcs', 'vendors', 'entities', 'quests', 'areas', 'skills', 'recipes', 'maps')
SCHEMA = 1
VARIABLE = 'TitanGatheredForeverDiscoveryDB'
PROFESSIONS = ('Alchemy', 'Blacksmithing', 'Enchanting', 'Engineering', 'Herbalism', 'Leatherworking', 'Mining',
               'Skinning', 'Tailoring', 'Cooking', 'Fishing', 'First Aid')
MAX_BYTES = 1 << 30
MAX_DEPTH = 64
NOTE = 'These are unverified observations, not catalogue facts. Adding anything to the catalogue is a manual, reviewed step.'


# ---------------------------------------------------------------------------------------------------------------------
# A parser for Lua table literals (saved variables). It accepts data and nothing else.

NUMBER = re.compile(r'-?(?:0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)')
IDENT = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
ESCAPES = {'n': '\n', 't': '\t', 'r': '\r', 'a': '\a', 'b': '\b', 'f': '\f', 'v': '\v', '\\': '\\', '"': '"', "'": "'", '\n': '\n'}


class Parser:
    def __init__(self, text):
        self.text, self.pos, self.size = text, 0, len(text)

    def fail(self, message):
        raise ValueError(f'Invalid Lua data: {message} at offset {self.pos}')

    def skip(self):
        text = self.text
        while self.pos < self.size:
            char = text[self.pos]
            if char in ' \t\r\n':
                self.pos += 1
            elif text.startswith('--', self.pos):
                block = re.match(r'--\[(=*)\[', text[self.pos:self.pos + 40])
                if block:
                    end = text.find(']' + block.group(1) + ']', self.pos)
                    if end < 0:
                        self.fail('unterminated comment')
                    self.pos = end + len(block.group(1)) + 2
                else:
                    newline = text.find('\n', self.pos)
                    self.pos = self.size if newline < 0 else newline + 1
            else:
                return

    def expect(self, char):
        self.skip()
        if self.pos >= self.size or self.text[self.pos] != char:
            self.fail(f'expected {char!r}')
        self.pos += 1

    def string(self):
        quote, out = self.text[self.pos], bytearray()
        self.pos += 1
        while self.pos < self.size:
            char = self.text[self.pos]
            if char == quote:
                self.pos += 1
                return out.decode('utf-8', 'surrogateescape')
            if char == '\\':
                self.pos += 1
                if self.pos >= self.size:
                    break
                escaped = self.text[self.pos]
                digits = re.match(r'\d{1,3}', self.text[self.pos:self.pos + 3])
                if digits:
                    code = int(digits.group(0))
                    if code > 255:
                        self.fail('invalid escape')
                    out.append(code)
                    self.pos += len(digits.group(0))
                    continue
                if escaped not in ESCAPES:
                    self.fail('invalid escape')
                out += ESCAPES[escaped].encode()
                self.pos += 1
                continue
            out += char.encode('utf-8', 'surrogateescape')
            self.pos += 1
        self.fail('unterminated string')

    def number(self):
        match = NUMBER.match(self.text, self.pos)
        if not match:
            self.fail('invalid number')
        self.pos = match.end()
        raw = match.group(0)
        if re.fullmatch(r'-?0[xX][0-9a-fA-F]+', raw):
            return int(raw, 16)
        if re.fullmatch(r'-?\d+', raw):
            return int(raw)
        return float(raw)

    def value(self, depth):
        self.skip()
        if self.pos >= self.size:
            self.fail('missing value')
        char = self.text[self.pos]
        if char == '{':
            return self.table(depth + 1)
        if char in '"\'':
            return self.string()
        if char in '-.0123456789':
            return self.number()
        match = IDENT.match(self.text, self.pos)
        if match and match.group(0) in ('true', 'false', 'nil'):
            self.pos = match.end()
            return {'true': True, 'false': False, 'nil': None}[match.group(0)]
        self.fail('only literals are allowed')

    def table(self, depth):
        if depth > MAX_DEPTH:
            self.fail('nesting is too deep')
        self.pos += 1
        result, index = {}, 1
        while True:
            self.skip()
            if self.pos >= self.size:
                self.fail('unterminated table')
            char = self.text[self.pos]
            if char == '}':
                self.pos += 1
                return result
            if char == '[':
                self.pos += 1
                key = self.value(depth)
                self.expect(']')
                self.expect('=')
                value = self.value(depth)
                if key is None:
                    self.fail('nil key')
                if value is not None:
                    result[key] = value
            else:
                match = IDENT.match(self.text, self.pos)
                after = self.text[match.end():].lstrip(' \t\r\n') if match else ''
                if match and after.startswith('=') and not after.startswith('=='):
                    self.pos = match.end()
                    self.expect('=')
                    value = self.value(depth)
                    if value is not None:
                        result[match.group(0)] = value
                else:
                    value = self.value(depth)
                    if value is not None:
                        result[index] = value
                    index += 1
            self.skip()
            if self.pos < self.size and self.text[self.pos] in ',;':
                self.pos += 1


def parse_lua(text):
    """The assignments of a saved variables file as a dict of Python values (tables become dicts)."""
    parser = Parser(text)
    result = {}
    while True:
        parser.skip()
        if parser.pos >= parser.size:
            return result
        match = re.compile(r'[A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*').match(text, parser.pos)
        if not match:
            parser.fail('expected a variable name')
        parser.pos = match.end()
        parser.expect('=')
        result[match.group(0)] = parser.value(0)


def to_lists(value):
    if not isinstance(value, dict):
        return value
    converted = {key: to_lists(inner) for key, inner in value.items()}
    if converted and all(isinstance(key, int) for key in converted) and sorted(converted) == list(range(1, len(converted) + 1)):
        return [converted[key] for key in range(1, len(converted) + 1)]
    return converted


def parse_seed(text):
    """The NPC table of the generated Data/NpcSeed.lua: ID to record, with lists for sequences."""
    marker = text.find('ns.NpcSeed')
    if marker < 0:
        raise ValueError('The NPC seed file has no ns.NpcSeed table')
    parser = Parser(text)
    parser.pos = marker + len('ns.NpcSeed')
    parser.expect('=')
    seed = parser.value(0)
    npcs = seed.get('npcs') if isinstance(seed, dict) else None
    if not isinstance(npcs, dict):
        raise ValueError('The NPC seed has no npcs table')
    return {key: to_lists(value) for key, value in npcs.items()}


def parse_classic(text):
    """The Classic baseline of Data/ClassicSeed.lua: its blocks add(seed.<name>, (function() return {...} end)()) are
    table literals read with the data parser, nothing is run."""
    seed = {name: {} for name in ('creatures', 'objects', 'items', 'vendors', 'maps', 'areas')}
    for match in re.finditer(r'add\(seed\.(\w+), \(function\(\) return ', text):
        name = match.group(1)
        if name not in seed:
            raise ValueError(f'The Classic seed has an unknown table {name}')
        parser = Parser(text)
        parser.pos = match.end()
        block = parser.value(0)
        if not isinstance(block, dict):
            raise ValueError('A Classic seed block is not a table')
        seed[name].update({key: to_lists(value) for key, value in block.items()})
    build = re.search(r'clientBuild = "([^"]+)"', text)
    seed['clientBuild'] = build.group(1) if build else None
    return seed


def parse_quest_seed(text):
    """The quests of the Quests module (QuestSeed.lua): ID to [level, minimum level, givers, takers]."""
    marker = text.find('ns.QuestSeed')
    if marker < 0:
        raise ValueError('The quest seed file has no ns.QuestSeed table')
    parser = Parser(text)
    parser.pos = marker + len('ns.QuestSeed')
    parser.expect('=')
    seed = parser.value(0)
    quests = seed.get('quests') if isinstance(seed, dict) else None
    if not isinstance(quests, dict):
        raise ValueError('The quest seed has no quests table')
    return {key: to_lists(value) for key, value in quests.items()}


# ---------------------------------------------------------------------------------------------------------------------
# Checksums, written exactly like the module does (see ref-discovery-data-format.md).

def lua_string(value):
    out = ['"']
    for char in value:
        if char == '"':
            out.append('\\"')
        elif char == '\\':
            out.append('\\\\')
        elif char == '\n':
            out.append('\\\n')
        elif char == '\r':
            out.append('\\r')
        elif char == '\0':
            out.append('\\000')
        else:
            out.append(char)
    out.append('"')
    return ''.join(out)


def lua_text(value):
    if isinstance(value, bool):
        return 'true' if value else 'false'
    if isinstance(value, (int, float)):
        return '%.14g' % value
    return str(value)


def lua_less(a, b):
    numeric = lambda v: isinstance(v, (int, float)) and not isinstance(v, bool)
    if (numeric(a) and numeric(b)) or (isinstance(a, str) and isinstance(b, str)):
        return a < b
    return lua_text(a) < lua_text(b)


def sorted_keys(mapping):
    def compare(a, b):
        return -1 if lua_less(a, b) else (1 if lua_less(b, a) else 0)
    return sorted(mapping, key=functools.cmp_to_key(compare))


def canonical(value):
    if isinstance(value, dict):
        return '{' + ''.join(canonical(key) + '=' + canonical(value[key]) + ',' for key in sorted_keys(value)) + '}'
    if isinstance(value, str):
        return lua_string(value)
    return lua_text(value)


def adler32_hex(data):
    return '%08x' % (zlib.adler32(data) & 0xffffffff)


def category_checksum(bucket):
    text = ''.join(canonical(key) + '=' + canonical(bucket[key]) + ';' for key in sorted_keys(bucket))
    return adler32_hex(text.encode('utf-8', 'surrogateescape'))


def total_checksum(checksums):
    return adler32_hex(','.join(checksums[category] for category in CATEGORIES).encode())


# ---------------------------------------------------------------------------------------------------------------------
# Reading a contribution.

def walk_strings(value, visit, path=''):
    if isinstance(value, str):
        visit(value, path)
    elif isinstance(value, dict):
        for key in sorted_keys(value):
            child = f'{path}/{key}'
            if isinstance(key, str):
                visit(key, child)
            walk_strings(value[key], visit, child)


def load_contribution(path, label=None):
    path = Path(path)
    if path.stat().st_size > MAX_BYTES:
        raise ValueError(f'{path.name} is too large')
    label = label or path.stem
    try:
        parsed = parse_lua(path.read_text(encoding='utf-8', errors='surrogateescape'))
    except ValueError as error:
        raise ValueError(f'{path.name}: {error}')
    db = parsed.get(VARIABLE)
    if not isinstance(db, dict):
        raise ValueError(f'{path.name} has no {VARIABLE} table')
    meta, consent, data = db.get('meta'), db.get('consent'), db.get('data')
    if not isinstance(meta, dict) or type(meta.get('schemaVersion')) is not int:
        raise ValueError(f'{path.name} has no schema version')
    if meta['schemaVersion'] > SCHEMA:
        raise ValueError(f'{path.name} was written by a newer schema ({meta["schemaVersion"]}); update this tool')
    if not isinstance(data, dict):
        raise ValueError(f'{path.name} has no data table')
    if not isinstance(consent, dict) or consent.get('accepted') is not True:
        raise ValueError(f'{path.name} holds data without an accepted notice; it is not used')
    for category in CATEGORIES:
        if not isinstance(data.get(category), dict):
            data[category] = {}
    offenders = []

    def visit(text, where):
        if re.search(r'Player-\d', text) or re.match(r'Pet-\d', text):
            offenders.append(where)

    for category in CATEGORIES:
        walk_strings(data[category], visit, category)
    if offenders:
        raise ValueError(f'{path.name} contains private values (player or pet GUIDs), first at {offenders[0]}; it is not used')
    warnings, stamp = [], 'none'
    export = db.get('export')
    if isinstance(export, dict) and isinstance(export.get('checksums'), dict):
        checksums = {category: category_checksum(data[category]) for category in CATEGORIES}
        if checksums == export['checksums'] and total_checksum(checksums) == export.get('checksum'):
            stamp = 'verified'
        else:
            stamp = 'changed since the export'
            warnings.append(f'{label}: the data changed since the export, or the saved numbers differ in the last digits')
    builds = sorted({str(key) for key in (meta.get('builds') or {})})
    return {
        'label': label, 'db': db, 'moduleVersion': meta.get('moduleVersion'), 'schemaVersion': meta['schemaVersion'],
        'builds': builds, 'client': meta.get('client') if isinstance(meta.get('client'), dict) else {},
        'records': sum(len(data[category]) for category in CATEGORIES), 'stamp': stamp, 'warnings': warnings,
    }


# ---------------------------------------------------------------------------------------------------------------------
# Merging several contributions.

COUNT_TOP = {'seen', 'offered', 'taken', 'unsourced', 'accepted', 'turnedIn', 'scans'}
COUNT_PATTERNS = (re.compile(r'^(services|sources|areas|lootSources)/[^/]+$'), re.compile(r'^goods/[^/]+/seen$'))
NEAR, MAX_POSITIONS = 0.01, 5


def is_count(path):
    return path in COUNT_TOP or any(pattern.match(path) for pattern in COUNT_PATTERNS)


def union_positions(values):
    positions = []
    for table in values:
        for key in sorted_keys(table):
            spot = table[key]
            if not isinstance(spot, dict):
                continue
            if any(known['mapID'] == spot.get('mapID') and abs(known['x'] - spot['x']) < NEAR and abs(known['y'] - spot['y']) < NEAR
                   for known in positions):
                continue
            if len(positions) < MAX_POSITIONS:
                positions.append(spot)
    return {index + 1: spot for index, spot in enumerate(positions)}


def merge_dicts(dicts, path, conflicts):
    merged = {}
    keys = {}
    for table in dicts:
        for key in table:
            keys[key] = None
    for key in sorted_keys(keys):
        values = [table[key] for table in dicts if key in table]
        where = f'{path}/{key}' if path else str(key)
        if not path and key in ('firstBuild', 'lastBuild'):
            continue
        if all(isinstance(value, dict) for value in values):
            if key == 'positions' and not path:
                merged[key] = union_positions(values)
            else:
                merged[key] = merge_dicts(values, where, conflicts)
        elif is_count(where) and all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in values):
            merged[key] = sum(values)
        elif not path and key == 'first' and all(isinstance(v, (int, float)) for v in values):
            merged[key] = min(values)
        elif not path and key == 'last' and all(isinstance(v, (int, float)) for v in values):
            merged[key] = max(values)
        else:
            counts = {}
            for value in values:
                text = json.dumps(value, sort_keys=True, default=str)
                counts[text] = counts.get(text, 0) + 1
            best = max(counts, key=lambda text: counts[text])
            first_best = next(text for text in counts if counts[text] == counts[best])
            merged[key] = next(value for value in values if json.dumps(value, sort_keys=True, default=str) == first_best)
            if len(counts) > 1:
                conflicts.append({'path': where, 'values': counts})
    return merged


def merge(contributions):
    """category -> key -> {fields, conflicts, contributors, builds}; contributors are used in label order."""
    ordered = sorted(contributions, key=lambda item: item['label'])
    result = {}
    for category in CATEGORIES:
        keys = {}
        for contribution in ordered:
            for key in contribution['db']['data'].get(category, {}):
                keys[key] = None
        merged = {}
        for key in sorted_keys(keys):
            sources = [(c['label'], c['db']['data'][category][key]) for c in ordered if key in c['db']['data'].get(category, {})]
            records = [record for _, record in sources if isinstance(record, dict)]
            conflicts = []
            builds = sorted({str(record[name]) for record in records for name in ('firstBuild', 'lastBuild') if name in record})
            merged[key] = {'fields': merge_dicts(records, '', conflicts), 'conflicts': sorted(conflicts, key=lambda c: c['path']),
                           'contributors': [label for label, _ in sources], 'builds': builds}
        result[category] = merged
    return result


# ---------------------------------------------------------------------------------------------------------------------
# The baseline: the catalogue files of the repository.

def normalize(name):
    return re.sub(r'\s+', '', str(name)).lower()


class Baseline:
    FILES = ('catalogue/forever-recipes.json', 'catalogue/verified-recipes.json', 'catalogue/legacy-items.json',
             'catalogue/module-membership.json', 'TitanGatheredForever/Data/NpcSeed.lua',
             'TitanGatheredForever_Discovery/Data/ClassicSeed.lua', 'TitanGatheredForever_Quests/QuestSeed.lua')

    def __init__(self, root):
        root = Path(root)
        self.hashes = {}
        for relative in self.FILES:
            path = root / relative
            if not path.is_file():
                raise ValueError(f'Baseline file is missing: {relative}')
            self.hashes[relative] = hashlib.sha256(path.read_bytes()).hexdigest()
        read = lambda name: json.loads((root / name).read_text(encoding='utf-8'))
        self.recipes = {}
        for recipe in read('catalogue/forever-recipes.json')['recipes'] + read('catalogue/verified-recipes.json'):
            self.recipes[recipe['spellID']] = recipe
        self.legacy_names = {row['itemID']: row['name'] for row in read('catalogue/legacy-items.json')}
        self.gatherable = set(self.legacy_names) | {row['itemID'] for row in read('catalogue/module-membership.json')}
        self.items = set(self.gatherable)
        self.recipe_professions = {normalize(r['profession']) for r in self.recipes.values() if r.get('profession')}
        for recipe in self.recipes.values():
            if recipe.get('outputItemID'):
                self.items.add(recipe['outputItemID'])
            self.items.update(reagent['itemID'] for reagent in recipe.get('reagents', []))
        self.seed = parse_seed((root / 'TitanGatheredForever/Data/NpcSeed.lua').read_text(encoding='utf-8'))
        # what Classic already had: the module's Classic data and the quest database of the Quests module
        self.classic = parse_classic((root / 'TitanGatheredForever_Discovery/Data/ClassicSeed.lua').read_text(encoding='utf-8'))
        self.quests = parse_quest_seed((root / 'TitanGatheredForever_Quests/QuestSeed.lua').read_text(encoding='utf-8'))


def classify_loot(key, fields, baseline):
    if key not in baseline.items:
        classic = baseline.classic['items'].get(key)
        if classic is None:
            return 'new', "Not in the Classic item data: an item of WoW Forever's own.", []
        name = fields.get('name')
        if isinstance(name, str) and name != classic[0] and not name.startswith(classic[0] + ' of '):
            return 'different', 'The name differs from the Classic item data.', [{'field': 'name', 'baseline': classic[0], 'observed': name}]
        return 'unchanged', 'A Classic item, outside the material catalogue.', []
    name, legacy = fields.get('name'), baseline.legacy_names.get(key)
    if isinstance(name, str) and legacy and name != legacy:
        return 'different', 'The name differs from the legacy item list.', [{'field': 'name', 'baseline': legacy, 'observed': name}]
    return 'unchanged', 'In the catalogue files.', []


NO_CLASSIC_RECIPES = {'skinning', 'fishing', 'herbalism'}
PLACEHOLDER_NAMES = {'Unknown'}


def real_name(name):
    """The client names a unit it cannot describe "Unknown": that is no name and is never compared."""
    return name if isinstance(name, str) and name and name not in PLACEHOLDER_NAMES else None


def classify_recipe(key, fields, baseline):
    base = baseline.recipes.get(key)
    if base is None:
        profession = fields.get('profession')
        if isinstance(profession, str) and normalize(profession) in NO_CLASSIC_RECIPES:
            return 'new', "Classic had no recipes for this profession: one of WoW Forever's own.", []
        if isinstance(profession, str) and normalize(profession) not in baseline.recipe_professions:
            return 'unbaselined', 'The catalogue has no recipe book for this profession (not covered or not installed).', []
        return 'new', 'Not in the recipe book of the installed profession module.', []
    details = []
    profession = fields.get('profession')
    if profession and base.get('profession') and normalize(profession) != normalize(base['profession']):
        details.append({'field': 'profession', 'baseline': base['profession'], 'observed': profession})
    output = fields.get('outputItemID')
    if output is not None and base.get('outputItemID') is not None and output != base['outputItemID']:
        details.append({'field': 'output', 'baseline': base['outputItemID'], 'observed': output})
    observed = to_lists(fields.get('reagents') or {})
    if observed and base.get('reagents'):
        base_pairs = {(r['itemID'], r['quantity']) for r in base['reagents']}
        slots = []
        for slot in observed:
            items = to_lists(slot.get('items') or {})
            slots.append((slot.get('quantity'), items if isinstance(items, list) else []))
        observed_pairs = {(item, quantity) for quantity, items in slots for item in items}
        unmatched_slot = any(not any((item, quantity) in base_pairs for item in items) for quantity, items in slots)
        if base_pairs - observed_pairs or unmatched_slot:
            details.append({'field': 'reagent', 'baseline': sorted(base_pairs), 'observed': sorted(observed_pairs)})
    if details:
        return 'different', 'The profession, the product or the reagents differ from the catalogue.', details
    return 'unchanged', 'In the recipe book of the installed profession module.', []


RANKS = {'normal': 0, 'elite': 1, 'rareelite': 2, 'worldboss': 3, 'rare': 4}
RANK_NAMES = {value: name for name, value in RANKS.items()}


def within_discount(observed, base):
    """A price or cost may be lower than the baseline by the reputation discount (up to 20 percent), never higher."""
    return base * 0.8 - 0.5 <= observed <= base * 1.001


SUMMON_FAMILIES = {'Imp', 'Voidwalker', 'Succubus', 'Felhunter', 'Felguard'}


def summoned(fields, classic_name):
    """Totems, wards, minions and warlock demons take the level of whoever summons them."""
    if fields.get('creatureType') == 'Totem' or fields.get('family') in SUMMON_FAMILIES:
        return True
    for name in (fields.get('name'), classic_name):
        if isinstance(name, str) and ('Totem' in name or name.endswith(' Minion') or name.endswith(' Ward')):
            return True
    return False


def classify_classic_creature(key, fields, baseline):
    classic = baseline.classic['creatures'].get(key)
    classification = fields.get('classification')
    if classic is None:
        if classification in ('rare', 'rareelite'):
            return 'new', "A rare NPC that is not in the Classic creature data: one of WoW Forever's own.", []
        return 'new', "Not in the Classic creature data: an NPC of WoW Forever's own.", []
    details = []
    name = real_name(fields.get('name'))
    if name and name != classic[0]:
        details.append({'field': 'name', 'baseline': classic[0], 'observed': name})
    low, high = classic[1], classic[2]
    minimum, maximum = fields.get('minLevel'), fields.get('maxLevel')
    if isinstance(minimum, (int, float)) and low and high and low > 0 and high > 0 and not summoned(fields, classic[0]):
        maximum = maximum if isinstance(maximum, (int, float)) else minimum
        if minimum < low or maximum > high:
            details.append({'field': 'level', 'baseline': str(low) if low == high else f'{low}-{high}',
                            'observed': str(minimum) if minimum == maximum else f'{minimum}-{maximum}'})
    rank = RANKS.get(classification)
    classic_rank = classic[3] if len(classic) > 3 else 0
    if rank is not None and rank != classic_rank:
        details.append({'field': 'rank', 'baseline': RANK_NAMES[classic_rank], 'observed': classification})
    if details:
        return 'different', 'The name, the level or the rank (rare, elite) differs from the Classic creature data.', details
    return 'unchanged', 'In the Classic creature data.', []


def classify_npc(key, fields, baseline):
    seed = baseline.seed.get(key)
    if not seed:
        return classify_classic_creature(key, fields, baseline)
    name = real_name(fields.get('name'))
    if name and seed.get('n') and name != seed['n']:
        return 'different', 'The name differs from the seed.', [{'field': 'name', 'baseline': seed['n'], 'observed': name}]
    return 'unchanged', 'In the NPC seed.', []


def classify_vendor(key, fields, baseline):
    goods, taught = fields.get('goods') or {}, fields.get('taught') or {}
    seed = baseline.seed.get(key)
    if not seed and goods:
        return classic_goods(key, goods, baseline)
    if not seed:
        if any(row.get('skillName') in PROFESSIONS for row in taught.values() if isinstance(row, dict)):
            return 'new', 'A profession trainer that is not in the NPC seed.', []
        return 'unbaselined', 'Goods and lessons of this NPC have no baseline in the seed.', []
    details = []
    if seed.get('v') and goods:
        for row in seed['v']:
            item = goods.get(row[0])
            if item is None:
                details.append({'field': 'notOffered', 'itemID': row[0]})
            elif row[2] and row[2] > 0 and item.get('price') and not within_discount(item['price'], row[2]):
                details.append({'field': 'price', 'itemID': row[0], 'baseline': row[2], 'observed': item['price']})
    if seed.get('t') and taught:
        by_name = {row[1]: row for row in seed['t']}
        for name in sorted_keys(taught):
            row, seeded = taught[name], by_name.get(name)
            if seeded is None:
                if row.get('skillName') in PROFESSIONS:
                    details.append({'field': 'notInSeed', 'name': name})
            else:
                base = seeded[2]
                if row.get('cost') is not None and row['cost'] != base and not (
                        isinstance(base, (int, float)) and base > 0 and within_discount(row['cost'], base)):
                    details.append({'field': 'cost', 'name': name, 'baseline': seeded[2], 'observed': row['cost']})
                if row.get('skillRank') and seeded[3] > 0 and row['skillRank'] != seeded[3]:
                    details.append({'field': 'skill', 'name': name, 'baseline': seeded[3], 'observed': row['skillRank']})
        for row in seed['t']:
            if row[1] not in taught:
                details.append({'field': 'notTaught', 'name': row[1]})
    if details:
        return 'different', 'Goods or lessons differ from the NPC seed.', details
    return 'unchanged', 'Equal to the NPC seed in everything compared.', []


def classic_goods(key, goods, baseline):
    """Goods against what the NPC sells in the Classic data, as the module compares them."""
    listed = baseline.classic['vendors'].get(key)
    if listed is None:
        return 'new', "Sells goods, but sells nothing in the Classic data: a vendor of WoW Forever's own.", []
    details, sold = [], set()
    for entry in listed:
        sold.add(abs(entry))
        if entry > 0 and entry not in goods:
            details.append({'field': 'notOfferedClassic', 'itemID': entry})
    for item_id in sorted_keys(goods):
        if item_id not in sold:
            details.append({'field': 'notInClassic', 'itemID': item_id})
        item, classic = goods[item_id], baseline.classic['items'].get(item_id)
        base = classic[1] if classic else None
        price = item.get('price') if isinstance(item, dict) else None
        if price and base and base > 0:
            unit = base / (classic[2] if len(classic) > 2 else 1)
            stack = item.get('stack') if isinstance(item.get('stack'), (int, float)) and item.get('stack') > 0 else 1
            seen = price / stack
            if not within_discount(seen, unit):
                details.append({'field': 'classicPrice', 'itemID': item_id, 'baseline': base, 'observed': price})
    if details:
        return 'different', 'The goods differ from the Classic data.', details
    return 'unchanged', 'Sells what it sold in the Classic data, at Classic prices.', []


def seed_id(key):
    match = re.match(r'^([A-Za-z]+):(\d+)$', key) if isinstance(key, str) else None
    if not match:
        return None
    return -int(match.group(2)) if match.group(1) == 'GameObject' else int(match.group(2))


def classify_quest(key, fields, baseline):
    seed = baseline.quests.get(key)
    if seed is None:
        return 'new', "Not in the Classic quest database: a quest of WoW Forever's own.", []
    details = []
    for field, slot in (('giver', 2), ('taker', 3)):
        observed = seed_id(fields.get(field))
        listed = seed[slot] if len(seed) > slot and isinstance(seed[slot], list) else []
        if observed is not None and listed and observed not in listed:
            details.append({'field': field, 'baseline': listed, 'observed': fields.get(field)})
    if details:
        return 'different', 'The giver or the taker differs from the Classic quest database.', details
    return 'unchanged', 'In the Classic quest database, with the same giver and taker as far as observed.', []


def classify_entity(key, fields, baseline):
    match = re.match(r'^GameObject:(\d+)$', key) if isinstance(key, str) else None
    if not match:
        return classify_unbaselined(key, fields, baseline)
    classic = baseline.classic['objects'].get(int(match.group(1)))
    if classic is None:
        return 'new', "Not in the Classic object data: an object of WoW Forever's own.", []
    name = fields.get('name')
    if isinstance(name, str) and name != classic:
        return 'different', 'The name differs from the Classic object data.', [{'field': 'name', 'baseline': classic, 'observed': name}]
    return 'unchanged', 'In the Classic object data.', []


def classify_area(key, fields, baseline):
    unknown = []
    for field in ('realZone', 'zone', 'subZone', 'instanceName'):
        name = fields.get(field)
        if isinstance(name, str) and name and not baseline.classic['areas'].get(name) and \
                not any(d['observed'] == name for d in unknown):
            unknown.append({'field': 'areaName', 'observed': name})
    outside = fields.get('instanceType') in (None, '', 'none')
    map_id = fields.get('mapID')
    if outside and isinstance(map_id, int) and map_id > 0 and map_id not in baseline.classic['maps']:
        unknown.append({'field': 'mapID', 'observed': map_id})
    if unknown:
        return 'new', 'A zone, subzone or map that the Classic Era client does not have.', unknown
    return 'unchanged', 'Every name is a zone or subzone of the Classic Era client.', []


def classify_map(key, fields, baseline):
    map_type = fields.get('mapType')
    if isinstance(map_type, int) and map_type > 3:
        return 'unbaselined', 'Classic Era has no dungeon or micro maps to compare this map with.', []
    classic = baseline.classic['maps'].get(key)
    if classic is None:
        return 'new', 'A world, continent or zone map that the Classic Era client does not have.', []
    name = fields.get('name')
    if isinstance(name, str) and name != classic:
        return 'different', 'The name differs from the Classic Era map.', [{'field': 'name', 'baseline': classic, 'observed': name}]
    return 'unchanged', 'A map of the Classic Era client.', []


def classify_skill(key, fields, baseline):
    if key in PROFESSIONS:
        return 'unchanged', 'One of the known professions.', []
    return 'new', 'Not one of the twelve known professions.', []


def classify_unbaselined(key, fields, baseline):
    return 'unbaselined', 'No baseline in the catalogue files; kept for review.', []


CLASSIFIERS = {'loot': classify_loot, 'npcs': classify_npc, 'vendors': classify_vendor, 'skills': classify_skill,
               'recipes': classify_recipe, 'areas': classify_area, 'maps': classify_map,
               'quests': classify_quest, 'entities': classify_entity}
STATES = ('new', 'different', 'unchanged', 'unbaselined')


def evidence(contributors, builds):
    if len(contributors) > 1 and len(builds) > 1:
        return 'several contributors and builds'
    if len(contributors) > 1:
        return 'several contributors'
    if len(builds) > 1:
        return 'several builds'
    return 'one contributor'


def jsonable(value):
    if isinstance(value, dict):
        value = to_lists(value)
    if isinstance(value, dict):
        return {str(key): jsonable(inner) for key, inner in value.items()}
    if isinstance(value, list):
        return [jsonable(inner) for inner in value]
    return value


def build_report(contributions, root):
    contributions = sorted(contributions, key=lambda item: item['label'])
    baseline = Baseline(root)
    merged = merge(contributions)
    categories, totals = {}, {state: 0 for state in STATES}
    for category in CATEGORIES:
        rows, counts = [], {state: 0 for state in STATES}
        for key in sorted_keys(merged[category]):
            entry = merged[category][key]
            fields = entry['fields']
            state, why, details = CLASSIFIERS[category](key, fields, baseline)
            name = fields.get('name') or fields.get('title')
            if category == 'vendors' and key in merged['npcs']:
                name = merged['npcs'][key]['fields'].get('name') or name
            counts[state] += 1
            totals[state] += 1
            rows.append({'category': category, 'key': key, 'name': name, 'state': state, 'why': why, 'details': details,
                         'contributors': entry['contributors'], 'builds': entry['builds'],
                         'evidence': evidence(entry['contributors'], entry['builds']), 'seen': fields.get('seen'),
                         'first': fields.get('first'), 'last': fields.get('last'), 'conflicts': entry['conflicts'],
                         'fields': jsonable(fields)})
        counts['total'] = len(rows)
        categories[category] = {'counts': counts, 'rows': rows}
    totals['total'] = sum(totals[state] for state in STATES)
    observed_npcs = set(merged['npcs']) | set(merged['vendors'])
    report = {
        'tool': 'read_discovery', 'schema': 1, 'note': NOTE,
        'inputs': [{'label': c['label'], 'moduleVersion': c['moduleVersion'], 'schemaVersion': c['schemaVersion'],
                    'builds': c['builds'], 'client': jsonable(c['client']), 'records': c['records'], 'stamp': c['stamp'],
                    'warnings': c['warnings']} for c in contributions],
        'merged': {'contributors': [c['label'] for c in contributions],
                   'builds': sorted({build for c in contributions for build in c['builds']})},
        'baseline': {'files': baseline.hashes, 'seedNpcs': len(baseline.seed), 'recipes': len(baseline.recipes),
                     'items': len(baseline.items), 'classicCreatures': len(baseline.classic['creatures']),
                     'classicObjects': len(baseline.classic['objects']), 'classicItems': len(baseline.classic['items']),
                     'classicVendors': len(baseline.classic['vendors']), 'classicMaps': len(baseline.classic['maps']),
                     'classicAreas': len(baseline.classic['areas']), 'classicClientBuild': baseline.classic['clientBuild'],
                     'quests': len(baseline.quests)},
        'summary': totals,
        'notSeen': {'items': len(baseline.gatherable - set(merged['loot'])), 'npcs': len(set(baseline.seed) - observed_npcs)},
        'categories': categories,
    }
    return json.loads(json.dumps(report, default=str))


# ---------------------------------------------------------------------------------------------------------------------

def validate_output(root, output, inputs):
    output = Path(output).resolve()
    if output in {Path(path).resolve() for path in inputs}:
        raise ValueError('The report would overwrite an input file')
    for runtime in Path(root).resolve().glob('TitanGatheredForever*'):
        if runtime.is_dir() and (output == runtime or runtime in output.parents):
            raise ValueError('The report must not be written into a runtime folder')
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('inputs', nargs='+', type=Path, help='SavedVariables files of the Discovery module, one per contributor')
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument('--output', type=Path, help='Write the deterministic JSON report here (use a tmp- name or a ref- file)')
    parser.add_argument('--strict', action='store_true', help='Fail when an export stamp does not match its data')
    args = parser.parse_args()
    try:
        output = validate_output(args.root, args.output, args.inputs) if args.output else None
        contributions = [load_contribution(path) for path in args.inputs]
        labels = [c['label'] for c in contributions]
        if len(set(labels)) != len(labels):
            raise ValueError('Two input files have the same name; rename one so contributors stay apart')
        if args.strict and any(c['stamp'] == 'changed since the export' for c in contributions):
            raise ValueError('An export stamp does not match its data')
        report = build_report(contributions, args.root)
        if output:
            content = json.dumps(report, indent=2, sort_keys=True, ensure_ascii=False) + '\n'
            output.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(prefix='tmp-discovery-report-', dir=output.parent) as directory:
                staged = Path(directory) / 'report.json'
                staged.write_text(content, encoding='utf-8')
                staged.replace(output)
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f'Discovery report failed: {error}\n')
    summary = report['summary']
    print(f"Read {len(contributions)} file(s): {summary['new']} new, {summary['different']} different, "
          f"{summary['unchanged']} unchanged, {summary['unbaselined']} without baseline.")
    for category in CATEGORIES:
        counts = report['categories'][category]['counts']
        if counts['total']:
            print(f"  {category}: {counts['new']} new, {counts['different']} different, {counts['unchanged']} unchanged, "
                  f"{counts['unbaselined']} without baseline")
    for contribution in contributions:
        for warning in contribution['warnings']:
            print(f'Warning: {warning}')
    print(f"Not seen: {report['notSeen']['items']} catalogue items and {report['notSeen']['npcs']} seed NPCs.")
    print(NOTE)


if __name__ == '__main__':
    main()
