UI::Button@ boxSelectButton, boxSelectSample, boxSelectStart, boxSelectClearFilters;
UI::Dropdown@ boxSelectMatch, boxSelectHeight, boxSelectDepth, boxSelectOperation, boxSelectVisibility;
UI::Slider@ boxSelectRange, boxSelectDepthRange;
UI::CheckBox@ boxSkipRoom, extendSkipRoom;
bool boxSkipRoomDuringDrag;
UI::Text@ boxSelectReference, boxSelectRangeLabel, boxSelectDepthLabel, boxSelectStatus, boxSelectOverlayText;
UI::Window@ boxSelectOverlay;
UI::Rect@ boxSelectFrame;
int boxSelectPage;
const int freePieceBox = 0, snapPieceBox = 1, extendPieceBox = 2;
int pieceBoxMode;
bool boxSelectActive, boxSelectReady, boxSelectStarting, boxSelectDragging, boxSelectScanning;
float boxSelectStartX, boxSelectStartY, boxSelectLeft, boxSelectTop, boxSelectRight, boxSelectBottom;
double boxSelectSampleX, boxSelectSampleY, boxSelectSampleZ;
double boxSelectViewDX, boxSelectViewDY, boxSelectViewDZ;
string boxSelectSampleClass, boxSelectSampleFinish;
array<int> boxSelectPrevious, boxSelectPreviousSorted, boxSelectPieces, boxSelectMatches;
array<int> boxSelectExpanded, boxSelectRejected, boxSelectMixed;
array<bool> boxSelectPreview;
uint boxSelectScanIndex, boxPreviewIndex, boxPreviewRemaining, boxPreviewCount;
array<BoxPieceBounds@> boxSelectBounds;
class BoxPieceCenter
{
    float x, y;
    bool measured, projected, curve;
}
array<BoxPieceCenter> boxSelectCenters;
double boxSelectCameraX, boxSelectCameraY, boxSelectCameraZ;
double boxSelectCameraDX, boxSelectCameraDY, boxSelectCameraDZ;
bool boxSelectCameraKnown;
bool boxSelectLoading;
array<int>@ boxSelectAvailablePieces;
bool boxSelectTouching;
float boxSelectEndX, boxSelectEndY;
// The editor selects synchronously. Bound how much work one drag can ask it to do.
const uint boxSelectLimit = 256;

void BuildBoxSelectHeader()
{
    @boxSelectStart = kit.AddButton("Draw selection box");
    @boxSelectClearFilters = kit.AddButton("Clear filters");
    kit.NewRow();
    @boxSelectStatus = KitText("");
}

void BuildBoxSelectPage()
{
    KitText("Box Select", 18);
    KitText("Drag right to select centers. Drag left to select pieces touching the box.");
    @boxSelectOperation = kit.AddDropdown(355);
    boxSelectOperation.AddOption("Replace selection");
    boxSelectOperation.AddOption("Add to selection");
    boxSelectOperation.AddOption("Remove from selection");
    kit.NewRow();
    @boxSelectVisibility = kit.AddDropdown(355);
    boxSelectVisibility.AddOption("Through pieces");
    boxSelectVisibility.AddOption("Visible only");
    kit.NewRow();
    @boxSkipRoom = kit.AddCheckBox("Skip room surfaces");
    kit.NewRow();
    BuildBoxSelectViews();

    @boxSelectSample = kit.AddButton("Use selected piece as sample");
    kit.NewRow();
    @boxSelectReference = KitText("");

    KitText("Piece filter");
    @boxSelectMatch = kit.AddDropdown(355);
    boxSelectMatch.AddOption("Any piece");
    boxSelectMatch.AddOption("Same piece type");
    boxSelectMatch.AddOption("Same finish");
    boxSelectMatch.AddOption("Same type and finish");
    boxSelectMatch.AddOption("Exclude same piece type");
    boxSelectMatch.AddOption("Exclude same type and finish");
    kit.NewRow();

    KitText("Height filter");
    @boxSelectHeight = kit.AddDropdown(355);
    boxSelectHeight.AddOption("Any height");
    boxSelectHeight.AddOption("Below sample");
    boxSelectHeight.AddOption("Near sample");
    boxSelectHeight.AddOption("Above sample");
    kit.NewRow();
    @boxSelectRangeLabel = KitText("Height range");
    @boxSelectRange = kit.AddSlider(355);
    boxSelectRange.value = .1f;
    kit.NewRow();

    KitText("View depth filter");
    @boxSelectDepth = kit.AddDropdown(355);
    boxSelectDepth.AddOption("Any depth");
    boxSelectDepth.AddOption("Closer than sample");
    boxSelectDepth.AddOption("Same depth as sample");
    boxSelectDepth.AddOption("Farther than sample");
    kit.NewRow();
    @boxSelectDepthLabel = KitText("View depth range");
    @boxSelectDepthRange = kit.AddSlider(355);
    boxSelectDepthRange.value = .075f;
    kit.NewRow();

    @boxSelectOverlay = UI::CreateWindow();
    boxSelectOverlay.SetAnchor(0, 0);
    boxSelectOverlay.SetPivot(0, 0);
    boxSelectOverlay.SetPadding(0, 0);
    boxSelectOverlay.SetBackground(0, 0, 0, .015f);
    boxSelectOverlay.SetBlocksClicks(true);
    @boxSelectFrame = boxSelectOverlay.AddRect(0, 0, 0, 0);
    boxSelectFrame.SetColor(.65f, .94f, .20f, .24f);
    @boxSelectOverlayText = boxSelectOverlay.AddTextAt("Drag to select. Right-click to cancel.", 17, 20, 56);
    boxSelectOverlay.visible = false;
    ResetBoxSelect();
}

void ReadBoxSample()
{
    array<int>@ ids = Editor::Selection();
    if (ids.isEmpty())
    {
        boxSelectReference.text = boxSelectSampleClass == "" ? "No sample selected." :
            "Sample: " + boxSelectSampleClass + " / " + boxSelectSampleFinish;
        return;
    }
    if (!Editor::GetLocation(ids[0], boxSelectSampleX, boxSelectSampleY, boxSelectSampleZ)) return;
    boxSelectSampleClass = Editor::PieceClass(ids[0]);
    boxSelectSampleFinish = Editor::GetMaterial(ids[0]);
    boxSelectReference.text = "Sample: " + boxSelectSampleClass;
    if (boxSelectSampleFinish != "")
        boxSelectReference.text += " / " + boxSelectSampleFinish;
}

double BoxSelectDistance(float slider)
{
    return 25 + 12000 * slider * slider;
}

void UpdateBoxSelectPage(float dt)
{
    UpdateBoxSelectView(dt);
    if (boxViewFraming || Plugins::ManagerShown()) return;
    if (boxSelectSample.Clicked()) ReadBoxSample();
    if (boxSelectClearFilters.Clicked())
    {
        boxSelectMatch.selected = 0;
        boxSelectHeight.selected = 0;
        boxSelectDepth.selected = 0;
        boxSelectVisibility.selected = 0;
        boxSelectStatus.text = "";
    }
    bool showRange = boxSelectHeight.selected != 0;
    bool showDepth = boxSelectDepth.selected != 0;
    boxSelectRange.visible = showRange;
    boxSelectRangeLabel.visible = showRange;
    if (showRange)
        boxSelectRangeLabel.text = "Height range: " + int(BoxSelectDistance(boxSelectRange.value)) + " cm around the sample";
    boxSelectDepthRange.visible = showDepth;
    boxSelectDepthLabel.visible = showDepth;
    if (showDepth)
        boxSelectDepthLabel.text = "Depth range: " + int(BoxSelectDistance(boxSelectDepthRange.value)) + " cm around the sample";
    bool directDrag = BoxViewCanDrag() && Input::Pressed(Input::MouseLeft);
    if (!boxSelectStart.Clicked() && !directDrag) return;
    if ((boxSelectMatch.selected != 0 || showRange || showDepth) && boxSelectSampleClass == "")
    {
        boxSelectStatus.text = "Select a piece in the editor, then use it as a sample.";
        return;
    }
    if ((boxSelectMatch.selected == 2 || boxSelectMatch.selected == 3 ||
         boxSelectMatch.selected == 5) && boxSelectSampleFinish == "")
    {
        boxSelectStatus.text = "Pick a sample with a visible finish or choose a different filter.";
        return;
    }
    StartPieceBox(freePieceBox, directDrag);
}

bool StartPieceBox(int mode, bool directDrag = false)
{
    float width, height;
    if (!UI::ScreenSize(width, height)) return false;
    pieceBoxMode = mode;
    boxSkipRoomDuringDrag = mode == freePieceBox ? boxSkipRoom.checked :
                            mode == extendPieceBox && extendSkipRoom.checked;
    boxSelectStatus.text = "";
    boxSelectOverlay.SetRect(0, 0, width, height);
    boxSelectOverlayText.text = "Preparing pieces for Box Select...";
    boxSelectLoading = true;
    @boxSelectAvailablePieces = null;
    boxSelectPrevious = Editor::Selection();
    if (mode == freePieceBox && boxSelectOperation.selected != 0 && boxSelectPrevious.length() > boxSelectLimit)
    {
        boxSelectStatus.text = "Start with a smaller selection to use Add or Remove.";
        return false;
    }
    boxSelectPreviousSorted = boxSelectPrevious;
    boxSelectPreviousSorted.sortAsc();
    boxSelectActive = true;
    boxSelectOverlay.visible = true;
    boxViewInput.visible = false;
    kit.visible = false;
    if (directDrag)
    {
        boxSelectReady = true;
        UpdateBoxSelectDrag(true);
    }
    return true;
}

array<int> boxSelectionForTabs;
int boxCommitPhase;
array<int> boxCommitResult;
bool boxCommitSkippedGroups;

void PreserveBoxSelectionForTabs(bool editing)
{
    if (boxSelectionForTabs.isEmpty()) return;
    if (!editing || !kitOpen || (!kit.hovered && Input::Pressed(Input::MouseLeft)) ||
        Input::Pressed(Input::Escape) || Input::Pressed(Input::Key(46)) ||
        (Input::Down(Input::Key(17)) && (Input::Pressed(Input::Key(90)) || Input::Pressed(Input::Key(89)))))
    {
        boxSelectionForTabs.resize(0);
        return;
    }
    array<int>@ selected = Editor::Selection();
    if (selected.isEmpty() && kit.hovered && Input::Down(Input::MouseLeft))
        Editor::Select(boxSelectionForTabs);
    else if (!selected.isEmpty() && !SamePieceSelection(selected, boxSelectionForTabs))
        boxSelectionForTabs.resize(0);
}

void EndBoxSelect(const string &in status, bool keepSelection = false)
{
    if (keepSelection) boxSelectionForTabs = Editor::Selection();
    boxCommitPhase = 0;
    boxCommitResult.resize(0);
    ClearBoxSelectPreview();
    boxSelectActive = false;
    boxSelectReady = false;
    boxSelectStarting = false;
    boxSelectLoading = false;
    @boxSelectAvailablePieces = null;
    boxSelectDragging = false;
    boxSelectScanning = false;
    boxSelectFrame.visible = false;
    boxSelectOverlay.visible = false;
    boxSelectPrevious.resize(0);
    boxSelectPreviousSorted.resize(0);
    boxSelectPieces.resize(0);
    boxSelectBounds.resize(0);
    boxSelectCenters.resize(0);
    boxSelectCameraKnown = false;
    boxSelectMatches.resize(0);
    boxSelectExpanded.resize(0);
    boxSelectRejected.resize(0);
    boxSelectMixed.resize(0);
    if (pieceBoxMode == snapPieceBox) seamStatus.text = status;
    else if (pieceBoxMode == extendPieceBox) extendStatus.text = status;
    else boxSelectStatus.text = status;
    pieceBoxMode = freePieceBox;
}

void ResetBoxSelect()
{
    EndBoxSelect("");
    boxSelectionForTabs.resize(0);
    ReleaseBoxSelectView();
    boxSkipRoomDuringDrag = false;
    boxSelectSampleClass = "";
    boxSelectSampleFinish = "";
    boxSelectReference.text = "No sample selected.";
    boxSelectMatch.selected = 0;
    boxSelectHeight.selected = 0;
    boxSelectDepth.selected = 0;
    boxSelectOperation.selected = 0;
    boxSelectVisibility.selected = 0;
    boxSelectRange.visible = false;
    boxSelectRangeLabel.visible = false;
    boxSelectDepthRange.visible = false;
    boxSelectDepthLabel.visible = false;
}

bool InBoxBand(int mode, double offset, double range)
{
    return mode == 0 || (mode == 1 && offset < -range) ||
           (mode == 2 && Math::abs(offset) <= range) || (mode == 3 && offset > range);
}

bool IsBoxRoomSurface(int id)
{
    MaterialPiece pose;
    if (!ReadPiecePose(id, pose)) return false;
    TrackPart part;
    if (GetTrackPart(pose.kind, part) && (part.profile != 0 || part.arcRadius != 0 ||
                                         part.kind.findFirst("BP_Ramp_") == 0)) return false;
    TrackObstacle bounds;
    if (!ReadTrackObstacle(pose.kind, pose, bounds)) return false;
    array<double> half = {bounds.half.x, bounds.half.y, bounds.half.z};
    half.sortAsc();
    return half[1] >= 650 && half[2] >= 1100 && half[0] <= half[1] * .3;
}

bool PassesBoxSelectFilters(int id)
{
    if (boxSkipRoomDuringDrag && IsBoxRoomSurface(id)) return false;
    if (pieceBoxMode == extendPieceBox) return CanCopyExtensionPiece(id);
    if (pieceBoxMode == snapPieceBox)
    {
        if (id == trackAnchor) return false;
        MaterialPiece pose;
        TrackPart part;
        return ReadTrackPart(id, pose, part) && part.EndCount() > 0;
    }
    int height = boxSelectHeight.selected;
    int depth = boxSelectDepth.selected;
    if (height != 0 || depth != 0)
    {
        double x, y, z;
        if (!Editor::GetLocation(id, x, y, z)) return false;
        double deltaZ = z - boxSelectSampleZ;
        if (!InBoxBand(height, deltaZ, BoxSelectDistance(boxSelectRange.value))) return false;
        if (depth != 0)
        {
            double alongView = (x - boxSelectSampleX) * boxSelectViewDX +
                               (y - boxSelectSampleY) * boxSelectViewDY + deltaZ * boxSelectViewDZ;
            if (!InBoxBand(depth, alongView, BoxSelectDistance(boxSelectDepthRange.value))) return false;
        }
    }
    int mode = boxSelectMatch.selected;
    if (mode == 0) return true;
    bool sameType = Editor::PieceClass(id) == boxSelectSampleClass;
    if (mode == 1) return sameType;
    if (mode == 4) return !sameType;
    if (mode == 3 && !sameType) return false;
    if (mode == 5 && !sameType) return true;
    bool sameFinish = Editor::GetMaterial(id) == boxSelectSampleFinish;
    return mode == 5 ? !sameFinish : sameFinish;
}

void RefreshBoxProjectionCamera()
{
    double x, y, z, dx, dy, dz;
    if (!ReadBoxViewRay(x, y, z, dx, dy, dz)) return;
    if (boxSelectCameraKnown && Math::abs(x - boxSelectCameraX) < .25 &&
        Math::abs(y - boxSelectCameraY) < .25 && Math::abs(z - boxSelectCameraZ) < .25 &&
        Math::abs(dx - boxSelectCameraDX) < .00005 && Math::abs(dy - boxSelectCameraDY) < .00005 &&
        Math::abs(dz - boxSelectCameraDZ) < .00005) return;
    if (boxSelectCameraKnown)
    {
        boxSelectCenters.resize(0);
        boxSelectCenters.resize(boxSelectPieces.length());
        boxSelectBounds.resize(0);
        boxSelectBounds.resize(boxSelectPieces.length());
        boxPreviewIndex = 0;
        boxPreviewRemaining = boxSelectPieces.length();
    }
    boxSelectCameraX = x;
    boxSelectCameraY = y;
    boxSelectCameraZ = z;
    boxSelectCameraDX = dx;
    boxSelectCameraDY = dy;
    boxSelectCameraDZ = dz;
    boxSelectCameraKnown = true;
}

bool IsInBoxSelect(uint index)
{
    int id = boxSelectPieces[index];
    bool visibleOnly = (pieceBoxMode == freePieceBox && boxSelectVisibility.selected != 0);
    BoxPieceCenter@ center = boxSelectCenters[index];
    if (!center.measured)
    {
        center.curve = Editor::PieceClass(id) == "BP_Spline_C";
        if (!center.curve && !boxSelectTouching)
            center.projected = Editor::ScreenPosition(id, center.x, center.y);
        center.measured = center.curve || !boxSelectTouching;
    }
    // Center mode cannot match an off-box center. Avoid measuring full
    // mesh bounds or checking visibility for those pieces.
    if (!boxSelectTouching && !center.curve &&
        (!center.projected || center.x < boxSelectLeft || center.x > boxSelectRight ||
         center.y < boxSelectTop || center.y > boxSelectBottom)) return false;
    bool useBounds = boxSelectTouching || visibleOnly || center.curve;
    float x, y;
    bool onScreen;
    BoxPieceBounds@ bounds;
    if (useBounds)
    {
        if (boxSelectBounds[index] is null) @boxSelectBounds[index] = BoxPieceBounds(id);
        @bounds = boxSelectBounds[index];
        x = bounds.centerX;
        y = bounds.centerY;
        onScreen = bounds.centerOnScreen;
    }
    else
    {
        x = center.x;
        y = center.y;
        onScreen = center.projected;
    }

    bool inside = onScreen && x >= boxSelectLeft && x <= boxSelectRight &&
                  y >= boxSelectTop && y <= boxSelectBottom;
    if (boxSelectTouching && bounds.projected)
        inside = bounds.TouchesBox();
    return inside && PassesBoxSelectFilters(id) && (!visibleOnly || bounds.VisibleInBox());
}

bool ContainsBoxPiece(const array<int> &in ordered, int id)
{
    uint first = 0, last = ordered.length();
    while (first < last)
    {
        uint middle = first + (last - first) / 2;
        if (ordered[middle] == id) return true;
        if (ordered[middle] < id) first = middle + 1;
        else last = middle;
    }
    return false;
}

void ClearBoxSelectPreview()
{
    for (uint i = 0; i < boxSelectPreview.length(); i++)
    {
        if (!boxSelectPreview[i]) continue;
        int id = boxSelectPieces[i];
        if (outlined.find(id) < 0 && !ContainsBoxPiece(boxSelectPreviousSorted, id)) Editor::SetOutline(id, false);
    }
    boxSelectPreview.resize(0);
}

void PreviewBoxSelect()
{
    // Limit viewport and outline calls per frame, even on a large map.
    uint budget = boxSelectTouching ? 24 : 96;
    double until = Host::Time() + .004;
    while (budget-- != 0 && boxPreviewRemaining != 0 && Host::Time() < until)
    {
        uint index = boxPreviewIndex;
        int id = boxSelectPieces[index];
        bool matches = IsInBoxSelect(index);
        boxPreviewIndex = (boxPreviewIndex + 1) % boxSelectPieces.length();
        boxPreviewRemaining--;
        if (matches == boxSelectPreview[index]) continue;
        boxSelectPreview[index] = matches;
        if (matches) boxPreviewCount++;
        else boxPreviewCount--;
        if (matches || (!ContainsBoxPiece(boxSelectPreviousSorted, id) && outlined.find(id) < 0)) Editor::SetOutline(id, matches);
    }
}

void CompleteBoxSelect(const array<int> &in matches, bool skippedMixedGroups = false)
{
    array<int> result = matches;
    array<int> orderedMatches = matches;
    orderedMatches.sortAsc();
    if (boxSelectOperation.selected == 1)
    {
        for (uint i = 0; i < boxSelectPrevious.length(); i++)
            if (!ContainsBoxPiece(orderedMatches, boxSelectPrevious[i])) result.insertLast(boxSelectPrevious[i]);
    }
    else if (boxSelectOperation.selected == 2)
    {
        result.resize(0);
        for (uint i = 0; i < boxSelectPrevious.length(); i++)
            if (!ContainsBoxPiece(orderedMatches, boxSelectPrevious[i])) result.insertLast(boxSelectPrevious[i]);
    }
    if (result.length() > boxSelectLimit)
    {
        boxCommitResult = boxSelectPrevious;
        boxCommitPhase = 5;
        return;
    }
    boxCommitResult = result;
    boxCommitSkippedGroups = skippedMixedGroups;
    boxCommitPhase = 3;
}

void ApplyFilteredBoxSelection()
{
    if (pieceBoxMode == extendPieceBox)
    {
        if (boxSelectMatches.isEmpty() || boxSelectMatches.length() > extensionLimit)
        {
            EndBoxSelect("Draw around up to " + extensionLimit + " route pieces.");
            return;
        }
        Editor::Select(boxSelectMatches);
        array<int>@ expanded = Editor::Selection();
        bool excludedMember = false;
        for (uint i = 0; !excludedMember && i < expanded.length(); i++)
            excludedMember = !PassesBoxSelectFilters(expanded[i]);
        if (excludedMember)
        {
            Editor::Select(boxSelectPrevious);
            EndBoxSelect("A group includes an excluded piece. Deconstruct it or choose other route pieces.");
            return;
        }
        uint count = expanded.length();
        if (count > extensionLimit)
        {
            Editor::Select(boxSelectPrevious);
            EndBoxSelect("This selection includes a group. Choose up to " + extensionLimit + " route pieces.");
            return;
        }
        EndBoxSelect(count + " pieces selected. Choose Preview Extension.", true);
        return;
    }
    if (pieceBoxMode == snapPieceBox)
    {
        if (boxSelectMatches.isEmpty() || boxSelectMatches.length() > 8)
        {
            EndBoxSelect("Draw around one to eight pieces to snap.");
            return;
        }
        // Each move must target a loose piece. Leave grouped pieces alone
        // instead of expanding them outside the box.
        array<int> loose;
        for (uint i = 0; i < boxSelectMatches.length(); i++)
        {
            array<int> one = {boxSelectMatches[i]};
            Editor::Select(one);
            if (SamePieceSelection(one, Editor::Selection())) loose.insertLast(one[0]);
        }
        if (loose.isEmpty()) Editor::Select(boxSelectPrevious);
        else Editor::Select(loose);
        EndBoxSelect(loose.isEmpty() ? "No loose pieces in the box." :
            loose.length() + " pieces selected. Choose Preview Snap.");
        return;
    }
    if (boxSelectMatches.isEmpty())
    {
        EndBoxSelect("No pieces matched in the box.");
        return;
    }
    ClearBoxSelectPreview();
    boxCommitPhase = 1;
}

void CheckExpandedBoxSelection()
{
    array<int>@ selected = Editor::Selection();
    if (selected.length() > boxSelectLimit)
    {
        boxCommitResult = boxSelectPrevious;
        boxCommitPhase = 5;
        return;
    }
    bool visibleOnly = (pieceBoxMode == freePieceBox && boxSelectVisibility.selected != 0);
    bool filtered = visibleOnly || boxSkipRoomDuringDrag || boxSelectMatch.selected != 0 || boxSelectHeight.selected != 0 || boxSelectDepth.selected != 0;
    if (filtered)
    {
        array<int> orderedMatches = boxSelectMatches;
        orderedMatches.sortAsc();
        for (uint i = 0; i < selected.length(); i++)
        {
            if (!ContainsBoxPiece(orderedMatches, selected[i]) && (visibleOnly || !PassesBoxSelectFilters(selected[i])))
                boxSelectMixed.insertLast(selected[i]);
        }
    }
    if (!boxSelectMixed.isEmpty())
    {
        boxSelectExpanded = selected;
        boxCommitPhase = 0;
    }
    else if (boxSelectOperation.selected == 0)
        EndBoxSelect("" + selected.length() + " pieces selected.", true);
    else
        CompleteBoxSelect(selected);
}

void SkipMixedBoxGroups()
{
    if (!boxSelectMixed.isEmpty())
    {
        int id = boxSelectMixed[boxSelectMixed.length() - 1];
        boxSelectMixed.removeLast();
        if (boxSelectRejected.find(id) >= 0) return;
        // Selecting one member reveals its whole group. Skip the whole group
        // if any member would bring a filtered-out piece into the result.
        array<int> member = {id};
        Editor::Select(member);
        array<int>@ group = Editor::Selection();
        boxSelectRejected.insertLast(id);
        for (uint i = 0; i < group.length(); i++)
            if (boxSelectRejected.find(group[i]) < 0) boxSelectRejected.insertLast(group[i]);
        return;
    }
    boxSelectRejected.sortAsc();
    array<int> compatible;
    for (uint i = 0; i < boxSelectExpanded.length(); i++)
        if (!ContainsBoxPiece(boxSelectRejected, boxSelectExpanded[i])) compatible.insertLast(boxSelectExpanded[i]);
    if (compatible.isEmpty())
    {
        Editor::Select(boxSelectPrevious);
        EndBoxSelect("No whole groups matched these filters. The previous selection was kept.");
        return;
    }
    CompleteBoxSelect(compatible, true);
}

void CommitBoxSelection()
{
    if (boxCommitPhase == 1)
    {
        // Editor::Select is synchronous. Advance before it runs so a slow native
        // refresh cannot make the next frame select the same pieces again.
        boxCommitPhase = 2;
        Editor::Select(boxSelectMatches);
        return;
    }
    if (boxCommitPhase == 2)
    {
        CheckExpandedBoxSelection();
        return;
    }
    if (boxCommitPhase == 3 || boxCommitPhase == 5)
    {
        boxCommitPhase++;
        Editor::Select(boxCommitResult);
        return;
    }
    uint count = Editor::Selection().length();
    if (boxCommitPhase == 6)
        EndBoxSelect("Select up to " + boxSelectLimit + " pieces. The previous selection was kept.", true);
    else
    {
        string status = "" + count + " pieces selected.";
        if (boxCommitSkippedGroups) status += " Groups with mixed matches were skipped.";
        EndBoxSelect(status, true);
    }
}

void ScanBoxSelect()
{
    uint budget = boxSelectTouching ? 48 : 160;
    uint end = boxSelectScanIndex + budget;
    double until = Host::Time() + .004;
    for (; boxSelectScanIndex < end && boxSelectScanIndex < boxSelectPieces.length() && Host::Time() < until; boxSelectScanIndex++)
    {
        int id = boxSelectPieces[boxSelectScanIndex];
        bool matches = boxPreviewRemaining == 0 ? boxSelectPreview[boxSelectScanIndex] : IsInBoxSelect(boxSelectScanIndex);
        if (matches) boxSelectMatches.insertLast(id);
        if (boxSelectMatches.length() > boxSelectLimit) break;
    }
    if (boxSelectMatches.length() > boxSelectLimit)
        EndBoxSelect("Select up to " + boxSelectLimit + " pieces. The previous selection was kept.", true);
    else if (boxSelectScanIndex == boxSelectPieces.length())
        ApplyFilteredBoxSelection();
}

void UpdateBoxSelectDrag(bool editing)
{
    if (!CanChangeMaterials(editing) || Input::Pressed(Input::Escape) || Input::Pressed(Input::MouseRight))
    {
        if (editing && (!boxSelectExpanded.isEmpty() || boxCommitPhase >= 2)) Editor::Select(boxSelectPrevious);
        EndBoxSelect("Box selection canceled.");
        return;
    }
    if (boxSelectScanning)
    {
        if (boxCommitPhase != 0) CommitBoxSelection();
        else if (boxSelectExpanded.isEmpty()) ScanBoxSelect();
        else SkipMixedBoxGroups();
        return;
    }
    bool held = Input::Down(Input::MouseLeft);
    if (!boxSelectReady)
    {
        boxSelectReady = !held;
        return;
    }
    float x, y;
    bool inside = Input::MousePosition(x, y);
    if (!boxSelectDragging && !boxSelectStarting && held && inside)
    {
        double eyeX, eyeY, eyeZ;
        if (pieceBoxMode == freePieceBox && boxSelectDepth.selected != 0 &&
            !ReadBoxViewRay(eyeX, eyeY, eyeZ, boxSelectViewDX, boxSelectViewDY, boxSelectViewDZ))
        {
            EndBoxSelect("The view depth filter needs an active editor camera.");
            return;
        }
        boxSelectStartX = x;
        boxSelectStartY = y;
        boxSelectStarting = true;
    }
    if (boxSelectLoading)
    {
        // Keep the native result even if the host cuts this update after
        // returning it. Resume on the next frame with the original drag origin.
        if (boxSelectAvailablePieces is null) @boxSelectAvailablePieces = Editor::Pieces();
        boxSelectPieces = boxSelectAvailablePieces;
        boxSelectLoading = false;
        @boxSelectAvailablePieces = null;
        boxSelectOverlayText.text = "Drag to select. Right-click to cancel.";
    }
    if (!boxSelectStarting) return;
    if (!boxSelectDragging)
    {
        boxSelectEndX = boxSelectStartX;
        boxSelectEndY = boxSelectStartY;
        boxSelectTouching = false;
        boxPreviewCount = 0;
        boxSelectFrame.visible = true;
        boxSelectPreview.resize(boxSelectPieces.length());
        boxSelectBounds.resize(boxSelectPieces.length());
        boxSelectCenters.resize(boxSelectPieces.length());
        boxPreviewIndex = 0;
        boxPreviewRemaining = boxSelectPieces.length();
        boxSelectDragging = true;
    }
    RefreshBoxProjectionCamera();
    if (inside)
    {
        if (x != boxSelectEndX || y != boxSelectEndY) boxPreviewRemaining = boxSelectPieces.length();
        boxSelectEndX = x;
        boxSelectEndY = y;
        boxSelectTouching = x < boxSelectStartX;
        if (boxSelectTouching) boxSelectFrame.SetColor(.25f, .72f, 1, .28f);
        else boxSelectFrame.SetColor(.65f, .94f, .20f, .24f);
        boxSelectLeft = x < boxSelectStartX ? x : boxSelectStartX;
        boxSelectRight = x > boxSelectStartX ? x : boxSelectStartX;
        boxSelectTop = y < boxSelectStartY ? y : boxSelectStartY;
        boxSelectBottom = y > boxSelectStartY ? y : boxSelectStartY;
        boxSelectFrame.SetRect(boxSelectLeft, boxSelectTop,
                               boxSelectRight - boxSelectLeft, boxSelectBottom - boxSelectTop);
        if (held)
        {
            PreviewBoxSelect();
            string mode = boxSelectTouching ? "Touching the box" : "Centers in box";
            if ((pieceBoxMode == freePieceBox && boxSelectVisibility.selected != 0)) mode += " / Visible only";
            string progress = boxPreviewRemaining == 0 ? "" : " (updating)";
            string count = boxPreviewCount == 1 ? " matching piece" : " matching pieces";
            boxSelectOverlayText.text = mode + ": " + boxPreviewCount + count + progress;
        }
    }
    if (held) return;
    if (!inside || Math::abs(x - boxSelectStartX) < 4 || Math::abs(y - boxSelectStartY) < 4)
    {
        EndBoxSelect("Drag a box to select pieces.");
        return;
    }
    boxSelectScanIndex = 0;
    boxSelectScanning = true;
    boxSelectOverlayText.text = "Finding pieces in the box...";
}
