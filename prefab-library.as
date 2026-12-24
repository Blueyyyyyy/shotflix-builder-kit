UI::Button@ returnDeconstructedPrefab;
array<int> lastDeconstructedPieces;
bool prefabListLoaded;
string lastDeconstructedName;
int deconstructedMap = -1;

void RememberDeconstruction(const array<int> &in pieces, const string &in group)
{
    lastDeconstructedPieces = pieces;
    lastDeconstructedName = group == "" ? "RestoredPrefab" : group;
    deconstructedMap = Host::MapNumber();
}

bool CanReturnDeconstructedPrefab(const array<int> &in selection)
{
    if (deconstructedMap != Host::MapNumber() || lastDeconstructedPieces.isEmpty()) return false;
    for (uint i = 0; i < selection.length(); i++)
        if (lastDeconstructedPieces.find(selection[i]) < 0) return false;
    for (uint i = 0; i < lastDeconstructedPieces.length(); i++)
        if (Editor::PieceClass(lastDeconstructedPieces[i]) == "") return false;
    return true;
}

void ReturnDeconstructedPrefab(const array<int> &in selection)
{
    Editor::Select(lastDeconstructedPieces);
    if (!SamePieceSelection(lastDeconstructedPieces, Editor::Selection()))
    {
        Editor::Select(selection);
        materialPrefabStatus.text = "Some pieces are grouped with other assets. Select the original pieces before regrouping.";
        return;
    }
    if (!Editor::GroupSelection(lastDeconstructedName))
    {
        Editor::Select(selection);
        materialPrefabStatus.text = "Ballest could not regroup the deconstructed pieces.";
        return;
    }
    RememberPlacedMaterialPrefab(lastDeconstructedPieces);
    lastDeconstructedPieces.resize(0);
    materialPrefabStatus.text = "Returned the prefab to solid state.";
}

const string materialPrefabPrefix = "ShotFlix_Material_";
const string temporaryMaterialPrefix = "ShotFlix_BuilderKit_Tmp_";
UI::Dropdown@ materialPrefabList;
UI::TextInput@ materialPrefabName, selectionPrefabName;
UI::Text@ materialPrefabInfo, materialPrefabStatus, prefabLocalOnly, prefabLibraryTitle;
UI::Button@ beginSelectionSave, confirmSelectionSave, cancelSelectionSave;
UI::Button@ placeMaterialPrefab, renameMaterialPrefab, deleteMaterialPrefab;
UI::Button@ confirmMaterialPrefabDelete, cancelMaterialPrefabDelete;
UI::Button@ copyPlacedMaterialPrefab, deconstructMaterialPrefab;
class PlacedMaterialPrefab
{
    array<int> pieces;
}
array<PlacedMaterialPrefab> placedMaterialPrefabs;
array<string> materialPrefabs;
string pendingMaterialPrefabDelete;
bool namingSelectionPrefab;

void BuildPrefabPage()
{
    @prefabLocalOnly = KitText("Prefabs are available on local maps only.");
    prefabLocalOnly.visible = false;
    @beginSelectionSave = kit.AddButton("Save selection");
    beginSelectionSave.SetTooltip("Save two or more selected pieces with their current finishes.");
    kit.NewRow();
    @selectionPrefabName = kit.AddTextInput(458, "Prefab name (optional)", 15);
    selectionPrefabName.clearOnSubmit = false;
    kit.NewRow();
    @confirmSelectionSave = kit.AddButton("Save prefab");
    @cancelSelectionSave = kit.AddButton("Cancel save");
    kit.NewRow();
    @prefabLibraryTitle = KitText("Saved prefabs", 18);
    @materialPrefabList = kit.AddDropdown(458);
    kit.NewRow();
    @materialPrefabInfo = KitText("");
    @placeMaterialPrefab = kit.AddButton("Place prefab");
    kit.NewRow();
    @materialPrefabName = kit.AddTextInput(458, "New prefab name", 15);
    materialPrefabName.clearOnSubmit = false;
    kit.NewRow();
    @renameMaterialPrefab = kit.AddButton("Rename prefab");
    @deleteMaterialPrefab = kit.AddButton("Delete prefab");
    @confirmMaterialPrefabDelete = kit.AddButton("Confirm delete prefab");
    @cancelMaterialPrefabDelete = kit.AddButton("Cancel delete");
    kit.NewRow();
    @materialPrefabStatus = KitText("", 14);
    @copyPlacedMaterialPrefab = kit.AddButton("Copy placed prefab");
    copyPlacedMaterialPrefab.SetTooltip("Place a copy with the selected prefab's current layout and finishes.");
    @deconstructMaterialPrefab = kit.AddButton("Deconstruct prefab");
    kit.NewRow();
    @returnDeconstructedPrefab = kit.AddButton("Return Deconstruct to Solid State");
    returnDeconstructedPrefab.SetTooltip("Group the pieces from the most recent deconstruction in their current positions.");
    returnDeconstructedPrefab.visible = false;
    deconstructMaterialPrefab.SetTooltip("Keep every piece in place and make it independently editable.");
    kit.NewRow();
    ResetPrefabPage();
}

string SelectedMaterialPrefab()
{
    int index = materialPrefabList.selected - 1;
    return index < 0 || uint(index) >= materialPrefabs.length() ? "" : materialPrefabs[index];
}

string MaterialPrefabLabel(const string &in file)
{
    string name;
    for (uint i = materialPrefabPrefix.length(); i < file.length(); i++)
        name += file[i] == 95 ? " " : file.substr(i, 1);
    return name;
}

void ShowMaterialPrefab()
{
    string file = SelectedMaterialPrefab();
    materialPrefabName.value = file == "" ? "" : MaterialPrefabLabel(file);
    int pieces = file == "" ? -1 : Json::Count(Prefabs::Read(file), "items");
    materialPrefabInfo.text = pieces > 0 ? "" + pieces + " pieces" : "";
}

void RefreshMaterialPrefabs(const string &in selected = "")
{
    array<string>@ files = Prefabs::List();
    array<string> saved;
    for (uint i = 0; i < files.length(); i++)
        if (files[i].findFirst(materialPrefabPrefix) == 0) saved.insertLast(files[i]);
    int index = saved.find(selected) + 1;
    if (prefabListLoaded && saved == materialPrefabs && materialPrefabList.selected == index) return;
    bool listChanged = !prefabListLoaded || saved != materialPrefabs;
    prefabListLoaded = true;
    if (listChanged)
    {
        materialPrefabs = saved;
        materialPrefabList.ClearOptions();
        materialPrefabList.AddOption(materialPrefabs.isEmpty() ? "No saved prefabs" : "Choose a saved prefab");
        for (uint i = 0; i < materialPrefabs.length(); i++)
            materialPrefabList.AddOption(MaterialPrefabLabel(materialPrefabs[i]));
    }
    if (materialPrefabList.selected != index) materialPrefabList.selected = index;
    ShowMaterialPrefab();
}

void ResetPrefabPage()
{
    pendingMaterialPrefabDelete = "";
    namingSelectionPrefab = false;
    selectionPrefabName.value = "";
    selectionPrefabName.visible = false;
    confirmSelectionSave.visible = false;
    cancelSelectionSave.visible = false;
    materialPrefabStatus.text = "";
    materialPrefabInfo.text = "";
    materialPrefabName.value = "";
    materialPrefabList.selected = 0;
    copyPlacedMaterialPrefab.visible = false;
    deconstructMaterialPrefab.visible = false;
    returnDeconstructedPrefab.visible = false;
}

void RememberPlacedMaterialPrefab(const array<int> &in pieces)
{
    PlacedMaterialPrefab placed;
    placed.pieces = pieces;
    placedMaterialPrefabs.insertLast(placed);
}

int SelectedPlacedMaterialPrefab(const array<int> &in selection)
{
    if (selection.length() < 2) return -1;
    for (uint i = 0; i < placedMaterialPrefabs.length(); i++)
        if (SamePieceSelection(selection, placedMaterialPrefabs[i].pieces)) return int(i);
    return -1;
}

bool ReadPrefabCopyPoses(const array<int> &in ids, array<MaterialPiece> &out poses)
{
    poses.resize(ids.length());
    for (uint i = 0; i < ids.length(); i++)
    {
        if (!ReadPiecePose(ids[i], poses[i])) return false;
        string kind = poses[i].kind;
        if (!CanReplaceMaterialClass(kind) && (kind != "BP_Spline_C" || Editor::CurveData(ids[i]) == ""))
            return false;
    }
    return true;
}
 
void CopyPlacedMaterialPrefab(const array<int> &in selection)
{
    array<MaterialPiece> sourcePoses, copyPoses;
    if (!IsSingleMaterialGroup(selection) || !ReadPrefabCopyPoses(selection, sourcePoses))
    {
        materialPrefabStatus.text = "Select one placed prefab made of supported pieces to copy it.";
        return;
    }
    string file = NewMaterialPrefabName(temporaryMaterialPrefix), reply;
    string original = ReadPlacedSnapshot(file, selection.length());
    if (original == "")
    {
        FinishTemporaryPrefab(file, "");
        materialPrefabStatus.text = "Ballest could not read the selected prefab.";
        return;
    }
    array<int>@ copies = Prefabs::Spawn(file, reply);
    string copied = copies.length() == selection.length() ? ReadPlacedSnapshot(file, copies.length()) : "";
    bool verified = SameMaterialItemStates(original, copied);
    if (verified && ReadPrefabCopyPoses(copies, copyPoses))
    {
        double x = 0, y = 0, z = 0;
        for (uint i = 0; i < sourcePoses.length(); i++)
        {
            x += sourcePoses[i].x - copyPoses[i].x;
            y += sourcePoses[i].y - copyPoses[i].y;
            z += sourcePoses[i].z - copyPoses[i].z;
        }
        double count = sourcePoses.length();
        verified = SameMaterialLayout(sourcePoses, copyPoses, x / count, y / count, z / count);
    }
    else verified = false;
    if (verified) RememberPlacedMaterialPrefab(copies);
    else
    {
        if (!copies.isEmpty()) DeleteMaterialPieces(copies);
        Editor::Select(selection);
    }
    FinishTemporaryPrefab(file, "");
    materialPrefabStatus.text = verified ? "Copied " + copies.length() + " pieces with their current finishes." :
        "Could not verify the copied layout and finishes. The original prefab remains in place.";
}

bool SamePrefabFilename(const string &in a, const string &in b)
{
    if (a.length() != b.length()) return false;
    for (uint i = 0; i < a.length(); i++)
    {
        uint8 left = a[i], right = b[i];
        if (left >= 65 && left <= 90) left += 32;
        if (right >= 65 && right <= 90) right += 32;
        if (left != right) return false;
    }
    return true;
}

string MaterialPrefabFilename(const string &in label)
{
    string name;
    bool space = false;
    for (uint i = 0; i < label.length(); i++)
    {
        if (label[i] == 32) { space = !name.isEmpty(); continue; }
        if (space) name += "_";
        name += label.substr(i, 1);
        space = false;
    }
    string newFile = materialPrefabPrefix + name;
    return name.isEmpty() || !Prefabs::ValidName(newFile) ? "" : newFile;
}

bool MaterialPrefabNameTaken(const string &in file)
{
    array<string>@ names = Prefabs::List();
    for (uint i = 0; i < names.length(); i++)
        if (SamePrefabFilename(names[i], file)) return true;
    return false;
}

string MaterialPrefabNameHelp()
{
    return "Enter 1-" + (64 - materialPrefabPrefix.length()) + " characters. Use letters, numbers, spaces, hyphens, or underscores.";
}

string NewMaterialPrefabName(const string &in prefix = materialPrefabPrefix)
{
    array<string>@ existing = Prefabs::List();
    string stem = prefix + uint64(Host::Time() * 1000.0);
    string name = stem;
    for (uint i = 1; existing.find(name) >= 0; i++)
        name = stem + "_" + i;
    return name;
}

string MaterialPrefabSaveFilename(const string &in label, string &out reason)
{
    reason = "";
    if (label == "") return NewMaterialPrefabName();
    string file = MaterialPrefabFilename(label);
    if (file == "") reason = MaterialPrefabNameHelp();
    else if (MaterialPrefabNameTaken(file)) reason = "That prefab name is already in use.";
    return reason == "" ? file : "";
}

bool ValidatePrefabSelection()
{
    uint count = Editor::Selection().length();
    if (count >= 2 && count <= 4096) return true;
    materialPrefabStatus.text = "Select 2 to 4,096 pieces to save a prefab.";
    return false;
}

void SaveSelectionPrefab(const string &in label)
{
    if (!ValidatePrefabSelection()) return;
    string reason, reply;
    string file = MaterialPrefabSaveFilename(label, reason);
    if (file == "")
    {
        materialPrefabStatus.text = reason;
        return;
    }
    if (!Prefabs::Save(file, false, reply))
    {
        materialPrefabStatus.text = "Couldn't save this selection as a prefab.";
        Log::Info(reply);
        return;
    }
    namingSelectionPrefab = false;
    selectionPrefabName.value = "";
    RefreshMaterialPrefabs(file);
    materialPrefabStatus.text = "Saved prefab: " + MaterialPrefabLabel(file) + ".";
}

void RenameSavedMaterialPrefab(const string &in oldFile, const string &in label)
{
    string newFile = MaterialPrefabFilename(label);
    if (newFile == "")
    {
        materialPrefabStatus.text = MaterialPrefabNameHelp();
        return;
    }
    if (newFile == oldFile) return;
    if (MaterialPrefabNameTaken(newFile))
    {
        materialPrefabStatus.text = "That prefab name is already in use.";
        return;
    }
    string data = Prefabs::Read(oldFile);
    if (data == "")
    {
        RefreshMaterialPrefabs();
        materialPrefabStatus.text = "That prefab could not be read.";
        return;
    }
    string result = Prefabs::Write(newFile, data);
    if (result != "" || Prefabs::Read(newFile) != data)
    {
        RefreshMaterialPrefabs(oldFile);
        materialPrefabStatus.text = "Couldn't verify the renamed file. The original prefab is still saved.";
        if (result != "") Log::Info(result);
        return;
    }
    string reply;
    bool removed = Prefabs::Delete(oldFile, reply);
    RefreshMaterialPrefabs(newFile);
    materialPrefabStatus.text = removed ? "Renamed to " + MaterialPrefabLabel(newFile) + "." :
        "Saved as " + MaterialPrefabLabel(newFile) + ". The old file could not be removed.";
    if (!removed) Log::Info(reply);
}

void UpdatePrefabPage(bool editing)
{
    bool local = CanChangeMaterials(editing);
    prefabLocalOnly.visible = editing && !local;
    prefabLibraryTitle.visible = local;
    materialPrefabList.visible = local;
    materialPrefabInfo.visible = local;
    materialPrefabStatus.visible = local;
    if (!local)
    {
        ResetPrefabPage();
        placeMaterialPrefab.visible = false;
        materialPrefabName.visible = false;
        renameMaterialPrefab.visible = false;
        deleteMaterialPrefab.visible = false;
        confirmMaterialPrefabDelete.visible = false;
        cancelMaterialPrefabDelete.visible = false;
        beginSelectionSave.visible = false;
        return;
    }
    if (materialPrefabList.Changed())
    {
        pendingMaterialPrefabDelete = "";
        materialPrefabStatus.text = "";
        ShowMaterialPrefab();
    }
    string file = SelectedMaterialPrefab();
    bool confirming = pendingMaterialPrefabDelete != "";
    bool hasFile = editing && file != "";
    bool canManage = hasFile && !confirming && !namingSelectionPrefab;
    placeMaterialPrefab.visible = canManage;
    materialPrefabName.visible = canManage;
    renameMaterialPrefab.visible = canManage;
    deleteMaterialPrefab.visible = canManage;
    confirmMaterialPrefabDelete.visible = hasFile && confirming;
    cancelMaterialPrefabDelete.visible = hasFile && confirming;
    beginSelectionSave.visible = editing && !confirming && !namingSelectionPrefab;
    selectionPrefabName.visible = editing && namingSelectionPrefab;
    confirmSelectionSave.visible = selectionPrefabName.visible;
    cancelSelectionSave.visible = selectionPrefabName.visible;
    array<int>@ selection = Editor::Selection();
    bool canUsePlaced = CanChangeMaterials(editing) && !confirming && !namingSelectionPrefab;
    int selectedPlaced = canUsePlaced ? SelectedPlacedMaterialPrefab(selection) : -1;
    copyPlacedMaterialPrefab.visible = canUsePlaced && selection.length() >= 2 && selection.length() <= 4096;
    deconstructMaterialPrefab.visible = selectedPlaced >= 0 && selection.length() <= maxFinishSelection;
    bool canReturn = canUsePlaced && CanReturnDeconstructedPrefab(selection);
    if (returnDeconstructedPrefab.visible != canReturn) returnDeconstructedPrefab.visible = canReturn;
    if (canReturn && returnDeconstructedPrefab.Clicked())
    {
        ReturnDeconstructedPrefab(selection);
        return;
    }
    if (copyPlacedMaterialPrefab.visible && copyPlacedMaterialPrefab.Clicked())
    {
        CopyPlacedMaterialPrefab(selection);
        return;
    }
    if (deconstructMaterialPrefab.visible && deconstructMaterialPrefab.Clicked())
    {
        if (BeginLooseReplacement(selection, "", "")) deconstructMaterialPrefab.visible = false;
        return;
    }
    if (editing && beginSelectionSave.Clicked())
    {
        if (ValidatePrefabSelection())
        {
            namingSelectionPrefab = true;
            materialPrefabStatus.text = "";
        }
        return;
    }
    if (editing && namingSelectionPrefab)
    {
        bool submitted = selectionPrefabName.Submitted();
        if (cancelSelectionSave.Clicked())
        {
            namingSelectionPrefab = false;
            selectionPrefabName.value = "";
            materialPrefabStatus.text = "";
        }
        else if (confirmSelectionSave.Clicked() || submitted)
            SaveSelectionPrefab(submitted ? selectionPrefabName.text : selectionPrefabName.typed);
        return;
    }
    if (!hasFile) return;
    if (cancelMaterialPrefabDelete.Clicked())
    {
        pendingMaterialPrefabDelete = "";
        materialPrefabStatus.text = "";
        return;
    }
    if (confirmMaterialPrefabDelete.Clicked() && pendingMaterialPrefabDelete == file)
    {
        pendingMaterialPrefabDelete = "";
        string reply;
        bool removed = Prefabs::Delete(file, reply);
        RefreshMaterialPrefabs(removed ? "" : file);
        materialPrefabStatus.text = removed ? "Deleted " + MaterialPrefabLabel(file) + "." : "Couldn't delete the prefab file.";
        if (!removed) Log::Info(reply);
        return;
    }
    if (confirming) return;
    if (deleteMaterialPrefab.Clicked())
    {
        pendingMaterialPrefabDelete = file;
        materialPrefabStatus.text = "Permanently delete the saved prefab '" + MaterialPrefabLabel(file) + "'?";
        return;
    }
    bool submitted = materialPrefabName.Submitted();
    if (renameMaterialPrefab.Clicked() || submitted)
        RenameSavedMaterialPrefab(file, submitted ? materialPrefabName.text : materialPrefabName.typed);
    if (placeMaterialPrefab.Clicked())
    {
        string reply;
        array<int>@ pieces = Prefabs::Spawn(file, reply);
        if (!pieces.isEmpty()) RememberPlacedMaterialPrefab(pieces);
        materialPrefabStatus.text = pieces.isEmpty() ? "Couldn't place the saved prefab." :
            "Placed " + MaterialPrefabLabel(file) + " in front of the camera.";
        if (pieces.isEmpty()) Log::Info(reply);
    }
}
