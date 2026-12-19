# Titan Gathered Forever 0.6.152

Update from 0.6.150. This text is the changelog for the release page.

This version makes the market history of the auction house easier to read: the price chart no longer turns a price that barely moved into a steep line, and the best sale is the character's own, like the rest of the panel. Only the Auction house module changed; the core and the other modules are the same as in 0.6.150 apart from their version.

It also fixes two bugs: a price that barely moved filled the market history chart from top to bottom, and an unchanged price read a red "-0.0%". Each fix is described under Fixed below.

## Changed

- **Best sale of this character.** Best sale net / unit in the market history showed the best sale of any character of the realm, while the chart, the units sold, the averages and the last sale are the character's own. It now shows the character's own best sale, kept per character apart from the sales history.

## Fixed

- **A flat price drew a steep line.** The scale of Your sales net / unit ran from the lowest to the highest point, so a change of a hundredth of a copper filled the whole chart while both axis labels read the same price. The scale now spans at least a tenth of the price (and 2 copper), so such a price stays a flat line, and the axis labels show the two ends of the scale.
- **"-0.0%" in red.** The trend is rounded to the tenth it shows before its sign and colour are chosen: a change that rounds to zero reads "0.0%" in white.

## Known limitations

- Sales that the sales history had already forgotten before this version are known only for the whole realm, so they do not count toward a character's best sale.

## Upgrading

Install the core and the modules of the same version. A /reload is enough. Titan Panel stays optional.
