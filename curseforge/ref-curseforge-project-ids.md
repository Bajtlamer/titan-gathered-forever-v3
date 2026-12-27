# CurseForge project IDs

Project IDs (CurseForge modId) of the WoW addons of the member Bajtlamer, read on 2026-11-18. Source: the saved project list https://www.curseforge.com/members/bajtlamer/projects (it holds the ID of each latest file) and the Core API endpoint `POST /v1/mods/files`, which returns the modId of a file. The slug is the end of the project address: `https://www.curseforge.com/wow/addons/<slug>`.

## Main projects

| Project | Slug | Project ID |
|---|---|---|
| Titan Gathered Forever | `titan-gathered-forever` | 1810955 |
| Titan Command History | `titan-command-history` | 1811154 |
| Titan Approx DPS | `titan-approx-dps` | 1811140 |
| Target Ranger | `target-ranger` | 1811084 |

## Bajt's Fight Assist (core and class modules)

| Project | Slug | Project ID |
|---|---|---|
| Bajt's Fight Assist | `bajts-fight-assist` | 1824297 |
| Bajt's Fight Assist: Hunter | `bajts-fight-assist-hunter` | 1824302 |
| Bajt's Fight Assist: Rogue | `bajts-fight-assist-rogue` | 1824306 |

## Optional Titan Gathered Forever modules

| Project | Slug | Project ID |
|---|---|---|
| Titan Gathered Forever: Alchemy | `titan-gathered-forever-alchemy` | 1811017 |
| Titan Gathered Forever: Auction Items | `titan-gathered-forever-auction-items` | 1811077 |
| Titan Gathered Forever: Blacksmithing | `titan-gathered-forever-blacksmithing` | 1811028 |
| Titan Gathered Forever: Cooking | `titan-gathered-forever-cooking` | 1811032 |
| Titan Gathered Forever: Enchanting | `titan-gathered-forever-enchanting` | 1811035 |
| Titan Gathered Forever: Engineering | `titan-gathered-forever-engineering` | 1811041 |
| Titan Gathered Forever: Equip Assistant | `titan-gathered-forever-equip-assistant` | 1848907 |
| Titan Gathered Forever: First Aid | `titan-gathered-forever-first-aid` | 1811046 |
| Titan Gathered Forever: Fishing | `titan-gathered-forever-fishing` | 1811051 |
| Titan Gathered Forever: Herbalism | `titan-gathered-forever-herbalism` | 1811057 |
| Titan Gathered Forever: Instances | `titan-gathered-forever-instances` (approved 2026-12-14; slug confirmed by the API on 2026-12-15) | 1873433 |
| Titan Gathered Forever: Groups | `titan-gathered-forever-groups` (created 2026-12-27; slug not yet confirmed) | 1909773 |
| Titan Gathered Forever: Leatherworking | `titan-gathered-forever-leatherworking` | 1811063 |
| Titan Gathered Forever: Mining | `titan-gathered-forever-mining` | 1811065 |
| Titan Gathered Forever: Quests | `titan-gathered-forever-quests` | 1842179 |
| Titan Gathered Forever: Skinning | `titan-gathered-forever-skinning` | 1811070 |
| Titan Gathered Forever: Tailoring | `titan-gathered-forever-tailoring` | 1811072 |

## Standalone module

| Project | Slug | Project ID |
|---|---|---|
| Titan Gathered: Discovery | `titan-gathered-discovery` | 1823303 |

## Older project (deprecated)

| Project | Slug | Project ID |
|---|---|---|
| Titan Panel [Gathered] 2 (deprecated) | `titan-gathered` | 18864 |

## Cancelled

- WoW Forever Scout (`wow-forever-scout`) was cancelled on 2026-11-18. Its functions were taken over by Titan Gathered Forever. It has no CurseForge project and needs no ID.

## Notes

- Verify an ID in the API: `GET https://api.curseforge.com/v1/mods/<ID>` with the header `x-api-key`.
- Project search (`/v1/mods/search`) returned 403 for the Core API key on 2026-11-18; an API access application was sent the same day.
