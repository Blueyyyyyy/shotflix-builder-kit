// Local mesh bounds in centimeters for stock editor pieces.
const array<string> boxPieceClasses = {
    "BP_Bevel_Full_Cap_C",
    "BP_Bowl_RingScoop_C",
    "BP_Checkpoint_C",
    "BP_Elevator_C",
    "BP_GlossyRed_Capsule_C",
    "BP_GlossyRed_Capsule_FlatBottom_C",
    "BP_GlossyRed_EighthSphere_C",
    "BP_GlossyRed_EquilateralWedge_C",
    "BP_GlossyRed_HalfCapsule_C",
    "BP_GlossyRed_HalfCapsule_FlatBottom_C",
    "BP_GlossyRed_HalfSphere_C",
    "BP_GlossyRed_Half_TubeLong_Bend_45_C",
    "BP_GlossyRed_Half_TubeLong_Bend_90_C",
    "BP_GlossyRed_Half_TubeLong_Curve_25_C",
    "BP_GlossyRed_Half_TubeLong_Curve_45_C",
    "BP_GlossyRed_Half_TubeLong_Curve_90_C",
    "BP_GlossyRed_Half_TubeLong_Straight_Bend_25_C",
    "BP_GlossyRed_Half_TubeLong_Straight_C",
    "BP_GlossyRed_QuarterCapsule_C",
    "BP_GlossyRed_QuarterCapsule_FlatBottom_C",
    "BP_GlossyRed_QuarterSphere_C",
    "BP_GlossyRed_TubeLong_Bend_25_C",
    "BP_GlossyRed_TubeLong_Bend_45_C",
    "BP_GlossyRed_TubeLong_Bend_90_C",
    "BP_GlossyRed_TubeLong_Curve_25_C",
    "BP_GlossyRed_TubeLong_Curve_90_C",
    "BP_GlossyRed_TubeLong_Straight_C",
    "BP_GlossyRed_TubeLong_Straight_Curve_45_C",
    "BP_GlossyRed_Tube_Bend_25_C",
    "BP_GlossyRed_Tube_Bend_45_C",
    "BP_GlossyRed_Tube_Bend_90_C",
    "BP_GlossyRed_Tube_Funnel_C",
    "BP_GlossyRed_Tube_Straight_C",
    "BP_GlossyRed_Wedge_C",
    "BP_GlossyRed_WholeSphere_C",
    "BP_Misc_Pinched1_C",
    "BP_PhysicsPaddle_C",
    "BP_Pipe_Half1_C",
    "BP_Pipe_Half_Large1_C",
    "BP_Pipe_Half_Tiny1_C",
    "BP_Pipe_Quarter_Large_C",
    "BP_Pipe_Quarter_Small_C",
    "BP_Pipe_Quarter_Straight_C",
    "BP_Pipe_Tube1_C",
    "BP_Prim_Cube_C",
    "BP_Prim_Cylinder_C",
    "BP_Ramp_Curve1_C",
    "BP_Ramp_Curve2_C",
    "BP_Ramp_Curve_Long1_C",
    "BP_Ramp_Curve_Long2_C",
    "BP_Ramp_Curve_Short1_C",
    "BP_Ramp_Curve_Short2_C",
    "BP_Ramp_Kicker1_C",
    "BP_Ramp_Kicker1_Short_C",
    "BP_Ramp_Kicker2_C",
    "BP_Ramp_Kicker2_Short_C",
    "BP_Ramp_Round_CurveDown_C",
    "BP_Ramp_Round_CurveUp_C",
    "BP_SpinningCylinder_C",
    "BP_Track_Curve1_C",
    "BP_Track_Curve_Large1_C",
    "BP_Track_Curve_Tiny1_C",
    "BP_Track_Long1_C",
    "BP_Track_Mid1_C",
    "BP_Track_Round_Curve_C",
    "BP_Track_Round_Straight_C",
    "BP_Track_Short1_C",
    "BP_UGCCircuitDecal_C",
    "Bevel_Arch_C",
    "Bevel_BumperLongDouble_C",
    "Bevel_BumperLongSingle_C",
    "Bevel_Bumper_C",
    "Bevel_Full_Branch_C",
    "Bevel_Full_HalfRingKicker_C",
    "Bevel_Full_Kicker_C",
    "Bevel_Full_MediumScoop_C",
    "Bevel_Full_RingScoop_C",
    "Bevel_Full_Ring_C",
    "Bevel_Full_ShallowKicker_C",
    "Bevel_Full_ShallowScoop_C",
    "Bevel_Full_ShallowShortScoop_C",
    "Bevel_Full_ShallowSideKicker_L_C",
    "Bevel_Full_ShallowSideKicker_R_C",
    "Bevel_Full_ShortScoop_C",
    "Bevel_Full_ShortUScoop_L_C",
    "Bevel_Full_ShortUScoop_R_C",
    "Bevel_Full_Straight_C",
    "Bevel_Full_StubKicker_C",
    "Bevel_Full_Turn_C",
    "Bevel_Half_Cap_C",
    "Bevel_Half_ConcaveCornerCurveFlat_C",
    "Bevel_Half_ConvexCornerCurveFlat_C",
    "Bevel_Half_CornerStraight_C",
    "Bevel_Half_DeepCornerScoop_C",
    "Bevel_Half_Platform_C",
    "Bevel_Half_SSurveL_C",
    "Bevel_Half_SSurveR_C",
    "Bevel_Half_ShallowCornerHump_C",
    "Bevel_Half_ShallowCornerScoop_C",
    "Bevel_Half_SteepCornerHump_C",
    "Bevel_Half_Straight_C",
    "Bevel_Half_TightConcaveCornerCurveFlat_C",
    "Bevel_Half_Turn_C",
    "Bevel_Rail_C",
    "Bevel_Tall_Branch_C",
    "Bevel_Tall_Cap_C",
    "Bevel_Tall_CornerConcave_C",
    "Bevel_Tall_CornerStraight_C",
    "Bevel_Tall_Podium_C",
    "Bevel_Tall_Ring_C",
    "Bevel_Tall_SheerStraight_C",
    "Bevel_Tall_StraightPlatform_C",
    "Bevel_Tall_StraightWall_C",
    "MP_Cone_C",
    "MP_FlatGlassPlane_C",
    "MP_FlatRing_C",
    "MP_LaserTerminal_C",
    "MP_LightCard_01_C",
    "MP_LightCard_02_C",
    "MP_LightCard_03_C",
    "MP_LightCard_04_C",
    "MP_PlayerStart_C",
    "MP_Pyramid_C",
    "MP_RawPointLight_C",
    "MP_RawRectLight_C",
    "MP_RawSpotLight_C",
    "MP_RoundedBumper_C",
    "MP_RoundedGlassPlane1_C",
    "MP_RoundedTorus_C",
    "MP_SM_ConeBowl_C",
    "MP_SM_CornerScoop_C",
    "MP_SM_FullMediumBowl_C",
    "MP_SM_HalfShallowHoleBowl_C",
    "MP_SM_Hole_C",
    "MP_SM_QuarterMediumBowl_C",
    "MP_SM_QuarterShallowHoleBowl_C",
    "MP_ShallowBowlV2_C",
    "MP_TunnelHalf_C",
    "RubberBlock2_M_PlasticBase_C",
    "RubberCylinder_C",
};
const array<double> boxPieceSizes = {
    -175.00, -250.00, -187.50, 175.00, 250.00, 62.50,
    -1000.00, -1000.00, -125.00, 1000.00, 1000.00, 125.00,
    -265.00, -265.00, 0.00, 265.00, 265.00, 30.00,
    -150.00, -150.00, -8.99, 150.00, 150.00, 7.10,
    -250.00, -250.00, -500.00, 250.00, 250.00, 500.00,
    -250.00, -250.00, -346.50, 250.00, 250.00, 346.50,
    -250.00, -250.00, -250.00, 250.00, 250.00, 250.00,
    -500, -500, -433.013, 500, 500, 433.013,
    -125.09, -250.00, -500.00, 125.09, 250.00, 500.00,
    -125.09, -250.00, -346.50, 125.09, 250.00, 346.50,
    -250.00, -500.00, -500.00, 250.00, 500.00, 500.00,
    -0.00, -150.00, -150.00, 1003.19, 150.00, 164.49,
    0.00, -150.00, -150.00, 893.31, 150.00, 243.31,
    -0.00, -150.00, -150.00, 1000.27, 150.00, 207.70,
    -0.00, -150.00, -150.00, 953.35, 150.00, 350.96,
    -0.00, -150.00, -150.00, 711.62, 150.00, 561.62,
    -0.00, -150.00, -150.00, 1015.98, 150.00, 100.34,
    0.00, -150.00, -150.00, 1000.00, 150.00, -0.00,
    -125.00, -125.09, -500.00, 125.00, 125.09, 500.00,
    -125.00, -125.09, -346.50, 125.00, 125.09, 346.50,
    -250.00, -250.00, -500.00, 250.00, 250.00, 500.00,
    0.00, -150.00, -150.00, 1047.68, 150.00, 243.31,
    -0.00, -150.00, -150.00, 1056.22, 150.00, 292.53,
    0.00, -150.00, -150.00, 968.31, 150.00, 318.31,
    -0.00, -150.00, -150.00, 1031.96, 150.00, 350.67,
    -0.00, -150.00, -150.00, 786.62, 150.00, 636.62,
    0.00, -150.00, -150.00, 1000.00, 150.00, 150.00,
    -0.00, -150.00, -150.00, 1006.38, 150.00, 478.99,
    0.00, -150.00, -150.00, 555.54, 150.00, 189.63,
    -0.00, -150.00, -150.00, 581.15, 150.00, 199.30,
    -0.00, -150.00, -150.00, 559.15, 150.00, 159.15,
    -0.00, -238.79, -238.79, 500.00, 238.79, 238.79,
    -0.00, -150.00, -150.00, 500.00, 150.00, 150.00,
    -500, -500, -500, 500, 500, 500,
    -500.00, -500.00, -500.00, 500.00, 500.00, 500.00,
    -500.00, -250.00, -0.00, 500.00, 250.00, 100.00,
    -297.13, -37.50, -42.51, 37.50, 37.50, 36.22,
    -368.31, -250.00, 0.73, 368.31, 250.00, 368.31,
    -686.62, -250.00, 0.00, 686.62, 250.00, 686.62,
    -209.15, -250.00, 0.41, 209.15, 250.00, 209.15,
    -1030.53, -568.99, -0.00, 1030.53, 118.31, 368.31,
    -817.90, -677.50, 0.00, 34.46, 140.44, 268.49,
    -1000.00, -250.00, -0.00, 0.00, 118.31, 368.31,
    -50.00, -50.00, 0.00, 50.00, 50.00, 2000.00,
    -500.00, -500.00, 0.00, 500.00, 500.00, 1000.00,
    -500.00, -500.00, 0.01, 500.00, 500.00, 199.98,
    -506.38, -250.00, 0.16, 506.38, 250.00, 193.11,
    -485.51, -250.00, 0.34, 485.51, 250.00, 271.82,
    -993.63, -250.00, 0.00, 993.63, 250.00, 290.03,
    -935.67, -250.00, 0.65, 935.67, 250.00, 458.28,
    -262.76, -250.00, 0.08, 262.76, 250.00, 144.65,
    -260.43, -250.00, 0.18, 260.43, 250.00, 178.59,
    -500.00, -250.00, 0.00, 485.51, 250.00, 271.82,
    -250.00, -250.00, -0.00, 260.43, 250.00, 178.59,
    -500.00, -250.00, 0.00, 368.31, 250.00, 368.31,
    -250.00, -250.00, -0.00, 209.15, 250.00, 209.15,
    -966.54, -250.00, -341.51, 970.28, 250.00, 197.22,
    -1008.40, -250.00, 1.58, 1012.14, 250.00, 385.67,
    -50.00, -50.00, -100.00, 50.00, 50.00, 100.00,
    -626.93, -249.56, -0.00, 626.93, 363.24, 100.00,
    -1077.09, -549.70, -0.00, 1077.09, 250.00, 100.00,
    -249.72, -401.86, 0.00, 270.01, 401.86, 100.00,
    -500.00, -250.00, 0.00, 500.00, 250.00, 100.00,
    -500.00, -250.00, 0.00, 500.00, 250.00, 100.00,
    -1073.23, -548.87, 1.55, 1076.96, 249.32, 199.80,
    -499.79, -250.00, 0.34, 499.95, 250.00, 149.90,
    -250.00, -250.00, 0.00, 250.00, 250.00, 100.00,
    -50.00, -50.00, -50.00, 50.00, 50.00, 50.00,
    -435.78, -250.00, -1412.51, 435.78, 250.00, 231.48,
    -50.00, -50.00, -500.00, 50.00, 50.00, 500.00,
    -50.00, -50.00, 0.00, 50.00, 50.00, 500.00,
    -175.00, -250.00, -304.00, 525.00, 250.00, 62.50,
    -449.12, -636.56, -117.50, 449.12, 636.56, 117.50,
    -443.31, -886.62, -117.71, 533.99, 886.62, 373.69,
    -436.22, -250.00, -117.50, 500.00, 250.00, 318.31,
    -377.06, -256.52, -1111.41, 376.26, 250.00, 377.06,
    -886.62, -886.62, -96.66, 886.62, 886.62, 96.66,
    -886.62, -886.62, -117.50, 886.62, 886.62, 117.50,
    -533.24, -250.00, -117.50, 500.00, 250.00, 269.55,
    -377.06, -250.00, -377.06, 377.06, 250.00, 377.06,
    -377.06, -250.00, -377.06, 377.06, 250.00, 377.06,
    -588.72, -333.30, -117.50, 500.00, 250.00, 276.02,
    -544.36, -291.65, -196.76, 544.36, 291.65, 196.76,
    -211.46, -250.00, -435.78, 231.48, 250.00, 435.78,
    -886.81, -858.03, -377.06, 886.81, 858.03, 377.06,
    -909.81, -1122.03, -228.06, 863.81, 594.03, 526.06,
    -500.00, -250.00, -117.50, 500.00, 250.00, 117.50,
    -211.46, -250.00, 0.00, 231.48, 250.00, 435.78,
    -500.00, -375.00, -172.50, 386.62, 511.62, 62.50,
    -175.00, -250.00, -62.50, 175.00, 250.00, 62.50,
    -538.55, -125.00, -62.50, 538.55, 274.85, 62.50,
    -538.55, -274.85, -62.50, 538.55, 125.00, 62.50,
    -500.00, -125.00, -62.50, 500.00, 125.00, 62.50,
    -494.35, -125.00, -62.50, 494.35, 125.00, 230.66,
    -350.00, -250.00, -62.50, 350.00, 250.00, 62.50,
    -1076.93, -436.25, -62.50, 1076.93, 436.25, 62.50,
    -1076.93, -436.25, -62.50, 1076.93, 436.25, 62.50,
    -543.91, -125.00, -203.50, 543.91, 238.19, 62.50,
    -543.91, -125.00, -62.50, 543.91, 247.70, 203.50,
    -494.35, -125.00, -230.66, 494.35, 125.00, 62.50,
    -500.00, -250.00, -62.50, 500.00, 250.00, 62.50,
    -538.55, -125.00, -62.50, 538.55, 274.85, 62.50,
    -626.93, -375.00, -62.50, 626.93, 238.24, 62.50,
    0.00, -70.31, -33.05, 1062.25, 70.31, 33.05,
    -449.12, -636.56, -4924.00, 449.12, 636.56, 117.50,
    -175.00, -250.00, -5150.00, 175.00, 250.00, 62.50,
    -538.55, -125.00, -5059.00, 538.55, 274.85, 62.50,
    -500.00, -125.00, -5056.00, 500.00, 125.00, 62.50,
    -350.00, -250.00, -5023.00, 350.00, 250.00, 62.50,
    -886.62, -886.62, -7061.00, 886.62, 886.62, 117.50,
    -500.00, -250.00, -5118.50, 500.00, 250.00, 0.00,
    -500.00, -250.00, -6321.00, 500.00, 250.00, 117.50,
    -500.00, -250.00, -6863.00, 500.00, 250.00, 117.50,
    -150.00, -150.00, 0.00, 150.00, 150.00, 200.00,
    -5.00, -150.00, 0.00, 5.00, 150.00, 200.00,
    -1500.00, -160.00, -1500.00, 1500.00, 160.00, 1500.00,
    0.00, -18.71, -18.71, 7.12, 18.71, 18.71,
    -64.00, -64.00, -128.00, 64.00, 64.00, 0.00,
    -103.12, -103.12, -128.00, 103.12, 103.12, 0.00,
    -50.00, -50.00, 0.00, 50.00, 50.00, 100.00,
    -50.00, -50.00, -0.00, 50.00, 50.00, 100.00,
    -500.00, -500.00, 0.01, 500.00, 500.00, 199.98,
    -250.00, -250.00, 0.00, 250.00, 250.00, 200.00,
    -50.00, -50.00, -50.00, 50.00, 50.00, 50.00,
    -50.00, -50.00, -50.00, 50.00, 50.00, 50.00,
    -50.00, -50.00, -50.00, 50.00, 50.00, 50.00,
    -50.00, -49.99, 0.01, 49.99, 49.98, 99.99,
    -5.00, -138.58, 0.00, 59.47, 138.58, 200.00,
    -1150.00, -1150.00, 0.00, 1150.00, 1150.00, 300.00,
    -1153.12, -1153.12, -251.88, 1153.12, 1153.12, 251.88,
    -500.00, -500.00, -365.00, 500.00, 392.00, 500.00,
    -1000.00, -1000.00, -178.00, 1000.00, 1000.00, 500.00,
    -1000.00, 0.00, -125.00, 1000.00, 1000.00, 125.00,
    -400.00, -400.00, -25.00, 400.00, 400.00, 25.00,
    -0.00, -1000.00, -178.00, 1000.00, 0.00, 500.00,
    0.00, 0.00, -125.00, 1000.00, 1000.00, 125.00,
    -1000.00, -1000.00, -250.00, 1000.00, 1000.00, 250.00,
    -792.26, 0.00, 0.00, 792.26, 792.26, 96.00,
    -521.37, -61.20, -266.82, 521.37, 61.20, 266.82,
    -50.00, -50.00, 0.00, 50.00, 50.00, 200.00,
};

int BoxPieceSizeIndex(const string &in kind)
{
    uint first = 0, last = boxPieceClasses.length();
    while (first < last)
    {
        uint middle = first + (last - first) / 2;
        if (boxPieceClasses[middle] == kind) return int(middle) * 6;
        if (boxPieceClasses[middle] < kind) first = middle + 1;
        else last = middle;
    }
    return -1;
}

class BoxCurveProjection
{
    float left, top, right, bottom;
    bool projected;

    void Add(const SeamVector &in world)
    {
        float x, y;
        if (!Camera::Project(world.x, world.y, world.z, x, y)) return;
        if (!projected || x < left) left = x;
        if (!projected || x > right) right = x;
        if (!projected || y < top) top = y;
        if (!projected || y > bottom) bottom = y;
        projected = true;
    }

    bool TouchesBox() const
    {
        return projected && right >= boxSelectLeft && left <= boxSelectRight &&
               bottom >= boxSelectTop && top <= boxSelectBottom;
    }
}

class BoxPieceBounds
{
    float centerX, centerY;
    bool centerOnScreen, projected;
    float left, top, right, bottom;
    double x, y, z;
    array<double> worldAxes(9);
    array<double> halfSize(3);
    array<BoxCurveProjection> curveSections;
    array<SeamVector> curveCenters;
    double curveHitRadius;

    BoxPieceBounds(int id)
    {
        Measure(id);
    }

    void Measure(int id)
    {
        centerOnScreen = Editor::ScreenPosition(id, centerX, centerY);
        string kind = Editor::PieceClass(id);
        if (kind == "BP_Spline_C")
        {
            MeasureCurve(id);
            return;
        }
        int sizeIndex = BoxPieceSizeIndex(kind);
        if (sizeIndex < 0) return;

        double sx, sy, sz, pitch, yaw, roll;
        if (!Editor::GetLocation(id, x, y, z) || !Editor::GetScale(id, sx, sy, sz) ||
            !Editor::GetRotation(id, pitch, yaw, roll)) return;

        const double radians = 0.0174532925199433;
        double cp = Math::cos(pitch * radians), sp = Math::sin(pitch * radians);
        double cy = Math::cos(yaw * radians), syaw = Math::sin(yaw * radians);
        double cr = Math::cos(roll * radians), sr = Math::sin(roll * radians);
        worldAxes = {cp * cy, cp * syaw, sp,
                     sr * sp * cy - cr * syaw, sr * sp * syaw + cr * cy, -sr * cp,
                     -cr * sp * cy - sr * syaw, sr * cy - cr * sp * syaw, cr * cp};

        array<double> scale = {sx, sy, sz};
        for (uint axis = 0; axis < 3; axis++)
        {
            double min = boxPieceSizes[sizeIndex + axis];
            double max = boxPieceSizes[sizeIndex + axis + 3];
            double offset = (min + max) * scale[axis] * .5;
            halfSize[axis] = Math::abs((max - min) * scale[axis]) * .5;
            x += offset * worldAxes[axis * 3];
            y += offset * worldAxes[axis * 3 + 1];
            z += offset * worldAxes[axis * 3 + 2];
        }

        for (uint corner = 0; corner < 8; corner++)
        {
            double a = (corner & 1) == 0 ? -halfSize[0] : halfSize[0];
            double b = (corner & 2) == 0 ? -halfSize[1] : halfSize[1];
            double c = (corner & 4) == 0 ? -halfSize[2] : halfSize[2];
            float px, py;
            if (!Camera::Project(x + a * worldAxes[0] + b * worldAxes[3] + c * worldAxes[6],
                                 y + a * worldAxes[1] + b * worldAxes[4] + c * worldAxes[7],
                                 z + a * worldAxes[2] + b * worldAxes[5] + c * worldAxes[8], px, py)) continue;
            if (!projected || px < left) left = px;
            if (!projected || px > right) right = px;
            if (!projected || py < top) top = py;
            if (!projected || py > bottom) bottom = py;
            projected = true;
        }
    }

    void MeasureCurve(int id)
    {
        MaterialPiece pose;
        TrackPart part;
        if (!ReadTrackPart(id, pose, part) || part.centerline.length() < 2) return;
        SeamFrame actor = PieceSeamFrame(pose);
        SeamVector origin = SeamOrigin(pose);
        uint count = part.centerline.length();
        curveSections.resize(count - 1);
        double widest = pose.sx > pose.sy ? pose.sx : pose.sy;
        double below = Math::abs(part.curveBottom), above = Math::abs(part.curveTop);
        curveHitRadius = part.curveWidth * .5 * widest +
                         (below > above ? below : above) * pose.sz;
        for (uint i = 0; i < count; i++)
        {
            SeamVector center = origin + actor.Rotate(ScaleSeamVector(pose, part.centerline[i]));
            curveCenters.insertLast(center);
            SeamVector tangent = part.centerline[i + 1 < count ? i + 1 : i] -
                                 part.centerline[i > 0 ? i - 1 : i];
            SeamFrame frame(tangent, part.centerlineAcross[i]);
            for (int side = -1; side <= 1; side += 2)
                for (int layer = 0; layer < 2; layer++)
                {
                    double height = layer == 0 ? part.curveBottom : part.curveTop;
                    SeamVector offset = frame.right * (side * part.curveWidth * .5) + frame.up * height;
                    SeamVector point = center + actor.Rotate(ScaleSeamVector(pose, offset));
                    if (i > 0) curveSections[i - 1].Add(point);
                    if (i + 1 < count) curveSections[i].Add(point);
                }
        }
        SeamVector middle = curveCenters[count / 2];
        centerOnScreen = Camera::Project(middle.x, middle.y, middle.z, centerX, centerY);
        for (uint i = 0; i < curveSections.length(); i++)
        {
            BoxCurveProjection section = curveSections[i];
            if (!section.projected) continue;
            if (!projected || section.left < left) left = section.left;
            if (!projected || section.right > right) right = section.right;
            if (!projected || section.top < top) top = section.top;
            if (!projected || section.bottom > bottom) bottom = section.bottom;
            projected = true;
        }
    }

    bool TouchesBox() const
    {
        if (!projected || right < boxSelectLeft || left > boxSelectRight ||
            bottom < boxSelectTop || top > boxSelectBottom) return false;
        if (curveSections.isEmpty()) return true;
        for (uint i = 0; i < curveSections.length(); i++)
            if (curveSections[i].TouchesBox()) return true;
        return false;
    }

    bool ContainsHit(double wx, double wy, double wz) const
    {
        if (!curveCenters.isEmpty())
        {
            SeamVector hit(wx, wy, wz);
            for (uint i = 1; i < curveCenters.length(); i++)
            {
                SeamVector start = curveCenters[i - 1];
                SeamVector span = curveCenters[i] - start;
                double squared = span.Dot(span);
                double t = squared > .001 ? (hit - start).Dot(span) / squared : 0;
                t = t < 0 ? 0 : (t > 1 ? 1 : t);
                if ((hit - start - span * t).Size() <= curveHitRadius + 2) return true;
            }
            return false;
        }
        for (uint axis = 0; axis < 3; axis++)
        {
            double distance = (wx - x) * worldAxes[axis * 3] +
                              (wy - y) * worldAxes[axis * 3 + 1] +
                              (wz - z) * worldAxes[axis * 3 + 2];
            // Camera collision can extend slightly past the measured mesh.
            if (Math::abs(distance) > halfSize[axis] + 2) return false;
        }
        return true;
    }

    bool VisibleInBox() const
    {
        if (!projected) return false;
        float l = left > boxSelectLeft ? left : boxSelectLeft;
        float r = right < boxSelectRight ? right : boxSelectRight;
        float t = top > boxSelectTop ? top : boxSelectTop;
        float b = bottom < boxSelectBottom ? bottom : boxSelectBottom;
        if (l > r || t > b) return false;

        // Sample the center and points around it to catch partially exposed pieces.
        const array<float> sample = {.5f, .15f, .85f};
        for (uint row = 0; row < 3; row++)
        {
            for (uint col = 0; col < 3; col++)
            {
                double wx, wy, wz, nx, ny, nz;
                int surface;
                if (Camera::Pick(l + (r - l) * sample[col], t + (b - t) * sample[row],
                                 wx, wy, wz, nx, ny, nz, surface) && ContainsHit(wx, wy, wz)) return true;
            }
        }
        return false;
    }
}
