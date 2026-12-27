# ShotFlix Builder Kit

I made ShotFlix Builder Kit for building maps in **Ballest of Them All**. It lets you use hidden finishes from the game files, select groups of pieces by dragging a box, find stacked duplicates, keep private track notes, save builds to reuse on other maps, and snap or extend your track.

## Requirements and installation

The kit requires **Ballest Plugin Manager host 0.40.1 or later**. It runs on its own with Plugin Manager.

For a manual install from this repository, download the source and put its contents in a folder named `shotflix-builder-kit` inside your Ballest installation's `Ballest/Binaries/Win64/plugins` directory. Keep `info.toml`, both `.png` files, and the `.as` files directly inside that folder. Restart Ballest, open **Plugins**, and make sure **ShotFlix Builder Kit** is enabled. Open a local map in **Create** and press **F1** or click **builder kit** in the footer. Press **F1** again to hide the kit.

If you test in a developer sandbox, start Steam normally first and launch the sandbox with its own `-UserDir`. Material replacement uses temporary prefabs, so a sandbox with a shared game save folder can block the operation.

You can also turn on **ShotFlix Builder Kit Info** in the plugin's Settings for a guide to Materials, Build Inspector, Track Notes, Prefabs, Box Select, and Snap and Extend Pieces.

Click **Minimize** to tuck the kit away while you build. The small **+** button restores the panel where you left off.

## Video demos

- [Box Select](#box-select)
- [Materials](#materials)
- [Build Inspector](#build-inspector)
- [Track Notes](#track-notes)
- [Prefabs](#prefabs)
- [Snap Pieces](#snap-pieces)
- [Extend Build](#extend-build)

## Box Select

Open the dashed-square icon. In **Free camera**, click **Draw selection box**, then hold left-click and drag. In a preset view, drag directly on the map. Presets center on the track or the selected pieces. Use **Focus on selection** to recenter, hold right-click to look around, and use **W**, **A**, **S**, and **D** to move along the track. The presets include **Top down**, **Bottom up**, and four side views.

- **Drag left to right** to select pieces whose centers fall inside the box.
- **Drag right to left** to select pieces whose measured bounds touch the box. Pieces without measurements use their centers.
- The live count shows matching pieces while you drag. After release, the panel shows the total selected, including any whole groups.
- **Through pieces** includes hidden pieces. **Visible only** samples camera collision inside the box. Glass, effects, and overlapping bounds can produce different results from the rendered view. Pieces without measured bounds are skipped in this mode.

Use **Replace selection** to start a fresh selection when the box finds a match. Use **Add to selection** to keep the current highlights and gather pieces across multiple drags or camera views. Use **Remove from selection** to unhighlight the pieces you box over. The remaining pieces stay selected.

By default, Box Select includes all piece types, heights, and view depths. Use **Use selected piece as sample** to filter by type, finish, height, or distance from the camera. **Clear filters** restores the unfiltered settings. Enable **Skip room surfaces** to leave broad, flat walls, floors, and ceilings out of either drag direction. The filter uses the pieces' dimensions and proportions. Open **Materials** to paint the resulting selection. Prefab groups stay together. Box Select skips a group if an active filter would pull excluded pieces into the result. You can select up to 256 pieces. An oversized drag keeps the previous selection. Press **Escape** or right-click to cancel a drag.

https://github.com/user-attachments/assets/8b6bc17a-496b-4fa8-a905-fc0bb98ba29e

## Materials

1. Select up to 128 supported pieces in a local map. Hold **Shift** while clicking to add pieces or prefab groups to your selection.
2. Open **Materials**, click **Choose material**, and pick a finish.
3. For 17 or more pieces, click **Apply to selection** above the material categories. The prompt shows how many individual pieces will change. A group counts as the pieces it contains.
4. The catalog stays open and the finished pieces stay selected. Click **Undo last replacement** to go back one change or **Restore original finish** to go back to each piece's starting finish. Applying a finish to a different selection starts a new set of changes.

The kit prepares temporary copies offscreen while applying or restoring a finish. You can repaint several placed prefab groups in one batch, including copies whose hidden finishes reverted to a default material. Each group keeps its layout and position. Pieces that were already separate stay independently editable. A finish change uses temporary prefabs internally and can add several steps to the editor's undo history. Use the kit's two undo buttons for finish changes.

The catalog includes wood, glass, metals, concrete, ball and effect finishes, and finishes from the stadium and track assets. These are built-in game materials that are usually hidden from the editor's standard paint palette. Finishes have their own textures, colors, and transparency. The regular editor swatches can replace the selected finish, so choose a variant in the kit if you want to keep its wood grain or glass look.

Choose ordinary ramps, tracks, pipes, rails, shapes, bowls, tubes, bevel pieces, bumpers, tunnels, or supported glass and scenery pieces. The Materials tab supports 41 verified finishes across all eight Bend mesh options. Try **Copper** under **Metals**, **Arena white** under **Stadium, Track, and Other Finishes**, or the colored concrete finishes. The panel flags finishes that Ballest cannot render on a selected bend, including **Skatepark ramp wood** and **Dark clear coat**. Gameplay and special-rendered pieces such as checkpoints, working lights, moving machinery, decals, and hazards require a different editing path. Compatibility and visibility vary by piece and finish. Some animated, transparent, or effect materials can add rendering cost when used on many pieces.

If a previously saved piece has move or scale handles far from its mesh, select that piece and click **Details → Pivot → Default** in Ballest. This resets its saved pivot while keeping the piece in place. Save the map to keep the repair.

https://github.com/user-attachments/assets/f70331ba-78ec-4ce0-8a89-c2a3e89af8fe

## Build Inspector

Click **Count pieces** for the map total. **Find and highlight** checks stacked pieces across the editor. Ordinary geometry needs matching finishes in every material slot to qualify for batch deletion. Review stacks with mixed finishes individually. The scan also checks saved settings and finishes for other pieces. Start pads, checkpoints, and goal rings are protected, and the scan skips stacks it cannot verify.

Review the highlights before choosing **Delete highlighted copies**. Batch deletion removes extra geometry copies and keeps one piece per stack. Other confirmed stacks can be reviewed and removed individually. Press **Ctrl+Z** once to undo that deletion.

https://github.com/user-attachments/assets/49c201f5-73a8-439e-9dde-55fe7d2cbd6c

## Track Notes

Click **Use current track**, or enter a name and click **Open named track**. Click **New note**, enter a title and your note, then click **Save note**. Choose a track under **Saved tracks** and select a note to read it, edit it, or delete it. **Delete track folder** removes that track and its notes from the kit after confirmation.

Notes stay on your PC. **Copy note** copies the selected note's title and body. Use the kit to manage individual notes and track folders.

https://github.com/user-attachments/assets/330fb30e-f925-435c-9632-e435c6f9981f

## Prefabs

Select at least two pieces and click **Save selection** in **Prefabs** or **Save selection as prefab** in **Materials**. Give the prefab a name so you can find it later. Each piece keeps its current finish, so a wood ramp and a glass ramp stay distinct.

Prefab tools are available on local maps. To use a prefab on a track you plan to publish, place it while editing the local track and publish through Ballest as usual.

Open another local map, choose the prefab under **Saved prefabs**, and click **Place prefab**. The editor places the copies as a new group in front of the camera. You can rename a prefab or delete its saved file from the same tab.

Select one complete placed group and click **Copy placed prefab** to duplicate its layout and current finishes in front of the camera. This works with groups already on a reopened map. For up to 100 supported pieces on the same local map, use Ballest's regular **Ctrl+C** and **Ctrl+V** to paste pieces with their Builder Kit finishes. Give the kit a moment to restore the finishes after the game places the copies.

For a prefab placed or copied with the kit during the current editing session, **Deconstruct prefab** separates the group into individually editable pieces at their current positions, rotations, and scales. Each piece keeps its finish, and the saved prefab stays in the library. Deconstruction supports up to 128 pieces and checks the layout, finishes, and saved settings before committing. The move arrows follow the individual piece you select. Click **Return Deconstruct to Solid State** to regroup the latest deconstruction at its current positions.

https://github.com/user-attachments/assets/44643ddf-9e1b-4ffd-bb04-76383af6e396

## Snap and Extend Pieces

### Snap Pieces

Choose an anchor to keep it fixed, then select the pieces to move. **Preview Snap** shows how the riding edges will meet, and **Apply Snap** commits a clear preview. The tool can match width and riding height across supported ramps, tracks, pipes, wedges, and bent pieces.

Select one joined piece and click **Rotate** to turn it at its current seam. Apply the rotation and repeat as needed. Select the piece and its anchor together to try the anchor's other open endpoints. A red preview shows a blocked rotation.

https://github.com/user-attachments/assets/34408411-8f3f-4ee0-b3eb-0f7316ad1d49

### Extend Build

Select the pieces you want to reuse, either by hand or with **Draw selection box**. The **Skip room surfaces** checkbox is also available here. Pick how many pieces to add, then choose **Preview Extension**. The planner draws from the whole selection and looks for a clear continuation. It uses the count you chose and may skip a piece that does not fit. Selections with shapes such as cones and cylinders can repeat your existing arrangement. Start pads, checkpoints, and finishes stay in place.

Preview up to three distinct layouts when the editor geometry allows them. If the selected pieces form a row with uneven gaps, those distances repeat in order. Use **Snap Preview** to close those gaps or **Restore Spacing** to bring them back before clicking **Place Pieces**. **Remove Only What Was Added** removes the most recent extension.

https://github.com/user-attachments/assets/312716f3-42db-4a40-9e6b-f07da63d3efd

### Undo

The panel shows the number of consecutive **Ctrl+Z** presses needed to reverse an extension, deconstruction, or resized snap. Ballest can show temporary copies between presses. Finish the displayed sequence before making another edit.

## Bug reports

If you find any materials that are invisible when applying them, please tag me in the Ballest of Them All Discord channel @Shotflix and tell me the name of the specific material.

For other bugs, tag me there with the tab you were using, the steps that reproduce the issue, and your Plugin Manager version. If the problem involves a finish, please include the editor piece you applied it to.

## Updates

### 0.3.51

- Fixed Ctrl+C and Ctrl+V for grouped prefabs on local maps. Ballest can reset finishes during paste, including the gold doorknob on the Shire house. The plugin verifies the copied layout and saved finishes before replacing a faulty paste.
- Tested two consecutive pastes of a rotated, non-uniformly scaled 56-piece house. Both copies kept the original finishes and stayed separate.
- The group paste check supports up to 100 pieces. The script timeout is now 125 ms.

### 0.3.50

- **Box Select.** Large maps prepare their piece list when the tool opens. Dragging measures candidates in small batches and reuses projected positions while the camera stays still.
- **Prefab deconstruction.** Shows progress while separating and checking pieces. The final check verifies the original and replacement IDs without sorting the entire map.
- **Materials and native paste.** Repainting a placed prefab, restoring finishes, and preserving finishes on paste use the map's piece list without a full-map sort. Repainting reuses the same check for its undo state.

### 0.3.46

- **Materials and native paste.** Keep Builder Kit finishes when using **Ctrl+C** and **Ctrl+V** on up to 100 supported pieces. The mixed-finish test restored both finishes after pasting 100 pieces, with exactly 100 new pieces and no leftover helpers.
- **Curved pieces.** Apply 41 verified finishes to all eight Bend options. Testing covered every rendered material slot and confirmed that the curves kept their shape and position.
- **Move and resize gizmos.** Fresh material replacements keep the gizmo aligned with the piece. On Koi Pond, a previously saved eye shifted 62 cm when scaled to 90% along Y. After resetting its saved pivot with **Details → Pivot → Default**, the same resize after reopening moved it 0 cm.
- **Box Select.** Select up to 256 pieces and keep the highlights while switching tools. An oversized drag keeps the previous selection. Both 175-piece Halo characters stayed selected when switching to Prefabs and saving.
- **Build Inspector.** Batch duplicate removal requires matching material slots. Review stacks with mixed finishes individually. Protected course pieces stay in place, and one editor Undo restores a batch deletion.
- **Prefabs, Snap, and Extend.** Prefab actions are limited to local maps. The panel shows the full **Ctrl+Z** count for Extend Build, Deconstruct prefab, and resized snaps. Interrupted staging cleans up temporary pieces.

### 0.3.45

Changes since the previous public release, 0.3.35.

- Added **F1** to show or hide the kit and updated its Settings guide.
- Added **Snap Pieces** and **Extend Build**, including riding-edge alignment for wedges and bent assets, repeatable rotation at the same seam, distinct layout previews, and extension removal.
- Extend Build draws from selected shapes as well as pieces with riding edges. It keeps the requested count and preserves the selected pieces' finishes. Uneven spacing can be kept, snapped closed in the preview, or restored before placing.
- **Skip room surfaces** is available in Box Select and Extend Build. Box selections carry over to Materials.
- Material replacement and restoration stage working copies offscreen. Large replacements split the work across frames to keep the editor responsive.
- Prefab deconstruction stages the work offscreen, verifies the full layout and saved properties, and keeps each piece's move arrows aligned. **Return Deconstruct to Solid State** regroups the most recent deconstruction.
- Reduced visible editor flashes during duplicate highlighting, material replacement, resizing, and deconstruction.
- Requires Plugin Manager host **0.40.1** or later. Tested locally with **0.40.2**.

### 0.3.35

- Added Box Select with seven camera views, bounded preset movement, sample filters, and Replace, Add, and Remove modes.
- Drag direction switches between selecting piece centers and touching bounds. The drag shows a live match count and offers a Visible only filter.
- Improved duplicate checks. Start pads, checkpoints, and goal rings are protected. Ordinary geometry can be cleaned up in batches, and other verified stacks can be reviewed individually.
- Copy a complete prefab group already on the map, including groups placed in a previous editing session.
- Tested on host 0.39.0 with layered pieces, six preset views, mixed-finish groups, and a 4,225-piece stress map.

### 0.3.28

- Repaint several placed prefab groups together while keeping each group separate and in place. **Undo last replacement** and **Restore original finish** work on the whole batch.
- Use **Copy placed prefab** on a supported group after reopening its map to preserve its layout and hidden finishes.
- Tested on Plugin Manager 0.39.0 with 100 pieces across 20 Driftwood groups, plus a batch of all 60 pieces from the map's 12 gray pasted copies.

### 0.3.26

- I extended duplicate detection to more editor categories and added a saved-settings check for pieces outside ordinary geometry.

### 0.3.24

- I kept all 370 original finishes and expanded material replacement to more editor pieces, including bowls, tubes, bumpers, and scenery geometry.
- I made batch finish changes keep the pieces separate, capped them at 128 pieces, and added confirmation for selections of 17 or more. Both material undo buttons work on the batch.
- I added **Copy placed prefab** and **Deconstruct prefab** in the Prefabs tab.
- I fixed the broken punctuation in the Materials tab and made status messages wrap inside the panel.
- I limited duplicate deletion to ordinary geometry and kept the count for the whole map.
- I separated temporary prefabs from the saved library and added cleanup when opening a local editor map.
- I reduced undo tracking to one map scan per editor history change and documented the editor's undo and grouping behavior.
- I replaced the hard-coded notes file shortcut with **Copy note**.

### 0.3.18

- I added a **Minimize** button so I can clear the panel while building and return to the same tab and scroll position.
- Clicking a finish now applies it in place and keeps the selected pieces and the catalog open.
- I kept **Undo last replacement** for one change and added **Restore original finish** to go back to the finishes the selection started with.
