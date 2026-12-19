# Titan Gathered Forever: Auction house 0.6.152

Requires the core 0.6.152.

This version fixes two bugs of the market history: a price that barely moved filled the chart from top to bottom, and an unchanged price read a red "-0.0%". Each fix is described under Fixed below.

## Changed

- **Best sale of this character.** Best sale net / unit in the market history shows the character's own best sale, like the chart, the units sold, the averages and the last sale, instead of the best of any character of the realm.

## Fixed

- **A flat price drew a steep line.** The chart scale spans at least a tenth of the price (and 2 copper), so a change of a fraction of a copper stays a flat line; the axis labels show the two ends of the scale.
- **"-0.0%" in red.** A trend that rounds to zero reads "0.0%" in white.
