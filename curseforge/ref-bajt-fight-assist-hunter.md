# Bajt's Fight Assist: Hunter

## Summary

Hunter module for Bajt's Fight Assist: ranged attack range, ammo, Hunter's Mark, aspect and pet shown next to your target. Replaces Target Ranger.

## Description

The Hunter module of Bajt's Fight Assist shows what a Hunter needs to see at a glance, next to the target frame or on the target's nameplate: whether your ranged attack reaches the target, and a short row of indicators for ammo, Hunter's Mark, your aspect and your pet. As everywhere in Bajt's Fight Assist, an indicator is shown only when the client gives a true and current answer. Otherwise it hides.

**It replaces Target Ranger.** Everything Target Ranger did for Hunters (state-only range badge, ranged probes, the dead zone feedback) now lives in the core and this module, together with the new indicators. Target Ranger is no longer developed. Run only one of them, otherwise you would see two range badges: disable or delete the `TargetRanger` folder when you install this.

### Features

- Ranged attack range for your target, judged against the attack you have (such as Auto Shot): IN, MELEE or FAR, never an invented number.
- Ammo: warns when the equipped ammo does not fit your ranged weapon, and when it is missing. Also shown on the nameplate.
- Hunter's Mark: whether your target is marked.
- Aspect: which aspect you have active, or a warning that none is. Auras are hidden in combat, so there it shows the aspect last seen or cast and marks it as tracked.
- Pet: missing or dead. The client hides the pet's health, so only these states can be shown truthfully.
- Every indicator can be switched off (`/bfa indicator Hunter.ammo off`, `Hunter.mark`, `Hunter.aspect`, `Hunter.pet`) or in the settings window.
- Writes what it learns about your client to a log in the saved variables.

### Requirements and installation

Requires **WoW Forever 1.60.1** and the core **Bajt's Fight Assist**. Titan Panel is not needed.

1. Download **Bajt's Fight Assist** (the core) and this module.
2. Unzip `BajtFightAssist` and `BajtFightAssist_Hunter` into `Interface/AddOns/`.
3. Restart WoW and log in with a Hunter. The module loads only on a Hunter.

### Getting started

Target an enemy: the badge shows IN, MELEE or FAR and the indicators appear next to it. Open the settings with `/bfa` or the minimap button to choose the anchor (target frame, nameplate, both or screen) and which indicators you want. Target nameplates must be enabled in the game options to see the nameplate badge.

### Notes and limitations

Melee spells are deliberately not used to judge range, because on this client their range check said "in range" at any distance. The pet's health is not readable, so only missing, dead and alive are shown. The module does not shoot, track or do anything for you: it only shows information.

### Reporting issues

Include the versions of the core and of the class module, the client build, what you did and what you expected. For a range or indicator problem turn the log on (`/bfa log on`), reproduce it, then `/reload` and send the file `BajtFightAssist.lua` from `WTF/Account/<your account>/SavedVariables/` to the author on Discord (`_bajt`) or by e-mail (bajtlamer@gmail.com). Do not attach it to a public comment. Everything the addon learns about your client goes to this log, so it is the most useful thing you can send.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description. The notes below are preparation references and do not need to be pasted into the public description.

- Current local version: `0.4.5`. First release; the three addons have separate version numbers.
- Intended client: WoW Forever 1.60.1, interface `16001`.
- Runtime folder: `BajtFightAssist_Hunter`.
- Dependencies: the core Bajt's Fight Assist is a required dependency (add it on the project page, project `bajts-fight-assist`). Loads on demand for Hunters only.
- Project name `Bajt's Fight Assist: Hunter`, slug `bajts-fight-assist-hunter`, project ID 1824302.
- Target Ranger (project `target-ranger`, ID 1811084): after this project is live, add a note to its description that it is replaced by this module. File 9749086 (Target Ranger 0.1.16) was uploaded by mistake and should be removed.
- Package: `package-bajt-fight-assist/files/BajtFightAssist_Hunter-0.4.5.zip` (checksums in `SHA256SUMS` next to it); built by `python3 tools/package.py` in the `bajts-fight-assist` repository. GitHub release: https://github.com/Bajtlamer/bajt-fight-assist/releases (v0.4.6).
- Changelog text for the file upload: the section of the first release in `bajt-fight-assist/CHANGELOG.md`.
- [400px PNG avatar](package-bajt-fight-assist/artwork/BajtFightAssist_Hunter/avatar-400.png)
- [1024px PNG logo](package-bajt-fight-assist/artwork/BajtFightAssist_Hunter/logo-1024.png)
- [64px PNG icon preview](package-bajt-fight-assist/artwork/BajtFightAssist_Hunter/icon-64.png)

Suggested screenshots to capture in game: the badge IN and FAR on a target; the indicator row with ammo, mark, aspect and pet; the nameplate badge; the settings window with the Hunter indicators.
