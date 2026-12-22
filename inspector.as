UI::Text@ inspectorStatus, inspectorStackDetail;
UI::Dropdown@ inspectorStackList, inspectorKeeperList;
UI::Button@ countPieces, scanPieces, clearMarks, removeDuplicates, reviewRemoval, confirmRemoval, confirmReviewedRemoval, cancelRemoval;
array<int> outlined;
array<int>@ scanList;
bool scanActive;
int scanMapNumber = -1;
uint scanIndex, checkIndex, markStack, markPiece, flaggedCopies, unverifiedGroups, geometryCopies;
uint inspectorListedStacks;
int pendingRemoval = -2; // -2: none, -1: all geometry, otherwise one reviewed stack
const double inspectorPositionTolerance = .1;
const uint inspectorCellCount = 16384;

class InspectorPiece
{
    int id;
    string kind;
    double x, y, z, pitch, yaw, roll, sx, sy, sz;
}

class InspectorStack
{
    array<InspectorPiece@> pieces;
    int cellX, cellY, cellZ, next = -1;
    bool review, mixedFinishes;
}

array<InspectorStack@> scannedStacks, inspectorResults;
array<int> inspectorCells;

bool IsProtectedCoursePiece(const string &in kind)
{
    return kind.findFirst("PlayerStart") >= 0 || kind.findFirst("Finish") >= 0 ||
           kind.findFirst("Goal") >= 0 || kind.findFirst("Checkpoint") >= 0 ||
           kind.findFirst("CheckPoint") >= 0;
}

bool IsInspectorGeometry(const string &in kind)
{
    return kind.findFirst("BP_Ramp_") == 0 || kind.findFirst("BP_Prim_") == 0 ||
           kind.findFirst("BP_Track_") == 0 || kind.findFirst("BP_Pipe_") == 0 ||
           kind.findFirst("BP_GlossyRed_") == 0 || kind.findFirst("Bevel_Rail") == 0 ||
           kind == "MP_FlatGlassPlane_C";
}

bool ReadInspectorPiece(int id, InspectorPiece@ piece)
{
    piece.id = id;
    piece.kind = Editor::PieceClass(id);
    return piece.kind != "" && !IsProtectedCoursePiece(piece.kind) &&
           Editor::GetLocation(id, piece.x, piece.y, piece.z) &&
           Editor::GetRotation(id, piece.pitch, piece.yaw, piece.roll) &&
           Editor::GetScale(id, piece.sx, piece.sy, piece.sz);
}

double InspectorAngleDifference(double a, double b)
{
    double diff = Math::abs(a - b) % 360.0;
    return diff > 180 ? 360 - diff : diff;
}

bool InspectorPosesMatch(const InspectorPiece &in a, const InspectorPiece &in b,
                         double position, double angle, double scale)
{
    double x = a.x - b.x, y = a.y - b.y, z = a.z - b.z;
    return a.kind == b.kind && x * x + y * y + z * z <= position * position &&
           InspectorAngleDifference(a.pitch, b.pitch) <= angle &&
           InspectorAngleDifference(a.yaw, b.yaw) <= angle &&
           InspectorAngleDifference(a.roll, b.roll) <= angle &&
           Math::abs(a.sx - b.sx) <= scale && Math::abs(a.sy - b.sy) <= scale &&
           Math::abs(a.sz - b.sz) <= scale;
}

uint InspectorCell(int x, int y, int z)
{
    return (uint(x) * 73856093 ^ uint(y) * 19349663 ^ uint(z) * 83492791) & (inspectorCellCount - 1);
}

void AddInspectorPiece(InspectorPiece@ piece)
{
    double t = inspectorPositionTolerance;
    int minX = int(Math::floor(piece.x - t)), maxX = int(Math::floor(piece.x + t));
    int minY = int(Math::floor(piece.y - t)), maxY = int(Math::floor(piece.y + t));
    int minZ = int(Math::floor(piece.z - t)), maxZ = int(Math::floor(piece.z + t));
    int found = -1;

    // The cells narrow the search. The keeper's actual pose determines a match.
    for (int x = minX; x <= maxX; x++)
        for (int y = minY; y <= maxY; y++)
            for (int z = minZ; z <= maxZ; z++)
                for (int i = inspectorCells[InspectorCell(x, y, z)]; i >= 0; i = scannedStacks[i].next)
                {
                    InspectorStack@ stack = scannedStacks[i];
                    if (stack.cellX != x || stack.cellY != y || stack.cellZ != z ||
                        (found >= 0 && i >= found)) continue;
                    if (InspectorPosesMatch(stack.pieces[0], piece, t, .1, .001)) found = i;
                }

    if (found >= 0)
    {
        scannedStacks[found].pieces.insertLast(piece);
        return;
    }
    InspectorStack@ stack = InspectorStack();
    stack.pieces.insertLast(piece);
    stack.cellX = int(Math::floor(piece.x));
    stack.cellY = int(Math::floor(piece.y));
    stack.cellZ = int(Math::floor(piece.z));
    uint cell = InspectorCell(stack.cellX, stack.cellY, stack.cellZ);
    stack.next = inspectorCells[cell];
    inspectorCells[cell] = int(scannedStacks.length());
    scannedStacks.insertLast(stack);
}

// Covers the editor's exposed slots, including gaps between assigned slots.
const int inspectorMaterialSlots = 64;

bool SameInspectorFinishes(InspectorStack@ stack)
{
    for (int slot = 0; slot < inspectorMaterialSlots; slot++)
    {
        string finish = Editor::GetMaterial(stack.pieces[0].id, slot);
        if (slot == inspectorMaterialSlots - 1 && finish != "") return false;
        for (uint i = 1; i < stack.pieces.length(); i++)
            if (finish != Editor::GetMaterial(stack.pieces[i].id, slot)) return false;
    }
    return true;
}

bool MatchingEditorPieceData(InspectorStack@ stack)
{
    // Exporting and restoring a selection are synchronous editor operations.
    if (stack.pieces.length() > 32) return false;
    array<int> ids;
    for (uint i = 0; i < stack.pieces.length(); i++) ids.insertLast(stack.pieces[i].id);
    array<int>@ prior = Editor::Selection();
    if (!SamePieceSelection(prior, ids)) Editor::Select(ids);
    array<int>@ selected = Editor::Selection();
    bool matches = SamePieceSelection(ids, selected);
    if (matches)
    {
        string file = NewMaterialPrefabName(temporaryMaterialPrefix), reply;
        matches = Prefabs::Save(file, false, reply);
        if (matches)
        {
            array<string> records;
            matches = ReadMaterialItemStates(Prefabs::Read(file), records) && records.length() == ids.length();
            for (uint i = 1; i < records.length() && matches; i++) matches = records[i] == records[0];
            if (!Prefabs::Delete(file, reply)) Log::Info(reply);
        }
    }
    if (!SamePieceSelection(prior, Editor::Selection())) Editor::Select(prior);
    return matches;
}

string InspectorAssetName(const string &in kind)
{
    if (kind == "MP_AirVent_C") return "Air vent";
    int start = kind.findFirst("_") + 1;
    int end = kind.length();
    if (end > 2 && kind.substr(end - 2) == "_C") end -= 2;
    string name;
    for (int i = start; i < end; i++)
        name += kind[i] == 95 ? " " : kind.substr(i, 1);
    return name;
}

string InspectorStackLocation(const InspectorPiece &in piece)
{
    return "X " + int(Math::floor(piece.x + .5)) + ", Y " + int(Math::floor(piece.y + .5)) +
           ", Z " + int(Math::floor(piece.z + .5)) + " cm";
}

int SelectedInspectorStack()
{
    int index = inspectorStackList.selected - 1;
    return index >= 0 && uint(index) < inspectorResults.length() ? index : -1;
}

void UpdateInspectorControls()
{
    bool confirming = pendingRemoval != -2;
    int chosen = SelectedInspectorStack();
    bool hasResults = !scanActive && !inspectorResults.isEmpty();
    inspectorStackList.visible = hasResults;
    inspectorStackDetail.visible = hasResults && chosen >= 0;
    inspectorKeeperList.visible = hasResults && chosen >= 0 && inspectorResults[chosen].mixedFinishes && !confirming;
    removeDuplicates.visible = hasResults && !confirming && geometryCopies != 0;
    reviewRemoval.visible = hasResults && !confirming && chosen >= 0 && inspectorResults[chosen].review;
    confirmRemoval.visible = pendingRemoval == -1;
    confirmReviewedRemoval.visible = pendingRemoval >= 0;
    cancelRemoval.visible = confirming;
    if (inspectorStackDetail.visible)
    {
        InspectorStack@ stack = inspectorResults[chosen];
        inspectorStackDetail.text = InspectorAssetName(stack.pieces[0].kind) + " (" + stack.pieces[0].kind + ")\n" +
            InspectorStackLocation(stack.pieces[0]) + "\n" + (stack.pieces.length() - 1) +
            (stack.pieces.length() == 2 ? " extra copy." : " extra copies.") +
            (stack.mixedFinishes ? " Finishes differ. Choose which piece to keep." :
             stack.review ? " Requires individual review." : " Included in geometry cleanup.");
    }
}

void BuildInspectorPage()
{
    KitText("Find stacked duplicates across the editor. Start pads, checkpoints, and goal rings are protected.");
    @countPieces = kit.AddButton("Count pieces");
    @scanPieces = kit.AddButton("Find and highlight");
    @clearMarks = kit.AddButton("Clear highlights");
    kit.NewRow();
    @inspectorStatus = KitText("Open a map in the editor to inspect it.");
    @inspectorStackList = kit.AddDropdown(458);
    inspectorStackList.AddOption("Choose a stack to review");
    kit.NewRow();
    @inspectorStackDetail = KitText("");
    @inspectorKeeperList = kit.AddDropdown(458);
    kit.NewRow();
    @removeDuplicates = kit.AddButton("Delete highlighted copies");
    removeDuplicates.SetTooltip("Delete geometry duplicates with matching finishes. Review other stacks individually.");
    @reviewRemoval = kit.AddButton("Delete reviewed stack");
    kit.NewRow();
    @confirmRemoval = kit.AddButton("Confirm delete");
    @confirmReviewedRemoval = kit.AddButton("Confirm reviewed deletion");
    @cancelRemoval = kit.AddButton("Cancel");
    kit.NewRow();
    UpdateInspectorControls();
}

void RefreshInspectorResults()
{
    geometryCopies = 0;
    if (inspectorResults.isEmpty() && inspectorListedStacks == 0)
    {
        UpdateInspectorControls();
        return;
    }
    inspectorListedStacks = inspectorResults.length();
    inspectorStackList.ClearOptions();
    inspectorStackList.AddOption("Choose a stack to review");
    for (uint i = 0; i < inspectorResults.length(); i++)
    {
        InspectorStack@ stack = inspectorResults[i];
        uint copies = stack.pieces.length() - 1;
        if (!stack.review) geometryCopies += copies;
        inspectorStackList.AddOption("" + (i + 1) + ". " + InspectorAssetName(stack.pieces[0].kind) +
            (stack.review ? " (review)" : "") + " | " + InspectorStackLocation(stack.pieces[0]));
    }
    inspectorStackList.selected = 0;
    UpdateInspectorControls();
}

void ResetInspector()
{
    if (!scanActive && outlined.isEmpty() && inspectorResults.isEmpty()) return;
    if (Editor::IsOpen() && !Editor::IsTesting() && Host::MapNumber() == scanMapNumber)
    {
        array<int>@ selected = Editor::Selection();
        for (uint i = 0; i < outlined.length(); i++)
            if (selected.find(outlined[i]) < 0) Editor::SetOutline(outlined[i], false);
    }
    outlined.resize(0);
    inspectorResults.resize(0);
    scannedStacks.resize(0);
    inspectorCells.resize(0);
    @scanList = null;
    scanActive = false;
    scanMapNumber = -1;
    pendingRemoval = -2;
    RefreshInspectorResults();
}

bool InspectorStackUnchanged(InspectorStack@ stack)
{
    for (uint i = 0; i < stack.pieces.length(); i++)
    {
        InspectorPiece current;
        if (!ReadInspectorPiece(stack.pieces[i].id, current) ||
            !InspectorPosesMatch(stack.pieces[i], current, .0001, .0001, .000001)) return false;
    }
    return true;
}

void DeleteInspectorCopies(int choice)
{
    array<int> targets;
    for (uint i = 0; i < inspectorResults.length(); i++)
    {
        InspectorStack@ stack = inspectorResults[i];
        if (choice >= 0 ? int(i) != choice || !stack.review : stack.review) continue;
        if (!InspectorStackUnchanged(stack))
        {
            ResetInspector();
            inspectorStatus.text = "The pieces changed. Scan again before deleting.";
            return;
        }
        if ((!stack.review && !SameInspectorFinishes(stack)) ||
            (stack.review && !stack.mixedFinishes && !MatchingEditorPieceData(stack)))
        {
            ResetInspector();
            inspectorStatus.text = "The stack's settings changed or could not be checked. Scan again before deleting.";
            return;
        }
        int keeper = stack.mixedFinishes ? inspectorKeeperList.selected - 1 : 0;
        if (keeper < 0 || uint(keeper) >= stack.pieces.length()) return;
        for (uint j = 0; j < stack.pieces.length(); j++)
            if (int(j) != keeper) targets.insertLast(stack.pieces[j].id);
    }
    if (targets.isEmpty()) return;
    array<string> noClasses;
    array<double> noTransforms;
    uint before = Editor::Pieces().length();
    Editor::ReplacePieces(targets, noClasses, noTransforms, false);
    uint after = Editor::Pieces().length();
    uint removed = before >= after ? before - after : 0;
    if (removed != targets.length())
    {
        ResetInspector();
        inspectorStatus.text = "" + removed + " of " + targets.length() + " copies deleted. Scan again to refresh.";
        return;
    }

    for (int i = int(inspectorResults.length()) - 1; i >= 0; i--)
        if (choice < 0 ? !inspectorResults[i].review : i == choice) inspectorResults.removeAt(i);
    for (int i = int(outlined.length()) - 1; i >= 0; i--)
        if (targets.find(outlined[i]) >= 0) outlined.removeAt(i);
    pendingRemoval = -2;
    RefreshInspectorResults();
    inspectorStatus.text = "Deleted " + removed + (removed == 1 ? " extra copy." : " extra copies.") +
        " Use the editor's Undo to restore them.";
    if (!inspectorResults.isEmpty()) inspectorStatus.text += " Remaining stacks are still listed.";
}

void StartInspectorScan()
{
    ResetInspector();
    @scanList = Editor::Pieces();
    scanMapNumber = Host::MapNumber();
    scanIndex = checkIndex = markStack = unverifiedGroups = flaggedCopies = 0;
    markPiece = 1;
    inspectorCells.resize(inspectorCellCount);
    for (uint i = 0; i < inspectorCells.length(); i++) inspectorCells[i] = -1;
    scanActive = true;
    UpdateInspectorControls();
    inspectorStatus.text = "Scanning " + scanList.length() + " pieces...";
}

void ContinueInspectorScan()
{
    double until = Host::Time() + .004;
    uint processed = 0;
    while (scanIndex < scanList.length() && processed++ < 40 && Host::Time() < until)
    {
        InspectorPiece@ piece = InspectorPiece();
        if (ReadInspectorPiece(scanList[scanIndex++], piece)) AddInspectorPiece(piece);
    }
    if (scanIndex < scanList.length()) return;

    processed = 0;
    while (checkIndex < scannedStacks.length() && processed++ < 100 && Host::Time() < until)
    {
        InspectorStack@ stack = scannedStacks[checkIndex++];
        if (stack.pieces.length() < 2) continue;
        bool geometry = IsInspectorGeometry(stack.pieces[0].kind);
        stack.mixedFinishes = geometry && !SameInspectorFinishes(stack);
        stack.review = !geometry || stack.mixedFinishes;
        if (!geometry && (Together::NetMode() != "standalone" || !MatchingEditorPieceData(stack)))
            unverifiedGroups++;
        else
        {
            inspectorResults.insertLast(stack);
            flaggedCopies += stack.pieces.length() - 1;
        }
        // Host export is synchronous. Let the editor render between special stacks.
        if (!geometry) return;
    }
    if (checkIndex < scannedStacks.length()) return;

    processed = 0;
    while (markStack < inspectorResults.length() && processed++ < 40 && Host::Time() < until)
    {
        InspectorStack@ stack = inspectorResults[markStack];
        int id = stack.pieces[markPiece++].id;
        if (Editor::SetOutline(id, true)) outlined.insertLast(id);
        if (markPiece == stack.pieces.length())
        {
            markStack++;
            markPiece = 1;
        }
    }
    if (markStack < inspectorResults.length()) return;

    uint total = scanList.length();
    scanActive = false;
    @scanList = null;
    scannedStacks.resize(0);
    inspectorCells.resize(0);
    RefreshInspectorResults();
    uint reviewCopies = flaggedCopies - geometryCopies;
    inspectorStatus.text = "" + total + (total == 1 ? " piece. " : " pieces. ") +
        flaggedCopies + (flaggedCopies == 1 ? " extra copy flagged, " : " extra copies flagged, ") +
        outlined.length() + " highlighted.";
    if (reviewCopies > 0)
        inspectorStatus.text += " " + reviewCopies + (reviewCopies == 1 ? " copy needs" : " copies need") + " individual review.";
    if (unverifiedGroups > 0)
        inspectorStatus.text += " Skipped " + unverifiedGroups + (unverifiedGroups == 1 ? " stack" : " stacks") +
            " with different or unverified settings.";
}

void UpdateInspector(bool editing)
{
    bool count = countPieces.Clicked(), scan = scanPieces.Clicked(), clear = clearMarks.Clicked();
    bool remove = removeDuplicates.Clicked() && removeDuplicates.visible;
    bool review = reviewRemoval.Clicked() && reviewRemoval.visible;
    bool confirm = confirmRemoval.Clicked() && confirmRemoval.visible;
    bool confirmReview = confirmReviewedRemoval.Clicked() && confirmReviewedRemoval.visible;
    bool cancel = cancelRemoval.Clicked() && cancelRemoval.visible;
    if (!editing)
    {
        if (count || scan || clear) inspectorStatus.text = "Open a map in the editor to inspect it.";
        return;
    }
    if ((scanActive || !inspectorResults.isEmpty()) && scanMapNumber != Host::MapNumber()) ResetInspector();
    if (scan)
    {
        StartInspectorScan();
        return;
    }
    if (clear)
    {
        ResetInspector();
        inspectorStatus.text = "Highlights cleared.";
        return;
    }
    if (count)
    {
        uint total = Editor::Pieces().length();
        inspectorStatus.text = "" + total + (total == 1 ? " piece" : " pieces") + " in this map.";
    }
    if (scanActive)
    {
        ContinueInspectorScan();
        return;
    }
    if (inspectorStackList.Changed())
    {
        if (pendingRemoval != -2) inspectorStatus.text = "Selection changed. Deletion canceled.";
        pendingRemoval = -2;
        inspectorKeeperList.ClearOptions();
        inspectorKeeperList.AddOption("Choose a piece to keep");
        int chosen = SelectedInspectorStack();
        if (chosen >= 0 && inspectorResults[chosen].mixedFinishes)
        {
            InspectorStack@ stack = inspectorResults[chosen];
            for (uint i = 0; i < stack.pieces.length(); i++)
            {
                string label = "" + (i + 1) + ".";
                for (int slot = 0; slot < inspectorMaterialSlots; slot++)
                {
                    string finish = Editor::GetMaterial(stack.pieces[i].id, slot);
                    if (finish != "") label += " " + finish;
                }
                inspectorKeeperList.AddOption(label);
            }
        }
        inspectorKeeperList.selected = 0;
        UpdateInspectorControls();
    }
    if (cancel && pendingRemoval != -2)
    {
        pendingRemoval = -2;
        UpdateInspectorControls();
        inspectorStatus.text = "Deletion canceled.";
    }
    if ((remove || review) && Together::NetMode() != "standalone")
    {
        inspectorStatus.text = "Open a local map to delete duplicates.";
        return;
    }
    if (remove)
    {
        pendingRemoval = -1;
        inspectorStatus.text = "Delete " + geometryCopies + (geometryCopies == 1 ? " extra geometry copy?" : " extra geometry copies?");
        UpdateInspectorControls();
    }
    if (review)
    {
        int chosen = SelectedInspectorStack();
        if (chosen >= 0)
        {
            InspectorStack@ stack = inspectorResults[chosen];
            if (stack.mixedFinishes && inspectorKeeperList.selected < 1)
            {
                inspectorStatus.text = "Choose which piece to keep before confirming deletion.";
                return;
            }
            pendingRemoval = chosen;
            inspectorStatus.text = "Confirm deletion of the extra copies in this " +
                InspectorAssetName(stack.pieces[0].kind) + " stack. This may change how the track plays.";
            UpdateInspectorControls();
        }
    }
    if (Together::NetMode() != "standalone") return;
    if (confirm && pendingRemoval == -1) DeleteInspectorCopies(-1);
    if (confirmReview && pendingRemoval >= 0) DeleteInspectorCopies(pendingRemoval);
}
