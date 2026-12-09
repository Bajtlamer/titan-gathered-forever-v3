# Titan Gathered Forever 0.6.114

Update from 0.6.111. This text is the changelog for the release page.

This version gives the Discovery module its own minimap button, so its window opens without Titan Panel and without the chat command.

## Added

- **Discovery minimap button.** With the Discovery module installed, a second button with the Discovery icon sits on the minimap edge next to the main one, at the same distance as the other minimap buttons. Left click opens the Discovery window, right click the Titan Gathered Forever menu, and dragging moves it around the minimap; its position is saved apart from the main button. Pointing at it shows the Discovery state and counts.
- **Switch for the Discovery button.** On by default. It is in the right-click menu (Display, Show the Discovery minimap button) and on the General page of Esc, Options, AddOns, Titan Gathered Forever. Both switches show only while Discovery is loaded.

## Changed

- **The Discovery entry of the menu stands out.** Titan Gathered Forever: Discovery in the right-click menu is green and carries the module icon.

## Fixed

- **Discovery minimap button distance (internal steps 0.6.112 and 0.6.113).** The new button first looked detached below the minimap, then stood closer to the minimap than the other buttons; it now sits at the same distance as the main button and the buttons of other addons.

## Upgrading

Install the core and the modules of the same version. A `/reload` is enough when updating from 0.6.111; Titan Panel stays optional.
