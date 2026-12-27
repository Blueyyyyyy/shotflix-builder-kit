const uint nativeFinishSelectionLimit = 100;

class CopiedFinish
{
    MaterialPiece pose;
    string path;
}

array<CopiedFinish> nativeFinishClipboard;
array<int> nativeCopyKnownPieces, nativePasteIds;
array<string> nativePasteFinishes;
array<string> nativeCatalogNames, nativeCatalogPaths;
int nativeCopyMap = -1;
double nativePasteUntil;

string CatalogPathForName(const string &in name)
{
    if (name == "") return "";
    int at = nativeCatalogNames.find(name);
    if (at >= 0) return nativeCatalogPaths[at];
    string match;
    for (uint i = 0; i < materialFinishes.length(); i++)
    {
        const MaterialFinish@ finish = materialFinishes[i];
        if (!finish.appliesToPieces) continue;
        string path = finish.path;
        int dot = path.findLast(".");
        if (dot < 0 || path.length() != uint(dot + 1) + name.length() || path.substr(dot + 1) != name) continue;
        if (match != "" && match != path)
        {
            match = "";
            break;
        }
        match = path;
    }
    nativeCatalogNames.insertLast(name);
    nativeCatalogPaths.insertLast(match);
    return match;
}

string CopiedMaterialPath(int id)
{
    string name = Editor::GetMaterial(id, 0);
    string path = CatalogPathForName(name);
    if (name == "M_Glass" && Editor::PieceClass(id) == "MP_FlatGlassPlane_C")
        path = "/Game/Art/Materials/Masters/M_Glass.M_Glass";
    if (path == "") return "";
    // Builder Kit catalog finishes cover the piece's material slots together.
    for (int slot = 1; slot < 64; slot++)
    {
        string current = Editor::GetMaterial(id, slot);
        if (current == "") break;
        if (current != name) return "";
    }
    return path;
}

void CaptureNativeFinishClipboard()
{
    nativeFinishClipboard.resize(0);
    nativePasteUntil = 0;
    array<int>@ selection = Editor::Selection();
    if (selection.isEmpty() || selection.length() > nativeFinishSelectionLimit) return;
    bool hasFinish = false;
    for (uint i = 0; i < selection.length(); i++)
    {
        CopiedFinish piece;
        if (!ReadMaterialPiece(selection[i], piece.pose))
        {
            nativeFinishClipboard.resize(0);
            return;
        }
        piece.path = CopiedMaterialPath(selection[i]);
        hasFinish = hasFinish || piece.path != "";
        nativeFinishClipboard.insertLast(piece);
    }
    if (!hasFinish)
    {
        nativeFinishClipboard.resize(0);
        return;
    }
    nativeCopyKnownPieces = Editor::Pieces();
    nativeCopyMap = Host::MapNumber();
}

bool MatchNativeMaterialPaste(const array<int> &in selected)
{
    uint count = nativeFinishClipboard.length();
    if (count == 0 || selected.length() != count) return false;

    array<MaterialPiece> pasted;
    double dx = 0, dy = 0, dz = 0;
    for (uint i = 0; i < count; i++)
    {
        MaterialPiece pose;
        if (nativeCopyKnownPieces.find(selected[i]) >= 0 || !ReadMaterialPiece(selected[i], pose)) return false;
        pasted.insertLast(pose);
        dx += nativeFinishClipboard[i].pose.x - pose.x;
        dy += nativeFinishClipboard[i].pose.y - pose.y;
        dz += nativeFinishClipboard[i].pose.z - pose.z;
    }
    dx /= count;
    dy /= count;
    dz /= count;
    array<bool> used(count);
    array<string> paths;
    bool missing = false;
    for (uint i = 0; i < count; i++)
    {
        int found = -1;
        string finish;
        for (uint j = 0; j < count; j++)
        {
            if (used[j] || !SameMaterialPose(nativeFinishClipboard[j].pose, pasted[i], dx, dy, dz)) continue;
            if (found >= 0 && finish != nativeFinishClipboard[j].path) return false;
            found = int(j);
            finish = nativeFinishClipboard[j].path;
        }
        if (found < 0) return false;
        used[found] = true;
        paths.insertLast(finish);
        if (finish != "" && CopiedMaterialPath(selected[i]) != finish) missing = true;
    }
    nativeCopyKnownPieces = Editor::Pieces();
    nativePasteUntil = 0;

    if (!missing) return false;
    nativePasteIds = selected;
    nativePasteFinishes = paths;
    return true;
}

bool NativeCopyOrPasteAllowed()
{
    return !Plugins::ManagerShown() && !Editor::Typing() &&
           (!kitOpen || !kit.hovered) && !Input::Down(Input::Key(18)) && !Input::Down(Input::Key(16)) &&
           Input::Down(Input::Key(17));
}

void ObserveNativeMaterialPaste(bool editing)
{
    ObserveGroupPaste(CanChangeMaterials(editing) && !looseReplacementActive);
    if (!pasteSource.isEmpty() && pasteMap == Host::MapNumber()) return;
    if (!CanChangeMaterials(editing))
    {
        nativePasteUntil = 0;
        return;
    }
    if (!looseReplacementActive && NativeCopyOrPasteAllowed() && Input::Pressed(Input::Key(67)))
        CaptureNativeFinishClipboard();
    if (nativeCopyMap != Host::MapNumber() || nativeFinishClipboard.isEmpty()) return;
    if (NativeCopyOrPasteAllowed() && Input::Pressed(Input::Key(86)))
        nativePasteUntil = Host::Time() + 2.5;
    if (looseReplacementActive || nativePasteUntil < Host::Time()) return;
    array<int>@ selected = Editor::Selection();
    if (MatchNativeMaterialPaste(selected))
        BeginLooseReplacement(selected, "", "", 0, true);
}

string NativePasteFinishFor(int id)
{
    int at = nativePasteIds.find(id);
    return at < 0 ? "" : nativePasteFinishes[at];
}

SeamVector NativePrefabVector(const string &in data, const string &in field, double fallback = 0)
{
    return SeamVector(Json::Number(data, field + ".0", fallback), Json::Number(data, field + ".1", fallback),
                      Json::Number(data, field + ".2", fallback));
}

string ApplyPastedFinishToItem(const string &in item, const string &in finish)
{
    if (finish == "") return item;
    int slots;
    string updated = ReplacePrefabMaterials("{\"items\":[" + item + "]}", finish, slots);
    if (updated == "" || slots == 0) return "";
    int start = updated.findFirst("{", updated.findFirst("["));
    int end = start < 0 ? -1 : MaterialItemEnd(updated, start);
    return end < 0 ? "" : updated.substr(start, end - start + 1);
}

string RestorePastedMaterialSnapshot(const string &in source)
{
    uint count = loosePendingOriginals.length();
    if (count == 0) return "";
    string common = NativePasteFinishFor(loosePendingOriginals[0]);
    bool uniform = true;
    for (uint i = 1; uniform && i < count; i++)
        uniform = NativePasteFinishFor(loosePendingOriginals[i]) == common;
    if (uniform)
    {
        if (common == "") return source;
        int slots;
        return ReplacePrefabMaterials(source, common, slots);
    }

    int cursor = source.findFirst("[", source.findFirst("\"items\"")) + 1;
    if (cursor <= 0 || Json::Count(source, "items") != int(count)) return "";
    string prefix = source.substr(0, cursor);
    SeamVector rotation = NativePrefabVector(source, "group.rotation");
    SeamVector scale = NativePrefabVector(source, "group.scale", 1);
    MaterialPiece group;
    group.pitch = rotation.x; group.yaw = rotation.y; group.roll = rotation.z;
    SeamFrame frame = PieceSeamFrame(group);
    array<string> items, kinds;
    array<SeamVector> centers;
    SeamVector localMean, worldMean;
    for (uint i = 0; i < count; i++)
    {
        int start = source.findFirst("{", cursor);
        int end = start < 0 ? -1 : MaterialItemEnd(source, start);
        if (end < 0) return "";
        cursor = end + 1;
        string item = source.substr(start, end - start + 1);
        items.insertLast(item);
        string kind = Json::String(item, "class");
        kinds.insertLast(kind.substr(kind.findLast(".") + 1));
        SeamVector offset = NativePrefabVector(item, "transform.location");
        SeamVector center = frame.Rotate(SeamVector(offset.x * scale.x, offset.y * scale.y, offset.z * scale.z));
        centers.insertLast(center);
        localMean = localMean + center;
        worldMean = worldMean + SeamOrigin(loosePendingPoses[i]);
    }

    SeamVector shift = (worldMean - localMean) * (1.0 / count);
    array<bool> used(count);
    string output = prefix;
    for (uint i = 0; i < count; i++)
    {
        int found = -1;
        string finish;
        for (uint j = 0; j < count; j++)
        {
            if (used[j] || loosePendingPoses[j].kind != kinds[i] ||
                (centers[i] + shift - SeamOrigin(loosePendingPoses[j])).Size() > .15) continue;
            string candidate = NativePasteFinishFor(loosePendingOriginals[j]);
            if (found >= 0 && candidate != finish) return "";
            found = int(j);
            finish = candidate;
        }
        if (found < 0) return "";
        used[found] = true;
        string item = ApplyPastedFinishToItem(items[i], finish);
        if (item == "") return "";
        if (i > 0) output += ",";
        output += item;
    }
    return output + source.substr(cursor);
}

bool VerifyNativePastedFinishes(const string &in target, const string &in placed)
{
    if (SameMaterialItemStates(target, placed)) return true;
    // The game can regenerate palette paint metadata. The recorded finish
    // paths and all other saved properties must still match.
    string a = ClearPrefabPaint(target), b = ClearPrefabPaint(placed);
    return a != "" && b != "" && SameMaterialItemStates(CompactMaterialJson(a), CompactMaterialJson(b));
}


string CompactMaterialJson(const string &in json)
{
    string clean;
    bool quoted = false;
    bool escaped = false;
    for (uint i = 0; i < json.length(); i++)
    {
        uint8 ch = json[i];
        if (quoted || (ch != 32 && ch != 9 && ch != 10 && ch != 13))
            clean += json.substr(i, 1);
        if (escaped) escaped = false;
        else if (quoted && ch == 92) escaped = true;
        else if (ch == 34) quoted = !quoted;
    }
    return clean;
}

array<int> pasteSource, beforePaste;
array<MaterialPiece> pastePoses;
int pasteMap = -1;
double pasteUntil, pasteOffset;

string pasteSnapshot, pasteFile;
array<int> pasteOriginal, pasteReplacement;
int pastePhase;
double pasteShift;

void FinishPasteRepair(bool success)
{
    if (!success && !pasteReplacement.isEmpty()) DeleteMaterialPieces(pasteReplacement);
    if (!success) Editor::Select(pasteOriginal);
    FinishTemporaryPrefab(pasteFile, "");
    pastePhase = 0;
    pasteReplacement.resize(0);
}

void UpdatePasteRepair()
{
    string reply;
    if ((pastePhase <= 2 && !SamePieceSelection(pasteOriginal, Editor::Selection())) ||
        (pastePhase >= 3 && !SamePieceSelection(pasteReplacement, Editor::Selection())))
    {
        if (!pasteReplacement.isEmpty()) DeleteMaterialPieces(pasteReplacement);
        FinishPasteRepair(true);
        return;
    }
    if (pastePhase == 1)
    {
        string pasted = ReadPlacedSnapshot(pasteFile, pasteOriginal.length());
        if (pasted == "" || SameMaterialItemStates(pasteSnapshot, pasted))
        {
            if (pasted != "" && Editor::MoveSelection(0, pasteShift, 0)) pasteOffset = pasteShift;
            FinishPasteRepair(true);
            return;
        }
        if (Prefabs::Write(pasteFile, pasteSnapshot) != "")
        {
            FinishPasteRepair(false);
            return;
        }
        pastePhase = 2;
        return;
    }
    if (pastePhase == 2)
    {
        pasteReplacement = Prefabs::Spawn(pasteFile, reply);
        if (pasteReplacement.length() != pasteOriginal.length())
        {
            FinishPasteRepair(false);
            return;
        }
        pastePhase = 3;
        return;
    }
    if (pastePhase == 3)
    {
        array<MaterialPiece> poses;
        if (!ReadPrefabCopyPoses(pasteReplacement, poses))
        {
            FinishPasteRepair(false);
            return;
        }
        double dx = 0, dy = 0, dz = 0;
        for (uint i = 0; i < poses.length(); i++)
        {
            dx += pastePoses[i].x - poses[i].x;
            dy += pastePoses[i].y - poses[i].y;
            dz += pastePoses[i].z - poses[i].z;
        }
        double count = poses.length();
        if (!Editor::MoveSelection(dx / count, dy / count + pasteShift, dz / count))
        {
            FinishPasteRepair(false);
            return;
        }
        pastePhase = 4;
        return;
    }
    array<MaterialPiece> aligned;
    if (!ReadPrefabCopyPoses(pasteReplacement, aligned) ||
        !SameMaterialLayout(pastePoses, aligned, 0, -pasteShift, 0) ||
        !SameMaterialItemStates(pasteSnapshot, ReadPlacedSnapshot(pasteFile, aligned.length())))
    {
        FinishPasteRepair(false);
        return;
    }
    DeleteMaterialPieces(pasteOriginal);
    Editor::Select(pasteReplacement);
    pasteOffset = pasteShift;
    FinishPasteRepair(true);
}

void ObserveGroupPaste(bool editing)
{
    if (pastePhase != 0)
    {
        if (editing && pasteMap == Host::MapNumber()) UpdatePasteRepair();
        else
        {
            if (pasteMap == Host::MapNumber() && Editor::IsOpen() && !pasteReplacement.isEmpty())
                DeleteMaterialPieces(pasteReplacement);
            FinishTemporaryPrefab(pasteFile, "");
            pastePhase = 0;
            pasteReplacement.resize(0);
        }
        return;
    }
    if (!editing || Plugins::ManagerShown() || Editor::Typing() || (kitOpen && kit.hovered))
    {
        pasteUntil = 0;
        if (!editing) pasteSource.resize(0);
        return;
    }
    bool ctrl = Input::Down(Input::Key(17)) && !Input::Down(Input::Key(16)) && !Input::Down(Input::Key(18));
    if (ctrl && Input::Pressed(Input::Key(67)))
    {
        pasteSnapshot = "";
        pasteUntil = pasteOffset = 0;
        pasteSource = Editor::Selection();
        pasteMap = Host::MapNumber();
        if (pasteSource.length() < 2 || pasteSource.length() > 100 || Editor::SelectionGroupName() == "")
            pasteSource.resize(0);
        pastePoses.resize(pasteSource.length());
        for (uint i = 0; i < pasteSource.length(); i++)
            if (!ReadPiecePose(pasteSource[i], pastePoses[i]))
            {
                pasteSource.resize(0);
                return;
            }
        if (!pasteSource.isEmpty())
        {
            string file = NewMaterialPrefabName(temporaryMaterialPrefix);
            pasteSnapshot = ReadPlacedSnapshot(file, pasteSource.length());
            FinishTemporaryPrefab(file, "");
        }
    }
    if (pasteSource.isEmpty() || pasteMap != Host::MapNumber()) return;
    if (ctrl && Input::Pressed(Input::Key(86)))
    {
        beforePaste = Editor::Selection();
        pasteUntil = Host::Time() + 2.5;
    }
    if (pasteUntil <= Host::Time()) return;
    // Resolve dormant actors before reading a newly pasted group.
    Editor::Pieces();
    array<int>@ selected = Editor::Selection();
    if (selected.length() != pasteSource.length() || Editor::SelectionGroupName() == "") return;
    array<MaterialPiece> copies(selected.length());
    for (uint i = 0; i < selected.length(); i++)
    {
        MaterialPiece source;
        if (beforePaste.find(selected[i]) >= 0 || beforePaste.find(selected[i]) >= 0 || pasteSource.find(selected[i]) >= 0 || !ReadPiecePose(selected[i], copies[i]) ||
            !ReadPiecePose(pasteSource[i], source) || !SameMaterialPose(pastePoses[i], source, 0, 0, 0)) return;
    }
    pasteUntil = 0;
    // A rotated, non-uniformly scaled group can drift on native paste.
    // Confirm every member's class and proximity before repairing it.
    array<bool> matched(copies.length());
    for (uint i = 0; i < copies.length(); i++)
    {
        bool found = false;
        for (uint j = 0; j < copies.length(); j++)
        {
            if (matched[j] || copies[i].kind != pastePoses[j].kind ||
                Math::abs(copies[i].x - pastePoses[j].x) > 150 ||
                Math::abs(copies[i].y - pastePoses[j].y) > 150 ||
                Math::abs(copies[i].z - pastePoses[j].z) > 150) continue;
            matched[j] = found = true;
            break;
        }
        if (!found) return;
    }
    double left = 1e12, right = -1e12;
    for (uint i = 0; i < selected.length(); i++)
    {
        BoxPieceBounds bounds(selected[i]);
        double radius = 0;
        for (uint axis = 0; axis < 3; axis++)
            radius += Math::abs(bounds.worldAxes[axis * 3 + 1]) * bounds.halfSize[axis];
        if (radius <= 0)
        {
            // Older pieces can lack catalog bounds.
            bounds.y = copies[i].y;
            double longest = Math::abs(copies[i].sx);
            if (Math::abs(copies[i].sy) > longest) longest = Math::abs(copies[i].sy);
            if (Math::abs(copies[i].sz) > longest) longest = Math::abs(copies[i].sz);
            radius = 500 * longest;
        }
        if (bounds.y - radius < left) left = bounds.y - radius;
        if (bounds.y + radius > right) right = bounds.y + radius;
    }
    double spacing = pasteOffset + right - left + 100;
    if (pasteSnapshot == "")
    {
        if (Editor::MoveSelection(0, spacing, 0)) pasteOffset = spacing;
        return;
    }
    pasteOriginal = selected;
    pasteShift = spacing;
    pasteFile = NewMaterialPrefabName(temporaryMaterialPrefix);
    pastePhase = 1;
}
