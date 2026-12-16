UI::Button@ trackTab, seamExtendTab, extendSnapTab, seamAnchorButton, seamDraw, seamSnap, seamRotate, seamApply, seamCancel;
UI::Button@ extendPreview, extendPlace, extendCancel, extendRemove, extendDraw, extendNext, extendSpacing;
const uint extensionLimit = 25;
const int extensionPatterns = 6;
UI::Text@ seamStatus, extendStatus;
UI::Dropdown@ extendCount, trackEnd;
int seamPage, extendPage, trackAnchor = -1, trackPreviewDrawing = -1;
int trackBankIndex = -1;
int trackPlanMode, trackHistory, trackBatchHistory, trackCountChoice, trackEndChoice, trackMapGeneration;
uint trackScanIndex;
uint trackFitIndex;
double trackFitDX, trackFitDY, trackFitDZ;
array<int> trackSelection, trackSources, trackScan, trackBatch, trackFitted;
array<MaterialPiece> trackBefore, trackAfter, trackBatchPoses;
array<TrackPart> trackPlanParts;
array<array<SeamVector>> trackLanes;
MaterialPiece trackAnchorBefore;
string trackAnchorCurve;
array<string> trackSourceCurves, trackBatchCurves;
string trackMapName;
bool trackCheckingPlacement, trackApplyingFit, trackAnchorPinned;

void BuildTrackTab()
{
    @trackTab = kit.AddButton("Snap and Extend Pieces");
    kit.NewRow();
}

void BuildSeamPage()
{
    @seamExtendTab = kit.AddButton("Extend Build");
    kit.NewRow();
    KitText("Snap Pieces", 18);
    KitText("Set an anchor to keep it fixed. Select the pieces to move, then preview the snap.");
    @seamAnchorButton = kit.AddButton("Set Anchor");
    @seamDraw = kit.AddButton("Draw selection box");
    kit.NewRow();
    @seamSnap = kit.AddButton("Preview Snap");
    @seamRotate = kit.AddButton("Rotate");
    seamRotate.SetTooltip("Turn one piece at its seam. Select it with an anchor to change endpoints.");
    kit.NewRow();
    @seamApply = kit.AddButton("Apply Snap");
    @seamCancel = kit.AddButton("Cancel Preview");
    kit.NewRow();
    @seamStatus = KitText("");
    seamDraw.visible = false;
    seamApply.visible = false;
    seamCancel.visible = false;
}

void BuildExtendPage()
{
    @extendSnapTab = kit.AddButton("Snap Pieces");
    kit.NewRow();
    KitText("Extend Build", 18);
    KitText("Select the pieces to reuse. Preview up to three layouts. Keep the gaps between pieces or snap the preview.");
    @extendDraw = kit.AddButton("Draw selection box");
    kit.NewRow();
    @extendSkipRoom = kit.AddCheckBox("Skip room surfaces");
    kit.NewRow();
    @extendCount = kit.AddDropdown(200);
    for (int i = 1; i <= int(extensionLimit); i++) extendCount.AddOption(i + (i == 1 ? " piece" : " pieces"));
    kit.NewRow();
    @trackEnd = kit.AddDropdown(220);
    trackEnd.AddOption("Use open ends");
    trackEnd.AddOption("First end");
    trackEnd.AddOption("Second end");
    trackEnd.AddOption("Third end");
    trackEnd.AddOption("Fourth end");
    kit.NewRow();
    @extendPreview = kit.AddButton("Preview Extension");
    @extendNext = kit.AddButton("Next Preview");
    kit.NewRow();
    @extendSpacing = kit.AddButton("Snap Preview");
    extendSpacing.SetTooltip("Close the gaps in this preview, or restore the spacing from your selection.");
    kit.NewRow();
    @extendPlace = kit.AddButton("Place Pieces");
    kit.NewRow();
    @extendCancel = kit.AddButton("Cancel Extension Preview");
    kit.NewRow();
    @extendRemove = kit.AddButton("Remove Only What Was Added");
    extendRemove.SetTooltip("Removes the most recent extension from this map.");
    kit.NewRow();
    @extendStatus = KitText("");
    extendPlace.visible = false;
    extendNext.visible = false;
    extendSpacing.visible = false;
    extendCancel.visible = false;
    extendRemove.visible = false;
}

MaterialPiece StagedTrackPose(uint index)
{
    MaterialPiece pose = trackAfter[index];
    pose.x += trackFitDX;
    pose.y += trackFitDY;
    pose.z += trackFitDZ;
    return pose;
}

void ClearTrackPlan()
{
    indexingMode = 0;
    rotationBlocked = false;
    extensionGenerating = false;
    extensionCheckingSpacing = false;
    checkingPlannedTrack = false;
    ClearTrackCopy();
    ClearExtensionPlacement();
    if (trackApplyingFit && trackMapGeneration == Host::MapNumber() && CanChangeMaterials(Editor::IsOpen() && !Editor::IsTesting()))
    {
        array<int> discard;
        for (uint i = 0; i < trackFitted.length(); i++)
            if (trackFitted[i] >= 0 && (SameTrackPose(trackFitted[i], StagedTrackPose(i)) ||
                                        SameTrackPose(trackFitted[i], trackAfter[i]))) discard.insertLast(trackFitted[i]);
        if (!discard.isEmpty()) DeleteMaterialPieces(discard);
    }
    trackApplyingFit = false;
    trackFitted.resize(0);
    if (trackPreviewDrawing >= 0) Draw::Remove(trackPreviewDrawing);
    trackPreviewDrawing = -1;
    trackPlanMode = 0;
    trackBankIndex = -1;
    trackCheckingPlacement = false;
    trackScan.resize(0);
    trackLanes.resize(0);
    seamApply.visible = false;
    seamCancel.visible = false;
    extendPlace.visible = false;
    extendNext.visible = false;
    extendSpacing.visible = false;
    extendCancel.visible = false;
}

void ResetTrackTools()
{
    ClearTrackPlan();
    trackAnchor = -1;
    trackAnchorPinned = false;
    seamDraw.visible = false;
    trackBatch.resize(0);
    extendRemove.visible = false;
    seamStatus.text = "";
    extendStatus.text = "";
    trackMapName = "";
}

void TrackToolMessage(const string &in message)
{
    if (currentPage == extendPage) extendStatus.text = message;
    else seamStatus.text = message;
}

bool SameTrackTransform(const MaterialPiece &in actual, const MaterialPiece &in expected)
{
    if ((SeamOrigin(actual) - SeamOrigin(expected)).Size() >= .08 ||
        SeamVector(actual.sx - expected.sx, actual.sy - expected.sy, actual.sz - expected.sz).Size() >= .001)
        return false;
    SeamFrame a = PieceSeamFrame(actual), b = PieceSeamFrame(expected);
    return a.forward.Dot(b.forward) > .999999 && a.up.Dot(b.up) > .999999;
}

bool SameTrackPose(int id, const MaterialPiece &in expected)
{
    MaterialPiece actual;
    actual.kind = Editor::PieceClass(id);
    if (actual.kind != expected.kind || !Editor::GetLocation(id, actual.x, actual.y, actual.z) ||
        !Editor::GetRotation(id, actual.pitch, actual.yaw, actual.roll) ||
        !Editor::GetScale(id, actual.sx, actual.sy, actual.sz)) return false;
    return SameTrackTransform(actual, expected);
}

bool TrackPlanStillCurrent()
{
    if (Host::MapNumber() != trackMapGeneration || Editor::MapName() != trackMapName ||
        trackHistory != Editor::HistoryMoves() ||
        !SamePieceSelection(trackSelection, Editor::Selection())) return false;
    if (trackPlanMode == 4 &&
        (trackCountChoice != extendCount.selected || trackEndChoice != trackEnd.selected)) return false;
    if (trackPlanMode < 4 && (!SameTrackPose(trackAnchor, trackAnchorBefore) ||
        (trackAnchorCurve != "" && Editor::CurveData(trackAnchor) != trackAnchorCurve))) return false;
    for (uint i = 0; i < trackSources.length(); i++)
        if (!SameTrackPose(trackSources[i], trackBefore[i]) ||
            (i < trackSourceCurves.length() && trackSourceCurves[i] != "" &&
             Editor::CurveData(trackSources[i]) != trackSourceCurves[i])) return false;
    return true;
}

void PrepareTrackPlan(int mode)
{
    ClearTrackPlan();
    trackPlanMode = mode;
    trackSelection = Editor::Selection();
    trackMapName = Editor::MapName();
    trackMapGeneration = Host::MapNumber();
    trackHistory = Editor::HistoryMoves();
    trackSources.resize(0);
    trackSourceCurves.resize(0);
    trackAnchorCurve = "";
    trackBefore.resize(0);
    trackAfter.resize(0);
    trackPlanParts.resize(0);
}

bool ReadLooseTrackSelection(const array<int> &in targets)
{
    for (uint i = 0; i < targets.length(); i++)
    {
        array<int> one = {targets[i]};
        Editor::Select(one);
        if (!SamePieceSelection(one, Editor::Selection()))
        {
            Editor::Select(trackSelection);
            TrackToolMessage("Choose loose pieces. Use Deconstruct Prefab to edit individual pieces in a group.");
            return false;
        }
    }
    Editor::Select(trackSelection);
    return true;
}

void ExtensionObjectOutline(const MaterialPiece &in pose, array<SeamVector> &out lines)
{
    TrackObstacle bounds;
    if (!ReadTrackObstacle(pose.kind, pose, bounds)) return;
    array<SeamVector> points;
    for (uint i = 0; i < 8; i++)
    {
        SeamVector local((i & 1) == 0 ? -bounds.half.x : bounds.half.x,
                         (i & 2) == 0 ? -bounds.half.y : bounds.half.y,
                         (i & 4) == 0 ? -bounds.half.z : bounds.half.z);
        points.insertLast(bounds.center + bounds.frame.Rotate(local));
    }
    for (uint corner = 0; corner < 8; corner++)
        for (uint axis = 1; axis <= 4; axis *= 2)
            if ((corner & axis) == 0)
            {
                lines.insertLast(points[corner]);
                lines.insertLast(points[corner | axis]);
            }
    for (uint corner = 0; corner < 4; corner++)
    {
        lines.insertLast(points[corner]);
        lines.insertLast(points[7 - corner]);
    }
}

void AddTrackPlanPiece(const MaterialPiece &in pose, const TrackPart &in part)
{
    trackAfter.insertLast(pose);
    trackPlanParts.insertLast(part);
    array<SeamVector> lanes;
    if (part.EndCount() == 0 && part.extensionSource >= 0) ExtensionObjectOutline(pose, lanes);
    else TrackCorridor(pose, part, lanes);
    trackLanes.insertLast(lanes);
}

void DrawTrackPlan(bool blocked = false)
{
    array<double> lines;
    for (uint i = 0; i < trackLanes.length(); i++)
    {
        for (uint j = 1; j < trackLanes[i].length(); j += 2)
        {
            SeamVector a = trackLanes[i][j - 1], b = trackLanes[i][j];
            lines.insertLast(a.x);
            lines.insertLast(a.y);
            lines.insertLast(a.z);
            lines.insertLast(b.x);
            lines.insertLast(b.y);
            lines.insertLast(b.z);
        }
    }
    trackPreviewDrawing = Draw::Segments(lines, 5, blocked ? 1.f : .47f, blocked ? .22f : .91f, .27f, false, .8f);
}

void StartTrackClearanceCheck(bool placing)
{
    trackCheckingPlacement = placing;
    trackScan = Editor::Pieces();
    trackScanIndex = 0;
    clearanceReady = false;
    trackClearancePieceCount = trackScan.length();
    seamApply.visible = false;
    extendPlace.visible = false;
    extendNext.visible = false;
    extendSpacing.visible = false;
    seamCancel.visible = trackPlanMode < 4;
    extendCancel.visible = trackPlanMode == 4;
    TrackToolMessage("Checking the riding surface...");
}

bool TrackPartsMeet(const MaterialPiece &in a, const TrackPart &in aa,
                    const MaterialPiece &in b, const TrackPart &in bb)
{
    for (int i = 0; i < aa.EndCount(); i++)
        for (int j = 0; j < bb.EndCount(); j++)
            if (TrackJointsClose(a, aa.End(i), b, bb.End(j))) return true;
    return false;
}

int OtherTrackEnd(const TrackPart &in part, int joined)
{
    if (part.EndCount() < 2) return -1;
    if ((part.arcSweep == 360 || part.profile == 7) && part.EndCount() == 4)
        return joined == 0 || joined == 2 ? joined + 1 : joined - 1;
    return joined == 0 ? 1 : 0;
}

class SnapBranch
{
    MaterialPiece pose;
    TrackPart part;
    array<bool> occupied;
    array<SeamVector> points;
    array<SeamFrame> frames;

    void Occupy(int port)
    {
        occupied[port] = true;
        if (part.profile == 7 && (port == 1 || port == 3)) occupied[1] = occupied[3] = true;
    }

    SnapBranch(const MaterialPiece &in pose, const TrackPart &in part)
    {
        this.pose = pose;
        this.part = part;
        occupied.resize(part.EndCount());
        for (int j = 0; j < part.EndCount(); j++)
        {
            TrackJoint end = part.End(j);
            points.insertLast(WorldSeamPoint(pose, end));
            frames.insertLast(WorldSeamFrame(pose, end));
        }
    }
}

// Collect outside ports once per request, in short slices, before picking a side.
class JoinedTrackPort
{
    int id, entry, port;
    MaterialPiece pose;
    TrackPart part;
    TrackJoint joint;
}

class TrackRotation
{
    JoinedTrackPort@ anchor;
    MaterialPiece pose;
    int entry, port;
}

array<JoinedTrackPort@> rotationConnections;
array<TrackRotation@> rotationOptions;
MaterialPiece rotationSource, previousRotation;
TrackPart rotationPart;
bool wasPreviewingRotation, rotationBlocked;
int rotationCursor, rotationRemaining, rotationPreviewIndex = -1;
int rotationMoving, rotationAnchor;

TrackJoint RotationRidingJoint(const MaterialPiece &in pose, const TrackPart &in part, const TrackJoint &in edge)
{
    TrackJoint face = edge;
    // A flipped solid bevel rides on the opposite face. The catalog edge
    // describes the original top, so use the other face for the flipped seam.
    bool deck = part.kind.findFirst("Bevel") >= 0 || part.kind.findFirst("BP_Ramp_") == 0 ||
                part.kind.findFirst("BP_Track_") == 0;
    if (part.profile == 0 && deck && WorldSeamFrame(pose, edge).up.z < -.15)
        face.edge = edge.edge - edge.outward.Cross(edge.across).Unit() * edge.height;
    return face;
}

bool RotationJointsMeet(const MaterialPiece &in anchor, const TrackPart &in fixedPart, const TrackJoint &in target,
                        const MaterialPiece &in pose, const TrackPart &in part, const TrackJoint &in entry)
{
    if (TrackJointsClose(anchor, target, pose, entry)) return true;
    return TrackJointsClose(anchor, RotationRidingJoint(anchor, fixedPart, target),
                            pose, RotationRidingJoint(pose, part, entry));
}

void RecordRotationConnections(int id, const MaterialPiece &in pose, const TrackPart &in part)
{
    for (int i = 0; i < part.EndCount(); i++)
    {
        TrackJoint fixed = part.End(i);
        for (int j = 0; j < rotationPart.EndCount(); j++)
        {
            if (!RotationJointsMeet(pose, part, fixed, rotationSource, rotationPart, rotationPart.End(j))) continue;
            JoinedTrackPort@ connection = JoinedTrackPort();
            connection.id = id;
            connection.entry = j;
            connection.port = i;
            connection.pose = pose;
            connection.part = part;
            connection.joint = fixed;
            rotationConnections.insertLast(connection);
        }
    }
}

bool KeepsOtherConnections(int anchor, const MaterialPiece &in candidate)
{
    for (uint i = 0; i < rotationConnections.length(); i++)
    {
        JoinedTrackPort@ connection = rotationConnections[i];
        if (connection.id == anchor) continue;
        bool connected = false;
        for (int j = 0; j < rotationPart.EndCount(); j++)
            if (RotationJointsMeet(connection.pose, connection.part, connection.joint, candidate, rotationPart, rotationPart.End(j)))
            {
                connected = true;
                break;
            }
        if (!connected) return false;
    }
    return true;
}

bool KnownRotation(const MaterialPiece &in pose)
{
    if (SameTrackTransform(rotationSource, pose)) return true;
    for (uint i = 0; i < rotationOptions.length(); i++)
        if (SameTrackTransform(rotationOptions[i].pose, pose)) return true;
    return false;
}

void AddRotationOption(JoinedTrackPort@ connection, int port, int entry, bool roll)
{
    TrackJoint target = RotationRidingJoint(connection.pose, connection.part, connection.part.End(port));
    TrackJoint edge = rotationPart.End(entry);
    if (roll && WorldSeamFrame(rotationSource, edge).up.Dot(WorldSeamFrame(connection.pose, target).up) >= 0)
        target.across = target.across * -1;
    MaterialPiece pose;
    if (rotationPart.curveSource >= 0 || roll)
    {
        double before = Math::abs(JointWidth(connection.pose, connection.joint) -
                                  JointWidth(rotationSource, rotationPart.End(connection.entry)));
        if (Math::abs(JointWidth(connection.pose, target) - JointWidth(rotationSource, edge)) > before + .05) return;
    }
    if (!FitTrackJoint(connection.pose, target, rotationSource, edge, rotationPart.curveSource < 0 && !roll, pose)) return;
    TrackJoint riding = RotationRidingJoint(pose, rotationPart, edge);
    SeamVector correction = WorldSeamPoint(pose, edge) - WorldSeamPoint(pose, riding);
    pose.x += correction.x;
    pose.y += correction.y;
    pose.z += correction.z;
    if (KnownRotation(pose) || !KeepsOtherConnections(connection.id, pose)) return;
    TrackRotation@ option = TrackRotation();
    @option.anchor = connection;
    option.pose = pose;
    option.port = port;
    option.entry = entry;
    rotationOptions.insertLast(option);
}

void FindRotationOptions()
{
    array<int> anchors;
    for (uint i = 0; i < rotationConnections.length(); i++)
    {
        JoinedTrackPort@ connection = rotationConnections[i];
        if (rotationAnchor < 0)
        {
            AddRotationOption(connection, connection.port, connection.entry, true);
            for (int entry = 0; entry < rotationPart.EndCount(); entry++)
                if (entry != connection.entry) AddRotationOption(connection, connection.port, entry, false);
            continue;
        }
        if (connection.id != rotationAnchor || anchors.find(connection.id) >= 0) continue;
        anchors.insertLast(connection.id);
        for (int a = 1; a <= connection.part.EndCount(); a++)
        {
            int port = (connection.port + a) % connection.part.EndCount();
            TrackJoint target = connection.part.End(port);
            if (port != connection.port && OutsideJoin(WorldSeamPoint(connection.pose, target),
                                        WorldSeamFrame(connection.pose, target).forward, connection.id)) continue;
            for (int b = 0; b < rotationPart.EndCount(); b++)
            {
                int entry = (connection.entry + b) % rotationPart.EndCount();
                if (port != connection.port || entry != connection.entry)
                    AddRotationOption(connection, port, entry, false);
            }
        }
    }
    rotationCursor = 0;
    rotationRemaining = int(rotationOptions.length());
    if (wasPreviewingRotation)
        for (uint i = 0; i < rotationOptions.length(); i++)
            if (SameTrackTransform(previousRotation, rotationOptions[i].pose))
            {
                rotationCursor = int(i) + 1;
                break;
            }
}

bool PreviewRotatedSeam()
{
    if (rotationRemaining <= 0) return false;
    rotationRemaining--;
    rotationPreviewIndex = rotationCursor++ % int(rotationOptions.length());
    TrackRotation@ option = rotationOptions[rotationPreviewIndex];
    PrepareTrackPlan(2);
    trackAnchor = option.anchor.id;
    trackAnchorPinned = false;
    trackAnchorBefore = option.anchor.pose;
    trackAnchorCurve = option.anchor.part.curveData;
    trackSources.insertLast(rotationMoving);
    trackSourceCurves.insertLast(rotationPart.curveData);
    trackBefore.insertLast(rotationSource);
    AddTrackPlanPiece(option.pose, rotationPart);
    StartTrackClearanceCheck(false);
    return true;
}

int indexingMode;
array<SeamVector> outsidePoints, outsideDirections, outsideCourseStarts;
array<int> outsideOwners;
void IndexOutsideJoins(int mode)
{
    wasPreviewingRotation = mode == 2 && trackPlanMode == 2 && (seamApply.visible || rotationBlocked) &&
                          trackAfter.length() == 1 && SamePieceSelection(trackSelection, Editor::Selection());
    if (wasPreviewingRotation) previousRotation = trackAfter[0];
    int previousAnchor = wasPreviewingRotation ? rotationAnchor : -1;
    rotationPreviewIndex = -1;
    rotationOptions.resize(0);
    PrepareTrackPlan(mode);
    rotationConnections.resize(0);
    if (mode == 2)
    {
        rotationMoving = rotationAnchor = -1;
        if (trackSelection.length() >= 1 && trackSelection.length() <= 2) rotationMoving = trackSelection[0];
        if (trackSelection.length() == 2)
        {
            MaterialPiece a, b;
            TrackPart first, second;
            if (ReadTrackPart(trackSelection[0], a, first) && ReadTrackPart(trackSelection[1], b, second))
            {
                int chosenAnchor = trackAnchorPinned ? trackAnchor : previousAnchor;
                bool keepFirst = trackSelection.find(chosenAnchor) >= 0 ?
                                 chosenAnchor == trackSelection[0] : first.EndCount() >= second.EndCount();
                rotationAnchor = trackSelection[keepFirst ? 0 : 1];
                rotationMoving = trackSelection[keepFirst ? 1 : 0];
            }
            else rotationMoving = -1;
        }
        if (rotationMoving < 0 || !ReadTrackPart(rotationMoving, rotationSource, rotationPart) || rotationPart.EndCount() == 0)
        {
            ClearTrackPlan();
            TrackToolMessage("Select a joined piece, or select it with its anchor to change endpoints.");
            return;
        }
    }
    indexingMode = mode;
    outsidePoints.resize(0);
    outsideDirections.resize(0);
    outsideCourseStarts.resize(0);
    outsideOwners.resize(0);
    trackScan = Editor::Pieces();
    trackScanIndex = 0;
    seamCancel.visible = mode != 4;
    extendCancel.visible = mode == 4;
    TrackToolMessage("Checking open ends...");
}

void UpdateOutsideJoins()
{
    if (Host::MapNumber() != trackMapGeneration || Editor::MapName() != trackMapName ||
        Editor::HistoryMoves() != trackHistory || !SamePieceSelection(trackSelection, Editor::Selection()) ||
        seamCancel.Clicked() || extendCancel.Clicked())
    {
        ClearTrackPlan();
        TrackToolMessage("Preview canceled.");
        return;
    }
    double until = Host::Time() + .004;
    while (trackScanIndex < trackScan.length() && Host::Time() < until)
    {
        int id = trackScan[trackScanIndex++];
        if ((trackSelection.find(id) >= 0 && !(indexingMode == 2 && id == rotationAnchor)) || (indexingMode == 1 && trackAnchorPinned && id == trackAnchor)) continue;
        MaterialPiece pose;
        if (indexingMode == 4 && Editor::PieceClass(id).findFirst("PlayerStart") >= 0 && ReadPiecePose(id, pose))
            outsideCourseStarts.insertLast(SeamOrigin(pose));
        TrackPart part;
        if (!ReadTrackPart(id, pose, part)) continue;
        if (indexingMode == 2) RecordRotationConnections(id, pose, part);
        for (int j = 0; j < part.EndCount(); j++)
        {
            TrackJoint end = part.End(j);
            outsidePoints.insertLast(WorldSeamPoint(pose, end));
            outsideDirections.insertLast(WorldSeamFrame(pose, end).forward);
            outsideOwners.insertLast(id);
        }
    }
    if (trackScanIndex < trackScan.length()) return;
    if (indexingMode == 1) PreviewSeamPlacement(1);
    else if (indexingMode == 2)
    {
        FindRotationOptions();
        if (PreviewRotatedSeam()) return;
        ClearTrackPlan();
        TrackToolMessage(rotationConnections.isEmpty() ? "Snap this piece to a neighbor before rotating its connection." :
                         "No other connection keeps the neighboring pieces joined.");
    }
    else PreviewTrackExtension();
}

bool OutsideJoin(const SeamVector &in point, const SeamVector &in direction, int skip = -1)
{
    for (uint i = 0; i < outsidePoints.length(); i++)
        if (outsideOwners[i] != skip && Math::abs(outsidePoints[i].x - point.x) < 5 && (outsidePoints[i] - point).Size() < 5 &&
            outsideDirections[i].Dot(direction) < -.99) return true;
    return false;
}

void MarkJoinedEnds(SnapBranch@ branch)
{
    for (uint i = 0; i < branch.points.length(); i++)
        if (OutsideJoin(branch.points[i], branch.frames[i].forward)) branch.Occupy(i);
}

array<TrackObstacle> plannedTrackBounds;
uint plannedTrackFirst, plannedTrackSecond;
bool checkingPlannedTrack;

bool PlannedPiecesOverlap(uint i, uint j)
{
    TrackObstacle a = plannedTrackBounds[i], b = plannedTrackBounds[j];
    bool firstCurve = trackPlanParts[i].curveSource >= 0;
    bool secondCurve = trackPlanParts[j].curveSource >= 0;
    if (!firstCurve && !secondCurve && (a.center - b.center).Size() > a.radius + b.radius + 50) return false;
    if (TrackPartsMeet(trackAfter[i], trackPlanParts[i], trackAfter[j], trackPlanParts[j])) return false;
    if ((SeamOrigin(trackAfter[i]) - SeamOrigin(trackAfter[j])).Size() < 5) return true;
    bool firstBlocked = firstCurve ? TubeBlocksRoute(trackAfter[i], trackPlanParts[i], trackLanes[j]) :
                                    TrackCorridorBlocked(trackLanes[j], a);
    if (firstBlocked) return true;
    return secondCurve ? TubeBlocksRoute(trackAfter[j], trackPlanParts[j], trackLanes[i]) :
                         TrackCorridorBlocked(trackLanes[i], b);
}

void UpdatePlannedTrackClearance()
{
    double until = Host::Time() + .003;
    while (plannedTrackFirst < trackAfter.length() && Host::Time() < until)
    {
        uint i = plannedTrackFirst;
        bool blocked = false;
        if (plannedTrackBounds.length() == i)
        {
            TrackObstacle bound;
            blocked = trackPlanParts[i].curveSource < 0 && !ReadTrackObstacle(trackAfter[i].kind, trackAfter[i], bound);
            plannedTrackBounds.insertLast(bound);
        }
        if (!blocked && plannedTrackSecond < i)
            blocked = PlannedPiecesOverlap(i, plannedTrackSecond++);
        if (blocked)
        {
            checkingPlannedTrack = false;
            if (RetryTrackPreview()) return;
            ClearTrackPlan();
            TrackToolMessage("The proposed pieces overlap. Try fewer pieces or another end.");
            return;
        }
        if (plannedTrackSecond == i)
        {
            plannedTrackFirst++;
            plannedTrackSecond = 0;
        }
    }
    if (plannedTrackFirst < trackAfter.length()) return;
    checkingPlannedTrack = false;
    if (trackCheckingPlacement)
    {
        CommitTrackPlan();
        return;
    }
    if (trackPlanMode == 4)
    {
        if (extensionCheckingSpacing)
        {
            extensionCheckingSpacing = false;
            extensionPreviews[extensionPreviewIndex].spaced = extensionKeepSpacing;
            ShowExtensionPreview();
            return;
        }
        if (!RememberExtensionPreview()) RejectExtensionPreview();
        return;
    }
    DrawTrackPlan();
    seamApply.visible = true;
    if (trackPlanMode == 2)
    {
        seamApply.label = "Apply Rotation";
        TrackRotation@ option = rotationOptions[rotationPreviewIndex];
        bool onlyOne = wasPreviewingRotation && SameTrackTransform(previousRotation, option.pose);
        bool staysInPlace = (SeamOrigin(rotationSource) - SeamOrigin(option.pose)).Size() < .1;
        TrackToolMessage(onlyOne && rotationOptions.length() == 1 ? "Only one alternate rotation. Apply it or cancel." :
                         "Piece edge " + (option.entry + 1) + " to neighbor edge " + (option.port + 1) +
                         (staysInPlace ? ". Swaps the connected edge in place." : ". Use Rotate for another position."));
        return;
    }
    seamApply.label = "Apply Snap";
    TrackToolMessage("Preview ready. Check the riding edges, then apply or cancel.");
}

void PreviewSeamPlacement(int mode)
{
    PrepareTrackPlan(mode);
    TrackPart anchorPart;
    int anchor = trackAnchorPinned ? trackAnchor : -1;
    if (!trackAnchorPinned && trackSelection.length() > 1)
    {
        int mostEnds = 0;
        for (uint i = 0; i < trackSelection.length(); i++)
        {
            MaterialPiece candidate;
            TrackPart part;
            if (!ReadTrackPart(trackSelection[i], candidate, part)) continue;
            if (part.kind == "BP_Spline_C" && part.EndCount() > 0) { anchor = trackSelection[i]; break; }
            if (part.EndCount() <= mostEnds) continue;
            anchor = trackSelection[i];
            mostEnds = part.EndCount();
        }
    }
    if (anchor < 0 || !ReadTrackPart(anchor, trackAnchorBefore, anchorPart) || anchorPart.EndCount() == 0)
    {
        TrackToolMessage("Select two or more supported pieces, or set an anchor and select one piece to move.");
        ClearTrackPlan();
        return;
    }
    trackAnchorCurve = anchorPart.curveData;
    array<int> remaining = trackSelection;
    trackAnchor = anchor;
    int anchorIndex = remaining.find(anchor);
    if (anchorIndex >= 0) remaining.removeAt(anchorIndex);
    for (int i = int(remaining.length()) - 1; i >= 0; i--)
    {
        string kind = Editor::PieceClass(remaining[i]);
        if (kind == "MP_PlayerStart_C" || kind == "BP_Checkpoint_C" || kind == "MP_ActualCheckpoint_Disc_C")
            remaining.removeAt(i);
    }
    if (remaining.isEmpty() || remaining.length() > 8)
    {
        TrackToolMessage("Select one to eight loose pieces to move.");
        ClearTrackPlan();
        return;
    }
    if (!ReadLooseTrackSelection(remaining))
    {
        ClearTrackPlan();
        return;
    }
    array<MaterialPiece> candidates;
    array<TrackPart> parts;
    for (uint i = 0; i < remaining.length(); i++)
    {
        MaterialPiece pose;
        TrackPart part;
        if (!ReadTrackPart(remaining[i], pose, part) || part.EndCount() == 0)
        {
            TrackToolMessage("Select ramps, tracks, or pipes with measured riding edges.");
            ClearTrackPlan();
            return;
        }
        candidates.insertLast(pose);
        parts.insertLast(part);
    }
    int bankCandidate = -1;
    double nearestBank = 550;
    MaterialPiece bank;
    for (uint i = 0; i < candidates.length(); i++)
    {
        MaterialPiece fitted;
        if (!FitCurveBank(trackAnchorBefore, candidates[i], fitted)) continue;
        double distance = (SeamOrigin(fitted) - SeamOrigin(candidates[i])).Size();
        if (distance >= nearestBank) continue;
        nearestBank = distance;
        bankCandidate = i;
        bank = fitted;
    }
    if (bankCandidate >= 0)
    {
        uint index = uint(bankCandidate);
        trackBankIndex = int(trackAfter.length());
        trackSources.insertLast(remaining[index]);
        trackSourceCurves.insertLast(parts[index].curveData);
        trackBefore.insertLast(candidates[index]);
        AddTrackPlanPiece(bank, parts[index]);
        remaining.removeAt(index);
        candidates.removeAt(index);
        parts.removeAt(index);
        if (remaining.isEmpty())
        {
            trackPlanMode = 3;
            StartTrackClearanceCheck(false);
            return;
        }
    }
    array<SnapBranch@> roots = {SnapBranch(trackAnchorBefore, anchorPart)};
    MarkJoinedEnds(roots[0]);
    array<SnapBranch@> sources;
    for (uint i = 0; i < candidates.length(); i++) sources.insertLast(SnapBranch(candidates[i], parts[i]));
    while (!remaining.isEmpty())
    {
        bool hasThroughPiece = false;
        for (uint i = 0; i < parts.length(); i++)
            if (!parts[i].terminal) hasThroughPiece = true;
        MaterialPiece after;
        double best = 1e30;
        uint nearest = 0, rootIndex = 0;
        int bestExit = 0, entry = 0;
        for (uint r = 0; r < roots.length(); r++)
            for (int a = 0; a < roots[r].part.EndCount(); a++)
                if (!roots[r].occupied[a])
                {
                    SeamFrame left = roots[r].frames[a];
                    for (uint i = 0; i < sources.length(); i++)
                        for (int b = 0; b < sources[i].part.EndCount(); b++)
                        {
                            if (hasThroughPiece && sources[i].part.terminal) break;
                            SeamFrame right = sources[i].frames[b];
                            double score = (roots[r].points[a] - sources[i].points[b]).Size() +
                                           150 * (1 + left.forward.Dot(right.forward)) + 150 * (1 - left.up.Dot(right.up));
                            MaterialPiece fitted;
                            if (!FitTrackJoint(roots[r].pose, roots[r].part.End(a), candidates[i], parts[i].End(b), parts[i].curveSource < 0, fitted)) continue;
                            double upright = PieceSeamFrame(fitted).up.Dot(PieceSeamFrame(trackAnchorBefore).up);
                            score += 220 * (1 - upright);
                            if (score >= best) continue;
                            after = fitted;
                            best = score;
                            rootIndex = r;
                            nearest = i;
                            bestExit = a;
                            entry = b;
                        }
                }
        SnapBranch@ root = roots[rootIndex];
        if (best >= 1e30)
        {
            ClearTrackPlan();
            TrackToolMessage("No open end fits the remaining pieces. Check the anchor and scales.");
            return;
        }
        trackSources.insertLast(remaining[nearest]);
        trackSourceCurves.insertLast(parts[nearest].curveData);
        trackBefore.insertLast(candidates[nearest]);
        AddTrackPlanPiece(after, parts[nearest]);
        root.Occupy(bestExit);
        SnapBranch@ attached = SnapBranch(after, parts[nearest]);
        MarkJoinedEnds(attached);
        attached.Occupy(entry);
        for (uint r = 0; r < roots.length(); r++)
            for (uint a = 0; a < roots[r].points.length(); a++)
                for (uint b = 0; b < attached.points.length(); b++)
                    if ((roots[r].points[a] - attached.points[b]).Size() < 5 &&
                        roots[r].frames[a].forward.Dot(attached.frames[b].forward) < -.99)
                    {
                        roots[r].Occupy(a);
                        attached.Occupy(b);
                    }
        roots.insertLast(attached);
        remaining.removeAt(nearest);
        candidates.removeAt(nearest);
        parts.removeAt(nearest);
        sources.removeAt(nearest);
    }
    StartTrackClearanceCheck(false);
}

class ExtensionStyle
{
    TrackPart part;
    MaterialPiece pose;
    int entry, exit;
    bool reversed;

    ExtensionStyle(const TrackPart &in part, const MaterialPiece &in pose, int entry, int exit, bool reversed = false)
    {
        this.part = part;
        this.pose = pose;
        this.entry = entry;
        this.exit = exit;
        this.reversed = reversed;
    }
}

class ExtensionArm
{
    MaterialPiece tail, spacedTail;
    TrackPart part;
    int exit, steps, source;
    double score;
    array<double> gaps;
    SeamVector spacing, gapForward, lastSpan;
}

class ExtensionPreview
{
    array<MaterialPiece> poses, snapped;
    array<TrackPart> parts;
    int ends;
    uint sources;
    bool spaced;
}

class ExtensionGapJoin
{
    uint from, to;
    double gap;
}
array<ExtensionGapJoin> extensionGapJoins;

array<ExtensionArm@> extensionEnds, extensionArms;
array<ExtensionStyle@> extensionStyles;
array<int> extensionUsedSources;
array<TrackPart> extensionPatternParts;
bool extensionAuthored;
uint extensionExcluded;

uint extensionSeed, extensionRandom;
array<int> extensionArmIndices;
array<MaterialPiece> extensionSnapped, extensionSpaced;
double extensionGap;
bool extensionPlanarGap;
bool extensionKeepSpacing, extensionCheckingSpacing;
int extensionBlockedEnd;
array<ExtensionPreview@> extensionPreviews;
int extensionAttempt, extensionAttemptLimit, extensionPreviewIndex, extensionEndCount, extensionStep;
bool extensionGenerating, extensionPlacing;
array<int> extensionPlaced;
uint extensionPlaceIndex, trackClearancePieceCount;

bool ExtensionPortOccupied(uint source, int port, const array<TrackPart> &in parts)
{
    MaterialPiece pose = trackBefore[source];
    TrackJoint joint = parts[source].End(port);
    if (OutsideJoin(WorldSeamPoint(pose, joint), WorldSeamFrame(pose, joint).forward)) return true;
    for (uint i = 0; i < parts.length(); i++)
    {
        if (i == source) continue;
        for (int j = 0; j < parts[i].EndCount(); j++)
            if (TrackJointsClose(pose, joint, trackBefore[i], parts[i].End(j))) return true;
    }
    return false;
}

// Match facing riding edges by their nearest forward neighbor. Mutual matches
// keep the other end of an open run from being mistaken for an interior gap.
double MeasureExtensionGap(const array<TrackPart> &in parts, array<array<bool>> &out inside)
{
    array<SeamVector> points, headings, planarDirections;
    array<double> widths;
    array<uint> owners;
    array<int> ports;
    inside.resize(parts.length());
    extensionPlanarGap = false;
    extensionGapJoins.resize(0);
    for (uint i = 0; i < parts.length(); i++)
    {
        inside[i].resize(parts[i].EndCount());
        for (int j = 0; j < parts[i].EndCount(); j++)
        {
            TrackJoint edge = parts[i].End(j);
            SeamVector edgePoint = WorldSeamPoint(trackBefore[i], edge);
            points.insertLast(edgePoint);
            headings.insertLast(WorldSeamFrame(trackBefore[i], edge).forward);
            SeamVector acrossRun;
            if (parts[i].EndCount() == 2)
            {
                acrossRun = edgePoint - WorldSeamPoint(trackBefore[i], parts[i].End(1 - j));
                acrossRun.z = 0;
            }
            planarDirections.insertLast(acrossRun.Unit());
            widths.insertLast(JointWidth(trackBefore[i], edge));
            owners.insertLast(i);
            ports.insertLast(j);
        }
    }
    array<int> nearest(points.length(), -1);
    array<double> distance(points.length(), 1e30);
    array<double> measured(points.length());
    array<bool> planar(points.length());
    for (uint i = 0; i < points.length(); i++)
        for (uint j = i + 1; j < points.length(); j++)
        {
            if (owners[i] == owners[j]) continue;
            SeamVector delta = points[j] - points[i];
            double width = widths[i] < widths[j] ? widths[i] : widths[j];
            double ahead = delta.Dot(headings[i]), back = (delta * -1).Dot(headings[j]);
            bool usePlanar = headings[i].Dot(headings[j]) > -.96 || ahead < -.1 || back < -.1 ||
                (delta - headings[i] * ahead).Size() > width * .18 ||
                (delta + headings[j] * back).Size() > width * .18;
            double gap = delta.Size();
            if (usePlanar)
            {
                // Independent ramps in a row often both point upward at their
                // ends. Measure their separation along the row of ramp mouths.
                SeamVector flat = delta;
                flat.z = 0;
                SeamVector a = planarDirections[i], b = planarDirections[j];
                ahead = flat.Dot(a);
                back = (flat * -1).Dot(b);
                if (a.Dot(b) > -.92 || ahead < 1 || back < 1 ||
                    (flat - a * ahead).Size() > width * .35 ||
                    (flat + b * back).Size() > width * .35 || Math::abs(delta.z) > width * 1.5) continue;
                gap = (ahead + back) * .5;
            }
            double rank = delta.Size();
            if (rank < distance[i]) { distance[i] = rank; nearest[i] = int(j); measured[i] = gap; planar[i] = usePlanar; }
            if (rank < distance[j]) { distance[j] = rank; nearest[j] = int(i); measured[j] = gap; planar[j] = usePlanar; }
        }

    array<double> gaps;
    uint planarCount = 0;
    for (uint i = 0; i < points.length(); i++)
    {
        int j = nearest[i];
        if (j <= int(i) || nearest[j] != int(i)) continue;
        ExtensionGapJoin join;
        join.from = owners[i];
        join.to = owners[j];
        join.gap = measured[i] < 1 ? 0 : measured[i];
        extensionGapJoins.insertLast(join);
        if (join.gap == 0) continue;
        inside[owners[i]][ports[i]] = true;
        inside[owners[j]][ports[j]] = true;
        gaps.insertLast(measured[i]);
        if (planar[i]) planarCount++;
    }
    extensionPlanarGap = planarCount > 0 && planarCount * 2 >= gaps.length();
    if (gaps.isEmpty()) return 0;
    gaps.sortAsc();
    uint middle = gaps.length() / 2;
    return gaps.length() % 2 == 1 ? gaps[middle] : (gaps[middle - 1] + gaps[middle]) * .5;
}

void CollectArmGaps(ExtensionArm@ arm)
{
    array<uint> visited = {uint(arm.source)};
    uint current = uint(arm.source);
    while (visited.length() < trackBefore.length())
    {
        int next = -1;
        double gap = 0;
        for (uint i = 0; i < extensionGapJoins.length(); i++)
        {
            ExtensionGapJoin join = extensionGapJoins[i];
            int other = join.from == current ? int(join.to) : join.to == current ? int(join.from) : -1;
            if (other < 0 || visited.find(uint(other)) >= 0) continue;
            // Multiple predecessors means this is a branch rather than a row.
            if (next >= 0) { next = -1; break; }
            next = other;
            gap = join.gap;
        }
        if (next < 0) break;
        arm.gaps.insertAt(0, gap);
        current = uint(next);
        visited.insertLast(current);
    }
}

double NextExtensionRandom()
{
    extensionRandom = extensionRandom * 1664525 + 1013904223;
    return double(extensionRandom >> 8) / 16777216.0;
}

void CollectExtensionStyles(const array<TrackPart> &in parts)
{
    extensionStyles.resize(0);
    for (uint i = 0; i < parts.length(); i++)
    {
        TrackPart part = parts[i];
        if (part.path == "") continue;
        for (int entry = 0; entry < part.EndCount(); entry++)
        {
            if (part.EndCount() == 1)
                extensionStyles.insertLast(ExtensionStyle(part, trackBefore[i], entry, -1));
            else if (part.arcSweep == 360 || part.profile == 7)
                extensionStyles.insertLast(ExtensionStyle(part, trackBefore[i], entry, OtherTrackEnd(part, entry)));
            else
                for (int exit = 0; exit < part.EndCount(); exit++)
                    if (exit != entry)
                    {
                        extensionStyles.insertLast(ExtensionStyle(part, trackBefore[i], entry, exit));
                        // Without the flipped orientation, a scoop can send
                        // the next copy directly back into the previous one.
                        if (part.End(entry).outward.Dot(part.End(exit).outward) > .8 ||
                            (extensionPlanarGap && part.kind.findFirst("BP_Ramp_") == 0))
                            extensionStyles.insertLast(ExtensionStyle(part, trackBefore[i], entry, exit, true));
                    }
        }
    }
}

bool FitExtensionStyle(ExtensionArm@ arm, ExtensionStyle@ style, MaterialPiece &out pose)
{
    TrackJoint target = arm.part.End(arm.exit), entry = style.part.End(style.entry);
    if (style.reversed) target.across = target.across * -1;
    if (style.part.curveSource >= 0 &&
        Math::abs(JointWidth(arm.tail, target) - JointWidth(style.pose, entry)) > .05) return false;
    return FitTrackJoint(arm.tail, target, style.pose, entry, style.part.curveSource < 0, pose) &&
           TrackJointsClose(arm.tail, target, pose, entry);
}

bool CanCopyExtensionPiece(int id)
{
    string kind = Editor::PieceClass(id);
    if (kind == "" || IsProtectedCoursePiece(kind)) return false;
    MaterialPiece pose;
    TrackPart part;
    if (ReadTrackPart(id, pose, part) && part.EndCount() > 0) return true;
    return BoxPieceSizeIndex(kind) >= 0 && ReadPiecePose(id, pose);
}

double ExtensionHalfSpan(const MaterialPiece &in pose, const SeamVector &in axis, SeamVector &out center)
{
    TrackObstacle bounds;
    center = SeamOrigin(pose);
    if (!ReadTrackObstacle(pose.kind, pose, bounds)) return 150;
    center = bounds.center;
    return Math::abs(axis.Dot(bounds.frame.forward)) * bounds.half.x +
           Math::abs(axis.Dot(bounds.frame.right)) * bounds.half.y +
           Math::abs(axis.Dot(bounds.frame.up)) * bounds.half.z;
}

// Pieces with no riding ports can still be part of an authored obstacle
// pattern. Carry their arrangement forward without inventing a snap edge.
void PlanAuthoredExtension()
{
    SeamVector axis(1, 0, 0);
    double longest = 0;
    for (uint i = 0; i < trackBefore.length(); i++)
        for (uint j = i + 1; j < trackBefore.length(); j++)
        {
            SeamVector span = SeamOrigin(trackBefore[j]) - SeamOrigin(trackBefore[i]);
            double size = span.Size();
            if (size <= longest) continue;
            longest = size;
            axis = span.Unit();
        }
    if (axis.Dot(PieceSeamFrame(trackBefore[0]).forward) < 0) axis = axis * -1;
    double closestStart = 1e30;
    for (uint i = 0; i < outsideCourseStarts.length(); i++)
    {
        SeamVector center = SeamOrigin(trackBefore[0]);
        SeamVector away = center - outsideCourseStarts[i];
        double distance = away.Size();
        if (distance >= closestStart) continue;
        closestStart = distance;
        if (axis.Dot(away) < 0) axis = axis * -1;
    }
    if (trackEndChoice == 1 || (trackEndChoice == 0 && extensionAttempt % 2 == 1)) axis = axis * -1;

    array<uint> order;
    array<double> projections;
    double low = 1e30, high = -1e30;
    for (uint i = 0; i < trackBefore.length(); i++)
    {
        SeamVector center;
        double half = ExtensionHalfSpan(trackBefore[i], axis, center);
        double projection = center.Dot(axis);
        if (projection - half < low) low = projection - half;
        if (projection + half > high) high = projection + half;
        uint at = 0;
        while (at < projections.length() && projections[at] <= projection) at++;
        order.insertAt(at, i);
        projections.insertAt(at, projection);
    }
    // For a shorter extension, sample the full arrangement and favor different
    // kinds. Keep the surviving pieces in their original course order.
    uint count = uint(trackCountChoice + 1);
    if (count < order.length())
    {
        array<uint> indices;
        array<string> kinds;
        for (uint i = 0; i < count; i++)
        {
            double target = count > 1 ? double(i) * (order.length() - 1) / (count - 1) : 0;
            double best = -1e30;
            uint pick = 0;
            for (uint j = 0; j < order.length(); j++)
            {
                if (indices.find(j) >= 0) continue;
                string kind = trackBefore[order[j]].kind;
                double score = -Math::abs(double(j) - target) + NextExtensionRandom() * 1.5;
                if (kinds.find(kind) < 0) score += 3;
                if (score <= best) continue;
                best = score;
                pick = j;
            }
            indices.insertLast(pick);
            kinds.insertLast(trackBefore[order[pick]].kind);
        }
        indices.sortAsc();
        array<uint> subset;
        for (uint i = 0; i < indices.length(); i++) subset.insertLast(order[indices[i]]);
        order = subset;
        low = 1e30;
        for (uint i = 0; i < order.length(); i++)
        {
            SeamVector center;
            double half = ExtensionHalfSpan(trackBefore[order[i]], axis, center);
            double edge = center.Dot(axis) - half;
            if (edge < low) low = edge;
        }
    }
    double gap = extensionGap > 0 ? extensionGap : 100;
    double stride = high - low + gap + (extensionAttempt / 2) * gap * .5;
    extensionEndCount = 1;
    extensionKeepSpacing = false;
    for (uint i = 0; i < count; i++)
    {
        uint source = order[i % order.length()];
        SeamVector translation = axis * (stride * (1 + i / order.length()));
        MaterialPiece pose = trackBefore[source];
        pose.x += translation.x;
        pose.y += translation.y;
        pose.z += translation.z;
        extensionSpaced.insertLast(pose);
        extensionSnapped.insertLast(pose);
        AddTrackPlanPiece(pose, extensionPatternParts[source]);
    }
    StartTrackClearanceCheck(false);
}

void StartExtensionAttempt()
{
    extensionStep = 0;
    extensionKeepSpacing = extensionGap > 0;
    extensionUsedSources.resize(0);
    extensionSnapped.resize(0);
    extensionSpaced.resize(0);
    extensionRandom = extensionSeed + uint(extensionAttempt) * 2654435761;
    extensionArms.resize(0);
    extensionArmIndices.resize(0);
    trackAfter.resize(0);
    trackPlanParts.resize(0);
    trackLanes.resize(0);
    if (extensionAuthored)
    {
        PlanAuthoredExtension();
        return;
    }
    int count = extendCount.selected + 1;
    int available = int(extensionEnds.length());
    int maxEnds = count < available ? count : available;
    int layout = extensionAttempt % 3;
    int start = 0;
    extensionEndCount = maxEnds;
    if (available > 1 && layout != 0)
    {
        start = (layout - 1 + extensionAttempt / 3) % available;
        extensionEndCount = 1;
    }
    else if (extensionAttempt >= extensionPatterns && available > 1)
        start = (extensionBlockedEnd + 1 + extensionAttempt / extensionPatterns) % available;
    for (int i = 0; i < extensionEndCount; i++)
    {
        int index = (start + i) % available;
        ExtensionArm@ arm = ExtensionArm();
        arm = extensionEnds[index];
        CollectArmGaps(arm);
        arm.gapForward = WorldSeamFrame(arm.tail, arm.part.End(arm.exit)).forward;
        if (extensionPlanarGap && arm.part.EndCount() == 2)
        {
            SeamVector chord = WorldSeamPoint(arm.tail, arm.part.End(arm.exit)) -
                               WorldSeamPoint(arm.tail, arm.part.End(1 - arm.exit));
            chord.z = 0;
            if (chord.Size() > 1) arm.gapForward = chord.Unit();
        }
        extensionArms.insertLast(arm);
        extensionArmIndices.insertLast(index);
    }
    extendPlace.visible = false;
    extendNext.visible = false;
    extendSpacing.visible = false;
    extendCancel.visible = true;
    extensionGenerating = true;
    TrackToolMessage("Planning an extension...");
}

void PreviewTrackExtension()
{
    PrepareTrackPlan(4);
    trackCountChoice = extendCount.selected;
    trackEndChoice = trackEnd.selected;
    extensionEnds.resize(0);
    extensionPreviews.resize(0);
    extensionPatternParts.resize(0);
    extensionAuthored = false;
    extensionExcluded = 0;
    extensionAttempt = 0;
    extensionBlockedEnd = 0;
    extensionSeed = uint(Host::Time() * 100000);
    extensionPreviewIndex = -1;
    if (trackSelection.isEmpty() || trackSelection.length() > extensionLimit)
    {
        ClearTrackPlan();
        TrackToolMessage("Select up to " + extensionLimit + " pieces along the route.");
        return;
    }

    array<TrackPart> pattern;
    SeamVector center;
    for (uint i = 0; i < trackSelection.length(); i++)
    {
        int id = trackSelection[i];
        MaterialPiece pose;
        TrackPart part;
        if (IsProtectedCoursePiece(Editor::PieceClass(id)))
        {
            extensionExcluded++;
            continue;
        }
        if (!ReadTrackPart(id, pose, part) || part.EndCount() == 0)
        {
            if (!CanCopyExtensionPiece(id) || !ReadPiecePose(id, pose))
            {
                ClearTrackPlan();
                TrackToolMessage("Cannot reuse " + InspectorAssetName(Editor::PieceClass(id)) + " in an extension. Change the selection and try again.");
                return;
            }
            part.kind = pose.kind;
            part.closed = true;
            extensionAuthored = true;
        }
        part.extensionSource = id;
        part.extensionFinish = Editor::GetMaterial(id);
        trackSources.insertLast(id);
        trackSourceCurves.insertLast(part.curveData);
        trackBefore.insertLast(pose);
        pattern.insertLast(part);
        center = center + SeamOrigin(pose);
    }
    if (pattern.isEmpty())
    {
        ClearTrackPlan();
        TrackToolMessage("Select pieces to extend. Start pads, checkpoints, and finishes stay in place.");
        return;
    }
    center = center * (1.0 / pattern.length());
    array<array<bool>> interiorGaps;
    extensionGap = MeasureExtensionGap(pattern, interiorGaps);
    extensionPatternParts = pattern;
    if (extensionAuthored)
    {
        extensionAttemptLimit = extensionPatterns;
        StartExtensionAttempt();
        return;
    }
    CollectExtensionStyles(pattern);
    extensionKeepSpacing = extensionGap > 0;

    for (uint i = 0; i < pattern.length(); i++)
        for (int j = 0; j < pattern[i].EndCount(); j++)
        {
            if (trackEndChoice != 0 && trackEndChoice != j + 1) continue;
            if (interiorGaps[i][j] || ExtensionPortOccupied(i, j, pattern)) continue;
            if (pattern[i].profile == 7 && (j == 1 || j == 3) && ExtensionPortOccupied(i, 4 - j, pattern)) continue;
            TrackJoint port = pattern[i].End(j);
            ExtensionArm@ arm = ExtensionArm();
            arm.tail = arm.spacedTail = trackBefore[i];
            arm.part = pattern[i];
            arm.exit = j;
            arm.source = int(i);
            SeamVector point = WorldSeamPoint(arm.tail, port);
            arm.score = (point - center).Dot(WorldSeamFrame(arm.tail, port).forward) + (j == 1 ? 1 : 0);
            arm.score -= Math::abs(WorldSeamFrame(arm.tail, port).forward.z) * 600;
            uint rank = 0;
            while (rank < extensionEnds.length() && extensionEnds[rank].score >= arm.score) rank++;
            extensionEnds.insertAt(rank, arm);
        }
    if (extensionEnds.isEmpty())
    {
        ClearTrackPlan();
        TrackToolMessage("No open riding ends on the selected route.");
        return;
    }
    int retries = int(extensionEnds.length());
    extensionAttemptLimit = extensionPatterns * (retries == 1 ? 1 : 2 + (retries < 4 ? retries : 4));
    StartExtensionAttempt();
}

void VaryStraightLength(ExtensionStyle@ style, double factor)
{
    if (style.part.curveSource >= 0 || style.part.EndCount() != 2 ||
        style.part.first.outward.Dot(style.part.second.outward) > -.999) return;
    SeamVector axis = style.part.End(style.entry).outward;
    if (Math::abs(axis.x) > .999) style.pose.sx *= factor;
    else if (Math::abs(axis.y) > .999) style.pose.sy *= factor;
    else if (Math::abs(axis.z) > .999) style.pose.sz *= factor;
}

MaterialPiece PlaceSpacedRamp(ExtensionArm@ arm, ExtensionStyle@ style, double gap)
{
    MaterialPiece pose = style.pose;
    TrackJoint entry = style.part.End(style.entry);
    SeamVector facing = WorldSeamFrame(pose, entry).forward * -1;
    if (style.exit >= 0)
        facing = WorldSeamPoint(pose, style.part.End(style.exit)) - WorldSeamPoint(pose, entry);
    if (facing.Dot(arm.gapForward) < 0) pose.yaw += 180;

    SeamVector delta = WorldSeamPoint(arm.spacedTail, arm.part.End(arm.exit)) +
                       arm.gapForward * gap - WorldSeamPoint(pose, entry);
    pose.x += delta.x;
    pose.y += delta.y;
    pose.z += delta.z;
    return pose;
}

bool GrowExtensionArm(ExtensionArm@ arm)
{
    bool last = extensionStep + extensionEndCount > trackCountChoice;
    SeamVector incoming = WorldSeamFrame(arm.tail, arm.part.End(arm.exit)).forward;
    double best = -1e9;
    double gap = arm.gaps.isEmpty() ? extensionGap : arm.gaps[arm.steps % arm.gaps.length()];
    SeamVector spacing = arm.spacing + (extensionPlanarGap ? arm.gapForward : incoming) * gap;
    MaterialPiece chosenPose, chosenSpaced;
    ExtensionStyle@ chosen;
    for (uint i = 0; i < extensionStyles.length(); i++)
    {
        ExtensionStyle@ source = extensionStyles[i];
        if (source.exit < 0 && !last) continue;
        ExtensionStyle@ style = ExtensionStyle(source.part, source.pose, source.entry, source.exit, source.reversed);
        if (trackSources.length() == 1)
        {
            int variation = extensionAttempt % 3;
            VaryStraightLength(style, variation == 1 ? .78 : variation == 2 ? 1.24 : 1);
        }
        MaterialPiece next;
        if (!FitExtensionStyle(arm, style, next)) continue;
        MaterialPiece spaced = next;
        if (extensionPlanarGap) spaced = PlaceSpacedRamp(arm, style, gap);
        else
        {
            spaced.x += spacing.x;
            spaced.y += spacing.y;
            spaced.z += spacing.z;
        }
        SeamVector origin = SeamOrigin(extensionKeepSpacing ? spaced : next);
        bool returnsToPiece = false;
        for (uint n = 0; !returnsToPiece && n < trackBefore.length(); n++)
            returnsToPiece = (origin - SeamOrigin(trackBefore[n])).Size() < 5;
        for (uint n = 0; !returnsToPiece && n < trackAfter.length(); n++)
            returnsToPiece = (origin - SeamOrigin(trackAfter[n])).Size() < 5;
        if (returnsToPiece) continue;
        double score = NextExtensionRandom() * 2.4 - (style.reversed ? .8 : 0);
        if (style.exit >= 0)
        {
            SeamFrame outgoing = WorldSeamFrame(next, style.part.End(style.exit));
            double grade = Math::abs(outgoing.forward.z);
            if (Math::abs(incoming.z) > .88 && grade > .88 && incoming.Dot(outgoing.forward) > .95) continue;
            score -= grade * .9;
            score += incoming.Dot(outgoing.forward) * .55 + outgoing.up.z * .4;
            if (extensionPlanarGap)
                score += outgoing.forward.Dot(arm.gapForward) * 1.6 - grade * 1.4;
            // A U-turn may come back on top of an earlier piece. Keep a
            // consistent climb or descent when the selected shape doubles back.
            if (incoming.Dot(outgoing.forward) < -.8 && Math::abs(arm.lastSpan.z) > 1)
            {
                SeamVector span = WorldSeamPoint(next, style.part.End(style.exit)) -
                                  WorldSeamPoint(next, style.part.End(style.entry));
                if (span.z * arm.lastSpan.z < 0) score -= 3;
            }
        }
        else score -= .75;
        if (style.part.kind == arm.part.kind && arm.steps > 0) score -= 2.5;
        bool used = extensionUsedSources.find(style.part.extensionSource) >= 0;
        if (!used) score += 2.4;
        if (last && style.exit < 0 && !used) score += 1.5;
        if (score <= best) continue;
        best = score;
        @chosen = style;
        chosenPose = next;
        chosenSpaced = spaced;
    }
    if (chosen is null) return false;
    extensionSnapped.insertLast(chosenPose);
    arm.spacing = spacing;
    extensionSpaced.insertLast(chosenSpaced);
    AddTrackPlanPiece(extensionKeepSpacing ? chosenSpaced : chosenPose, chosen.part);
    if (extensionUsedSources.find(chosen.part.extensionSource) < 0)
        extensionUsedSources.insertLast(chosen.part.extensionSource);
    if (chosen.exit >= 0)
        arm.lastSpan = WorldSeamPoint(chosenPose, chosen.part.End(chosen.exit)) -
                       WorldSeamPoint(chosenPose, chosen.part.End(chosen.entry));
    arm.tail = chosenPose;
    arm.spacedTail = chosenSpaced;
    arm.part = chosen.part;
    arm.exit = chosen.exit;
    arm.steps++;
    return true;
}

void UpdateExtensionPlan()
{
    double until = Host::Time() + .003;
    while (extensionStep <= trackCountChoice && Host::Time() < until)
    {
        if (!GrowExtensionArm(extensionArms[extensionStep % extensionEndCount]))
        {
            if (!RejectExtensionPreview())
            {
                ClearTrackPlan();
                TrackToolMessage("The selected pieces cannot continue this route. Try another open end or include a turn or transition.");
            }
            return;
        }
        extensionStep++;
    }
    if (extensionStep <= trackCountChoice) return;
    extensionGenerating = false;
    StartTrackClearanceCheck(false);
}

void ShowExtensionPreview()
{
    DrawTrackPlan();
    extendPlace.visible = true;
    extendSpacing.visible = extensionGap > 0 && !extensionAuthored;
    extendSpacing.label = extensionKeepSpacing ? "Snap Preview" : "Restore Spacing";
    extendNext.visible = extensionPreviews.length() > 1 || extensionAttempt + 1 < extensionAttemptLimit;
    extendCancel.visible = true;
    ExtensionPreview@ preview = extensionPreviews[extensionPreviewIndex];
    TrackToolMessage("Preview " + (extensionPreviewIndex + 1) + " of " + extensionPreviews.length() +
                     ". " + preview.poses.length() + " pieces using " + preview.sources + " of " +
                     trackSources.length() + " selected build pieces." +
                     (extensionAuthored ? " Repeating your arrangement." :
                      extensionGap > 0 ? (extensionKeepSpacing ? " Using selected spacing." : " Riding edges snapped.") : "") +
                     (extensionExcluded > 0 ? " Course objectives were skipped." : "") +
                     (extensionPreviews.length() < 3 && extensionAttempt + 1 >= extensionAttemptLimit ?
                      " No other clear layouts found." : ""));
}

void LoadExtensionPreview(int index, bool switchSpacing = false)
{
    extensionGenerating = false;
    trackScan.resize(0);
    if (trackPreviewDrawing >= 0) Draw::Remove(trackPreviewDrawing);
    trackPreviewDrawing = -1;
    trackAfter.resize(0);
    trackPlanParts.resize(0);
    trackLanes.resize(0);
    extensionPreviewIndex = index;
    ExtensionPreview@ preview = extensionPreviews[index];
    extensionKeepSpacing = switchSpacing ? !preview.spaced : preview.spaced;
    for (uint i = 0; i < preview.poses.length(); i++)
        AddTrackPlanPiece(extensionKeepSpacing ? preview.poses[i] : preview.snapped[i], preview.parts[i]);
    ShowExtensionPreview();
}

bool SimilarExtensionPiece(const MaterialPiece &in a, const MaterialPiece &in b, const TrackPart &in part)
{
    const double tolerance = 25;
    if ((SeamOrigin(a) - SeamOrigin(b)).Size() > tolerance) return false;
    for (int i = 0; i < part.EndCount(); i++)
    {
        SeamVector point = WorldSeamPoint(a, part.End(i));
        bool matched = false;
        for (int j = 0; !matched && j < part.EndCount(); j++)
            matched = (point - WorldSeamPoint(b, part.End(j))).Size() <= tolerance;
        if (!matched) return false;
    }
    return true;
}

bool RememberExtensionPreview()
{
    for (uint v = 0; v < extensionPreviews.length(); v++)
    {
        ExtensionPreview@ existing = extensionPreviews[v];
        array<bool> matched(existing.poses.length(), false);
        bool same = true;
        for (uint i = 0; same && i < trackAfter.length(); i++)
        {
            same = false;
            for (uint j = 0; j < existing.snapped.length(); j++)
            {
                if (matched[j] || trackPlanParts[i].kind != existing.parts[j].kind ||
                    trackPlanParts[i].curveData != existing.parts[j].curveData ||
                    trackPlanParts[i].extensionFinish != existing.parts[j].extensionFinish ||
                    !SimilarExtensionPiece(extensionKeepSpacing ? extensionSpaced[i] : extensionSnapped[i],
                                           extensionKeepSpacing ? existing.poses[j] : existing.snapped[j], trackPlanParts[i])) continue;
                matched[j] = true;
                same = true;
                break;
            }
        }
        if (same) return false;
    }
    ExtensionPreview@ preview = ExtensionPreview();
    preview.poses = extensionSpaced;
    preview.snapped = extensionSnapped;
    preview.parts = trackPlanParts;
    array<int> sources;
    for (uint i = 0; i < preview.parts.length(); i++)
    {
        int source = preview.parts[i].extensionSource;
        if (sources.find(source) < 0) sources.insertLast(source);
    }
    preview.sources = sources.length();
    preview.ends = extensionEndCount;
    preview.spaced = extensionKeepSpacing;
    extensionPreviewIndex = int(extensionPreviews.length());

    extensionPreviews.insertLast(preview);
    ShowExtensionPreview();
    return true;
}

bool RejectExtensionPreview(int blockedPiece = -1)
{
    if (trackPlanMode != 4 || trackCheckingPlacement) return false;
    if (extensionCheckingSpacing)
    {
        extensionCheckingSpacing = false;
        LoadExtensionPreview(extensionPreviewIndex);
        TrackToolMessage("That version crosses another piece. The last clear preview is shown.");
        return true;
    }
    if (!extensionAuthored && extensionAttempt < extensionPatterns && blockedPiece >= 0)
        extensionBlockedEnd = extensionArmIndices[blockedPiece % extensionEndCount];
    extensionAttempt++;
    if (extensionAttempt < extensionAttemptLimit)
    {
        StartExtensionAttempt();
        return true;
    }
    if (extensionPreviews.isEmpty()) return false;
    LoadExtensionPreview(0);
    return true;
}

void NextExtensionPreview()
{
    if (extensionPreviewIndex + 1 < int(extensionPreviews.length()))
        LoadExtensionPreview(extensionPreviewIndex + 1);
    else if (extensionPreviews.length() == 3 || extensionAttempt + 1 >= extensionAttemptLimit)
        LoadExtensionPreview(0);
    else
    {
        if (trackPreviewDrawing >= 0) Draw::Remove(trackPreviewDrawing);
        trackPreviewDrawing = -1;
        RejectExtensionPreview();
    }
}

bool TrackScaleChanged(uint index)
{
    MaterialPiece a = trackBefore[index], b = trackAfter[index];
    return Math::abs(a.sx - b.sx) > .0001 || Math::abs(a.sy - b.sy) > .0001 ||
           Math::abs(a.sz - b.sz) > .0001;
}

bool PlaceSnappedPieces()
{
    array<uint> moved;
    for (uint i = 0; i < trackSources.length(); i++)
    {
        int id = trackSources[i];
        if (trackFitted.length() > i && trackFitted[i] >= 0) continue;
        MaterialPiece to = trackAfter[i];
        moved.insertLast(i);
        if (Editor::SetRotation(id, to.pitch, to.yaw, to.roll) &&
            Editor::SetLocation(id, to.x, to.y, to.z) && SameTrackPose(id, to)) continue;
        for (uint j = 0; j < moved.length(); j++)
        {
            uint index = moved[j];
            MaterialPiece from = trackBefore[index];
            Editor::SetRotation(trackSources[index], from.pitch, from.yaw, from.roll);
            Editor::SetLocation(trackSources[index], from.x, from.y, from.z);
        }
        return false;
    }
    return true;
}

// Stock geometry can be staged directly. Compare every exposed material slot
// before replacing the original. Custom finishes use the full snapshot path.
array<string> trackPalette;
int StageStockGeometry(uint index)
{
    MaterialPiece pose = StagedTrackPose(index);
    int source = trackSources[index];
    array<int>@ made = Editor::PlacePieces({trackPlanParts[index].path},
        {pose.x, pose.y, pose.z, pose.pitch, pose.yaw, pose.roll, pose.sx, pose.sy, pose.sz});
    bool ok = made.length() == 1 && made[0] >= 0 && SameTrackPose(made[0], pose);
    for (int slot = 0; ok && slot < 32; slot++)
    {
        string original = Editor::GetMaterial(source, slot);
        string staged = Editor::GetMaterial(made[0], slot);
        if (original == staged) continue;
        ok = false;
        if (trackPalette.isEmpty()) trackPalette = Editor::PaletteMaterials();
        for (uint i = 0; i < trackPalette.length(); i++)
        {
            int start = trackPalette[i].findFirst("|") + 1;
            int end = trackPalette[i].findFirst("|", start);
            if (start < 1 || end <= start) continue;
            string path = trackPalette[i].substr(start, end - start);
            if (path.substr(path.findLast(".") + 1) != original) continue;
            ok = Editor::SetMaterial(made[0], path, slot) && Editor::GetMaterial(made[0], slot) == original;
            break;
        }
    }
    for (int slot = 0; ok && slot < 32; slot++)
        ok = Editor::GetMaterial(source, slot) == Editor::GetMaterial(made[0], slot);
    if (!ok && !made.isEmpty() && made[0] >= 0) DeleteMaterialPieces(made);
    Editor::Select(trackSelection);
    trackHistory = Editor::HistoryMoves();
    return ok ? made[0] : -1;
}

string ReadTrackCopyItem(const string &in name, int id, const MaterialPiece &in source)
{
    array<int>@ selected = Editor::Selection();
    bool grouped = selected.length() > 1;
    string data = grouped ? ReadPlacedSnapshot(name, selected.length()) : ExportSingleMaterialPiece(name, id, source);
    if (data == "") return "";
    string curve = source.kind == "BP_Spline_C" ? Editor::CurveData(id) : "";
    string finish = grouped ? Editor::GetMaterial(id) : "";
    int cursor = data.findFirst("[", data.findFirst("\"items\""));
    int count = grouped ? int(selected.length()) : 1;
    string chosen;
    array<string> states;
    if (grouped && !ReadMaterialItemStates(data, states)) return "";
    string previousState;
    for (int i = 0; i < count && cursor >= 0; i++)
    {
        int first = data.findFirst("{", cursor);
        int last = first < 0 ? -1 : MaterialItemEnd(data, first);
        if (last < 0) return "";
        cursor = last + 1;
        if (grouped)
        {
            string field = "items." + i;
            string kind = Json::String(data, field + ".class");
            if (kind.substr(kind.findLast(".") + 1) != source.kind) continue;
            if (curve != "")
            {
                if (Json::String(data, field + ".properties.SplineData") != curve) continue;
            }
            else
            {
                string material = Json::String(data, field + ".meshes.0.materials.0");
                if (material.substr(material.findLast(".") + 1) != finish) continue;
            }
            if (chosen != "" && states[i] != previousState) return "";
            previousState = states[i];
        }
        chosen = data.substr(first, last - first + 1);
    }
    return chosen;
}

class TrackCopyJob
{
    int id, phase, result = -1;
    string file, snapshot;
    MaterialPiece source, pose;
    array<int> copies;
}

TrackCopyJob@ trackCopy;

void ClearTrackCopy()
{
    if (trackCopy is null) return;
    if (trackMapGeneration == Host::MapNumber() && Editor::IsOpen() && !Editor::IsTesting())
    {
        array<int> live;
        for (uint i = 0; i < trackCopy.copies.length(); i++)
            if (Editor::PieceClass(trackCopy.copies[i]) != "") live.insertLast(trackCopy.copies[i]);
        if (!live.isEmpty()) DeleteMaterialPieces(live);
    }
    string reply;
    Prefabs::Delete(trackCopy.file, reply);
    @trackCopy = null;
}

void BeginTrackCopy(int id, const MaterialPiece &in source, const MaterialPiece &in pose)
{
    @trackCopy = TrackCopyJob();
    trackCopy.id = id;
    trackCopy.source = source;
    trackCopy.pose = pose;
    trackCopy.file = NewMaterialPrefabName(temporaryMaterialPrefix);
}

bool WriteTrackCopy(TrackCopyJob@ job)
{
    Editor::Select({job.id});
    string item = ReadTrackCopyItem(job.file, job.id, job.source);
    if (item == "") return false;
    int transform = item.findFirst("{", item.findFirst("\"transform\""));
    int end = transform < 0 ? -1 : MaterialItemEnd(item, transform);
    if (end < 0) return false;
    MaterialPiece pose = job.pose;
    item = item.substr(0, transform) + "{\"location\":[0,0,0],\"rotation\":[" + pose.pitch + "," +
           pose.yaw + "," + pose.roll + "],\"scale\":[" + pose.sx + "," + pose.sy + "," + pose.sz + "]}" +
           item.substr(end + 1);
    job.snapshot = "{\"format\":\"BallestPrefab\",\"version\":1,\"group\":{\"rotation\":[0,0,0],\"scale\":[1,1,1]},\"items\":[" +
                   item + "," + item + "]}";
    return Prefabs::Write(job.file, job.snapshot) == "";
}

bool AdvanceTrackCopy(int &out result)
{
    TrackCopyJob@ job = trackCopy;
    bool ok = true;
    if (job.phase == 0) ok = WriteTrackCopy(job);
    else if (job.phase == 1)
    {
        string reply;
        job.copies = Prefabs::Spawn(job.file, reply);
        ok = job.copies.length() == 2;
        if (ok && (trackApplyingFit || extensionPlacing))
        {
            // Move both working copies behind the camera before this frame renders.
            Editor::Select(job.copies);
            ok = AlignMaterialPieces({job.id}, {job.pose, job.pose}, job.copies, true);
            job.phase++;
        }
    }
    else if (job.phase == 2)
    {
        Editor::Select(job.copies);
        ok = AlignMaterialPieces({job.id}, {job.pose, job.pose}, job.copies);
    }
    else if (job.phase == 3)
    {
        Editor::Select(job.copies);
        ok = SameMaterialItemStates(job.snapshot, ReadPlacedSnapshot(job.file, 2));
    }
    else
    {
        DeleteMaterialPieces({job.copies[1]});
        ok = Editor::PieceClass(job.copies[1]) == "" && SameTrackPose(job.copies[0], job.pose);
        if (ok && job.source.kind == "BP_Spline_C")
            ok = Editor::CurveData(job.copies[0]) == Editor::CurveData(job.id);
        if (ok)
        {
            job.result = job.copies[0];
            job.copies.resize(0);
        }
    }
    job.phase++;
    if (!ok || job.result >= 0) ClearTrackCopy();
    if (!SamePieceSelection(trackSelection, Editor::Selection())) Editor::Select(trackSelection);
    trackHistory = Editor::HistoryMoves();
    if (trackCopy !is null) return false;
    result = job.result;
    return true;
}


void UpdateTrackFit()
{
    if (!TrackPlanStillCurrent())
    {
        ClearTrackPlan();
        TrackToolMessage("The selection or map changed. The resize was canceled.");
        return;
    }
    while (trackFitIndex < trackSources.length())
    {
        uint i = trackFitIndex;
        if (!TrackScaleChanged(i))
        {
            trackFitIndex++;
            continue;
        }
        if (trackCopy is null) BeginTrackCopy(trackSources[i], trackBefore[i], StagedTrackPose(i));
        int copy;
        if (!AdvanceTrackCopy(copy)) return;
        trackFitted[i] = copy >= 0 ? copy : StageStockGeometry(i);
        trackFitIndex++;
        if (trackFitted[i] < 0)
        {
            ClearTrackPlan();
            Editor::Select(trackSelection);
            TrackToolMessage("Ballest could not preserve a resized piece. The originals were kept.");
        }
        return;
    }
    array<int> replaced, finalSelection;
    for (uint i = 0; i < trackSources.length(); i++)
    {
        if (trackFitted[i] >= 0)
        {
            if (!SameTrackPose(trackFitted[i], StagedTrackPose(i)))
            {
                ClearTrackPlan();
                TrackToolMessage("A staged piece changed. The originals were kept.");
                return;
            }
            replaced.insertLast(trackSources[i]);
        }
        finalSelection.insertLast(trackFitted[i] >= 0 ? trackFitted[i] : trackSources[i]);
    }
    if (trackPlanMode == 2 && rotationAnchor >= 0) finalSelection.insertLast(rotationAnchor);
    bool step = Editor::BeginUndoStep("Snap riding surfaces");
    bool aligned = step;
    for (uint i = 0; aligned && i < trackFitted.length(); i++)
    {
        int id = trackFitted[i];
        if (id < 0) continue;
        MaterialPiece pose = trackAfter[i];
        aligned = Editor::SetLocation(id, pose.x, pose.y, pose.z) && SameTrackPose(id, pose);
    }
    if (!aligned || !PlaceSnappedPieces())
    {
        if (step) Editor::EndUndoStep();
        ClearTrackPlan();
        TrackToolMessage("Ballest could not apply the snap. The originals were kept.");
        return;
    }
    DeleteMaterialPieces(replaced);
    Editor::EndUndoStep();
    array<int>@ live = Editor::Pieces();
    bool complete = true;
    for (uint i = 0; i < replaced.length(); i++) complete = complete && live.find(replaced[i]) < 0;
    // Keep verified copies if the host removed some originals but could not finish the whole delete.
    trackApplyingFit = false;
    uint count = trackSources.length();
    int mode = trackPlanMode;
    ClearTrackPlan();
    trackAnchorPinned = false;
    Editor::Select(finalSelection);
    TrackToolMessage(!complete ? "Ballest could not remove every original. Check the selection before editing further." :
                     mode == 3 ? "Fitted the pipe bank to the outer curve edge." : mode == 2 ? "Rotated the connection." : "Snapped " + count + " piece(s).");
}

void BeginExtensionPlacement()
{
    extensionPlacing = true;
    extensionPlaceIndex = 0;
    extensionPlaced.resize(0);
    TrackToolMessage("Placing the extension...");
}

void ClearExtensionPlacement()
{
    if (extensionPlacing && trackMapGeneration == Host::MapNumber() && Editor::IsOpen() && !Editor::IsTesting())
    {
        array<int> live;
        for (uint i = 0; i < extensionPlaced.length(); i++)
            if (Editor::PieceClass(extensionPlaced[i]) != "") live.insertLast(extensionPlaced[i]);
        if (!live.isEmpty()) DeleteMaterialPieces(live);
    }
    extensionPlacing = false;
    extensionPlaced.resize(0);
}

bool PlaceExtensionSection()
{
    uint start = extensionPlaceIndex;
    int source = trackPlanParts[start].extensionSource;
    if (source < 0) return false;
    if (trackCopy is null)
    {
        MaterialPiece sourcePose;
        if (!ReadPiecePose(source, sourcePose)) return false;
        BeginTrackCopy(source, sourcePose, trackAfter[start]);
    }
    int id;
    if (!AdvanceTrackCopy(id)) return true;
    if (id < 0) return false;
    extensionPlaced.insertLast(id);
    extensionPlaceIndex++;
    return trackPlanParts[start].curveData == "" || Editor::CurveData(id) == trackPlanParts[start].curveData;
}

void UpdateExtensionPlacement()
{
    if (extendCancel.Clicked() || !TrackPlanStillCurrent() ||
        Editor::Pieces().length() != trackClearancePieceCount + extensionPlaced.length() +
                                    (trackCopy is null ? 0 : trackCopy.copies.length()))
    {
        ClearTrackPlan();
        TrackToolMessage("Extension canceled. The original route was kept.");
        return;
    }
    if (!PlaceExtensionSection())
    {
        ClearTrackPlan();
        Editor::Select(trackSelection);
        TrackToolMessage("Ballest could not place this extension. The original route was kept.");
        return;
    }
    Editor::Select(trackSelection);
    trackHistory = Editor::HistoryMoves();
    if (extensionPlaceIndex < trackAfter.length()) return;

    trackBatch = extensionPlaced;
    trackBatchPoses = trackAfter;
    trackBatchCurves.resize(0);
    for (uint i = 0; i < trackPlanParts.length(); i++) trackBatchCurves.insertLast(trackPlanParts[i].curveData);
    trackBatchHistory = trackHistory;
    extensionPlacing = false;
    ClearTrackPlan();
    extendRemove.visible = true;
    TrackToolMessage("Placed " + trackBatch.length() + " extension piece(s).");
}

void RemoveTrackBatch()
{
    if (trackBatch.isEmpty()) return;
    bool owned = Editor::HistoryMoves() == trackBatchHistory;
    array<int> present;
    array<int>@ current = Editor::Pieces();
    for (uint i = 0; i < trackBatch.length(); i++)
    {
        if (current.find(trackBatch[i]) < 0) continue;
        owned = owned && SameTrackPose(trackBatch[i], trackBatchPoses[i]) &&
                (trackBatchCurves[i] == "" || Editor::CurveData(trackBatch[i]) == trackBatchCurves[i]);
        present.insertLast(trackBatch[i]);
    }
    if (!owned)
    {
        TrackToolMessage("The extension moved or editor history changed. The map was left as it is.");
        return;
    }
    if (!present.isEmpty()) DeleteMaterialPieces(present);
    @current = Editor::Pieces();
    uint remaining = 0;
    for (uint i = 0; i < present.length(); i++)
        if (current.find(present[i]) >= 0) remaining++;
    if (remaining != 0)
    {
        TrackToolMessage("Ballest could not remove every extension piece.");
        return;
    }
    trackBatch.resize(0);
    extendRemove.visible = false;
    TrackToolMessage("Removed " + present.length() + " extension piece(s).");
}

void CommitTrackPlan()
{
    int mode = trackPlanMode;
    if (mode == 4) { BeginExtensionPlacement(); return; }
    uint count = trackAfter.length();
    for (uint i = 0; i < trackSources.length(); i++)
    {
        if (!TrackScaleChanged(i)) continue;
        if (!FindStagingOffset(trackAfter, trackFitDX, trackFitDY, trackFitDZ))
        {
            ClearTrackPlan();
            TrackToolMessage("The editor camera is unavailable. Try applying the snap again.");
            return;
        }
        trackApplyingFit = true;
        trackFitIndex = 0;
        trackFitted = array<int>(trackSources.length(), -1);
        TrackToolMessage("Aligning and resizing the selected pieces...");
        return;
    }
    if (!Editor::BeginUndoStep("Snap pieces"))
    {
        ClearTrackPlan();
        TrackToolMessage("Ballest could not start an undo step.");
        return;
    }
    bool done = PlaceSnappedPieces();
    Editor::EndUndoStep();
    ClearTrackPlan();
    if (!done)
    {
        TrackToolMessage("Ballest could not verify the snap. The original pieces were kept.");
        return;
    }
    trackAnchorPinned = false;
    TrackToolMessage(mode == 3 ? "Fitted the pipe bank to the outer curve edge." :
                     mode == 2 ? "Rotated the connection." : "Snapped " + count + " piece(s).");
}

bool RetryTrackPreview(int blockedPiece = -1)
{
    if (trackPlanMode == 2 && !trackCheckingPlacement)
        return !wasPreviewingRotation && PreviewRotatedSeam();
    return RejectExtensionPreview(blockedPiece);
}

MaterialPiece clearancePose;
TrackPart clearancePart;
TrackObstacle clearanceObstacle;
array<SeamVector> clearanceRoute;
bool clearanceReady, clearanceTrack, clearanceCurve;
uint clearancePlanIndex;

bool ReadClearanceObstacle(int id)
{
    clearanceRoute.resize(0);
    clearancePose.kind = Editor::PieceClass(id);
    // Course triggers are meant to be crossed. Their editor bounds fill the
    // ring opening even when there is no solid surface in that opening.
    if (IsProtectedCoursePiece(clearancePose.kind) && clearancePose.kind.findFirst("PlayerStart") < 0)
        return false;
    clearanceCurve = clearancePose.kind == "BP_Spline_C";
    if (clearanceCurve)
    {
        if (!ReadTrackPart(id, clearancePose, clearancePart)) return false;
        clearanceTrack = true;
        return true;
    }
    if (BoxPieceSizeIndex(clearancePose.kind) < 0 || !ReadPiecePose(id, clearancePose) ||
        !ReadTrackObstacle(clearancePose.kind, clearancePose, clearanceObstacle)) return false;
    clearanceTrack = GetTrackPart(clearancePose.kind, clearancePart);
    return true;
}

bool ObstacleBlocksPlan(int id, uint i)
{
    if (id == trackAnchor && int(i) == trackBankIndex) return false;
    MaterialPiece pose = trackAfter[i];
    TrackPart part = trackPlanParts[i];
    bool curved = part.curveSource >= 0;
    TrackObstacle proposed;
    if (!curved && !ReadTrackObstacle(pose.kind, pose, proposed)) return true;
    if (!clearanceCurve && !curved &&
        (proposed.center - clearanceObstacle.center).Size() > proposed.radius + clearanceObstacle.radius + 50) return false;
    if (clearanceTrack && TrackPartsMeet(clearancePose, clearancePart, pose, part)) return false;
    if (trackPlanMode == 2 && id == trackAnchor && rotationPreviewIndex >= 0)
    {
        TrackRotation@ option = rotationOptions[rotationPreviewIndex];
        if (RotationJointsMeet(clearancePose, clearancePart, clearancePart.End(option.port),
                               pose, part, part.End(option.entry))) return false;
    }
    if (clearancePose.kind == pose.kind && (SeamOrigin(clearancePose) - SeamOrigin(pose)).Size() < 5) return true;
    if (clearanceCurve ? TubeBlocksRoute(clearancePose, clearancePart, trackLanes[i]) :
                         TrackCorridorBlocked(trackLanes[i], clearanceObstacle)) return true;
    if (!clearanceTrack) return false;
    if (clearanceRoute.isEmpty()) TrackCorridor(clearancePose, clearancePart, clearanceRoute);
    return curved ? TubeBlocksRoute(pose, part, clearanceRoute) : TrackCorridorBlocked(clearanceRoute, proposed);
}

void ShowBlockedRotation(const string &in reason)
{
    trackScan.resize(0);
    rotationBlocked = true;
    seamApply.visible = false;
    seamCancel.visible = true;
    DrawTrackPlan(true);
    TrackRotation@ option = rotationOptions[rotationPreviewIndex];
    TrackToolMessage("Piece edge " + (option.entry + 1) + " to neighbor edge " + (option.port + 1) +
                     " is blocked by " + reason + ". Choose Rotate for another position.");
}

void UpdateTrackClearance()
{
    double until = Host::Time() + .003;
    while (trackScanIndex < trackScan.length() && Host::Time() < until)
    {
        int id = trackScan[trackScanIndex];
        if (!clearanceReady)
        {
            if ((trackPlanMode < 4 && trackSources.find(id) >= 0) || !ReadClearanceObstacle(id))
            {
                trackScanIndex++;
                continue;
            }
            clearancePlanIndex = 0;
            clearanceReady = true;
        }
        if (clearancePlanIndex < trackLanes.length() && ObstacleBlocksPlan(id, clearancePlanIndex++))
        {
            if (RetryTrackPreview(int(clearancePlanIndex) - 1)) return;
            if (trackPlanMode == 2 && !trackCheckingPlacement)
            {
                ShowBlockedRotation(InspectorAssetName(clearancePose.kind));
                return;
            }
            ClearTrackPlan();
            TrackToolMessage(clearanceCurve ? "A bent piece blocks the proposed route." :
                             "A piece blocks the proposed riding surface. Try another end or clear the path.");
            return;
        }
        if (clearancePlanIndex == trackLanes.length())
        {
            clearanceReady = false;
            trackScanIndex++;
        }
    }
    if (trackScanIndex < trackScan.length()) return;
    trackScan.resize(0);
    checkingPlannedTrack = true;
    plannedTrackBounds.resize(0);
    plannedTrackFirst = 0;
    plannedTrackSecond = 0;
}

void UpdateTrackTools()
{
    if (Plugins::ManagerShown()) return;
    if (indexingMode != 0) { UpdateOutsideJoins(); return; }
    if (extensionPlacing) { UpdateExtensionPlacement(); return; }
    if (trackApplyingFit)
    {
        if (seamCancel.Clicked())
        {
            ClearTrackPlan();
            TrackToolMessage("Resize canceled.");
        }
        else UpdateTrackFit();
        return;
    }
    if (trackPlanMode != 0 && !TrackPlanStillCurrent())
    {
        ClearTrackPlan();
        TrackToolMessage("The selection or map changed. Preview the edit again.");
    }
    if (currentPage == seamPage)
    {
        if (seamExtendTab.Clicked()) { ShowKitPage(extendPage); return; }
        seamDraw.visible = trackAnchorPinned && Editor::PieceClass(trackAnchor) != "";
        if (seamAnchorButton.Clicked())
        {
            array<int>@ selection = Editor::Selection();
            MaterialPiece pose;
            TrackPart part;
            if (selection.length() == 1 && ReadTrackPart(selection[0], pose, part) && part.EndCount() != 0)
            {
                ClearTrackPlan();
                trackAnchor = selection[0];
                trackAnchorPinned = true;
                seamDraw.visible = true;
                TrackToolMessage("Anchor set. Select pieces or draw a box.");
            }
            else
            {
                ClearTrackPlan();
                trackAnchor = -1;
                trackAnchorPinned = false;
                TrackToolMessage("Select one supported ramp, track, or pipe.");
            }
        }
        if (seamSnap.Clicked()) { IndexOutsideJoins(1); return; }
        if (seamDraw.visible && seamDraw.Clicked())
        {
            ClearTrackPlan();
            StartPieceBox(snapPieceBox);
            return;
        }
        if (seamRotate.Clicked() && (trackPlanMode != 2 || seamApply.visible ||
                                     (trackScan.isEmpty() && !checkingPlannedTrack)))
        {
            IndexOutsideJoins(2);
            return;
        }
    }
    else
    {
        if (extendSnapTab.Clicked()) { ShowKitPage(seamPage); return; }
        if (extendPreview.Clicked())
        {
            IndexOutsideJoins(4);
            return;
        }
        if (extendDraw.Clicked())
        {
            ClearTrackPlan();
            StartPieceBox(extendPieceBox);
            return;
        }
        if (extendSpacing.visible && extendSpacing.Clicked())
        {
            LoadExtensionPreview(extensionPreviewIndex, true);
            if (trackPreviewDrawing >= 0) Draw::Remove(trackPreviewDrawing);
            trackPreviewDrawing = -1;
            extensionCheckingSpacing = true;
            StartTrackClearanceCheck(false);
            return;
        }
        if (extendNext.visible && extendNext.Clicked()) { NextExtensionPreview(); return; }
        if (extendRemove.Clicked()) { ClearTrackPlan(); RemoveTrackBatch(); }
    }
    if (trackPlanMode == 0) return;
    if (seamCancel.Clicked() || extendCancel.Clicked())
    {
        ClearTrackPlan();
        TrackToolMessage("Preview cleared.");
        return;
    }
    if ((seamApply.visible && seamApply.Clicked()) || (extendPlace.visible && extendPlace.Clicked()))
        StartTrackClearanceCheck(true);
    if (extensionGenerating) UpdateExtensionPlan();
    else if (checkingPlannedTrack) UpdatePlannedTrackClearance();
    else if (!trackScan.isEmpty()) UpdateTrackClearance();
}
















