# ShotFlix Builder Kit

I made ShotFlix Builder Kit for building maps in **Ballest of Them All**. It lets you use hidden finishes from the game files, find pieces stacked on top of each other, keep private notes for each track, and save builds to reuse on other maps.

## Requirements and installation

The kit requires **Ballest Plugin Manager 0.38.0 or later**. It runs on its own with Plugin Manager.

For a manual install from this repository, download the source and put its contents in a folder named `shotflix-builder-kit` inside your Ballest installation's `Ballest/Binaries/Win64/plugins` directory. Keep `info.toml`, `icon.png`, and the `.as` files directly inside that folder. Restart Ballest, open **Plugins**, and make sure **ShotFlix Builder Kit** is enabled. Open a local map in **Create** and click **builder kit** in the footer.

You can also turn on **ShotFlix Builder Kit Info** in the plugin's Settings for a quick guide to the four tabs.

Click **Minimize** to tuck the kit away while you build. The small **+** button restores the panel where you left off.

## Materials

1. Select one or more supported pieces in a local map. Hold **Shift** while clicking to add pieces to your selection.
2. Open **Materials** and click **Choose material**. Click a finish to apply it to every selected piece in its original position. The catalog stays open and the replacement pieces stay selected. Selections of 17 to 128 pieces ask for confirmation.
3. Click **Undo last replacement** to go back one change or **Restore original finish** to go back to each piece's starting finish. Changing the selection starts a new set of changes when you apply the next finish.

A finish change uses the editor's prefab workflow to replace the piece. It can change group membership and create several native undo steps. A single **Ctrl+Z** can bring the original back on top of its replacement. Use the kit's two undo buttons for material changes.

The catalog includes wood, glass, metals, concrete, ball and effect finishes, and finishes from the stadium and track assets. These are built-in game materials that are usually hidden from the editor's standard paint palette. Finishes have their own textures, colors, and transparency. The regular editor swatches can replace the selected finish, so choose a variant in the kit if you want to keep its wood grain or glass look.

Choose ordinary ramps, tracks, pipes, rails, shapes, bowls, tubes, bevel pieces, bumpers, tunnels, or supported glass and scenery pieces. Gameplay and special-rendered pieces such as checkpoints, working lights, moving machinery, decals, and hazards require a different editing path. Compatibility and visibility vary by piece and finish. Some animated, transparent, or effect materials can add rendering cost when used on many pieces.

## Build Inspector

Click **Count pieces** for the map total. **Find and highlight** flags extra pieces of ordinary geometry with matching classes, positions, rotations, and scales. Checkpoints, signs, and other gameplay objects are excluded. Pieces can match even when their finishes differ.

Review the highlights before choosing **Delete highlighted copies**. Confirming keeps one piece in each group. Press **Ctrl+Z** once to undo that deletion.

## Track Notes

Click **Use current track**, or enter a name and click **Open named track**. Click **New note**, enter a title and your note, then click **Save note**. Choose a track under **Saved tracks** and select a note to read it, edit it, or delete it. **Delete track folder** removes that track and its notes from the kit after confirmation.

Notes stay on your PC. **Copy note** copies the selected note's title and body. Use the kit to manage individual notes and track folders.

## Prefabs

Select at least two pieces and click **Save selection** in **Prefabs** or **Save selection as prefab** in **Materials**. Give the prefab a name so you can find it later. Each piece keeps its current finish, so a wood ramp and a glass ramp stay distinct.

Open another local map, choose the prefab under **Saved prefabs**, and click **Place prefab**. The editor places the copies as a new group in front of the camera. You can rename a prefab or delete its saved file from the same tab.

## Bug reports

If you find any materials that are invisible when applying them, please tag me in the Ballest of Them All Discord channel @Shotflix and tell me the name of the specific material.

For other bugs, tag me there with the tab you were using, the steps that reproduce the issue, and your Plugin Manager version. If the problem involves a finish, please include the editor piece you applied it to.

## Updates

### 0.3.23

- I brought back applying a finish to multiple selected pieces at once. I added confirmation for larger selections and kept both material undo buttons working for the whole selection.
- I fixed the broken punctuation in the Materials tab and made status messages wrap inside the panel.
- I tested finish changes on a bevel bumper, bevel cap, bowl, tube, and cylinder in the local editor.

### 0.3.22

- I expanded material replacement to more ordinary editor pieces, including bowls, tubes, bevel pieces, and scenery geometry.
- I kept all 370 original finishes and limited finish changes to one selected piece at a time.
- I limited duplicate deletion to ordinary geometry and kept the count for the whole map.
- I gave temporary material prefabs their own prefix and clean up leftover files when I first open a local editor map. Previously saved prefabs keep their names.
- I reduced undo tracking to one map scan per editor history change and documented the editor's undo and grouping behavior. The kit still has buttons to undo the most recent replacement or restore the original finish.
- I replaced the hard-coded notes file shortcut with **Copy note**.

### 0.3.18

- I added a **Minimize** button so I can clear the panel while building and return to the same tab and scroll position.
- Clicking a finish now applies it in place and keeps the selected pieces and the catalog open.
- I kept **Undo last replacement** for one change and added **Restore original finish** to go back to the finishes the selection started with.
