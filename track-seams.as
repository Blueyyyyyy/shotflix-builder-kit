const double seamRadians = 0.017453292519943295;

class SeamVector
{
    double x, y, z;

    SeamVector() {}
    SeamVector(double x, double y, double z)
    {
        this.x = x;
        this.y = y;
        this.z = z;
    }

    SeamVector opAdd(const SeamVector &in v) const { return SeamVector(x + v.x, y + v.y, z + v.z); }
    SeamVector opSub(const SeamVector &in v) const { return SeamVector(x - v.x, y - v.y, z - v.z); }
    SeamVector opMul(double s) const { return SeamVector(x * s, y * s, z * s); }
    double Dot(const SeamVector &in v) const { return x * v.x + y * v.y + z * v.z; }
    double Size() const { return Math::sqrt(Dot(this)); }
    SeamVector Unit() const
    {
        double length = Size();
        return length > .00000001 ? this * (1 / length) : SeamVector();
    }
    SeamVector Cross(const SeamVector &in v) const
    {
        return SeamVector(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x);
    }
}

class SeamFrame
{
    SeamVector forward, right, up;

    SeamFrame() {}
    SeamFrame(const SeamVector &in outward, const SeamVector &in across)
    {
        SeamVector direction = outward.Size() > .00000001 ? outward.Unit() : SeamVector(1, 0, 0);
        right = across.Unit();
        up = direction.Cross(right).Unit();
        if (up.Size() < .00000001)
        {
            SeamVector reference = Math::abs(direction.z) < .9 ? SeamVector(0, 0, 1) : SeamVector(1, 0, 0);
            right = reference.Cross(direction).Unit();
            up = direction.Cross(right).Unit();
        }
        forward = right.Cross(up);
    }

    SeamVector Rotate(const SeamVector &in v) const { return forward * v.x + right * v.y + up * v.z; }
    SeamVector Unrotate(const SeamVector &in v) const { return SeamVector(v.Dot(forward), v.Dot(right), v.Dot(up)); }
}

SeamFrame PieceSeamFrame(const MaterialPiece &in p)
{
    double pitch = p.pitch * seamRadians, yaw = p.yaw * seamRadians, roll = p.roll * seamRadians;
    double cp = Math::cos(pitch), sp = Math::sin(pitch), cy = Math::cos(yaw), sy = Math::sin(yaw);
    double cr = Math::cos(roll), sr = Math::sin(roll);
    return SeamFrame(SeamVector(cp * cy, cp * sy, sp),
                     SeamVector(sr * sp * cy - cr * sy, sr * sp * sy + cr * cy, -sr * cp));
}

void SetSeamRotation(MaterialPiece &out pose, const SeamFrame &in frame, const MaterialPiece &in source)
{
    pose = source;
    double flat = Math::sqrt(frame.forward.x * frame.forward.x + frame.forward.y * frame.forward.y);
    pose.pitch = Math::atan2(frame.forward.z, flat) / seamRadians;
    pose.yaw = flat > 0.000001 ? Math::atan2(frame.forward.y, frame.forward.x) / seamRadians :
                               Math::atan2(-frame.right.x, frame.right.y) / seamRadians;
    pose.roll = flat > 0.000001 ? Math::atan2(-frame.right.z, frame.up.z) / seamRadians : 0;
}

SeamVector ScaleSeamVector(const MaterialPiece &in p, const SeamVector &in v)
{
    return SeamVector(v.x * p.sx, v.y * p.sy, v.z * p.sz);
}

SeamVector SeamOrigin(const MaterialPiece &in p) { return SeamVector(p.x, p.y, p.z); }

class TrackJoint
{
    SeamVector edge, outward, across;
    double width, height;

    TrackJoint() {}
    TrackJoint(const SeamVector &in location, double pitch, double yaw, double width, double height)
    {
        edge = location;
        pitch *= seamRadians;
        yaw *= seamRadians;
        outward = SeamVector(Math::cos(pitch) * Math::cos(yaw), Math::cos(pitch) * Math::sin(yaw), Math::sin(pitch));
        across = SeamVector(-Math::sin(yaw), Math::cos(yaw), 0);
        this.width = width;
        this.height = height;
    }
}

class TrackPart
{
    string path, kind;
    int profile;
    TrackJoint first, second;
    array<TrackJoint> extra;
    array<SeamVector> centerline, centerlineAcross;
    int curveSource = -1, extensionSource = -1;
    string curveData, extensionFinish;
    double curveBottom, curveTop, curveWidth;
    bool terminal, closed;
    double arcRadius, arcHeight, arcSweep;

    TrackPart() {}
    TrackPart(const string &in name, int profile, const TrackJoint &in first, const TrackJoint &in second)
    {
        kind = name + "_C";
        path = "/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/" +
               name + "." + name + "_C";
        this.profile = profile;
        this.first = first;
        this.second = second;
    }

    int EndCount() const { return closed ? 0 : (terminal ? 1 : 2 + int(extra.length())); }

    TrackJoint End(int index) const
    {
        if (index == 0) return first;
        if (index == 1) return second;
        return extra[index - 2];
    }
}

array<TrackPart> trackParts;

bool GetTrackPart(const string &in kind, TrackPart &out part)
{
    for (uint i = 0; i < trackParts.length(); i++)
    {
        if (trackParts[i].kind != kind) continue;
        part = trackParts[i];
        return true;
    }
    return false;
}

void AddCatalogTrackPart(const string &in path, int profile, const array<TrackJoint> &in joints,
                         double arcRadius = 0, double arcHeight = 0, double arcSweep = 0)
{
    TrackPart part;
    part.path = path;
    part.kind = path.substr(path.findLast(".") + 1);
    part.profile = profile;
    part.first = joints[0];
    part.terminal = joints.length() == 1;
    part.second = part.terminal ? joints[0] : joints[1];
    for (uint i = 2; i < joints.length(); i++) part.extra.insertLast(joints[i]);
    part.arcRadius = arcRadius;
    part.arcHeight = arcHeight;
    part.arcSweep = arcSweep;
    trackParts.insertLast(part);
}

void SetTrackCenterline(const string &in kind, const array<SeamVector> &in points)
{
    for (uint i = 0; i < trackParts.length(); i++)
        if (trackParts[i].kind == kind) trackParts[i].centerline = points;
}

void AddDeckPart(const string &in name, double x1, double z1, double p1, double x2, double z2, double p2)
{
    trackParts.insertLast(TrackPart(name, 0,
        TrackJoint(SeamVector(x1, 0, z1), p1, 180, 500, 100),
        TrackJoint(SeamVector(x2, 0, z2), p2, 0, 500, 100)));
}

void AddCurvePart(const string &in name, double x, double y, double outwardLeft, double outwardRight)
{
    trackParts.insertLast(TrackPart(name, 0,
        TrackJoint(SeamVector(-x, y, 100), 0, outwardLeft, 500, 100),
        TrackJoint(SeamVector(x, y, 100), 0, outwardRight, 500, 100)));
}

void AddHalfPipePart(const string &in name, double radius)
{
    trackParts.insertLast(TrackPart(name, 1,
        TrackJoint(SeamVector(0, -250, 100), 0, -90, 2 * (radius - 100), 100),
        TrackJoint(SeamVector(0, 250, 100), 0, 90, 2 * (radius - 100), 100)));
}

void AddBevelDeck(const string &in name, const string &in folder, double y, double top,
                  double width, double depth)
{
    TrackPart part(name, 0,
        TrackJoint(SeamVector(-500, y, top), 0, 180, width, depth),
        TrackJoint(SeamVector(500, y, top), 0, 0, width, depth));
    part.path = "/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/" + folder +
                "/" + name + "." + part.kind;
    trackParts.insertLast(part);
}

void BuildTrackJoints()
{
    // Centers and angles of the riding edges, measured on the mesh end caps.
    AddDeckPart("BP_Track_Short1", -250, 100, 0, 250, 100, 0);
    AddDeckPart("BP_Track_Mid1", -500, 100, 0, 500, 100, 0);
    AddDeckPart("BP_Track_Long1", -500, 100, 0, 500, 100, 0);
    AddBevelDeck("Bevel_Full_Straight", "Normal/FullDepth", 0, 117.5, 370.22, 235);
    AddBevelDeck("Bevel_Half_CornerStraight", "Normal/HalfDepth", -32.445, 62.5, 185.11, 125);
    AddBevelDeck("Bevel_Half_Straight", "Normal/HalfDepth", 0, 62.5, 370.22, 125);
    AddBevelDeck("Bevel_Tall_CornerStraight", "Tall", -32.445, 62.5, 185.11, 125);
    AddBevelDeck("Bevel_Tall_StraightPlatform", "Tall", 0, 117.5, 370.22, 235);
    AddBevelDeck("Bevel_Tall_SheerStraight", "Tall", 0, 0, 370.22, 125);
    AddBevelDeck("Bevel_Tall_StraightWall", "Tall", 0, 117.5, 370.22, 235);
    // The tiny curve's ends share the same X and lie on opposite sides of Y.
    trackParts.insertLast(TrackPart("BP_Track_Curve_Tiny1", 0,
        TrackJoint(SeamVector(93.23, -225.08, 100), 0, -45, 500, 100),
        TrackJoint(SeamVector(93.23, 225.08, 100), 0, 45, 500, 100)));
    AddCurvePart("BP_Track_Curve1", 450.155, 186.46, -135, -45);
    AddCurvePart("BP_Track_Curve_Large1", 900.315, -372.925, -135, -45);
    AddDeckPart("BP_Ramp_Curve_Short1", -224.49, 144.65, 22.5, 224.49, 144.65, 22.5);
    AddDeckPart("BP_Ramp_Curve1", -468.11, 193.11, 22.5, 468.11, 193.11, 22.5);
    AddDeckPart("BP_Ramp_Curve_Long1", -955.36, 290.03, 22.5, 955.36, 290.03, 22.5);
    AddDeckPart("BP_Ramp_Curve_Short2", -189.72, 178.59, 45, 189.72, 178.59, 45);
    AddDeckPart("BP_Ramp_Curve2", -414.80, 271.82, 45, 414.80, 271.82, 45);
    AddDeckPart("BP_Ramp_Curve_Long2", -864.96, 458.28, 45, 864.96, 458.28, 45);
    AddDeckPart("BP_Ramp_Kicker1_Short", -250, 100, 0, 189.72, 178.59, 45);
    AddDeckPart("BP_Ramp_Kicker1", -500, 100, 0, 414.80, 271.82, 45);
    AddDeckPart("BP_Ramp_Kicker2_Short", -250, 100, 0, 109.15, 209.15, 90);
    AddDeckPart("BP_Ramp_Kicker2", -500, 100, 0, 268.31, 368.31, 90);
    AddHalfPipePart("BP_Pipe_Half_Tiny1", 209.15);
    AddHalfPipePart("BP_Pipe_Half1", 368.31);
    AddHalfPipePart("BP_Pipe_Half_Large1", 686.62);
    trackParts.insertLast(TrackPart("BP_Pipe_Quarter_Straight", 2,
        TrackJoint(SeamVector(-1000, -250, 100), 0, 180, 368.31, 268.31),
        TrackJoint(SeamVector(0, -250, 100), 0, 0, 368.31, 268.31)));
    trackParts.insertLast(TrackPart("BP_Pipe_Quarter_Large", 2,
        TrackJoint(SeamVector(-770.099, -568.986, 100), 0, -135, 368.31, 268.31),
        TrackJoint(SeamVector(770.099, -568.986, 100), 0, -45, 368.31, 268.31)));
    trackParts.insertLast(TrackPart("BP_Pipe_Quarter_Small", 2,
        TrackJoint(SeamVector(0, -250, 100), 0, 0, 268.488, 168.488),
        TrackJoint(SeamVector(-427.465, -677.465, 100), 0, -90, 268.488, 168.488)));
    BuildAdditionalTrackJoints();
    BuildTubeJoints();
    BuildWedgeJoints();
}

bool FitCurveBank(const MaterialPiece &in deck, const MaterialPiece &in pipe, MaterialPiece &out result)
{
    if (deck.kind != "BP_Track_Curve_Large1_C" || pipe.kind != "BP_Pipe_Quarter_Large_C") return false;
    result = pipe;
    result.pitch = deck.pitch;
    result.yaw = deck.yaw;
    result.roll = deck.roll;
    // Align the bank's lower riding edge to the deck's outer arc, not to its centerline.
    // Both arcs use the same angular interval but have different local circle centers.
    const double radiusRatio = 1523.24 / 1089.085;
    result.sx = deck.sx * radiusRatio;
    result.sy = deck.sy * radiusRatio;
    SeamVector offset(0, -1273.24 * deck.sy + 1339.085 * result.sy, 100 * (deck.sz - result.sz));
    SeamVector point = SeamOrigin(deck) + PieceSeamFrame(deck).Rotate(offset);
    result.x = point.x;
    result.y = point.y;
    result.z = point.z;
    return result.sx <= 50 && result.sy <= 50;
}

bool ReadTrackPart(int id, MaterialPiece &out pose, TrackPart &out part)
{
    pose.kind = Editor::PieceClass(id);
    bool curve = pose.kind == "BP_Spline_C";
    if (!curve && !GetTrackPart(pose.kind, part)) return false;
    if (!Editor::GetLocation(id, pose.x, pose.y, pose.z) ||
        !Editor::GetRotation(id, pose.pitch, pose.yaw, pose.roll) ||
        !Editor::GetScale(id, pose.sx, pose.sy, pose.sz) || !ValidTrackScale(pose)) return false;
    return !curve || ReadTrackGeometry(id, pose, part);
}

SeamFrame ScaledSeamFrame(const MaterialPiece &in pose, const TrackJoint &in joint)
{
    return SeamFrame(ScaleSeamVector(pose, joint.outward), ScaleSeamVector(pose, joint.across));
}

SeamFrame WorldSeamFrame(const MaterialPiece &in pose, const TrackJoint &in joint)
{
    SeamFrame piece = PieceSeamFrame(pose);
    SeamFrame scaled = ScaledSeamFrame(pose, joint);
    return SeamFrame(piece.Rotate(scaled.forward), piece.Rotate(scaled.right));
}

SeamVector WorldSeamPoint(const MaterialPiece &in pose, const TrackJoint &in joint)
{
    return SeamOrigin(pose) + PieceSeamFrame(pose).Rotate(ScaleSeamVector(pose, joint.edge));
}

double JointWidth(const MaterialPiece &in pose, const TrackJoint &in joint)
{
    return joint.width * ScaleSeamVector(pose, joint.across).Size();
}

double JointHeight(const MaterialPiece &in pose, const TrackJoint &in joint)
{
    // The surface normal transforms by the inverse transpose under nonuniform scale.
    SeamVector normal = joint.outward.Cross(joint.across).Unit();
    return joint.height / SeamVector(normal.x / pose.sx, normal.y / pose.sy, normal.z / pose.sz).Size();
}

bool ValidTrackScale(const MaterialPiece &in pose)
{
    return pose.sx >= .01 && pose.sy >= .01 && pose.sz >= .01 &&
           pose.sx <= 50 && pose.sy <= 50 && pose.sz <= 50;
}

bool FitTrackScale(const MaterialPiece &in anchor, const TrackJoint &in target,
                   const TrackJoint &in entry, MaterialPiece &inout result)
{
    double width = JointWidth(anchor, target);
    double current = JointWidth(result, entry);
    if (width < .001 || current < .001 || entry.height < .001) return false;

    // Lock the width first. Solve depth only on an axis that does not contribute to width.
    array<double> across = {entry.across.x, entry.across.y, entry.across.z};
    array<double> scales = {result.sx, result.sy, result.sz};
    for (uint i = 0; i < scales.length(); i++)
        if (Math::abs(across[i]) > .000001) scales[i] *= width / current;
    SeamVector normal = entry.outward.Cross(entry.across).Unit();
    array<double> depth = {normal.x, normal.y, normal.z};
    double targetHeight = JointHeight(anchor, target);
    if (targetHeight < .001) return false;
    double reciprocal = entry.height / targetHeight;
    double locked = 0, freeDepth = 0;
    for (uint i = 0; i < 3; i++)
    {
        double square = depth[i] * depth[i] / (scales[i] * scales[i]);
        if (Math::abs(across[i]) > .000001) locked += square;
        else freeDepth += square;
    }
    double remaining = reciprocal * reciprocal - locked;
    // On a diagonal edge X and Y both contribute to width. Redistribute that
    // width only when preserving the original proportions would exhaust Z.
    if (remaining <= depth[2] * depth[2] / 2500 && freeDepth > .00000001 &&
        Math::abs(across[0] * across[1]) > .000001 && Math::abs(across[2]) < .000001)
    {
        double x = Math::abs(across[0] * depth[0]), y = Math::abs(across[1] * depth[1]);
        double span = width / entry.width;
        double best = (x + y) * (x + y) / (span * span);
        if (best < reciprocal * reciprocal - depth[2] * depth[2] / 2500)
        {
            double sx = span * Math::sqrt(x / (x + y)) / Math::abs(across[0]);
            double sy = span * Math::sqrt(y / (x + y)) / Math::abs(across[1]);
            if (sx >= .01 && sx <= 50 && sy >= .01 && sy <= 50)
            {
                scales[0] = sx;
                scales[1] = sy;
                remaining = reciprocal * reciprocal - best;
            }
        }
    }
    if (remaining > .00000001 && freeDepth > .00000001)
    {
        double factor = Math::sqrt(freeDepth / remaining);
        for (uint i = 0; i < 3; i++)
            if (Math::abs(across[i]) < .000001 && Math::abs(depth[i]) > .000001 &&
                scales[i] * factor >= .01 && scales[i] * factor <= 50) scales[i] *= factor;
    }
    result.sx = scales[0];
    result.sy = scales[1];
    result.sz = scales[2];
    // The join aligns the ride height itself by translation, including where the
    // native mesh cannot match both thickness and width with diagonal scaling.
    return ValidTrackScale(result) && Math::abs(JointWidth(result, entry) - width) < .01;
}

bool FitTrackJoint(const MaterialPiece &in fixedPose, const TrackJoint &in target, const MaterialPiece &in moving,
                   const TrackJoint &in entry, bool resize, MaterialPiece &out result)
{
    MaterialPiece scaled = moving;
    if (resize && !FitTrackScale(fixedPose, target, entry, scaled)) return false;
    SeamFrame anchor = WorldSeamFrame(fixedPose, target);
    SeamFrame destination(anchor.forward * -1, anchor.right * -1);
    SeamFrame source = ScaledSeamFrame(scaled, entry);
    SeamFrame rotation(destination.Rotate(source.Unrotate(SeamVector(1, 0, 0))),
                       destination.Rotate(source.Unrotate(SeamVector(0, 1, 0))));
    SetSeamRotation(result, rotation, scaled);
    SeamVector at = WorldSeamPoint(fixedPose, target) - rotation.Rotate(ScaleSeamVector(scaled, entry.edge));
    result.x = at.x;
    result.y = at.y;
    result.z = at.z;
    return true;
}

bool TrackJointsClose(const MaterialPiece &in anchor, const TrackJoint &in a,
                      const MaterialPiece &in piece, const TrackJoint &in b)
{
    return (WorldSeamPoint(anchor, a) - WorldSeamPoint(piece, b)).Size() < 5 &&
           WorldSeamFrame(anchor, a).forward.Dot(WorldSeamFrame(piece, b).forward) < -.99;
}

// A conservative corridor follows both end tangents through the middle of the piece.
// Sample three lanes above the riding surface so an obstacle inside a turn is caught.
void TrackRouteSamples(const MaterialPiece &in pose, const TrackPart &in part, array<SeamVector> &out lanes)
{
    lanes.resize(0);
    if (part.centerline.length() >= 2)
    {
        SeamFrame frame = PieceSeamFrame(pose);
        SeamVector origin = SeamOrigin(pose);
        uint last = part.centerline.length() - 1;
        for (uint i = 0; i <= last; i++)
        {
            SeamVector point = part.centerline[i];
            SeamVector before = part.centerline[i > 0 ? i - 1 : i];
            SeamVector after = part.centerline[i < last ? i + 1 : i];
            SeamVector tangent = ScaleSeamVector(pose, after - before).Unit();
            SeamVector across(-tangent.y, tangent.x, 0);
            if (part.centerlineAcross.length() == part.centerline.length())
                across = ScaleSeamVector(pose, part.centerlineAcross[i]);
            else if (part.kind == "Bevel_Full_MediumScoop_C" || part.kind == "Bevel_Full_ShortScoop_C") across = SeamVector(0, -1, 0);
            else if (across.Size() < .00001)
                across = ScaleSeamVector(pose, i * 2 < last ? part.first.across * -1 : part.second.across);
            SeamFrame sample(tangent, across);
            double blend = double(i) / last;
            double width = (1 - blend) * JointWidth(pose, part.first) + blend * JointWidth(pose, part.second);
            SeamVector center = origin + frame.Rotate(ScaleSeamVector(pose, point)) + frame.Rotate(sample.up) * 38;
            SeamVector lateral = frame.Rotate(sample.right);
            for (int side = -1; side <= 1; side++) lanes.insertLast(center + lateral * (width * side * .24));
        }
        return;
    }
    if (part.arcRadius != 0 || part.profile == 4)
    {
        SeamFrame frame = PieceSeamFrame(pose);
        SeamVector origin = SeamOrigin(pose);
        for (int i = 0; i <= 24; i++)
        {
            double t = i / 24.0;
            for (int side = -1; side <= 1; side++)
            {
                double angle = part.profile == 4 ? side * .46 : part.arcSweep * t * seamRadians;
                double r = part.profile == 4 ? 50 : part.arcRadius + side * part.first.width * .18;
                double z = part.profile == 4 ? 2000 * t : part.arcHeight;
                SeamVector point(r * Math::cos(angle), r * Math::sin(angle), z);
                SeamVector offset = part.profile == 4 ?
                    SeamVector(Math::cos(angle), Math::sin(angle), 0) : SeamVector(0, 0, 1);
                lanes.insertLast(origin + frame.Rotate(ScaleSeamVector(pose, point)) + frame.Rotate(offset) * 38);
            }
        }
        return;
    }
    if (part.profile == 2)
    {
        // Sample lanes on the curved surface above the low riding seam.
        SeamFrame frame = PieceSeamFrame(pose);
        SeamVector origin = SeamOrigin(pose);
        bool small = part.kind == "BP_Pipe_Quarter_Small_C";
        double section = small ? 168.488 : 268.31;
        for (int i = 0; i <= 12; i++)
        {
            double t = i / 12.0;
            for (int lane = 0; lane < 3; lane++)
            {
                double across = section * (.16 + .26 * lane);
                double z = section + 100 - Math::sqrt(section * section - across * across);
                SeamVector point(-1000 + 1000 * t, -250 + across, z);
                SeamVector normal(0, -across / section, (section + 100 - z) / section);
                if (part.kind == "BP_Pipe_Quarter_Large_C")
                {
                    double angle = (90 * t - 45) * seamRadians;
                    double dx = Math::sin(angle), dy = Math::cos(angle);
                    double radius = 1089.085 + across;
                    point = SeamVector(dx * radius, -1339.085 + dy * radius, z);
                    normal = SeamVector(normal.y * dx, normal.y * dy, normal.z);
                }
                if (small)
                {
                    double angle = 90 * t * seamRadians;
                    double dx = -Math::sin(angle), dy = Math::cos(angle);
                    double radius = 427.465 + across;
                    point = SeamVector(dx * radius, -677.465 + dy * radius, z);
                    normal = SeamVector(normal.y * dx, normal.y * dy, normal.z);
                }
                lanes.insertLast(origin + frame.Rotate(ScaleSeamVector(pose, point)) +
                                 frame.Rotate(normal).Unit() * 38);
            }
        }
        return;
    }
    SeamVector start = WorldSeamPoint(pose, part.first);
    SeamVector end = WorldSeamPoint(pose, part.second);
    SeamFrame a = WorldSeamFrame(pose, part.first);
    SeamFrame b = WorldSeamFrame(pose, part.second);
    double length = (end - start).Size();
    double slope = length * (a.forward.Dot(b.forward) < -.8 ? .33 : .39);
    SeamVector near = start - a.forward * slope;
    SeamVector far = end - b.forward * slope;
    for (int i = 0; i <= 12; i++)
    {
        double t = i / 12.0, u = 1 - t;
        SeamVector center = start * (u * u * u) + near * (3 * u * u * t) +
                            far * (3 * u * t * t) + end * (t * t * t);
        SeamVector tangent = (near - start) * (3 * u * u) + (far - near) * (6 * u * t) + (end - far) * (3 * t * t);
        if (tangent.Size() < .00001) tangent = end - start;
        SeamVector across = (a.up * u + b.up * t).Cross(tangent);
        if (across.Size() < .00001) across = t < .5 ? a.right * -1 : b.right;
        SeamFrame path(tangent, across);
        SeamVector up = path.up;
        double width = JointWidth(pose, part.first) * u + JointWidth(pose, part.second) * t;
        for (int side = -1; side <= 1; side++)
        {
            double rise = (part.profile == 1 || part.profile == 5) && side != 0 ? part.first.width * pose.sz * .0614 : 0;
            lanes.insertLast(center + path.right * (side * width * .24) + up * (rise + 38));
        }
    }
}

void AppendTrackRoute(const array<SeamVector> &in samples, array<SeamVector> &inout corridor)
{
    for (uint i = 3; i < samples.length(); i++)
    {
        corridor.insertLast(samples[i - 3]);
        corridor.insertLast(samples[i]);
    }
}

void TrackCorridor(const MaterialPiece &in pose, const TrackPart &in part, array<SeamVector> &out corridor)
{
    corridor.resize(0);
    array<SeamVector> samples;
    TrackPart route = part;
    if (part.terminal)
    {
        route.second.edge = part.first.edge - part.first.outward * 140;
        route.second.outward = part.first.outward * -1;
        route.second.across = part.first.across * -1;
    }
    TrackRouteSamples(pose, route, samples);
    AppendTrackRoute(samples, corridor);
    if (part.profile == 7)
    {
        route.first = part.End(2);
        route.second = part.End(3);
        TrackRouteSamples(pose, route, samples);
        AppendTrackRoute(samples, corridor);
        return;
    }
    if (part.arcRadius != 0)
    {
        // Check the usable ring and each approach to it. Never test a chord across its hole.
        for (int i = 0; i < part.EndCount() && part.arcSweep == 360; i++)
        {
            TrackJoint joint = part.End(i);
            SeamFrame frame = PieceSeamFrame(pose);
            SeamVector start = WorldSeamPoint(pose, joint);
            SeamVector radial(joint.edge.x, joint.edge.y, 0);
            SeamVector inner = radial.Unit() * part.arcRadius;
            inner.z = part.arcHeight;
            SeamVector end = SeamOrigin(pose) + frame.Rotate(ScaleSeamVector(pose, inner));
            SeamVector up = frame.up * 38;
            corridor.insertLast(start + up);
            corridor.insertLast(end + up);
        }
        return;
    }
    for (uint i = 0; i < part.extra.length(); i++)
    {
        route.second = part.extra[i];
        TrackRouteSamples(pose, route, samples);
        AppendTrackRoute(samples, corridor);
    }
}

class TrackObstacle
{
    SeamVector center, half;
    SeamFrame frame;
    double radius;
    int wedge;
    double curveRadius, curveX, curveY;
    SeamVector origin, scale, curveDirection;
}

bool ReadTrackObstacle(const string &in kind, const MaterialPiece &in pose, TrackObstacle &out obstacle)
{
    int m = BoxPieceSizeIndex(kind);
    if (m < 0) return false;
    SeamVector low(boxPieceSizes[m], boxPieceSizes[m + 1], boxPieceSizes[m + 2]);
    SeamVector high(boxPieceSizes[m + 3], boxPieceSizes[m + 4], boxPieceSizes[m + 5]);
    if (kind == "BP_GlossyRed_Wedge_C") obstacle.wedge = 1;
    if (kind == "BP_GlossyRed_EquilateralWedge_C") obstacle.wedge = 2;
    obstacle.frame = PieceSeamFrame(pose);
    obstacle.center = SeamOrigin(pose) + obstacle.frame.Rotate(ScaleSeamVector(pose, (low + high) * .5));
    SeamVector half = ScaleSeamVector(pose, (high - low) * .5);
    obstacle.half = SeamVector(Math::abs(half.x), Math::abs(half.y), Math::abs(half.z));
    obstacle.radius = obstacle.half.Size() + 25;
    obstacle.origin = SeamOrigin(pose);
    obstacle.scale = SeamVector(Math::abs(pose.sx), Math::abs(pose.sy), Math::abs(pose.sz));
    if (pose.sx > .009 && pose.sy > .009 && pose.sz > .009)
    {
        if (kind == "BP_Track_Curve_Tiny1_C")
        {
            obstacle.curveRadius = 318.31;
            obstacle.curveX = 318.31;
            obstacle.curveDirection = SeamVector(-1, 0, 0);
        }
        else if (kind == "BP_Track_Curve1_C" || kind == "BP_Track_Curve_Large1_C")
        {
            bool large = kind == "BP_Track_Curve_Large1_C";
            obstacle.curveRadius = large ? 1273.24 : 636.62;
            obstacle.curveY = large ? -1273.24 : 636.62;
            obstacle.curveDirection = SeamVector(0, large ? 1 : -1, 0);
        }
    }
    return true;
}

class TrackSlab
{
    double low = 0, high = 1;
}

bool TrackSegmentMissesAxis(double from, double to, double extent, TrackSlab@ interval)
{
    double d = to - from;
    if (Math::abs(d) < .0001) return Math::abs(from) > extent;
    double a = (-extent - from) / d, b = (extent - from) / d;
    if (a > b) { double swap = a; a = b; b = swap; }
    if (a > interval.low) interval.low = a;
    if (b < interval.high) interval.high = b;
    return interval.low > interval.high;
}

bool CurveSurfaceBlocks(const SeamVector &in from, const SeamVector &in to,
                        const TrackObstacle &in obstacle, TrackSlab@ interval)
{
    if (obstacle.wedge != 0 && obstacle.scale.x > .009 && obstacle.scale.z > .009)
    {
        // Clip the segment to the sloped faces as well as the outer box.
        SeamVector start = obstacle.frame.Unrotate(from - obstacle.origin);
        SeamVector end = obstacle.frame.Unrotate(to - obstacle.origin);
        double slope = (obstacle.wedge == 1 ? 1.0 : 1.732052) * obstacle.scale.z / obstacle.scale.x;
        double top = (obstacle.wedge == 1 ? 0 : obstacle.half.z) + 22 * Math::sqrt(1 + slope * slope);
        for (int i = 0; i < obstacle.wedge; i++)
        {
            double a = start.z + slope * start.x - top, b = end.z + slope * end.x - top;
            if (a > 0 && b > 0) return false;
            if (a > 0 && a / (a - b) > interval.low) interval.low = a / (a - b);
            if (b > 0 && a / (a - b) < interval.high) interval.high = a / (a - b);
            if (interval.low > interval.high) return false;
            slope = -slope;
        }
    }
    if (obstacle.curveRadius == 0) return true;
    SeamVector a = obstacle.frame.Unrotate(from - obstacle.origin);
    SeamVector b = obstacle.frame.Unrotate(to - obstacle.origin);
    SeamVector span = b - a;
    int slices = int(span.Size() * (interval.high - interval.low) / 24) + 1;
    if (slices > 48) slices = 48;
    double narrow = obstacle.scale.x < obstacle.scale.y ? obstacle.scale.x : obstacle.scale.y;
    double padding = 24 / narrow;
    for (int i = 0; i <= slices; i++)
    {
        double t = interval.low + (interval.high - interval.low) * i / slices;
        SeamVector point = a + span * t;
        if (point.z < -22 || point.z > 100 * obstacle.scale.z + 22) continue;
        SeamVector radial(point.x / obstacle.scale.x - obstacle.curveX,
                          point.y / obstacle.scale.y - obstacle.curveY, 0);
        double distance = radial.Size();
        if (Math::abs(distance - obstacle.curveRadius) <= 250 + padding &&
            radial.Dot(obstacle.curveDirection) >= distance * .70710678 - padding) return true;
    }
    return false;
}

bool TrackCorridorBlocked(const array<SeamVector> &in lanes, const TrackObstacle &in obstacle)
{
    for (uint j = 1; j < lanes.length(); j += 2)
    {
        SeamVector a = lanes[j - 1] - obstacle.center;
        SeamVector b = lanes[j] - obstacle.center;
        if (a.Size() > obstacle.radius + (b - a).Size()) continue;
        a = obstacle.frame.Unrotate(a);
        b = obstacle.frame.Unrotate(b);
        TrackSlab interval;
        if (!TrackSegmentMissesAxis(a.x, b.x, obstacle.half.x + 22, interval) &&
            !TrackSegmentMissesAxis(a.y, b.y, obstacle.half.y + 22, interval) &&
            !TrackSegmentMissesAxis(a.z, b.z, obstacle.half.z + 22, interval) &&
            CurveSurfaceBlocks(lanes[j - 1], lanes[j], obstacle, interval)) return true;
    }
    return false;
}

SeamVector SplineVector(const string &in data, const string &in key)
{
    return SeamVector(Json::Number(data, key + ".0"), Json::Number(data, key + ".1"), Json::Number(data, key + ".2"));
}

bool ReadTrackGeometry(int id, const MaterialPiece &in pose, TrackPart &out part)
{
    string data = Editor::CurveData(id);
    int count = Json::Count(data, "points");
    string mesh = Json::String(data, "bent.mesh");
    double lateral = 0, height = 0, width = 0, depth = 0, bottom = 0, top = 0;
    double crossSlope = 0;
    if (mesh.findFirst("GlossyRed_Tube_Straight.") >= 0 || mesh.findFirst("GlossyRed_Half_TubeLong_Straight.") >= 0)
    {
        height = -142.5; width = 285; depth = 142.5; bottom = -150;
        top = mesh.findFirst("Half_Tube") >= 0 ? 0 : 150;
        part.profile = 5;
    }
    else if (mesh.findFirst("SM_SplineQuarterPipe.") >= 0)
    {
        lateral = -120; height = 111; width = 160; depth = 100; top = 400;
        crossSlope = .28; part.profile = 2;
    }
    else if (mesh.findFirst("SM_SplineTrack.") >= 0)
    {
        height = 100; width = 400; depth = 100; top = 100;
    }
    else if (mesh.findFirst("SM_SplineBevelTrack.") >= 0)
    {
        height = 117.5; width = 370.22; depth = 235; bottom = -117.5; top = 117.5;
    }
    else if (mesh.findFirst("SM_SplinePipe.") >= 0)
    {
        height = 50; width = 100; depth = 100; bottom = -50; top = 50; part.profile = 3;
    }
    else if (mesh.findFirst("SM_SplineWedge.") >= 0)
    {
        height = 200; width = 565.685; depth = 282.843; top = 400; crossSlope = 1; part.profile = 6;
    }
    else if (mesh.findFirst("SM_SplineEquilateralWedge.") >= 0)
    {
        height = 346.41; width = 400; depth = 346.41; top = 346.41; part.profile = 6;
    }
    string points = Editor::CurvePoints(id);
    if (count < 2 || count > 64 || width == 0 || Json::Count(points, "points") != count) return false;
    part.kind = pose.kind;
    part.closed = Json::Bool(points, "closed");
    part.curveSource = id;
    part.curveData = data;
    part.path = "/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/Splines/BP_Spline.BP_Spline_C";
    part.curveBottom = bottom - height;
    part.curveTop = top - height;
    part.curveWidth = part.profile == 2 ? 400 : width;
    SeamFrame actor = PieceSeamFrame(pose);
    array<SeamVector> acrossPoints;
    for (int i = 0; i < count; i++)
    {
        SeamVector angles = SplineVector(points, "points." + i + ".rotation");
        MaterialPiece rotation;
        rotation.pitch = angles.x;
        rotation.yaw = angles.y;
        rotation.roll = angles.z;
        SeamVector across = actor.Unrotate(PieceSeamFrame(rotation).right);
        acrossPoints.insertLast(SeamVector(across.x / pose.sx, across.y / pose.sy, across.z / pose.sz).Unit());
    }
    int segments = part.closed ? count : count - 1;
    for (int i = 1; i <= segments; i++)
    {
        int next = i % count;
        string a = "points." + (i - 1) + ".", b = "points." + next + ".";
        SeamVector start = SplineVector(data, a + "p"), end = SplineVector(data, b + "p");
        SeamVector first = SplineVector(data, a + "tl"), last = SplineVector(data, b + "ta");
        if (first.Size() < .001 || last.Size() < .001) return false;
        for (int j = 0; j <= 12; j++)
        {
            double t = j / 12.0, u = 1 - t;
            SeamVector point = start * (u*u*(1+2*t)) + end * (t*t*(1+2*u)) + first * (t*u*u) - last * (t*t*u);
            SeamVector dir = ((end-start)*(6*u*t) + first*(u*(1-3*t)) + last*(t*(3*t-2))).Unit();
            if (dir.Size() < .001) dir = (end - start).Unit();
            if (dir.Size() < .001) return false;
            SeamFrame frame(dir, acrossPoints[i - 1] * u + acrossPoints[next] * t);
            SeamVector side = frame.up.Cross(dir).Unit();
            SeamVector up = dir.Cross(side);
            SeamVector floor = point + side * lateral + up * height;
            SeamVector surfaceAcross = (side + up * crossSlope).Unit();
            if (j > 0 || i == 1)
            {
                part.centerline.insertLast(floor);
                part.centerlineAcross.insertLast(surfaceAcross);
            }
            TrackJoint joint(floor, 0, 0, width, depth);
            joint.outward = dir;
            joint.across = surfaceAcross;
            if (j == 0 && i == 1)
            {
                joint.outward = dir * -1;
                joint.across = surfaceAcross * -1;
                part.first = joint;
            }
            if (j == 12) part.second = joint;
        }
    }
    return true;
}


bool TubeBlocksRoute(const MaterialPiece &in pose, const TrackPart &in bend, const array<SeamVector> &in lanes)
{
    SeamFrame frame = PieceSeamFrame(pose);
    double depth = (bend.curveTop - bend.curveBottom) * pose.sz * .5;
    SeamVector center = SeamOrigin(pose) + frame.up * ((bend.curveTop + bend.curveBottom) * pose.sz * .5);
    double radius = bend.curveWidth * .5 * (pose.sx > pose.sy ? pose.sx : pose.sy);
    for (uint i = 1; i < bend.centerline.length(); i++)
    {
        SeamVector a = center + frame.Rotate(ScaleSeamVector(pose, bend.centerline[i - 1]));
        SeamVector b = center + frame.Rotate(ScaleSeamVector(pose, bend.centerline[i]));
        TrackObstacle segment;
        segment.frame = SeamFrame(b - a, frame.up.Cross(b - a));
        segment.half = SeamVector((b-a).Size() * .5, radius, depth);
        segment.center = (a+b) * .5;
        segment.radius = segment.half.Size() + 40;
        if (TrackCorridorBlocked(lanes, segment)) return true;
    }
    return false;
}
