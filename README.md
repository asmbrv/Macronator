# Macronator

![Interface Version](https://img.shields.io/badge/Interface-30300-blue)
![WoW Version](https://img.shields.io/badge/WoW-3.3.5a-orange)
![Status](https://img.shields.io/badge/Status-Stable-green)

Macronator extends the World of Warcraft 3.3.5a Macro UI with searchable icons, longer macro bodies, an expanded Character tab, spellbook drag-and-drop, and two visual styles. The optional Forever companion supplies a separate Forever-style interface.

<img width="1126" height="682" alt="Captura de tela 2026-12-11 110429" src="https://github.com/user-attachments/assets/8ae49f40-8557-456c-87d0-a14079a6c0c1" />

<img width="1109" height="664" alt="Captura de tela 2026-12-11 110454" src="https://github.com/user-attachments/assets/4bc79cc5-e8ce-4636-bdab-935eeb74ddb3" />

## Features

- **1023-byte macro bodies.** The editor counts bytes, enforces the secure `macrotext` limit, and rejects spell inserts or saves that would exceed it. Bodies shorter than 256 bytes use the native macro API. Bodies from 256 through 1023 bytes are stored in SavedVariables and run through secure action buttons.
- **36 visible slots per tab.** Account macros use the client's 36 account slots. The Character tab combines the client's 18 native character macros with 18 Macronator virtual macros stored per character.
- **Virtual macro management.** Create, edit, save, and delete virtual character macros. Deleting native or virtual macros compacts the relevant data and keeps secure button bodies associated with the correct macro.
- **Spellbook drag-and-drop.** Drag a spell onto the command editor to append `#showtooltip Spell Name` and `/cast Spell Name(Rank X)`. The macro name and tooltip omit the rank. If the spell texture matches an available macro icon, Macronator selects it. Spell insertion respects the 1023-byte limit.
- **Icon search.** Search macro icons using a case-insensitive literal substring. The query is limited to 16 characters. Filtered results retain the correct icon mapping while scrolling and selecting.
- **Transactional popup editing.** Create opens with empty Name and Search Icon fields. Edit preloads the saved name and icon. Cancel clears the search and restores the original name and icon when editing; cancelling a new macro leaves its name empty. Confirm supports changing only the icon without clearing an existing name.
- **Contextual details.** The command editor, character counter, large icon preview, macro name, and Edit Info control are hidden until a valid macro is selected.
- **Per-character long-body storage.** Account long bodies, native character long bodies, and virtual character macros are stored separately in the declared SavedVariables.

## Installation

1. Install the `Macronator` folder into `Interface\AddOns`.
2. Optionally install `Macronator_Forever` alongside it to use the Forever visual style. The companion depends on Macronator.
3. Enable the desired addons in the AddOns list and reload the interface.
4. Open the game's Macro window through the normal Menu > Macros command.

The Base addon declares [DragonUI](https://github.com/NeticSoul/DragonUI) as an optional dependency to coordinate ownership of the macro windows when DragonUI is enabled. 
Macronator remains usable without DragonUI.

## Saved data

The Base TOC declares:

- `StoredMacros` — account macro bodies that exceed the native macro body storage threshold.
- `StoredMacrosPerCharacter` — native character macro bodies that exceed the threshold.
- `MacronatorVirtualCharacterMacros` — per-character virtual macro entries for logical Character slots 19–36, including name, icon, and body.

The virtual Character slots are Macronator-managed entries. They do not increase the number returned by the client's `GetNumMacros()` API and are not visible to other addons as native macros.

## Runtime and compatibility

- Target client: World of Warcraft Wrath of the Lich King 3.3.5a (`Interface: 30300`).
- Target Lua runtime: Lua 5.1.
- Secure action button attributes are not changed during combat lockdown.
- The addon overrides the relevant Blizzard Macro UI handlers after `Blizzard_MacroUI` loads. It does not require editing the client's FrameXML.
- Saved data and macro IDs are range-checked before use; invalid stored entries are skipped and reported instead of being used as secure macro data.
