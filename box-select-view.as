UI::Dropdown@ boxViewChoice;
UI::Button@ boxViewFocus;
UI::Slider@ boxViewZoom;
UI::Text@ boxViewHint, boxViewDistanceLabel;
UI::Window@ boxViewInput;
bool boxViewOwnsCamera, boxViewFraming, boxViewMouseHeld;
int boxViewMode;
float boxViewMouseX, boxViewMouseY, boxViewWidth, boxViewHeight;
double boxViewX, boxViewY, boxViewZ, boxViewPitch, boxViewYaw;
double boxViewTravelX, boxViewTravelY, boxViewTravelZ, boxViewMaxDistance, boxViewLastDistance;
double boxViewFromX, boxViewFromY, boxViewFromZ;
int boxViewTarget = -1, boxViewTravelKey;
float boxViewTravelTime;
class BoxViewPoint
{
    double x, y, z;
}
array<BoxViewPoint> boxViewPoints;
array<int> boxViewPieces;
uint boxViewScanIndex;

double BoxViewMin(double a, double b)
{
    return a < b ? a : b;
}

double BoxViewMax(double a, double b)
{
    return a > b ? a : b;
}

class BoxViewBounds
{
    bool valid;
    double lowX, lowY, lowZ, highX, highY, highZ;

    void Include(double x, double y, double z)
    {
        if (!valid)
        {
            lowX = highX = x;
            lowY = highY = y;
            lowZ = highZ = z;
            valid = true;
            return;
        }
        lowX = BoxViewMin(lowX, x); highX = BoxViewMax(highX, x);
        lowY = BoxViewMin(lowY, y); highY = BoxViewMax(highY, y);
        lowZ = BoxViewMin(lowZ, z); highZ = BoxViewMax(highZ, z);
    }
}
BoxViewBounds boxViewTrack, boxViewSelection;

void BuildBoxSelectViews()
{
    KitText("View");
    @boxViewChoice = kit.AddDropdown(355);
    boxViewChoice.AddOption("Free camera");
    boxViewChoice.AddOption("Top down");
    boxViewChoice.AddOption("Left to right");
    boxViewChoice.AddOption("Right to left");
    boxViewChoice.AddOption("Front to back");
    boxViewChoice.AddOption("Back to front");
    boxViewChoice.AddOption("Bottom up");
    kit.NewRow();
    @boxViewFocus = kit.AddButton("Recenter view");
    kit.NewRow();
    @boxViewHint = KitText("Hold right-click to look. Drag with left-click to select. Use W, A, S, and D to move between track pieces.");
    @boxViewDistanceLabel = KitText("View distance");
    @boxViewZoom = kit.AddSlider(355);
    kit.NewRow();
    ShowBoxViewControls(false);

    @boxViewInput = UI::CreateWindow();
    boxViewInput.SetAnchor(0, 0);
    boxViewInput.SetPivot(0, 0);
    boxViewInput.SetPadding(0, 0);
    boxViewInput.SetBackground(0, 0, 0, .001f);
    boxViewInput.SetBlocksClicks(true);
    boxViewInput.zOrder = 90;
    boxViewInput.visible = false;
}

bool ReadBoxViewRay(double &out x, double &out y, double &out z,
                    double &out dx, double &out dy, double &out dz)
{
    float width, height;
    return UI::ScreenSize(width, height) &&
           Camera::Deproject(width * .5f, height * .5f, x, y, z, dx, dy, dz);
}

void ShowBoxViewControls(bool preset)
{
    boxViewFocus.visible = preset;
    boxViewHint.visible = preset;
    boxViewDistanceLabel.visible = preset;
    boxViewZoom.visible = preset;
}

void ReleaseBoxSelectView()
{
    if (boxViewOwnsCamera) Camera::Release();
    if (boxViewMode == 0) return;
    boxViewOwnsCamera = false;
    boxViewFraming = false;
    boxViewPieces.resize(0);
    boxViewPoints.resize(0);
    boxViewMode = 0;
    boxViewChoice.selected = 0;
    boxViewInput.visible = false;
    boxViewMouseHeld = false;
    ShowBoxViewControls(false);
}

double ClampBoxView(double value, double low, double high)
{
    return BoxViewMax(low, BoxViewMin(value, high));
}

void StartBoxViewFraming(int mode)
{
    boxViewMode = mode;
    boxViewTrack.valid = false;
    boxViewPoints.resize(0);
    boxViewTarget = -1;
    boxViewTravelKey = 0;
    boxViewMouseHeld = false;
    boxViewInput.visible = false;
    boxViewSelection.valid = false;
    array<int>@ selection = Editor::Selection();
    for (uint i = 0; i < selection.length(); i++)
    {
        double x, y, z;
        if (Editor::GetLocation(selection[i], x, y, z)) boxViewSelection.Include(x, y, z);
    }
    boxViewPieces = Editor::Pieces();
    boxViewScanIndex = 0;
    boxViewFraming = true;
    boxViewHint.text = "Finding the track bounds...";
    ShowBoxViewControls(true);
}

bool BoxViewOverhead()
{
    return boxViewMode == 1 || boxViewMode == 6;
}

bool BoxViewAlongX()
{
    return boxViewMode == 2 || boxViewMode == 3;
}

double BoxViewDistance()
{
    return 100 + (boxViewMaxDistance - 100) * boxViewZoom.value * boxViewZoom.value;
}

void ApplyBoxSelectView()
{
    double distance = BoxViewDistance();
    if (distance != boxViewLastDistance)
    {
        boxViewLastDistance = distance;
        boxViewDistanceLabel.text = "View distance: " + int(distance / 100) + " m";
    }
    double x = boxViewTravelX, y = boxViewTravelY, z = boxViewTravelZ;
    if (BoxViewOverhead())
        z += boxViewMode == 1 ? distance : -distance;
    else if (BoxViewAlongX())
        y += boxViewMode == 2 ? -distance : distance;
    else
        x += boxViewMode == 4 ? -distance : distance;
    Camera::Set(x, y, z, boxViewPitch, boxViewYaw, 80);
}

void FinishBoxViewFraming()
{
    boxViewFraming = false;
    boxViewPieces.resize(0);
    if (!boxViewTrack.valid)
    {
        double x, y, z, dx, dy, dz;
        if (!ReadBoxViewRay(x, y, z, dx, dy, dz)) return;
        boxViewTrack.Include(x + dx * 2500, y + dy * 2500, z + dz * 2500);
    }

    BoxViewBounds focus = boxViewTrack;
    if (boxViewSelection.valid) focus = boxViewSelection;
    boxViewX = (focus.lowX + focus.highX) * .5;
    boxViewY = (focus.lowY + focus.highY) * .5;
    boxViewZ = (focus.lowZ + focus.highZ) * .5;
    boxViewTravelX = ClampBoxView(boxViewX, boxViewTrack.lowX, boxViewTrack.highX);
    boxViewTravelY = ClampBoxView(boxViewY, boxViewTrack.lowY, boxViewTrack.highY);
    boxViewTravelZ = ClampBoxView(boxViewZ, boxViewTrack.lowZ, boxViewTrack.highZ);

    double halfX = (focus.highX - focus.lowX) * .5;
    double halfY = (focus.highY - focus.lowY) * .5;
    double halfZ = (focus.highZ - focus.lowZ) * .5;
    double front = BoxViewOverhead() ? halfZ : (BoxViewAlongX() ? halfY : halfX);
    double width = BoxViewAlongX() || BoxViewOverhead() ? halfX : halfY;
    double height = BoxViewOverhead() ? halfY : halfZ;
    double distance = BoxViewMax(boxViewSelection.valid ? 1200.0 : 2500.0,
                               front + BoxViewMax(width * 1.6, height * 2.8) + 400);
    boxViewMaxDistance = BoxViewMax(50000.0, distance * 1.5);
    boxViewZoom.value = float(Math::sqrt((distance - 100) / (boxViewMaxDistance - 100)));
    boxViewPitch = BoxViewOverhead() ? (boxViewMode == 1 ? -89.99 : 89.99) : 0;
    boxViewYaw = boxViewMode == 3 ? -90 : (boxViewMode == 4 ? 0 : (boxViewMode == 5 ? 180 : 90));

    if (!boxViewOwnsCamera && !Camera::Take())
    {
        boxSelectStatus.text = "Another tool is using the camera.";
        ReleaseBoxSelectView();
        return;
    }
    boxViewOwnsCamera = true;
    boxViewHint.text = "Hold right-click to look. Drag with left-click to select. Use W, A, S, and D to move between track pieces.";
    ApplyBoxSelectView();
}

void ScanBoxViewBounds()
{
    uint end = boxViewScanIndex + 224;
    for (; boxViewScanIndex < end && boxViewScanIndex < boxViewPieces.length(); boxViewScanIndex++)
    {
        BoxViewPoint point;
        if (!Editor::GetLocation(boxViewPieces[boxViewScanIndex], point.x, point.y, point.z)) continue;
        boxViewTrack.Include(point.x, point.y, point.z);
        boxViewPoints.insertLast(point);
    }
    if (boxViewScanIndex == boxViewPieces.length()) FinishBoxViewFraming();
}

bool BoxViewPointer(float &out x, float &out y)
{
    float width, height;
    return UI::ScreenSize(width, height) && Input::MousePosition(x, y) && !kit.hovered &&
           x >= width * .21f && y >= height * .10f && y < height * .94f;
}

bool BoxViewCanDrag()
{
    float x, y;
    return boxViewOwnsCamera && !boxViewMouseHeld && boxViewTarget < 0 && !Plugins::ManagerShown() &&
           !Input::Down(Input::MouseRight) && BoxViewPointer(x, y);
}

int FindBoxViewPoint(double dx, double dy, double dz)
{
    double best = 1e30;
    int found = -1;
    for (uint i = 0; i < boxViewPoints.length(); i++)
    {
        BoxViewPoint p = boxViewPoints[i];
        double x = p.x - boxViewTravelX, y = p.y - boxViewTravelY, z = p.z - boxViewTravelZ;
        double distance = x * x + y * y + z * z;
        double ahead = x * dx + y * dy + z * dz;
        if (ahead < 8 || ahead * ahead < distance * .16) continue;
        // Prefer close pieces in the chosen direction. Re-aim to take a turn or follow another branch.
        double score = distance * (5 - 4 * ahead * ahead / distance);
        if (score >= best) continue;
        best = score;
        found = int(i);
    }
    return found;
}

void StartBoxViewTravel(int key)
{
    double radians = .0174532925199433;
    double yaw = boxViewYaw * radians, pitch = boxViewPitch * radians;
    double x, y, z;
    bool forward = key == 1 || key == 2;
    double sign = key == 1 || key == 4 ? 1 : -1;
    if (forward)
    {
        double horizontal = Math::cos(pitch);
        // Looking almost straight down or up, W and S pan across the screen.
        if (BoxViewOverhead() && Math::abs(horizontal) < .18)
        {
            x = Math::cos(yaw) * (pitch < 0 ? 1 : -1);
            y = Math::sin(yaw) * (pitch < 0 ? 1 : -1);
        }
        else
        {
            x = Math::cos(yaw) * horizontal;
            y = Math::sin(yaw) * horizontal;
            z = Math::sin(pitch);
        }
    }
    else
    {
        x = -Math::sin(yaw);
        y = Math::cos(yaw);
    }
    boxViewTarget = FindBoxViewPoint(sign * x, sign * y, sign * z);
    if (boxViewTarget < 0 && forward)
        boxViewTarget = FindBoxViewPoint(0, 0, sign);
    if (boxViewTarget < 0) return;
    boxViewFromX = boxViewTravelX;
    boxViewFromY = boxViewTravelY;
    boxViewFromZ = boxViewTravelZ;
    boxViewTravelTime = 0;
}

bool TravelBoxView(float dt)
{
    bool controls = !kit.hovered && !Input::Down(Input::Key(17)) && !Input::Down(Input::Key(18));
    int key = 0;
    if (controls)
    {
        if (Input::Down(Input::W)) key = 1;
        else if (Input::Down(Input::S)) key = 2;
        else if (Input::Down(Input::A)) key = 3;
        else if (Input::Down(Input::D)) key = 4;
    }
    if (boxViewTarget < 0 && key != 0 && key != boxViewTravelKey)
        StartBoxViewTravel(key);
    boxViewTravelKey = key;
    if (boxViewTarget < 0) return false;

    // A short easing transition stays between the two positions taken from the track.
    boxViewTravelTime += BoxViewMin(dt, .05f);
    double progress = BoxViewMin(1.0, boxViewTravelTime / .19);
    double eased = progress * progress * (3 - 2 * progress);
    BoxViewPoint point = boxViewPoints[boxViewTarget];
    boxViewTravelX = boxViewFromX + (point.x - boxViewFromX) * eased;
    boxViewTravelY = boxViewFromY + (point.y - boxViewFromY) * eased;
    boxViewTravelZ = boxViewFromZ + (point.z - boxViewFromZ) * eased;
    if (progress >= 1)
    {
        boxViewTarget = -1;
        boxViewTravelKey = 0;
    }
    return true;
}

bool UpdateBoxViewLook(float dt)
{
    float x, y, width, height;
    bool held = Input::Down(Input::MouseRight) && UI::ScreenSize(width, height) &&
        (boxViewMouseHeld ? Input::MousePosition(x, y) : BoxViewPointer(x, y));
    bool moved = false;
    if (held && boxViewMouseHeld)
    {
        double dx = (x - boxViewMouseX) * 220.0 / width;
        double dy = (y - boxViewMouseY) * 180.0 / height;
        double turn = 120 * BoxViewMin(dt, .05);
        if (x >= width * .98f) dx += turn;
        else if (x <= width * .02f) dx -= turn;
        boxViewYaw = (boxViewYaw + dx) % 360.0;
        boxViewPitch = ClampBoxView(boxViewPitch - dy, -89.99, 89.99);
        moved = dx != 0 || dy != 0;
    }
    boxViewMouseHeld = held;
    if (held)
    {
        boxViewMouseX = x;
        boxViewMouseY = y;
    }
    return moved;
}

void SuspendBoxViewInput()
{
    boxViewInput.visible = false;
    boxViewMouseHeld = false;
}

void UpdateBoxSelectView(float dt)
{
    int mode = boxViewChoice.selected;
    if (mode == 0)
    {
        ReleaseBoxSelectView();
        return;
    }
    if (Plugins::ManagerShown())
    {
        SuspendBoxViewInput();
        return;
    }
    if (mode != boxViewMode || boxViewFocus.Clicked()) StartBoxViewFraming(mode);
    if (boxViewFraming)
    {
        ScanBoxViewBounds();
        return;
    }
    if (!boxViewOwnsCamera) return;
    float width, height;
    if (UI::ScreenSize(width, height) && (boxViewWidth != width || boxViewHeight != height))
    {
        boxViewWidth = width;
        boxViewHeight = height;
        boxViewInput.SetRect(width * .21f, height * .10f, width * .79f, height * .84f);
    }
    if (!boxViewInput.visible) boxViewInput.visible = true;
    bool turned = UpdateBoxViewLook(dt);
    if (turned && boxViewTarget < 0) boxViewTravelKey = 0;
    bool traveled = TravelBoxView(dt);
    if (turned || traveled || BoxViewDistance() != boxViewLastDistance) ApplyBoxSelectView();
}
