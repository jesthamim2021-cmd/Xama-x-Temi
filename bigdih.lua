print("[Daddy Temi x Xama] Script started")

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

if not LocalPlayer then
    warn("[Daddy Temi x Xama] No LocalPlayer - this script must be a LocalScript inside StarterPlayerScripts, not a Script, and not in ServerScriptService/Workspace.")
    return
end

local function Init()
    local FOLLOW_SPEED_NORMAL = 175
    local FOLLOW_SPEED_SAFE = 42
    local SAFE_RISE_SPEED = 175
    local GIFT_PART_NAME = "ChristmasGiftBox"
    local GROUND_OFFSET = 2 -- Raised slightly to reduce floor-clipping/visibility issues
    local ESP_HEIGHT_OFFSET = 5.5
    local STATS_RATE = 0.5
    local SNOWFLAKE_COUNT = 26

    local Theme = {
        BG        = Color3.fromRGB(18, 18, 22),
        BGHeader  = Color3.fromRGB(10, 10, 13),
        Panel     = Color3.fromRGB(30, 30, 36),
        PanelAlt  = Color3.fromRGB(40, 40, 48),
        Accent    = Color3.fromRGB(96, 165, 250),
        Good      = Color3.fromRGB(46, 160, 100),
        Bad       = Color3.fromRGB(190, 60, 60),
        Text      = Color3.fromRGB(235, 238, 245),
        SubText   = Color3.fromRGB(165, 170, 182),
    }

    local SelectedPlayer = nil
    local Following = false
    local SafeMode = false
    local SafeRising = false
    local Spectating = false
    local AutoGiftTween = false
    local ActiveTween = nil
    local ActiveTweenTargetPos = nil
    local LockedRoot = nil
    local SavedCollide = {}
    local NoclipActive = false
    local ActiveTab = "MAIN"

    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

    local existingGui = PlayerGui:FindFirstChild("DaddyTemiXama")
    if existingGui then
        existingGui:Destroy()
    end

    local existingESP = workspace:FindFirstChild("DaddyTemiXama_ESP")
    if existingESP then
        existingESP:Destroy()
    end

    local GUI = Instance.new("ScreenGui")
    GUI.Name = "DaddyTemiXama"
    GUI.ResetOnSpawn = false
    GUI.IgnoreGuiInset = true
    GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    GUI.Parent = PlayerGui

    local ESPFolder = Instance.new("Folder")
    ESPFolder.Name = "DaddyTemiXama_ESP"
    ESPFolder.Parent = workspace

    local TargetESP = Instance.new("BillboardGui")
    TargetESP.Name = "SelectedPlayerESP"
    TargetESP.Size = UDim2.fromOffset(240, 42)
    TargetESP.StudsOffset = Vector3.new(0, ESP_HEIGHT_OFFSET, 0)
    TargetESP.AlwaysOnTop = true
    TargetESP.MaxDistance = 100000
    TargetESP.Enabled = false
    TargetESP.Parent = ESPFolder

    local TargetESPLabel = Instance.new("TextLabel")
    TargetESPLabel.Size = UDim2.fromScale(1, 1)
    TargetESPLabel.BackgroundTransparency = 1
    TargetESPLabel.TextColor3 = Color3.new(1, 1, 1)
    TargetESPLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    TargetESPLabel.TextStrokeTransparency = 0.2
    TargetESPLabel.Font = Enum.Font.GothamBold
    TargetESPLabel.TextSize = 15
    TargetESPLabel.Text = ""
    TargetESPLabel.Parent = TargetESP

    local function FormatNumber(value)
        local num = tonumber(value)
        if not num then
            return tostring(value)
        end

        local absNum = math.abs(num)
        if absNum >= 1000000 then
            local formatted = string.format("%.1f", num / 1000000):gsub("%.0$", "")
            return formatted .. "M"
        elseif absNum >= 100000 then
            local formatted = string.format("%.1f", num / 1000):gsub("%.0$", "")
            return formatted .. "K"
        end

        return tostring(num)
    end

    local function GetPrimaryLeaderstat(player)
        local leaderstats = player:FindFirstChild("leaderstats")
        if leaderstats then
            for _, child in ipairs(leaderstats:GetChildren()) do
                if child:IsA("ValueBase") then
                    return child.Name, FormatNumber(child.Value)
                end
            end
        end

        for _, child in ipairs(player:GetChildren()) do
            if child:IsA("ValueBase") then
                return child.Name, FormatNumber(child.Value)
            end
        end

        return "Stat", "--"
    end

    local function ClearTargetESP()
        TargetESP.Adornee = nil
        TargetESP.Enabled = false
        TargetESPLabel.Text = ""
    end

    local function UpdateTargetESP()
        if not SelectedPlayer or not SelectedPlayer.Parent or SelectedPlayer == LocalPlayer then
            ClearTargetESP()
            return
        end

        local theirCharacter = SelectedPlayer.Character
        local theirRoot = theirCharacter and theirCharacter:FindFirstChild("HumanoidRootPart")
        if not theirRoot then
            ClearTargetESP()
            return
        end

        local myCharacter = LocalPlayer.Character
        local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")

        local distText = "-- studs"
        if myRoot then
            distText = tostring(math.floor((myRoot.Position - theirRoot.Position).Magnitude)) .. " studs"
        end

        TargetESP.Adornee = theirRoot
        TargetESP.Enabled = true
        TargetESPLabel.Text = SelectedPlayer.DisplayName .. " (@" .. SelectedPlayer.Name .. ") - " .. distText
    end

    local Frame = Instance.new("Frame")
    Frame.Name = "Main"
    Frame.Size = UDim2.fromOffset(720, 480)
    Frame.AnchorPoint = Vector2.new(0.5, 0.5)
    Frame.Position = UDim2.new(0.5, 0, 0.5, 0)
    Frame.BackgroundColor3 = Theme.BG
    Frame.BorderSizePixel = 0
    Frame.Active = true
    Frame.Draggable = true
    Frame.ClipsDescendants = true
    Frame.Parent = GUI

    local function AddCorner(object, radius)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, radius)
        corner.Parent = object
        return corner
    end

    local function AddStroke(object, color, thickness)
        local stroke = Instance.new("UIStroke")
        stroke.Color = color or Color3.fromRGB(55, 55, 65)
        stroke.Thickness = thickness or 1
        stroke.Parent = object
        return stroke
    end

    local glowingGradients = {}
    local function AddTextGlow(label, baseColor, glowColor, speed)
        label.TextColor3 = Color3.new(1, 1, 1)
        local stroke = Instance.new("UIStroke")
        stroke.Color = glowColor or Theme.Accent
        stroke.Thickness = 1.15
        stroke.Transparency = 0.45
        stroke.Parent = label

        local grad = Instance.new("UIGradient")
        grad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, baseColor or Theme.Text),
            ColorSequenceKeypoint.new(0.5, glowColor or Theme.Accent),
            ColorSequenceKeypoint.new(1, baseColor or Theme.Text),
        })
        grad.Offset = Vector2.new(-1, 0)
        grad.Parent = label

        table.insert(glowingGradients, {
            gradient = grad,
            stroke = stroke,
            speed = speed or 1.4,
            phase = math.random() * math.pi * 2,
        })
    end

    local function MakeLabel(parent, text, size, position, fontSize, color, font, alignment)
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Text = text
        label.Size = size
        label.Position = position
        label.Font = font or Enum.Font.Code
        label.TextSize = fontSize or 13
        label.TextColor3 = color or Theme.Text
        label.TextXAlignment = alignment or Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.ZIndex = 5
        label.Parent = parent
        return label
    end

    AddCorner(Frame, 12)
    AddStroke(Frame, Color3.fromRGB(54, 54, 63), 1)

    -- Snowflake background layer
    local SnowLayer = Instance.new("Frame")
    SnowLayer.Name = "SnowLayer"
    SnowLayer.Size = UDim2.fromScale(1, 1)
    SnowLayer.BackgroundTransparency = 1
    SnowLayer.ZIndex = 1
    SnowLayer.ClipsDescendants = true
    SnowLayer.Parent = Frame

    local BackGradientFrame = Instance.new("Frame")
    BackGradientFrame.Size = UDim2.fromScale(1, 1)
    BackGradientFrame.BackgroundColor3 = Theme.BG
    BackGradientFrame.BorderSizePixel = 0
    BackGradientFrame.ZIndex = 1
    BackGradientFrame.Parent = SnowLayer

    local Gradient = Instance.new("UIGradient")
    Gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 24, 30)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 13, 17)),
    })
    Gradient.Rotation = 90
    Gradient.Parent = BackGradientFrame

    local Snowflakes = {}
    local function SpawnSnowflake()
        local flake = Instance.new("TextLabel")
        flake.BackgroundTransparency = 1
        flake.Text = "❄"
        flake.TextColor3 = Color3.fromRGB(215, 224, 240)
        flake.TextTransparency = math.random(45, 80) / 100
        flake.Font = Enum.Font.Code
        flake.TextSize = math.random(10, 16)
        flake.Size = UDim2.fromOffset(20, 20)
        flake.ZIndex = 2
        flake.Position = UDim2.new(math.random(0, 100) / 100, 0, math.random(-100, 0) / 100, 0)
        flake.Parent = SnowLayer
        Snowflakes[flake] = {
            speed = math.random(10, 28) / 100,
            drift = math.random(-12, 12) / 100,
            t = math.random() * 10,
        }
    end
    for _ = 1, SNOWFLAKE_COUNT do
        SpawnSnowflake()
    end

    -- Top bar
    local Header = Instance.new("Frame")
    Header.Size = UDim2.new(1, 0, 0, 42)
    Header.BackgroundColor3 = Theme.BGHeader
    Header.BorderSizePixel = 0
    Header.ZIndex = 4
    Header.Parent = Frame

    local HeaderIcon = MakeLabel(Header, "[X]", UDim2.fromOffset(34, 42), UDim2.fromOffset(12, 0), 13, Theme.Text, Enum.Font.Code)
    HeaderIcon.TextXAlignment = Enum.TextXAlignment.Center
    AddTextGlow(HeaderIcon, Theme.Accent, Color3.fromRGB(190, 225, 255), 1.8)

    local TitleLabel = MakeLabel(Header, "XAMA x Kingtemi123 Bounty Hunt", UDim2.new(1, -150, 1, 0), UDim2.fromOffset(52, 0), 13, Theme.Text, Enum.Font.Code)
    AddTextGlow(TitleLabel, Theme.Text, Theme.Accent, 1.3)

    local MinimizeButton = Instance.new("TextButton")
    MinimizeButton.Size = UDim2.fromOffset(34, 30)
    MinimizeButton.Position = UDim2.new(1, -76, 0, 6)
    MinimizeButton.BackgroundColor3 = Theme.PanelAlt
    MinimizeButton.BorderSizePixel = 0
    MinimizeButton.Text = "—"
    MinimizeButton.TextColor3 = Theme.Text
    MinimizeButton.TextSize = 16
    MinimizeButton.Font = Enum.Font.Code
    MinimizeButton.ZIndex = 6
    MinimizeButton.Parent = Header
    AddCorner(MinimizeButton, 6)

    local CloseButton = Instance.new("TextButton")
    CloseButton.Size = UDim2.fromOffset(30, 30)
    CloseButton.Position = UDim2.new(1, -38, 0, 6)
    CloseButton.BackgroundColor3 = Theme.PanelAlt
    CloseButton.BorderSizePixel = 0
    CloseButton.Text = "×"
    CloseButton.TextColor3 = Theme.SubText
    CloseButton.TextSize = 18
    CloseButton.Font = Enum.Font.Code
    CloseButton.ZIndex = 6
    CloseButton.Parent = Header
    AddCorner(CloseButton, 6)

    -- Left rail with MAIN and nested CHRISTMAS EVENT tab
    local Sidebar = Instance.new("Frame")
    Sidebar.Name = "Sidebar"
    Sidebar.Position = UDim2.fromOffset(0, 42)
    Sidebar.Size = UDim2.new(0, 168, 1, -42)
    Sidebar.BackgroundColor3 = Color3.fromRGB(15, 15, 19)
    Sidebar.BackgroundTransparency = 0.08
    Sidebar.BorderSizePixel = 0
    Sidebar.ZIndex = 3
    Sidebar.Parent = Frame

    local SideLine = Instance.new("Frame")
    SideLine.Position = UDim2.new(1, -1, 0, 0)
    SideLine.Size = UDim2.new(0, 1, 1, 0)
    SideLine.BackgroundColor3 = Color3.fromRGB(54, 54, 63)
    SideLine.BorderSizePixel = 0
    SideLine.ZIndex = 4
    SideLine.Parent = Sidebar

    MakeLabel(Sidebar, "MENU", UDim2.new(1, -24, 0, 24), UDim2.fromOffset(14, 16), 10, Theme.SubText, Enum.Font.Code)

    local MainTab = Instance.new("TextButton")
    MainTab.Name = "NavMain"
    MainTab.Position = UDim2.fromOffset(9, 48)
    MainTab.Size = UDim2.new(1, -19, 0, 34)
    MainTab.BackgroundColor3 = Color3.fromRGB(43, 43, 51)
    MainTab.BorderSizePixel = 0
    MainTab.Text = ""
    MainTab.ZIndex = 5
    MainTab.Parent = Sidebar
    AddCorner(MainTab, 6)

    MakeLabel(MainTab, "◇", UDim2.fromOffset(22, 34), UDim2.fromOffset(5, 0), 15, Theme.Accent, Enum.Font.Code, Enum.TextXAlignment.Center)
    local mainTabLabel = MakeLabel(MainTab, "MAIN", UDim2.new(1, -44, 1, 0), UDim2.fromOffset(36, 0), 12, Theme.Text, Enum.Font.Code)
    AddTextGlow(mainTabLabel, Theme.Text, Theme.Accent, 1.5)

    local EventTab = Instance.new("TextButton")
    EventTab.Name = "NavChristmasEvent"
   EventTab.Position = UDim2.fromOffset(9, 88)
EventTab.Size = UDim2.new(1, -19, 0, 34)
    EventTab.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
    EventTab.BorderSizePixel = 0
    EventTab.Text = ""
    EventTab.ZIndex = 5
    EventTab.Parent = Sidebar
    AddCorner(EventTab, 6)

    MakeLabel(EventTab, "❄", UDim2.fromOffset(20, 32), UDim2.fromOffset(5, 0), 13, Theme.Accent, Enum.Font.Code, Enum.TextXAlignment.Center)
    local eventTabLabel = MakeLabel(EventTab, "CHRISTMAS EVENT", UDim2.new(1, -34, 1, 0), UDim2.fromOffset(30, 0), 10, Theme.SubText, Enum.Font.Code)
    AddTextGlow(eventTabLabel, Theme.SubText, Color3.fromRGB(160, 225, 255), 1.6)

    -- Main content panel
    local MainPanel = Instance.new("Frame")
    MainPanel.Name = "MainPanel"
    MainPanel.Position = UDim2.fromOffset(168, 42)
    MainPanel.Size = UDim2.new(1, -168, 1, -42)
    MainPanel.BackgroundTransparency = 1
    MainPanel.BorderSizePixel = 0
    MainPanel.ZIndex = 3
    MainPanel.Parent = Frame

    MakeLabel(MainPanel, "", UDim2.new(1, -36, 0, 22), UDim2.fromOffset(22, 12), 10, Theme.SubText, Enum.Font.Code)

    -- Player selector row
    local SelectorRow = Instance.new("Frame")
    SelectorRow.Position = UDim2.fromOffset(20, 38)
    SelectorRow.Size = UDim2.new(1, -40, 0, 40)
    SelectorRow.BackgroundColor3 = Theme.Panel
    SelectorRow.BorderSizePixel = 0
    SelectorRow.ZIndex = 4
    SelectorRow.Parent = MainPanel
    AddCorner(SelectorRow, 7)
    AddStroke(SelectorRow, Color3.fromRGB(53, 53, 62), 1)
    MakeLabel(SelectorRow, "◇", UDim2.fromOffset(28, 40), UDim2.fromOffset(8, 0), 16, Theme.Text, Enum.Font.Code, Enum.TextXAlignment.Center)

    local SelectedPlayerText = Instance.new("TextLabel")
    SelectedPlayerText.Position = UDim2.new(0, 46, 0, 6)
    SelectedPlayerText.Size = UDim2.new(1, -138, 0, 28)
    SelectedPlayerText.BackgroundColor3 = Color3.fromRGB(17, 17, 21)
    SelectedPlayerText.BorderSizePixel = 0
    SelectedPlayerText.Text = "No player selected"
    SelectedPlayerText.TextColor3 = Theme.SubText
    SelectedPlayerText.TextSize = 11
    SelectedPlayerText.Font = Enum.Font.Code
    SelectedPlayerText.TextTruncate = Enum.TextTruncate.AtEnd
    SelectedPlayerText.ZIndex = 5
    SelectedPlayerText.Parent = SelectorRow
    AddCorner(SelectedPlayerText, 5)

    local RefreshBtn = Instance.new("TextButton")
    RefreshBtn.Position = UDim2.new(1, -84, 0, 6)
    RefreshBtn.Size = UDim2.fromOffset(74, 28)
    RefreshBtn.BackgroundColor3 = Theme.PanelAlt
    RefreshBtn.BorderSizePixel = 0
    RefreshBtn.Text = "REFRESH"
    RefreshBtn.TextColor3 = Theme.Text
    RefreshBtn.TextSize = 10
    RefreshBtn.Font = Enum.Font.Code
    RefreshBtn.ZIndex = 5
    RefreshBtn.Parent = SelectorRow
    AddCorner(RefreshBtn, 5)

    local SectionTitle = MakeLabel(MainPanel, "Player list", UDim2.fromOffset(180, 20), UDim2.fromOffset(22, 84), 10, Theme.Text, Enum.Font.Code)
    AddTextGlow(SectionTitle, Theme.Text, Theme.Accent, 1.2)

    local PlayerList = Instance.new("ScrollingFrame")
    PlayerList.Name = "PlayerList"
    PlayerList.Position = UDim2.fromOffset(20, 106)
    PlayerList.Size = UDim2.new(1, -40, 0, 152)
    PlayerList.BackgroundColor3 = Theme.Panel
    PlayerList.BorderSizePixel = 0
    PlayerList.ScrollBarThickness = 4
    PlayerList.ScrollBarImageColor3 = Color3.fromRGB(125, 130, 142)
    PlayerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    PlayerList.CanvasSize = UDim2.new(0, 0, 0, 0)
    PlayerList.ZIndex = 4
    PlayerList.Parent = MainPanel
    AddCorner(PlayerList, 7)
    AddStroke(PlayerList, Color3.fromRGB(53, 53, 62), 1)

    local Layout = Instance.new("UIListLayout")
    Layout.Padding = UDim.new(0, 5)
    Layout.SortOrder = Enum.SortOrder.LayoutOrder
    Layout.Parent = PlayerList

    local Padding = Instance.new("UIPadding")
    Padding.PaddingTop = UDim.new(0, 6)
    Padding.PaddingLeft = UDim.new(0, 6)
    Padding.PaddingRight = UDim.new(0, 6)
    Padding.PaddingBottom = UDim.new(0, 6)
    Padding.Parent = PlayerList

    local Status = MakeLabel(MainPanel, "Yo Select a player", UDim2.new(1, -40, 0, 18), UDim2.fromOffset(22, 265), 10, Theme.SubText, Enum.Font.Code)
    AddTextGlow(Status, Theme.SubText, Theme.Accent, 1.1)

    local SecondaryStatus = MakeLabel(MainPanel, "Nil", UDim2.new(1, -40, 0, 18), UDim2.fromOffset(22, 283), 10, Color3.fromRGB(125, 130, 142), Enum.Font.Code)

    -- Safe Mode toggle row
    local SafeModeButton = Instance.new("TextButton")
    SafeModeButton.Position = UDim2.fromOffset(20, 308)
    SafeModeButton.Size = UDim2.new(1, -40, 0, 38)
    SafeModeButton.BackgroundColor3 = Theme.Panel
    SafeModeButton.BorderSizePixel = 0
    SafeModeButton.Text = ""
    SafeModeButton.ZIndex = 4
    SafeModeButton.Parent = MainPanel
    AddCorner(SafeModeButton, 7)
    AddStroke(SafeModeButton, Color3.fromRGB(53, 53, 62), 1)
    MakeLabel(SafeModeButton, "◇", UDim2.fromOffset(28, 38), UDim2.fromOffset(8, 0), 15, Theme.Text, Enum.Font.Code, Enum.TextXAlignment.Center)
    local safeLabel = MakeLabel(SafeModeButton, "SAFE MODE", UDim2.new(1, -120, 1, 0), UDim2.fromOffset(45, 0), 11, Theme.Text, Enum.Font.Code)
    AddTextGlow(safeLabel, Theme.Text, Theme.Accent, 1.4)
    local SafeModeState = MakeLabel(SafeModeButton, "OFF", UDim2.fromOffset(42, 38), UDim2.new(1, -104, 0, 0), 10, Theme.SubText, Enum.Font.Code, Enum.TextXAlignment.Center)

    local SwitchTrack = Instance.new("Frame")
    SwitchTrack.Position = UDim2.new(1, -52, 0.5, -9)
    SwitchTrack.Size = UDim2.fromOffset(38, 18)
    SwitchTrack.BackgroundColor3 = Color3.fromRGB(62, 62, 71)
    SwitchTrack.BorderSizePixel = 0
    SwitchTrack.ZIndex = 5
    SwitchTrack.Parent = SafeModeButton
    AddCorner(SwitchTrack, 9)

    local SwitchKnob = Instance.new("Frame")
    SwitchKnob.Position = UDim2.fromOffset(2, 2)
    SwitchKnob.Size = UDim2.fromOffset(14, 14)
    SwitchKnob.BackgroundColor3 = Theme.Text
    SwitchKnob.BorderSizePixel = 0
    SwitchKnob.ZIndex = 6
    SwitchKnob.Parent = SwitchTrack
    AddCorner(SwitchKnob, 7)

    local function CreateActionButton(text, pos, size, color)
        local button = Instance.new("TextButton")
        button.Position = pos
        button.Size = size
        button.BackgroundColor3 = color
        button.BorderSizePixel = 0
        button.Text = text
        button.TextColor3 = Theme.Text
        button.TextSize = 11
        button.Font = Enum.Font.Code
        button.ZIndex = 5
        button.Parent = MainPanel
        AddCorner(button, 7)
        AddStroke(button, Color3.fromRGB(65, 65, 74), 1)
        return button
    end

    local FollowButton = CreateActionButton("> FOLLOW", UDim2.fromOffset(20, 356), UDim2.new(0.333, -20, 0, 38), Color3.fromRGB(39, 61, 52))
    local SpectateButton = CreateActionButton("◎ SPECTATE", UDim2.new(0.333, 6, 0, 356), UDim2.new(0.333, -16, 0, 38), Theme.PanelAlt)
    local StopButton = CreateActionButton("[] STOP", UDim2.new(0.666, -4, 0, 356), UDim2.new(0.334, -16, 0, 38), Color3.fromRGB(62, 39, 42))

    -- Christmas Event content panel
    local EventPanel = Instance.new("Frame")
    EventPanel.Name = "ChristmasEventPanel"
    EventPanel.Position = UDim2.fromOffset(168, 42)
    EventPanel.Size = UDim2.new(1, -168, 1, -42)
    EventPanel.BackgroundTransparency = 1
    EventPanel.BorderSizePixel = 0
    EventPanel.Visible = false
    EventPanel.ZIndex = 3
    EventPanel.Parent = Frame

    local EventHeader = MakeLabel(EventPanel, "CHRISTMAS EVENT", UDim2.new(1, -40, 0, 24), UDim2.fromOffset(22, 16), 13, Theme.Text, Enum.Font.Code)
    AddTextGlow(EventHeader, Theme.Text, Color3.fromRGB(160, 225, 255), 1.4)

    local AutoGiftButton = Instance.new("TextButton")
    AutoGiftButton.Position = UDim2.fromOffset(20, 56)
    AutoGiftButton.Size = UDim2.new(1, -40, 0, 44)
    AutoGiftButton.BackgroundColor3 = Theme.Panel
    AutoGiftButton.BorderSizePixel = 0
    AutoGiftButton.Text = ""
    AutoGiftButton.ZIndex = 4
    AutoGiftButton.Parent = EventPanel
    AddCorner(AutoGiftButton, 7)
    AddStroke(AutoGiftButton, Color3.fromRGB(53, 53, 62), 1)
    MakeLabel(AutoGiftButton, "◇", UDim2.fromOffset(28, 44), UDim2.fromOffset(8, 0), 15, Theme.Text, Enum.Font.Code, Enum.TextXAlignment.Center)
    local autoGiftLabel = MakeLabel(AutoGiftButton, "AUTO TWEEN GIFT BOXES", UDim2.new(1, -130, 1, 0), UDim2.fromOffset(45, 0), 11, Theme.Text, Enum.Font.Code)
    AddTextGlow(autoGiftLabel, Theme.Text, Theme.Good, 1.4)
    local AutoGiftState = MakeLabel(AutoGiftButton, "OFF", UDim2.fromOffset(44, 44), UDim2.new(1, -106, 0, 0), 10, Theme.SubText, Enum.Font.Code, Enum.TextXAlignment.Center)

    local GiftTrack = Instance.new("Frame")
    GiftTrack.Position = UDim2.new(1, -52, 0.5, -9)
    GiftTrack.Size = UDim2.fromOffset(38, 18)
    GiftTrack.BackgroundColor3 = Color3.fromRGB(62, 62, 71)
    GiftTrack.BorderSizePixel = 0
    GiftTrack.ZIndex = 5
    GiftTrack.Parent = AutoGiftButton
    AddCorner(GiftTrack, 9)

    local GiftKnob = Instance.new("Frame")
    GiftKnob.Position = UDim2.fromOffset(2, 2)
    GiftKnob.Size = UDim2.fromOffset(14, 14)
    GiftKnob.BackgroundColor3 = Theme.Text
    GiftKnob.BorderSizePixel = 0
    GiftKnob.ZIndex = 6
    GiftKnob.Parent = GiftTrack
    AddCorner(GiftKnob, 7)

    local GiftStatus = MakeLabel(EventPanel, "GIFT STATUS  /  Idle", UDim2.new(1, -40, 0, 20), UDim2.fromOffset(22, 114), 10, Theme.SubText, Enum.Font.Code)
    AddTextGlow(GiftStatus, Theme.SubText, Theme.Accent, 1.2)
    local GiftCountLabel = MakeLabel(EventPanel, "TARGET PART  /  " .. GIFT_PART_NAME, UDim2.new(1, -40, 0, 20), UDim2.fromOffset(22, 136), 10, Color3.fromRGB(125, 130, 142), Enum.Font.Code)

    local function SetTab(tabName)
        ActiveTab = tabName
        local isMain = tabName == "MAIN"
        MainPanel.Visible = isMain
        EventPanel.Visible = not isMain

        MainTab.BackgroundColor3 = isMain and Color3.fromRGB(43, 43, 51) or Color3.fromRGB(28, 28, 35)
        EventTab.BackgroundColor3 = (not isMain) and Color3.fromRGB(43, 43, 51) or Color3.fromRGB(28, 28, 35)
        mainTabLabel.TextColor3 = isMain and Theme.Text or Theme.SubText
        eventTabLabel.TextColor3 = (not isMain) and Theme.Text or Theme.SubText
    end

    MainTab.MouseButton1Click:Connect(function()
        SetTab("MAIN")
    end)

    EventTab.MouseButton1Click:Connect(function()
        SetTab("EVENT")
    end)

    local function SetCharacterNoclip(enabled)
        local character = LocalPlayer.Character
        if not character then
            table.clear(SavedCollide)
            NoclipActive = false
            return
        end

        if enabled then
            if not NoclipActive then
                table.clear(SavedCollide)
                for _, part in ipairs(character:GetDescendants()) do
                    if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                        SavedCollide[part] = part.CanCollide
                    end
                end
                NoclipActive = true
            end
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    part.CanCollide = false
                end
            end
        elseif NoclipActive then
            for part, wasCollidable in pairs(SavedCollide) do
                if part and part.Parent then
                    part.CanCollide = wasCollidable
                end
            end
            table.clear(SavedCollide)
            NoclipActive = false
        end
    end

    local function CancelActiveTween()
        if ActiveTween then
            ActiveTween:Cancel()
            ActiveTween = nil
        end
        ActiveTweenTargetPos = nil
    end

    local function ResetCameraToSelf()
        Spectating = false
        SpectateButton.BackgroundColor3 = Theme.PanelAlt
        local cam = workspace.CurrentCamera
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if cam and hum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = hum
        end
    end

    local function ReleaseLockedRoot()
        if LockedRoot and LockedRoot.Parent then
            LockedRoot.Anchored = false
        end
        LockedRoot = nil
    end

    local function StopGiftTween()
        AutoGiftTween = false
        AutoGiftState.Text = "OFF"
        AutoGiftState.TextColor3 = Theme.SubText
        GiftTrack.BackgroundColor3 = Color3.fromRGB(62, 62, 71)
        GiftKnob.Position = UDim2.fromOffset(2, 2)
        CancelActiveTween()
    end

    local function StopMotion()
        Following = false
        SafeRising = false
        StopGiftTween()
        CancelActiveTween()
        FollowButton.BackgroundColor3 = Color3.fromRGB(39, 61, 52)
        ReleaseLockedRoot()
        SetCharacterNoclip(false)
    end

    local function GetNearestGiftBox(fromPos)
        local nearestPart = nil
        local nearestDist = math.huge

        for _, desc in ipairs(workspace:GetDescendants()) do
            if desc.Name == GIFT_PART_NAME then
                local part = desc:IsA("BasePart") and desc or (desc:IsA("Model") and (desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart", true)))
                if part and part.Parent then
                    local dist = (part.Position - fromPos).Magnitude
                    if dist < nearestDist then
                        nearestDist = dist
                        nearestPart = part
                    end
                end
            end
        end

        return nearestPart, nearestDist
    end

    local function RunGiftAutoTween()
        task.spawn(function()
            while AutoGiftTween and GUI.Parent do
                local ownRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not ownRoot then
                    GiftStatus.Text = "GIFT STATUS  /  Waiting for character..."
                    task.wait(0.4)
                    continue
                end

                local giftPart, dist = GetNearestGiftBox(ownRoot.Position)
                if not giftPart then
                    GiftStatus.Text = "GIFT STATUS  /  No " .. GIFT_PART_NAME .. " found"
                    GiftCountLabel.Text = "NEAREST  /  -- studs"
                    task.wait(0.75)
                    continue
                end

                SetCharacterNoclip(true)
                local targetPos = giftPart.Position + Vector3.new(0, GROUND_OFFSET, 0)
                local speed = SafeMode and FOLLOW_SPEED_SAFE or FOLLOW_SPEED_NORMAL
                local travelTime = math.max(dist / math.max(speed, 1), 0.05)

                GiftStatus.Text = "GIFT STATUS  /  Tweening (" .. tostring(speed) .. " spd)"
                GiftCountLabel.Text = "NEAREST  /  " .. tostring(math.floor(dist)) .. " studs"

                CancelActiveTween()
                ActiveTweenTargetPos = targetPos
                ActiveTween = TweenService:Create(
                    ownRoot,
                    TweenInfo.new(travelTime, Enum.EasingStyle.Linear),
                    { CFrame = CFrame.new(targetPos, giftPart.Position) }
                )
                ActiveTween:Play()
                ActiveTween.Completed:Wait()
                ActiveTween = nil
                ActiveTweenTargetPos = nil

                task.wait(0.15)
            end

            if not Following and not SafeRising then
                SetCharacterNoclip(false)
            end
            GiftStatus.Text = "GIFT STATUS  /  Idle"
        end)
    end

    local function SetAutoGiftTween(enabled)
        if enabled then
            Following = false
            SafeRising = false
            ReleaseLockedRoot()
            FollowButton.BackgroundColor3 = Color3.fromRGB(39, 61, 52)
            AutoGiftTween = true
            AutoGiftState.Text = "ON"
            AutoGiftState.TextColor3 = Theme.Good
            GiftTrack.BackgroundColor3 = Theme.Good
            GiftKnob.Position = UDim2.fromOffset(22, 2)
            SetCharacterNoclip(true)
            RunGiftAutoTween()
        else
            StopGiftTween()
            if not Following and not SafeRising then
                SetCharacterNoclip(false)
            end
        end
    end

    AutoGiftButton.MouseButton1Click:Connect(function()
        SetAutoGiftTween(not AutoGiftTween)
    end)

    local minimized = false
    local expandedSize = UDim2.fromOffset(720, 480)
    MinimizeButton.MouseButton1Click:Connect(function()
        minimized = not minimized
        Sidebar.Visible = not minimized
        MainPanel.Visible = not minimized and (ActiveTab == "MAIN")
        EventPanel.Visible = not minimized and (ActiveTab == "EVENT")
        SnowLayer.Visible = not minimized
        Frame.Size = minimized and UDim2.fromOffset(720, 42) or expandedSize
        MinimizeButton.Text = minimized and "□" or "—"
    end)

    CloseButton.MouseEnter:Connect(function() CloseButton.TextColor3 = Theme.Bad end)
    CloseButton.MouseLeave:Connect(function() CloseButton.TextColor3 = Theme.SubText end)

    local function SetSafeMode(enabled)
        SafeMode = enabled
        if SafeMode then
            SafeModeState.Text = "ON"
            SafeModeState.TextColor3 = Theme.Accent
            SwitchTrack.BackgroundColor3 = Theme.Accent
            SwitchKnob.Position = UDim2.fromOffset(22, 2)
            Following = false
            StopGiftTween()
            CancelActiveTween()
            FollowButton.BackgroundColor3 = Color3.fromRGB(39, 61, 52)
            SafeRising = true
            SetCharacterNoclip(true)
            Status.Text = "STATUS  /  Safe Mode ON"
            SecondaryStatus.Text = "SYSTEM  /  Rising mode + noclip active"
        else
            SafeModeState.Text = "OFF"
            SafeModeState.TextColor3 = Theme.SubText
            SwitchTrack.BackgroundColor3 = Color3.fromRGB(62, 62, 71)
            SwitchKnob.Position = UDim2.fromOffset(2, 2)
            SafeRising = false
            ReleaseLockedRoot()
            if not Following and not AutoGiftTween then
                SetCharacterNoclip(false)
            end
            Status.Text = "STATUS  /  Safe Mode OFF"
            SecondaryStatus.Text = "SYSTEM  /  Safe rise stopped"
        end
    end

    SafeModeButton.MouseButton1Click:Connect(function()
        SetSafeMode(not SafeMode)
    end)

    local function StartFollowing(targetPlayer)
        local target = targetPlayer or SelectedPlayer
        if not target or not target.Parent then
            Status.Text = "STATUS  /  Select a valid player"
            SecondaryStatus.Text = "SYSTEM  /  No target selected"
            return
        end

        SelectedPlayer = target
        SafeRising = false
        StopGiftTween()
        ReleaseLockedRoot()
        Following = true
        SetCharacterNoclip(true)
        FollowButton.BackgroundColor3 = Theme.Good
        Status.Text = "STATUS  /  Following: " .. SelectedPlayer.Name
        SecondaryStatus.Text = "SYSTEM  /  Smooth tween follow active"
    end

    local function ToggleSpectate()
        if Spectating then
            ResetCameraToSelf()
            Status.Text = "STATUS  /  Spectate stopped"
            SecondaryStatus.Text = "SYSTEM  /  Camera returned to character"
            return
        end

        if not SelectedPlayer or not SelectedPlayer.Parent then
            Status.Text = "STATUS  /  Select a valid player to spectate"
            return
        end

        local hum = SelectedPlayer.Character and SelectedPlayer.Character:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        if hum and cam then
            Spectating = true
            SpectateButton.BackgroundColor3 = Theme.Accent
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = hum
            Status.Text = "STATUS  /  Spectating: " .. SelectedPlayer.Name
            SecondaryStatus.Text = "SYSTEM  /  Click SPECTATE again to return"
        end
    end

    local function RefreshPlayers()
        for _, child in ipairs(PlayerList:GetChildren()) do
            if child:IsA("Frame") and child.Name == "PlayerEntry" then
                child:Destroy()
            end
        end

        local count = 0
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                count += 1

                local Entry = Instance.new("Frame")
                Entry.Name = "PlayerEntry"
                Entry.LayoutOrder = count
                Entry.Size = UDim2.new(1, -4, 0, 48)
                Entry.BackgroundColor3 = (SelectedPlayer == player) and Color3.fromRGB(52, 62, 78) or Color3.fromRGB(37, 37, 44)
                Entry.BorderSizePixel = 0
                Entry.ZIndex = 5
                Entry.Parent = PlayerList
                AddCorner(Entry, 6)

                local Button = Instance.new("TextButton")
                Button.Size = UDim2.new(1, -12, 0, 23)
                Button.Position = UDim2.fromOffset(6, 2)
                Button.BackgroundTransparency = 1
                Button.TextColor3 = Theme.Text
                Button.TextSize = 12
                Button.Font = Enum.Font.GothamBold
                Button.TextXAlignment = Enum.TextXAlignment.Left
                Button.Text = player.DisplayName .. " (@" .. player.Name .. ")"
                Button.ZIndex = 6
                Button.Parent = Entry

                local Stats = Instance.new("TextLabel")
                Stats.Size = UDim2.new(1, -12, 0, 20)
                Stats.Position = UDim2.fromOffset(6, 25)
                Stats.BackgroundTransparency = 1
                Stats.TextColor3 = Theme.SubText
                Stats.TextSize = 10
                Stats.Font = Enum.Font.Gotham
                Stats.TextXAlignment = Enum.TextXAlignment.Left
                Stats.Text = "Distance: -- | Stat: --"
                Stats.ZIndex = 6
                Stats.Parent = Entry

                Button.MouseButton1Click:Connect(function()
                    SelectedPlayer = player
                    SelectedPlayerText.Text = player.DisplayName .. "  (@" .. player.Name .. ")"
                    Status.Text = "STATUS  /  Selected: " .. player.Name
                    SecondaryStatus.Text = "TARGET  /  " .. player.DisplayName
                    UpdateTargetESP()
                    RefreshPlayers()
                end)

                task.spawn(function()
                    while Entry.Parent and player.Parent do
                        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                        local theirRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

                        local distanceText = "--"
                        if myRoot and theirRoot then
                            distanceText = tostring(math.floor((myRoot.Position - theirRoot.Position).Magnitude)) .. " studs"
                        end

                        local statName, statValue = GetPrimaryLeaderstat(player)
                        Stats.Text = "Distance: " .. distanceText .. " | " .. statName .. ": " .. statValue
                        task.wait(STATS_RATE)
                    end
                end)
            end
        end

        if count == 0 then
            local Empty = Instance.new("TextLabel")
            Empty.Name = "EmptyLabel"
            Empty.Size = UDim2.new(1, -12, 0, 36)
            Empty.BackgroundTransparency = 1
            Empty.TextColor3 = Theme.SubText
            Empty.Font = Enum.Font.Code
            Empty.TextSize = 11
            Empty.Text = "No other players in server (test with 2+ clients)"
            Empty.ZIndex = 6
            Empty.Parent = PlayerList
        end

        task.defer(function()
            PlayerList.CanvasSize = UDim2.fromOffset(0, Layout.AbsoluteContentSize.Y + 14)
        end)
    end

    FollowButton.MouseButton1Click:Connect(function()
        StartFollowing()
    end)
    SpectateButton.MouseButton1Click:Connect(ToggleSpectate)
    RefreshBtn.MouseButton1Click:Connect(RefreshPlayers)

    StopButton.MouseButton1Click:Connect(function()
        SetSafeMode(false)
        StopMotion()
        ResetCameraToSelf()
        Status.Text = "STATUS  /  Stopped"
        SecondaryStatus.Text = "SYSTEM  /  Motion and spectate inactive"
    end)

    local glowClock = 0
    local heartbeatConn
    heartbeatConn = RunService.Heartbeat:Connect(function(dt)
        dt = math.min(dt, 0.05)
        glowClock += dt

        for _, item in ipairs(glowingGradients) do
            local wave = math.sin(glowClock * item.speed + item.phase)
            item.gradient.Offset = Vector2.new(wave * 0.75, 0)
            item.stroke.Transparency = 0.55 - (wave * 0.3)
        end

        for flake, data in pairs(Snowflakes) do
            if flake.Parent then
                data.t += dt
                local pos = flake.Position
                local newY = pos.Y.Scale + data.speed * dt
                local newX = pos.X.Scale + math.sin(data.t * 2) * data.drift * dt

                if newY > 1.05 then
                    newY = -0.05
                    newX = math.random(0, 100) / 100
                end

                flake.Position = UDim2.new(newX, 0, newY, 0)
            end
        end

        UpdateTargetESP()

        if Spectating and SelectedPlayer and SelectedPlayer.Parent then
            local targetHum = SelectedPlayer.Character and SelectedPlayer.Character:FindFirstChildOfClass("Humanoid")
            local cam = workspace.CurrentCamera
            if targetHum and cam and cam.CameraSubject ~= targetHum then
                cam.CameraSubject = targetHum
            end
        end

        local ownRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not ownRoot then
            ReleaseLockedRoot()
            return
        end

        if SafeRising then
            SetCharacterNoclip(true)
            if LockedRoot ~= ownRoot then
                ReleaseLockedRoot()
                ownRoot.Anchored = true
                LockedRoot = ownRoot
            end
            ownRoot.AssemblyLinearVelocity = Vector3.zero
            ownRoot.CFrame = ownRoot.CFrame + Vector3.new(0, SAFE_RISE_SPEED * dt, 0)
            return
        end

        ReleaseLockedRoot()

        if Following and SelectedPlayer and SelectedPlayer.Parent then
            SetCharacterNoclip(true)
            local targetRoot = SelectedPlayer.Character and SelectedPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not targetRoot then return end

            local destination = targetRoot.Position + Vector3.new(0, GROUND_OFFSET, 0)
            local distance = (destination - ownRoot.Position).Magnitude

            if distance > 1.5 then
                local needsRetween = (not ActiveTween)
                    or (ActiveTween.PlaybackState ~= Enum.PlaybackState.Playing)
                    or (not ActiveTweenTargetPos)
                    or ((ActiveTweenTargetPos - destination).Magnitude > 6)

                if needsRetween then
                    CancelActiveTween()
                    local speed = SafeMode and FOLLOW_SPEED_SAFE or FOLLOW_SPEED_NORMAL
                    local duration = math.clamp(distance / math.max(speed, 1), 0.08, 2.5)
                    ActiveTweenTargetPos = destination
                    ActiveTween = TweenService:Create(
                        ownRoot,
                        TweenInfo.new(duration, Enum.EasingStyle.Linear),
                        { CFrame = CFrame.new(destination, targetRoot.Position) }
                    )
                    ActiveTween:Play()
                end
            else
                CancelActiveTween()
            end
        elseif AutoGiftTween then
            SetCharacterNoclip(true)
        elseif NoclipActive then
            SetCharacterNoclip(false)
        end
    end)

    LocalPlayer.CharacterAdded:Connect(function()
        table.clear(SavedCollide)
        NoclipActive = false
        StopMotion()
        if Spectating then
            ResetCameraToSelf()
        end
    end)

    CloseButton.MouseButton1Click:Connect(function()
        SetSafeMode(false)
        StopMotion()
        ResetCameraToSelf()
        if heartbeatConn then
            heartbeatConn:Disconnect()
        end
        ESPFolder:Destroy()
        GUI:Destroy()
    end)

    Players.PlayerAdded:Connect(RefreshPlayers)
    Players.PlayerRemoving:Connect(function(player)
        if SelectedPlayer == player then
            StopMotion()
            ResetCameraToSelf()
            SelectedPlayer = nil
            ClearTargetESP()
            Status.Text = "STATUS  /  Selected player left"
            SecondaryStatus.Text = "SYSTEM  /  Choose another player"
            SelectedPlayerText.Text = "No player selected"
        end
        RefreshPlayers()
    end)

    local FinalSize = Frame.Size
    Frame.Size = UDim2.fromOffset(0, 0)

    local PopIn = TweenService:Create(
        Frame,
        TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Size = FinalSize }
    )
    PopIn:Play()

    ClearTargetESP()
    RefreshPlayers()
end

local ok, err = pcall(Init)

if ok then
    print("[Daddy Temi x Xama] Loaded successfully")
else
    warn("[Daddy Temi x Xama] FAILED TO LOAD: " .. tostring(err))
end
