#!/usr/bin/env python3
"""Run the project's data, Lua 5.1, and integration checks; fail on any error."""
import shutil
import json
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
runtime = shutil.which('luajit')
if not runtime:
    raise SystemExit('Install LuaJIT (Lua 5.1 semantics) to run the addon tests.')
commands = [
    [sys.executable, '-m', 'unittest', 'discover', '-s', 'tests', '-p', 'test_*.py'],
    [sys.executable, 'tools/generate_catalog.py', '--check'],
    [sys.executable, 'tools/generate_npc_seed.py', '--check'],
    [sys.executable, 'tools/generate_quest_seed.py', '--check'],
    [sys.executable, 'tools/generate_instance_seed.py', '--check'],
    [sys.executable, 'tools/generate_discovery_seed.py', '--check'],
    [sys.executable, 'tools/generate_lock_seed.py', '--check'],
    [sys.executable, 'tools/generate_vendor_seed.py', '--check'],
    [sys.executable, 'tools/generate_gather_seed.py', '--check'],
    [sys.executable, 'tools/generate_brand_icons.py', '--check'],
    [runtime, 'tests/run.lua'],
    [runtime, 'tests/column_sort.lua'],
    [runtime, 'tests/titan_sort.lua'],
    [runtime, 'tests/profession_switches.lua'],
    [runtime, 'tests/na_texts.lua'],
    [runtime, 'tests/sales.lua'],
    [runtime, 'tests/integration.lua'],
    [runtime, 'tests/quest_tracker.lua'],
    [runtime, 'tests/chests.lua'],
    [runtime, 'tests/buffs.lua'],
    [runtime, 'tests/groups.lua'],
    [runtime, 'tests/groups_view.lua'],
    [runtime, 'tests/addon_loading.lua'],
    [runtime, 'tests/presentation.lua'],
    [runtime, 'tests/gathering.lua'],
    [runtime, 'tests/history.lua'],
    [runtime, 'tests/actions.lua'],
    [runtime, 'tests/production.lua'],
    [runtime, 'tests/crafting.lua'],
    [runtime, 'tests/crafting_view.lua'],
    [runtime, 'tests/export.lua'],
    [runtime, 'tests/export_view.lua'],
    [runtime, 'tests/observations.lua'],
    [runtime, 'tests/pvp.lua'],
    [runtime, 'tests/reports.lua'],
    [runtime, 'tests/loot_income.lua'],
    [runtime, 'tests/daily.lua'],
    [runtime, 'tests/trends.lua'],
    [runtime, 'tests/trends_view.lua'],
    [runtime, 'tests/instances.lua'],
    [runtime, 'tests/instances_view.lua'],
    [runtime, 'tests/instance_pins.lua'],
    [runtime, 'tests/vendor_sales.lua'],
    [runtime, 'tests/map.lua'],
    [runtime, 'tests/flight_paths.lua'],
    [runtime, 'tests/pin_style.lua'],
    [runtime, 'tests/icon_appearance.lua'],
    [runtime, 'tests/icon_config.lua'],
    [runtime, 'tests/options_panel.lua'],
    [runtime, 'tests/materials_view.lua'],
    [runtime, 'tests/minimap.lua'],
    [runtime, 'tests/npc_sources.lua'],
    [runtime, 'tests/weapon_masters.lua'],
    [runtime, 'tests/debug_log.lua'],
    [runtime, 'tests/minimap_button.lua'],
    [runtime, 'tests/known_recipes.lua'],
    [runtime, 'tests/npc_observer.lua'],
    [runtime, 'tests/recipe_browser.lua'],
    [runtime, 'tests/navigation.lua'],
    [runtime, 'tests/profession_button.lua'],
    [runtime, 'tests/movable.lua'],
    [runtime, 'tests/auction_scan.lua'],
    [runtime, 'tests/equip_assistant.lua'],
    [runtime, 'tests/equip_live_search.lua'],
    [runtime, 'tests/equip_live_direct.lua'],
    [runtime, 'tests/equip_weapon_types.lua'],
    [runtime, 'tests/auction_undercut.lua'],
    [runtime, 'tests/auction_history.lua'],
    [runtime, 'tests/legacy_folders.lua'],
    [runtime, 'tests/economy.lua'],
    [runtime, 'tests/transport.lua'],
    [runtime, 'tests/yields.lua'],
    [runtime, 'tests/catalog_book.lua'],
    [runtime, 'tests/profit.lua'],
    [runtime, 'tests/vendor_ready.lua'],
    [runtime, 'tests/recipe_rows.lua'],
    [runtime, 'tests/rank_hint.lua'],
    [runtime, 'tests/sell_marks.lua'],
    [runtime, 'tests/gather_tooltip.lua'],
    [runtime, 'tests/herb_sparkle.lua'],
    [runtime, 'tests/profit_browser.lua'],
    [runtime, 'tests/trainer_browser.lua'],
    [runtime, 'tests/kills_quests.lua'],
    [runtime, 'tests/discovery.lua'],
    [runtime, 'tests/discovery_collectors.lua'],
    [runtime, 'tests/discovery_compare.lua'],
    [runtime, 'tests/discovery_view.lua'],
    [runtime, 'tests/discovery_scans.lua'],
    [runtime, 'tests/discovery_export.lua'],
]
for command in commands:
    subprocess.run(command, cwd=root, check=True, stdin=subprocess.DEVNULL)
# Standalone modules are hand-written and not part of the published set (catalogue/modules.json).
addons = ['TitanGatheredForever'] + [row['folder'] for row in json.loads((root / 'catalogue/modules.json').read_text())]
addons += [row['folder'] for row in json.loads((root / 'catalogue/standalone-modules.json').read_text())]
for addon in addons:
    toc = root / addon / (addon + '.toc')
    for line in toc.read_text().splitlines():
        if line.endswith('.lua'):
            path = addon + '/' + line.replace('\\', '/')
            subprocess.run([runtime, '-e', 'assert(loadfile(arg[1])); os.exit(0)', path], cwd=root, check=True,
                           stdin=subprocess.DEVNULL)
print('PASS all shipped Lua files compile with Lua 5.1 semantics')
