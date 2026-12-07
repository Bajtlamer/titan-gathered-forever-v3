# Bajt's Fight Assist: Rogue

## Summary

Rogue module for Bajt's Fight Assist: THROW IN RANGE, poison timers, Backstab readiness and combo points next to your target and its nameplate.

## Description

The Rogue module of Bajt's Fight Assist shows what a Rogue needs to see in a fight, next to the target frame and on the target's nameplate: whether Throw can reach the target or you are in melee reach, how long your poisons last on both weapons, whether Backstab can be used, and your combo points. Indicators are shown only when the client gives a true and current answer, and hide otherwise.

### Features

- **THROW IN RANGE** badge while Throw can be used, and a green **MELEE ATTACK** inside melee reach.
- Poison timers for the main hand and the off hand.
- Backstab readiness icon, shown only when Backstab can be used: a dagger in the main hand, the target in reach, enough energy and the ability usable.
- Combo points, coloured by count.
- Poison timers, Backstab and combo points are also shown next to the target's nameplate.
- Every indicator can be switched off (`/bfa indicator Rogue.poisonMain off`, `Rogue.poisonOff`, `Rogue.backstab`, `Rogue.combo`) or in the settings window.
- Writes what it learns about your client to a log in the saved variables.

### Requirements and installation

Requires **WoW Forever 1.60.1** and the core **Bajt's Fight Assist**. Titan Panel is not needed.

1. Download **Bajt's Fight Assist** (the core) and this module.
2. Unzip `BajtFightAssist` and `BajtFightAssist_Rogue` into `Interface/AddOns/`.
3. Restart WoW and log in with a Rogue. The module loads only on a Rogue.

### Getting started

Target an enemy. The badge shows THROW IN RANGE or MELEE ATTACK and the indicators appear beside it. Open the settings with `/bfa` or the minimap button to choose where the badge appears and which indicators to show. Target nameplates must be enabled in the game options to see the nameplate indicators.

### Notes and limitations

Standing behind the target cannot be read from the client, so Backstab readiness covers weapon, reach, energy and usability only, not your position. The combo point colours are still being tuned. The module does not act for you: it only shows information.

### Reporting issues

Include the versions of the core and of the class module, the client build, what you did and what you expected. For a range or indicator problem turn the log on (`/bfa log on`), reproduce it, then `/reload` and send the file `BajtFightAssist.lua` from `WTF/Account/<your account>/SavedVariables/` to the author on Discord (`_bajt`) or by e-mail (bajtlamer@gmail.com). Do not attach it to a public comment. Everything the addon learns about your client goes to this log, so it is the most useful thing you can send.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description. The notes below are preparation references and do not need to be pasted into the public description.

- Current local version: `0.3.4`. First release; the three addons have separate version numbers.
- Intended client: WoW Forever 1.60.1, interface `16001`.
- Runtime folder: `BajtFightAssist_Rogue`.
- Dependencies: the core Bajt's Fight Assist is a required dependency (add it on the project page, project `bajts-fight-assist`). Loads on demand for Rogues only.
- Project name `Bajt's Fight Assist: Rogue`, slug `bajts-fight-assist-rogue`, project ID 1824306.
- Package: `package-bajt-fight-assist/files/BajtFightAssist_Rogue-0.3.4.zip` (checksums in `SHA256SUMS` next to it); built by `python3 tools/package.py` in the `bajts-fight-assist` repository. GitHub release: https://github.com/Bajtlamer/bajt-fight-assist/releases (v0.4.6).
- Changelog text for the file upload: the section of the first release in `bajt-fight-assist/CHANGELOG.md`.
- [400px PNG avatar](package-bajt-fight-assist/artwork/BajtFightAssist_Rogue/avatar-400.png)
- [1024px PNG logo](package-bajt-fight-assist/artwork/BajtFightAssist_Rogue/logo-1024.png)
- [64px PNG icon preview](package-bajt-fight-assist/artwork/BajtFightAssist_Rogue/icon-64.png)

Suggested screenshots to capture in game: THROW IN RANGE and MELEE ATTACK on a target; the indicator row with poisons, Backstab and combo points; the nameplate indicators; the settings window with the Rogue indicators.
