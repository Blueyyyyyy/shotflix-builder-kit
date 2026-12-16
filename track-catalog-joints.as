// Native catalog joins. Closed rings use perimeter entry points, and end caps have one open side.
void BuildAdditionalTrackJoints()
{
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_ShallowCornerHump.Bevel_Half_ShallowCornerHump_C", 0, {
        TrackJoint(SeamVector(-498.99, 107.12, -87.64), -30, 145, 185.1, 125),
        TrackJoint(SeamVector(498.99, 107.12, -87.64), -30, 35, 185.1, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_SteepCornerHump.Bevel_Half_SteepCornerHump_C", 0, {
        TrackJoint(SeamVector(-494.35, -32.445, -142.27), -45, 180, 185.11, 125),
        TrackJoint(SeamVector(494.35, -32.445, -142.27), -45, 0, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_DeepCornerScoop.Bevel_Half_DeepCornerScoop_C", 0, {
        TrackJoint(SeamVector(-405.96, -32.445, 230.66), 45, 180, 185.11, 125),
        TrackJoint(SeamVector(405.96, -32.445, 230.66), 45, 0, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_ShallowCornerScoop.Bevel_Half_ShallowCornerScoop_C", 0, {
        TrackJoint(SeamVector(-426.7, 108.9, 186.6), 30, 145, 185.11, 125),
        TrackJoint(SeamVector(426.7, 108.9, 186.6), 30, 35, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_StubKicker.Bevel_Full_StubKicker_C", 0, {
        TrackJoint(SeamVector(-211.46, 0, 435.78), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(231.48, 0, 0), -90, 0, 370.22, 210)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShallowKicker.Bevel_Full_ShallowKicker_C", 0, {
        TrackJoint(SeamVector(-367.07, 0, 269.55), 45, 180, 370.22, 235),
        TrackJoint(SeamVector(500, 0, 117.5), 0, 0, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_Kicker.Bevel_Full_Kicker_C", 0, {
        TrackJoint(SeamVector(-201.22, 0, 318.31), 90, 180, 370.22, 235),
        TrackJoint(SeamVector(500, 0, 117.5), 0, 0, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShortScoop.Bevel_Full_ShortScoop_C", 0, {
        TrackJoint(SeamVector(-211.46, 0, 200.78), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(-211.46, 0, -200.78), 0, 180, 370.22, 235)
    });
    TrackPart@ shortScoop = trackParts[trackParts.length() - 1];
    shortScoop.first.across = SeamVector(0, 1, 0);
    shortScoop.centerline.insertLast(shortScoop.first.edge);
    for (int i = 0; i <= 24; i++)
    {
        double angle = i * 7.5 * seamRadians;
        shortScoop.centerline.insertLast(SeamVector(-179.69 + 200.78 * Math::sin(angle), 0, 200.78 * Math::cos(angle)));
    }
    shortScoop.centerline.insertLast(shortScoop.second.edge);
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_MediumScoop.Bevel_Full_MediumScoop_C", 0, {
        TrackJoint(SeamVector(-377.06, 0, 142.06), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(-326.7, 0, -878.9), -5.65, 180, 370.22, 235)
    });
    // The inner riding face turns back toward the entrance.
    TrackPart@ scoop = trackParts[trackParts.length() - 1];
    scoop.first.across = SeamVector(0, 1, 0);
    for (int i = 0; i <= 24; i++)
    {
        double angle = i * (174.35 / 24) * seamRadians;
        scoop.centerline.insertLast(SeamVector(-377.06 + 511.73 * Math::sin(angle), 0,
                                             -369.67 + 511.73 * Math::cos(angle)));
    }
    scoop.centerline[24] = scoop.second.edge;
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShallowScoop.Bevel_Full_ShallowScoop_C", 0, {
        TrackJoint(SeamVector(-377.06, 0, 377.06), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(377.06, 0, -377.06), -90, 0, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShallowShortScoop.Bevel_Full_ShallowShortScoop_C", 0, {
        TrackJoint(SeamVector(-377.06, 0, 377.06), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(377.06, 0, -377.06), -90, 0, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShallowSideKicker_R.Bevel_Full_ShallowSideKicker_R_C", 0, {
        TrackJoint(SeamVector(-365.17, -38.7, 183.74), 45, 158.5, 370.22, 235),
        TrackJoint(SeamVector(544.36, -41.65, 38.24), 0, 0, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShallowSideKicker_L.Bevel_Full_ShallowSideKicker_L_C", 0, {
        TrackJoint(SeamVector(-426.2, 36.56, 268.52), 45, -158.5, 370.22, 235),
        TrackJoint(SeamVector(500, 0, 117.5), 0, 0, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_RingScoop.Bevel_Full_RingScoop_C", 0, {
        TrackJoint(SeamVector(-846, 0, 96.66), 0, 180, 185, 125),
        TrackJoint(SeamVector(846, 0, 96.66), 0, 0, 185, 125),
        TrackJoint(SeamVector(0, -846, 96.66), 0, -90, 185, 125),
        TrackJoint(SeamVector(0, 846, 96.66), 0, 90, 185, 125)
    }, 637, -96.66, 360);
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShortUScoop_L.Bevel_Full_ShortUScoop_L_C", 0, {
        TrackJoint(SeamVector(-636.81, -623.03, 377.06), 90, -90, 370.22, 235),
        TrackJoint(SeamVector(636.81, -119.28, -141.5), 0, -90, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_ShortUScoop_R.Bevel_Full_ShortUScoop_R_C", 0, {
        TrackJoint(SeamVector(-659.81, -383.28, 7.5), 0, -90, 370.22, 235),
        TrackJoint(SeamVector(613.81, -887.03, 526.06), 90, -90, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_HalfRingKicker.Bevel_Full_HalfRingKicker_C", 0, {
        TrackJoint(SeamVector(-443.31, -636.62, 117.5), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(-443.31, 636.62, 117.5), 0, 180, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/BP_Ramp_Round_CurveUp.BP_Ramp_Round_CurveUp_C", 3, {
        TrackJoint(SeamVector(-932.53, 0, 385.67), 22.5, 180, 500, 100),
        TrackJoint(SeamVector(936.27, 0, 385.67), 22.5, 0, 500, 100)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/BP_Ramp_Round_CurveDown.BP_Ramp_Round_CurveDown_C", 3, {
        TrackJoint(SeamVector(-966.54, 0, -201.37), -45, 180, 500, 198.2),
        TrackJoint(SeamVector(970.28, 0, -201.33), -45, 0, 500, 198.2)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MaterialUpdatePieces/MP_SM_CornerScoop.MP_SM_CornerScoop_C", 0, {
        TrackJoint(SeamVector(0, -500, -328.9), 0, -90, 1000, 39),
        TrackJoint(SeamVector(0, 352.82, 500), 90, 90, 1000, 39)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/Bevel/BP_Bevel_Full_Cap.BP_Bevel_Full_Cap_C", 0, {
        TrackJoint(SeamVector(175, 0, 62.5), 0, 0, 370.22, 250)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_Turn.Bevel_Full_Turn_C", 0, {
        TrackJoint(SeamVector(-500, -125, 62.5), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(136.62, 511.62, 62.5), 0, 90, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_Cap.Bevel_Half_Cap_C", 0, {
        TrackJoint(SeamVector(175, 0, 62.5), 0, 0, 370.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_Branch.Bevel_Full_Branch_C", 0, {
        TrackJoint(SeamVector(-449.12, 0, 117.5), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(199.12, 636.56, 117.5), 0, 90, 370.22, 235),
        TrackJoint(SeamVector(187.5, -636.56, 117.5), 0, -90, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_ConcaveCornerCurveFlat.Bevel_Half_ConcaveCornerCurveFlat_C", 0, {
        TrackJoint(SeamVector(-473.1, 163.52, 62.5), 0, 135, 185.11, 125),
        TrackJoint(SeamVector(473.1, 163.52, 62.5), 0, 45, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_TightConcaveCornerCurveFlat.Bevel_Half_TightConcaveCornerCurveFlat_C", 0, {
        TrackJoint(SeamVector(-473.1, 163.52, 62.5), 0, 135, 185.11, 125),
        TrackJoint(SeamVector(473.1, 163.52, 62.5), 0, 45, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_ConvexCornerCurveFlat.Bevel_Half_ConvexCornerCurveFlat_C", 0, {
        TrackJoint(SeamVector(-427.22, -209.4, 62.5), 0, -135, 185.11, 125),
        TrackJoint(SeamVector(427.22, -209.4, 62.5), 0, -45, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_Platform.Bevel_Half_Platform_C", 0, {
        TrackJoint(SeamVector(-285.11, 0, 62.5), 0, 180, 370.22, 125),
        TrackJoint(SeamVector(285.11, 0, 62.5), 0, 0, 370.22, 125),
        TrackJoint(SeamVector(0, -185.11, 62.5), 0, -90, 570.22, 125),
        TrackJoint(SeamVector(0, 185.11, 62.5), 0, 90, 570.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_Turn.Bevel_Half_Turn_C", 0, {
        TrackJoint(SeamVector(-450.16, 61.46, 62.5), 0, 135, 370.22, 125),
        TrackJoint(SeamVector(450.16, 61.46, 62.5), 0, 45, 370.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Tall/Bevel_Tall_Branch.Bevel_Tall_Branch_C", 0, {
        TrackJoint(SeamVector(-449.12, 0, 117.5), 0, 180, 370.22, 235),
        TrackJoint(SeamVector(199.12, 636.56, 117.5), 0, 90, 370.22, 235),
        TrackJoint(SeamVector(187.5, -636.56, 117.5), 0, -90, 370.22, 235)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Tall/Bevel_Tall_Cap.Bevel_Tall_Cap_C", 0, {
        TrackJoint(SeamVector(175, 0, 62.5), 0, 0, 370.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Tall/Bevel_Tall_CornerConcave.Bevel_Tall_CornerConcave_C", 0, {
        TrackJoint(SeamVector(-473.1, 163.52, 62.5), 0, 135, 185.11, 125),
        TrackJoint(SeamVector(473.1, 163.52, 62.5), 0, 45, 185.11, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Tall/Bevel_Tall_Podium.Bevel_Tall_Podium_C", 0, {
        TrackJoint(SeamVector(-285.11, 0, 62.5), 0, 180, 370.22, 125),
        TrackJoint(SeamVector(285.11, 0, 62.5), 0, 0, 370.22, 125),
        TrackJoint(SeamVector(0, -185.11, 62.5), 0, -90, 570.22, 125),
        TrackJoint(SeamVector(0, 185.11, 62.5), 0, 90, 570.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Tall/Bevel_Tall_Ring.Bevel_Tall_Ring_C", 0, {
        TrackJoint(SeamVector(-780, 0, 117.5), 0, 180, 500, 125),
        TrackJoint(SeamVector(780, 0, 117.5), 0, 0, 500, 125),
        TrackJoint(SeamVector(0, -780, 117.5), 0, -90, 500, 125),
        TrackJoint(SeamVector(0, 780, 117.5), 0, 90, 500, 125)
    }, 637, 117.5, 360);
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_SSurveL.Bevel_Half_SSurveL_C", 0, {
        TrackJoint(SeamVector(-900.15, 0.21, 62.5), 0, 135, 370.22, 125),
        TrackJoint(SeamVector(900.16, -0.22, 62.5), 0, -45, 370.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/HalfDepth/Bevel_Half_SSurveR.Bevel_Half_SSurveR_C", 0, {
        TrackJoint(SeamVector(-900.15, -0.21, 62.5), 0, -135, 370.22, 125),
        TrackJoint(SeamVector(900.16, 0.21, 62.5), 0, 45, 370.22, 125)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/BP_Track_Round_Straight.BP_Track_Round_Straight_C", 3, {
        TrackJoint(SeamVector(-499.79, 0, 149.9), 0, 180, 500, 150),
        TrackJoint(SeamVector(499.95, 0, 149.9), 0, 0, 500, 150)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/BP_Track_Round_Curve.BP_Track_Round_Curve_C", 3, {
        TrackJoint(SeamVector(-900.315, -372.925, 199.8), 0, -135, 500, 200),
        TrackJoint(SeamVector(900.315, -372.925, 199.8), 0, -45, 500, 200)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/Bevel/Normal/FullDepth/Bevel_Full_Ring.Bevel_Full_Ring_C", 0, {
        TrackJoint(SeamVector(-780, 0, 117.5), 0, 180, 500, 125),
        TrackJoint(SeamVector(780, 0, 117.5), 0, 0, 500, 125),
        TrackJoint(SeamVector(0, -780, 117.5), 0, -90, 500, 125),
        TrackJoint(SeamVector(0, 780, 117.5), 0, 90, 500, 125)
    }, 637, 117.5, 360);
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/MultiplayerLevelEditor/ExampleObjects/BallestPieces/BP_Pipe_Tube1.BP_Pipe_Tube1_C", 4, {
        TrackJoint(SeamVector(50, 0, 0), -90, 0, 100, 100),
        TrackJoint(SeamVector(50, 0, 2000), 90, 180, 100, 100)
    });
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MaterialUpdatePieces/MP_TunnelHalf.MP_TunnelHalf_C", 0, {
        TrackJoint(SeamVector(-744.27, 0, 96), 0, -90, 53.33, 96),
        TrackJoint(SeamVector(744.27, 0, 96), 0, -90, 53.33, 96)
    }, 744.27, 96, 180);
    SetTrackCenterline("Bevel_Full_ShortUScoop_L_C", {
        SeamVector(-636.81, -623.03, 377.06), SeamVector(-636.81, -430, 126),
        SeamVector(-636.81, -250, -110), SeamVector(-636.81, -119.28, -141.5),
        SeamVector(-588.34, 124.42, -141.5), SeamVector(-450.29, 331.01, -132.98),
        SeamVector(-243.7, 469.06, -86.98), SeamVector(0, 517.53, -59.67),
        SeamVector(243.7, 469.06, -94.74), SeamVector(450.29, 331.01, -137.98),
        SeamVector(588.34, 124.42, -141.5), SeamVector(636.81, -119.28, -141.5)
    });
    SetTrackCenterline("Bevel_Full_ShortUScoop_R_C", {
        SeamVector(-659.81, -383.28, 7.5), SeamVector(-611.34, -139.58, 7.5),
        SeamVector(-473.29, 67.01, 11.02), SeamVector(-266.7, 205.06, 54.26),
        SeamVector(-23, 253.53, 89.33), SeamVector(220.7, 205.06, 62.02),
        SeamVector(427.29, 67.01, 16.02), SeamVector(565.34, -139.58, 7.5),
        SeamVector(613.81, -383.28, 7.5), SeamVector(613.81, -515, 39),
        SeamVector(613.81, -695, 274), SeamVector(613.81, -887.03, 526.06)
    });
    SetTrackCenterline("Bevel_Full_HalfRingKicker_C", {
        SeamVector(-443.31, -636.62, 117.5), SeamVector(-199.69, -588.16, 117.5),
        SeamVector(6.85, -450.16, 121.02), SeamVector(144.85, -243.62, 164.26),
        SeamVector(193.31, 0, 199.33), SeamVector(144.85, 243.62, 172.02),
        SeamVector(6.85, 450.16, 126.02), SeamVector(-199.69, 588.16, 117.5),
        SeamVector(-443.31, 636.62, 117.5)
    });
}

// The editor reports the center of the opening. Offset toward the floor along
// each socket's local down axis, including when the exit points straight up.
void AddTubeJoin(const string &in suffix, double x, double z, double pitch)
{
    string name = "BP_GlossyRed_" + suffix;
    double angle = pitch * seamRadians;
    double mouth = 142.5;
    double radius = suffix == "Tube_Funnel" ? 226.75 : mouth;
    AddCatalogTrackPart("/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/GlossyRed/" +
        name + "." + name + "_C", 5, {
        TrackJoint(SeamVector(0, 0, -mouth), 0, 180, 2 * mouth, mouth),
        TrackJoint(SeamVector(x + radius * Math::sin(angle), 0, z - radius * Math::cos(angle)),
                   pitch, 0, 2 * radius, radius)
    });
}

void BuildWedgeJoints()
{
    const string dir = "/Game/LevelEditor/PackageAssets/BallestAssets/MapPieces/GlossyRed/";
    AddCatalogTrackPart(dir + "BP_GlossyRed_Wedge.BP_GlossyRed_Wedge_C", 6, {
        TrackJoint(SeamVector(-500, 0, 500), 45, 180, 1000, 707.107),
        TrackJoint(SeamVector(500, 0, -500), -45, 0, 1000, 707.107)
    });
    // Each face has a base and a crest port. The crest is shared, so only
    // one of its two tangents may be used at a time.
    AddCatalogTrackPart(dir + "BP_GlossyRed_EquilateralWedge.BP_GlossyRed_EquilateralWedge_C", 7, {
        TrackJoint(SeamVector(-500, 0, -433.013), -60, 180, 1000, 866.026),
        TrackJoint(SeamVector(0, 0, 433.013), 60, 0, 1000, 866.026),
        TrackJoint(SeamVector(500, 0, -433.013), -60, 0, 1000, 866.026),
        TrackJoint(SeamVector(0, 0, 433.013), 60, 180, 1000, 866.026)
    });
}

void BuildTubeJoints()
{
    AddTubeJoin("Half_TubeLong_Bend_45", 897.125, 164.495, 45);
    AddTubeJoin("Half_TubeLong_Bend_90", 743.310, 243.310, 90);
    AddTubeJoin("Half_TubeLong_Curve_25", 936.873, 207.700, 25);
    AddTubeJoin("Half_TubeLong_Curve_45", 847.283, 350.956, 45);
    AddTubeJoin("Half_TubeLong_Curve_90", 561.620, 561.620, 90);
    AddTubeJoin("Half_TubeLong_Straight_Bend_25", 952.588, 100.336, 25);
    AddTubeJoin("Half_TubeLong_Straight", 1000.000, 0.000, 0);
    AddTubeJoin("TubeLong_Bend_25", 984.285, 107.363, 25);
    AddTubeJoin("TubeLong_Bend_45", 950.158, 186.462, 45);
    AddTubeJoin("TubeLong_Bend_90", 818.310, 318.310, 90);
    AddTubeJoin("TubeLong_Curve_25", 968.570, 214.727, 25);
    AddTubeJoin("TubeLong_Curve_90", 636.620, 636.620, 90);
    AddTubeJoin("TubeLong_Straight", 1000.000, 0.000, 0);
    AddTubeJoin("TubeLong_Straight_Curve_45", 900.316, 372.923, 45);
    AddTubeJoin("Tube_Bend_25", 492.142, 53.682, 25);
    AddTubeJoin("Tube_Bend_45", 475.079, 93.231, 45);
    AddTubeJoin("Tube_Bend_90", 409.155, 159.155, 90);
    AddTubeJoin("Tube_Funnel", 500.000, 0.000, 0);
    AddTubeJoin("Tube_Straight", 500.000, 0.000, 0);
}
