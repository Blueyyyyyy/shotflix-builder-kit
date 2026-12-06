UI::Window@ kit;
UI::FooterButton@ openKit;
UI::Button@ closeKit, paintTab, inspectorTab, notesTab, prefabTab;
int paintPage, inspectorPage, notesPage, catalogPage, prefabPage, currentPage;
int lastKitMap = -1;
float kitWidth, kitHeight;

UI::Text@ KitText(const string &in text, int size = 15)
{
    UI::Text@ label = kit.AddText(text, size);
    label.SetWidth(458);
    label.SetWrap(true);
    kit.NewRow();
    return label;
}

void Main()
{
    BuildBuilderKitInfo();
    @openKit = UI::AddFooterButton("builder kit");
    @kit = UI::CreateWindow();
    kit.SetAnchor(.97f, .16f);
    kit.SetPivot(1.f, 0.f);
    kit.SetBlocksClicks(true);
    kit.SetPadding(14, 12);
    kit.SetRowGap(8);
    kit.SetCornerRadius(12);
    kit.SetBackground(.014f, .021f, .030f, .97f);
    kit.StartHeader();
    kit.AddText("ShotFlix Builder Kit", 24);
    kit.AddSpace(0);
    @closeKit = kit.AddButton("Close");
    kit.NewRow();
    @paintTab = kit.AddButton("Materials");
    @inspectorTab = kit.AddButton("Build Inspector");
    @notesTab = kit.AddButton("Track Notes");
    @prefabTab = kit.AddButton("Prefabs");
    kit.NewRow();

    paintPage = kit.StartView();
    BuildPaintPage();
    inspectorPage = kit.StartView();
    BuildInspectorPage();
    notesPage = kit.StartView();
    kit.SetScrolling(notesPage, true);
    // Give gaps between the widgets a hit target inside the scroll box.
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildNotesPage();
    kit.EndCard();
    catalogPage = kit.StartView();
    kit.SetScrolling(catalogPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildMaterialCatalog();
    kit.EndCard();
    prefabPage = kit.StartView();
    kit.SetScrolling(prefabPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildPrefabPage();
    kit.EndCard();
    currentPage = paintPage;
    kit.ShowView(currentPage);
    kit.visible = false;
}

void ShowKitPage(int page)
{
    currentPage = page;
    kit.ShowView(page);
}

void Update(float dt)
{
    UpdateBuilderKitInfo();
    bool editing = Editor::IsOpen() && !Editor::IsTesting();
    bool onTrack = Race::OnTrack();
    int map = Host::MapNumber();
    if (map != lastKitMap)
    {
        lastKitMap = map;
        ResetMaterialPage();
        ResetPrefabPage();
        if (editing && currentPage == prefabPage) RefreshMaterialPrefabs();
    }
    if (editing && undoMaterialBefore != "") UpdateReplacementAvailability();
    if (openKit.Clicked())
    {
        kit.visible = !kit.visible && (editing || onTrack);
        if (kit.visible)
        {
            if (editing)
            {
                if (currentPage == prefabPage) RefreshMaterialPrefabs(SelectedMaterialPrefab());
                ShowKitPage(currentPage);
            }
            else
                ShowKitPage(notesPage);
        }
    }
    if (closeKit.Clicked() || (!editing && !onTrack))
        kit.visible = false;

    if (!kit.visible || !editing)
        ResetInspector();
    if (!kit.visible)
        return;

    float width, height;
    if (UI::ScreenSize(width, height) && (width != kitWidth || height != kitHeight))
    {
        kitWidth = width;
        kitHeight = height;
        kit.SetRect(width * .64f, height * .13f, width * .34f, height * .68f);
    }

    if (paintTab.Clicked()) ShowKitPage(paintPage);
    if (inspectorTab.Clicked()) ShowKitPage(inspectorPage);
    if (notesTab.Clicked()) ShowKitPage(notesPage);
    prefabTab.visible = editing;
    if (prefabTab.Clicked() && editing)
    {
        if (currentPage != prefabPage)
        {
            ResetPrefabPage();
            RefreshMaterialPrefabs();
        }
        ShowKitPage(prefabPage);
    }

    if (currentPage == paintPage)
        UpdatePaintPage(editing);
    if (currentPage == catalogPage)
        UpdateMaterialCatalog();
    if (currentPage == prefabPage)
        UpdatePrefabPage(editing);
    if (currentPage == inspectorPage || scanActive)
        UpdateInspector(editing);
    if (currentPage == notesPage)
        UpdateNotes(editing);
}
