# Bajt's Fight Assist

## Summary

Shows fight-relevant state next to your target and its nameplate: a range badge and a row of class indicators. Install it with a class module (Hunter, Rogue).

## Description

Bajt's Fight Assist is a small core addon with class modules. It reads what the WoW Forever client really tells it and shows it where you are already looking: next to the target frame, on the target's nameplate, or at a spot on the screen you choose. Its rule is simple: **show only what is known to be true and current. If the client does not say, the indicator hides instead of guessing.**

This is the core. It does nothing class-specific by itself: install it together with the class module you play (see below).

### Features

- A range badge with the state of your target: in range, in melee reach or too far, with an estimated distance bracket where the client allows one.
- A row of indicator icons next to the badge, filled by the class module (for example ammo, aspect, poison timers, combo points).
- The same indicators on the target's nameplate (when the module marks them for it).
- A settings window (`/bfa` or the minimap button): anchor (target frame, nameplate, both or screen), scale, text, which indicators are shown, row position, dragging the badge.
- A minimap button: left click opens settings, right click switches the addon on or off, drag it around the minimap edge.
- A diagnostic log in the saved variables, so that anything the addon learns about your client can be read from a file and nothing needs to be copied from the screen.
- Range probes that are checked against the real client, not assumed: the addon tells you what it could and could not measure.

### Class modules

Each module is a separate small addon that the core loads on demand, only on a character of its class.

- **Bajt's Fight Assist: Hunter** (CurseForge project `bajts-fight-assist-hunter`): ranged attack range, ammo, Hunter's Mark, aspect and pet.
- **Bajt's Fight Assist: Rogue** (CurseForge project `bajts-fight-assist-rogue`): THROW IN RANGE, MELEE ATTACK, poison timers, Backstab readiness and combo points.

More classes can be added later on the same interface.

### Requirements and installation

Requires **WoW Forever 1.60.1**. Titan Panel is not needed.

1. Download **Bajt's Fight Assist** and the module of your class.
2. Unzip both folders into `Interface/AddOns/`: `BajtFightAssist` and, for example, `BajtFightAssist_Hunter`.
3. Restart WoW (new addons need a restart) and log in with a character of that class.

Modules require the core; the core alone only shows the range badge.

### Getting started

Type `/bfa` to open the settings, or click the minimap button. Choose where the badge should appear. `/bfa unlock` lets you drag the screen badge and `/bfa lock` fixes it again. `/bfa test` shows the badge without a target so you can place it. `/bfa modules` lists which class modules are loaded.

### Commands

`/bfa` opens settings. Others: `on|off`, `anchor target|nameplate|both|screen`, `text on|off`, `scale N`, `row X Y`, `indicator <Module.id> on|off`, `unlock`, `lock`, `test`, `modules`, `scan`, `log on|off|clear`, `debug`, `reset`. `/bfa` with an unknown word prints the full list.

### Notes and limitations

Range on this client is measured with probes (spells, items and interaction checks), so it is a bracket and not an exact number. Some client calls return secret or misleading values; where that happens the addon hides the indicator instead of showing something wrong. Which targets get a badge is configurable: enemy NPCs (`/bfa npc on|off`), players of the same side (`/bfa sameside on|off`) and battlegrounds (`/bfa bg on|off`). It does not automate anything and does not act for you.

### Reporting issues

Include the versions of the core and of the class module, the client build, what you did and what you expected. For a range or indicator problem turn the log on (`/bfa log on`), reproduce it, then `/reload` and send the file `BajtFightAssist.lua` from `WTF/Account/<your account>/SavedVariables/` to the author on Discord (`_bajt`) or by e-mail (bajtlamer@gmail.com). Do not attach it to a public comment. Everything the addon learns about your client goes to this log, so it is the most useful thing you can send.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description. The notes below are preparation references and do not need to be pasted into the public description.

- Current local version: `0.4.6`. First release; the three addons have separate version numbers.
- Intended client: WoW Forever 1.60.1, interface `16001`.
- Runtime folder: `BajtFightAssist`.
- Dependencies and integrations: no required companion addon. Titan Panel is not needed. Class modules require this core.
- Project name `Bajt's Fight Assist`, slug `bajts-fight-assist`, project ID 1824297, saved variables `BajtFightAssistDB`.
- Package: `package-bajt-fight-assist/files/BajtFightAssist-0.4.6.zip` (checksums in `SHA256SUMS` next to it); built by `python3 tools/package.py` in the `bajts-fight-assist` repository. GitHub release: https://github.com/Bajtlamer/bajt-fight-assist/releases (v0.4.6).
- Changelog text for the file upload: the section of the first release in `bajt-fight-assist/CHANGELOG.md`.
- [400px PNG avatar](package-bajt-fight-assist/artwork/BajtFightAssist/avatar-400.png)
- [1024px PNG logo](package-bajt-fight-assist/artwork/BajtFightAssist/logo-1024.png)
- [64px PNG icon preview](package-bajt-fight-assist/artwork/BajtFightAssist/icon-64.png)

Suggested screenshots to capture in game: the range badge in range and too far; the settings window; the minimap button with its tooltip.
