-- ╔══════════════════════════════════════════════╗
-- ║     BRAINROTS PANEL  |  by DukunBrainrots    ║
-- ║     Dark Elegant Edition (Modified)          ║
-- ╚══════════════════════════════════════════════╝
-- LocalScript → taruh di StarterPlayerScripts

local Players        = game:GetService("Players")
local UserInput      = game:GetService("UserInputService")
local RunService     = game:GetService("RunService")
local TweenService   = game:GetService("TweenService")
local DataStore      = game:GetService("DataStoreService")

local player    = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid  = character:WaitForChild("Humanoid")
local rootPart  = character:WaitForChild("HumanoidRootPart")

-- ─── STATE ────────────────────────────────────────────────────────────────────
local flying        = false
local godMode       = false
local noclip        = false
local infiniteJump  = false
local resetCD       = false
local currentSpeed  = 16
local noHoldDelay   = false
local holdDelayConn = nil

local flyConn, noclipConn, godConn, ijConn
local bodyVel, bodyGyro

-- Waypoints disimpan di table (persistent selama session via _G)
if not _G.BrainrotWaypoints then
    _G.BrainrotWaypoints = {}
end
local waypoints = _G.BrainrotWaypoints

-- ─── CHARACTER RESPAWN ────────────────────────────────────────────────────────
player.CharacterAdded:Connect(function(newChar)
    character = newChar
    humanoid  = newChar:WaitForChild("Humanoid")
    rootPart  = newChar:WaitForChild("HumanoidRootPart")
    flying    = false
    if flyConn   then flyConn:Disconnect()   end
    if noclipConn then noclipConn:Disconnect() end
    if holdDelayConn then holdDelayConn:Disconnect() end

    -- Reset speed
    humanoid.WalkSpeed = currentSpeed
end)

-- ─── UTILITY ──────────────────────────────────────────────────────────────────
local function notify(title, msg)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title, Text = msg, Duration = 3
        })
    end)
end

local function tweenBG(obj, color, t)
    TweenService:Create(obj, TweenInfo.new(t or 0.2), {BackgroundColor3 = color}):Play()
end

-- ─── SPEED ────────────────────────────────────────────────────────────────────
local function setSpeed(v)
    currentSpeed = math.clamp(v, 1, 1000)
    if humanoid then humanoid.WalkSpeed = currentSpeed end
end

-- ─── NO HOLD DELAY ────────────────────────────────────────────────────────────
local function toggleNoHoldDelay()
    noHoldDelay = not noHoldDelay

    if holdDelayConn then
        holdDelayConn:Disconnect()
        holdDelayConn = nil
    end

    if noHoldDelay then
        holdDelayConn = RunService.Heartbeat:Connect(function()
            if humanoid and humanoid.MoveDirection.Magnitude > 0 then
                humanoid:Move(humanoid.MoveDirection, false)
            end
        end)
    end
end

-- ─── FLY ──────────────────────────────────────────────────────────────────────
local function startFly()
    if flying then return end
    flying = true
    humanoid.PlatformStand = true
    bodyVel = Instance.new("BodyVelocity")
    bodyVel.MaxForce = Vector3.new(1e6,1e6,1e6)
    bodyVel.Velocity  = Vector3.zero
    bodyVel.Parent    = rootPart
    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque = Vector3.new(1e6,1e6,1e6)
    bodyGyro.D = 50
    bodyGyro.Parent = rootPart
    flyConn = RunService.Heartbeat:Connect(function()
        if not flying then return end
        local cam = workspace.CurrentCamera
        local dir = Vector3.zero
        if UserInput:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector  end
        if UserInput:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector  end
        if UserInput:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
        if UserInput:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
        if UserInput:IsKeyDown(Enum.KeyCode.Space)       then dir += Vector3.new(0,1,0) end
        if UserInput:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0,1,0) end
        bodyVel.Velocity = dir.Magnitude > 0 and dir.Unit * 60 or Vector3.zero
        bodyGyro.CFrame  = cam.CFrame
    end)
end

local function stopFly()
    flying = false
    if humanoid   then humanoid.PlatformStand = false end
    if flyConn    then flyConn:Disconnect()            end
    if bodyVel    then bodyVel:Destroy()               end
    if bodyGyro   then bodyGyro:Destroy()              end
end

-- ─── NOCLIP ───────────────────────────────────────────────────────────────────
local function toggleNoclip()
    noclip = not noclip
    if noclip then
        noclipConn = RunService.Stepped:Connect(function()
            if character then
                for _, p in pairs(character:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end
            end
        end)
    else
        if noclipConn then noclipConn:Disconnect() end
        for _, p in pairs(character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = true end
        end
    end
end

-- ─── GOD MODE ─────────────────────────────────────────────────────────────────
local function toggleGod()
    godMode = not godMode
    if godMode then
        humanoid.MaxHealth = math.huge
        humanoid.Health    = math.huge
        godConn = humanoid.HealthChanged:Connect(function()
            if godMode then humanoid.Health = math.huge end
        end)
    else
        if godConn then godConn:Disconnect() end
        humanoid.MaxHealth = 100
        humanoid.Health    = 100
    end
end

-- ─── INFINITE JUMP ────────────────────────────────────────────────────────────
local function toggleIJ()
    infiniteJump = not infiniteJump
    if infiniteJump then
        ijConn = UserInput.JumpRequest:Connect(function()
            if infiniteJump and humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
    else
        if ijConn then ijConn:Disconnect() end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════════
--  GUI
-- ═══════════════════════════════════════════════════════════════════════════════

-- Warna Tema
local C = {
    bg        = Color3.fromRGB(8,  8,  12),
    panel     = Color3.fromRGB(13, 13, 20),
    header    = Color3.fromRGB(18, 18, 28),
    border    = Color3.fromRGB(60, 40, 100),
    accent    = Color3.fromRGB(130, 60, 255),
    accentHi  = Color3.fromRGB(170, 100, 255),
    btnBase   = Color3.fromRGB(22, 18, 35),
    btnHover  = Color3.fromRGB(35, 28, 55),
    green     = Color3.fromRGB(40, 200, 100),
    red       = Color3.fromRGB(200, 50, 50),
    orange    = Color3.fromRGB(220, 150, 30),
    blue      = Color3.fromRGB(40, 120, 230),
    dimText   = Color3.fromRGB(140, 120, 180),
    white     = Color3.fromRGB(240, 235, 255),
    subText   = Color3.fromRGB(90, 80, 120),
}

-- Root ScreenGui
local sg = Instance.new("ScreenGui")
sg.Name            = "DukunBrainrotsGui"
sg.ResetOnSpawn    = false
sg.ZIndexBehavior  = Enum.ZIndexBehavior.Sibling
sg.Parent          = player:WaitForChild("PlayerGui")

-- ─── Fungsi bantu corner & stroke ─────────────────────────────────────────────
local function corner(obj, r)
    local c = Instance.new("UICorner", obj)
    c.CornerRadius = UDim.new(0, r or 8)
    return c
end
local function stroke(obj, color, thick)
    local s = Instance.new("UIStroke", obj)
    s.Color     = color or C.border
    s.Thickness = thick or 1
    return s
end
local function label(parent, text, size, color, font, xa, ya)
    local l = Instance.new("TextLabel", parent)
    l.Size                = UDim2.new(1,0,1,0)
    l.BackgroundTransparency = 1
    l.Text                = text
    l.TextSize            = size or 12
    l.TextColor3          = color or C.white
    l.Font                = font or Enum.Font.GothamBold
    l.TextXAlignment      = xa or Enum.TextXAlignment.Left
    l.TextYAlignment      = ya or Enum.TextYAlignment.Center
    return l
end

-- ─── TOGGLE BUTTON (muncul saat panel tertutup) ───────────────────────────────
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size             = UDim2.new(0, 42, 0, 42)
toggleBtn.Position         = UDim2.new(0, 14, 0.46, 0)
toggleBtn.Text             = "🧠"
toggleBtn.TextSize         = 20
toggleBtn.BackgroundColor3 = C.accent
toggleBtn.TextColor3       = C.white
toggleBtn.Font             = Enum.Font.GothamBold
toggleBtn.BorderSizePixel  = 0
toggleBtn.ZIndex           = 20
toggleBtn.Parent           = sg
corner(toggleBtn, 12)
stroke(toggleBtn, C.accentHi, 1)

-- Tooltip kecil
local tipLbl = Instance.new("TextLabel", toggleBtn)
tipLbl.Size             = UDim2.new(0, 110, 0, 22)
tipLbl.Position         = UDim2.new(1, 6, 0.5, -11)
tipLbl.BackgroundColor3 = C.header
tipLbl.TextColor3       = C.dimText
tipLbl.Font             = Enum.Font.Gotham
tipLbl.TextSize         = 10
tipLbl.Text             = "Brainrots Panel"
tipLbl.BorderSizePixel  = 0
tipLbl.ZIndex           = 21
tipLbl.Visible          = false
corner(tipLbl, 6)

toggleBtn.MouseEnter:Connect(function() tipLbl.Visible = true  end)
toggleBtn.MouseLeave:Connect(function() tipLbl.Visible = false end)

-- Drag toggleBtn
local function makeDraggable(btn, refObj)
    local dragging, dragStart, startPos = false, nil, nil
    btn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = i.Position; startPos = refObj.Position
        end
    end)
    btn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInput.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local d = i.Position - dragStart
            refObj.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
end
makeDraggable(toggleBtn, toggleBtn)

-- ─── PANEL UTAMA ──────────────────────────────────────────────────────────────
local PANEL_W, PANEL_H = 260, 520
local panel = Instance.new("Frame")
panel.Size             = UDim2.new(0, PANEL_W, 0, PANEL_H)
panel.Position         = UDim2.new(0, 14, 0.5, -PANEL_H/2)
panel.BackgroundColor3 = C.panel
panel.BorderSizePixel  = 0
panel.Visible          = false
panel.ClipsDescendants = true
panel.ZIndex           = 10
panel.Parent           = sg
corner(panel, 14)
stroke(panel, C.border, 1.5)

-- ─── HEADER ───────────────────────────────────────────────────────────────────
local header = Instance.new("Frame")
header.Size             = UDim2.new(1, 0, 0, 48)
header.BackgroundColor3 = C.header
header.BorderSizePixel  = 0
header.ZIndex           = 11
header.Parent           = panel
corner(header, 14)
-- Tutup sudut bawah header
local headerFix = Instance.new("Frame")
headerFix.Size             = UDim2.new(1,0,0,14)
headerFix.Position         = UDim2.new(0,0,1,-14)
headerFix.BackgroundColor3 = C.header
headerFix.BorderSizePixel  = 0
headerFix.ZIndex           = 11
headerFix.Parent           = header

-- Ikon + Judul
local iconLbl = Instance.new("TextLabel")
iconLbl.Size             = UDim2.new(0, 30, 0, 30)
iconLbl.Position         = UDim2.new(0, 12, 0.5, -15)
iconLbl.Text             = "🧠"
iconLbl.TextSize         = 18
iconLbl.BackgroundTransparency = 1
iconLbl.ZIndex           = 12
iconLbl.Parent           = header

local titleLbl = Instance.new("TextLabel")
titleLbl.Size            = UDim2.new(1, -90, 1, 0)
titleLbl.Position        = UDim2.new(0, 46, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text            = "Brainrots Panel"
titleLbl.TextSize        = 13
titleLbl.Font            = Enum.Font.GothamBold
titleLbl.TextColor3      = C.white
titleLbl.TextXAlignment  = Enum.TextXAlignment.Left
titleLbl.TextYAlignment  = Enum.TextYAlignment.Center
titleLbl.ZIndex          = 12
titleLbl.Parent          = header

local byLbl = Instance.new("TextLabel")
byLbl.Size               = UDim2.new(1,-90,0,16)
byLbl.Position           = UDim2.new(0,46,0,26)
byLbl.BackgroundTransparency = 1
byLbl.Text               = "by DukunBrainrots"
byLbl.TextSize           = 9
byLbl.Font               = Enum.Font.Gotham
byLbl.TextColor3         = C.subText
byLbl.TextXAlignment     = Enum.TextXAlignment.Left
byLbl.ZIndex             = 12
byLbl.Parent             = header

-- Tombol SILANG (tutup)
local closeBtn = Instance.new("TextButton")
closeBtn.Size             = UDim2.new(0, 28, 0, 28)
closeBtn.Position         = UDim2.new(1, -38, 0.5, -14)
closeBtn.Text             = "✕"
closeBtn.TextSize         = 14
closeBtn.Font             = Enum.Font.GothamBold
closeBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
closeBtn.TextColor3       = C.white
closeBtn.BorderSizePixel  = 0
closeBtn.ZIndex           = 13
closeBtn.Parent           = header
corner(closeBtn, 8)

-- Drag panel via header
local function makePanelDraggable(dragHandle, target)
    local dragging, dragStart, startPos = false, nil, nil
    dragHandle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = i.Position; startPos = target.Position
        end
    end)
    dragHandle.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UserInput.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local d = i.Position - dragStart
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
end
makePanelDraggable(header, panel)

-- ─── SCROLL AREA ──────────────────────────────────────────────────────────────
local scroll = Instance.new("ScrollingFrame")
scroll.Size                 = UDim2.new(1, 0, 1, -48)
scroll.Position             = UDim2.new(0, 0, 0, 48)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness   = 3
scroll.ScrollBarImageColor3 = C.accent
scroll.BorderSizePixel      = 0
scroll.CanvasSize           = UDim2.new(0,0,0,0)
scroll.ZIndex               = 11
scroll.Parent               = panel

local listLayout = Instance.new("UIListLayout", scroll)
listLayout.Padding    = UDim.new(0, 6)
listLayout.SortOrder  = Enum.SortOrder.LayoutOrder

local padding = Instance.new("UIPadding", scroll)
padding.PaddingLeft   = UDim.new(0, 10)
padding.PaddingRight  = UDim.new(0, 10)
padding.PaddingTop    = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)

listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 20)
end)

-- ─── BUILDER HELPERS ──────────────────────────────────────────────────────────
local orderN = 0
local function nextOrder() orderN += 1; return orderN end

-- Section label
local function secLabel(txt)
    local f = Instance.new("Frame")
    f.Size             = UDim2.new(1, 0, 0, 28)
    f.BackgroundTransparency = 1
    f.LayoutOrder      = nextOrder()
    f.Parent           = scroll

    local line = Instance.new("Frame", f)
    line.Size          = UDim2.new(1, 0, 0, 1)
    line.Position      = UDim2.new(0, 0, 0.5, 0)
    line.BackgroundColor3 = C.border
    line.BorderSizePixel = 0

    local bg = Instance.new("Frame", f)
    bg.Size            = UDim2.new(0, 0, 1, 0)
    bg.BackgroundTransparency = 1
    bg.AutomaticSize   = Enum.AutomaticSize.X

    local lbl = Instance.new("TextLabel", bg)
    lbl.Size           = UDim2.new(0, 0, 1, 0)
    lbl.AutomaticSize  = Enum.AutomaticSize.X
    lbl.BackgroundColor3 = C.panel
    lbl.Text           = "  "..txt.."  "
    lbl.TextSize       = 10
    lbl.Font           = Enum.Font.GothamBold
    lbl.TextColor3     = C.accentHi
    lbl.BorderSizePixel = 0
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex         = 12
    return f
end

-- Tombol tunggal
local function mkBtn(txt, color)
    local b = Instance.new("TextButton")
    b.Size             = UDim2.new(1, 0, 0, 38)
    b.BackgroundColor3 = color or C.btnBase
    b.Text             = txt
    b.TextColor3       = C.white
    b.Font             = Enum.Font.GothamBold
    b.TextSize         = 12
    b.BorderSizePixel  = 0
    b.LayoutOrder      = nextOrder()
    b.ZIndex           = 12
    b.Parent           = scroll
    corner(b, 8)
    local origColor = color or C.btnBase
    b.MouseEnter:Connect(function()
        tweenBG(b, origColor:Lerp(Color3.new(1,1,1), 0.08), 0.15)
    end)
    b.MouseLeave:Connect(function()
        tweenBG(b, origColor, 0.15)
    end)
    return b
end

-- Dua tombol sejajar
local function mkRow(tA, cA, tB, cB)
    local f = Instance.new("Frame")
    f.Size             = UDim2.new(1, 0, 0, 38)
    f.BackgroundTransparency = 1
    f.LayoutOrder      = nextOrder()
    f.Parent           = scroll

    local function half(txt, color, side)
        local b = Instance.new("TextButton", f)
        b.Size             = UDim2.new(0.49, 0, 1, 0)
        b.Position         = UDim2.new(side == "L" and 0 or 0.51, 0, 0, 0)
        b.Text             = txt
        b.BackgroundColor3 = color
        b.TextColor3       = C.white
        b.Font             = Enum.Font.GothamBold
        b.TextSize         = 11
        b.BorderSizePixel  = 0
        b.ZIndex           = 12
        corner(b, 8)
        local orig = color
        b.MouseEnter:Connect(function() tweenBG(b, orig:Lerp(Color3.new(1,1,1),0.10), 0.15) end)
        b.MouseLeave:Connect(function() tweenBG(b, orig, 0.15) end)
        return b
    end
    return half(tA, cA, "L"), half(tB, cB, "R")
end

-- Tampilan nilai (label non-interaktif)
local function mkInfoRow(txt)
    local f = Instance.new("Frame")
    f.Size             = UDim2.new(1, 0, 0, 30)
    f.BackgroundColor3 = Color3.fromRGB(16, 13, 26)
    f.BorderSizePixel  = 0
    f.LayoutOrder      = nextOrder()
    f.Parent           = scroll
    corner(f, 8)
    stroke(f, C.border, 1)
    local l = Instance.new("TextLabel", f)
    l.Size             = UDim2.new(1, -12, 1, 0)
    l.Position         = UDim2.new(0, 12, 0, 0)
    l.BackgroundTransparency = 1
    l.Text             = txt
    l.TextSize         = 12
    l.Font             = Enum.Font.GothamBold
    l.TextColor3       = C.dimText
    l.TextXAlignment   = Enum.TextXAlignment.Left
    l.ZIndex           = 12
    return f, l
end

-- Slider
local function mkSlider(min, max, default, callback)
    local f = Instance.new("Frame")
    f.Size             = UDim2.new(1, 0, 0, 50)
    f.BackgroundColor3 = Color3.fromRGB(16, 13, 26)
    f.BorderSizePixel  = 0
    f.LayoutOrder      = nextOrder()
    f.Parent           = scroll
    corner(f, 8)
    stroke(f, C.border, 1)

    local title = Instance.new("TextLabel", f)
    title.Size             = UDim2.new(1, -12, 0, 20)
    title.Position         = UDim2.new(0, 12, 0, 4)
    title.BackgroundTransparency = 1
    title.Text             = "Speed: "..default
    title.TextSize         = 12
    title.Font             = Enum.Font.GothamBold
    title.TextColor3       = C.white
    title.TextXAlignment   = Enum.TextXAlignment.Left
    title.ZIndex           = 12

    local sliderBg = Instance.new("Frame", f)
    sliderBg.Size             = UDim2.new(1, -24, 0, 8)
    sliderBg.Position         = UDim2.new(0, 12, 0, 30)
    sliderBg.BackgroundColor3 = Color3.fromRGB(30, 25, 45)
    sliderBg.BorderSizePixel  = 0
    sliderBg.ZIndex           = 12
    corner(sliderBg, 4)

    local slider = Instance.new("Frame", sliderBg)
    slider.Size             = UDim2.new(0.5, 0, 1, 0)
    slider.BackgroundColor3 = C.accent
    slider.BorderSizePixel  = 0
    slider.ZIndex           = 13
    corner(slider, 4)

    local function updateSlider(value)
        local percent = (value - min) / (max - min)
        slider.Size = UDim2.new(percent, 0, 1, 0)
        title.Text = "Speed: "..math.floor(value)
        callback(value)
    end

    local dragging = false
    sliderBg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            local pos = input.Position.X - sliderBg.AbsolutePosition.X
            local percent = math.clamp(pos / sliderBg.AbsoluteSize.X, 0, 1)
            local value = min + (max - min) * percent
            updateSlider(value)
        end
    end)

    sliderBg.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)

    UserInput.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local pos = input.Position.X - sliderBg.AbsolutePosition.X
            local percent = math.clamp(pos / sliderBg.AbsoluteSize.X, 0, 1)
            local value = min + (max - min) * percent
            updateSlider(value)
        end
    end)

    updateSlider(default)
    return f, updateSlider
end

-- ═══════════════════════════════════════════════════════════════════════════════
--  BUILD KONTEN
-- ═══════════════════════════════════════════════════════════════════════════════

-- ── SPEED ─────────────────────────────────────────────────────────────────────
secLabel("⚡  SPEED")

local speedSlider, updateSpeed = mkSlider(1, 1000, currentSpeed, setSpeed)

local spPlus, spMinus = mkRow("＋ 10", C.green, "－ 10", C.red)
local spReset = mkBtn("↺  Reset Speed (16)", C.btnBase)

spPlus.MouseButton1Click:Connect(function()
    setSpeed(currentSpeed + 10)
    updateSpeed(currentSpeed)
end)
spMinus.MouseButton1Click:Connect(function()
    setSpeed(currentSpeed - 10)
    updateSpeed(currentSpeed)
end)
spReset.MouseButton1Click:Connect(function()
    setSpeed(16)
    updateSpeed(16)
end)

-- ── NO HOLD DELAY ─────────────────────────────────────────────────────────────
local noHoldBtn = mkBtn("🏃  No Hold Delay  —  OFF", C.btnBase)
noHoldBtn.MouseButton1Click:Connect(function()
    toggleNoHoldDelay()
    noHoldBtn.Text = noHoldDelay and "🏃  No Hold Delay  —  ON" or "🏃  No Hold Delay  —  OFF"
    tweenBG(noHoldBtn, noHoldDelay and C.green or C.btnBase, 0.2)
end)

-- ── MOVEMENT ──────────────────────────────────────────────────────────────────
secLabel("🚀  MOVEMENT")

local flyBtn = mkBtn("✈   Fly  —  OFF", C.blue)
flyBtn.MouseButton1Click:Connect(function()
    if flying then
        stopFly()
        flyBtn.Text = "✈   Fly  —  OFF"
        tweenBG(flyBtn, C.blue, 0.2)
    else
        startFly()
        flyBtn.Text = "✈   Fly  —  ON"
        tweenBG(flyBtn, C.green, 0.2)
    end
end)

local ncBtn = mkBtn("👻  Noclip  —  OFF", C.btnBase)
ncBtn.MouseButton1Click:Connect(function()
    toggleNoclip()
    ncBtn.Text = noclip and "👻  Noclip  —  ON" or "👻  Noclip  —  OFF"
    tweenBG(ncBtn, noclip and C.green or C.btnBase, 0.2)
end)

local ijBtn = mkBtn("🦘  Infinite Jump  —  OFF", C.btnBase)
ijBtn.MouseButton1Click:Connect(function()
    toggleIJ()
    ijBtn.Text = infiniteJump and "🦘  Infinite Jump  —  ON" or "🦘  Infinite Jump  —  OFF"
    tweenBG(ijBtn, infiniteJump and C.green or C.btnBase, 0.2)
end)

-- ── SURVIVAL ──────────────────────────────────────────────────────────────────
secLabel("🛡️  SURVIVAL")

local godBtn = mkBtn("☀  God Mode  —  OFF", Color3.fromRGB(70, 50, 10))
godBtn.MouseButton1Click:Connect(function()
    toggleGod()
    godBtn.Text = godMode and "☀  God Mode  —  ON" or "☀  God Mode  —  OFF"
    tweenBG(godBtn, godMode and C.orange or Color3.fromRGB(70,50,10), 0.2)
end)

local rstBtn = mkBtn("💀  Reset Character", C.red)
rstBtn.MouseButton1Click:Connect(function()
    if resetCD then return end
    resetCD = true
    local char = player.Character
    if char then char:BreakJoints() end
    for i = 5, 1, -1 do
        rstBtn.Text = "⏳  Cooldown "..i.."s"
        task.wait(1)
    end
    resetCD = false
    rstBtn.Text = "💀  Reset Character"
end)

-- ── TELEPORT KE PLAYER ────────────────────────────────────────────────────────
secLabel("📍  TELEPORT KE PLAYER")

local tpContainer = Instance.new("Frame")
tpContainer.Size             = UDim2.new(1, 0, 0, 90)
tpContainer.BackgroundColor3 = Color3.fromRGB(14, 11, 22)
tpContainer.BorderSizePixel  = 0
tpContainer.LayoutOrder      = nextOrder()
tpContainer.Parent           = scroll
corner(tpContainer, 8)
stroke(tpContainer, C.border, 1)

local tpScroll = Instance.new("ScrollingFrame", tpContainer)
tpScroll.Size                 = UDim2.new(1, -6, 1, -6)
tpScroll.Position             = UDim2.new(0, 3, 0, 3)
tpScroll.BackgroundTransparency = 1
tpScroll.ScrollBarThickness   = 3
tpScroll.ScrollBarImageColor3 = C.accent
tpScroll.BorderSizePixel      = 0
tpScroll.ZIndex               = 12

local tpLL = Instance.new("UIListLayout", tpScroll)
tpLL.Padding   = UDim.new(0, 3)
tpLL.SortOrder = Enum.SortOrder.LayoutOrder
local tpPad = Instance.new("UIPadding", tpScroll)
tpPad.PaddingLeft  = UDim.new(0,4)
tpPad.PaddingRight = UDim.new(0,4)
tpPad.PaddingTop   = UDim.new(0,4)
tpLL:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    tpScroll.CanvasSize = UDim2.new(0,0,0,tpLL.AbsoluteContentSize.Y+8)
end)

local function refreshTP()
    for _, v in pairs(tpScroll:GetChildren()) do
        if v:IsA("TextButton") then v:Destroy() end
    end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            local b = Instance.new("TextButton", tpScroll)
            b.Size             = UDim2.new(1,0,0,28)
            b.Text             = "➤  "..p.Name
            b.BackgroundColor3 = C.btnBase
            b.TextColor3       = C.white
            b.Font             = Enum.Font.Gotham
            b.TextSize         = 12
            b.BorderSizePixel  = 0
            b.ZIndex           = 13
            corner(b, 6)
            b.MouseButton1Click:Connect(function()
                if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    rootPart.CFrame = p.Character.HumanoidRootPart.CFrame + Vector3.new(0,3,0)
                    notify("Teleport","Teleport ke "..p.Name)
                end
            end)
        end
    end
end

local refBtn = mkBtn("🔄  Refresh Players", C.btnBase)
refBtn.MouseButton1Click:Connect(refreshTP)
refreshTP()

-- ═══════════════════════════════════════════════════════════════════════════════
--  WAYPOINT SYSTEM
-- ═══════════════════════════════════════════════════════════════════════════════

secLabel("🗺️  WAYPOINTS")

-- Input nama waypoint
local wpInputFrame = Instance.new("Frame")
wpInputFrame.Size             = UDim2.new(1, 0, 0, 38)
wpInputFrame.BackgroundColor3 = Color3.fromRGB(14, 11, 22)
wpInputFrame.BorderSizePixel  = 0
wpInputFrame.LayoutOrder      = nextOrder()
wpInputFrame.Parent           = scroll
corner(wpInputFrame, 8)
stroke(wpInputFrame, C.border, 1)

local wpInput = Instance.new("TextBox", wpInputFrame)
wpInput.Size             = UDim2.new(1, -48, 1, -8)
wpInput.Position         = UDim2.new(0, 8, 0, 4)
wpInput.BackgroundTransparency = 1
wpInput.Text             = ""
wpInput.PlaceholderText  = "Nama waypoint..."
wpInput.PlaceholderColor3 = C.subText
wpInput.TextColor3       = C.white
wpInput.Font             = Enum.Font.Gotham
wpInput.TextSize         = 12
wpInput.TextXAlignment   = Enum.TextXAlignment.Left
wpInput.ZIndex           = 13
wpInput.ClearTextOnFocus = false

-- Tombol Tandai
local markBtn = Instance.new("TextButton", wpInputFrame)
markBtn.Size             = UDim2.new(0, 38, 0, 28)
markBtn.Position         = UDim2.new(1, -42, 0.5, -14)
markBtn.Text             = "📌"
markBtn.TextSize         = 16
markBtn.BackgroundColor3 = C.accent
markBtn.TextColor3       = C.white
markBtn.BorderSizePixel  = 0
markBtn.ZIndex           = 13
corner(markBtn, 7)

-- List waypoints
local wpListFrame = Instance.new("Frame")
wpListFrame.Size             = UDim2.new(1, 0, 0, 120)
wpListFrame.BackgroundColor3 = Color3.fromRGB(14, 11, 22)
wpListFrame.BorderSizePixel  = 0
wpListFrame.LayoutOrder      = nextOrder()
wpListFrame.Parent           = scroll
corner(wpListFrame, 8)
stroke(wpListFrame, C.border, 1)

local wpScroll = Instance.new("ScrollingFrame", wpListFrame)
wpScroll.Size                 = UDim2.new(1,-6,1,-6)
wpScroll.Position             = UDim2.new(0,3,0,3)
wpScroll.BackgroundTransparency = 1
wpScroll.ScrollBarThickness   = 3
wpScroll.ScrollBarImageColor3 = C.accent
wpScroll.BorderSizePixel      = 0
wpScroll.ZIndex               = 12

local wpLL = Instance.new("UIListLayout", wpScroll)
wpLL.Padding   = UDim.new(0, 3)
wpLL.SortOrder = Enum.SortOrder.LayoutOrder
local wpPad = Instance.new("UIPadding", wpScroll)
wpPad.PaddingLeft  = UDim.new(0, 4)
wpPad.PaddingRight = UDim.new(0, 4)
wpPad.PaddingTop   = UDim.new(0, 4)
wpLL:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    wpScroll.CanvasSize = UDim2.new(0,0,0,wpLL.AbsoluteContentSize.Y+8)
end)

-- Empty state label
local wpEmpty = Instance.new("TextLabel", wpScroll)
wpEmpty.Size             = UDim2.new(1, 0, 0, 50)
wpEmpty.BackgroundTransparency = 1
wpEmpty.Text             = "Belum ada waypoint.\nKlik 📌 untuk menandai lokasi."
wpEmpty.TextSize         = 10
wpEmpty.Font             = Enum.Font.Gotham
wpEmpty.TextColor3       = C.subText
wpEmpty.TextXAlignment   = Enum.TextXAlignment.Center
wpEmpty.TextWrapped      = true
wpEmpty.ZIndex           = 12
wpEmpty.LayoutOrder      = 0

local function rebuildWPList()
    -- Hapus semua entry (bukan wpEmpty)
    for _, v in pairs(wpScroll:GetChildren()) do
        if v:IsA("Frame") then v:Destroy() end
    end
    wpEmpty.Visible = (#waypoints == 0)

    for i, wp in ipairs(waypoints) do
        local row = Instance.new("Frame", wpScroll)
        row.Size             = UDim2.new(1, 0, 0, 32)
        row.BackgroundColor3 = C.btnBase
        row.BorderSizePixel  = 0
        row.LayoutOrder      = i
        row.ZIndex           = 13
        corner(row, 7)

        -- Nama
        local nameLbl = Instance.new("TextLabel", row)
        nameLbl.Size             = UDim2.new(1, -78, 1, 0)
        nameLbl.Position         = UDim2.new(0, 8, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text             = "📍 "..wp.name
        nameLbl.TextSize         = 11
        nameLbl.Font             = Enum.Font.Gotham
        nameLbl.TextColor3       = C.white
        nameLbl.TextXAlignment   = Enum.TextXAlignment.Left
        nameLbl.TextTruncate     = Enum.TextTruncate.AtEnd
        nameLbl.ZIndex           = 14

        -- Tombol GO
        local goBtn = Instance.new("TextButton", row)
        goBtn.Size             = UDim2.new(0, 34, 0, 24)
        goBtn.Position         = UDim2.new(1, -74, 0.5, -12)
        goBtn.Text             = "GO"
        goBtn.TextSize         = 11
        goBtn.Font             = Enum.Font.GothamBold
        goBtn.BackgroundColor3 = C.green
        goBtn.TextColor3       = Color3.new(0,0,0)
        goBtn.BorderSizePixel  = 0
        goBtn.ZIndex           = 14
        corner(goBtn, 6)
        goBtn.MouseButton1Click:Connect(function()
            rootPart.CFrame = CFrame.new(wp.pos) + Vector3.new(0, 3, 0)
            notify("Waypoint","Teleport ke "..wp.name)
        end)

        -- Tombol HAPUS
        local delBtn = Instance.new("TextButton", row)
        delBtn.Size             = UDim2.new(0, 28, 0, 24)
        delBtn.Position         = UDim2.new(1, -38, 0.5, -12)
        delBtn.Text             = "✕"
        delBtn.TextSize         = 12
        delBtn.Font             = Enum.Font.GothamBold
        delBtn.BackgroundColor3 = C.red
        delBtn.TextColor3       = C.white
        delBtn.BorderSizePixel  = 0
        delBtn.ZIndex           = 14
        corner(delBtn, 6)
        delBtn.MouseButton1Click:Connect(function()
            table.remove(waypoints, i)
            _G.BrainrotWaypoints = waypoints
            rebuildWPList()
        end)
    end
end

-- Tombol Tandai → simpan waypoint
markBtn.MouseButton1Click:Connect(function()
    local name = wpInput.Text ~= "" and wpInput.Text or ("WP "..#waypoints+1)
    local pos  = rootPart.Position
    table.insert(waypoints, {name = name, pos = pos})
    _G.BrainrotWaypoints = waypoints
    wpInput.Text = ""
    rebuildWPList()
    notify("Waypoint","'"..name.."' ditambahkan!")
end)

rebuildWPList()

-- ═══════════════════════════════════════════════════════════════════════════════
--  OPEN / CLOSE LOGIC
-- ═══════════════════════════════════════════════════════════════════════════════

local function openPanel()
    panel.Visible  = true
    toggleBtn.Visible = false
    TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Quart), {
        Size = UDim2.new(0, PANEL_W, 0, PANEL_H)
    }):Play()
end

local function closePanel()
    local tw = TweenService:Create(panel, TweenInfo.new(0.2, Enum.EasingStyle.Quart), {
        Size = UDim2.new(0, PANEL_W, 0, 0)
    })
    tw:Play()
    tw.Completed:Connect(function()
        panel.Visible     = false
        panel.Size        = UDim2.new(0, PANEL_W, 0, PANEL_H)
        toggleBtn.Visible = true
    end)
end

toggleBtn.MouseButton1Click:Connect(openPanel)
closeBtn.MouseButton1Click:Connect(closePanel)

-- ─── SELESAI ──────────────────────────────────────────────────────────────────
notify("DukunBrainrots","Panel siap! Klik 🧠 untuk membuka.")
