# Macronator

Addon for the World of Warcraft 3.3.5a client (`Interface: 30300`) that extends the built-in Macro UI. It supports macro bodies up to 1023 bytes, adds icon search, provides up to 36 visible character macros, and adjusts the native macro windows without editing the game's FrameXML.

## Files and load order

The `.toc` loads these Lua files in order:

1. `Macronator.lua` — macro storage, editing, execution and the main Macro UI overrides.
2. `IconSearch.lua` — icon cache, search box, filtered grid and icon selection.
3. `MacronatorLayout.lua` — window appearance, dimensions, anchors and DragonUI coexistence.

The addon declares `DragonUI` as an optional dependency. Macronator works without DragonUI; when DragonUI's `stockpanels` module is active, the layout code claims the two macro windows so DragonUI does not reskin them. If the optional `Macronator_Forever` companion is loaded, the base delegates window setup to its Forever layout; otherwise, this addon's base layout is used.

The main-window title is `Macronator` in both layouts. The base addon owns macro data, popup behavior, and the standard layout; the optional Forever addon supplies its own bundled artwork and final layout when enabled.

## Features and limits

- Account tab: 36 native account macros.
- Character tab: 36 visible slots. The first 18 use native character macros; slots 19–36 are Macronator virtual macros stored per character.
- Macro details (editor, counter, large preview and Edit Info) appear only when a valid macro is selected.
- Macro body: maximum 1023 bytes. Bodies under 256 bytes are stored by the client API. Longer bodies are stored in SavedVariables, while the native macro contains a `/click ExtraMacros<ID>` wrapper. A secure action button executes the stored body.
- Dragging a spell from the spellbook onto the macro command editor appends `#showtooltip Spell Name` and `/cast Spell Name(Rank X)` using the spellbook's localized name and rank. The tooltip line and selected macro name omit the rank; the macro name is limited to 16 characters. When its texture matches a macro icon, the selected macro adopts that icon too. The command is rejected if it would exceed the 1023-byte body limit.
- Icon search: case-insensitive literal substring search; maximum 16 characters. Typing a new query returns the filtered list to its first page.
- Popup field hints: a visual-only `Name` hint appears inside the empty name field for a new macro, and `Search Icon` appears inside the empty icon-search field. The hints are not edit-box values and do not affect validation or filtering.
- Opening Create clears both popup fields before the initial state is captured; opening Edit keeps loading the saved macro name.
- When `Macronator_Forever` is loaded, it skins the popup name and icon-search fields with a locally bundled copy of ACP Forever's `commonsearch.blp`; the base-client appearance remains unchanged without the companion.
- Macro popup edits are transactional: opening Edit loads the selected macro's current name (including virtual character macros) and snapshots its name and icon. Cancel clears icon search, restores the saved name/icon when editing, and leaves a new macro's name empty. Confirm commits the name/icon; if the name field is cleared during an edit, the existing name is preserved so an icon-only change cannot erase it.
- The layout retains the built-in Macro UI and Blizzard client textures/templates where possible.

The extra 18 character slots are addon-managed entries, not additional slots returned by the client's `GetNumMacros()` API. They are visible and editable in Macronator, but other addons that only query the native macro API will not see them as native macros.

## Saved data

The TOC declares the following variables:

- `StoredMacros` — long account macro bodies, keyed by the account macro's global ID.
- `StoredMacrosPerCharacter` — long native character macro bodies, keyed by their global macro IDs (normally 37–54).
- `MacronatorVirtualCharacterMacros` — per-character virtual macro records. Logical slots 19–36 contain `name`, `icon`, and `body`; their secure button IDs are `36 + slot` (55–72).

Deleting a native macro compacts the corresponding long-body table and refreshes secure-button bodies so they remain attached to the right macro. Deleting a virtual macro compacts the virtual slots and clears the unused secure button.

## Main window layout reference

Current Base values in MacronatorLayout.lua:

- Main window: 476 × 530 px, centered on screen.
- Main grid: 9 columns × 4 rows; 42 px buttons with 6 px gaps, 36 px icons anchored 1 px down. The centered grid leaves 25 px side margins inside the frame.
- Selected macro cluster: 51 × 51 px button, 44 × 44 px icon, 55 × 55 px stock slot rim, and 74 × 74 px outer background. The cluster is anchored to the middle grid column; the icon and frame are centered together. Edit Info sits 5 px left of the preview edge, and the macro name is left aligned above the button.
- Macro command background: 410 × 101 px, centered at top offset (0, -371). The scroll frame is 379 × 84 px at (0, -379); the edit box is 365 × 78 px.
- Command scrollbar: 10 px wide, anchored at (5, -18) and (11, 18) relative to the scroll frame's right side.
- Main frame background opacity: 0.80; command-field fill opacity: 0.62.
- Create and Delete buttons are 84 × 24 px, 18 px from the respective bottom corners. The close button is 5 px from the top and right edges.

When the Forever companion is active, it owns all final visual anchors. Base layout values are only the shared 3.3.5a geometry scaffold and are not reapplied over Forever.

## New macro window layout reference

Base popup values in MacronatorLayout.lua:

- Popup: 400 × 393 px, 6 px to the right of the main window.
- Icon grid: 8 columns × 7 rows; 40 px buttons, 2 px gaps, 34 px icons anchored 1 px down.
- Name field: 170 × 24 px at (30, -18) from the popup's top-left. Icon search: 165 × 24 px at (30, 26) from its bottom-left. Both have a 16-character limit and text insets (0, 16, 0, 7).
- Base popup reuses the built-in macro-name field art for Search Icon. Its icon scrollbar is 13 px wide; track height is calculated from the 8 × 7 grid (floor(gridHeight × 0.85) + 3).
- Confirm and Cancel are 84 × 24 px on the footer row, with an 18 px bottom/right inset and 6 px between them.
- Main and popup background opacity: 0.80.

Forever companion popup values:

- Popup stays 400 × 393 px and uses the bundled Forever frame art, with the top rail and corners mirrored from the bottom artwork.
- Name and Search Icon fields are 160 × 22 px with the ACP Forever art, GameFontHighlightSmall, text insets (16, 20, 0, 0), a magnifier in Search Icon, and clear buttons. Both keep the 16-character limit.
- The Forever icon scrollbar uses 13 px arrows and 8 px thumb caps; its track is anchored to the visible icon grid and leaves room for both arrows.
- The Forever command editor matches the full rendered grid width, sits 5 px below the columns, and uses a borderless dark fill at 0.38 alpha. Its preview icon is 48 × 48 px inside the unchanged 51 px slot and rim, with a 1 px downward offset; name and Edit Info remain centered on the preview, with Edit Info in the footer row.

The Base owns macro behavior and the standard appearance. The optional Forever companion owns its bundled Forever artwork and final Forever anchors. It does not depend on DragonUI or external art files.

## Client resources and APIs

The addon uses assets and templates shipped with the 3.3.5a client, including `SecureActionButtonTemplate`, `MacroPopupButtonTemplate`, `InputBoxTemplate`, `Interface\\Buttons\\WHITE8X8`, and `Interface\\DialogFrame\\UI-DialogBox-Border`. It uses the 3.3.5-era Macro UI functions and globals such as `GetNumMacros`, `GetMacroInfo`, `CreateMacro`, `EditMacro`, `DeleteMacro`, `GetMacroIconInfo`, `FauxScrollFrame_*`, and `MacroFrame_*`.

The standard 3.3.5 Macro UI has 36 account slots and 18 native character slots. Macronator limits macro bodies to 1023 bytes, matching secure `macrotext` execution. The command editor enforces the byte limit as the user types and the counter displays bytes used, so multibyte UTF-8 characters consume more than one unit. Longer-than-native bodies are stored outside the native macro record and executed through secure action buttons.

## Installation and basic use

1. Place the `Macronator` folder under `Interface\\AddOns`.
2. Ensure `Macronator.toc` is enabled in the AddOns list.
3. Open the client's normal Macro window. Macronator replaces the relevant Macro UI functions when `Blizzard_MacroUI` loads.
4. Create or select a macro, edit its command body, and use the icon search field in the new/edit popup to filter icons.

## Validation notes

The implementation targets Lua 5.1 and WoW interface version 30300. The source has been reviewed against the 3.3.5 FrameXML, but visual and secure execution behavior should still be confirmed in the actual client after functional changes. In particular, test account and character macro creation/deletion, macros around the 255-byte native threshold, 1023-byte bodies, virtual character slots, icon selection after scrolling, and combat lockdown behavior.

## References

- [WoW 3.3.5 interface files](https://github.com/wowgaming/3.3.5-interface-files) — reference FrameXML, including `Blizzard_MacroUI` and secure templates.
- [Secure macrotext discussion on the Blizzard forums](https://us.forums.blizzard.com/en/wow/t/abbreviations/402577) — confirms the 1023-character `macrotext` limit.
