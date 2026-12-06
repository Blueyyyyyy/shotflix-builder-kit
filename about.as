[Setting name="ShotFlix Builder Kit Info"
description="Shows a quick guide to the Builder Kit tabs."]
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
    AddBuilderKitInfoRow("Materials — Apply hidden finishes from Ballest’s game files that aren’t listed in the standard editor palette. Select one ordinary piece to change its finish in place. Use the kit’s Undo buttons to reverse a replacement.");
    AddBuilderKitInfoRow("Build Inspector — Count pieces and highlight stacked duplicates of ordinary geometry, even when they have different finishes. Delete the extra copies while keeping one piece in place.");
    AddBuilderKitInfoRow("Track Notes — Create a folder for each track and save private notes locally. Pick a saved track to read, edit, or delete its notes.");
    AddBuilderKitInfoRow("Prefabs — Save groups of pieces by name, with each piece’s finish intact. Place them on other maps, rename them, or delete them from your saved list.");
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
        mouseY >= height * .31f && mouseY <= height * .45f)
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
