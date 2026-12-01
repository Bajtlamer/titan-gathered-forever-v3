# Plan: mark the bag items that sell better to a vendor

Status: approved in conversation on 2026-12-01. Branch `vendor-sell-marks`, stacked on `profession-trainers` (PR #36).

## Intent

At the auction house the player learns too late that an item is not worth posting. While a vendor window is open,
the bags should show at a glance every item a vendor pays as much for as the auction house would leave after its fee,
so it can be sold on the spot.

## Behaviour

- While a merchant window is open, every bag slot is checked. A green border marks an item when it can go to the
  auction house (not bound), the vendor price is known, the item is in the last auction scan, and
  `lowest buyout x (1 - 5 % fee) <= vendor price x (1 + margin)`. Everything else stays unmarked: no data, no offer.
- The marks follow bag changes while the window is open and go away when it closes.
- A line under the merchant window: no scan yet: open the auction house and press Scan; with a scan: what the green
  border means, the margin and the age of the scan, and a hint to scan again when the scan is older than 7 days.
- Without a scan, a chat line once per session says the same. (How best to tell the player about the scan is open;
  the owner called it no priority.)
- Options: show the marks (on unless off) and the margin 0, 2, 5 or 10 % (default 5 %). Display only.
- The item tooltip already compares the auction and the vendor price (Tooltips.lua); no new tooltip line.

## Approach

SellMarks.lua in the core: a pure decision per item (Decide), the merchant note (Note), and the painting over the
game's own bag buttons (ContainerFrameCombinedBags and ContainerFrame1 to 13; EnumerateValidItems where the frame has
it, the named Item buttons otherwise). The frames found are logged in ns.db.sellMarksLog for the live check, because
the bag frames of WoW Forever 1.60.1 cannot be seen from the source. Bag replacement addons get no marks.

## Not in this version

A "sell all marked" button: selling stays the player's click.
