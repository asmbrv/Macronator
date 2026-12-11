Macronator - Forever Style
==========================

This optional addon applies the Forever layout and visual treatment to the Macronator
windows. Macronator remains required for macro behavior. When this companion is loaded,
the base detects it and delegates macro-window setup to Forever. Forever uses the base
3.3.5a layout as its geometry foundation, then owns the final Forever-specific anchors
and artwork. Without this companion, Macronator uses its base layout.

The skin is self-contained. It does not call DragonUI or ForeverLogin APIs and does not
load artwork from either addon or from an MPQ patch. Every runtime texture it uses is
bundled under Textures/ and loaded through the Macronator_Forever addon path.

Art included in this folder:
- ForeverUI window chrome, dialog chrome, tabs, basic controls, and red-button atlas.
- The ACP Forever `commonsearch.blp` atlas, bundled locally for the popup name and icon-search fields.
- ForeverLogin square icon-button states and tiled rock window background.

The popup name and icon-search fields match the ACP Forever field geometry: 160 × 22 px,
8 × 20 px end slices, GameFontHighlightSmall, middle vertical alignment, and 16/20 px
text insets. The search field also uses ACP's magnifier, and both fields have the same
clear-button art and position. Both preserve the 16-character limit, and recurring layout
passes do not reset the insets.
GlueXML's AddonList parent is scaled to 1.40; Macronator keeps the same field dimensions
without scaling only the popup control, which would collide with Confirm.

To disable the Forever look, disable Macronator - Forever Style in the AddOns list and
reload the UI. Macronator continues to work with its base-client appearance.

Current layout reference
------------------------
The main window uses the Base 476 × 530 px frame as its geometry scaffold, then Forever owns its final anchors and artwork. The editor, character counter, selected-macro preview and Edit Info stay hidden until a valid macro is selected. The main grid is 9 × 4; the command editor spans the rendered column width and sits 5 px below the grid. The selected preview is centered beneath the editor, with the macro name below the slot and Edit Info aligned with the Create/Delete footer row.

The popup remains 400 × 393 px. Its name and Search Icon fields are 160 × 22 px, use the bundled ACP Forever field art and a 16-character limit. The main preview icon is 48 × 48 px inside the unchanged 51 × 51 px slot and rim; its independent anchor is 1 px left and 1 px lower than the previous position. Slot emblem textures are positioned 3 px higher and 1 px left relative to their rims; they are 2 px wider and taller on regular slots. The large preview emblem is 5 px wider and taller than its original size, including the latest additional 2 px. The command field uses a borderless black fill at 0.38 alpha; scrollbar arrows are 13 px and thumb caps are 8 px.
Artwork and code provenance
---------------------------
- ForeverUI atlas artwork was copied from the local DragonUI texture folder.
- `commonsearch.blp` was copied from the ACP Forever companion and is loaded from this addon's own Textures folder.
- Square slot buttons and the rock background were copied from the local ForeverLogin
  extracted asset folder.
- DragonUI source-derived portions and third-party notices retain their accompanying
  notices in Licenses/. World of Warcraft artwork remains the property of Blizzard
  Entertainment and is included for use with the World of Warcraft interface only.

The base contains a small dispatch hook so it can select the Forever layout when this
companion is loaded. Macro behavior and data handling remain in Macronator.
