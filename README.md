# ShotFlix Builder Kit

I made ShotFlix Builder Kit for building maps in **Ballest of Them All**. It lets you use hidden finishes from the game files, find pieces stacked on top of each other, keep private notes for each track, and save builds to reuse on other maps.

## Requirements and installation

The kit requires **Ballest Plugin Manager 0.38.0 or later**. It runs on its own with Plugin Manager.

For a manual install from this repository, download the source and put its contents in a folder named `shotflix-builder-kit` inside your Ballest installation's `Ballest/Binaries/Win64/plugins` directory. Put `info.toml` and the `.as` files directly inside that folder. Restart Ballest, open **Plugins**, and make sure **ShotFlix Builder Kit** is enabled. Open a local map in **Create** and click **builder kit** in the footer.

You can also turn on **ShotFlix Builder Kit Info** in the plugin's Settings for a quick guide to the four tabs.

## Materials

1. Select a supported piece or group of pieces in the local editor.
2. Open **Materials**, click **Choose material**, and pick a finish from the category list.
3. Click **Replace in place** to apply it at the selected pieces' existing positions. Click **Undo last replacement** to restore the previous finish.

The catalog includes wood, glass, metals, concrete, ball and effect finishes, and finishes from the stadium and track assets. These are built-in game materials that are usually hidden from the editor's standard paint palette. Finishes have their own textures, colors, and transparency. The regular editor swatches can replace the selected finish, so choose a variant in the kit if you want to keep its wood grain or glass look.

Start with ordinary ramps, tracks, pipes, rails, flat glass, and shapes. Compatibility and visibility vary by piece and finish. Some animated, transparent, or effect materials can add rendering cost when used on many pieces.

## Build Inspector

Click **Count pieces** for the map total. **Find and highlight** flags extra pieces of the same class with matching positions, rotations, and scales. Pieces can match even when their finishes differ.

Review the highlights before choosing **Delete highlighted copies**. Confirming keeps one piece in each group. Press **Ctrl+Z** once to undo that deletion.

## Track Notes

Click **Use current track**, or enter a name and click **Open named track**. Click **New note**, enter a title and your note, then click **Save note**. Choose a track under **Saved tracks** and select a note to read it, edit it, or delete it. **Delete track folder** removes that track and its notes from the kit after confirmation.

Notes stay on your PC. **Copy storage file path** copies the path to the local file that stores the kit's track notes. Use the kit to manage individual notes and track folders.

## Prefabs

Select at least two pieces and click **Save selection** in **Prefabs** or **Save selection as prefab** in **Materials**. Give the prefab a name so you can find it later. By default, each piece keeps its current finish, so a wood ramp and a glass ramp stay distinct. The Materials tab also lets you apply the selected finish to every piece in the saved prefab.

Open another local map, choose the prefab under **Saved prefabs**, and click **Place prefab**. The kit places the group in front of the editor camera. You can rename a prefab or delete its saved file from the same tab.

## Bug reports

If you find any materials that are invisible when applying them, please tag me in the Ballest of Them All Discord channel @Shotflix and tell me the name of the specific material.

For other bugs, tag me there with the tab you were using, the steps that reproduce the issue, and your Plugin Manager version. If the problem involves a finish, please include the editor piece you applied it to.
