UI::Text@ pieceSummary, materialChoice, materialStatus;
UI::Button@ openFinishes, placeCopies, undoReplacement, restoreOriginal;
UI::Button@ backToPaint, catalogUndo, catalogRestore;
UI::Button@ saveFinishedPrefab, saveAndPlacePrefab, cancelPrefabSave, changePrefabFinishMode;
UI::Text@ prefabFinishMode, categoryMaterialsHeading;
UI::TextInput@ finishedPrefabName;
bool namingFinishedPrefab;
bool applyFinishToPrefab;
array<UI::Button@> finishRows;
array<UI::Button@> finishCategoryButtons;
array<uint> catalogFinishIndices;
UI::Button@ previousFinishPage, nextFinishPage;
UI::Text@ finishPageLabel, catalogStatus;
const uint finishPageSize = 16;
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
    KitText("Click a material to apply it in place. Select two or more pieces to save a prefab with their current finishes.");
    KitText("The editor’s regular paint swatches replace the finish. Pick an existing finish or color here to keep its texture or transparency.", 14);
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
    @prefabFinishMode = KitText("", 14);
    @changePrefabFinishMode = kit.AddButton("Switch prefab finish mode");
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
    prefabFinishMode.visible = visible;
    changePrefabFinishMode.visible = visible && selectedFinish >= 0;
}

void ResetMaterialPage()
{
    materialStatus.text = "";
    namingFinishedPrefab = false;
    applyFinishToPrefab = false;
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
    finishPageLabel.text = "Page " + (finishPageIndex + 1) + " of " + pages + " · " + (start + 1) + "–" + end + " of " + count;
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
    if (namingFinishedPrefab)
        materialStatus.text = "Selected " + SelectedFinishName() + " for the prefab.";
    else if (Editor::Selection().isEmpty())
        materialStatus.text = "Select a piece to apply " + SelectedFinishName() + ".";
    else
        PlaceMaterialCopies(editing, true);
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
    string hint = namingFinishedPrefab ? "Choose a finish for the prefab." : "Click a finish to apply it to the selection.";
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
    return ClearPrefabPaint(output);
}

bool PlaceMaterialCopies(bool editing, bool replace, bool place = true, const string &in label = "")
{
    if (!editing || (replace && !CanChangeMaterials(editing)))
    {
        materialStatus.text = "Open a local map in the editor first.";
        return false;
    }
    array<int>@ selection = Editor::Selection();
    uint minimum = replace ? 1 : 2;
    if (selection.length() < minimum || selection.length() > 4096)
    {
        materialStatus.text = "Select " + minimum + " to 4,096 pieces.";
        return false;
    }
    bool applyFinish = replace || applyFinishToPrefab;
    if (applyFinish && selectedFinish < 0)
    {
        materialStatus.text = "Choose a material first.";
        return false;
    }
    array<MaterialPiece> originals;
    if (replace && !ReadReplacementPieces(selection, originals))
    {
        materialStatus.text = "Replace in place works on ordinary ramps, tracks, pipes, rails, glass and shapes in a local editor.";
        return false;
    }
    string reason, reply;
    string name = MaterialPrefabSaveFilename(replace ? "" : label, reason);
    if (name == "")
    {
        materialStatus.text = reason;
        return false;
    }
    string sample;
    if (replace && selection.length() == 1)
        sample = ExportSingleMaterialPiece(name, selection[0], originals[0]);
    else if (Prefabs::Save(name, false, reply))
        sample = Prefabs::Read(name);
    else
    {
        materialStatus.text = "This selection couldn’t be saved as a prefab. Try ordinary pieces in the local editor.";
        Log::Info(reply);
        return false;
    }
    if (sample == "")
    {
        if (selection.length() > 1)
        {
            if (replace) FinishTemporaryPrefab(name, "Couldn’t read the selected pieces for replacement.");
            else materialStatus.text = "The prefab was saved, but the kit couldn’t read its material slots.";
        }
        return false;
    }
    if (!applyFinish)
    {
        if (!place)
        {
            materialStatus.text = "Saved prefab: " + MaterialPrefabLabel(name) + ".";
            return true;
        }
        array<int>@ placed = Prefabs::Spawn(name, reply);
        materialStatus.text = placed.length() == selection.length() ?
            "Placed " + placed.length() + " pieces with their current finishes. Saved prefab: " + MaterialPrefabLabel(name) + "." :
            "Prefab saved as " + MaterialPrefabLabel(name) + ". Open Prefabs to try placement again.";
        if (placed.length() != selection.length()) Log::Info(reply);
        return true;
    }
    string asset = SelectedFinishPath();
    uint savedPieces = selection.length() == 1 ? 2 : selection.length();
    if (replace && VerifyPlacedFinish(sample, asset, savedPieces))
    {
        FinishTemporaryPrefab(name, "The selection already uses " + SelectedFinishName() + ".");
        return true;
    }
    int slots;
    string edited = ReplacePrefabMaterials(sample, asset, slots);
    if (edited == "" || slots == 0)
    {
        if (replace)
        {
            FinishTemporaryPrefab(name, "No material slots could be changed.");
            return false;
        }
        materialStatus.text = "No material slots could be changed. The original prefab was saved as " + name + ".";
        return false;
    }
    string failure = Prefabs::Write(name, edited);
    if (failure != "")
    {
        if (replace)
        {
            FinishTemporaryPrefab(name, "The finished copies could not be prepared.");
            Log::Info(failure);
            return false;
        }
        materialStatus.text = "The original prefab is saved. Try a smaller selection for material copies.";
        Log::Info(failure);
        return false;
    }
    if (!replace && !place)
    {
        materialStatus.text = "Saved prefab: " + MaterialPrefabLabel(name) + ".";
        return true;
    }
    array<int>@ copies = Prefabs::Spawn(name, reply);
    if (replace)
    {
        ReplaceMaterialPieces(selection, originals, copies, name, sample);
        return true;
    }
    materialStatus.text = copies.length() == selection.length() ?
        "" + copies.length() + " copies placed with " + SelectedFinishName() + ". Saved prefab: " + MaterialPrefabLabel(name) + "." :
        "Prefab saved as " + MaterialPrefabLabel(name) + ". Open Prefabs to try placement again.";
    if (copies.length() != selection.length()) Log::Info(reply);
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
        applyFinishToPrefab = false;
        materialStatus.text = "";
        SetPrefabSaveControls(true);
    }
    else if (cancelPrefabSave.Clicked()) ResetMaterialPage();
    else if (canSave && namingFinishedPrefab)
    {
        if (changePrefabFinishMode.Clicked() && selectedFinish >= 0)
            applyFinishToPrefab = !applyFinishToPrefab;
        prefabFinishMode.text = applyFinishToPrefab ? "Apply " + SelectedFinishName() + " to every saved piece." :
            "Keep each piece’s current finish.";
        bool submitted = finishedPrefabName.Submitted();
        bool place = saveAndPlacePrefab.Clicked();
        if ((saveFinishedPrefab.Clicked() || submitted || place) &&
            PlaceMaterialCopies(editing, false, place, submitted ? finishedPrefabName.text : finishedPrefabName.typed))
        {
            namingFinishedPrefab = false;
            finishedPrefabName.value = "";
            SetPrefabSaveControls(false);
        }
    }
    if (undoReplacement.Clicked() && undoReplacement.visible) UndoMaterialReplacement(false);
    if (restoreOriginal.Clicked() && restoreOriginal.visible) UndoMaterialReplacement(true);
}
