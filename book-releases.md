# Publish Titan Gathered Forever v3 Releases

## Develop and install a candidate

Standing user instruction: install every completed, verified runtime update or new version into `/Applications/World of Warcraft/_forever_/Interface/AddOns` automatically. Follow `AGENTS.md` for verification, backups and reload/restart guidance. If live files already match, verify and report that state without creating a redundant backup. This is local-installation authorization; publication is a separate action.

1. Edit the source checkout, then run `python3 tools/check.py`. Use `python3 tools/package.py` when you also need distributable ZIPs. The installer builds its own candidate with the same runtime-file allowlist.
2. Close WoW before replacing addon folders. Choose the actual Forever client's existing `Interface/AddOns` directory, then preview from the repository root:

   ```sh
   python3 tools/install.py --addons-dir "/path/to/Forever/Interface/AddOns"
   ```

   Preview validates the candidate and lists all fifteen folders to add or replace. It makes no client changes. The destination is required; the tool does not guess which client to use.
3. Apply the reviewed candidate:

   ```sh
   python3 tools/install.py --addons-dir "/path/to/Forever/Interface/AddOns" --apply
   ```

   This installs the core and all fourteen optional addons (since 0.6.12 with the Quests module). Enable only the modules you want in WoW. Existing TG3 folders are moved intact to a unique directory under `Interface/.tgf-v3-backups/`; the command prints that directory. Old backups remain available on subsequent installs. Unrelated addons, previous-generation folders and SavedVariables are preserved. Disable the previous generation yourself before enabling TG3.
4. Launch WoW with the affected modules enabled, once with Titan Panel and once without it (Titan Panel is optional since 0.5.177). Enable Lua errors with `/console scriptErrors 1`; use `/reload` after subsequent configuration changes. Follow `book-wow-forever-validation.md`, checking startup, tooltips, bag/bank updates, maps, history and persistence. Automated checks do not establish live-client compatibility.

The installer stages the complete candidate before replacement and automatically restores original folders if an ordinary installation error occurs. Symlink destinations, symlink/file TG3 targets and source/destination overlap are rejected. An exclusive `Interface/.tgf-v3-install-lock` directory blocks simultaneous installer runs.

## Recover an earlier candidate

Close WoW. Locate the backup directory printed by the installation command. Move the fifteen current TG3 folders out of AddOns to a separate holding directory, then move only the backed-up TG3 folders into AddOns. A folder absent from that backup was absent before that installation, so leave it uninstalled to restore the exact previous selection. Do not move other addons or SavedVariables. Enable the previous selection and validate it in game.

If automatic recovery fails, the error reports the retained backup directory. This backup can be partial: some original folders may already have been restored in AddOns, and later folders may never have been touched. Restore each folder actually retained in the backup, moving its current AddOns counterpart into a separate holding directory first. Preserve other AddOns folders while inspecting their contents and your previous module selection. In this failure case, a missing backup folder does not establish that the addon was previously absent; do not follow the blanket fifteen-folder removal procedure above. Newly added candidate folders may need to be moved aside separately to recover your previous selection.

Hard termination or power loss can also interrupt automatic recovery. After confirming no installer is running, inspect the backup and any `.tgf-stage-*` directory under Interface, recover the desired folders using the partial-backup procedure, and remove an abandoned `.tgf-v3-install-lock` before retrying. Keep backups until live validation succeeds.

## Commit and push a source update

1. Update README.md, ref-wow-forever-progress.md, plans/plan-next-development.md and release-notes/ref-unreleased.md to describe current behavior and open issues. Preserve historical versioned release notes and mark superseded plans clearly.
2. Run python3 tools/check.py, python3 tools/audit_catalog.py --check, python3 tools/generate_pin_outlines.py --check and git diff --check. Inspect all staged paths for private files, SavedVariables, local archives, generated distributions and credentials.
3. Fetch the configured remote and check ancestry before pushing. Commit the reviewed source and documentation, then push the intended branch without force. A push to main runs verification/packaging CI; only a version tag invokes the publication job.
4. Verify the remote branch resolves to the new commit and report the commit and check results. Do not claim that a source push has published updated downloadable assets or changed the website.

Increment and synchronize the patch prerelease version for every completed runtime update, as required by the user. Source/test iterations and documentation-only evidence commits are not separate deployed updates. Version tags and GitHub release publication still require separate authorization.

## Prepare a version

1. Work from the repository root. Keep runtime changes limited to the TGF v3 addon folders.
2. Update `VERSION` in `tools/generate_catalog.py` and the version in `TitanGatheredForever/TitanGatheredForever.toc` together. Run `python3 tools/generate_catalog.py` to update profession manifests and generated data.
3. Add `release-notes/ref-<version>.md`. Describe implemented changes, meaningful validation and known limitations. Every fixed bug goes under `## Fixed` with a bold name, and the introduction (the first paragraphs, which the GitHub release, the website's Latest release block and the release notes page show first) says what the version fixes, with the number of fixes; a module's own notes (`ref-<version>-<folder>.md`) follow the same rule. tests/test_release_notes.py enforces this from 0.6.116 on. Update README when scope or supported behavior changes.
4. Run `python3 tools/check.py` and the relevant in-game checks in `book-wow-forever-validation.md`.
5. Run `python3 tools/package.py`. It builds the release folder `dist/releases/<version>/` and nothing else: every ZIP, the download index, the checksums and the changelogs. Rebuilding replaces that version folder. `python3 tools/package.py --addon <folder>` builds a single ZIP into the same folder, with that module's changelog when it is written.

## Where the files are

| Folder | Holds | In Git |
|---|---|---|
| `dist/releases/<version>/` | Every built file of a release: the ZIPs, `downloads.json`, `SHA256SUMS`, `CHANGELOG.md` and `CHANGELOG-<module>.md` | No (built) |
| `dist/releases/TitanGatheredForever_Discovery-<version>/` | The standalone Discovery builds | No (built) |
| `release-notes/` | The changelogs: `ref-<version>.md` for a release, `ref-<version>-<module>.md` for a module's own notes, `ref-unreleased.md` for changes since the last release | Yes |
| `artwork/` | The artwork of every addon (master, logo, avatar, icon) | Yes |
| `curseforge/` | The CurseForge page texts, project IDs and the upload ledger | Yes (ledger ignored) |
| `plans/` | Plans and designs | Yes |

`dist/` holds only the folders of published versions and of the version being prepared. No loose ZIPs, no copies elsewhere, no backups: everything else is in Git.

## Check the download set

The upload directory contains every ZIP of the release, two metadata files and the changelogs:

- Full collection: `TitanGatheredForever-<version>.zip`.
- Core only: `TitanGatheredForever-<version>-core.zip`.
- Twelve profession ZIPs, the optional Auction house ZIP and, since 0.6.12, the optional Quests ZIP.
- `downloads.json`: schema version, release version, client/interface, labels, filenames, dependencies, byte sizes and SHA-256 hashes.
- `SHA256SUMS`: checksums for ZIPs and the download index.
- `CHANGELOG.md` (from `release-notes/ref-<version>.md`) and `CHANGELOG-<module>.md` for each module with its own notes. They are not in the checksums and the GitHub release does not attach them: its notes are the same text.

Every ZIP extracts addon folders directly under AddOns. Optional modules require the shared core. Titan Panel is optional (since 0.5.177) and never packaged. Packages contain only manifest-listed runtime files and the core artwork.

On macOS, verify with `shasum -a 256 -c SHA256SUMS` from the upload directory. Linux CI uses `sha256sum --check SHA256SUMS`.

## Release the Discovery module

The Discovery module is released on its own and is not part of the collection or the sixteen ZIPs above. It has its own version line in its manifest (TitanGatheredForever_Discovery/TitanGatheredForever_Discovery.toc), listed in catalogue/standalone-modules.json.

1. Increment its patch version for every completed update and add `release-notes/ref-discovery-<version>.md`. Update curseforge/ref-titan-gathered-forever-discovery.md and the README section.
2. Run `python3 tools/check.py`, then `python3 tools/package.py --standalone`. The upload directory is `dist/releases/TitanGatheredForever_Discovery-<version>/` with the ZIP, `downloads.json` and `SHA256SUMS`. Verify with `shasum -a 256 -c SHA256SUMS` from that directory.
3. Install locally with `python3 tools/install.py --addons-dir <path> --standalone-only` (preview first, then `--apply`). Only the Discovery folder is added or replaced, with a backup of the replaced one; no other folder and no saved file is touched.
4. The CI build creates the standalone package as a verification artifact (tgf-discovery-download); it does not publish it. Publishing the ZIP (GitHub or CurseForge) is a separate, explicit step, and the CurseForge project is separate from the core's projects.
5. The icon and artwork come from artwork/v1/TitanGatheredForever_Discovery/, drawn by `python3 tools/generate_discovery_art.py` and packaged by `python3 tools/generate_brand_icons.py`.

## Publish on GitHub

1. Commit the reviewed source on `main` and push it to `Bajtlamer/titan-gathered-forever-v3`.
2. Create a tag matching the manifest, such as `git tag v0.4.1-alpha`, then push that tag.
3. The release workflow reconstructs optional modules, checks the source, builds downloads and publishes all eighteen files. Versions containing a hyphen are published as prereleases.
4. Confirm the workflow passed and the release contains the full collection, core and all selected-module downloads. Never substitute GitHub's automatic source ZIP for an installable addon ZIP.

For an existing release, upload corrected assets explicitly after review; the workflow does not overwrite a published release silently.

## Publish on CurseForge

Since 0.6.111 Discovery is part of the collection at the core version and goes to its own CurseForge project 1823303 (slug titan-gathered-discovery) with the other files, with its changelog in release-notes/ref-<version>-TitanGatheredForever_Discovery.md. Since 0.6.99 the package also holds the Equip Assistant module (TitanGatheredForever_EquipAssistant, seventeen ZIPs in all). Its CurseForge project is 1848907 (created 2026-12-03, approved 2026-12-04, slug titan-gathered-forever-equip-assistant; texts in curseforge/ref-titan-gathered-forever-equip-assistant.md, artwork in artwork/v1/TitanGatheredForever_EquipAssistant/), listed in PROJECTS of tools/curseforge_upload.py, so the tool sends all sixteen; --only TitanGatheredForever_EquipAssistant sends it alone. PENDING stays for a future module without a project. Its required dependencies (the core and the Auction house module) are set by the tool.

The ZIPs of `dist/releases/<version>/` go to the fifteen CurseForge projects (Quests since 0.6.42, project 1842179) (the core to Titan Gathered Forever, each module ZIP to its own project) with `tools/curseforge_upload.py`. It reads `CF_UPLOAD_TOKEN` from `curseforge/.env` (git-ignored) and never prints it, records every sent file in `curseforge/ref-uploaded-files.json` (git-ignored), and the project IDs are those of `curseforge/ref-curseforge-project-ids.md`.

1. `python3 tools/curseforge_upload.py versions` lists the game versions; WoW Forever 1.60.1 is ID 17053 (type 88568).
2. `python3 tools/curseforge_upload.py plan --game-version 17053` shows the fifteen uploads without sending anything.
3. `python3 tools/curseforge_upload.py upload --apply --game-version 17053` uploads them as release files with the changelog of `release-notes/ref-<version>.md` (the core), `release-notes/ref-<version>-<folder>.md` for a module that changed, or a short note (the other modules), and marks the modules as requiring the core. Use `--only <folder>` to send one project. A file that has been sent is not sent again by the tool: check the project's file list first.
4. The project descriptions are not part of the API; paste them from `curseforge/ref-*.md` on the author portal.

The release 0.6.168 (tag v0.6.168, merge commit 9c76808 of #83, which carried #80, #81 and #82) was published on 2026-12-27: the GitHub release holds the twenty-two assets of the workflow (twenty ZIPs with the new Groups module, downloads.json and SHA256SUMS), byte-identical to the local package. Nineteen CurseForge files were each uploaded once (file IDs 10657535 to 10657556; Groups 10657549, the first file of the new project 1909773, sent by the tool), recorded in the upload ledger, with the core notes and the module notes of Equip Assistant, Groups and Instances. The website 1.4.37 serves the same bytes (website PR #30, backup 20261227T183150Z). Versions 0.6.153 to 0.6.167 were internal steps. The owner released it before Groups and the buff counter had recorded anything in the game; the notes say so. On 2026-12-27 the owner confirmed the files live: the eighteen existing projects show Approved with the new files, and the new Groups project 1909773 first showed the status New (0 downloads), waiting for the CurseForge approval of the project itself; the owner confirmed it approved on 2026-12-31.

The release 0.6.152 (tag v0.6.152, merge commit 691cee6 of #78) was published on 2026-12-19: the GitHub release holds the twenty-one assets of the workflow, byte-identical to the local package. Eighteen CurseForge files were each uploaded once (file IDs 10434876 to 10434894), recorded in the upload ledger, with the core notes and the Auction house module notes. The website 1.4.36 serves the same bytes (website PR #29, backup 20261219T114733Z). Version 0.6.151 was an internal step.

The release 0.6.150 (tag v0.6.150, merge commit f7f923b of #75) was published on 2026-12-19: the GitHub release holds the twenty-one assets of the workflow, byte-identical to the local package. Eighteen CurseForge files were each uploaded once (file IDs 10434181 to 10434201), recorded in the upload ledger, with the core notes and the short note for the modules. The website 1.4.35 serves the same bytes (website PR #28, backup 20261219T105353Z). Version 0.6.149 was an internal step.

The release 0.6.148 (tag v0.6.148, merge commit edea6c2 of #71) was published on 2026-12-15: the GitHub release holds the twenty-one assets of the workflow (nineteen ZIPs, downloads.json and SHA256SUMS), byte-identical to the local package. Eighteen CurseForge files were each uploaded once (file IDs 10339361 to 10339380), recorded in the upload ledger, with the core notes and the module notes of Quests, Instances and Auction house; Instances went up with the tool for the first time. The website 1.4.34 serves the same bytes (website PR #27, backup 20261215T204748Z). Versions 0.6.145 to 0.6.147 were internal steps.

The release 0.6.144 (tag v0.6.144, merge commit 555f65c of #63) was published on 2026-12-14: the GitHub release holds the twenty-one assets of the workflow (nineteen ZIPs with the new Instances module, downloads.json and SHA256SUMS), byte-identical to the local package. Seventeen CurseForge files were each uploaded once (file IDs 10290791 to 10290812), recorded in the upload ledger, with the core notes and the module notes of Auction house and Equip Assistant. The Instances file for the new project 1873433 was uploaded by the owner by hand on 2026-12-14; CurseForge approved the project and released the file the same day. It is not in the upload ledger, so never send `TitanGatheredForever_Instances-0.6.144.zip` with the tool. From the next release on the tool sends Instances with the other modules. The website 1.4.32 serves the same bytes (website PR #23, backup 20261213T231839Z). Versions 0.6.120 to 0.6.143 were internal steps. From this release on, `tools/package.py` builds only `dist/releases/<version>/`, with the changelogs beside the ZIPs.

The release 0.6.119 (tag v0.6.119, merge commit b5d3541 of #54) was published on 2026-12-12: the GitHub release holds the twenty assets of the workflow, byte-identical to the local package. All seventeen CurseForge files were each uploaded once (file IDs 10229755 to 10229779), recorded in the upload ledger, with the core notes and the Auction house module notes (ref-0.6.119-TitanGatheredForever_AuctionItems.md). The website 1.4.30 serves the same bytes (website PR #20, backup 20261212T000932Z). Versions 0.6.117 and 0.6.118 were internal steps.

The release 0.6.116 (tag v0.6.116, merge commit 0fcb38f of #49) was published on 2026-12-11: the GitHub release holds the twenty assets of the workflow, byte-identical to the local package. All seventeen CurseForge files were each uploaded once (file IDs 10205741 to 10205772, Discovery 10205749), recorded in the upload ledger. The website 1.4.27 serves the same bytes (website PR #15, backup 20261210T235104Z). Versions 0.6.112 to 0.6.115 were internal steps; 0.6.115 was fully prepared but replaced by 0.6.116 after the owner's in-game measurements found the recipe comparison bug. The production host key of contabo.rrsoft.cz was missing from known_hosts (the file was rewritten on 2026-12-09); the owner verified and accepted the ED25519 key SHA256:WIxm3RkmLINUHM/PrvsQ96iPGNO/WC9WBneEguw9rXk before the backup.

The release 0.6.111 (tag v0.6.111, merge commit 082ec01 of #44) was published on 2026-12-08: the GitHub release holds the twenty assets of the workflow (eighteen ZIPs with Discovery in the collection and as its own download, downloads.json and SHA256SUMS), byte-identical to the local package. All seventeen CurseForge files were each uploaded once (file IDs 10123878 to 10123893, and 10123897 for Discovery, its first API upload to project 1823303), recorded in the upload ledger; the first upload attempt stopped before any request because the tool still read the token from ../curseforge (fixed in #45, tag tools-2026-12-08). The website 1.4.24 serves the same bytes (website PR #10, backup 20261207T232609Z). Versions 0.6.100 to 0.6.110 were internal steps.

The release 0.6.99 (tag v0.6.99, merge commit bc3996f of #41) was published on 2026-12-04: the GitHub release holds twenty-one assets (the nineteen of the workflow, byte-identical to the local package, plus the Discovery 0.1.10 ZIP and SHA256SUMS-Discovery-0.1.10 copied from v0.6.70), all sixteen CurseForge files were each uploaded once (file IDs 10032714 to 10032729, recorded in the upload ledger; Equip Assistant 10032721 is the first API upload to project 1848907, after the hand-made 0.6.90 file 10009677), and the website 1.4.16 serves the same bytes (deployed the same day from a clean worktree of the website main, backup 20261204T121237Z). Versions 0.6.71 to 0.6.98 were internal steps.

The release 0.6.70 (tag v0.6.70, merge commit 56f36d5 of #39) was published on 2026-12-02: the GitHub release holds twenty assets (the eighteen of the workflow, byte-identical to the local package, plus the Discovery 0.1.10 ZIP and SHA256SUMS-Discovery-0.1.10 copied from v0.6.65), the fifteen CurseForge files were each uploaded once (file IDs 9970727 to 9970742, recorded in the upload ledger; the Auction house module used release-notes/ref-0.6.70-TitanGatheredForever_AuctionItems.md), and the website 1.4.15 serves the same bytes (deployed the same day from a clean worktree of the website main, backup 20261202T151330Z). Versions 0.6.66 to 0.6.69 were internal steps.

The release 0.6.65 (tag v0.6.65, merge commit 2634454 of #37, which carried #35 and #36) was published on 2026-12-02: the GitHub release holds twenty assets (the eighteen of the workflow, byte-identical to the local package, plus the Discovery 0.1.10 ZIP and SHA256SUMS-Discovery-0.1.10, copied from the 0.6.46 release), all fifteen CurseForge files were each uploaded once (file IDs 9958982 to 9958996), and the website 1.4.14 serves the same bytes (deployed the same day, backup 20261201T234131Z). #35 and #36 failed CI only because their own versions had no release notes; #36 was closed as shipped.

The release 0.6.46 (tag v0.6.46, merge commit 2f5a5ba of #33) was published on 2026-12-01: the GitHub release holds twenty assets (the eighteen of the workflow, byte-identical to the local package, plus the Discovery 0.1.10 ZIP and SHA256SUMS-Discovery-0.1.10, copied from the 0.6.45 release because a rebuilt Discovery ZIP differs in bytes), all fifteen CurseForge files were each uploaded once (file IDs 9947459 to 9947472, and 9947538 for Quests, whose project now accepts API uploads), and the website 1.4.13 serves the same bytes (deployed the same day, backup 20261201T132028Z).

The release 0.6.44 (tag v0.6.44, merge commit 4f21e1d of #30) was published on 2026-11-30: the GitHub release holds twenty assets (the eighteen of the workflow, byte-identical to the local package, plus the Discovery 0.1.10 ZIP and SHA256SUMS-Discovery-0.1.10), and fourteen CurseForge files were each uploaded once (file IDs 9932778 to 9932791, recorded in the upload ledger). The Quests module (project 1842179) was not uploaded: the project waits for CurseForge approval, and its 0.6.44 file goes up with `--only TitanGatheredForever_Quests` after approval. The website 1.4.11 (local commit d38ae87) carries the 0.6.44 set and waits for the production deployment.

The release 0.6.42 (tag v0.6.42, merge commit bc2569c of #29) was published on 2026-11-30: the GitHub release holds twenty assets, the fourteen CurseForge files of the existing projects were each uploaded once (file IDs 9930617 to 9930630), and the owner uploaded the first Quests file by hand because the API answered 403 for the new project. Its website set (1.4.10, local commit a16866d) was never deployed; 1.4.11 replaces it and keeps 0.6.42 among the previous downloads.

The release 0.6.0 (tag v0.6.0, merge commit 8139966 of #27) was published on 2026-11-28: the GitHub release holds nineteen assets (the seventeen of the workflow, byte-identical to the local package, plus the Discovery 0.1.8 ZIP and SHA256SUMS-Discovery-0.1.8), the fourteen CurseForge files were each uploaded once (file IDs 9873173 to 9873188, recorded in the upload ledger), and the website 1.4.9 serves the same bytes (deployed the same day, backup 20261128T170312Z). The Auction house module got its own CurseForge changelog from release-notes/ref-0.6.0-TitanGatheredForever_AuctionItems.md: the upload tool uses release-notes/ref-<version>-<folder>.md for a module when that file exists, and the short aligned-version note otherwise.

The release 0.5.193 (tag v0.5.193, merge commit acf7cdd of #25, which carried #23 and #24) was published on 2026-11-28: the GitHub release holds nineteen assets (the seventeen of the workflow, byte-identical to the local package, plus the Discovery 0.1.6 ZIP and SHA256SUMS-Discovery-0.1.6), the fourteen CurseForge files were each uploaded once (file IDs 9867251 to 9867266, recorded in the upload ledger), and the website 1.4.8 serves the same bytes (deployed the same day, backup 20261128T112713Z). Versions 0.5.173 to 0.5.192 were internal steps. #23 and #24 failed CI only because their own versions had no release notes (the notes were written once for the release); #25 passed and was merged, and #24 was closed as shipped.

The release 0.5.172 (tag v0.5.172, merge commit 21d90fa) was published on 2026-11-27: the GitHub release holds the seventeen assets of the workflow, byte-identical to the local package, and the fourteen CurseForge files were each uploaded once (file IDs 9852624 to 9852653, recorded in the upload ledger), and the website 1.4.7 serves the same bytes (deployed the same day; 0.5.167 and 0.5.171 were never served by the website). A release always covers all three: GitHub, CurseForge and the website.

The release 0.5.171 (tag v0.5.171, merge commit 9719ed7) was published on 2026-11-27: the GitHub release holds the seventeen assets of the workflow, byte-identical to the local package, and the fourteen CurseForge files were each uploaded once (file IDs 9852068 to 9852084, recorded in the upload ledger). The website still serves 0.5.164.

The release 0.5.167 (tag v0.5.167, merge commit a6edcae) was published on 2026-11-27: the GitHub release holds the seventeen assets of the workflow, byte-identical to the local package, and the fourteen CurseForge files were each uploaded once (file IDs 9851192 to 9851209, recorded in the upload ledger). The website still serves 0.5.164.

The release 0.5.164 (tag v0.5.164) was published on 2026-11-26: the GitHub release holds the seventeen assets of the workflow, the fourteen CurseForge files were each uploaded once (file IDs 9836580 to 9836595, recorded in the upload ledger), and the website 1.4.6 serves the same bytes.

The release 0.5.161 (tag v0.5.161) was published on 2026-11-23: the GitHub release holds the seventeen assets of the workflow, the fourteen CurseForge files were each uploaded once (file IDs 9782042 to 9782057, recorded in the upload ledger), and the website 1.4.5 serves the same bytes.

The release 0.5.156 (tag v0.5.156) was published on 2026-11-23: the GitHub release holds the seventeen assets of the workflow, the fourteen CurseForge files were each uploaded once (file IDs 9781023 to 9781037, recorded in the upload ledger), and the website 1.4.4 serves the same bytes.

The release 0.5.154 (tag v0.5.154) was published on 2026-11-23: the GitHub release holds the seventeen assets of the workflow, the fourteen CurseForge files were each uploaded once (file IDs 9779985 to 9780002, recorded in the upload ledger), and the website 1.4.3 serves the same bytes.

The release 0.5.151 (tag v0.5.151, commit 448fc17) was published on 2026-11-23: the GitHub release holds the seventeen assets of the workflow, the fourteen CurseForge files were uploaded the same day (they show after review; the core upload command may have been sent twice by mistake, so check the project file list), and the website 1.4.2 serves the same bytes.

The release 0.5.146 (tag v0.5.146, commit 6338d36) was published on 2026-11-23: the GitHub release holds nineteen assets (the seventeen of the workflow plus the Discovery 0.1.5 ZIP and its checksums), the fourteen CurseForge files are 9763653 to 9763667 (core 9763653), and the website serves the same bytes (website 1.4.1).

0.5.143 was uploaded on 2026-11-22 (file IDs 9742259 core, 9742265 Alchemy, 9742270 to 9742282 the other twelve modules), and the release 0.5.144 the same day (fourteen files, byte-identical to the GitHub release v0.5.144); CurseForge shows a file after its own review. Titan Gathered Discovery has no CurseForge project and is attached to the GitHub release as a separate ZIP.

## Prepare the website

Upload the contents of `dist/releases/<version>/` to the website's versioned downloads location. The directory is ready for manual upload; packaging does not connect to or change hosting. Use downloads.json to populate selectable downloads and dependencies. Serve the index and its matching ZIP set together, then verify links and checksums from the website.

## Source layout

Git is initialized at the collection root and tracks all fourteen runtime-only addon folders. Catalogue inputs, tools, tests, release notes, prefixed documents and AGENTS.md live at the root. CI runs root tools and verifies that addon directories contain only manifest files and required artwork. Local `.work/`, `dist/`, caches and temporary files remain ignored. Build clean candidates here, then install their runtime folders into WoW for in-game validation; do not develop directly in the live game installation.
