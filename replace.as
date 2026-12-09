class MaterialPiece
{
    string kind;
    double x, y, z;
    double pitch, yaw, roll;
    double sx, sy, sz;
}

array<int> undoMaterialPieces;
array<int> undoMaterialKnownPieces;
array<MaterialPiece> undoMaterialPoses;
string undoMaterialOriginal, undoMaterialBefore, undoMaterialAfter;
int undoMaterialMap, undoMaterialHistory;
bool undoMaterialAvailable;
double nextUndoAvailabilityCheck;
array<string> looseUndoOriginal, looseUndoBefore, looseUndoAfter;
array<uint> looseGroupSizes, looseUndoGroupSizes;
bool looseReplacementActive, looseContinuesHistory;
int looseUndoMode;
array<int> looseOriginals, looseCopies, looseExpectedSelection;
array<MaterialPiece> loosePoses;
array<string> looseBefore, looseAfter;
string looseFinish, looseFinishName, loosePrefabSnapshot;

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

bool ReadMaterialPiece(int id, MaterialPiece@ piece)
{
    piece.kind = Editor::PieceClass(id);
    // Gameplay objects and links to other actors do not survive a prefab round trip.
    return CanReplaceMaterialClass(piece.kind) && Editor::GetLocation(id, piece.x, piece.y, piece.z) &&
           Editor::GetRotation(id, piece.pitch, piece.yaw, piece.roll) &&
           Editor::GetScale(id, piece.sx, piece.sy, piece.sz);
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

string ExportSingleMaterialPiece(const string &in name, int original, const MaterialPiece &in piece)
{
    // The host exports at least two pieces. Borrow a different class for export only, then
    // discard its record. Two identical records let the host place the requested piece.
    array<int>@ mapPieces = Editor::Pieces();
    int helper = -1;
    for (uint i = 0; i < mapPieces.length(); i++)
    {
        string other = Editor::PieceClass(mapPieces[i]);
        if (other == piece.kind || !IsMaterialPieceClass(other) ||
            !SelectExportPair(original, mapPieces[i])) continue;
        helper = mapPieces[i];
        break;
    }
    array<int> originalOnly = {original};
    array<int>@ temporary;
    if (helper < 0)
    {
        string path = "/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/";
        string asset = piece.kind == "BP_Prim_Cube_C" ? "BP_Ramp_Kicker1_Short" : "BP_Prim_Cube";
        array<string> classes = {path + asset + "." + asset + "_C"};
        array<double> transform = {piece.x, piece.y, piece.z, 0, 0, 0, 1, 1, 1};
        @temporary = Editor::SpawnPieces(classes, transform, false);
        if (temporary.length() == 1 && SelectExportPair(original, temporary[0])) helper = temporary[0];
    }
    string reply;
    bool saved = helper >= 0 && Prefabs::Save(name, false, reply);
    if (temporary !is null && temporary.length() != 0)
    {
        DeleteMaterialPieces(temporary);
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
            "Ballest could not save the selected piece for replacement." :
            "Couldn't read the selected piece for replacement.";
        if (reply != "") Log::Info(reply);
        return "";
    }

    string data = Prefabs::Read(name);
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
    FinishTemporaryPrefab(name, "Couldn't isolate the selected piece for replacement.");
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
        string item = "items." + i + ".meshes";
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

void CancelMaterialReplacement(const array<int> &in originals, const array<int> &in spawned,
                               const string &in prefab, const string &in reason)
{
    array<int> discard;
    for (uint i = 0; i < spawned.length(); i++)
        if (originals.find(spawned[i]) < 0) discard.insertLast(spawned[i]);
    if (!discard.isEmpty()) DeleteMaterialPieces(discard);
    array<int>@ remaining = Editor::Pieces();
    for (uint i = 0; i < discard.length(); i++)
        if (remaining.find(discard[i]) >= 0)
        {
            FinishTemporaryPrefab(prefab, reason + " The originals are intact, and some new copies remain.");
            return;
        }
    Editor::Select(originals);
    FinishTemporaryPrefab(prefab, reason + " The originals are still in place.");
}

bool AlignMaterialPieces(const array<int> &in originals, const array<MaterialPiece> &in targets,
                         const array<int> &in spawned)
{
    array<MaterialPiece> copies;
    if (spawned.length() != targets.length() || !ReadReplacementPieces(spawned, copies))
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
    return exactSelection && Editor::MoveSelection(dx, dy, dz) &&
           ReadReplacementPieces(spawned, copies) && SameMaterialLayout(targets, copies, 0, 0, 0);
}

bool CommitMaterialPieces(const array<int> &in originals, const array<int> &in spawned, array<int> &out finished)
{
    array<int> remove = originals;
    finished = spawned;
    if (originals.length() == 1)
    {
        finished.removeLast();
        remove.insertLast(spawned[1]);
    }
    DeleteMaterialPieces(remove);
    array<int>@ remaining = Editor::Pieces();
    Editor::Select(finished);
    for (uint i = 0; i < remove.length(); i++)
        if (remaining.find(remove[i]) >= 0) return false;
    for (uint i = 0; i < finished.length(); i++)
        if (remaining.find(finished[i]) < 0) return false;
    return true;
}

void ReplaceMaterialPieces(const array<int> &in originals, const array<MaterialPiece> &in poses,
                           const array<int> &in spawned, const string &in prefab, const string &in before)
{
    bool sameSelection = CanRestoreOriginalFinish() && originals.length() == undoMaterialPieces.length();
    for (uint i = 0; i < originals.length() && sameSelection; i++)
        sameSelection = undoMaterialPieces.find(originals[i]) >= 0;
    bool continueHistory = sameSelection && SameMaterialItemStates(undoMaterialAfter, before);
    bool single = originals.length() == 1;
    array<MaterialPiece> targets = poses;
    if (single) targets.insertLast(targets[0]);
    string after;
    if (AlignMaterialPieces(originals, targets, spawned)) after = ReadPlacedSnapshot(prefab, spawned.length());
    if (!VerifyPlacedFinish(after, SelectedFinishPath(), spawned.length()))
    {
        CancelMaterialReplacement(originals, spawned, prefab, "Couldn't verify the new positions or finish.");
        return;
    }
    array<int> finished;
    if (!CommitMaterialPieces(originals, spawned, finished))
    {
        ClearMaterialReplacementHistory();
        FinishTemporaryPrefab(prefab, "The replacement was incomplete. Use the editor's undo history to revert.");
        return;
    }
    if (!single && SelectedPlacedMaterialPrefab(originals) >= 0)
        RememberPlacedMaterialPrefab(finished);
    if (!continueHistory) undoMaterialOriginal = before;
    undoMaterialBefore = before;
    looseUndoOriginal.resize(0);
    looseUndoBefore.resize(0);
    looseUndoAfter.resize(0);
    looseUndoGroupSizes.resize(0);
    TrackMaterialReplacement(finished, after);
    string count = single ? "1 piece" : "" + originals.length() + " pieces";
    FinishTemporaryPrefab(prefab, count + " replaced in place with " + SelectedFinishName() + ".");
}

void ClearMaterialReplacementHistory()
{
    undoMaterialOriginal = "";
    undoMaterialBefore = "";
    undoMaterialAfter = "";
    undoMaterialAvailable = false;
    undoMaterialKnownPieces.resize(0);
    looseUndoOriginal.resize(0);
    looseUndoBefore.resize(0);
    looseUndoAfter.resize(0);
}

void RememberMaterialPieceIds(const array<int> &in pieces)
{
    undoMaterialKnownPieces = pieces;
    undoMaterialKnownPieces.sortAsc();
}

bool WasKnownMaterialPiece(int id)
{
    uint lower = 0, upper = undoMaterialKnownPieces.length();
    while (lower < upper)
    {
        uint middle = lower + (upper - lower) / 2;
        if (undoMaterialKnownPieces[middle] < id) lower = middle + 1;
        else upper = middle;
    }
    return lower < undoMaterialKnownPieces.length() && undoMaterialKnownPieces[lower] == id;
}

void TrackMaterialReplacement(const array<int> &in pieces, const string &in after)
{
    if (!ReadReplacementPieces(pieces, undoMaterialPoses))
    {
        ClearMaterialReplacementHistory();
        return;
    }
    undoMaterialMap = Host::MapNumber();
    undoMaterialHistory = Editor::HistoryMoves();
    undoMaterialPieces = pieces;
    undoMaterialAfter = after;
    undoMaterialAvailable = true;
    RememberMaterialPieceIds(Editor::Pieces());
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
    if (!looseUndoOriginal.isEmpty())
    {
        BeginLooseReplacement(undoMaterialPieces, "", "", restoreOriginal ? 2 : 1);
        return;
    }
    string target = restoreOriginal ? undoMaterialOriginal : undoMaterialBefore;
    array<MaterialPiece> current;
    bool samePieces = ReadReplacementPieces(undoMaterialPieces, current);
    for (uint i = 0; i < current.length() && samePieces; i++)
        samePieces = SameMaterialPose(undoMaterialPoses[i], current[i], 0, 0, 0);
    if (!samePieces)
    {
        ClearMaterialReplacementHistory();
        materialStatus.text = "The finished pieces moved or were removed. The map was left as it is.";
        return;
    }

    string prefab = NewMaterialPrefabName(temporaryMaterialPrefix), sample, reply;
    bool single = undoMaterialPieces.length() == 1;
    if (single)
        sample = ExportSingleMaterialPiece(prefab, undoMaterialPieces[0], current[0]);
    else
    {
        Editor::Select(undoMaterialPieces);
        array<int>@ selected = Editor::Selection();
        bool exact = selected.length() == undoMaterialPieces.length();
        for (uint i = 0; i < undoMaterialPieces.length() && exact; i++)
            exact = selected.find(undoMaterialPieces[i]) >= 0;
        if (exact && Prefabs::Save(prefab, false, reply)) sample = Prefabs::Read(prefab);
        else
        {
            materialStatus.text = "Couldn't read the finished pieces to undo the replacement.";
            return;
        }
    }
    if (sample == "")
    {
        if (!single) FinishTemporaryPrefab(prefab, "Couldn't read the finished pieces to undo the replacement.");
        return;
    }
    if (!SameMaterialItemStates(undoMaterialAfter, sample))
    {
        ClearMaterialReplacementHistory();
        FinishTemporaryPrefab(prefab, "The finished pieces were edited. The map was left as it is.");
        return;
    }
    string error = Prefabs::Write(prefab, target);
    if (error != "")
    {
        FinishTemporaryPrefab(prefab, "Couldn't prepare the original pieces.");
        Log::Info(error);
        return;
    }
    array<int>@ spawned = Prefabs::Spawn(prefab, reply);
    array<MaterialPiece> targets = undoMaterialPoses;
    if (single) targets.insertLast(targets[0]);
    string restored;
    if (AlignMaterialPieces(undoMaterialPieces, targets, spawned)) restored = ReadPlacedSnapshot(prefab, spawned.length());
    if (!SameMaterialItemStates(target, restored))
    {
        CancelMaterialReplacement(undoMaterialPieces, spawned, prefab, "Couldn't verify the restored pieces.");
        return;
    }

    array<int> finished;
    bool restoredAll = CommitMaterialPieces(undoMaterialPieces, spawned, finished);
    if (restoredAll && !single && SelectedPlacedMaterialPrefab(undoMaterialPieces) >= 0)
        RememberPlacedMaterialPrefab(finished);
    if (!restoredAll || restoreOriginal || SameMaterialItemStates(undoMaterialOriginal, restored))
        ClearMaterialReplacementHistory();
    else
    {
        undoMaterialBefore = "";
        TrackMaterialReplacement(finished, restored);
    }
    FinishTemporaryPrefab(prefab, restoredAll ? (restoreOriginal ? "Restored the original finish." : "Undid the last material replacement.") :
        "The restore was incomplete. Use the editor's undo history to revert.");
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

bool BeginLooseReplacement(const array<int> &in selection, const string &in finish,
                           const string &in label, int undoMode = 0)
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
    if (finish == "" && undoMode == 0)
    {
        string file = NewMaterialPrefabName(temporaryMaterialPrefix);
        loosePrefabSnapshot = ReadPlacedSnapshot(file, selection.length());
        if (loosePrefabSnapshot == "")
        {
            LooseReplacementStatus("Could not read the placed prefab.");
            return false;
        }
        FinishTemporaryPrefab(file, "");
    }
    looseReplacementActive = true;
    looseExpectedSelection = Editor::Selection();
    LooseReplacementStatus("Preparing " + selection.length() + " pieces...");
    return true;
}

string IsolatePlacedPrefabPiece(uint index, const string &in snapshot)
{
    MaterialPiece pose = loosePoses[index];
    string material = Editor::GetMaterial(looseOriginals[index]);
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
        if (kind.substr(kind.findLast(".") + 1) != pose.kind ||
            finish.substr(finish.findLast(".") + 1) != material) continue;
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

bool PrepareLooseGroup(uint first, uint count)
{
    array<int> originals;
    array<MaterialPiece> targetPoses;
    for (uint i = first; i < first + count; i++)
    {
        MaterialPiece current;
        if (!ReadMaterialPiece(looseOriginals[i], current) ||
            !SameMaterialPose(loosePoses[i], current, 0, 0, 0)) return false;
        originals.insertLast(looseOriginals[i]);
        targetPoses.insertLast(loosePoses[i]);
    }
    bool single = count == 1;
    if (single) targetPoses.insertLast(targetPoses[0]);
    uint batch = looseBefore.length();
    if (looseUndoMode != 0 && (batch >= looseUndoGroupSizes.length() ||
        count != looseUndoGroupSizes[batch])) return false;
    string groupName = single ? "" : Editor::SelectionGroupName();
    string name = NewMaterialPrefabName(temporaryMaterialPrefix);
    string before;
    if (loosePrefabSnapshot != "") before = IsolatePlacedPrefabPiece(first, loosePrefabSnapshot);
    else if (single) before = ExportSingleMaterialPiece(name, originals[0], targetPoses[0]);
    else before = ReadPlacedSnapshot(name, count);
    if (before == "")
    {
        if (!single) FinishTemporaryPrefab(name, "Could not read the selected group.");
        return false;
    }
    string target = before;
    if (looseUndoMode != 0)
    {
        if (!SameMaterialItemStates(looseUndoAfter[batch], before))
        {
            FinishTemporaryPrefab(name, "The finished piece was edited.");
            return false;
        }
        target = looseUndoMode == 2 ? looseUndoOriginal[batch] : looseUndoBefore[batch];
    }
    else if (looseFinish != "")
    {
        int slots;
        target = ReplacePrefabMaterials(before, looseFinish, slots);
    }
    string failure = Prefabs::Write(name, target);
    if (failure != "")
    {
        FinishTemporaryPrefab(name, "Could not prepare the finished copy.");
        return false;
    }
    string reply;
    array<int>@ spawned = Prefabs::Spawn(name, reply);
    string after;
    if (AlignMaterialPieces(originals, targetPoses, spawned) &&
        (groupName == "" || Editor::NameSelectionGroup(groupName)))
        after = ReadPlacedSnapshot(name, targetPoses.length());
    bool verified = looseUndoMode == 0 && looseFinish != "" ? VerifyPlacedFinish(after, looseFinish, targetPoses.length()) :
                                                            SameMaterialItemStates(target, after);
    if (!verified)
    {
        CancelMaterialReplacement(originals, spawned, name, "Could not verify the finished copy.");
        return false;
    }
    if (single)
    {
        array<int> discard = {spawned[1]};
        DeleteMaterialPieces(discard);
        array<int>@ remaining = Editor::Pieces();
        if (remaining.find(spawned[0]) < 0 || remaining.find(spawned[1]) >= 0)
        {
            CancelMaterialReplacement(originals, spawned, name, "Could not remove the temporary reference.");
            return false;
        }
    }
    FinishTemporaryPrefab(name, "");
    looseBefore.insertLast(before);
    looseAfter.insertLast(after);
    looseGroupSizes.insertLast(count);
    for (uint i = 0; i < count; i++) looseCopies.insertLast(spawned[i]);
    return true;
}

void UpdateLooseReplacement()
{
    array<int>@ selection = Editor::Selection();
    if (!SamePieceSelection(selection, looseExpectedSelection))
    {
        if (!looseCopies.isEmpty()) DeleteMaterialPieces(looseCopies);
        Editor::Select(selection);
        ResetLooseReplacement();
        LooseReplacementStatus("Selection changed. The original pieces remain in place.");
        return;
    }
    uint index = looseCopies.length();
    if (index < looseOriginals.length())
    {
        uint count = NextLooseGroup(index);
        if (count == 0 || !PrepareLooseGroup(index, count))
        {
            if (!looseCopies.isEmpty()) DeleteMaterialPieces(looseCopies);
            Editor::Select(looseOriginals);
            ResetLooseReplacement();
            LooseReplacementStatus("Could not verify every piece. The originals remain in place.");
            return;
        }
        looseExpectedSelection = Editor::Selection();
        return;
    }

    array<MaterialPiece> originals, copies;
    if (!ReadReplacementPieces(looseOriginals, originals) || !ReadReplacementPieces(looseCopies, copies) ||
        !SameMaterialLayout(loosePoses, originals, 0, 0, 0) || !SameMaterialLayout(loosePoses, copies, 0, 0, 0))
    {
        DeleteMaterialPieces(looseCopies);
        Editor::Select(looseOriginals);
        ResetLooseReplacement();
        LooseReplacementStatus("A piece moved or disappeared. No originals were replaced.");
        return;
    }
    bool restoredOriginals = looseUndoMode == 1;
    for (uint i = 0; i < looseAfter.length() && restoredOriginals; i++)
        restoredOriginals = SameMaterialItemStates(looseUndoOriginal[i], looseAfter[i]);
    array<int> finished;
    bool committed = CommitMaterialPieces(looseOriginals, looseCopies, finished);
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
    if (!committed || restoredOriginals || looseUndoMode == 2 || (looseFinish == "" && looseUndoMode == 0))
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
        TrackMaterialReplacement(finished, looseUndoAfter[0]);
    }
    if (!committed) message = "The replacement was incomplete. Use the editor's undo history to revert.";
    else if (looseUndoMode == 2) message = "Restored the original finishes.";
    else if (looseUndoMode == 1) message = "Undid the last material replacement.";
    else if (looseFinish == "") message = "Deconstructed " + finished.length() + " pieces in place.";
    else message = "Applied " + looseFinishName + " to " + finished.length() + (hasGroups ? " pieces." : " separate pieces.");
    ResetLooseReplacement();
    LooseReplacementStatus(message);
}
