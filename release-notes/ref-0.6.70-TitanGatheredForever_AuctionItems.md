# Titan Gathered Forever: Auction house 0.6.70

Requires the core 0.6.70.

## Fixed

- **Market history missed sales.** A sale read from the mailbox kept its item only by name when the game had not loaded that item yet, and the Sell tab chart, trend and best sale skipped it. Showing an item in the Sell tab now counts the saved sales of the same name, and every such sale is matched again at login once the game knows the item. Gear with a random bonus (of the Owl, of Stamina) is still matched by its full name only.

## How the sales chart works

Your own completed auctions of the last 30 days on this character, net per unit after the fee, one point per day. The Trend needs sales on two different days; without sales the chart shows the price of your last scan.
