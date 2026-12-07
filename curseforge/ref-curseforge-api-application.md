# CurseForge API application: form text

Text for the "CurseForge API Applications" form (forms.monday.com). Name, nickname, real name, email and Discord are filled in already and are not repeated here. Check the website and Git fields before submitting.

## Project name

Titan Gathered Forever

(Other addons the key would also serve: Titan Command History, Titan Approx DPS, Target Ranger and the optional Titan Gathered Forever modules.)

## Describe the project goal and scope

A private command line tool for my own addon projects on CurseForge. It reads the metadata of my own projects (project IDs, slugs, file lists and game versions) and helps me upload new addon files and keep the release process consistent. It is not a public application, it does not serve other users and it does not redistribute files.

## Why are you building this project?

I maintain several World of Warcraft addons for the WoW Forever client (Titan Gathered Forever with its optional modules, Titan Command History, Titan Approx DPS and Target Ranger). Each release currently means filling in the same details by hand on the website for every project. I want a small script that looks up the IDs and current files of my own projects through the API and prepares each release the same way every time, so that versions, changelogs and game version tags do not drift apart. The tool is for personal use only. It will only touch projects that I own, it will not download or mirror files of other authors, and its request volume will be low (a handful of requests per release). The API key will stay in a local, ignored file and will not be shared with anyone.

## Supported games

World of Warcraft

## Website URL

https://www.curseforge.com/members/bajtlamer/projects

(Verify that this member page opens. If a project page is public, use that URL instead.)

## Git URL

https://github.com/Bajtlamer/titan-gathered-forever-v3

## Other repositories (if the form has room)

- https://github.com/Bajtlamer/titan-command-history
- https://github.com/Bajtlamer/titan-approx-dps-forever-v1
- https://github.com/Bajtlamer/target-ranger

## Notes for the application

- What the Core key already allows (tested 2026-11-18): games, categories, game versions and single mod lookups by ID return 200. Only /v1/mods/search returns 403 for the current key. Mentioning this in the application is useful: the request is to enable project search and listing for the key.
- Uploading files uses the separate author token from authors.curseforge.com and is not part of this request.
- Do not put the key, the token or private data into the form.
