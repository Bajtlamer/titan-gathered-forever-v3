# Titan Gathered Forever

Titan Gathered Forever (TGF) is a crafting and gathering companion for World of Warcraft Forever, built for WoW Forever 1.60.1 (interface 16001). It tells you what an item is used for, how much you hold, where it comes from, and what your own observations say about getting it.

- Website: [titan-gathered.com](https://www.titan-gathered.com/)
- Feature guide with screenshots: [WoW Forever Addon Features](https://www.titan-gathered.com/wow-forever-addon-features/)
- Full behaviour reference: [ref-feature-details.md](ref-feature-details.md)

The long-term goal is a lifetime record for every item in the profession catalogues: looting, mining, herbalism, skinning, fishing, disenchanting, crafting and cooking. The statistics help players plan professions, compare sources, share results and analyse them later.

## Contents

- [Status](#status)
- [Install](#install)
- [Upgrading from the previous name](#upgrading-from-the-previous-name)
- [Using the addon](#using-the-addon)
- [Features](#features)
- [Reading the numbers](#reading-the-numbers)
- [Development](#development)
- [Releases and downloads](#releases-and-downloads)
- [Contributing, licence and artwork](#contributing-licence-and-artwork)

## Status

| Part | Version |
|------|---------|
| Core (`TitanGatheredForever`) | 0.6.99 |
| Discovery (in the complete collection) | 0.6.99 |

Target: WoW Forever 1.60.1, interface 16001. Titan Panel is optional. Without it the addon runs on its own through a minimap button, a world map button and the game's Options window. Other WoW editions are outside the project's scope.

**Validation:** all Python and Lua suites pass, and every shipped Lua file compiles under Lua 5.1. The full in-game [live acceptance checklist](book-wow-forever-validation.md) is still open.

**Open issues:**

- Live validation of gathering action counters and crafting/cooking production, especially queued casts, result identities and recording gaps.
- Live validation of JSON export copying, scrolling and numbered-part reconstruction in the client.
- A partial artwork clipping/offset on Linen Cloth is unresolved. A current screenshot is needed before changing anything.
- Catalogue completeness is still false: 532 supported item IDs and 1,973 recipe relationships, with 456 legacy IDs unresolved and 11 producer associations awaiting review. See [ref-catalogue-reconciliation.md](ref-catalogue-reconciliation.md).

The continuation plan (live checks and the optimization backlog) is [plans/plan-live-verification-and-optimization.md](plans/plan-live-verification-and-optimization.md). The release notes for unreleased changes are in [release-notes/ref-unreleased.md](release-notes/ref-unreleased.md).

## Install

You can install the **complete collection ZIP**, which contains every module, or the **core ZIP plus the profession ZIPs** you want.

- Every optional module requires the core.
- A profession ZIP does not include the core.
- Titan Panel is optional.

Extract the ZIPs into the client's `Interface/AddOns/` folder. The folders must sit next to each other:

```text
AddOns/
  Titan/                          optional, Titan Panel
  TitanGatheredForever/           shared core (required)
  TitanGatheredForever_Mining/    optional profession module
  TitanGatheredForever_Herbalism/ optional profession module
```

Optional modules:

- **Professions:** Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Fishing, Herbalism, Leatherworking, Mining, Skinning and Tailoring. A disabled module does not load its catalogue tables.
- **Auction house** (`TitanGatheredForever_AuctionItems`): price scan, auction prices in tooltips, the Sell tab helper, market history and the sales ledger. The core runs without it, and disabling it switches all of these off. Details: [Auction house module](ref-feature-details.md#install-only-what-you-need).
- **Quests** (`TitanGatheredForever_Quests`): the Quests tab, the quest tracker and quest map pins. Details: [Kills, quests and the journal](ref-feature-details.md#kills-quests-and-the-journal).
- **Equip Assistant** (`TitanGatheredForever_EquipAssistant`): gear upgrade search. It needs the Auction house module.

Install the renamed folders and disable the previous-generation folders. Never enable both generations together. If Titan still shows the previous broker entry, enable the new one.

**Discovery** (`TitanGatheredForever_Discovery`) has the same version as the core and is part of the complete collection ZIP. It also has its own download. It is a diagnostic module: see [Discovery](#discovery-diagnostics-module) before you install it, because it starts recording as soon as it is installed.

## Upgrading from the previous name

WoW names an account's SavedVariables file after the core folder, so renaming the folder needs a one-time migration. It keeps your settings, inventory snapshots, spots and lifetime history.

1. Close WoW so it saves its current data, and back up the account's `SavedVariables` folder.
2. From the source checkout, run the migration tool with the old and new files from the same account folder:

   ```sh
   python3 tools/migrate_savedvariables.py \
     "/path/to/WTF/Account/ACCOUNT/SavedVariables/TitanGathered2.lua" \
     "/path/to/WTF/Account/ACCOUNT/SavedVariables/TitanGatheredForever.lua"
   ```

3. Repeat for each account whose data you want to keep.

The tool renames the saved table from `TitanGathered2ForeverDB` to `TitanGatheredForeverV3DB`, keeps its contents and the original file, and refuses to overwrite existing new data. If you installed from ZIPs, download [the migration tool](tools/migrate_savedvariables.py) from the source first. Full details: [Preserve existing saved data after the rename](ref-feature-details.md#preserve-existing-saved-data-after-the-rename).

## Using the addon

- **Left-click** the minimap button (or the Titan Panel entry) to open the main window at **My materials**.
- **Right-click** it for the Titan menu: Display, Icon appearance, Trainers, vendors and other pins, History and sources, and Diagnostics.
- **Options** are also in the game's Esc > Options > AddOns > Titan Gathered window, with a page for each subject.
- Data collection is always on. History, map spots, actions, production, PvP, rare loot and trainer windows are recorded whatever the settings say. Settings only decide what you see. Only disabling an addon stops it.
- Every window opens on the character you play: **This character** in every character choice, **My professions** in the Trainers, Unlearned recipes and Crafting profit lists (only the professions the character has; none means an empty list with a note), **My recipes** in Crafting profit, and **Up to my level** (Creatures, Rare creatures, Quests) or **Up to my skill** (Unlearned recipes). Each choice is one click away from All characters, All professions, All levels or All skills, and opens on the default again next session.
- The profession switches (material list and reports, gathering spots, trainer and vendor pins, sparkle) are kept per character. Without a choice of yours a switch follows the professions the character has learned, so a profession learned later turns on by itself. They hide display only: item tooltips, crafting, recipe lists and the auction house keep every installed profession.
- A value the addon does not know reads **n/a**.

Commands that take a parameter:

| Command | Purpose |
|---------|---------|
| `/tgf materials` | Open My materials |
| `/tgf recipe <recipeID> [operations]` | Reagent plan for a recipe. Omit the ID after selecting a profession recipe. |
| `/tgf production` or `/tgf actions` | Open Statistics |
| `/tgf sales` | Show the sales ledger count and the newest sales |
| `/tgf gear` | Open Gear upgrades in the Equip Assistant |
| `/tgf quests` | Open the Quests tab |
| `/tgf kills` or `/tgf journal` | Open the Journal |
| `/tgf settings` | Open the settings |

## Features

Each summary links to its full rules in [the reference](ref-feature-details.md).

### Materials and tooltips

- Bag and bank counts, with the bank taken from the last snapshot, shown as `3/7` in the Titan Panel and minimap tooltips.
- **My materials** is a sortable, searchable list grouped by profession. **Learned professions** shows your ranks, coloured by how close they are to the cap.
- Item tooltips show the professions that use an item, your bag and bank counts, what you gathered and crafted over your lifetime, and its auction and vendor prices.

### Profession window

- A Statistics panel under the game's Professions window shows attempts, completion rates, outputs, estimated material use and gathered items. [Details](ref-feature-details.md#plan-recipe-materials).
- **Vendor-ready recipes** show a gold `+n` when a vendor trip adds crafts, with a shopping list in the tooltip.
- The **Reagents** button opens the reagent planner. For each reagent it shows the amount needed, what is in your bags and bank, what is missing, and where to get it.

### Crafting and profit

- The **Crafting profit** tab compares the cost of materials with the product's value: the vendor price or the auction price after the 5 % fee. It lists the best profit first.
- Thin markets (fewer than three auctions) are hidden by default. An unknown price makes the profit unknown, never a guess.
- **Gathered materials** (the scope choice of Crafting profit): every herb, ore, hide and fish with its auction price after the fee, vendor price, where it sells better, the skill its node needs and the average value of one gather from your observations, best first.

### Gathering and maps

- Gathering spots appear on the world map and the minimap, using the original WoW icons. Each map, profession and material can be switched separately.
- **Observed chances** come from complete loot samples: a gem from 3 of 20 complete mining sources is 15 % (3 / 20).
- Action counters track Mining, Herbalism, Skinning, Fishing and Disenchanting. Value per hour appears after five measured minutes.
- Herb and ore tooltips show the skill they need, in green when you have it and red when you do not.
- **Gathering sparkle** (with the Herbalism, Mining or Skinning module): the herb, ore vein or skinnable corpse in front of you, the one the interact key would gather, gets a gold sparkle with its gathering icon, only for professions your character has (a switch per type in Options, Gathering spots); corpses need Enemy Unit Nameplate on, since the game labels a corpse only then. Over a skinnable corpse only the sparkle stays: the creature's name, health bar and level are hidden. While it is on, the game's own icon and label over the object stay on, with a 15-yard reach all around you; your own client settings come back when you switch it off (Options, Gathering spots, where Sparkle height also moves it lower, nearer the plant, with a copy of the herb icon in its middle). One herb at a time: the game only labels the object it targets. With NodeIcons installed, NodeIcons keeps those client settings and the sparkle still shows.

### Trainers and vendors

- Trainer and recipe vendor pins are on the map, with a Trainers tab and a profession filter.
- **Unlearned recipes** lists every recipe you have not learned, with its sources. Clicking one rings the sources on the map.
- From 90 % of your skill cap, the summary tooltip says where to learn the next rank.
- Repair vendors are pinned, and merchant windows mark bag items that sell better to a vendor than on the auction house. [Details](ref-feature-details.md#trainers-and-recipe-vendors).

### Auction house (optional module)

- A price scan of the whole auction house, with the lowest buyout per item in tooltips. The client allows a full scan about every 15 minutes.
- The Sell tab can fill a buyout that undercuts the lowest auction by a chosen percentage, and never below a vendor price.
- Market history and a sales ledger read from the mailbox show your confirmed sales. [Details](ref-feature-details.md#install-only-what-you-need).

### Equip Assistant (optional, needs the Auction house module)

- The **Gear upgrades** button in the Buy tab (or `/tgf gear`) finds items you can wear now that beat your worn item, cheapest first.
- Every slot can be searched. In an empty slot (marked "(empty)"), any item that adds the stat is an upgrade.
- For the main hand, off hand and ranged slot you pick the weapon type: like the worn one (the default; a worn tool such as a skinning knife or mining pick, or a fishing pole, names no type, so it searches every learned type), any learned type, or one of the types the character has learned (shields and held-in-off-hand items for the off hand; bows, crossbows, guns, thrown, wands and the class relic for ranged).
- Scan prices and its status hide while the listings of one item are open, where the game shows the price and Buyout in the same strip.
- Armour, neck, rings, trinkets and back are compared by your class's primary stat, or by the stat chosen in Options. A weapon must first have at least the weapon DPS of the one you wear; then it is compared by DPS including attack power (melee classes and hunters), or by the primary or chosen stat (casters, and a weapon that counts only for its stats). In every slot, an item that lowers your damage stat (spell power for casters, attack power for melee classes, ranged attack power for hunters) is never offered, weapons included (Intellect gives mana and spell crit, not spell damage, so it cannot make up for lost spell power). When nothing qualifies, the list says how many items were checked and why they failed.
- Damage from (Options): Auto guesses from your worn main-hand and off-hand items (spell power, or more Intellect than Strength and Agility, means Spells; Strength, Agility or attack power means Melee) and falls back to the class when they say nothing (hunters stay on ranged damage); your choice of Melee (weapon DPS and attack power) or Spells always wins. Melee or Spells (spell power, then Intellect; weapons need no minimum DPS). Auto for a spell caster (mage, priest, warlock) works like Spells: ranked by spell power, then Intellect, with no minimum weapon DPS; only the wand slot is still ranked by wand DPS. Intellect gives mana and spell crit in this game, not spell power.
- An upgrade that costs more than another and gains less is hidden (never the better buy); the status line says how many ("1 hidden: dearer, less gain."), hovering it explains every rule applied, and Options turns it off (Hide items that cost more and gain less).
- A weapon is compared on its own with the worn one: no off-hand item is added to a one-hand weapon. When nothing qualifies because of the damage stat, the list shows the most of it for sale against yours.

### Quests (optional module)

- A quest tracker that can replace the game's tracker, grouped by zone.
- The Quests tab shows status, turn-ins, experience, money and time to turn in. Map pins show quests in progress and their turn-in NPCs.
- Turn-in NPCs are weighed from several sources and shown with a confidence level. [Details](ref-feature-details.md#kills-quests-and-the-journal).

### Instances (optional module)

- Every dungeon and raid run from entering to leaving (back within 30 minutes is the same run, whoever comes and goes in the group; when a boss of the run dies again, the dungeon is a new copy and a new run starts from the last entry, and a reset starts one too): bosses killed with the time into the run, kills of the whole group, wipes, deaths, experience, money, your loot, the items offered for a roll and the rolls you won.
- The Instances tab of the Adventures window (History and sources > Instances, or `/tgf instances`) lists the runs, newest first, with filters for character and instance; hover a run for the details. The Adventures window has its own tab strip, filled by the modules that add a tab (Instances and Groups); without such a module it does not exist.
- Boss totals come from the client's own boss list, split into wings for Scarlet Monastery, Dire Maul, Blackrock Spire and Stratholme, without optional (summoned or rare) bosses. A total marked * is not yet confirmed by a full clear.
- Pins at dungeon and raid entrances on the world map (with the game's own blue and orange portal icons) show the runs, the last run, the fastest full clear, the blue and better loot (mostly from bosses) and whether you have visited the entrance. Entrances of Forever's own instances appear after you have entered them once.

### Groups (optional module)

- Every group from joining to leaving, in the open world and in dungeons and raids (a party turned into a raid is the same group; a /reload while grouped continues it; time counts only while you are logged in). Each member gets their time in the group, also when they leave and come back. Battlegrounds and arenas are not recorded.
- In the open world the group keeps its zones, kills, deaths, experience and money. Dungeon and raid runs stay in the Instances tab; the group names the instances it visited and links to their runs.
- The Groups tab of the Adventures window (History and sources > Groups, or `/tgf groups`) has two views. Groups: one row per group, newest first; click a group to show its members. People: everyone you grouped with on the realm, shared by your characters, with your rating (1 to 5 stars, set from the right-click menu), your memo, an automatic familiarity (New, Met, Regular, Trusted, from the groups and the time together), and the instance runs, bosses, wipes and deaths you shared. Right-click a player to invite, whisper, add a friend, rate or write a memo.

### Trends

- The Trends window (History and sources > Trends, or `/tgf trends`) draws the daily records: gold, experience, time played or gathered materials, per character or for all characters, from 7 days to the lifetime.

### Journal and history

- **Creatures**, **Creature drops**, **Rare creatures**, **Levels**, **Deaths**, **Reputation**, **Chests** and **Buffs** views, kept per character. Buffs counts the buffs you cast on players outside your group in the open world (cities included): casts, how many different players, failed casts apart, the zone used most and the players buffed most. Levels shows when each level began and the time at it; the level under way when recording began gets the date it was first seen and its time from the game's /played.
- Kill and drop counts come only from what the game reports. Experience per kill is shown only when a single kill is measured.

### PvP Board

- Your client's lifetime honourable kills, kept apart from kills and honour estimates the addon observed. Recording can be switched off without losing earlier data.

### Economy

- Merchant sales, auction sales, quest rewards, mob loot and repairs, per character or for all characters on the realm. Totals are a lower bound based on the records available.

### Export and backup

- **Export statistics** writes versioned JSON. The default is this character, with names and GUIDs excluded. Large exports come in numbered parts, which `tools/read_export.py` reassembles. [Details](ref-feature-details.md#export-statistics).
- The **Backup** page shows where the saved file is, so you can copy it to another computer while the game is closed. [Details](ref-feature-details.md#use-tgf-v3).

### Discovery (diagnostics module)

Discovery is an optional diagnostic module, included in the complete collection. It records what the client shows and compares it with the TGF data, so the catalogue can be completed from evidence. Recording starts by itself at the first login after installing; `/tgfd stop` pauses it. The comparison runs from the Compare button of its window, the map scan from Scan maps, and the recipes of a profession window you open are read by themselves. Every operation is timed (`/tgfd timings`). Its window opens from its own minimap button (with the Discovery icon, next to the main button), from the green **Titan Gathered Forever: Discovery** entry of the right-click menu, or with `/tgfd`. The button can be hidden in Display > Show the Discovery minimap button or on the General page of the game's Options window. It never records chat, mail, names or GUIDs, and it sends nothing anywhere. Contributors hand over their saved file themselves. [Details](ref-feature-details.md#discovery-data-collection-module) and [the contributor guide](book-discovery-contributors.md).

## Reading the numbers

- **Items obtained**, **successful outcomes**, **complete observed source samples** and **observed profession actions** are separate counts.
- A gem obtained from 3 of 20 complete observed mining sources has an observed rate of **15 % (3 / 20)**. Five gems from one source add five items but only one outcome.
- These are your own observations. They are not the server's drop rates, and they do not predict the success of an unobserved action.
- Fishing percentages count complete looted catches, junk included, not every cast.
- Lifetime history begins with the acquisitions recorded from version `0.4.0`. Earlier versions cannot reconstruct item quantities.
- Daily records (gold, experience, time played, kills, quests, deaths and looted items per character and day) begin with version `0.6.120` and are kept for the lifetime of the saved data. Since `0.6.127` the kills include those of your group, the looted items include corpse loot and won rolls, and the coin shared by a group counts as loot income. Since `0.6.129` the kills inside instances, where the game hides who killed what, count too, and their experience counts as kill experience; the Kills window names them from the experience message ("Hamhock dies, you gain 120 experience."), by the name alone when the creature ID is not known. Since `0.6.131` the group and rested bonus of a kill counts as kill experience too, and the Trends tooltip shows how much of it was group or rested bonus. The Trends window (History and sources > Trends, or `/tgf trends`) draws them per day, week or month; days without play are gaps, never zeros. Gold that changed while a character was logged out is kept apart from what it gained and spent while playing.

The full rules are in [What the percentages mean](ref-feature-details.md#what-the-percentages-mean).

## Development

The repository root holds the shared core, one folder per optional addon, and the standalone Discovery folder. Addon folders contain only the files the game needs. Tools, tests, catalogue inputs, documentation and release notes live at the root. Generated packages go to `dist/`, and private local archives stay in the ignored `.work/` folder.

Requirements: Python 3.10 or newer, and LuaJIT with Lua 5.1 semantics. Do not substitute another Lua version.

```sh
git clone https://github.com/Bajtlamer/titan-gathered-forever-v3.git titan-gathered-forever
cd titan-gathered-forever
python3 tools/generate_catalog.py
python3 tools/check.py
python3 tools/package.py
```

- `python3 tools/check.py` runs every Python and Lua suite, validates the generated catalogue and compiles every shipped Lua file.
- `python3 tools/audit_catalog.py` reports evidence gaps without writing files or downloading anything.
- The local installer, `tools/install.py`, backs up the previous candidate and verifies the installed bytes. The project instructions require each verified runtime update to be installed locally this way, without publishing a release.

Read [AGENTS.md](AGENTS.md) for repository conventions, [the runtime reference](ref-wow-forever-runtime.md) for implementation evidence, and [the release playbook](book-releases.md) before publishing anything. Full layout details: [Development layout](ref-feature-details.md#development-layout).

## Releases and downloads

Every release provides one complete collection ZIP, the independent ZIPs, a download index with versions, dependencies, sizes and SHA-256 hashes, and checksums for every archive.

`python3 tools/package.py` writes a clean upload folder to `dist/releases/<version>/`, with every ZIP and its changelogs, and nowhere else. Upload its contents to the website's download area. The complete collection includes Discovery, which keeps its own version in the download index. GitHub's automatic source archives are development source, not installable addons.

Full details: [Releases and website downloads](ref-feature-details.md#releases-and-website-downloads).

## Contributing, licence and artwork

**Reporting a problem:** include the client and Titan versions, the TGF version, the affected item or spell IDs, what you expected, what happened, and the steps to reproduce it. Screenshots help with visual issues. Run the full checks and the relevant [in-game validation steps](book-wow-forever-validation.md) first.

**Evidence:** recipe evidence includes the [DwarfExplorersBible client-table mirror](https://github.com/masterred92/DwarfExplorersBible/blob/main/Data.lua), supplementary Forever spell references and curated uses kept in `catalogue/`. Titan Panel is an optional external addon.

**Licence:** GPL-3.0, see [LICENSE](LICENSE). The planned trainer and recipe vendor seed derives from CMaNGOS classic-db data under the same licence and with its non-commercial fair-use basis, see [NOTICE](NOTICE). World of Warcraft is a trademark of Blizzard Entertainment, and this project is not affiliated with it. Original artwork and upstream material keep their attribution; this README does not assign a blanket licence to third-party content.

**Artwork:** each addon has its artwork in `artwork/v1/` (master PNG, 1024 px logo, 400 px CurseForge avatar, 64 px icon and Icon.tga). [The inventory](artwork/index.json) lists the versions. Add future designs as a new version folder and keep the previous ones. Marketing images and source masters stay out of the runtime ZIPs. Details: [Development folders and artwork](ref-feature-details.md#development-folders-and-artwork).

**CurseForge text:** ready-to-copy summaries are in [curseforge/ref-index.md](curseforge/ref-index.md).
