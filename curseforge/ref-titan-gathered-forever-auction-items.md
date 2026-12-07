# Titan Gathered Forever: Auction house

## Summary

Auction house module for Titan Gathered Forever: price scans, a Sell tab undercut, market history and your auction sales.

## Description

The Auction house module brings every auction house feature of Titan Gathered Forever. It scans prices, helps you price what you sell, shows how your own sales went and puts auction prices into the core's crafting and profit windows. Install it next to the core to use them. Disable it in the AddOns list to switch them all off; the core keeps working with vendor prices.

### Price scan

- With the auction house open, press **Scan prices** below its window, or use **Scan now** in the addon menu. One full scan reads the whole auction house.
- The list is read in small steps so the game does not stall. A progress bar beside the button shows the phase: waiting for the auction house, then the percentage and the number of auctions read. The chat reports when the list arrives, at every quarter of a long list and at the end.
- For every item the scan keeps the lowest buyout per unit. For the materials of your installed professions it also keeps the quantity on offer and the number of auctions. Bid-only auctions are ignored, because they have no price you can pay at once.
- The client allows a full scan about every 15 minutes. You can let the module scan by itself when the auction house opens, at most every 30 minutes (off by default).
- Prices are kept per realm. They can be cleared in the settings.

### Prices in item tooltips

- The lowest buyout of the item from the last scan, the number of auctions and how old the scan is.
- What the items in your bags and bank are worth at that price.
- What a vendor pays for it, and which of the two leaves more.
- Can be switched off in the settings.

### Sell tab undercut

- In the Sell tab, a row above the Buyout Mode check box has a combo box with 2, 5, 10 or 15 percent.
- When you pick an item to sell, the module searches the auction house for it and fills the Buyout price with the lowest existing buyout minus that percentage (per unit for stackable goods).
- Your own auctions are ignored. A price that would bring less than a vendor pays, after the auction fee, is raised to the lowest price that still beats the vendor, and the row says so in red. Nothing is filled when there is no other auction, and a price you type yourself is not overwritten.
- The row also shows what the sale brings after the fee and what a vendor pays for the same stack.
- Can be switched off in the settings.

### Market history

A panel at the left of the auction house when an item is selected in the Sell tab:

- The last scanned price of the item, with its date.
- A chart of your own confirmed sales of the item over the last 30 days, as net price per unit after the fee, with the best day marked. Without a sale it shows the price of the last scan.
- Your best sale ever of the item on this realm, with its date. Only your own sales count, never other players' auctions.
- **Current listing:** what the posting earns when it sells, the comparison with selling the same units to a vendor, what a failed auction loses in deposit and how many units must sell to cover it. A red warning appears when the posting is not worth the risk, or when a vendor pays more.

### Your auction sales

- When you open a mailbox, the module reads the inbox and records each sold auction once: the item, the stack size, the money received and, when the client gives the invoice, the price, deposit, fee and buyer. Nothing in the mailbox is taken, opened or changed.
- The **Economy** tab of the main window adds the auction sales to your merchant sales, quest rewards and coin from mobs, with gross amounts, fees and returned deposits.
- `/tgf sales` lists the number of sales and the newest ones in chat.

### Auction prices in crafting

- The reagent window shows the auction price of each material and what the missing materials would cost.
- The **Crafting profit** tab values every product at the better of the vendor price and the auction price after the fee, and shows the profit per craft. A product with fewer than three auctions is a thin market and can be hidden.

### Also included

The Auction items catalogue: a few extra supported items, such as tradeable crafting orders, shown in the material list.

### Without this module

The core starts and works normally. The Crafting profit tab and the reagent window use vendor prices and say that auction prices need this module. The Economy tab marks the auction row the same way, and the chat says once where the auction features went. Your scanned prices and recorded sales stay in the core's saved data, so enabling the module again brings them back.

### Requirements and installation

Requires **WoW Forever 1.60.1** and the **Titan Gathered Forever core 0.6.0 or newer**. Titan Panel is optional. Install `TitanGatheredForever_AuctionItems` in `Interface/AddOns/` beside `TitanGatheredForever`, then restart WoW. In the AddOns list the module appears under Titan Gathered Forever.

### Settings

Esc > Options > AddOns > Titan Gathered > Auction house: automatic scan, prices in tooltips, the Sell tab undercut and its percentage, Scan now and Clear scanned prices. The same switches are under Auction prices in the right click menu of the minimap button.

### Notes and limitations

The 5 percent auction fee is an assumption, not read from the client. Prices reflect the last scan and may become outdated. Sale times are estimated from the days a mail has left.

### Reporting issues

Include the core and module versions, the client build, the item IDs involved, the steps to reproduce and the expected result. A screenshot of the auction house window or the tooltip is useful.

## Upload reference (local notes)

Use **Summary** for the short project summary and **Description**, including its subsections, for the main project description. The notes below are preparation references and do not need to be pasted into the public description.

- Current local version: `0.6.0`.
- Intended client: WoW Forever 1.60.1, interface `16001`.
- Runtime folder: `TitanGatheredForever_AuctionItems`.
- Dependencies and integrations: the Titan Gathered Forever shared core is required (0.6.0 or newer for the auction features); Titan Panel is optional (since 0.5.177).
- Rename the CurseForge project title to "Titan Gathered Forever: Auction house" by hand; the slug and project ID stay. On the core project, list this module as an optional dependency.
- [400px PNG avatar](../titan-gathered-forever/artwork/v1/TitanGatheredForever_AuctionItems/avatar-400.png)
- [1024px PNG logo](../titan-gathered-forever/artwork/v1/TitanGatheredForever_AuctionItems/logo-1024.png)
- [64px PNG icon preview](../titan-gathered-forever/artwork/v1/TitanGatheredForever_AuctionItems/icon-64.png)
- [Original generated PNG](../titan-gathered-forever/artwork/v1/TitanGatheredForever_AuctionItems/master.png)
- [All artwork versions](../titan-gathered-forever/artwork/)

Suggested screenshots to capture in game: the Sell tab with the undercut row and Market history; an item tooltip with the auction price.
