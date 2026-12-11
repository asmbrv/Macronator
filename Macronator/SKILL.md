# Macronator Maintenance Skill

Use this guide when reviewing or changing the Macronator addon in this folder. Read `README.md`, `Macronator.toc`, and the relevant Lua file before editing; the current source is the authority if an older note differs.

## Scope and load sequence

Keep Macronator self-contained. Do not edit the client's original FrameXML to implement Macronator behavior. Preserve the existing optional integration with DragonUI and avoid changing unrelated DragonUI panels.

The TOC loads `Macronator.lua`, `IconSearch.lua`, then `MacronatorLayout.lua`. Their responsibilities are:

- `Macronator.lua`: saved macro bodies, secure execution buttons, 36-slot character tab, native macro create/edit/delete/save overrides, and virtual macro details.
- `IconSearch.lua`: searchable icon list, filtered scrolling, and mapping visible buttons to actual icon IDs.
- `MacronatorLayout.lua`: base window dimensions, anchors, controls, scrollbar art, DragonUI ownership, and layout dispatch to the optional Forever companion.

## Invariants to preserve

1. Keep the icon search limit at **16 characters** in both `IconSearch.lua` and `MacronatorLayout.lua`. This is an intentional user-selected value; do not raise it automatically.
2. Keep the command body limit at **1023 bytes**. Native macro bodies below 256 bytes are written directly with `EditMacro`; bodies of 256–1023 bytes are kept in Macronator's SavedVariables and executed through `/click ExtraMacros<ID>` secure buttons.
3. Respect native slot IDs: account macros are 1–36; native character macro IDs are 37–54. The addon exposes character logical slots 19–36 as virtual entries, mapped to secure IDs 55–72.
4. Whenever a native macro is deleted, shift the matching long-body SavedVariables entries with the client macro IDs, update each moved wrapper, update its secure button body, and clear the final stale slot. Apply the equivalent compaction to virtual slots when deleting a virtual entry.
5. Secure button attributes must not be changed while `InCombatLockdown()` is true. Preserve the existing lockdown guards around creation, editing, saving, deletion, and secure-body updates.
6. In the icon grid, button IDs are the visible slot positions. The click handler combines the FauxScrollFrame offset with that visible slot, then maps the filtered list index to the real macro icon ID. Do not put the real icon ID directly into the button ID; the native click path also adds the scroll offset.
7. Search is a case-insensitive literal substring match. Reset the FauxScrollFrame offset and scrollbar value on each new search query.
8. Keep edits compatible with the client's Lua 5.1 runtime and 30300 FrameXML. Avoid newer Lua syntax, APIs, or assumptions from current Retail WoW.
9. Preserve current Base dimensions recorded in README.md: main 476 × 530 px, popup 400 × 393 px, 9 × 4 main grid, 8 × 7 popup grid, Base selected icon 44 × 44 px, and command scrollbar 10 px. Forever owns separate anchors and art; consult its companion README and source before changing it.
10. If `Macronator_Forever` is loaded, route window setup to `MacronatorForeverLayout.Apply`; do not reapply base anchors or attach a `MacroFrame_Update` layout hook in Forever mode. Without the companion, retain the base layout path.
11. On Create, clear name and icon-search fields before taking the popup snapshot. On Edit, load the selected macro's current name before taking the snapshot, including native API macros and Macronator virtual character slots. Cancel must clear icon search, restore the opening name and icon on edits, and leave the name empty for a new macro without committing changes. Confirm should use the populated field; the core edit handler also preserves the existing name if the field is blank when confirming an icon-only edit.
12. Keep the icon search field at 16 characters. Do not force-enable Confirm as a workaround: opening an edit with the existing name populated should let the stock `MacroPopupOkayButton_Update` enable it.

## Function map

### `Macronator.lua`

- `setbody(index, body)` creates/configures the secure action button for a long body.
- `clearbody(index)` clears the secure button attributes when an entry no longer needs them.
- `getVirtualMacroCount`, `getVirtualMacroSlotForID`, and `getFirstFreeVirtualSlot` manage the per-character virtual range.
- `setCharacterMacros` switches the main UI to the extended character range.
- `new` handles native account macros, native character macros, virtual character macros, and editing macro name/icon.
- `save` validates the 1023-byte limit and chooses native storage or the long-body sidecar path.
- `deleteVirtualCharacterMacro` compacts virtual entries and selection state.
- `delete` removes native or virtual entries and keeps sidecar bodies and secure buttons synchronized.
- `update` fills the 36 macro buttons, selected macro details, and New/Delete enabled states.
- `refreshVirtualMacroPopup` and `initializeVirtualMacroPopup` restore the virtual macro name/icon in the built-in popup.
- The `ADDON_LOADED` handler initializes saved variables and installs overrides when `Blizzard_MacroUI` is available.

### `IconSearch.lua`

- Caches icon paths from `GetNumMacroIcons()` and `GetMacroIconInfo()`.
- Creates `MacroPopupSearchBox`, filters the cache, resets scrolling, and refreshes the grid.
- Replaces `MacroPopupFrame_Update` to draw the filtered list in the layout's 8 × 7 grid.
- Assigns a click handler that maps the visible slot and scroll offset back to the original icon ID before calling `MacroPopupButton_SelectTexture`.

### `MacronatorLayout.lua`

- Claims the macro windows from DragonUI's stock-panels module when it is active, and hides conflicting artwork.
- Applies the client dialog border and dark backgrounds, lays out the main grid/details/command editor, and restores the command scrollbar art.
- Rebuilds and positions the new/edit macro popup, icon grid, search field, scrollbar, and footer controls.
- Shows visual-only `Name` and `Search Icon` hints inside the corresponding empty popup fields; keep them as FontStrings so they never enter macro data or icon-search queries. Preserve the search field's existing filter script by adding hooks rather than replacing it.
- `installPopupTransactionBehavior` preloads the selected name before capturing the popup snapshot, restores the name/icon on Cancel, and updates the stock Confirm state.
- Selects the Forever companion when loaded; otherwise applies the base layout. In Forever mode, hand off on macro-frame show/hide events and avoid repeated layout work on `MacroFrame_Update`.
- The Base title text is `Macronator` in both the base layout and Forever. Keep title changes in the appropriate owning layout rather than relying on the companion to rename the base window.

### `Macronator_Forever/MacronatorForeverSkin.lua`

- This optional companion owns only the Forever visual skin and its anchors. Keep all Forever artwork and textures inside the companion folder. Do not edit `MacronatorLayout.lua` to implement a Forever-only visual change.
- The main window uses the shared Forever frame artwork. Its tabs are centered over the grid; the grid is centered with a +6 px visual correction. The tabs' group anchor is at horizontal correction `-1` px and top offset `-48` px. Preserve these tuned positions unless requested.
- The Forever main window's command editor is sized to the column series and sits 5 px below it. The selected preview is centered under the editor; the macro name is centered under the preview; Edit Info centers horizontally on the preview while staying in the footer row. Create aligns with the visible left edge of the first column; Delete stays on the symmetric right margin.
- The Forever grid uses a dark empty-slot emblem and the bundled bronze Forever border. Its legacy selected slot highlight is suppressed after each macro/tab refresh; the Base's `SetChecked` state must not be allowed to restore a stock rim. Preserve logical selection through `MacroFrame.selectedMacro`.
- The main-window title uses a fixed-width centered text region on the Forever top rail. The Forever popup reuses the main-window frame art and mirrors the bottom rail and both bottom corners vertically at the top. Its dark fill is separately inset to meet the inner border; adjust that fill only when correcting a border gap, never by moving popup controls.
- The popup is 400 × 393 px (the base popup reduced by 23 px at the top), 6 px right of the main window. Keep the established icon grid and controls in place. Both fields are 160 × 22 px, limited to 16 characters, and use the bundled `commonsearch.blp` art, matching text insets, magnifier, and clear buttons.
- The visual-only `Name` and `Search Icon` hints are anchored with a +1 px Y offset in WoW coordinates. A smaller positive Y value moves them downward; do not change field or artwork anchors when adjusting hint text.
- Popup and command scrollbars use the Forever arrows/thumb dimensions (13 px arrows and 8 px thumb caps). Check that the thumb does not overlap the lower arrow after any track-height change.
- Both popup clear buttons appear only when their field contains text. Cancel clears search and restores the saved name/icon when editing, or leaves the name empty for a new macro. Create opens with both fields clear; Edit opens with the saved macro name preloaded.

## Safe change procedure

1. Before each planned stage, save a copy inside the affected addon folder under Etapa X - XXXXX; never overwrite an existing stage backup.
2. Identify whether the requested change belongs to macro data logic, icon search, or layout; avoid editing all three files for a localized change.
3. Preserve the existing saved-variable schema unless a migration is included and documented.
4. Check the native and virtual paths separately, especially character IDs near 18/19, long bodies at 255/256 bytes, the final native macro, and virtual slots 19/36.
5. Check that icon clicks work on the first page and after scrolling, both with an empty filter and a filtered list.
6. Review against the original 3.3.5 FrameXML. If a Lua 5.1 parser or client is available, use it; otherwise clearly state that in-client behavior remains unverified.
7. Keep the user informed of changes, what was checked, and any remaining limitation. Do not state that code was tested in game unless it was.
