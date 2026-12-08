UI::Text@ inspectorStatus;
UI::Button@ countPieces, scanPieces, clearMarks, removeDuplicates, confirmRemoval, cancelRemoval;
array<int>@ scanList;
array<int> suspects, outlined, keepers;
array<string> duplicateKeys;
array<string> fingerprints;
string previousFingerprint;
int keeperIndex = -1;
array<int> groupIndices;
string scanMap;
bool scanActive, fingerprintsSorted, removalPending;
uint scanIndex, matchIndex, markIndex;

void BuildInspectorPage()
{
    KitText("Scan ordinary geometry for pieces that share a class, position, rotation, and scale.");
    @countPieces = kit.AddButton("Count pieces");
    @scanPieces = kit.AddButton("Find and highlight");
    @clearMarks = kit.AddButton("Clear highlights");
    kit.NewRow();
    @removeDuplicates = kit.AddButton("Delete highlighted copies");
    @confirmRemoval = kit.AddButton("Confirm delete");
    @cancelRemoval = kit.AddButton("Cancel");
    kit.NewRow();
    @inspectorStatus = KitText("Open a map in the editor to inspect it.");
    SetRemovalControls(false);
}

void SetRemovalControls(bool confirming)
{
    removalPending = confirming;
    removeDuplicates.visible = !confirming && !scanActive && suspects.length() > 0;
    confirmRemoval.visible = confirming;
    cancelRemoval.visible = confirming;
}

void ResetInspector()
{
    if (!scanActive && outlined.length() == 0 && suspects.length() == 0) return;
    if (Editor::IsOpen() && !Editor::IsTesting() && Editor::MapName() == scanMap)
    {
        array<int>@ selected = Editor::Selection();
        for (uint i = 0; i < outlined.length(); i++)
            if (selected.find(outlined[i]) < 0) Editor::SetOutline(outlined[i], false);
    }
    outlined.resize(0);
    suspects.resize(0);
    keepers.resize(0);
    duplicateKeys.resize(0);
    fingerprints.resize(0);
    groupIndices.resize(0);
    @scanList = null;
    scanActive = false;
    scanMap = "";
    SetRemovalControls(false);
}

int Bucket(double value, double multiplier)
{
    return int(Math::floor(value * multiplier + .5));
}

int AngleBucket(double angle)
{
    int key = Bucket(angle, 10) % 3600;
    return key < 0 ? key + 3600 : key;
}

string PieceFingerprint(int id)
{
    double x, y, z, pitch, yaw, roll, sx, sy, sz;
    string kind = Editor::PieceClass(id);
    if (!IsMaterialPieceClass(kind) || !Editor::GetLocation(id, x, y, z) ||
        !Editor::GetRotation(id, pitch, yaw, roll) || !Editor::GetScale(id, sx, sy, sz))
        return "";
    return kind + "|" + Bucket(x, 10) + "," + Bucket(y, 10) + "," + Bucket(z, 10) +
           "|" + AngleBucket(pitch) + "," + AngleBucket(yaw) + "," + AngleBucket(roll) +
           "|" + Bucket(sx, 1000) + "," + Bucket(sy, 1000) + "," + Bucket(sz, 1000);
}

void FinishDuplicateGroup()
{
    if (groupIndices.length() > 1)
    {
        int keeper = scanList[keeperIndex];
        for (uint i = 0; i < groupIndices.length(); i++)
        {
            int index = groupIndices[i];
            if (index == keeperIndex) continue;
            suspects.insertLast(scanList[index]);
            keepers.insertLast(keeper);
            duplicateKeys.insertLast(previousFingerprint);
        }
    }
    groupIndices.resize(0);
    keeperIndex = -1;
}

void DeleteDuplicateCopies()
{
    for (uint i = 0; i < suspects.length(); i++)
        if (PieceFingerprint(suspects[i]) != duplicateKeys[i] || PieceFingerprint(keepers[i]) != duplicateKeys[i])
        {
            ResetInspector();
            inspectorStatus.text = "The pieces changed. Scan again before deleting.";
            return;
        }
    uint before = Editor::Pieces().length();
    uint requested = suspects.length();
    array<string> noClasses;
    array<double> noTransforms;
    Editor::ReplacePieces(suspects, noClasses, noTransforms, false);
    uint after = Editor::Pieces().length();
    ResetInspector();
    uint removed = before >= after ? before - after : 0;
    inspectorStatus.text = removed == requested ? "Deleted " + removed + (removed == 1 ? " extra copy." : " extra copies.") + " Use the editor's Undo to restore them." :
                           "" + removed + " of " + requested + " copies deleted. Scan again to refresh.";
}

void UpdateInspector(bool editing)
{
    bool count = countPieces.Clicked();
    bool scan = scanPieces.Clicked();
    bool clear = clearMarks.Clicked();
    bool remove = removeDuplicates.Clicked();
    bool confirm = confirmRemoval.Clicked();
    bool cancel = cancelRemoval.Clicked();
    if (!editing)
    {
        if (count || scan || clear)
            inspectorStatus.text = "Open a map in the editor to inspect it.";
        return;
    }
    if ((scanActive || suspects.length() > 0) && scanMap != Editor::MapName())
        ResetInspector();
    if (remove && Together::NetMode() != "standalone")
        inspectorStatus.text = "Open a local map to delete duplicates.";
    else if (remove && !scanActive && suspects.length() > 0)
    {
        SetRemovalControls(true);
        inspectorStatus.text = "Delete " + suspects.length() +
            (suspects.length() == 1 ? " extra copy?" : " extra copies?") + " One piece per group stays, even when the pieces have different finishes.";
    }
    if (cancel && removalPending)
    {
        SetRemovalControls(false);
        inspectorStatus.text = "Deletion canceled.";
    }
    if (confirm && removalPending && Together::NetMode() == "standalone")
        DeleteDuplicateCopies();
    if (clear || scan)
        ResetInspector();
    if (clear)
        inspectorStatus.text = "Highlights cleared.";
    if (count)
    {
        uint pieces = Editor::Pieces().length();
        inspectorStatus.text = "" + pieces + (pieces == 1 ? " piece" : " pieces") + " in this map.";
    }
    if (scan)
    {
        @scanList = Editor::Pieces();
        scanMap = Editor::MapName();
        scanIndex = matchIndex = markIndex = 0;
        fingerprintsSorted = false;
        previousFingerprint = "";
        keeperIndex = -1;
        scanActive = true;
        inspectorStatus.text = "Scanning " + scanList.length() + " pieces...";
    }
    if (!scanActive) return;

    double until = Host::Time() + .004;
    uint processed = 0;
    while (scanIndex < scanList.length() && processed++ < 40 && Host::Time() < until)
    {
        uint index = scanIndex++;
        int id = scanList[index];
        string fingerprint = PieceFingerprint(id);
        if (fingerprint == "") continue;
        fingerprints.insertLast(fingerprint + "|" + index);
    }
    if (scanIndex < scanList.length()) return;
    if (!fingerprintsSorted)
    {
        fingerprints.sortAsc();
        fingerprintsSorted = true;
        return;
    }

    processed = 0;
    while (matchIndex < fingerprints.length() && processed++ < 120 && Host::Time() < until)
    {
        string entry = fingerprints[matchIndex++];
        int separator = entry.findLast("|");
        string fingerprint = entry.substr(0, separator);
        int index = int(parseInt(entry.substr(separator + 1)));
        if (fingerprint != previousFingerprint) FinishDuplicateGroup();
        groupIndices.insertLast(index);
        if (keeperIndex < 0 || index < keeperIndex) keeperIndex = index;
        previousFingerprint = fingerprint;
    }
    if (matchIndex < fingerprints.length()) return;
    FinishDuplicateGroup();

    processed = 0;
    while (markIndex < suspects.length() && processed++ < 40 && Host::Time() < until)
    {
        int id = suspects[markIndex++];
        if (Editor::SetOutline(id, true)) outlined.insertLast(id);
    }
    if (markIndex < suspects.length()) return;
    inspectorStatus.text = "" + scanList.length() + (scanList.length() == 1 ? " piece. " : " pieces. ") +
                           suspects.length() + (suspects.length() == 1 ? " extra copy flagged, " : " extra copies flagged, ") +
                           outlined.length() + " highlighted.";
    scanActive = false;
    @scanList = null;
    fingerprints.resize(0);
    SetRemovalControls(false);
}
