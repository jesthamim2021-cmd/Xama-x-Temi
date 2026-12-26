print("[Daddy Temi x Xama] Script started")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then warn("[Daddy Temi x Xama] Use a LocalScript in StarterPlayerScripts") return end

local function Init()
    local FOLLOW_SPEED_NORMAL, FOLLOW_SPEED_SAFE, SAFE_RISE_SPEED = 215, 175, 215
    local GIFT_PART_NAME, GROUND_OFFSET, ESP_HEIGHT_OFFSET = "ChristmasGiftBox", 2, 5.5
    local STATS_RATE, SNOWFLAKE_COUNT = 0.5, 26
    local Theme = {
        BG=Color3.fromRGB(18,18,22), BGHeader=Color3.fromRGB(10,10,13),
        Panel=Color3.fromRGB(30,30,36), PanelAlt=Color3.fromRGB(40,40,48),
        Accent=Color3.fromRGB(96,165,250), Good=Color3.fromRGB(46,160,100),
        Bad=Color3.fromRGB(190,60,60), Text=Color3.fromRGB(235,238,245),
        SubText=Color3.fromRGB(165,170,182)
    }
    local SelectedPlayer, Following, SafeMode, SafeRising, Spectating = nil, false, false, false, false
    local AutoGiftTween, FOVLock = false, false
    local ActiveTween, ActiveTweenTargetPos, LockedRoot = nil, nil, nil
    local SavedCollide, NoclipActive, ActiveTab = {}, false, "MAIN"
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    local old = PlayerGui:FindFirstChild("DaddyTemiXama")
    if old then old:Destroy() end
    old = workspace:FindFirstChild("DaddyTemiXama_ESP")
    if old then old:Destroy() end
    local GUI = Instance.new("ScreenGui")
    GUI.Name, GUI.ResetOnSpawn, GUI.IgnoreGuiInset = "DaddyTemiXama", false, true
    GUI.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    GUI.Parent = PlayerGui
    local ESPFolder = Instance.new("Folder")
    ESPFolder.Name, ESPFolder.Parent = "DaddyTemiXama_ESP", workspace
    local TargetESP = Instance.new("BillboardGui")
    TargetESP.Name, TargetESP.Size = "SelectedPlayerESP", UDim2.fromOffset(240,42)
    TargetESP.StudsOffset, TargetESP.AlwaysOnTop = Vector3.new(0,ESP_HEIGHT_OFFSET,0), true
    TargetESP.MaxDistance, TargetESP.Enabled, TargetESP.Parent = 100000, false, ESPFolder
    local TargetESPLabel = Instance.new("TextLabel")
    TargetESPLabel.Size, TargetESPLabel.BackgroundTransparency = UDim2.fromScale(1,1), 1
    TargetESPLabel.TextColor3, TargetESPLabel.TextStrokeColor3 = Color3.new(1,1,1), Color3.new(0,0,0)
    TargetESPLabel.TextStrokeTransparency = 0.2
    TargetESPLabel.Font, TargetESPLabel.TextSize, TargetESPLabel.Text = Enum.Font.GothamBold, 15, ""
    TargetESPLabel.Parent = TargetESP

    local function FormatNumber(value)
        local num = tonumber(value)
        if not num then return tostring(value) end
        if math.abs(num) >= 1000000 then return string.format("%.1f",num/1000000):gsub("%.0$", "").."M" end
        if math.abs(num) >= 100000 then return string.format("%.1f",num/1000):gsub("%.0$", "").."K" end
        return tostring(num)
    end
    local function GetPrimaryLeaderstat(player)
        local stats = player:FindFirstChild("leaderstats")
        if stats then
            for _,child in ipairs(stats:GetChildren()) do
                if child:IsA("ValueBase") then return child.Name,FormatNumber(child.Value) end
            end
        end
        for _,child in ipairs(player:GetChildren()) do
            if child:IsA("ValueBase") then return child.Name,FormatNumber(child.Value) end
        end
        return "Stat","--"
    end
    local function ClearTargetESP()
        TargetESP.Adornee,TargetESP.Enabled,TargetESPLabel.Text = nil,false,""
    end
    local function UpdateTargetESP()
        if not SelectedPlayer or not SelectedPlayer.Parent or SelectedPlayer == LocalPlayer then
            ClearTargetESP() return
        end
        local char = SelectedPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then ClearTargetESP() return end
        local own = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local distance = own and tostring(math.floor((own.Position-root.Position).Magnitude)).." studs" or "-- studs"
        TargetESP.Adornee,TargetESP.Enabled = root,true
        TargetESPLabel.Text = SelectedPlayer.DisplayName.." (@"..SelectedPlayer.Name..") - "..distance
    end

    local function Corner(obj,r)
        local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r) c.Parent=obj return c
    end
    local function Stroke(obj,color,thick)
        local s=Instance.new("UIStroke") s.Color=color or Color3.fromRGB(55,55,65)
        s.Thickness=thick or 1 s.Parent=obj return s
    end
    local glows={}
    local function Glow(label,base,accent,speed)
        label.TextColor3=Color3.new(1,1,1)
        local stroke=Stroke(label,accent or Theme.Accent,1.15)
        stroke.Transparency=0.45
        local grad=Instance.new("UIGradient")
        grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,base or Theme.Text),ColorSequenceKeypoint.new(0.5,accent or Theme.Accent),ColorSequenceKeypoint.new(1,base or Theme.Text)})
        grad.Offset=Vector2.new(-1,0) grad.Parent=label
        table.insert(glows,{gradient=grad,stroke=stroke,speed=speed or 1.4,phase=math.random()*math.pi*2})
    end
    local function Label(parent,text,size,pos,fontSize,color,font,align)
        local l=Instance.new("TextLabel") l.BackgroundTransparency=1 l.Text=text
        l.Size=size l.Position=pos l.Font=font or Enum.Font.Code
        l.TextSize=fontSize or 13 l.TextColor3=color or Theme.Text
        l.TextXAlignment=align or Enum.TextXAlignment.Left
        l.TextYAlignment=Enum.TextYAlignment.Center l.ZIndex=5 l.Parent=parent return l
    end
    local function Panel(parent,name,pos,size,color,z)
        local f=Instance.new("Frame") f.Name=name f.Position=pos f.Size=size
        f.BackgroundColor3=color or Theme.Panel f.BorderSizePixel=0 f.ZIndex=z or 3 f.Parent=parent return f
    end
    local function Button(parent,text,pos,size,color,z)
        local b=Instance.new("TextButton") b.Position=pos b.Size=size
        b.BackgroundColor3=color or Theme.PanelAlt b.BorderSizePixel=0
        b.Text=text b.TextColor3=Theme.Text b.TextSize=11 b.Font=Enum.Font.Code
        b.ZIndex=z or 5 b.Parent=parent Corner(b,7) return b
    end

    local Frame=Panel(GUI,"Main",UDim2.new(0.5,0,0.5,0),UDim2.fromOffset(720,480),Theme.BG,2)
    Frame.AnchorPoint=Vector2.new(0.5,0.5) Frame.Active=true Frame.Draggable=true Frame.ClipsDescendants=true
    Corner(Frame,12) Stroke(Frame,Color3.fromRGB(54,54,63),1)
    local SnowLayer=Panel(Frame,"SnowLayer",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Theme.BG,1)
    SnowLayer.BackgroundTransparency=1 SnowLayer.ClipsDescendants=true
    local Back=Panel(SnowLayer,"Background",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Theme.BG,1)
    local gradient=Instance.new("UIGradient")
    gradient.Color=ColorSequence.new(Color3.fromRGB(22,24,30),Color3.fromRGB(13,13,17))
    gradient.Rotation=90 gradient.Parent=Back
    local Snowflakes={}
    for _=1,SNOWFLAKE_COUNT do
        local flake=Label(SnowLayer,"❄",UDim2.fromOffset(20,20),UDim2.new(math.random(),0,-math.random(),0),math.random(10,16),Color3.fromRGB(215,224,240))
        flake.TextTransparency=math.random(45,80)/100 flake.ZIndex=2
        Snowflakes[flake]={speed=math.random(10,28)/100,drift=math.random(-12,12)/100,t=math.random()*10}
    end
    local Header=Panel(Frame,"Header",UDim2.fromOffset(0,0),UDim2.new(1,0,0,42),Theme.BGHeader,4)
    local icon=Instance.new("ImageLabel")
    icon.Name="HeaderLogo"
    icon.Position=UDim2.fromOffset(10,5)
    icon.Size=UDim2.fromOffset(32,32)
    icon.BackgroundColor3=Color3.fromRGB(22,22,25)
    icon.BorderSizePixel=0
    icon.Image="rbxthumb://type=Asset&id=87617058466375&w=420&h=420"
    icon.ScaleType=Enum.ScaleType.Fit
    icon.ZIndex=6
    icon.Parent=Header
    Corner(icon,8)
    local title=Label(Header,"XAMA x Kingtemi123 Bounty Hunt",UDim2.new(1,-150,1,0),UDim2.fromOffset(52,0),13)
    Glow(title,Theme.Text,Theme.Accent,1.3)
    local MinimizeButton=Button(Header,"—",UDim2.new(1,-76,0,6),UDim2.fromOffset(34,30),Theme.PanelAlt,6)
    MinimizeButton.TextSize=16
    local CloseButton=Button(Header,"×",UDim2.new(1,-38,0,6),UDim2.fromOffset(30,30),Theme.PanelAlt,6)
    CloseButton.TextSize=18 CloseButton.TextColor3=Theme.SubText

    local Sidebar=Panel(Frame,"Sidebar",UDim2.fromOffset(0,42),UDim2.new(0,168,1,-42),Color3.fromRGB(15,15,19),3)
    Sidebar.BackgroundTransparency=0.08
    Panel(Sidebar,"Divider",UDim2.new(1,-1,0,0),UDim2.new(0,1,1,0),Color3.fromRGB(54,54,63),4)
    Label(Sidebar,"MENU",UDim2.new(1,-24,0,24),UDim2.fromOffset(14,16),10,Theme.SubText)
    local function Nav(text,symbol,y)
        local b=Button(Sidebar,"",UDim2.fromOffset(9,y),UDim2.new(1,-19,0,34),Color3.fromRGB(28,28,35))
        Label(b,symbol,UDim2.fromOffset(30,34),UDim2.fromOffset(2,0),text=="CHRISTMAS EVENT" and 12 or 16,Theme.Text,Enum.Font.GothamBold,Enum.TextXAlignment.Center)
        local l=Label(b,text,UDim2.new(1,-44,1,0),UDim2.fromOffset(36,0),text=="CHRISTMAS EVENT" and 10 or 12,Theme.SubText)
        Glow(l,Theme.Text,Theme.Accent,1.5)
        return b,l
    end
    local MainTab,mainTabLabel=Nav("MAIN","愛",48)
    local EventTab,eventTabLabel=Nav("CHRISTMAS EVENT","❅",88)
    local ExtraTab,extraTabLabel=Nav("EXTRA","✚",128)
    local MainPanel=Panel(Frame,"MainPanel",UDim2.fromOffset(168,42),UDim2.new(1,-168,1,-42),Theme.BG,3)
    MainPanel.BackgroundTransparency=1
    local SelectorRow=Panel(MainPanel,"Selector",UDim2.fromOffset(20,38),UDim2.new(1,-40,0,40),Theme.Panel,4)
    Corner(SelectorRow,7) Stroke(SelectorRow)
    Label(SelectorRow,"◇",UDim2.fromOffset(28,40),UDim2.fromOffset(8,0),16,Theme.Text,Enum.Font.Code,Enum.TextXAlignment.Center)
    local SelectedPlayerText=Label(SelectorRow,"No player selected",UDim2.new(1,-138,0,28),UDim2.fromOffset(46,6),11,Theme.SubText)
    SelectedPlayerText.BackgroundTransparency=0 SelectedPlayerText.BackgroundColor3=Color3.fromRGB(17,17,21)
    SelectedPlayerText.TextXAlignment=Enum.TextXAlignment.Center SelectedPlayerText.TextTruncate=Enum.TextTruncate.AtEnd
    Corner(SelectedPlayerText,5)
    local RefreshBtn=Button(SelectorRow,"REFRESH",UDim2.new(1,-84,0,6),UDim2.fromOffset(74,28),Theme.PanelAlt)
    RefreshBtn.TextSize=10
    local section=Label(MainPanel,"Player list",UDim2.fromOffset(180,20),UDim2.fromOffset(22,84),10)
    Glow(section,Theme.Text,Theme.Accent,1.2)
    local PlayerList=Instance.new("ScrollingFrame")
    PlayerList.Name="PlayerList" PlayerList.Position=UDim2.fromOffset(20,106)
    PlayerList.Size=UDim2.new(1,-40,0,152) PlayerList.BackgroundColor3=Theme.Panel
    PlayerList.BorderSizePixel=0 PlayerList.ScrollBarThickness=4
    PlayerList.ScrollBarImageColor3=Color3.fromRGB(125,130,142)
    PlayerList.AutomaticCanvasSize=Enum.AutomaticSize.Y
    PlayerList.CanvasSize=UDim2.fromOffset(0,0) PlayerList.ZIndex=4 PlayerList.Parent=MainPanel
    Corner(PlayerList,7) Stroke(PlayerList)
    local Layout=Instance.new("UIListLayout") Layout.Padding=UDim.new(0,5)
    Layout.SortOrder=Enum.SortOrder.LayoutOrder Layout.Parent=PlayerList
    local Padding=Instance.new("UIPadding")
    Padding.PaddingTop=UDim.new(0,6) Padding.PaddingLeft=UDim.new(0,6)
    Padding.PaddingRight=UDim.new(0,6) Padding.PaddingBottom=UDim.new(0,6)
    Padding.Parent=PlayerList
    local Status=Label(MainPanel,"Yo Select a player",UDim2.new(1,-40,0,18),UDim2.fromOffset(22,265),10,Theme.SubText)
    Status.Visible=false
    local SecondaryStatus=Label(MainPanel,"Nil",UDim2.new(1,-40,0,18),UDim2.fromOffset(22,283),10,Color3.fromRGB(125,130,142))
    SecondaryStatus.Visible=false
    local function ToggleRow(parent,y,text,accent)
        local b=Button(parent,"",UDim2.fromOffset(20,y),UDim2.new(1,-40,0,38),Theme.Panel,4)
        Stroke(b) Label(b,"◇",UDim2.fromOffset(28,38),UDim2.fromOffset(8,0),15,Theme.Text,Enum.Font.Code,Enum.TextXAlignment.Center)
        local l=Label(b,text,UDim2.new(1,-120,1,0),UDim2.fromOffset(45,0),11)
        Glow(l,Theme.Text,accent or Theme.Accent,1.4)
        local state=Label(b,"OFF",UDim2.fromOffset(42,38),UDim2.new(1,-104,0,0),10,Theme.SubText,Enum.Font.Code,Enum.TextXAlignment.Center)
        local track=Panel(b,"Track",UDim2.new(1,-52,0.5,-9),UDim2.fromOffset(38,18),Color3.fromRGB(62,62,71),5)
        Corner(track,9)
        local knob=Panel(track,"Knob",UDim2.fromOffset(2,2),UDim2.fromOffset(14,14),Theme.Text,6)
        Corner(knob,7)
        return b,state,track,knob
    end
    local SafeModeButton,SafeModeState,SwitchTrack,SwitchKnob=ToggleRow(MainPanel,308,"SAFE MODE",Theme.Accent)
    local function Action(text,pos,size,color)
        local b=Button(MainPanel,text,pos,size,color) Stroke(b,Color3.fromRGB(65,65,74)) return b
    end
    local FollowButton=Action("> FOLLOW",UDim2.fromOffset(20,356),UDim2.new(0.333,-20,0,38),Color3.fromRGB(14,14,16))
    local SpectateButton=Action("◎ SPECTATE",UDim2.new(0.333,6,0,356),UDim2.new(0.333,-16,0,38),Color3.fromRGB(14,14,16))
    local StopButton=Action("[] STOP",UDim2.new(0.666,-4,0,356),UDim2.new(0.334,-16,0,38),Color3.fromRGB(14,14,16))
    local animatedBorders={}
    for _,button in ipairs({FollowButton,SpectateButton,StopButton}) do
        button.TextColor3=Color3.fromRGB(245,245,245)
        local outline=button:FindFirstChildOfClass("UIStroke")
        outline.Color=Color3.new(1,1,1)
        outline.Thickness=1.8
        outline.Transparency=0
        local shine=Instance.new("UIGradient")
        shine.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(80,80,80)),
            ColorSequenceKeypoint.new(0.35,Color3.fromRGB(255,255,255)),
            ColorSequenceKeypoint.new(0.65,Color3.fromRGB(190,190,190)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(80,80,80))
        })
        shine.Parent=outline
        table.insert(animatedBorders,{stroke=outline,gradient=shine})
    end

    local EventPanel=Panel(Frame,"ChristmasEventPanel",UDim2.fromOffset(168,42),UDim2.new(1,-168,1,-42),Theme.BG,3)
    EventPanel.BackgroundTransparency=1 EventPanel.Visible=false
    local eh=Label(EventPanel,"CHRISTMAS EVENT",UDim2.new(1,-40,0,24),UDim2.fromOffset(22,16),13)
    Glow(eh,Theme.Text,Color3.fromRGB(160,225,255),1.4)
    local AutoGiftButton,AutoGiftState,GiftTrack,GiftKnob=ToggleRow(EventPanel,56,"AUTO TWEEN GIFT BOXES",Theme.Good)
    AutoGiftButton.Size=UDim2.new(1,-40,0,44)
    local GiftStatus=Label(EventPanel,"GIFT STATUS / Idle",UDim2.new(1,-40,0,20),UDim2.fromOffset(22,114),10,Theme.SubText)
    GiftStatus.Visible = false
    Glow(GiftStatus,Theme.SubText,Theme.Accent,1.2)
    local GiftCountLabel=Label(EventPanel,"TARGET PART / "..GIFT_PART_NAME,UDim2.new(1,-40,0,20),UDim2.fromOffset(22,136),10,Theme.SubText)
    GiftCountLabel.Visible = false

    local ExtraPanel=Panel(Frame,"ExtraPanel",UDim2.fromOffset(168,42),UDim2.new(1,-168,1,-42),Theme.BG,3)
    ExtraPanel.BackgroundTransparency=1 ExtraPanel.Visible=false
    local extraHeader=Label(ExtraPanel,"EXTRA",UDim2.new(1,-40,0,24),UDim2.fromOffset(22,16),13)
    Glow(extraHeader,Theme.Text,Theme.Accent,1.4)
    local FOVLockButton,FOVLockState,FOVTrack,FOVKnob=ToggleRow(ExtraPanel,56,"FOV LOCK",Theme.Accent)
    FOVLockButton.Size=UDim2.new(1,-40,0,44)
    local FOVStatus=Label(ExtraPanel,"TARGET / Select a player in MAIN",UDim2.new(1,-40,0,20),UDim2.fromOffset(22,114),11,Theme.SubText)
    FOVStatus.Visible = false
    local FOVInfo=Label(ExtraPanel,"Camera tracks the selected player's torso",UDim2.new(1,-40,0,20),UDim2.fromOffset(22,140),10,Theme.SubText)
    FOVInfo.Visible = false
    local function ToggleVisual(state,track,knob,on,color)
        state.Text=on and "ON" or "OFF"
        state.TextColor3=on and color or Theme.SubText
        track.BackgroundColor3=on and color or Color3.fromRGB(62,62,71)
        knob.Position=UDim2.fromOffset(on and 22 or 2,2)
    end
    local RemoveLagButton,RemoveLagState,LagTrack,LagKnob=ToggleRow(ExtraPanel,114,"REMOVE LAG",Theme.Text)
    RemoveLagButton.Size=UDim2.new(1,-40,0,44)
    local ServerHopButton=Button(ExtraPanel,"↻ SERVER HOP",UDim2.fromOffset(20,174),UDim2.new(1,-40,0,44),Color3.fromRGB(14,14,16),5)
    Stroke(ServerHopButton,Color3.fromRGB(185,185,185),1.4)
    ServerHopButton.TextColor3=Color3.fromRGB(245,245,245)
    local TeleportService=game:GetService("TeleportService")
    local RemoveLag=false
    local OriginalParts={}
    local LagAddedConn=nil
    local function OptimizePart(part)
        if not part:IsA("BasePart") or OriginalParts[part] then return end
        if LocalPlayer.Character and part:IsDescendantOf(LocalPlayer.Character) then return end
        local model=part:FindFirstAncestorOfClass("Model")
        if model and Players:GetPlayerFromCharacter(model) then return end
        OriginalParts[part]={material=part.Material,color=part.Color,reflectance=part.Reflectance}
        part.Material=Enum.Material.Plastic
        part.Color=Color3.fromRGB(125,125,125)
        part.Reflectance=0
    end
    local function SetRemoveLag(enabled)
        RemoveLag=enabled
        ToggleVisual(RemoveLagState,LagTrack,LagKnob,enabled,Theme.Text)
        if enabled then
            for _,obj in ipairs(workspace:GetDescendants()) do OptimizePart(obj) end
            LagAddedConn=workspace.DescendantAdded:Connect(function(obj)
                if RemoveLag then OptimizePart(obj) end
            end)
        else
            if LagAddedConn then LagAddedConn:Disconnect() LagAddedConn=nil end
            for part,original in pairs(OriginalParts) do
                if part and part.Parent then
                    part.Material=original.material
                    part.Color=original.color
                    part.Reflectance=original.reflectance
                end
            end
            table.clear(OriginalParts)
        end
    end
    RemoveLagButton.MouseButton1Click:Connect(function() SetRemoveLag(not RemoveLag) end)
    local hopping=false
    ServerHopButton.MouseButton1Click:Connect(function()
        if hopping then return end
        hopping=true
        ServerHopButton.Text="↻ JOINING SERVER..."
        task.spawn(function()
            local ok,err=pcall(function()
                TeleportService:TeleportAsync(game.PlaceId,{LocalPlayer})
            end)
            if not ok then
                warn("[XAMA] Server hop failed: "..tostring(err))
                ServerHopButton.Text="SERVER HOP FAILED - RETRY"
                hopping=false
            end
        end)
    end)
    TeleportService.TeleportInitFailed:Connect(function(player)
        if player==LocalPlayer and GUI.Parent then
            hopping=false
            ServerHopButton.Text="SERVER HOP FAILED - RETRY"
        end
    end)
    local minimized=false
    local function SetTab(tab)
        ActiveTab=tab
        MainPanel.Visible=not minimized and tab=="MAIN"
        EventPanel.Visible=not minimized and tab=="EVENT"
        ExtraPanel.Visible=not minimized and tab=="EXTRA"
        for name,b in pairs({MAIN=MainTab,EVENT=EventTab,EXTRA=ExtraTab}) do
            b.BackgroundColor3=name==tab and Color3.fromRGB(43,43,51) or Color3.fromRGB(28,28,35)
        end
    end
    MainTab.MouseButton1Click:Connect(function() SetTab("MAIN") end)
    EventTab.MouseButton1Click:Connect(function() SetTab("EVENT") end)
    ExtraTab.MouseButton1Click:Connect(function() SetTab("EXTRA") end)
    SetTab("MAIN")

    local function SetCharacterNoclip(enabled)
        local char=LocalPlayer.Character
        if not char then table.clear(SavedCollide) NoclipActive=false return end
        if enabled then
            if not NoclipActive then table.clear(SavedCollide) NoclipActive=true end
            for _,part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.Name~="HumanoidRootPart" then
                    if SavedCollide[part]==nil then SavedCollide[part]=part.CanCollide end
                    part.CanCollide=false
                end
            end
        elseif NoclipActive then
            for part,collide in pairs(SavedCollide) do
                if part and part.Parent then part.CanCollide=collide end
            end
            table.clear(SavedCollide) NoclipActive=false
        end
    end
    local function CancelActiveTween()
        if ActiveTween then ActiveTween:Cancel() ActiveTween=nil end
        ActiveTweenTargetPos=nil
    end
    local function ReleaseLockedRoot()
        if LockedRoot and LockedRoot.Parent then LockedRoot.Anchored=false end
        LockedRoot=nil
    end
    local function ResetCameraToSelf()
        Spectating=false SpectateButton.BackgroundColor3=Color3.fromRGB(14,14,16)
        local cam=workspace.CurrentCamera
        local hum=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if cam and hum then cam.CameraType=Enum.CameraType.Custom cam.CameraSubject=hum end
    end
    local function SetFOVLock(enabled)
        if enabled and (not SelectedPlayer or not SelectedPlayer.Parent) then
            FOVStatus.Text="TARGET / Select a player in MAIN first"
            enabled=false
        end
        FOVLock=enabled
        ToggleVisual(FOVLockState,FOVTrack,FOVKnob,enabled,Theme.Accent)
        FOVStatus.Text=enabled and ("TARGET / "..SelectedPlayer.Name) or "TARGET / FOV Lock disabled"
        if not enabled and not Spectating then ResetCameraToSelf() end
    end
    FOVLockButton.MouseButton1Click:Connect(function() SetFOVLock(not FOVLock) end)
    local function StopGiftTween()
        AutoGiftTween=false ToggleVisual(AutoGiftState,GiftTrack,GiftKnob,false,Theme.Good)
        CancelActiveTween()
    end
    local function StopMotion()
        Following=false SafeRising=false StopGiftTween() CancelActiveTween()
        FollowButton.BackgroundColor3=Color3.fromRGB(14,14,16)
        ReleaseLockedRoot() SetCharacterNoclip(false)
    end
    local function GetNearestGiftBox(pos)
        local nearest,dist=nil,math.huge
        for _,desc in ipairs(workspace:GetDescendants()) do
            if desc.Name==GIFT_PART_NAME then
                local part=desc:IsA("BasePart") and desc or (desc:IsA("Model") and (desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart",true)))
                if part and part.Parent then
                    local d=(part.Position-pos).Magnitude
                    if d<dist then nearest,dist=part,d end
                end
            end
        end
        return nearest,dist
    end
    local giftGeneration=0
    local function RunGiftAutoTween()
        giftGeneration+=1
        local generation=giftGeneration
        task.spawn(function()
            while AutoGiftTween and GUI.Parent and generation==giftGeneration do
                local root=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not root then GiftStatus.Text="GIFT STATUS / Waiting for character..." task.wait(0.4) continue end
                local gift,dist=GetNearestGiftBox(root.Position)
                if not gift then
                    GiftStatus.Text="GIFT STATUS / No "..GIFT_PART_NAME.." found"
                    GiftCountLabel.Text="NEAREST / -- studs" task.wait(0.75) continue
                end
                SetCharacterNoclip(true)
                local pos=gift.Position+Vector3.new(0,GROUND_OFFSET,0)
                local speed=SafeMode and FOLLOW_SPEED_SAFE or FOLLOW_SPEED_NORMAL
                GiftStatus.Text="GIFT STATUS / Tweening ("..speed.." spd)"
                GiftCountLabel.Text="NEAREST / "..math.floor(dist).." studs"
                CancelActiveTween()
                local tween=TweenService:Create(root,TweenInfo.new(math.max(dist/math.max(speed,1),0.08),Enum.EasingStyle.Linear),{CFrame=CFrame.new(pos,gift.Position)})
                ActiveTween=tween ActiveTweenTargetPos=pos tween:Play() tween.Completed:Wait()
                if ActiveTween==tween then ActiveTween=nil ActiveTweenTargetPos=nil end
                task.wait(0.15)
            end
            if generation==giftGeneration then
                if not Following and not SafeRising then SetCharacterNoclip(false) end
                GiftStatus.Text="GIFT STATUS / Idle"
            end
        end)
    end
    local function SetAutoGiftTween(enabled)
        if enabled then
            Following=false SafeRising=false ReleaseLockedRoot()
            FollowButton.BackgroundColor3=Color3.fromRGB(14,14,16)
            AutoGiftTween=true ToggleVisual(AutoGiftState,GiftTrack,GiftKnob,true,Theme.Good)
            SetCharacterNoclip(true) RunGiftAutoTween()
        else
            StopGiftTween()
            if not Following and not SafeRising then SetCharacterNoclip(false) end
        end
    end
    AutoGiftButton.MouseButton1Click:Connect(function() SetAutoGiftTween(not AutoGiftTween) end)
    local UserInputService = game:GetService("UserInputService")
    local FloatingButton = Instance.new("ImageButton")
    FloatingButton.Name = "FloatingRestoreButton"
    FloatingButton.Size = UDim2.fromOffset(64,64)
    FloatingButton.Position = UDim2.new(0.5, -32, 0.2, 0)
    FloatingButton.BackgroundColor3 = Theme.Panel
    FloatingButton.BorderSizePixel = 0
    FloatingButton.Image = "rbxthumb://type=Asset&id=87617058466375&w=420&h=420"
    FloatingButton.ScaleType = Enum.ScaleType.Crop
    FloatingButton.Visible = false
    FloatingButton.Active = true
    FloatingButton.ZIndex = 20
    FloatingButton.Parent = GUI
    Corner(FloatingButton, 15)

    local dragging = false
    local dragStart, startPosition, dragInput
    local dragged = false
    FloatingButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragged = false
            dragStart = input.Position
            startPosition = FloatingButton.Position
            dragInput = input
        end
    end)
    FloatingButton.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    local dragChangedConn = UserInputService.InputChanged:Connect(function(input)
        if not dragging or input ~= dragInput then return end
        local delta = input.Position - dragStart
        if delta.Magnitude > 6 then dragged = true end
        local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
        local startX = startPosition.X.Scale * viewport.X + startPosition.X.Offset
        local startY = startPosition.Y.Scale * viewport.Y + startPosition.Y.Offset
        FloatingButton.Position = UDim2.fromOffset(
            math.clamp(startX + delta.X, 0, math.max(0, viewport.X - 64)),
            math.clamp(startY + delta.Y, 0, math.max(0, viewport.Y - 64))
        )
    end)
    local dragEndedConn = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    MinimizeButton.MouseButton1Click:Connect(function()
        minimized = true
        Frame.Visible = false
        FloatingButton.Visible = true
    end)
    FloatingButton.MouseButton1Click:Connect(function()
        if dragged then
            dragged = false
            return
        end
        minimized = false
        FloatingButton.Visible = false
        Frame.Visible = true
        SetTab(ActiveTab)
    end)
    CloseButton.MouseEnter:Connect(function() CloseButton.TextColor3=Theme.Bad end)
    CloseButton.MouseLeave:Connect(function() CloseButton.TextColor3=Theme.SubText end)
    local function SetSafeMode(enabled)
        SafeMode=enabled ToggleVisual(SafeModeState,SwitchTrack,SwitchKnob,enabled,Theme.Accent)
        if enabled then
            Following=false StopGiftTween() CancelActiveTween()
            FollowButton.BackgroundColor3=Color3.fromRGB(14,14,16)
            SafeRising=true SetCharacterNoclip(true)
            Status.Text="STATUS / Safe Mode ON" SecondaryStatus.Text="SYSTEM / Rising mode + noclip active"
        else
            SafeRising=false ReleaseLockedRoot()
            if not Following and not AutoGiftTween then SetCharacterNoclip(false) end
            Status.Text="STATUS / Safe Mode OFF" SecondaryStatus.Text="SYSTEM / Safe rise stopped"
        end
    end
    SafeModeButton.MouseButton1Click:Connect(function() SetSafeMode(not SafeMode) end)
    local function StartFollowing()
        if not SelectedPlayer or not SelectedPlayer.Parent then
            Status.Text="STATUS / Select a valid player" SecondaryStatus.Text="SYSTEM / No target selected" return
        end
        SafeRising=false StopGiftTween() ReleaseLockedRoot()
        Following=true SetCharacterNoclip(true)
        FollowButton.BackgroundColor3=Color3.fromRGB(14,14,16)
        Status.Text="STATUS / Following: "..SelectedPlayer.Name
        SecondaryStatus.Text="SYSTEM / Smooth tween follow active"
    end
    local function ToggleSpectate()
        if Spectating then
            ResetCameraToSelf() Status.Text="STATUS / Spectate stopped"
            SecondaryStatus.Text="SYSTEM / Camera returned to character" return
        end
        if not SelectedPlayer or not SelectedPlayer.Parent then Status.Text="STATUS / Select a valid player to spectate" return end
        local hum=SelectedPlayer.Character and SelectedPlayer.Character:FindFirstChildOfClass("Humanoid")
        local cam=workspace.CurrentCamera
        if hum and cam then
            if FOVLock then SetFOVLock(false) end
            Spectating=true SpectateButton.BackgroundColor3=Color3.fromRGB(14,14,16)
            cam.CameraType=Enum.CameraType.Custom cam.CameraSubject=hum
            Status.Text="STATUS / Spectating: "..SelectedPlayer.Name
            SecondaryStatus.Text="SYSTEM / Click SPECTATE again to return"
        end
    end
    local function RefreshPlayers()
        for _,child in ipairs(PlayerList:GetChildren()) do
            if child.Name=="PlayerEntry" or child.Name=="EmptyLabel" then child:Destroy() end
        end
        local count=0
        for _,player in ipairs(Players:GetPlayers()) do
            if player~=LocalPlayer then
                count+=1
                local entry=Panel(PlayerList,"PlayerEntry",UDim2.fromOffset(0,0),UDim2.new(1,-4,0,48),SelectedPlayer==player and Color3.fromRGB(52,62,78) or Color3.fromRGB(37,37,44),5)
                entry.LayoutOrder=count Corner(entry,6)
                local b=Button(entry,player.DisplayName.." (@"..player.Name..")",UDim2.fromOffset(6,2),UDim2.new(1,-12,0,23),Theme.Panel,6)
                b.BackgroundTransparency=1 b.Font=Enum.Font.GothamBold b.TextSize=12 b.TextXAlignment=Enum.TextXAlignment.Left
                local stats=Label(entry,"Distance: -- | Stat: --",UDim2.new(1,-12,0,20),UDim2.fromOffset(6,25),10,Theme.SubText,Enum.Font.Gotham)
                stats.ZIndex=6
                b.MouseButton1Click:Connect(function()
                    SelectedPlayer=player SelectedPlayerText.Text=player.DisplayName.." (@"..player.Name..")"
                    Status.Text="STATUS / Selected: "..player.Name
                    SecondaryStatus.Text="TARGET / "..player.DisplayName
                    if FOVLock then FOVStatus.Text="TARGET / "..player.Name end
                    UpdateTargetESP() RefreshPlayers()
                end)
                task.spawn(function()
                    while entry.Parent and player.Parent do
                        local myRoot=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                        local theirRoot=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                        local dist=myRoot and theirRoot and (tostring(math.floor((myRoot.Position-theirRoot.Position).Magnitude)).." studs") or "--"
                        local statName,statValue=GetPrimaryLeaderstat(player)
                        stats.Text="Distance: "..dist.." | "..statName..": "..statValue
                        task.wait(STATS_RATE)
                    end
                end)
            end
        end
        if count==0 then
            Label(PlayerList,"No other players in server (test with 2+ clients)",UDim2.new(1,-12,0,36),UDim2.fromOffset(0,0),11,Theme.SubText).Name="EmptyLabel"
        end
        task.defer(function()
            if PlayerList.Parent then PlayerList.CanvasSize=UDim2.fromOffset(0,Layout.AbsoluteContentSize.Y+14) end
        end)
    end
    FollowButton.MouseButton1Click:Connect(StartFollowing)
    SpectateButton.MouseButton1Click:Connect(ToggleSpectate)
    RefreshBtn.MouseButton1Click:Connect(RefreshPlayers)
    StopButton.MouseButton1Click:Connect(function()
        SetFOVLock(false) SetSafeMode(false) StopMotion() ResetCameraToSelf()
        Status.Text="STATUS / Stopped" SecondaryStatus.Text="SYSTEM / Motion, spectate and FOV lock inactive"
    end)
    local glowClock=0
    local heartbeatConn=RunService.Heartbeat:Connect(function(dt)
        dt=math.min(dt,0.05) glowClock+=dt
        for index,item in ipairs(animatedBorders) do
            local t=glowClock*2.2+index*1.5
            item.gradient.Rotation=(t*55)%360
            item.gradient.Offset=Vector2.new(math.sin(t)*0.65,0)
            item.stroke.Thickness=1.6+0.6*(0.5+0.5*math.sin(t*1.8))
        end
        for _,item in ipairs(glows) do
            local wave=math.sin(glowClock*item.speed+item.phase)
            item.gradient.Offset=Vector2.new(wave*0.75,0)
            item.stroke.Transparency=0.55-wave*0.3
        end
        for flake,data in pairs(Snowflakes) do
            if flake.Parent then
                data.t+=dt
                local p=flake.Position
                local y=p.Y.Scale+data.speed*dt
                local x=p.X.Scale+math.sin(data.t*2)*data.drift*dt
                if y>1.05 then y=-0.05 x=math.random() end
                flake.Position=UDim2.new(x,0,y,0)
            end
        end
        UpdateTargetESP()
        if Spectating and SelectedPlayer and SelectedPlayer.Parent then
            local hum=SelectedPlayer.Character and SelectedPlayer.Character:FindFirstChildOfClass("Humanoid")
            local cam=workspace.CurrentCamera
            if hum and cam and cam.CameraSubject~=hum then cam.CameraSubject=hum end
        end
        local ownRoot=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not ownRoot then ReleaseLockedRoot() return end
        if SafeRising then
            SetCharacterNoclip(true)
            if LockedRoot~=ownRoot then ReleaseLockedRoot() ownRoot.Anchored=true LockedRoot=ownRoot end
            ownRoot.AssemblyLinearVelocity=Vector3.zero
            ownRoot.CFrame=ownRoot.CFrame+Vector3.new(0,SAFE_RISE_SPEED*dt,0)
            return
        end
        ReleaseLockedRoot()
        if Following and SelectedPlayer and SelectedPlayer.Parent then
            SetCharacterNoclip(true)
            local targetRoot=SelectedPlayer.Character and SelectedPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not targetRoot then return end
            local destination=targetRoot.Position+Vector3.new(0,GROUND_OFFSET,0)
            local distance=(destination-ownRoot.Position).Magnitude
            if distance>1.5 then
                local tweenStillRunning = ActiveTween and ActiveTween.PlaybackState==Enum.PlaybackState.Playing
                if not tweenStillRunning then
                    CancelActiveTween()
                    local speed=SafeMode and FOLLOW_SPEED_SAFE or FOLLOW_SPEED_NORMAL
                    -- Keep the configured movement speed over the full distance.
                    -- Do not cap long tweens or restart them every frame as the target moves.
                    local duration=math.max(distance/math.max(speed,1),0.08)
                    ActiveTweenTargetPos=destination
                    ActiveTween=TweenService:Create(ownRoot,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=CFrame.new(destination,targetRoot.Position)})
                    ActiveTween:Play()
                end
            else CancelActiveTween() end
        elseif AutoGiftTween then SetCharacterNoclip(true)
        elseif NoclipActive then SetCharacterNoclip(false) end
    end)
    local renderName="DaddyTemiXama_FOVLock"
    RunService:UnbindFromRenderStep(renderName)
    RunService:BindToRenderStep(renderName,Enum.RenderPriority.Camera.Value+1,function()
        if not FOVLock or not GUI.Parent then return end
        if not SelectedPlayer or not SelectedPlayer.Parent then SetFOVLock(false) return end
        local char=SelectedPlayer.Character
        local target=char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart"))
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        local cam=workspace.CurrentCamera
        if cam and target and hum and hum.Health>0 then
            local pos=cam.CFrame.Position
            if (target.Position-pos).Magnitude>0.01 then
                cam.CFrame=CFrame.lookAt(pos,target.Position)
            end
        end
    end)
    local characterConn=LocalPlayer.CharacterAdded:Connect(function()
        table.clear(SavedCollide) NoclipActive=false StopMotion()
        SetFOVLock(false)
        if Spectating then ResetCameraToSelf() end
    end)
    local addedConn=Players.PlayerAdded:Connect(RefreshPlayers)
    local removedConn=Players.PlayerRemoving:Connect(function(player)
        if SelectedPlayer==player then
            SetFOVLock(false) StopMotion() ResetCameraToSelf()
            SelectedPlayer=nil ClearTargetESP()
            Status.Text="STATUS / Selected player left"
            SecondaryStatus.Text="SYSTEM / Choose another player"
            SelectedPlayerText.Text="No player selected"
        end
        RefreshPlayers()
    end)
    CloseButton.MouseButton1Click:Connect(function()
        SetFOVLock(false) SetSafeMode(false) StopMotion() ResetCameraToSelf()
        RunService:UnbindFromRenderStep(renderName)
        heartbeatConn:Disconnect() characterConn:Disconnect() addedConn:Disconnect() removedConn:Disconnect()
        dragChangedConn:Disconnect() dragEndedConn:Disconnect()
        SetRemoveLag(false)
        ESPFolder:Destroy() GUI:Destroy()
    end)
    local finalSize=Frame.Size Frame.Size=UDim2.fromOffset(0,0)
    TweenService:Create(Frame,TweenInfo.new(0.55,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=finalSize}):Play()
    ClearTargetESP() RefreshPlayers()
end
local ok,err=pcall(Init)
if ok then print("[Daddy Temi x Xama] Loaded successfully")
else warn("[Daddy Temi x Xama] FAILED TO LOAD: "..tostring(err)) end
