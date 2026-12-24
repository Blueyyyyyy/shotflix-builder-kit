class MaterialPiece
{
    string kind;
    double x, y, z;
    double pitch, yaw, roll;
    double sx, sy, sz;
}

array<int> undoMaterialPieces;
const uint materialPieceIdBuckets = 256;
array<array<int>> undoMaterialKnownPieces;
array<MaterialPiece> undoMaterialPoses;
string undoMaterialOriginal, undoMaterialBefore;
int undoMaterialMap, undoMaterialHistory;
bool undoMaterialAvailable;
double nextUndoAvailabilityCheck;
array<string> looseUndoOriginal, looseUndoBefore, looseUndoAfter;
array<uint> looseGroupSizes, looseUndoGroupSizes;
bool looseReplacementActive, looseContinuesHistory, looseNativePaste;
int looseUndoMode;
array<int> looseOriginals, looseCopies, looseExpectedSelection;
array<MaterialPiece> loosePoses, looseCopyPoses;
uint looseValidationIndex;
bool looseCommitted, stagingDeconstruct, looseDeconstructVerified;
array<int>@ looseRemainingPieces;
double looseStageDX, looseStageDY, looseStageDZ;
string deconstructGroupName;
array<string> looseBefore, looseAfter;
string looseFinish, looseFinishName, loosePrefabSnapshot;
int looseStage, looseStartHistory, looseReplacementMap = -1;
array<int> canceledMaterialPieces;
int canceledMaterialMap = -1;
string canceledMaterialFile;
uint loosePendingCount;
array<int> loosePendingOriginals, loosePendingCopies;
array<MaterialPiece> loosePendingPoses;
MaterialPiece loosePendingSpawn;
string loosePendingFile, loosePendingBefore, loosePendingTarget, loosePendingAfter, loosePendingGroup;

bool IsMaterialPieceClass(const string &in kind)
{
    return kind.findFirst("BP_Ramp_") == 0 || kind.findFirst("BP_Prim_") == 0 ||
           kind.findFirst("BP_Track_") == 0 || kind.findFirst("BP_Pipe_") == 0 ||
           kind.findFirst("Bevel_Rail") == 0 || kind == "MP_FlatGlassPlane_C";
}

bool CanReplaceMaterialClass(const string &in kind)
{
    // These are visible editor pieces that use the same mesh/prefab workflow.
    // Keep the narrower duplicate-deletion rules separate.
    return IsMaterialPieceClass(kind) ||
           kind.findFirst("Bevel_") == 0 || kind.findFirst("BP_Bevel_") == 0 ||
           kind.findFirst("BP_Bowl_") == 0 || kind.findFirst("BP_GlossyRed_") == 0 ||
           kind.findFirst("MP_RoundedGlassPlane") == 0 ||
           kind.findFirst("MP_SM_") == 0 || kind.findFirst("MP_ShallowBowl") == 0 ||
           kind == "MP_TunnelHalf_C" || kind == "MP_RoundedBumper_C" ||
           kind == "MP_FlatRing_C" || kind == "MP_RoundedTorus_C" ||
           kind == "MP_Cone_C" || kind == "MP_Pyramid_C" || kind == "BP_Misc_Pinched1_C";
}

bool ReadPiecePose(int id, MaterialPiece@ piece)
{
    piece.kind = Editor::PieceClass(id);
    return piece.kind != "" && Editor::GetLocation(id, piece.x, piece.y, piece.z) &&
           Editor::GetRotation(id, piece.pitch, piece.yaw, piece.roll) &&
           Editor::GetScale(id, piece.sx, piece.sy, piece.sz);
}

bool ReadMaterialPiece(int id, MaterialPiece@ piece)
{
    return ReadPiecePose(id, piece) && (CanReplaceMaterialClass(piece.kind) ||
           (piece.kind == "BP_Spline_C" && Json::String(Editor::CurveData(id), "bent.mesh") != ""));
}

bool ReadReplacementPieces(const array<int> &in ids, array<MaterialPiece> &out pieces)
{
    pieces.resize(ids.length());
    for (uint i = 0; i < ids.length(); i++)
        if (!ReadMaterialPiece(ids[i], pieces[i])) return false;
    return true;
}

bool IsSingleMaterialGroup(const array<int> &in ids)
{
    if (ids.length() < 2) return false;
    array<int> first = {ids[0]};
    Editor::Select(first);
    bool isGroup = SamePieceSelection(ids, Editor::Selection());
    if (!isGroup) Editor::Select(ids);
    return isGroup;
}

int MaterialItemEnd(const string &in data, int start)
{
    bool quoted = false;
    int depth = 0;
    for (uint i = uint(start); i < data.length(); i++)
    {
        uint8 ch = data[i];
        if (quoted)
        {
            if (ch == 92) i++;
            else if (ch == 34) quoted = false;
        }
        else if (ch == 34) quoted = true;
        else if (ch == 123) depth++;
        else if (ch == 125 && --depth == 0) return int(i);
    }
    return -1;
}

void DeleteMaterialPieces(const array<int> &in ids)
{
    array<string> noClasses;
    array<double> noTransforms;
    Editor::ReplacePieces(ids, noClasses, noTransforms, false);
}

bool SelectExportPair(int original, int helper)
{
    array<int> pair = {original, helper};
    Editor::Select(pair);
    array<int>@ selected = Editor::Selection();
    return selected.length() == 2 && selected.find(original) >= 0 && selected.find(helper) >= 0;
}

string ExportSingleMaterialPiece(const string &in name, int original, const MaterialPiece &in piece, bool &out usedTemporaryReference)
{
    usedTemporaryReference = false;
    // The host exports at least two pieces. Borrow a different class for export only, then
    // discard its record. Two identical records let the host place the requested piece.
    array<int>@ mapPieces = Editor::Pieces();
    int helper = -1;
    for (uint i = 0, attempts = 0; i < mapPieces.length() && i < 128 && attempts < 12; i++)
    {
        string other = Editor::PieceClass(mapPieces[i]);
        if (other == piece.kind || !IsMaterialPieceClass(other)) continue;
        attempts++;
        if (!SelectExportPair(original, mapPieces[i])) continue;
        helper = mapPieces[i];
        break;
    }
    array<int> originalOnly = {original};
    // When the only available reference is the same shape, either export
    // record can be used if every field other than its transform matches.
    if (helper < 0)
    {
        for (uint i = 0, attempts = 0; i < mapPieces.length() && i < 128 && attempts < 6; i++)
        {
            int candidate = mapPieces[i];
            if (candidate == original || Editor::PieceClass(candidate) != piece.kind) continue;
            attempts++;
            if (!SelectExportPair(original, candidate)) continue;
            string reply;
            if (!Prefabs::Save(name, false, reply)) continue;
            string sameClass = Prefabs::Read(name);
            array<string> states;
            bool equivalent = ReadMaterialItemStates(sameClass, states) && states.length() == 2 && states[0] == states[1];
            Prefabs::Delete(name, reply);
            if (!equivalent) continue;
            int first = sameClass.findFirst("{", sameClass.findFirst("[", sameClass.findFirst("\"items\"")));
            int end = first < 0 ? -1 : MaterialItemEnd(sameClass, first);
            Editor::Select(originalOnly);
            if (end < 0) return "";
            string item = sameClass.substr(first, end - first + 1);
            int location = item.findFirst("\"location\"");
            int coordinates = location < 0 ? -1 : item.findFirst("[", location);
            int coordinatesEnd = coordinates < 0 ? -1 : item.findFirst("]", coordinates);
            if (coordinatesEnd < 0) return "";
            item = item.substr(0, coordinates + 1) + "0,0,0" + item.substr(coordinatesEnd);
            return "{\"format\":\"BallestPrefab\",\"version\":1,\"group\":{\"rotation\":[0,0,0],\"scale\":[1,1,1]},\"items\":[" + item + "," + item + "]}";
        }
    }
    array<int>@ temporary;
    bool helperStep = false;
    if (helper < 0)
    {
        helperStep = Editor::BeginUndoStep("Temporary prefab reference");
        if (!helperStep) return "";
        string path = "/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/";
        string asset = piece.kind == "BP_Prim_Cube_C" ? "BP_Ramp_Kicker1_Short" : "BP_Prim_Cube";
        array<string> classes = {path + asset + "." + asset + "_C"};
        array<double> transform = {piece.x, piece.y, piece.z - 5000, 0, 0, 0, 1, 1, 1};
        @temporary = Editor::PlacePieces(classes, transform);
        usedTemporaryReference = temporary.length() == 1 && temporary[0] >= 0;
        if (temporary.length() == 1 && SelectExportPair(original, temporary[0])) helper = temporary[0];
    }
    string reply;
    bool saved = helper >= 0 && Prefabs::Save(name, false, reply);
    if (temporary !is null && temporary.length() != 0)
    {
        DeleteMaterialPieces(temporary);
    }
    if (helperStep) Editor::EndUndoStep();
    if (temporary !is null && !temporary.isEmpty())
    {
        array<int>@ remaining = Editor::Pieces();
        for (uint i = 0; i < temporary.length(); i++)
            if (remaining.find(temporary[i]) >= 0)
            {
                if (saved) FinishTemporaryPrefab(name, "The temporary reference piece couldn't be removed.");
                else materialStatus.text = "The temporary reference piece couldn't be removed.";
                Editor::Select(temporary);
                return "";
            }
    }
    Editor::Select(originalOnly);
    if (!saved)
    {
        materialStatus.text = reply == "The prefab file could not be saved." ?
            "Ballest could not save the selected piece for copying." :
            "Couldn't read the selected piece for copying.";
        if (reply != "") Log::Info(reply);
        return "";
    }

    string data = Prefabs::Read(name);
    if (Json::Count(data, "items") > 2)
    {
        FinishTemporaryPrefab(name, "This selection exports additional pieces. Ungroup the pattern before copying this piece.");
        return "";
    }
    int field = data.findFirst("\"items\"");
    int list = field < 0 ? -1 : data.findFirst("[", field);
    if (list >= 0 && Json::Count(data, "items") == 2)
    {
        int first = data.findFirst("{", list);
        int firstEnd = first < 0 ? -1 : MaterialItemEnd(data, first);
        int second = firstEnd < 0 ? -1 : data.findFirst("{", firstEnd + 1);
        int secondEnd = second < 0 ? -1 : MaterialItemEnd(data, second);
        string firstClass = Json::String(data, "items.0.class");
        string secondClass = Json::String(data, "items.1.class");
        bool useFirst = firstClass.substr(firstClass.findLast(".") + 1) == piece.kind;
        bool useSecond = secondClass.substr(secondClass.findLast(".") + 1) == piece.kind;
        if (secondEnd >= 0 && useFirst != useSecond)
        {
            string item = useFirst ? data.substr(first, firstEnd + 1 - first) :
                                     data.substr(second, secondEnd + 1 - second);
            // With a single target the prefab origin can sit on the piece's own pivot.
            int location = item.findFirst("\"location\"");
            int coordinates = location < 0 ? -1 : item.findFirst("[", location);
            int coordinatesEnd = coordinates < 0 ? -1 : item.findFirst("]", coordinates);
            if (coordinatesEnd >= 0)
            {
                item = item.substr(0, coordinates + 1) + "0,0,0" + item.substr(coordinatesEnd);
                return data.substr(0, list + 1) + item + "," + item + data.substr(secondEnd + 1);
            }
        }
    }
    FinishTemporaryPrefab(name, "Couldn't isolate the selected piece for copying.");
    return "";
}

double AngleDifference(double left, double right)
{
    double difference = Math::abs(left - right) % 360.0;
    return difference > 180.0 ? 360.0 - difference : difference;
}

bool SameMaterialPose(const MaterialPiece &in original, const MaterialPiece &in copy,
                      double dx, double dy, double dz)
{
    return copy.kind == original.kind &&
           Math::abs(copy.x + dx - original.x) <= .05 && Math::abs(copy.y + dy - original.y) <= .05 &&
           Math::abs(copy.z + dz - original.z) <= .05 &&
           AngleDifference(copy.pitch, original.pitch) <= .05 && AngleDifference(copy.yaw, original.yaw) <= .05 &&
           AngleDifference(copy.roll, original.roll) <= .05 &&
           Math::abs(copy.sx - original.sx) <= .0001 && Math::abs(copy.sy - original.sy) <= .0001 &&
           Math::abs(copy.sz - original.sz) <= .0001;
}

bool SameMaterialLayout(const array<MaterialPiece> &in originals, const array<MaterialPiece> &in copies,
                        double dx, double dy, double dz)
{
    array<bool> matched(copies.length(), false);
    for (uint i = 0; i < originals.length(); i++)
    {
        bool found = false;
        for (uint j = 0; j < copies.length(); j++)
        {
            if (matched[j] || !SameMaterialPose(originals[i], copies[j], dx, dy, dz)) continue;
            matched[j] = true;
            found = true;
            break;
        }
        if (!found) return false;
    }
    return true;
}

void CleanupTemporaryMaterialPrefabs()
{
    array<string>@ files = Prefabs::List();
    for (uint i = 0; i < files.length(); i++)
    {
        const string file = files[i];
        if (file.findFirst(temporaryMaterialPrefix) != 0 || !Prefabs::ValidName(file)) continue;
        string reply;
        if (!Prefabs::Delete(file, reply)) Log::Info(reply);
    }
}

void FinishTemporaryPrefab(const string &in name, const string &in status)
{
    string reply;
    bool removed = Prefabs::Delete(name, reply);
    materialStatus.text = removed ? status : status + " A temporary prefab remains: " + name + ".";
    if (!removed) Log::Info(reply);
}

string ReadPlacedSnapshot(const string &in name, uint count)
{
    string reply;
    if (!Prefabs::Save(name, true, reply))
    {
        Log::Info(reply);
        return "";
    }
    string data = Prefabs::Read(name);
    return Json::Count(data, "items") == int(count) ? data : "";
}

bool VerifyPlacedFinish(const string &in data, const string &in finish, uint count)
{
    if (data == "") return false;
    for (uint i = 0; i < count; i++)
    {
        string base = "items." + i;
        string curve = Json::String(data, base + ".properties.SplineData");
        if (curve != "")
        {
            int requiredSlots = CurveFinishSlotCount(Json::String(curve, "bent.mesh"));
            int painted = Json::Count(curve, "bent.look.m");
            if (requiredSlots == 0 || painted < requiredSlots || !CurveFinishSupported(finish)) return false;
            for (int k = 0; k < painted; k++)
                if (Json::String(curve, "bent.look.m." + k) != finish) return false;
            continue;
        }
        string item = base + ".meshes";
        int meshes = Json::Count(data, item);
        bool hasFinish = false;
        for (int j = 0; j < meshes; j++)
        {
            string field = item + "." + j + ".materials";
            int slots = Json::Count(data, field);
            for (int k = 0; k < slots; k++)
            {
                string material = Json::String(data, field + "." + k);
                if (material == "") continue;
                if (material != finish) return false;
                hasFinish = true;
            }
        }
        if (!hasFinish) return false;
    }
    return true;
}

bool AlignMaterialPieces(const array<int> &in originals, const array<MaterialPiece> &in targets,
                         const array<int> &in spawned, bool stageImmediately = false)
{
    array<MaterialPiece> copies;
    if (spawned.length() != targets.length() || !ReadPrefabCopyPoses(spawned, copies))
        return false;
    double dx = 0, dy = 0, dz = 0;
    for (uint i = 0; i < copies.length(); i++)
    {
        dx += targets[i].x - copies[i].x;
        dy += targets[i].y - copies[i].y;
        dz += targets[i].z - copies[i].z;
    }
    dx /= copies.length();
    dy /= copies.length();
    dz /= copies.length();
    if (!SameMaterialLayout(targets, copies, dx, dy, dz))
        return false;

    array<int>@ selected = Editor::Selection();
    bool exactSelection = selected.length() == spawned.length();
    for (uint i = 0; i < spawned.length() && exactSelection; i++)
        exactSelection = selected.find(spawned[i]) >= 0 && originals.find(spawned[i]) < 0;
    if (!exactSelection) return false;
    if (stageImmediately)
    {
        // The group's editor pivot can still be stale in the spawn frame.
        // Translate each newborn actor from its verified prefab location.
        for (uint i = 0; i < spawned.length(); i++)
            if (!Editor::SetLocation(spawned[i], copies[i].x + dx, copies[i].y + dy, copies[i].z + dz))
                return false;
        return ReadPrefabCopyPoses(spawned, copies) && SameMaterialLayout(targets, copies, 0, 0, 0);
    }
    if (!Editor::MoveSelection(dx, dy, dz) || !ReadPrefabCopyPoses(spawned, copies)) return false;
    if (SameMaterialLayout(targets, copies, 0, 0, 0)) return true;

    // A staged pair can leave its temporary reference on another editor proxy.
    if (originals.length() != 1 || spawned.length() != 2) return false;
    for (uint i = 0; i < spawned.length(); i++)
        if (!Editor::SetLocation(spawned[i], targets[i].x, targets[i].y, targets[i].z)) return false;
    return ReadPrefabCopyPoses(spawned, copies) && SameMaterialLayout(targets, copies, 0, 0, 0);
}

void ClearMaterialReplacementHistory()
{
    undoMaterialOriginal = "";
    undoMaterialBefore = "";
    undoMaterialAvailable = false;
    undoMaterialKnownPieces.resize(0);
    looseUndoOriginal.resize(0);
    looseUndoBefore.resize(0);
    looseUndoAfter.resize(0);
}

void RememberMaterialPieceIds(const array<int> &in pieces)
{
    undoMaterialKnownPieces.resize(0);
    undoMaterialKnownPieces.resize(materialPieceIdBuckets);
    for (uint i = 0; i < pieces.length(); i++)
    {
        int id = pieces[i];
        undoMaterialKnownPieces[uint(id) % materialPieceIdBuckets].insertLast(id);
    }
}

bool WasKnownMaterialPiece(int id)
{
    if (undoMaterialKnownPieces.isEmpty()) return false;
    return undoMaterialKnownPieces[uint(id) % materialPieceIdBuckets].find(id) >= 0;
}

void TrackMaterialReplacement(const array<int> &in pieces, const array<MaterialPiece> &in poses,
                              const array<int> &in live)
{
    undoMaterialPoses = poses;
    undoMaterialMap = Host::MapNumber();
    undoMaterialHistory = Editor::HistoryMoves();
    undoMaterialPieces = pieces;
    undoMaterialAvailable = true;
    RememberMaterialPieceIds(live);
    nextUndoAvailabilityCheck = 0;
}

bool CanUndoReplacement()
{
    return undoMaterialBefore != "" && CanRestoreOriginalFinish();
}

bool CanRestoreOriginalFinish()
{
    return undoMaterialOriginal != "" && Host::MapNumber() == undoMaterialMap && undoMaterialAvailable;
}

void UpdateReplacementAvailability(bool force = false)
{
    if (undoMaterialOriginal == "") return;
    if (Host::MapNumber() != undoMaterialMap)
    {
        ClearMaterialReplacementHistory();
        return;
    }
    int history = Editor::HistoryMoves();
    double now = Host::Time();
    if (!force && history == undoMaterialHistory && now < nextUndoAvailabilityCheck) return;
    nextUndoAvailabilityCheck = now + .15;

    array<uint> missing;
    array<MaterialPiece> current(undoMaterialPieces.length());
    for (uint i = 0; i < undoMaterialPieces.length(); i++)
        if (!ReadMaterialPiece(undoMaterialPieces[i], current[i])) missing.insertLast(i);
    if (history != undoMaterialHistory)
    {
        array<int>@ live = Editor::Pieces();
        if (!missing.isEmpty())
        {
            // Ctrl+Z can restore several pieces under new IDs. Look at each new piece once.
            array<int> matches(missing.length(), -1);
            for (uint i = 0; i < live.length(); i++)
            {
                int candidate = live[i];
                MaterialPiece pose;
                if (WasKnownMaterialPiece(candidate) || !ReadMaterialPiece(candidate, pose)) continue;
                for (uint j = 0; j < missing.length(); j++)
                {
                    if (SameMaterialPose(undoMaterialPoses[missing[j]], pose, 0, 0, 0))
                        matches[j] = matches[j] == -1 ? candidate : -2;
                }
            }
            for (uint i = 0; i < missing.length(); i++)
            {
                int match = matches[i];
                if (match < 0 || matches.find(match, i + 1) >= 0 || matches.find(match) != int(i)) continue;
                undoMaterialPieces[missing[i]] = match;
                ReadMaterialPiece(match, current[missing[i]]);
            }
        }
        RememberMaterialPieceIds(live);
    }
    undoMaterialAvailable = true;
    for (uint i = 0; i < current.length() && undoMaterialAvailable; i++)
        undoMaterialAvailable = SameMaterialPose(undoMaterialPoses[i], current[i], 0, 0, 0);
    undoMaterialHistory = history;
}

bool ReadMaterialItemStates(const string &in data, array<string> &out states)
{
    int count = Json::Count(data, "items");
    int cursor = data.findFirst("\"items\"");
    if (count < 2 || cursor < 0) return false;
    for (int i = 0; i < count; i++)
    {
        int start = data.findFirst("{", cursor);
        int end = start < 0 ? -1 : MaterialItemEnd(data, start);
        if (end < 0) return false;
        string item = data.substr(start, end + 1 - start);
        int key = item.findFirst("\"transform\"");
        int value = key < 0 ? -1 : item.findFirst("{", key);
        int transformEnd = value < 0 ? -1 : MaterialItemEnd(item, value);
        if (transformEnd < 0) return false;
        // World transforms are checked separately. Compare the serialized piece fields around them.
        states.insertLast(item.substr(0, value) + item.substr(transformEnd + 1));
        cursor = end + 1;
    }
    return true;
}

bool SameMaterialItemStates(const string &in before, const string &in after)
{
    array<string> expected, actual;
    if (!ReadMaterialItemStates(before, expected) || !ReadMaterialItemStates(after, actual) ||
        expected.length() != actual.length()) return false;
    expected.sortAsc();
    actual.sortAsc();
    return expected == actual;
}

void UndoMaterialReplacement(bool restoreOriginal)
{
    UpdateReplacementAvailability(true);
    if (!(restoreOriginal ? CanRestoreOriginalFinish() : CanUndoReplacement()))
    {
        materialStatus.text = restoreOriginal ? "No original finish to restore." : "No material replacement to undo.";
        return;
    }
    BeginLooseReplacement(undoMaterialPieces, "", "", restoreOriginal ? 2 : 1);
}
bool SamePieceSelection(const array<int> &in first, const array<int> &in second)
{
    if (first.length() != second.length()) return false;
    array<int> orderedFirst = first, orderedSecond = second;
    orderedFirst.sortAsc();
    orderedSecond.sortAsc();
    return orderedFirst == orderedSecond;
}

void ResetLooseReplacement()
{
    looseReplacementActive = false;
    looseCopyPoses.resize(0);
    looseNativePaste = false;

    looseCopyPoses.resize(0);
    looseValidationIndex = 0;
    looseCommitted = false;
    @looseRemainingPieces = null;
    stagingDeconstruct = false;
    looseDeconstructVerified = false;
    looseStage = 0;
    loosePendingCopies.resize(0);
    loosePendingFile = "";
    loosePendingBefore = loosePendingTarget = loosePendingAfter = "";
    looseOriginals.resize(0);
    looseCopies.resize(0);
    looseExpectedSelection.resize(0);
    loosePoses.resize(0);
    looseBefore.resize(0);
    looseAfter.resize(0);
    looseGroupSizes.resize(0);
    loosePrefabSnapshot = "";
}

void LooseReplacementStatus(const string &in message)
{
    if (currentPage == prefabPage) materialPrefabStatus.text = message;
    else
    {
        materialStatus.text = message;
        catalogStatus.text = message;
    }
}

bool FindStagingOffset(const array<MaterialPiece> &in poses,
                       double &out offsetX, double &out offsetY, double &out offsetZ)
{
    if (poses.isEmpty()) return false;
    float width, height;
    double x, y, z, dx, dy, dz;
    if (!UI::ScreenSize(width, height) ||
        !Camera::Deproject(width * .5f, height * .5f, x, y, z, dx, dy, dz)) return false;
    double centerX = 0, centerY = 0, centerZ = 0;
    for (uint i = 0; i < poses.length(); i++)
    {
        centerX += poses[i].x;
        centerY += poses[i].y;
        centerZ += poses[i].z;
    }
    double count = poses.length();
    centerX /= count;
    centerY /= count;
    centerZ /= count;
    double depth = 0;
    for (uint i = 0; i < poses.length(); i++)
    {
        MaterialPiece point = poses[i];
        double along = (point.x - centerX) * dx + (point.y - centerY) * dy + (point.z - centerZ) * dz;
        if (along > depth) depth = along;
    }
    const double clearance = 2400;
    offsetX = x - dx * (depth + clearance) - centerX;
    offsetY = y - dy * (depth + clearance) - centerY;
    offsetZ = z - dz * (depth + clearance) - centerZ;
    return true;
}

bool BeginLooseReplacement(const array<int> &in selection, const string &in finish,
                           const string &in label, int undoMode = 0, bool restoreNativePaste = false)
{
    if (!ReadReplacementPieces(selection, loosePoses))
    {
        LooseReplacementStatus("At least one piece cannot be safely recreated.");
        return false;
    }
    looseContinuesHistory = !looseUndoOriginal.isEmpty() && CanRestoreOriginalFinish() &&
                            SamePieceSelection(selection, undoMaterialPieces);
    if (looseContinuesHistory)
    {
        looseOriginals = undoMaterialPieces;
        loosePoses = undoMaterialPoses;
    }
    else looseOriginals = selection;
    looseUndoMode = undoMode;
    looseFinish = finish;
    looseFinishName = label;
    looseNativePaste = restoreNativePaste;
    stagingDeconstruct = !looseNativePaste && finish == "" && undoMode == 0;
    if (!FindStagingOffset(loosePoses, looseStageDX, looseStageDY, looseStageDZ))
    {
        stagingDeconstruct = false;
        LooseReplacementStatus("The editor camera is unavailable. Try the replacement again.");
        return false;
    }
    if (stagingDeconstruct)
    {
        deconstructGroupName = Editor::SelectionGroupName();
        string file = NewMaterialPrefabName(temporaryMaterialPrefix);
        loosePrefabSnapshot = ReadPlacedSnapshot(file, selection.length());
        if (loosePrefabSnapshot == "")
        {
            LooseReplacementStatus("Could not read the placed prefab.");
            return false;
        }
        FinishTemporaryPrefab(file, "");
        Editor::Select({});
    }
    looseReplacementActive = true;
    looseReplacementMap = Host::MapNumber();
    looseStartHistory = Editor::HistoryMoves();
    looseExpectedSelection = Editor::Selection();
    LooseReplacementStatus(stagingDeconstruct ? "Separating " + selection.length() + " pieces..." :
                           "Preparing " + selection.length() + " pieces...");
    return true;
}

string IsolatePlacedPrefabPiece(uint index, const string &in snapshot)
{
    MaterialPiece pose = loosePoses[index];
    string material = Editor::GetMaterial(looseOriginals[index]);
    string curve = pose.kind == "BP_Spline_C" ? Editor::CurveData(looseOriginals[index]) : "";
    string chosen, chosenState;
    int list = snapshot.findFirst("[", snapshot.findFirst("\"items\""));
    int cursor = list + 1;
    int count = Json::Count(snapshot, "items");
    for (int i = 0; i < count; i++)
    {
        int start = snapshot.findFirst("{", cursor);
        int end = start < 0 ? -1 : MaterialItemEnd(snapshot, start);
        if (end < 0) return "";
        cursor = end + 1;
        string field = "items." + i;
        string kind = Json::String(snapshot, field + ".class");
        string finish = Json::String(snapshot, field + ".meshes.0.materials.0");
        if (kind.substr(kind.findLast(".") + 1) != pose.kind) continue;
        if (curve != "")
        {
            if (Json::String(snapshot, field + ".properties.SplineData") != curve) continue;
        }
        else if (finish.substr(finish.findLast(".") + 1) != material) continue;
        string item = snapshot.substr(start, cursor - start);
        int transform = item.findFirst("{", item.findFirst("\"transform\""));
        int transformEnd = transform < 0 ? -1 : MaterialItemEnd(item, transform);
        if (transformEnd < 0) return "";
        string state = item.substr(0, transform) + item.substr(transformEnd + 1);
        // The host does not expose which exported record belonged to a given actor.
        // Identical records can be interchanged. Leave ambiguous properties alone.
        if (chosen != "" && state != chosenState) return "";
        chosenState = state;
        chosen = item.substr(0, transform) + "{\"location\":[0,0,0],\"rotation\":[" +
                 pose.pitch + "," + pose.yaw + "," + pose.roll + "],\"scale\":[" +
                 pose.sx + "," + pose.sy + "," + pose.sz + "]}" + item.substr(transformEnd + 1);
    }
    if (chosen == "") return "";
    return "{\"format\":\"BallestPrefab\",\"version\":1,\"group\":{\"rotation\":[0,0,0],\"scale\":[1,1,1]},\"items\":[" +
           chosen + "," + chosen + "]}";
}

uint NextLooseGroup(uint first)
{
    if (loosePrefabSnapshot != "") return 1;
    array<int> one = {looseOriginals[first]};
    Editor::Select(one);
    array<int>@ selected = Editor::Selection();
    if (selected.find(one[0]) < 0) return 0;
    for (uint i = 0; i < selected.length(); i++)
        if (looseOriginals.find(first, selected[i]) < 0) return 0;
    // Native selection expands to the entire group. Keep its members together
    // in the operation and leave the other selected groups independent.
    uint end = first + 1;
    for (uint i = end; i < looseOriginals.length() && end < first + selected.length(); i++)
    {
        if (selected.find(looseOriginals[i]) < 0) continue;
        int id = looseOriginals[i];
        MaterialPiece pose = loosePoses[i];
        looseOriginals.removeAt(i);
        loosePoses.removeAt(i);
        looseOriginals.insertAt(end, id);
        loosePoses.insertAt(end, pose);
        end++;
    }
    return selected.length();
}

void AbortLooseReplacement(const array<int> &in selection, const string &in message)
{
    array<int> discard = looseCopies;
    for (uint i = 0; i < loosePendingCopies.length(); i++)
        if (loosePendingCopies[i] >= 0) discard.insertLast(loosePendingCopies[i]);
    if (!discard.isEmpty()) DeleteMaterialPieces(discard);
    if (loosePendingFile != "")
    {
        string reply;
        Prefabs::Delete(loosePendingFile, reply);
    }
    Editor::Select(selection);
    ResetLooseReplacement();
    LooseReplacementStatus(message);
    Log::Info(message);
}

bool CaptureLooseGroup(uint first, uint count)
{
    loosePendingCount = count;
    loosePendingOriginals.resize(0);
    loosePendingPoses.resize(0);
    for (uint i = first; i < first + count; i++)
    {
        MaterialPiece current;
        if (!ReadMaterialPiece(looseOriginals[i], current) ||
            !SameMaterialPose(loosePoses[i], current, 0, 0, 0)) return false;
        loosePendingOriginals.insertLast(looseOriginals[i]);
        MaterialPiece target = loosePoses[i];
        target.x += looseStageDX;
        target.y += looseStageDY;
        target.z += looseStageDZ;
        loosePendingPoses.insertLast(target);
    }
    bool single = count == 1;
    if (single) loosePendingPoses.insertLast(loosePendingPoses[0]);
    uint batch = looseBefore.length();
    if (looseUndoMode != 0 && (batch >= looseUndoGroupSizes.length() ||
        count != looseUndoGroupSizes[batch])) return false;
    loosePendingGroup = single ? "" : Editor::SelectionGroupName();
    loosePendingFile = NewMaterialPrefabName(temporaryMaterialPrefix);
    if (loosePrefabSnapshot != "") loosePendingBefore = IsolatePlacedPrefabPiece(first, loosePrefabSnapshot);
    else if (single)
    {
        bool usedTemporaryReference;
        loosePendingBefore = ExportSingleMaterialPiece(loosePendingFile, loosePendingOriginals[0], loosePendingPoses[0], usedTemporaryReference);
    }
    else loosePendingBefore = ReadPlacedSnapshot(loosePendingFile, count);
    return loosePendingBefore != "";
}

bool WriteLooseGroup()
{
    uint batch = looseBefore.length();
    loosePendingTarget = loosePendingBefore;
    if (looseNativePaste)
    {
        loosePendingTarget = RestorePastedMaterialSnapshot(loosePendingBefore);
        if (loosePendingTarget == "") return false;
    }
    else if (looseUndoMode != 0)
    {
        if (!SameMaterialItemStates(looseUndoAfter[batch], loosePendingBefore)) return false;
        loosePendingTarget = looseUndoMode == 2 ? looseUndoOriginal[batch] : looseUndoBefore[batch];
    }
    else if (looseFinish != "")
    {
        if (loosePendingCount == looseOriginals.length() &&
            VerifyPlacedFinish(loosePendingBefore, looseFinish, loosePendingPoses.length()))
        {
            AbortLooseReplacement(looseOriginals, "The selection already uses " + looseFinishName + ".");
            return true;
        }
        int slots;
        loosePendingTarget = ReplacePrefabMaterials(loosePendingBefore, looseFinish, slots);
        if (loosePendingTarget == "" || slots == 0) return false;
    }
    return Prefabs::Write(loosePendingFile, loosePendingTarget) == "";
}

bool StageLooseGroup()
{
    string reply;
    loosePendingCopies = Prefabs::Spawn(loosePendingFile, reply);
    if (loosePendingCopies.length() != loosePendingPoses.length()) return false;
    if (!ReadPiecePose(loosePendingCopies[0], loosePendingSpawn)) return false;
    // Move the staged actors before the viewport draws the spawn point.
    return AlignMaterialPieces(loosePendingOriginals, loosePendingPoses, loosePendingCopies, true) &&
           (loosePendingGroup == "" || Editor::NameSelectionGroup(loosePendingGroup));
}

bool FinishLooseGroup()
{
    if (loosePendingCount == 1)
    {
        DeleteMaterialPieces({loosePendingCopies[1]});
        if (Editor::PieceClass(loosePendingCopies[0]) == "" || Editor::PieceClass(loosePendingCopies[1]) != "") return false;

    }
    if (!stagingDeconstruct)
    {
        // The actors are already staged. Move the editor group frame to
        // the same location, then restore each actor's verified pose.
        array<int> retained;
        for (uint i = 0; i < loosePendingCount; i++) retained.insertLast(loosePendingCopies[i]);
        array<MaterialPiece> staged;
        Editor::Select(retained);
        if (!SamePieceSelection(retained, Editor::Selection()) || !ReadPrefabCopyPoses(retained, staged) ||
            !Editor::MoveSelection(staged[0].x - loosePendingSpawn.x, staged[0].y - loosePendingSpawn.y,
                                   staged[0].z - loosePendingSpawn.z)) return false;
        for (uint i = 0; i < staged.length(); i++)
            if (!Editor::SetLocation(retained[i], staged[i].x, staged[i].y, staged[i].z)) return false;
    }
    FinishTemporaryPrefab(loosePendingFile, "");
    loosePendingFile = "";
    if (!stagingDeconstruct)
    {
        looseBefore.insertLast(loosePendingBefore);
        looseAfter.insertLast(loosePendingAfter);
        looseGroupSizes.insertLast(loosePendingCount);
    }
    for (uint i = 0; i < loosePendingCount; i++)
    {
        MaterialPiece verified;
        if (!ReadMaterialPiece(loosePendingCopies[i], verified) ||
            (stagingDeconstruct && !SameMaterialPose(loosePendingPoses[i], verified, 0, 0, 0))) return false;
        looseCopies.insertLast(loosePendingCopies[i]);
        looseCopyPoses.insertLast(verified);
    }
    loosePendingCopies.resize(0);
    looseStage = -1;
    return true;
}

bool StepLooseGroup()
{
    if (looseStage == 0)
    {
        uint first = looseCopies.length();
        uint count = NextLooseGroup(first);
        return count != 0 && CaptureLooseGroup(first, count);
    }
    if (looseStage == 1) return WriteLooseGroup();
    if (looseStage == 2) return StageLooseGroup();
    if (looseStage == 3)
    {
        Editor::Select(loosePendingCopies);
        loosePendingAfter = ReadPlacedSnapshot(loosePendingFile, loosePendingPoses.length());
        if (looseNativePaste) return VerifyNativePastedFinishes(loosePendingTarget, loosePendingAfter);
        return looseUndoMode == 0 && looseFinish != "" ? VerifyPlacedFinish(loosePendingAfter, looseFinish, loosePendingPoses.length()) :
                                                          SameMaterialItemStates(loosePendingTarget, loosePendingAfter);
    }
    return FinishLooseGroup();
}

bool StepLooseDeconstruction()
{
    // Use one callback for the native spawn and the move and cleanup it needs.
    if (!CaptureLooseGroup(looseCopies.length(), 1) || !WriteLooseGroup()) return false;
    string reply;
    loosePendingCopies = Prefabs::Spawn(loosePendingFile, reply);
    if (loosePendingCopies.length() != 2 || !ReadPiecePose(loosePendingCopies[0], loosePendingSpawn)) return false;
    if (!Editor::BeginUndoStep("Place separated prefab piece")) return false;
    MaterialPiece target = loosePendingPoses[0];
    Editor::Select(loosePendingCopies);
    bool aligned = SamePieceSelection(loosePendingCopies, Editor::Selection());
    if (aligned)
    {
        Editor::MoveSelection(target.x - loosePendingSpawn.x, target.y - loosePendingSpawn.y,
                              target.z - loosePendingSpawn.z);
        MaterialPiece actual;
        aligned = ReadPiecePose(loosePendingCopies[0], actual) && SameMaterialPose(target, actual, 0, 0, 0);
        if (!aligned) aligned = AlignMaterialPieces(loosePendingOriginals, loosePendingPoses, loosePendingCopies, true);
    }
    bool done = aligned && FinishLooseGroup();
    Editor::EndUndoStep();
    return done;
}

bool VerifyLooseDeconstruction()
{
    Editor::Select(looseCopies);
    string file = NewMaterialPrefabName(temporaryMaterialPrefix);
    string snapshot = ReadPlacedSnapshot(file, looseCopies.length());
    FinishTemporaryPrefab(file, "");
    Editor::Select({});
    looseExpectedSelection = Editor::Selection();
    return SameMaterialItemStates(loosePrefabSnapshot, snapshot);
}

bool ReplacementAtTarget()
{
    for (uint i = 0; i < looseCopies.length(); i++)
    {
        double x, y, z;
        if (!Editor::GetLocation(looseCopies[i], x, y, z) ||
            Math::abs(x - (looseCopyPoses[i].x - looseStageDX)) > .08 ||
            Math::abs(y - (looseCopyPoses[i].y - looseStageDY)) > .08 ||
            Math::abs(z - (looseCopyPoses[i].z - looseStageDZ)) > .08) return false;
    }
    return true;
}

string BuilderUndoHint(uint steps)
{
    return steps == 1 ? " Press Ctrl+Z once to undo." :
        " Press Ctrl+Z " + steps + " times in a row to undo the full edit. The editor may show temporary copies between presses.";
}

void InterruptMaterialReplacement()
{
    if (!looseCommitted)
    {
        canceledMaterialMap = looseReplacementMap;
        canceledMaterialPieces = looseCopies;
        for (uint i = 0; i < loosePendingCopies.length(); i++)
            if (canceledMaterialPieces.find(loosePendingCopies[i]) < 0)
                canceledMaterialPieces.insertLast(loosePendingCopies[i]);
        canceledMaterialFile = loosePendingFile;
    }
    ResetLooseReplacement();
    LooseReplacementStatus("The operation stopped when editing closed.");
}

void CleanInterruptedMaterialReplacement()
{
    if (canceledMaterialMap < 0) return;
    if (canceledMaterialFile != "")
    {
        string reply;
        if (Prefabs::Delete(canceledMaterialFile, reply) || Prefabs::Read(canceledMaterialFile) == "")
            canceledMaterialFile = "";
    }
    if (canceledMaterialMap != Host::MapNumber())
        canceledMaterialPieces.resize(0);
    array<int> present;
    for (uint i = 0; i < canceledMaterialPieces.length(); i++)
        if (Editor::PieceClass(canceledMaterialPieces[i]) != "") present.insertLast(canceledMaterialPieces[i]);
    if (!present.isEmpty() && Editor::BeginUndoStep("Clean up canceled Builder Kit edit"))
    {
        DeleteMaterialPieces(present);
        Editor::EndUndoStep();
    }
    for (int i = int(canceledMaterialPieces.length()) - 1; i >= 0; i--)
        if (Editor::PieceClass(canceledMaterialPieces[i]) == "") canceledMaterialPieces.removeAt(i);
    if (canceledMaterialPieces.isEmpty() && canceledMaterialFile == "") canceledMaterialMap = -1;
}

void UpdateLooseReplacement()
{
    array<int>@ selection = Editor::Selection();
    if (!looseCommitted && (!SamePieceSelection(selection, looseExpectedSelection) || looseStartHistory != Editor::HistoryMoves()))
    {
        AbortLooseReplacement(selection, "Selection or undo history changed. The original pieces remain in place.");
        return;
    }
    if (looseCopies.length() < looseOriginals.length())
    {
        if (!(stagingDeconstruct ? StepLooseDeconstruction() : StepLooseGroup()))
        {
            string message = looseStage == 3 && looseFinish != "" ?
                "Ballest could not apply " + looseFinishName + " to every slot. The original pieces remain in place." :
                "Could not verify every piece. The originals remain in place.";
            AbortLooseReplacement(looseOriginals, message);
            return;
        }
        if (looseReplacementActive)
        {
            looseStage++;
            // Keep working copies out of the selection. Rebuilding the whole
            // selection after every export stalls large multi-group repaints.
            array<int> visible;
            if (!stagingDeconstruct)
                visible = looseOriginals.length() <= confirmFinishAbove ? looseOriginals : loosePendingOriginals;
            if (!SamePieceSelection(visible, Editor::Selection())) Editor::Select(visible);
            looseExpectedSelection = Editor::Selection();
            if (stagingDeconstruct && looseCopies.length() % 8 == 0)
                LooseReplacementStatus("Separated " + looseCopies.length() + " of " + looseOriginals.length() + " pieces...");
        }
        return;
    }
    if (stagingDeconstruct && !looseDeconstructVerified)
    {
        LooseReplacementStatus("Checking the separated pieces...");
        looseDeconstructVerified = VerifyLooseDeconstruction();
        if (!looseDeconstructVerified)
            AbortLooseReplacement(looseOriginals, "Could not verify the deconstructed prefab. The original group remains.");
        return;
    }
    if (looseValidationIndex < looseOriginals.length())
    {
        double until = Host::Time() + .005;
        while (looseValidationIndex < looseOriginals.length() && Host::Time() < until)
        {
            uint i = looseValidationIndex;
            MaterialPiece original, copy;
            if (!ReadMaterialPiece(looseOriginals[i], original) || !ReadMaterialPiece(looseCopies[i], copy) ||
                !SameMaterialPose(loosePoses[i], original, 0, 0, 0) ||
                !SameMaterialPose(looseCopyPoses[i], copy, 0, 0, 0))
            {
                AbortLooseReplacement(looseOriginals, "A piece moved or disappeared. No originals were replaced.");
                return;
            }
            looseValidationIndex++;
        }
        return;
    }
    if (!looseCommitted)
    {
        bool step = stagingDeconstruct && Editor::BeginUndoStep("Deconstruct prefab");
        if (stagingDeconstruct && !step)
        {
            AbortLooseReplacement(looseOriginals, "Ballest could not open the deconstruction undo step.");
            return;
        }
        Editor::Select(looseCopies);
        if (!SamePieceSelection(looseCopies, Editor::Selection()) ||
            !Editor::MoveSelection(-looseStageDX, -looseStageDY, -looseStageDZ) || !ReplacementAtTarget())
        {
            AbortLooseReplacement(looseOriginals, "Could not align the replacement. The originals remain in place.");
            if (step) Editor::EndUndoStep();
            return;
        }
        for (uint i = 0; i < looseCopyPoses.length(); i++)
        {
            looseCopyPoses[i].x -= looseStageDX;
            looseCopyPoses[i].y -= looseStageDY;
            looseCopyPoses[i].z -= looseStageDZ;
        }
        DeleteMaterialPieces(looseOriginals);
        if (step) Editor::EndUndoStep();
        looseCommitted = true;
        return;
    }
    if (looseRemainingPieces is null)
    {
        @looseRemainingPieces = Editor::Pieces();
        return;
    }
    array<int> finished = looseCopies;
    Editor::Select(finished);
    // Only the original and replacement IDs matter here. Sorting every
    // map ID uses the host's quadratic primitive-array sort.
    bool committed = true;
    for (uint i = 0; i < looseOriginals.length() && committed; i++)
        committed = looseRemainingPieces.find(looseOriginals[i]) < 0 && looseRemainingPieces.find(finished[i]) >= 0;
    bool restoredOriginals = looseUndoMode == 1;
    for (uint i = 0; i < looseAfter.length() && restoredOriginals; i++)
        restoredOriginals = SameMaterialItemStates(looseUndoOriginal[i], looseAfter[i]);
    bool hasGroups = false;
    uint first = 0;
    for (uint batch = 0; committed && batch < looseGroupSizes.length(); batch++)
    {
        uint count = looseGroupSizes[batch];
        if (count > 1)
        {
            hasGroups = true;
            array<int> group;
            for (uint i = first; i < first + count; i++) group.insertLast(finished[i]);
            RememberPlacedMaterialPrefab(group);
        }
        first += count;
    }
    string message;
    if (!committed || restoredOriginals || looseUndoMode == 2 || stagingDeconstruct)
        ClearMaterialReplacementHistory();
    else
    {
        bool continueHistory = looseContinuesHistory && looseUndoGroupSizes == looseGroupSizes;
        for (uint i = 0; i < looseBefore.length() && continueHistory; i++)
            continueHistory = SameMaterialItemStates(looseUndoAfter[i], looseBefore[i]);
        if (!continueHistory)
            looseUndoOriginal = looseBefore;
        looseUndoBefore = looseUndoMode == 1 ? looseUndoOriginal : looseBefore;
        looseUndoAfter = looseAfter;
        looseUndoGroupSizes = looseGroupSizes;
        undoMaterialOriginal = looseUndoOriginal[0];
        undoMaterialBefore = looseUndoBefore[0];
        TrackMaterialReplacement(finished, looseCopyPoses, looseRemainingPieces);
    }
    if (!committed) message = "The replacement was incomplete. Use the editor's undo history to revert.";
    else if (looseUndoMode == 2) message = "Restored the original finishes.";
    else if (looseUndoMode == 1) message = "Undid the last material replacement.";
    else if (looseNativePaste)
    {
        nativeCopyKnownPieces = looseRemainingPieces;
        message = "Restored copied finishes on " + finished.length() + " pieces.";
    }
    else if (stagingDeconstruct)
    {
        RememberDeconstruction(finished, deconstructGroupName);
        message = "Deconstructed " + finished.length() + " pieces in place." + BuilderUndoHint(2 * finished.length() + 2);
    }
    else message = "Applied " + looseFinishName + " to " + finished.length() + (hasGroups ? " pieces." : " separate pieces.");
    ResetLooseReplacement();
    LooseReplacementStatus(message);
}
