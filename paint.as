UI::Text@ pieceSummary, materialChoice, materialStatus;
UI::Button@ openFinishes, placeCopies, undoReplacement, restoreOriginal;
UI::Button@ backToPaint, catalogUndo, catalogRestore;
UI::Button@ confirmFinish, cancelFinish;
UI::Button@ saveFinishedPrefab, saveAndPlacePrefab, cancelPrefabSave;
UI::Text@ categoryMaterialsHeading;
UI::TextInput@ finishedPrefabName;
bool namingFinishedPrefab;
array<UI::Button@> finishRows;
array<UI::Button@> finishCategoryButtons;
array<uint> catalogFinishIndices;
UI::Button@ previousFinishPage, nextFinishPage;
UI::Text@ finishPageLabel, catalogStatus;
const uint finishPageSize = 16;
const uint confirmFinishAbove = 16;
const uint maxFinishSelection = 128;
array<int> pendingFinishSelection;
uint finishPageIndex;
uint lastSelectionCount = 0xffffffff;
double nextSelectionCheck;
int selectedFinish = -1;
FinishCategory activeFinishCategory = WoodFinish;

string SelectedFinishName()
{
    return materialFinishes[selectedFinish].name;
}

string SelectedFinishPath()
{
    return materialFinishes[selectedFinish].path;
}

void BuildPaintPage()
{
    @pieceSummary = KitText("Select a piece to change its finish.", 17);
    KitText("Select one or more pieces and click a finish to apply it in place. Select two or more pieces to save a prefab with their current finishes.");
    KitText("A replacement can take several Ctrl+Z steps. Use the kit's Undo last replacement or Restore original finish.", 14);
    @materialChoice = KitText("Choose a finish.");
    @openFinishes = kit.AddButton("Choose material");
    @placeCopies = kit.AddButton("Save selection as prefab");
    placeCopies.visible = false;
    kit.NewRow();
    @undoReplacement = kit.AddButton("Undo last replacement");
    undoReplacement.visible = false;
    @restoreOriginal = kit.AddButton("Restore original finish");
    restoreOriginal.visible = false;
    kit.NewRow();
    @finishedPrefabName = kit.AddTextInput(458, "Prefab name (optional)", 15);
    finishedPrefabName.clearOnSubmit = false;
    kit.NewRow();
    @saveFinishedPrefab = kit.AddButton("Save prefab");
    @saveAndPlacePrefab = kit.AddButton("Save and place");
    @cancelPrefabSave = kit.AddButton("Cancel save");
    kit.NewRow();
    @materialStatus = KitText("", 14);
    SetPrefabSaveControls(false);
}

void SetPrefabSaveControls(bool visible)
{
    finishedPrefabName.visible = visible;
    saveFinishedPrefab.visible = visible;
    saveAndPlacePrefab.visible = visible;
    cancelPrefabSave.visible = visible;
}

void ResetMaterialPage()
{
    materialStatus.text = "";
    pendingFinishSelection.resize(0);
    namingFinishedPrefab = false;
    finishedPrefabName.value = "";
    SetPrefabSaveControls(false);
}

void BuildMaterialCatalog()
{
    KitText("Material finishes", 18);
    KitText("Category", 18);
    for (uint i = 0; i < finishCategoryNames.length(); i++)
    {
        if (i == EffectFinish) kit.NewRow();
        finishCategoryButtons.insertLast(kit.AddButton(finishCategoryNames[i]));
    }
    kit.NewRow();
    kit.AddText(" ", 22);
    kit.NewRow();
    @categoryMaterialsHeading = KitText("", 18);
    @previousFinishPage = kit.AddButton("Previous page");
    @nextFinishPage = kit.AddButton("Next page");
    kit.NewRow();
    @finishPageLabel = KitText("", 14);
    for (uint i = 0; i < finishPageSize; i++)
    {
        finishRows.insertLast(kit.AddButton(" "));
        kit.NewRow();
    }
    ShowFinishCategory(activeFinishCategory);
}

void BuildMaterialCatalogHeader()
{
    @backToPaint = kit.AddButton("Back");
    @catalogUndo = kit.AddButton("Undo last replacement");
    @catalogRestore = kit.AddButton("Restore original finish");
    kit.NewRow();
    @catalogStatus = kit.AddText("Click a finish to apply it to the selection.", 14);
    catalogStatus.SetWidth(458);
    catalogStatus.SetWrap(true);
    kit.NewRow();
    @confirmFinish = kit.AddButton("Apply to selection");
    @cancelFinish = kit.AddButton("Cancel");
    confirmFinish.visible = false;
    cancelFinish.visible = false;
    kit.NewRow();
    SetMaterialCatalogHeaderVisible(false);
}

void SetMaterialCatalogHeaderVisible(bool visible)
{
    if (backToPaint.visible == visible) return;
    backToPaint.visible = visible;
    catalogStatus.visible = visible;
    if (!visible)
    {
        catalogUndo.visible = false;
        catalogRestore.visible = false;
        if (!pendingFinishSelection.isEmpty()) materialStatus.text = "";
        pendingFinishSelection.resize(0);
        confirmFinish.visible = false;
        cancelFinish.visible = false;
    }
}

void RefreshFinishPage()
{
    uint start = finishPageIndex * finishPageSize;
    uint count = catalogFinishIndices.length();
    uint end = start + finishPageSize < count ? start + finishPageSize : count;
    uint pages = (count + finishPageSize - 1) / finishPageSize;
    previousFinishPage.visible = finishPageIndex > 0;
    nextFinishPage.visible = end < count;
    finishPageLabel.visible = pages > 1;
    finishPageLabel.text = "Page " + (finishPageIndex + 1) + " of " + pages + " (" + (start + 1) + "-" + end + " of " + count + ")";
    for (uint i = 0; i < finishRows.length(); i++)
    {
        uint position = start + i;
        UI::Button@ row = finishRows[i];
        row.visible = position < end;
        if (!row.visible) continue;
        uint index = catalogFinishIndices[position];
        row.label = materialFinishes[index].name;
        row.SetTooltip(materialFinishes[index].path);
    }
}

void ShowFinishCategory(FinishCategory category)
{
    activeFinishCategory = category;
    finishPageIndex = 0;
    string name = finishCategoryNames[category];
    int finishes = name.findLast(" Finishes");
    if (finishes >= 0) name = name.substr(0, finishes);
    categoryMaterialsHeading.text = name + " Materials";
    catalogFinishIndices.resize(0);
    for (uint i = 0; i < materialFinishes.length(); i++)
        if (materialFinishes[i].category == category) catalogFinishIndices.insertLast(i);
    RefreshFinishPage();
}

void SelectMaterialFinish(int index, bool editing)
{
    selectedFinish = index;
    materialChoice.text = SelectedFinishName();
    pendingFinishSelection.resize(0);
    array<int>@ selection = Editor::Selection();
    if (!materialFinishes[index].appliesToPieces)
    {
        materialStatus.text = "This UI material cannot be applied to editor pieces.";
        return;
    }
    if (CanChangeMaterials(editing) && selection.length() > confirmFinishAbove && selection.length() <= maxFinishSelection)
    {
        pendingFinishSelection = selection;
        pendingFinishSelection.sortAsc();
        materialStatus.text = "Apply " + SelectedFinishName() + " to " + selection.length() + " selected pieces?";
    }
    else
        ApplyMaterialFinish(editing, selection);
}

bool CanChangeMaterials(bool editing)
{
    return editing && Together::NetMode() == "standalone";
}

void UpdateMaterialCatalog(bool editing)
{
    if (backToPaint.Clicked())
    {
        ShowKitPage(paintPage);
        return;
    }
    bool canChange = CanChangeMaterials(editing);
    if (!pendingFinishSelection.isEmpty())
    {
        array<int>@ current = Editor::Selection();
        current.sortAsc();
        if (!canChange || current != pendingFinishSelection || cancelFinish.Clicked())
        {
            pendingFinishSelection.resize(0);
            materialStatus.text = "";
        }
        else if (confirmFinish.Clicked())
        {
            pendingFinishSelection.resize(0);
            ApplyMaterialFinish(editing, current);
        }
    }
    if (catalogUndo.Clicked() && catalogUndo.visible && canChange)
        UndoMaterialReplacement(false);
    if (catalogRestore.Clicked() && catalogRestore.visible && canChange)
        UndoMaterialReplacement(true);
    catalogUndo.visible = canChange && CanUndoReplacement();
    catalogRestore.visible = canChange && CanRestoreOriginalFinish();
    for (uint i = 0; i < finishCategoryButtons.length(); i++)
        if (finishCategoryButtons[i].Clicked()) ShowFinishCategory(FinishCategory(i));
    if (previousFinishPage.visible && previousFinishPage.Clicked())
    {
        finishPageIndex--;
        RefreshFinishPage();
        return;
    }
    if (nextFinishPage.visible && nextFinishPage.Clicked())
    {
        finishPageIndex++;
        RefreshFinishPage();
        return;
    }
    for (uint i = 0; i < finishRows.length(); i++)
    {
        if (!finishRows[i].visible || !finishRows[i].Clicked()) continue;
        SelectMaterialFinish(int(catalogFinishIndices[finishPageIndex * finishPageSize + i]), editing);
        break;
    }
    confirmFinish.visible = !pendingFinishSelection.isEmpty();
    cancelFinish.visible = confirmFinish.visible;
    string hint = "Click a finish to apply it to the selection.";
    string status = materialStatus.text == "" ? hint : materialStatus.text;
    if (catalogStatus.text != status) catalogStatus.text = status;
}

string ClearPrefabPaint(const string &in source)
{
    string output;
    int copied = 0;
    int items = Json::Count(source, "items");
    for (int i = 0; i < items; i++)
    {
        string paintPath = "items." + i + ".paint";
        if (Json::Count(source, paintPath + ".categories") < 0 &&
            Json::Count(source, paintPath + ".colors") < 0) continue;

        // Native prefab exports write paint after meshes, with only swatch arrays inside it.
        int key = source.findFirst("\"paint\"", copied);
        if (key < 0) return "";
        int start = key - 1;
        while (start >= copied && (source[start] == 32 || source[start] == 9 ||
               source[start] == 10 || source[start] == 13)) start--;
        int open = source.findFirst("{", key);
        if (start < copied || source[start] != 44 || open < 0) return "";
        int end = source.findFirst("}", open);
        if (end < 0) return "";
        output += source.substr(copied, start - copied);
        copied = end + 1;
    }
    if (source.findFirst("\"paint\"", copied) >= 0) return "";
    output += source.substr(copied);
    return Json::Count(output, "items") == items ? output : "";
}

int EndPrefabString(const string &in source, int start)
{
    if (start < 0 || source[start] != 34) return -1;
    for (uint i = start + 1; i < source.length(); i++)
    {
        if (source[i] == 92) i++;
        else if (source[i] == 34) return int(i) + 1;
    }
    return -1;
}

// These materials rendered in every slot of the installed Bend meshes.
const array<string> curveFinishPaths = {
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Aluminum.MI_Env_Aluminum",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Copper.MI_Env_Copper",
    "/Game/Art/MI_Pipes.MI_Pipes",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Iron.MI_Env_Iron",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Yellow_Concrete.MI_Env_Yellow_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Wine_Concrete.MI_Env_Wine_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_SkyBlue_Concrete.MI_Env_SkyBlue_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Purple_Concrete.MI_Env_Purple_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Orange_Concrete.MI_Env_Orange_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Lime_Concrete.MI_Env_Lime_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Dark_Concrete.MI_Env_Dark_Concrete",
    "/Game/Art/Stadium/Arena/MI_Env_Concrete.MI_Env_Concrete",
    "/Game/Art/Materials/Masters/MI_Concrete.MI_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Blue_Concrete.MI_Env_Blue_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances_AJ/MI_Env_Red_Concrete.MI_Env_Red_Concrete",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Purple.MI_Env_Emissive_Purple",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Dark.MI_Env_Emissive_Dark",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Blue.MI_Env_Emissive_Blue",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Yellow.MI_Env_Emissive_Yellow",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_White.MI_Env_Emissive_White",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_SkyBlue.MI_Env_Emissive_SkyBlue",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Red.MI_Env_Emissive_Red",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Orange.MI_Env_Emissive_Orange",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Emissive_Lime.MI_Env_Emissive_Lime",
    "/Game/Art/Stadium/Arena/MI_ArenaWhite.MI_ArenaWhite",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Glossy_Red.MI_Env_Glossy_Red",
    "/Game/Art/Stadium/Arena/MI_ArenaYellow.MI_ArenaYellow",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Blue_Tiles.MI_Env_Blue_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_SkyBlue_Tiles.MI_Env_SkyBlue_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Rough_SkyBlue.MI_Env_Rough_SkyBlue",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Rough_Purple.MI_Env_Rough_Purple",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Rough_Lime.MI_Env_Rough_Lime",
    "/Game/Art/Materials/Environment/Materials/Instances/MI_Env_Rough_Blue.MI_Env_Rough_Blue",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Red_Tiles.MI_Env_Red_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Purple_Tiles.MI_Env_Purple_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Orange_Tiles.MI_Env_Orange_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Lime_Tiles.MI_Env_Lime_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Dark_Tiles.MI_Env_Dark_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Yellow_Tiles.MI_Env_Yellow_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_Wine_Tiles.MI_Env_Wine_Tiles",
    "/Game/Art/Materials/Environment/Materials/Instances_2/MI_Env_White_Tiles.MI_Env_White_Tiles"
};

bool CurveFinishSupported(const string &in finish)
{
    return curveFinishPaths.find(finish) >= 0;
}

int CurveFinishSlotCount(const string &in mesh)
{
    string name = mesh.substr(mesh.findLast(".") + 1);
    if (name == "SM_SplineBevelTrack") return 4;
    if (name == "SM_SplineTrack") return 2;
    if (name == "SM_SplineEquilateralWedge" || name == "SM_SplineWedge" ||
        name == "SM_SplinePipe" || name == "SM_SplineQuarterPipe" ||
        name == "SM_SplineLite_SM_GlossyRed_Half_TubeLong_Straight" ||
        name == "SM_SplineLite_SM_GlossyRed_Tube_Straight") return 1;
    return 0;
}

string PaintPrefabCurves(const string &in source, const string &in finish, int &out slots)
{
    int copied = 0;
    string updated;
    int items = Json::Count(source, "items");
    for (int i = 0; i < items; i++)
    {
        string curve = Json::String(source, "items." + i + ".properties.SplineData");
        if (curve == "") continue;
        int key = source.findFirst("\"SplineData\"", copied);
        int colon = key < 0 ? -1 : source.findFirst(":", key);
        int value = colon < 0 ? -1 : source.findFirst("\"", colon);
        int end = EndPrefabString(source, value);
        int bent = curve.findFirst("\"bent\"");
        int opening = bent < 0 ? -1 : curve.findFirst("{", bent);
        int closing = opening < 0 ? -1 : MaterialItemEnd(curve, opening);
        int requiredSlots = CurveFinishSlotCount(Json::String(curve, "bent.mesh"));
        if (end < 0 || closing < 0 || requiredSlots == 0 || !CurveFinishSupported(finish)) return "";
        int count = Json::Count(curve, "bent.look.m");
        if (count < requiredSlots) count = requiredSlots;
        string values = "[";
        for (int j = 0; j < count; j++) values += (j == 0 ? "" : ",") + Json::Quote(finish);
        values += "]";
        int look = curve.findFirst("\"look\"", opening);
        if (look < 0 || look > closing)
            curve = curve.substr(0, closing) + ",\"look\":{\"m\":" + values + "}" + curve.substr(closing);
        else
        {
            int beginLook = curve.findFirst("{", look);
            int endLook = beginLook < 0 ? -1 : MaterialItemEnd(curve, beginLook);
            if (endLook < 0 || endLook > closing) return "";
            int materials = curve.findFirst("\"m\"", beginLook);
            if (materials < 0 || materials > endLook)
                curve = curve.substr(0, beginLook + 1) + "\"m\":" + values +
                        (Json::Count(curve, "bent.look") == 0 ? "" : ",") + curve.substr(beginLook + 1);
            else
            {
                int first = curve.findFirst("[", materials);
                int last = first < 0 ? -1 : curve.findFirst("]", first);
                if (last < 0 || last > endLook) return "";
                curve = curve.substr(0, first) + values + curve.substr(last + 1);
            }
        }
        if (Json::String(curve, "bent.look.m.0") != finish) return "";
        updated += source.substr(copied, value - copied) + Json::Quote(curve);
        copied = end;
        slots += count;
    }
    return updated + source.substr(copied);
}

string ReplacePrefabMaterials(const string &in source, const string &in replacement, int &out slots)
{
    slots = 0;
    string output;
    int copied = 0;
    int items = Json::Count(source, "items");
    int expected = 0;
    for (int i = 0; i < items; i++)
    {
        string itemPath = "items." + i + ".meshes";
        int meshes = Json::Count(source, itemPath);
        for (int j = 0; j < meshes; j++)
        {
            string path = itemPath + "." + j + ".materials";
            int count = Json::Count(source, path);
            if (count < 0) continue;
            expected++;
            int key = source.findFirst("\"materials\"", copied);
            if (key < 0) return "";
            int start = source.findFirst("[", key);
            if (start < 0) return "";
            int end = source.findFirst("]", start);
            if (end < 0) return "";
            output += source.substr(copied, start + 1 - copied);
            for (int k = 0; k < count; k++)
            {
                if (k > 0) output += ",";
                string slot = path + "." + k;
                string original = Json::String(source, slot, "<null>");
                if (original == "" || original == "<null>")
                    output += original == "" ? "\"\"" : "null";
                else
                {
                    output += Json::Quote(replacement);
                    slots++;
                }
            }
            copied = end;
            // Move past the replaced array on the next search.
        }
    }
    if (expected == 0 || source.findFirst("\"materials\"", copied) >= 0) return "";
    output += source.substr(copied);
    if (Json::Count(output, "items") != items) return "";
    int curvedSlots;
    string painted = PaintPrefabCurves(output, replacement, curvedSlots);
    slots += curvedSlots;
    return painted == "" ? "" : ClearPrefabPaint(painted);
}

bool ApplyMaterialFinish(bool editing, const array<int> &in selection)
{
    if (!CanChangeMaterials(editing))
    {
        materialStatus.text = "Open a local map in the editor first.";
        return false;
    }
    if (selection.isEmpty() || selectedFinish < 0)
    {
        materialStatus.text = "Select one or more pieces and choose a finish.";
        return false;
    }
    if (selection.length() > maxFinishSelection)
    {
        materialStatus.text = "Select up to " + maxFinishSelection + " pieces per finish change.";
        return false;
    }
    if (!materialFinishes[selectedFinish].appliesToPieces)
    {
        materialStatus.text = "This UI material cannot be applied to editor pieces.";
        return false;
    }
    string finish = SelectedFinishPath();
    for (uint i = 0; i < selection.length(); i++)
    {
        int id = selection[i];
        if (Editor::PieceClass(id) != "BP_Spline_C") continue;
        string mesh = Json::String(Editor::CurveData(id), "bent.mesh");
        if (CurveFinishSlotCount(mesh) == 0)
        {
            materialStatus.text = "This curve does not have a supported bend mesh.";
            return false;
        }
        if (!CurveFinishSupported(finish))
        {
            materialStatus.text = "This finish does not render on bent pieces. Try Arena white under Stadium, Track, and Other Finishes.";
            return false;
        }
    }
    return BeginLooseReplacement(selection, finish, SelectedFinishName());
}
bool SaveMaterialPrefab(bool editing, bool place, const string &in label)
{
    if (!editing) return false;
    uint count = Editor::Selection().length();
    if (count < 2 || count > 4096)
    {
        materialStatus.text = "Select 2 to 4,096 pieces to save a prefab.";
        return false;
    }
    string reason, reply;
    string file = MaterialPrefabSaveFilename(label, reason);
    if (file == "")
    {
        materialStatus.text = reason;
        return false;
    }
    if (!Prefabs::Save(file, false, reply))
    {
        materialStatus.text = "This selection couldn't be saved as a prefab.";
        Log::Info(reply);
        return false;
    }
    string labelText = MaterialPrefabLabel(file);
    materialStatus.text = "Saved prefab: " + labelText + ".";
    if (place)
    {
        array<int>@ pieces = Prefabs::Spawn(file, reply);
        if (pieces.length() == count)
        {
            RememberPlacedMaterialPrefab(pieces);
            materialStatus.text = "Placed " + pieces.length() + " pieces. Saved prefab: " + labelText + ".";
        }
        else
        {
            materialStatus.text += " Placement was incomplete. Open Prefabs to try again.";
            Log::Info(reply);
        }
    }
    return true;
}

void UpdatePaintPage(bool editing)
{
    if (Host::Time() >= nextSelectionCheck)
    {
        nextSelectionCheck = Host::Time() + .25;
        uint count = editing ? Editor::Selection().length() : 0;
        if (count != lastSelectionCount)
        {
            lastSelectionCount = count;
            pieceSummary.text = count == 0 ? "Select a piece to change its finish." :
                (count > 4096 ? "Select up to 4,096 pieces." : count == 1 ? "1 piece selected." : "" + count + " pieces selected.");
        }
    }
    bool canSave = editing && lastSelectionCount >= 2 && lastSelectionCount <= 4096;
    placeCopies.visible = canSave && !namingFinishedPrefab;
    SetPrefabSaveControls(canSave && namingFinishedPrefab);
    undoReplacement.visible = CanChangeMaterials(editing) && CanUndoReplacement();
    restoreOriginal.visible = CanChangeMaterials(editing) && CanRestoreOriginalFinish();
    if (openFinishes.Clicked()) ShowKitPage(catalogPage);
    if (placeCopies.Clicked() && canSave)
    {
        namingFinishedPrefab = true;
        materialStatus.text = "";
        SetPrefabSaveControls(true);
    }
    else if (cancelPrefabSave.Clicked()) ResetMaterialPage();
    else if (canSave && namingFinishedPrefab)
    {
        bool submitted = finishedPrefabName.Submitted();
        bool place = saveAndPlacePrefab.Clicked();
        if ((saveFinishedPrefab.Clicked() || submitted || place) &&
            SaveMaterialPrefab(editing, place, submitted ? finishedPrefabName.text : finishedPrefabName.typed))
        {
            namingFinishedPrefab = false;
            finishedPrefabName.value = "";
            SetPrefabSaveControls(false);
        }
    }
    if (undoReplacement.Clicked() && undoReplacement.visible) UndoMaterialReplacement(false);
    if (restoreOriginal.Clicked() && restoreOriginal.visible) UndoMaterialReplacement(true);
}


