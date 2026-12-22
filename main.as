UI::Window@ kit, minimizedKit;
UI::FooterButton@ openKit;
UI::Button@ closeKit, minimizeKit, restoreKit, paintTab, inspectorTab, notesTab, prefabTab;
int paintPage, inspectorPage, notesPage, catalogPage, prefabPage, currentPage;
int lastKitMap = -1;
float kitWidth, kitHeight;
bool kitOpen, kitMinimized;
bool cleanTemporaryMaterials = true;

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
    @minimizeKit = kit.AddButton("Minimize");
    @closeKit = kit.AddButton("Close");
    kit.NewRow();
    @paintTab = kit.AddButton("Materials");
    @inspectorTab = kit.AddButton("Build Inspector");
    @notesTab = kit.AddButton("Track Notes");
    @prefabTab = kit.AddButton("Prefabs");
    @boxSelectButton = kit.AddIconButton(Plugins::Folder() + "box-select.png");
    boxSelectButton.SetSize(36, 30);
    boxSelectButton.SetTooltip("Box Select");
    kit.NewRow();
    BuildTrackTab();
    BuildMaterialCatalogHeader();
    BuildBoxSelectHeader();

    paintPage = kit.StartView();
    BuildPaintPage();
    inspectorPage = kit.StartView();
    kit.SetScrolling(inspectorPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildInspectorPage();
    kit.EndCard();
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
    boxSelectPage = kit.StartView();
    kit.SetScrolling(boxSelectPage, true);
    kit.SetCardStyle(kit.StartCard(false), 0, 0, 0, 0, 0, 0);
    BuildBoxSelectPage();
    kit.EndCard();
    BuildTrackJoints();
    seamPage = kit.StartView();
    kit.SetScrolling(seamPage, true);
    BuildSeamPage();
    extendPage = kit.StartView();
    kit.SetScrolling(extendPage, true);
    BuildExtendPage();
    ShowKitPage(paintPage);
    kit.visible = false;

    @minimizedKit = UI::CreateWindow();
    minimizedKit.SetBlocksClicks(true);
    minimizedKit.SetPadding(4, 4);
    minimizedKit.SetCornerRadius(8);
    minimizedKit.SetBackground(.014f, .021f, .030f, .97f);
    @restoreKit = minimizedKit.AddButton("+");
    restoreKit.SetSize(38, 38);
    restoreKit.SetTooltip("Restore ShotFlix Builder Kit");
    minimizedKit.visible = false;
}

void ShowKitPage(int page)
{
    if (currentPage == boxSelectPage && page != boxSelectPage)
    {
        array<int>@ selection = Editor::Selection();
        if (selection.isEmpty())
            @selection = boxSelectionForTabs;
        ReleaseBoxSelectView();
        if (!selection.isEmpty() && Editor::Selection().isEmpty()) Editor::Select(selection);
    }
    if ((currentPage == seamPage || currentPage == extendPage) && page != currentPage) ClearTrackPlan();
    currentPage = page;
    SetMaterialCatalogHeaderVisible(page == catalogPage);
    boxSelectStart.visible = page == boxSelectPage;
    boxSelectClearFilters.visible = page == boxSelectPage;
    boxSelectStatus.visible = page == boxSelectPage && boxSelectStatus.text != "";
    kit.ShowView(page);
}

void OpenBuilderKitView(bool editing)
{
    if (!editing)
    {
        ShowKitPage(notesPage);
        return;
    }
    if (currentPage == prefabPage) RefreshMaterialPrefabs(SelectedMaterialPrefab());
    ShowKitPage(currentPage);
}

void Update(float dt)
{
    UpdateBuilderKitInfo();
    bool editing = Editor::IsOpen() && !Editor::IsTesting();
    if (cleanTemporaryMaterials && CanChangeMaterials(editing))
    {
        cleanTemporaryMaterials = false;
        CleanupTemporaryMaterialPrefabs();
    }
    bool onTrack = Race::OnTrack();
    int map = Host::MapNumber();
    if (map != lastKitMap)
    {
        lastKitMap = map;
        ResetBoxSelect();
        ResetTrackTools();
        ResetMaterialPage();
        ResetPrefabPage();
        placedMaterialPrefabs.resize(0);
        if (looseReplacementActive) InterruptMaterialReplacement();
        ResetLooseReplacement();
        ClearMaterialReplacementHistory();
        if (CanChangeMaterials(editing) && currentPage == prefabPage) RefreshMaterialPrefabs();
    }
    if ((editing || onTrack) && !Plugins::ManagerShown() && !Editor::Typing() &&
        !Input::Down(Input::Key(16)) && !Input::Down(Input::Key(17)) && !Input::Down(Input::Key(18)) &&
        Input::Pressed(Input::F1))
    {
        if (boxSelectActive) EndBoxSelect("Selection canceled.");
        kitOpen = !kitOpen;
        kitMinimized = false;
        if (kitOpen) OpenBuilderKitView(editing);
        else
        {
            ReleaseBoxSelectView();
            if (trackPlanMode != 0) ClearTrackPlan();
            ResetInspector();
        }
        if (kit.visible != kitOpen) kit.visible = kitOpen;
        if (minimizedKit.visible) minimizedKit.visible = false;
    }
    if (CanChangeMaterials(editing)) CleanInterruptedMaterialReplacement();
    ObserveNativeMaterialPaste(editing);
    if (looseReplacementActive)
    {
        if (!CanChangeMaterials(editing))
            InterruptMaterialReplacement();
        else
        {
            UpdateLooseReplacement();
            return;
        }
    }
    if (boxSelectActive)
    {
        UpdateBoxSelectDrag(editing);
        return;
    }
    if (editing && undoMaterialOriginal != "") UpdateReplacementAvailability();
    bool footerClicked = openKit.Clicked();
    if (kitMinimized && (restoreKit.Clicked() || footerClicked))
        kitMinimized = false;
    else if (footerClicked)
    {
        kitOpen = !kitOpen && (editing || onTrack);
        if (kitOpen) OpenBuilderKitView(editing);
    }
    if (kitOpen && !kitMinimized && minimizeKit.Clicked())
        kitMinimized = true;
    if (closeKit.Clicked() || (!editing && !onTrack))
    {
        kitOpen = false;
        kitMinimized = false;
    }
    if (!editing || !kitOpen || kitMinimized)
    {
        ReleaseBoxSelectView();
        if (trackPlanMode != 0) ClearTrackPlan();
    }

    if (!kitOpen || !editing)
        ResetInspector();
    bool showKit = kitOpen && !kitMinimized;
    bool showRestore = kitOpen && kitMinimized;
    if (kit.visible != showKit) kit.visible = showKit;
    if (minimizedKit.visible != showRestore) minimizedKit.visible = showRestore;
    if (!kitOpen)
        return;

    float width, height;
    if (UI::ScreenSize(width, height) && (width != kitWidth || height != kitHeight))
    {
        kitWidth = width;
        kitHeight = height;
        kit.SetRect(width * .64f, height * .13f, width * .34f, height * .68f);
        minimizedKit.SetRect(width * .98f - 46, height * .13f, 46, 46);
    }

    if (kitMinimized)
    {
        if (scanActive) UpdateInspector(editing);
        return;
    }

    PreserveBoxSelectionForTabs(editing);
    if (paintTab.Clicked()) ShowKitPage(paintPage);
    if (inspectorTab.Clicked()) ShowKitPage(inspectorPage);
    if (notesTab.Clicked()) ShowKitPage(notesPage);
    boxSelectButton.visible = CanChangeMaterials(editing);
    if (boxSelectButton.visible && boxSelectButton.Clicked())
    {
        if (boxSelectSampleClass == "") ReadBoxSample();
        ShowKitPage(boxSelectPage);
    }
    trackTab.visible = CanChangeMaterials(editing);
    if (trackTab.visible && trackTab.Clicked()) ShowKitPage(seamPage);
    prefabTab.visible = editing;
    if (prefabTab.Clicked() && editing)
    {
        if (currentPage != prefabPage)
        {
            RefreshMaterialPrefabs(SelectedMaterialPrefab());
        }
        ShowKitPage(prefabPage);
    }

    if (currentPage == paintPage)
        UpdatePaintPage(editing);
    if (currentPage == catalogPage)
        UpdateMaterialCatalog(editing);
    if (currentPage == prefabPage)
        UpdatePrefabPage(editing);
    if (currentPage == inspectorPage || scanActive)
        UpdateInspector(editing);
    if (currentPage == notesPage)
        UpdateNotes(editing);
    if (currentPage == boxSelectPage && CanChangeMaterials(editing))
    {
        UpdateBoxSelectPage(dt);
        boxSelectStatus.visible = boxSelectStatus.text != "";
    }
    if ((currentPage == seamPage || currentPage == extendPage) && CanChangeMaterials(editing))
        UpdateTrackTools();
}
