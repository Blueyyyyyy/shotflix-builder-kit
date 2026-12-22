[Setting name="ShotFlix Builder Kit Info"
description="Shows the Builder Kit guide."]
bool showBuilderKitInfo = false;

UI::Window@ builderKitInfo;
array<UI::Text@> builderKitInfoRows;
float builderKitInfoWidth, builderKitInfoHeight;

void AddBuilderKitInfoRow(const string &in text, int size = 15)
{
    UI::Text@ label = builderKitInfo.AddText(text, size);
    label.SetColor(1, 1, 1, 1);
    label.SetWrap(true);
    builderKitInfoRows.insertLast(label);
    builderKitInfo.NewRow();
}

void BuildBuilderKitInfo()
{
    @builderKitInfo = UI::CreateWindow();
    builderKitInfo.SetBlocksClicks(false);
    builderKitInfo.SetPadding(14, 12);
    builderKitInfo.SetRowGap(5);
    builderKitInfo.SetBackground(.014f, .018f, .025f, .97f);
    builderKitInfo.SetCornerRadius(12);
    builderKitInfo.zOrder = 900;
    builderKitInfo.visible = false;

    int guide = builderKitInfo.StartView();
    builderKitInfo.SetScrolling(guide, true);
    AddBuilderKitInfoRow("ShotFlix Builder Kit Info", 19);
    AddBuilderKitInfoRow("Press F1 to open or hide the Builder Kit.");
    AddBuilderKitInfoRow("Box Select", 17);
    AddBuilderKitInfoRow("Open the dashed-square icon, choose Draw selection box, then drag over the pieces you want. Choose Free camera or a preset that centers on the track or your selection. In a preset, hold right-click to look around, drag with left-click to select, and use W, A, S, and D to travel between track pieces. Drag from left to right to catch piece centers. Drag the other way to catch pieces whose bounds touch the box. The count updates while you drag. Check Skip room surfaces to leave broad walls, floors, and ceilings out of the selection. Choose Visible only to skip pieces hidden behind camera-blocking surfaces. Use a sample to filter by type, finish, height, or distance from the camera. Clear filters goes back to selecting any piece. Use Add or Remove to adjust the selection across views. A prefab group stays together, and Box Select supports up to 256 selected pieces. Highlights stay available when you switch tools.");
    AddBuilderKitInfoRow("Snap and Extend Pieces", 17);
    AddBuilderKitInfoRow("Set an anchor, select the pieces to move, and preview the join before applying it. Rotate turns one joined piece at its current seam. Select it with its anchor to try the anchor's other open ends. For Extend Build, select the pieces to reuse by hand or with a box. The preview draws from the whole selection and chooses pieces that fit. Selections with shapes like cones and cylinders repeat the original arrangement. Riding pieces can connect at open ends and repeat the measured gaps along a row. Use Snap Preview to close those gaps or Restore Spacing to bring them back before placement. Remove Only What Was Added removes the latest extension. For extensions, deconstruction, and resized snaps, follow the panel's full undo count.");
    AddBuilderKitInfoRow("Materials - Apply hidden finishes from Ballest's game files to one or more supported pieces in place. For a bent piece, try Arena white or a colored concrete finish. The panel tells you when the game cannot render a finish on a curve. Use the kit's Undo buttons to reverse a replacement. Use Ctrl+C and Ctrl+V for up to 100 supported pieces on the same local map. Builder Kit restores their finishes after the paste.");
    AddBuilderKitInfoRow("Build Inspector - Count every piece and highlight stacked duplicates. The scan checks saved settings for gameplay and other special pieces. Start pads, checkpoints, and goal rings are protected. Delete extra geometry copies together when all finishes match. Review mixed finishes, gameplay, and special stacks individually.");
    AddBuilderKitInfoRow("Track Notes - Create a folder for each track and save private notes locally. Pick a saved track to read, edit, or delete its notes.");
    AddBuilderKitInfoRow("Prefabs - Save groups of pieces by name on local maps, with each piece's finish intact. Place them on other maps, rename them, or delete them from your saved list. Copy one complete group with its existing finishes, or deconstruct a prefab you placed this session to edit the pieces separately. Use Return Deconstruct to Solid State to regroup the latest set of pieces.");
    AddBuilderKitInfoRow("Note", 17);
    AddBuilderKitInfoRow("If you find any materials that are invisible when applying them, please tag me in the Ballest of Them All Discord channel @Shotflix and tell me the name of the specific material.");
    builderKitInfo.ShowView(guide);
}

void LayoutBuilderKitInfo(bool opening)
{
    float width, height;
    if (!UI::ScreenSize(width, height) || (!opening && width == builderKitInfoWidth && height == builderKitInfoHeight))
        return;

    builderKitInfoWidth = width;
    builderKitInfoHeight = height;
    // The native manager scales differently in smaller windows. Use the switch's
    // click position when opening and a conservative position for keyboard input.
    float top = height * .488f;
    float mouseX, mouseY;
    if (opening && Input::MousePosition(mouseX, mouseY) &&
        mouseX >= width * .53f && mouseX <= width * .67f &&
        mouseY >= height * .31f && mouseY <= height * .45f &&
        mouseY + height * .06f > top)
        top = mouseY + height * .06f;

    float panelWidth = width * .436f;
    builderKitInfo.SetRect(width * .364f, top, panelWidth, height * .848f - top);
    for (uint i = 0; i < builderKitInfoRows.length(); i++)
        builderKitInfoRows[i].SetWidth(panelWidth - 44);
}

void UpdateBuilderKitInfo()
{
    bool managerShown = Plugins::ManagerShown();
    bool showInfo = managerShown && showBuilderKitInfo;
    if (showInfo)
        LayoutBuilderKitInfo(!builderKitInfo.visible);
    if (builderKitInfo.visible != showInfo)
        builderKitInfo.visible = showInfo;
    if (!managerShown && showBuilderKitInfo)
    {
        showBuilderKitInfo = false;
        Storage::Set("setting.showBuilderKitInfo", "false");
    }
}

