--[[
__   __  _  __
\ \ / / | |/ /
 \ V /  | ' / 
  > <   |  <  
 / . \  | . \ 
/_/ \_\ |_|\_\
       Github - https://github.com/SyndromeXph/XoneScriptK-Library
       Author: Yuxingchen
       License: MIT
]]

local env=type(getgenv)=='function' and getgenv() or {}
local function getgenv() return env end
local UserInputService = game:GetService("UserInputService");
local Workspace = game:GetService("Workspace");
local HttpService = game:GetService("HttpService");
local GuiService = game:GetService("GuiService");
local RunService = game:GetService("RunService");
local CoreGui=game:GetService('CoreGui')
if not gethui then
    local player=game:GetService('Players').LocalPlayer
    CoreGui=player and player:FindFirstChildOfClass('PlayerGui') or CoreGui
end
local TweenService = game:GetService("TweenService");
local HapticService = game:GetService("HapticService");
local GuiInset = GuiService:GetGuiInset().Y;
local IsMobilePlatform = (function()
	if getgenv and type(getgenv) == "function" then
		local Ok, Env = pcall(getgenv);
		if Ok and Env and Env.CoincideMobile ~= nil then
			return Env.CoincideMobile and true or false;
		end;
	end;
	local OkPlat, Plat = pcall(function() return UserInputService:GetPlatform() end);
	if OkPlat and (Plat == Enum.Platform.Android or Plat == Enum.Platform.IOS) then
		return true;
	end;
    if OkPlat and Plat and (Plat.Name=='Windows' or Plat.Name=='OSX' or Plat.Name=='Linux' or Plat.Name=='UWP') then return false end
	if not UserInputService.TouchEnabled then return false end;
	if not UserInputService.MouseEnabled or not UserInputService.KeyboardEnabled then return true end;
	local Cam = Workspace.CurrentCamera;
	local Vp = Cam and Cam.ViewportSize or Vector2.new(800, 600);
	return math.min(Vp.X, Vp.Y) < 500;
end)();
local MobileUIScaleValue = 1;
local function ClampWindowSize(Width, Height)
	if not IsMobilePlatform then return Width, Height end;
	return math.min(Width, 1600), math.min(Height, 1600);
end;
local NewColorSequence = ColorSequence.new;
local NewColorSequenceKeypoint = ColorSequenceKeypoint.new;
local NewNumberSequence = NumberSequence.new;
local NewNumberSequenceKeypoint = NumberSequenceKeypoint.new;
function FakePointer()
	local A = math.random(0, 0xFFFFFF);
	local B = math.random(0, 0xFFFFFF);
	local Hex = string.format("%06x%06x", A, B);
	return setmetatable({}, {
		__tostring = function()
			return "function: 0x" .. Hex;
		end;
	});
end;
local Library = {
    Unloaded = false;
	Flags = {};
	Toggles = {};
	Options = {};
	Connections = {};
	Directory = "XoneScriptK";
	Folders = { "/Fonts", "/Configs", "/Logs" };
	CurrentlyOpen = nil;
	AnimationSpeed = 1;
	LogFile = "XoneScriptK/Logs/Session.log";
	DefaultLogo = "rbxassetid://136469174415866";
    Version = "Responsive 1.0";
};
Library._GradLerps = {}
local Palette = {
	Default = {
		Top = Color3.fromHex("161616");
		Bottom = Color3.fromHex("1E1E1E");
		ContentTop = Color3.fromHex("0A0A0A");
		ContentBottom = Color3.fromHex("171717");
		FooterTop = Color3.fromHex("151515");
		FooterBottom = Color3.fromHex("222222");
		Outline = Color3.fromHex("000000");
		InnerOutline = Color3.fromHex("292929");
		TitleTop = Color3.fromHex("FFFFFF");
		TitleBottom = Color3.fromHex("808080");
		TabActive = Color3.fromHex("FFFFFF");
		Accent = Color3.fromHex("FFFFFF");
		TabInactive = Color3.fromHex("CCCCCC");
	};
};
Library.Palette = Palette;
Library.Accent          = Palette.Default.Accent;
Library.AccentParts     = {};
Library.AccentGradients = {};
Library.AccentCallbacks = {};
local function LightenAccent(C)
	return C:Lerp(Color3.fromRGB(255, 255, 255), 0.6);
end;
function Library:RegisterAccent(Inst, Prop)
	Prop = Prop or "BackgroundColor3";
	table.insert(self.AccentParts, { Inst = Inst, Prop = Prop });
	Inst[Prop] = self.Accent;
end;
function Library:GetVersion()
	return Library.Version or "Unknown"
end
-- UI startup does not depend on a font download, filesystem or external hooks.
do
function ResolveLoaderImage(Source)
    if Source == false then return nil end
    local function ValidImage(D)
        return type(D) == "string" and #D > 100
            and (string.sub(D, 1, 4) == "\137PNG" or string.sub(D, 1, 2) == "\255\216")
    end
    local function HttpGet(Url)
        local Ok, D = pcall(function() return game:HttpGet(Url) end)
        if Ok and type(D) == "string" and #D > 0 then return D end
        return nil
    end
    local function NestedAssetId(D)
        if type(D) ~= "string" or ValidImage(D) then return nil end
        return string.match(D, "rbxassetid://(%d+)")
            or string.match(D, "roblox%.com/asset/%?id=(%d+)")
            or string.match(D, "[?&]id=(%d+)")
    end
    local function FetchAsset(Id, Depth)
        local Urls = {
            "https://assetdelivery.roblox.com/v1/asset?id=" .. Id,
            "https://www.roblox.com/asset?id=" .. Id,
        }
        for _, Url in ipairs(Urls) do
            local D = HttpGet(Url)
            if ValidImage(D) then return D end
            local Nested = NestedAssetId(D)
            if Depth > 0 and Nested and Nested ~= Id then
                local ImageData = FetchAsset(Nested, Depth - 1)
                if ImageData then return ImageData end
            end
        end
        return nil
    end
    if Source == nil then Source = Library._CustomLogo or Library.DefaultLogo end
    if typeof(Source) == "number" then Source = "rbxassetid://" .. tostring(Source) end
    if typeof(Source) ~= "string" then return nil end
    Library._LoaderImageCache = Library._LoaderImageCache or {}
    local Cached = Library._LoaderImageCache[Source]
    if ValidImage(Cached) then return Cached end
    local Id = string.match(Source, "^rbxassetid://(%d+)$")
        or string.match(Source, "^rbxthumb://.*[?&]id=(%d+)")
    local D
    if Id then
        D = FetchAsset(Id, 2)
    elseif string.match(Source, "^https?://") then
        D = HttpGet(Source)
    elseif isfile and isfile(Source) then
        local Ok, FileData = pcall(readfile, Source)
        if Ok then D = FileData end
    end
    if ValidImage(D) then
        Library._LoaderImageCache[Source] = D
        return D
    end
    return nil
end
function BuildDrawingLoader(Title, WindowSize, LogoSrc)
    local Camera = Workspace.CurrentCamera
    local Drawings = {}
    local MiddleX = (Camera.ViewportSize.X / 2) - (WindowSize.X / 2)
    local MiddleY = (Camera.ViewportSize.Y / 2) - (WindowSize.Y / 2)
    local WindowOutline = Drawing.new("Square")
    WindowOutline.Size = WindowSize
    WindowOutline.Thickness = 0
    WindowOutline.Color = Color3.fromHex("#000000")
    WindowOutline.Visible = false
    WindowOutline.Filled = true
    WindowOutline.Position = Vector2.new(MiddleX, MiddleY)
    table.insert(Drawings, WindowOutline)
    local WindowOutlineBorder = Drawing.new("Square")
    WindowOutlineBorder.Size = Vector2.new(WindowOutline.Size.X - 2, WindowOutline.Size.Y - 2)
    WindowOutlineBorder.Position = Vector2.new(WindowOutline.Position.X + 1, WindowOutline.Position.Y + 1)
    WindowOutlineBorder.Thickness = 0
    WindowOutlineBorder.Color = Color3.fromHex("#FFFFFF")
    WindowOutlineBorder.Visible = false
    WindowOutlineBorder.Filled = true
    table.insert(Drawings, WindowOutlineBorder)
    local WindowFrame = Drawing.new("Square")
    WindowFrame.Size = Vector2.new(WindowOutlineBorder.Size.X - 2, WindowOutlineBorder.Size.Y - 2)
    WindowFrame.Position = Vector2.new(WindowOutlineBorder.Position.X + 1, WindowOutlineBorder.Position.Y + 1)
    WindowFrame.Thickness = 0
    WindowFrame.Transparency = 1
    WindowFrame.Color = Color3.fromHex("#191919")
    WindowFrame.Visible = false
    WindowFrame.Filled = true
    table.insert(Drawings, WindowFrame)
    local WindowTitle = Drawing.new("Text")
    WindowTitle.Font = Drawing.Fonts.Plex
    WindowTitle.Size = 13
    WindowTitle.Color = Color3.fromHex("#e8e8e8")
    WindowTitle.Text = Title
    WindowTitle.Position = Vector2.new(WindowFrame.Position.X + (WindowFrame.Size.X / 2), WindowOutlineBorder.Position.Y + 8)
    WindowTitle.Visible = false
    WindowTitle.Center = true
    WindowTitle.Outline = false
    table.insert(Drawings, WindowTitle)
    local WindowText = Drawing.new("Text")
    WindowText.Font = Drawing.Fonts.Plex
    WindowText.Size = 13
    WindowText.Color = Color3.fromHex("#e8e8e8")
    WindowText.Visible = false
    WindowText.Center = true
    WindowText.Outline = false
    table.insert(Drawings, WindowText)
    local SliderInline = Drawing.new("Square")
    SliderInline.Size = Vector2.new(205, 15)
    SliderInline.Color = Color3.fromHex("#323232")
    SliderInline.Transparency = 0.75
    SliderInline.Thickness = 0
    SliderInline.Visible = false
    SliderInline.Filled = true
    table.insert(Drawings, SliderInline)
    local SliderOutline = Drawing.new("Square")
    SliderOutline.Size = Vector2.new(SliderInline.Size.X - 2, SliderInline.Size.Y - 2)
    SliderOutline.Color = Color3.fromHex("#000000")
    SliderOutline.Transparency = 0.5
    SliderOutline.Thickness = 0
    SliderOutline.Visible = false
    SliderOutline.Filled = true
    table.insert(Drawings, SliderOutline)
    local SliderFrame = Drawing.new("Square")
    SliderFrame.Color = Color3.fromHex("#FFFFFF")
    SliderFrame.Transparency = 0.75
    SliderFrame.Thickness = 0
    SliderFrame.Visible = false
    SliderFrame.Filled = true
    table.insert(Drawings, SliderFrame)
    local SliderTip = Drawing.new("Square")
    SliderTip.Color = Color3.fromHex("#E6E6E6")
    SliderTip.Transparency = 0.45
    SliderTip.Thickness = 0
    SliderTip.Visible = false
    SliderTip.Filled = true
    table.insert(Drawings, SliderTip)
    local MiddleIcon = Drawing.new("Image");
    MiddleIcon.Size = Vector2.new(185, 185);
    pcall(function() MiddleIcon.Rounding = 5 end);
    MiddleIcon.Transparency = 1;
    MiddleIcon.Visible = false;
    local LogoData = ResolveLoaderImage(LogoSrc);
    local LogoReady = false;
    if LogoData then
        LogoReady = pcall(function() MiddleIcon.Data = LogoData end);
    end
    table.insert(Drawings, MiddleIcon);
    SliderInline.Position = Vector2.new(
        WindowOutline.Position.X + (WindowOutline.Size.X / 2) - (SliderOutline.Size.X / 2),
        (WindowOutline.Position.Y + WindowOutline.Size.Y) - 30
    );
    SliderOutline.Position = Vector2.new(SliderInline.Position.X + 1, SliderInline.Position.Y + 1);
    SliderFrame.Position = Vector2.new(SliderInline.Position.X + 1, SliderInline.Position.Y + 1);
    WindowText.Position = Vector2.new(WindowFrame.Position.X + (WindowFrame.Size.X / 2), SliderInline.Position.Y - 16);
    MiddleIcon.Position = Vector2.new(
        WindowOutline.Position.X + (WindowOutline.Size.X / 2) - (MiddleIcon.Size.X / 2),
        WindowOutline.Position.Y + (WindowOutline.Size.Y / 2) - (MiddleIcon.Size.Y / 2) - 15
    );
    MiddleIcon.Transparency = 1;
    local function ApplyAccent(C)
        WindowOutlineBorder.Color = C;
        SliderFrame.Color = C;
        SliderTip.Color = C:Lerp(Color3.fromRGB(255, 255, 255), 0.35);
    end;
    Library:OnAccent(ApplyAccent);
    local FadeTargets = {}
    local FadeVisible = {}
    for _, D in ipairs(Drawings) do
        FadeTargets[D] = D.Transparency
        FadeVisible[D] = true
        D.Visible = false
        D.Transparency = 0
    end
    FadeVisible[MiddleIcon] = LogoReady
    FadeVisible[SliderTip] = false
    local RS = game:GetService("RunService")
    local function Fade(From, To, Duration)
        local Start = os.clock()
        while true do
            local T = math.min((os.clock() - Start) / Duration, 1)
            local E = T * T * (3 - 2 * T)
            local A = From + (To - From) * E
            for D, Target in pairs(FadeTargets) do
                pcall(function() D.Transparency = Target * A end)
            end
            if T >= 1 then break end
            RS.RenderStepped:Wait()
        end
    end
    local Max = 2
    local BarFull = SliderInline.Size.X - 2
    local CurW, TargetW = 0, 0
    local SlideDone = false
    task.spawn(function()
        while not SlideDone do
            local Dt = RS.RenderStepped:Wait()
            CurW = CurW + (TargetW - CurW) * math.min(Dt * 10, 1)
            if math.abs(TargetW - CurW) < 0.4 then CurW = TargetW end
            local W = math.max(CurW, 0)
            SliderFrame.Size = Vector2.new(W, SliderInline.Size.Y - 2)
            SliderTip.Visible = W > 3
            SliderTip.Size = Vector2.new(math.min(W, 2.5), SliderInline.Size.Y - 2)
            SliderTip.Position = Vector2.new(SliderInline.Position.X + 1 + math.max(W - 2.5, 0), SliderInline.Position.Y + 1)
        end
    end)
    local Loader = { _Max = Max }
    local Destroyed = false
    function Loader:Set(Val, Txt)
        if Destroyed then return end
        if Val ~= nil then TargetW = BarFull * (math.clamp(tonumber(Val) or 0, 0, Max) / Max) end
        if Txt ~= nil then WindowText.Text = tostring(Txt) end
    end
    function Loader:Destroy()
        if Destroyed then return end
        Destroyed = true
        for K, Fn in ipairs(Library.AccentCallbacks) do
            if Fn == ApplyAccent then table.remove(Library.AccentCallbacks, K) break end
        end
        Fade(1, 0, 0.3)
        SlideDone = true
        for _, D in ipairs(Drawings) do pcall(function() D:Remove() end) end
    end
    for _, D in ipairs(Drawings) do
        D.Visible = FadeVisible[D]
    end
    Fade(0, 1, 0.35)
    return Loader
end
end
-- XoneScriptK / Mono Flow 1.0
-- Gradients tint a white host. At white, lighten-only ramps are invisible, so
-- use a dark shoulder and a white peak. Both ends match across the wrap.
local function accentRamp(c,still)
    if still then
        return NewColorSequence({NewColorSequenceKeypoint(0,c),NewColorSequenceKeypoint(1,c)})
    end
    local base=c:Lerp(Color3.new(0,0,0),0.61)
    local mid=c:Lerp(base,0.45)
    local peak=LightenAccent(c)
    return NewColorSequence({
        NewColorSequenceKeypoint(0,base), NewColorSequenceKeypoint(0.25,base),
        NewColorSequenceKeypoint(0.41,mid), NewColorSequenceKeypoint(0.5,peak),
        NewColorSequenceKeypoint(0.59,mid), NewColorSequenceKeypoint(0.75,base),
        NewColorSequenceKeypoint(1,base)
    })
end
local phase,elapsed=0.20,0
local function flowOffset() return Vector2.new(phase*1.5-0.75,0) end
function Library:RegisterAccentGradient(g)
    if table.find(self.AccentGradients,g) then return g end
    table.insert(self.AccentGradients,g)
    g.Color=accentRamp(self.Accent,self._ReduceAnimations)
    g.Offset=flowOffset()
    return g
end
function Library:_FlowLine(host)
    host.BackgroundColor3=Color3.new(1,1,1)
    return self:RegisterAccentGradient(self:CreateInstance('UIGradient',{Name='AccentFlow',Parent=host,Rotation=0}))
end
function Library:_RefreshFlow()
    local colors=accentRamp(self.Accent,self._ReduceAnimations)
    for _,g in ipairs(self.AccentGradients) do
        if g.Parent then
            g.Color=colors
            local v=flowOffset()
            g.Offset=((g.Name=='PageSweep' or g.Name=='TabSweep') and g.Rotation==90) and Vector2.new(0,v.X) or v
        end
    end
end
-- Each animated object has one owner. Cancel first, then install a fresh
-- completion guard: late callbacks cannot hide a newly reopened window.
local running={}
function Library:_StopMotion(obj,finish)
    local entry=running[obj]
    if not entry then return end
    running[obj]=nil
    entry.link:Disconnect()
    entry.tw:Cancel()
    if finish and obj.Parent then
        for k,v in pairs(entry.goal) do obj[k]=v end
        if entry.done then entry.done() end
    end
end
function Library:_Motion(obj,duration,goal,done)
    self:_StopMotion(obj,false)
    if self.Unloaded or not obj.Parent then return end
    if self._ReduceAnimations or duration<=0 then
        for k,v in pairs(goal) do obj[k]=v end
        if done then done() end
        return
    end
    local tw=self:Tween(obj,TweenInfo.new(duration,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),goal)
    local e={tw=tw,goal=goal,done=done}
    running[obj]=e
    e.link=tw.Completed:Connect(function(state)
        if running[obj]~=e then return end
        running[obj]=nil
        e.link:Disconnect()
        if not self.Unloaded and state==Enum.PlaybackState.Completed and obj.Parent and done then done() end
    end)
    tw:Play()
end
local following={}
function Library:_FollowFill(fill,ratio,instant)
    if instant or self._ReduceAnimations or self.Unloaded then
        following[fill]=nil
        fill.Size=UDim2.new(ratio,-2*ratio,1,-2)
    else
        following[fill]=ratio
    end
end
function Library:_FinishMotion(finish,root)
    local targets={}
    for obj in pairs(running) do
        if not root or obj:IsDescendantOf(root) then table.insert(targets,obj) end
    end
    for _,obj in ipairs(targets) do self:_StopMotion(obj,finish) end
    for fill,value in pairs(following) do
        if not root or fill:IsDescendantOf(root) then
            following[fill]=nil
            if finish and fill.Parent then fill.Size=UDim2.new(value,-2*value,1,-2) end
        end
    end
end
-- One time-based driver for the entire library, including sliders in motion.
local function stepMotion(dt)
    if Library.Unloaded or Library._ReduceAnimations then return end
    local rate=math.clamp(tonumber(Library.AnimationSpeed) or 1,0.05,4)
    for fill,target in pairs(following) do
        if not fill.Parent then following[fill]=nil
        else
            local current=fill.Size.X.Scale
            local value=current+(target-current)*(1-math.exp(-dt*rate*21))
            if math.abs(value-target)<0.001 or not Library:IsEffectivelyVisible(fill) then
                value=target; following[fill]=nil
            end
            fill.Size=UDim2.new(value,-2*value,1,-2)
        end
    end
    elapsed+=dt
    if elapsed < (IsMobilePlatform and 1/30 or 1/60)-0.0001 then return end
    phase=(phase+elapsed*rate/3.75)%1
    elapsed=0
    local offset=flowOffset()
    local down=Vector2.new(0,offset.X)
    local gradients=Library.AccentGradients
    for i=#gradients,1,-1 do
        local g=gradients[i]
        local holder=g.Parent
        if not holder then table.remove(gradients,i)
        elseif holder.BackgroundTransparency<1 and Library:IsEffectivelyVisible(holder) then
            g.Offset=((g.Name=='PageSweep' or g.Name=='TabSweep') and g.Rotation==90) and down or offset
        end
    end
end
Library.Keybinds         = {};
Library.KeybindListeners = {};
Library.ShowToggleFrameInKeybinds = true;
local function RegisterGradLerp(Entry)
    table.insert(Library._GradLerps, Entry)
end
function Library:RegisterKeybind(Entry)
	if typeof(Entry) ~= "table" then return end;
	table.insert(self.Keybinds, Entry);
	self:NotifyKeybind();
	return Entry;
end;
function Library:UnregisterKeybind(Entry)
	local Index = table.find(self.Keybinds, Entry);
	if not Index then return end;
	table.remove(self.Keybinds, Index);
	self:NotifyKeybind();
end;
function Library:NotifyKeybind()
	for _, Fn in self.KeybindListeners do pcall(Fn) end;
end;
function Library:OnKeybindChange(Fn)
	if typeof(Fn) ~= "function" then return end;
	table.insert(self.KeybindListeners, Fn);
	Fn();
	return function()
		local Index = table.find(self.KeybindListeners, Fn);
		if Index then table.remove(self.KeybindListeners, Index) end;
	end;
end;
local gradientConnection=RunService.Heartbeat:Connect(stepMotion)
table.insert(Library.Connections,gradientConnection)
function Library:OnAccent(Fn)
	if typeof(Fn) ~= "function" then return end;
	table.insert(self.AccentCallbacks, Fn);
	Fn(self.Accent);
end;
function Library:SetAccent(C)
	if typeof(C) ~= "Color3" then return end;
	self.Accent = C;
	for _, P in self.AccentParts do
		if P.Inst and P.Inst.Parent then
			P.Inst[P.Prop] = C;
		end;
	end;
    self:_RefreshFlow()
	for _, Fn in self.AccentCallbacks do
		Fn(C);
	end;
end;
if type(makefolder)=='function' then
    pcall(makefolder,Library.Directory)
    for _,dir in ipairs(Library.Folders) do pcall(makefolder,Library.Directory..dir) end
end
function Library:Log(text)
    if self.Debug and type(appendfile)=='function' then
        pcall(appendfile,self.LogFile,'['..os.date('%H:%M:%S')..'] '..tostring(text)..'\n')
    end
end
Library.KeyNames = {
	[Enum.UserInputType.MouseButton1] = "MB1";
	[Enum.UserInputType.MouseButton2] = "MB2";
	[Enum.UserInputType.MouseButton3] = "MB3";
    [Enum.KeyCode.LeftShift] = 'LShift'; [Enum.KeyCode.RightShift] = 'RShift';
    [Enum.KeyCode.LeftControl] = 'LCtrl'; [Enum.KeyCode.RightControl] = 'RCtrl';
    [Enum.KeyCode.LeftAlt] = 'LAlt'; [Enum.KeyCode.RightAlt] = 'RAlt';
	[Enum.KeyCode.CapsLock] = "CAPS";
	[Enum.KeyCode.Insert] = "INS";
	[Enum.KeyCode.Backspace] = "BS";
	[Enum.KeyCode.Return] = "Ent";
	[Enum.KeyCode.Escape] = "ESC";
	[Enum.KeyCode.Space] = "SPC";
	[Enum.KeyCode.Zero] = "0";
	[Enum.KeyCode.One] = "1";
	[Enum.KeyCode.Two] = "2";
	[Enum.KeyCode.Three] = "3";
	[Enum.KeyCode.Four] = "4";
	[Enum.KeyCode.Five] = "5";
	[Enum.KeyCode.Six] = "6";
	[Enum.KeyCode.Seven] = "7";
	[Enum.KeyCode.Eight] = "8";
	[Enum.KeyCode.Nine] = "9";
	[Enum.KeyCode.KeypadZero] = "Num0";
	[Enum.KeyCode.KeypadOne] = "Num1";
	[Enum.KeyCode.KeypadTwo] = "Num2";
	[Enum.KeyCode.KeypadThree] = "Num3";
	[Enum.KeyCode.KeypadFour] = "Num4";
	[Enum.KeyCode.KeypadFive] = "Num5";
	[Enum.KeyCode.KeypadSix] = "Num6";
	[Enum.KeyCode.KeypadSeven] = "Num7";
	[Enum.KeyCode.KeypadEight] = "Num8";
	[Enum.KeyCode.KeypadNine] = "Num9";
	[Enum.KeyCode.Minus] = "-";
	[Enum.KeyCode.Equals] = "=";
	[Enum.KeyCode.Tilde] = "~";
	[Enum.KeyCode.LeftBracket] = "[";
	[Enum.KeyCode.RightBracket] = "]";
	[Enum.KeyCode.LeftParenthesis] = "(";
	[Enum.KeyCode.RightParenthesis] = ")";
    [Enum.KeyCode.Semicolon] = ';';
	[Enum.KeyCode.Quote] = "'";
	[Enum.KeyCode.BackSlash] = "\\";
	[Enum.KeyCode.Comma] = ",";
	[Enum.KeyCode.Period] = ".";
	[Enum.KeyCode.Slash] = "/";
	[Enum.KeyCode.Asterisk] = "*";
	[Enum.KeyCode.Plus] = "+";
	[Enum.KeyCode.Backquote] = "`";
};
local previous = getgenv().Library
if type(previous)=='table' and previous.Directory=='XoneScriptK' and type(previous.Unload)=='function' then previous:Unload() end
getgenv().Library=Library
function Library:Connection(Signal, Callback)
	local Conn = Signal:Connect(Callback);
	table.insert(self.Connections, Conn);
	return Conn;
end;
-- XoneScriptK | Classic type, square chrome and original mobile buttons (1)
local ProggyCleanFont
function Library:CreateInstance(ClassName, Properties)
	local Inst = Instance.new(ClassName);
	local props=Properties or {}
    for K,V in props do if K~='Parent' then Inst[K]=V end end
    if Inst:IsA('TextLabel') or Inst:IsA('TextBox') or Inst:IsA('TextButton') then
        if not props.Font and not props.FontFace then
            if ProggyCleanFont then Inst.FontFace=ProggyCleanFont else Inst.Font=Enum.Font.Code end
        end
    end
    if props.Parent then Inst.Parent=props.Parent end
	return Inst;
end;
function Library:Tween(Inst, Info, Props)
    if self._ReduceAnimations and Info.RepeatCount==0 then
        return TweenService:Create(Inst,TweenInfo.new(0),Props)
    end
    local Speed = self.AnimationSpeed or 1;
	if Speed < 0.05 then Speed = 0.05 end;
	local Scale = 1 / Speed;
	local Style = self.EasingStyle      or Info.EasingStyle;
	local Dir   = self.EasingDirection  or Info.EasingDirection;
	if Scale == 1 and Style == Info.EasingStyle and Dir == Info.EasingDirection then
		return TweenService:Create(Inst, Info, Props);
	end;
	local Scaled = TweenInfo.new(Info.Time * Scale, Style, Dir, Info.RepeatCount, Info.Reverses, Info.DelayTime);
	return TweenService:Create(Inst, Scaled, Props);
end;
function Library:_FadeGroup(Map, Mode, Duration, Style, Dir, OnComplete)
	local Speed = self.AnimationSpeed or 1;
	if Speed < 0.05 then Speed = 0.05 end;
	Duration = (tonumber(Duration) or 0.2) / Speed;
	Style = self.EasingStyle     or Style or Enum.EasingStyle.Quint;
	Dir   = self.EasingDirection or Dir   or Enum.EasingDirection.Out;
	local Entries = {};
	for Inst, PMap in Map do
		if Inst and Inst.Parent then
			for P, Orig in PMap do
				if Orig < 1 then
					local To = (Mode == "out") and 1 or Orig;
					local Ok, From = pcall(function() return Inst[P] end);
					if Ok and type(From) == "number" and math.abs(From - To) > 0.001 then
						table.insert(Entries, { Inst = Inst, P = P, From = From, To = To });
					end;
				end;
			end;
		end;
	end;
	if #Entries == 0 then
		if OnComplete then OnComplete() end;
		return nil;
	end;
	local Start = os.clock();
	local Conn;
	Conn = RunService.RenderStepped:Connect(function()
		local T = math.min((os.clock() - Start) / Duration, 1);
		local A = TweenService:GetValue(T, Style, Dir);
		for _, E in Entries do
			pcall(function()
				if E.Inst.Parent then E.Inst[E.P] = E.From + (E.To - E.From) * A end;
			end);
		end;
		if T >= 1 then
			Conn:Disconnect();
			if OnComplete then OnComplete() end;
		end;
	end);
	return Conn;
end;
function Library:_RefreshFadeMap(Old, New)
	if Old then
		for Inst, PMap in New do
			if Old[Inst] then New[Inst] = Old[Inst] end;
		end;
	end;
	return New;
end;
function Library:_SnapFadeGroup(Map, Mode)
	for Inst, PMap in (Map or {}) do
		if Inst and Inst.Parent then
			for P, Orig in PMap do
				pcall(function() Inst[P] = (Mode == "out") and 1 or Orig end);
			end;
		end;
	end;
end;
Library._ActiveDraggers = {};
function Library:_RegisterDragger(Handler)
	if typeof(Handler) ~= "function" then return end;
	local Self = self;
	if not Self._DispatcherConn then
		Self._DispatcherConn = UserInputService.InputChanged:Connect(function(Input)
			local Ut = Input.UserInputType;
			if Ut ~= Enum.UserInputType.MouseMovement and Ut ~= Enum.UserInputType.Touch then
				return;
			end;
			local List = Self._ActiveDraggers;
			for I = 1, #List do
				List[I](Input);
			end;
		end);
		table.insert(Self.Connections, Self._DispatcherConn);
	end;
	table.insert(Self._ActiveDraggers, Handler);
	return Handler;
end;
function Library:_UnregisterDragger(Handler)
	if not Handler then return end;
	local List = self._ActiveDraggers;
	if not List then return end;
	for I = #List, 1, -1 do
		if List[I] == Handler then
			List[I] = List[#List];
			List[#List] = nil;
			return;
		end;
	end;
end;
function Library:IsEffectivelyVisible(Inst)
	local Cur = Inst;
	while Cur do
		if Cur:IsA("ScreenGui") then return Cur.Enabled end;
		if Cur:IsA("GuiObject") and not Cur.Visible then return false end;
		Cur = Cur.Parent;
	end;
	return false;
end;
function Library:Debounce(Delay, Fn)
	local Token = 0;
	return function(...)
		Token = Token + 1;
		local Mine = Token;
		local Args = { ... };
		task.delay(Delay, function()
			if Mine == Token then Fn(table.unpack(Args)) end;
		end);
	end;
end;
function Library:RegisterFont(Name, Url, Weight, Style)
	local Folder = self.Directory .. "/Fonts";
	local TtfPath = Folder .. "/" .. Name .. ".ttf";
	local DescPath = Folder .. "/" .. Name .. ".font";
    local function valid(data)
        if type(data)~='string' or #data<12 then return false end
        local tag=data:sub(1,4)
        return tag==string.char(0,1,0,0) or tag=='OTTO' or tag=='true' or tag=='ttcf'
    end
    local cached=isfile(TtfPath)
    if cached and Name=='ProggyClean' and type(readfile)=='function' then
        local ok,data=pcall(readfile,TtfPath)
        cached=ok and valid(data)
    end
    if not cached then
        local ok,data=pcall(function() return game:HttpGet(Url) end)
        if Name=='ProggyClean' and not (ok and valid(data)) then
            data=game:HttpGet('https://raw.githubusercontent.com/networph-private874612748471/curly-octo-memory/refs/heads/main/fs-tahoma-8px.ttf')
            assert(valid(data),'Font download failed')
        elseif not ok then error(data) end
        writefile(TtfPath,data)
    end
	writefile(DescPath, HttpService:JSONEncode({
		name = Name;
		faces = {
			{ name = "Regular", weight = Weight or 400, style = Style or "normal", assetId = getcustomasset(TtfPath) };
		};
	}));
	self:Log("Registered font " .. Name);
	return getcustomasset(DescPath);
end;
Library._CpSwatches = Library._CpSwatches or {};
function Library:_RegisterCpSwatch(Swatch)
	table.insert(self._CpSwatches, Swatch);
	Swatch.Destroying:Connect(function()
		local n = table.find(self._CpSwatches, Swatch);
		if n then table.remove(self._CpSwatches, n) end;
	end);
end;
local function CpHit(frame, x, y)
	local p, s = frame.AbsolutePosition, frame.AbsoluteSize;
	return x >= p.X and y >= p.Y and x <= p.X + s.X and y <= p.Y + s.Y;
end;
function Library:_InsideAnyCpSwatch(x, y)
	for _, s in ipairs(self._CpSwatches) do
		if s.Parent and CpHit(s, x, y) and self:IsEffectivelyVisible(s) then return true end;
	end;
	return false;
end;
function Library:_EnhanceColorPickerPopup(holder, bar, close)
	local side = (IsMobilePlatform or UserInputService.TouchEnabled) and 32 or 22;
	bar.Size = UDim2.new(1, -side, 0, side);
	bar.ZIndex = 65;
	local btn = self:CreateInstance("TextButton", {
		Name = "Close"; Parent = holder; AnchorPoint = Vector2.new(1, 0);
		Position = UDim2.new(1, -5, 0, 8); Size = UDim2.fromOffset(side, side);
		BackgroundTransparency = 1; BorderSizePixel = 0; Text = "×";
		TextSize = 20; TextColor3 = Color3.fromHex("B5B5B5"); ZIndex = 80;
	});
	btn.Activated:Connect(close);
	btn.MouseEnter:Connect(function() btn.TextColor3 = Color3.fromHex("FFFFFF") end);
	btn.MouseLeave:Connect(function() btn.TextColor3 = Color3.fromHex("B5B5B5") end);
end;
-- InputObject.Position and AbsolutePosition both use CoreUISafeInsets coordinates.
function Library:_Point(input)
    local p = input and input.Position
    if p then return p.X,p.Y end
    p = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
    return p.X,p.Y
end
function Library:_DismissPopup()
    local entry = self._ShownPopup
    self._ShownPopup = nil
    if entry then entry.close() end
end
function Library:_OwnPopup(owner, close)
    if self._ShownPopup and self._ShownPopup.owner ~= owner then self:_DismissPopup() end
    self._ShownPopup = {owner=owner, close=close}
end
function Library:_DropPopup(owner)
    if self._ShownPopup and self._ShownPopup.owner == owner then self._ShownPopup = nil end
end
function Library:_GetUIScaleOf(inst)
    local s = 1
    while inst do
        if inst:IsA('GuiObject') then
            local n = inst:FindFirstChildOfClass('UIScale')
            if n then s *= n.Scale end
        end
        inst = inst.Parent
    end
    return s>0 and s or 1
end
function Library:_View(parent)
    local camera = Workspace.CurrentCamera
    local vp = camera and camera.ViewportSize or Vector2.new(800,600)
    if parent then
        local size = parent.AbsoluteSize
        if size.X>1 and size.Y>1 then return size end
    end
    return Vector2.new(math.max(1,vp.X),math.max(1,vp.Y))
end
function Library:ClampPopupXY(popup,x,y)
    local parent = popup.Parent
    local vp = self:_View(parent)
    local origin = parent.AbsolutePosition
    local scale = self:_GetUIScaleOf(parent)
    local size, spec, ap = popup.AbsoluteSize,popup.Size,popup.AnchorPoint
    local w = size.X>0 and size.X or spec.X.Scale*vp.X+spec.X.Offset*self:_GetUIScaleOf(popup)
    local h = size.Y>0 and size.Y or spec.Y.Scale*vp.Y+spec.Y.Offset*self:_GetUIScaleOf(popup)
    -- x and y are the desired upper left, not the pivot.
    return (math.clamp(x-origin.X,5,math.max(5,vp.X-w-5))+ap.X*w)/scale,
           (math.clamp(y-origin.Y,5,math.max(5,vp.Y-h-5))+ap.Y*h)/scale
end
function Library:_BoundPosition(frame, pos, measured)
    local p = frame.Parent
    if not p then return pos end
    local vp, size, a, s = self:_View(p), measured or frame.AbsoluteSize, frame.AnchorPoint, self:_GetUIScaleOf(p)
    local function axis(d, length, width, anchor)
        local base = d.Scale*length
        local min = 3+width*anchor
        local max = math.max(min,length-3-width*(1-anchor))
        return (math.clamp(base+d.Offset*s,min,max)-base)/s
    end
    return UDim2.new(pos.X.Scale,axis(pos.X,vp.X,size.X,a.X),pos.Y.Scale,axis(pos.Y,vp.Y,size.Y,a.Y))
end
function Library:Draggable(target, handle, ignoreLock)
    handle = handle or target
    local owner, origin, start, moved
    local function stop()
        if not owner then return end
        owner = nil
        if Library._Moving == target then Library._Moving = nil; Library.IsDragging = false end
    end
    self:Connection(handle.InputBegan, function(i)
        if owner or Library._Moving or target:GetAttribute('DraggingDisabled') then return end
        if not ignoreLock and (Library.CantDragForced or Library.CanDrag == false) then return end
        if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        owner,origin,start,moved = i,i.Position,target.Position,false
        Library._Moving = target
    end)
    self:Connection(UserInputService.InputChanged, function(i)
        if not owner then return end
        if owner.UserInputType == Enum.UserInputType.Touch then
            if i ~= owner then return end
        elseif i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        if not target.Parent or target:GetAttribute('DraggingDisabled') or not Library:IsEffectivelyVisible(target) or
            (not ignoreLock and (Library.CantDragForced or Library.CanDrag == false)) then stop(); return end
        local d = i.Position - origin
        if not moved and d.X*d.X+d.Y*d.Y < 16 then return end
        moved, Library.IsDragging = true,true
        local s = Library:_GetUIScaleOf(target.Parent)
        target.Position = Library:_BoundPosition(target,start+UDim2.fromOffset(d.X/s,d.Y/s))
    end)
    self:Connection(UserInputService.InputEnded, function(i)
        if owner and (owner==i or (owner.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==owner.UserInputType)) then stop() end
    end)
    if UserInputService.WindowFocusReleased then self:Connection(UserInputService.WindowFocusReleased,stop) end
    if target.Destroying then self:Connection(target.Destroying,stop) end
end

function Library:BindLongPress(Button, Callback, HoldTime)
	local owner, move, up, lost, destroy, down, scroll, token;
	Button:SetAttribute("CoincideLP", true);
	local function stop()
		owner, token = nil, nil;
		if move then move:Disconnect(); move = nil end;
		if up then up:Disconnect(); up = nil end;
		if lost then lost:Disconnect(); lost = nil end;
		if scroll then scroll:Disconnect(); scroll = nil end;
	end;
	local function disconnect()
		stop(); down:Disconnect(); destroy:Disconnect();
		Button:SetAttribute("CoincideLP", nil);
		Button:SetAttribute("CoincideLPFired", nil);
	end;
	destroy = Button.Destroying:Connect(disconnect);
	down = self:Connection(Button.InputBegan, function(i)
		if owner then return end;
		if i.UserInputType == Enum.UserInputType.MouseButton1 then Button:SetAttribute("CoincideLPFired", nil) end;
		if i.UserInputType ~= Enum.UserInputType.Touch then return end;
		Button:SetAttribute("CoincideLPFired", nil);
		owner, token = i, {};
		local mine, start = token, Button.AbsolutePosition;
		local x, y = self:_Point(i);
		local function moved()
			local a, b = self:_Point(i);
			local p = Button.AbsolutePosition;
			return (a-x)^2 + (b-y)^2 > 100 or (p.X-start.X)^2 + (p.Y-start.Y)^2 > 100;
		end;
		local scroller = Button:FindFirstAncestorOfClass("ScrollingFrame");
		if scroller then scroll = scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(stop) end;
		move = UserInputService.InputChanged:Connect(function(j)
			if i == j and (moved() or j.UserInputState == Enum.UserInputState.Cancel) then stop() end;
		end);
		up = UserInputService.InputEnded:Connect(function(j) if i == j then stop() end end);
		if UserInputService.WindowFocusReleased then lost = UserInputService.WindowFocusReleased:Connect(stop) end;
		task.delay(math.max(0, tonumber(HoldTime) or 0.5), function()
			if token ~= mine then return end;
			local valid = not self.Unloaded and Button.Parent and self:IsEffectivelyVisible(Button)
				and i.UserInputState ~= Enum.UserInputState.Cancel and i.UserInputState ~= Enum.UserInputState.End and not moved();
			stop();
			if not valid then return end;
			Button:SetAttribute("CoincideLPFired", true);
			Callback();
		end);
	end);
	return { Disconnect = disconnect };
end;

local CurrentContextMenu = nil;
local function CloseContextMenus(Until)
	local Closed = {};
	while CurrentContextMenu and CurrentContextMenu ~= Until and not Closed[CurrentContextMenu] do
		local Menu = CurrentContextMenu;
		Closed[Menu] = true;
		Menu:Close();
	end;
end;
local function GetContextMenuRoot()
	if Library._ContextMenuRoot and Library._ContextMenuRoot.Parent then return Library._ContextMenuRoot end;
	Library._ContextMenuRoot = Library:CreateInstance("ScreenGui", {
		Name = "XoneScriptKContextMenus"; Parent = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true; ResetOnSpawn = false; DisplayOrder = 10000;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	return Library._ContextMenuRoot;
end;
local function IsInsideContextArea(Inst, Position)
	if not Inst or not Inst.Parent then return false end;
	local P, S = Inst.AbsolutePosition, Inst.AbsoluteSize;
	return Position.X >= P.X and Position.X <= P.X + S.X and Position.Y >= P.Y and Position.Y <= P.Y + S.Y;
end;
function Library:AddContextMenu(Holder, Size, Offset, List, ActiveCallback)
	assert(typeof(Holder) == "Instance" and Holder:IsA("GuiObject"), "Holder must be a GuiObject.");
	local Root = GetContextMenuRoot();
	local Menu = Library:CreateInstance("CanvasGroup", {
		Name = "ContextMenu"; Parent = Root; Size = UDim2.fromOffset(180, 0);
		BackgroundColor3 = Color3.fromHex("151515"); BorderSizePixel = 0;
		Visible = false; GroupTransparency = 1; ClipsDescendants = true; ZIndex = 1000;
	});
	Library:CreateInstance("UIStroke", { Parent = Menu; Color = Color3.fromHex("464646"); Thickness = 1; });
	local Content = Library:CreateInstance("ScrollingFrame", {
		Name = "Entries"; Parent = Menu; Size = UDim2.fromScale(1, 1); BorderSizePixel = 0;
		BackgroundTransparency = 1; Active = true; ScrollingDirection = Enum.ScrollingDirection.Y;
		ScrollBarThickness = 4; CanvasSize = UDim2.fromOffset(0, 0);
	});
	Menu.Active = true;
	local Padding = Library:CreateInstance("UIPadding", {
		Parent = Content; PaddingBottom = UDim.new(0, 6); PaddingLeft = UDim.new(0, 6);
		PaddingRight = UDim.new(0, 6); PaddingTop = UDim.new(0, 6);
	});
	local Layout = Library:CreateInstance("UIListLayout", {
		Parent = Content; FillDirection = Enum.FillDirection.Vertical;
		SortOrder = Enum.SortOrder.LayoutOrder; Padding = UDim.new(0, 4);
	});
	local Table = {
		Holder = Holder; Menu = Menu; List = Layout; Size = Size or UDim2.fromOffset(180, 0);
		AutoSizeY = List == 1 or List == nil; Active = false; ActiveCallback = ActiveCallback;
		Connections = {}; Destroyed = false; ParentMenu = nil; _AnimationToken = 0;
	};
	local function Track(Signal, Fn)
		local Conn = Library:Connection(Signal, Fn);
		table.insert(Table.Connections, Conn);
		return Conn;
	end;
	local function ResolveSize()
		local value = typeof(Table.Size) == "function" and Table.Size() or Table.Size;
		if typeof(value) ~= "UDim2" then value = UDim2.fromOffset(180, 0) end;
		local vp, scale = Library:_View(Root), Library:_GetUIScaleOf(Menu);
		local w = value.X.Scale * vp.X / scale + value.X.Offset;
		local h = value.Y.Scale * vp.Y / scale + value.Y.Offset;
		local natural = math.ceil(Layout.AbsoluteContentSize.Y / scale) + 12;
		if Table.AutoSizeY or h <= 0 then h = natural end;
		Content.CanvasSize = UDim2.fromOffset(0, natural);
		return UDim2.fromOffset(math.min(math.max(w, 12), math.max(1, (vp.X-12)/scale)),
			math.min(math.max(h, 12), math.max(1, (vp.Y-12)/scale)));
	end;
	local function ResolveOffset()
		local Value = typeof(Offset) == "function" and Offset() or Offset;
		if typeof(Value) == "Vector2" then return Value.X, Value.Y end;
		if typeof(Value) == "table" then return tonumber(Value[1]) or 0, tonumber(Value[2]) or 0 end;
		return 0, Holder.AbsoluteSize.Y + 4;
	end;
	local function UpdatePosition()
		if not Holder.Parent then Table:Close(); return end;
		local OX, OY = ResolveOffset();
		local X = Holder.AbsolutePosition.X + OX;
		local Y = Holder.AbsolutePosition.Y + OY;
		local vp, origin = Library:_View(Root), Root.AbsolutePosition;
		local h = Menu.Size.Y.Offset * Library:_GetUIScaleOf(Menu);
		if OY >= Holder.AbsoluteSize.Y and Y + h > origin.Y + vp.Y - 5 and Holder.AbsolutePosition.Y - h >= origin.Y + 9 then
			Y = Holder.AbsolutePosition.Y - h - 4;
		end;
		X, Y = Library:ClampPopupXY(Menu, X, Y);
		Table._Position = UDim2.fromOffset(math.floor(X), math.floor(Y));
		Menu.Position = Table._Position;
	end;
	function Table:Open()
		if Library.Unloaded or self.Destroyed or not Holder.Parent then return end;
		if self.Active then Menu.Size = ResolveSize(); UpdatePosition(); return end;
		local NestedParent = nil;
		local Check = CurrentContextMenu;
		while Check do
			if Holder:IsDescendantOf(Check.Menu) then NestedParent = Check; break end;
			Check = Check.ParentMenu;
		end;
		CloseContextMenus(NestedParent);
		if not NestedParent then
			Library:_OwnPopup(self, function() self:Close() end);
		end;
		Content.CanvasPosition = Vector2.new(0, 0);
		self.ParentMenu = NestedParent; CurrentContextMenu = self; self.Active = true;
		Menu.ZIndex = NestedParent and NestedParent.Menu.ZIndex + 1 or 1000;
		Menu.Parent = Root;
		local TargetSize = ResolveSize(); Menu.Size = TargetSize; UpdatePosition();
		self._AnimationToken += 1;
		local Mine = self._AnimationToken;
		if typeof(self.ActiveCallback) == "function" then pcall(self.ActiveCallback, true) end;
		if Library._ReduceAnimations then
			Menu.Position = self._Position; Menu.GroupTransparency = 0; Menu.Visible = true; return;
		end;
		local StartHeight = Menu.Visible and Menu.Size.Y.Offset or 0;
		Menu.Size = UDim2.new(TargetSize.X.Scale, TargetSize.X.Offset, 0, StartHeight);
		Menu.Position = self._Position + UDim2.fromOffset(0, 6);
		Menu.Visible = true;
		Library:Tween(Menu, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			GroupTransparency = 0; Position = self._Position; Size = TargetSize;
		}):Play();
	end;
	function Table:Close()
		if not self.Active then return end;
		CloseContextMenus(self);
		self.Active = false;
		Library:_DropPopup(self);
		if CurrentContextMenu == self then CurrentContextMenu = self.ParentMenu end;
		self.ParentMenu = nil;
		if typeof(self.ActiveCallback) == "function" then pcall(self.ActiveCallback, false) end;
		self._AnimationToken += 1;
		local Mine = self._AnimationToken;
		if Library._ReduceAnimations then Menu.Visible = false; Menu.GroupTransparency = 1; return end;
		local CurrentSize = Menu.Size;
		Library:Tween(Menu, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			GroupTransparency = 1; Position = self._Position + UDim2.fromOffset(0, 6);
			Size = UDim2.new(CurrentSize.X.Scale, CurrentSize.X.Offset, 0, 0);
		}):Play();
		task.delay(0.15, function()
			if self._AnimationToken == Mine and not self.Active then Menu.Visible = false end;
		end);
	end;
	function Table:Toggle() if self.Active then self:Close() else self:Open() end end;
	function Table:SetSize(NewSize)
		self.Size = NewSize; if self.Active then Menu.Size = ResolveSize(); UpdatePosition() end;
	end;
	function Table:AddButton(A, B)
		local Text, Fn, KeepOpen, Disabled;
		if typeof(A) == "table" then
			Text = A.Text or A.Name or "Button"; Fn = A.Func or A.Callback; KeepOpen = A.KeepOpen; Disabled = A.Disabled;
		else
			Text = tostring(A); Fn = B;
		end;
		local Button = Library:CreateInstance("TextButton", {
			Parent = Content; Size = UDim2.new(1, 0, 0, (IsMobilePlatform or UserInputService.TouchEnabled) and 36 or 26); BackgroundColor3 = Color3.fromHex("1C1C1C");
			BorderSizePixel = 0; Text = tostring(Text); TextColor3 = Disabled and Color3.fromHex("707070") or Color3.fromHex("FFFFFF");
			TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left; Font = Enum.Font.Code; AutoButtonColor = false;
		});
		Library:CreateInstance("UIPadding", { Parent = Button; PaddingLeft = UDim.new(0, 8); PaddingRight = UDim.new(0, 8); });
		Track(Button.MouseEnter, function() if not Disabled then Button.BackgroundColor3 = Color3.fromHex("292929") end end);
		Track(Button.MouseLeave, function() Button.BackgroundColor3 = Color3.fromHex("1C1C1C") end);
		Track(Button.Activated, function(i)
			if Disabled or not self.Active or Button:GetAttribute("CoincideLPFired") then return end;
			if typeof(Fn) == "function" then task.spawn(Fn) end;
			if not KeepOpen and self.Active and CurrentContextMenu == self then CloseContextMenus(nil) end;
		end);
		if self.Active then Menu.Size = ResolveSize(); UpdatePosition() end;
		return Button;
	end;
	function Table:AddLabel(Text)
		local Label = Library:CreateInstance("TextLabel", {
			Parent = Content; Size = UDim2.new(1, 0, 0, 20); BackgroundTransparency = 1;
			Text = tostring(Text); TextColor3 = Color3.fromHex("B5B5B5"); TextSize = 12;
			TextXAlignment = Enum.TextXAlignment.Left; Font = Enum.Font.Code;
		});
		if self.Active then Menu.Size = ResolveSize(); UpdatePosition() end;
		return Label;
	end;
	function Table:AddDivider()
		local Divider = Library:CreateInstance("Frame", { Parent = Content; Size = UDim2.new(1, 0, 0, 5); BackgroundTransparency = 1; });
		Library:CreateInstance("Frame", {
			Parent = Divider; AnchorPoint = Vector2.new(0, 0.5); Position = UDim2.fromScale(0, 0.5);
			Size = UDim2.new(1, 0, 0, 1); BackgroundColor3 = Color3.fromHex("464646"); BorderSizePixel = 0;
		});
		if self.Active then Menu.Size = ResolveSize(); UpdatePosition() end;
		return Divider;
	end;
	function Table:Clear()
		for _, Child in ipairs(Content:GetChildren()) do if Child:IsA("GuiObject") then Child:Destroy() end end;
		if self.Active then Menu.Size = ResolveSize(); UpdatePosition() end;
	end;
	function Table:Bind(HoldTime)
		if self.Destroyed or self.Bound then return self end;
		self.Bound = true;
		Track(Holder.InputBegan, function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton2 then self:Toggle() end;
		end);
		table.insert(self.Connections, Library:BindLongPress(Holder, function() self:Toggle() end, HoldTime or 0.5));
		return self;
	end;
	function Table:Destroy()
		if self.Destroyed then return end;
		if self.Active then self:Close() end;
		self.Destroyed = true; self._AnimationToken += 1;
		for _, Conn in ipairs(self.Connections) do Conn:Disconnect() end;
		local Index = table.find(Library.ContextMenus, self);
		if Index then table.remove(Library.ContextMenus, Index) end;
		Menu:Destroy();
	end;
	Track(Holder:GetPropertyChangedSignal("AbsolutePosition"), function() if Table.Active then UpdatePosition() end end);
	Track(Holder:GetPropertyChangedSignal("AbsoluteSize"), function() if Table.Active then UpdatePosition() end end);
	Track(Holder.Destroying, function() Table:Destroy() end);
	local function reflow()
		if not Table.Active then return end;
		if not Library:IsEffectivelyVisible(Holder) then Table:Close(); return end;
		Menu.Size = ResolveSize(); UpdatePosition();
	end;
	Track(Layout:GetPropertyChangedSignal("AbsoluteContentSize"), reflow);
	Track(Root:GetPropertyChangedSignal("AbsoluteSize"), reflow);
	Track(Holder:GetPropertyChangedSignal("Visible"), reflow);
	Track(Holder.AncestryChanged, function() if not Holder.Parent and Table.Active then Table:Close() end end);
	Library.ContextMenus = Library.ContextMenus or {}; table.insert(Library.ContextMenus, Table);
	if not Library._ContextMenuInputBound then
		Library._ContextMenuInputBound = true;
		Library:Connection(UserInputService.InputBegan, function(Input)
			if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.MouseButton2 and Input.UserInputType ~= Enum.UserInputType.Touch then return end;
			if not CurrentContextMenu then return end;
			local point = Vector2.new(Library:_Point(Input));
			local Check = CurrentContextMenu;
			while Check do
				if IsInsideContextArea(Check.Menu, point) or IsInsideContextArea(Check.Holder, point) then
					CloseContextMenus(Check); return;
				end;
				Check = Check.ParentMenu;
			end;
			CloseContextMenus(nil);
		end);
	end;
	return Table;
end;
function Library:_MakeSatelliteBindable(Obj)
	Library._SatelliteWindows = Library._SatelliteWindows or {};
	table.insert(Library._SatelliteWindows, Obj);
	Obj._BoundWindow  = nil;
	Obj._BoundTab     = nil;
	Obj._SyncedWindow = nil;
	local function MatchesBoundTab(W, Needle)
		local Tabs = W and W._Tabs;
		if not Tabs then return true end;
		local AnyName, ActiveHit, AnyActive = false, false, false;
		for _, T in ipairs(Tabs) do
			if T.Active then AnyActive = true end;
			if string.find(string.lower(T.Name), Needle, 1, true) then
				AnyName = true;
				if T.Active then ActiveHit = true end;
			end;
		end;
		if not AnyName then return false end;
		if not AnyActive then return false end;
		return ActiveHit;
	end;
	function Obj:_RefreshBinding()
		local W = self._BoundWindow;
		if not W then return end;
		local Target = W.Visible == true;
		if Target and self._BoundTab then
			Target = MatchesBoundTab(W, self._BoundTab);
		end;
		self:SetVisible(Target);
	end;
	function Obj:SyncWithWindow(Window)
		self._BoundWindow = Window;
		if self._SyncedWindow == Window then self:_RefreshBinding(); return end;
		self._SyncedWindow = Window;
		local OrigSetVisible = Window.SetVisible;
		Window.SetVisible = function(Win, State)
			OrigSetVisible(Win, State);
			self:_RefreshBinding();
		end;
		local OrigToggle = Window.Toggle;
		Window.Toggle = function(Win)
			OrigToggle(Win);
			self:_RefreshBinding();
		end;
		task.defer(function() self:_RefreshBinding() end);
	end;
	function Obj:SyncWithTab(Window, TabName)
		if not (Window and Window._Tabs) then return end;
		self._BoundTab = string.lower(tostring(TabName or ""));
		Window._Satellites = Window._Satellites or {};
		local Registered = false;
		for _, S in ipairs(Window._Satellites) do if S == self then Registered = true; break end; end;
		if not Registered then table.insert(Window._Satellites, self) end;
		local function HookTab(T)
			if T._SatHooked then return end;
			T._SatHooked = true;
			local Orig = T.SetActive;
			T.SetActive = function(Self, State)
				Orig(Self, State);
				task.defer(function() Obj:_RefreshBinding() end);
			end;
		end;
		for _, T in ipairs(Window._Tabs) do HookTab(T) end;
		if not Window._SatTabHook then
			Window._SatTabHook = true;
			local OrigTab = Window.Tab;
			Window.Tab = function(W, ...)
				local T = OrigTab(W, ...);
				HookTab(T);
				return T;
			end;
		end;
		self:SyncWithWindow(Window);
		self:_RefreshBinding();
	end;
end;
function Library:_AutoBindSatellite(Obj, Opts, DefaultTab)
	Opts = typeof(Opts) == "table" and Opts or {};
	if Opts.BindTab == false then return end;
	local BindName = nil;
	if type(Opts.BindTab) == "string" then
		BindName = Opts.BindTab;
	elseif IsMobilePlatform then
		BindName = Opts.Tab or DefaultTab;
	end;
	if not BindName then return end;
	local function TryBind()
		local Win = Opts.Window or Library.CurrentlyOpen;
		if Win and Win._Tabs then Obj:SyncWithTab(Win, BindName); return true end;
		return false;
	end;
	if not TryBind() then
		task.spawn(function()
			for _ = 1, 50 do
				task.wait(0.1);
				if TryBind() then return end;
			end;
		end);
	end;
end;
function Library:_AttachScrollbar(scroll)
    if not scroll or not scroll:IsA('ScrollingFrame') then return end
    scroll.ScrollBarThickness=IsMobilePlatform and 5 or 6
    scroll.ScrollBarImageTransparency=0.25
    scroll.Active=true
end
function Library:Resizable(TargetFrame, Minimum, Maximum)
	Minimum = Minimum or Vector2.new(TargetFrame.Size.X.Offset, TargetFrame.Size.Y.Offset);
	local Grip = self:CreateInstance("TextButton", {
		Parent                 = TargetFrame;
		AnchorPoint            = Vector2.new(1, 1);
		BorderColor3           = Color3.fromRGB(0, 0, 0);
		Size                   = IsMobilePlatform and UDim2.new(0, 26, 0, 26) or UDim2.new(0, 8, 0, 8);
		Position               = UDim2.new(1, 0, 1, 0);
		Name                   = "\0";
		BorderSizePixel        = 0;
		BackgroundTransparency = 1;
		AutoButtonColor        = false;
		Visible                = true;
		Text                   = "";
	});
	local Resizing  = false;
	local Start     = UDim2.new();
	local ResizeMax = TargetFrame.Parent.AbsoluteSize - TargetFrame.AbsoluteSize;
	local DotSize = IsMobilePlatform and 10 or 6;
	local IdleT, HoverT, DownT = (IsMobilePlatform and 0.55 or 0.65), 0.3, 0.05;
	local GripDot = self:CreateInstance("Frame", {
		Parent                 = Grip;
		AnchorPoint            = Vector2.new(1, 1);
		Position               = UDim2.new(1, -2, 1, -2);
		Size                   = UDim2.fromOffset(DotSize, DotSize);
		BackgroundColor3       = Library.Accent;
		BackgroundTransparency = IdleT;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UICorner", { Parent = GripDot; CornerRadius = UDim.new(0.5, 0) });
	Library:RegisterAccent(GripDot, "BackgroundColor3");
	local GripRing = self:CreateInstance("UIStroke", {
		Parent          = GripDot;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		Transparency    = 0.55;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
	});
	local DotInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
	local function SetDot(State)
		local T = (State == "down") and DownT or (State == "hover") and HoverT or IdleT;
		local Grow = (State == "down") and 2 or 0;
		Library:Tween(GripDot, DotInfo, {
			BackgroundTransparency = T;
			Size = UDim2.fromOffset(DotSize + Grow, DotSize + Grow);
		}):Play();
		Library:Tween(GripRing, DotInfo, { Transparency = (State == "down") and 0.15 or 0.55 }):Play();
	end;
	self:Connection(Grip.MouseEnter, function() if not Resizing then SetDot("hover") end end);
	self:Connection(Grip.MouseLeave, function() if not Resizing then SetDot("idle") end end);
	local LastPos, Dirty = nil, false;
	local ShadowCache = nil;
	local function SetShadows(Enabled)
		if not ShadowCache then
			ShadowCache = {};
			for _, D in TargetFrame:GetDescendants() do
				if D.ClassName == "UIShadow" then table.insert(ShadowCache, D) end;
			end;
		end;
		for _, Sh in ShadowCache do
			local Ok = pcall(function() Sh.Enabled = Enabled end);
			if not Ok then
				pcall(function()
					if Enabled then
						Sh.Transparency = Sh:GetAttribute("CoincideShadowT") or 0.5;
					else
						Sh:SetAttribute("CoincideShadowT", Sh.Transparency);
						Sh.Transparency = 1;
					end;
				end);
			end;
		end;
	end;
	self:Connection(Grip.InputBegan, function(Input)
		if Library.CantDragForced then return end;
		if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
			Resizing = true;
			SetDot("down");
			SetShadows(false);
			local S = Library:_GetUIScaleOf(TargetFrame);
			Start   = TargetFrame.Size - UDim2.new(0, Input.Position.X / S, 0, Input.Position.Y / S);
			LastPos = Input.Position;
			Dirty   = true;
		end;
	end);
	self:Connection(Grip.InputEnded, function(Input)
		if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
			Resizing = false;
			SetDot("idle");
			SetShadows(true);
			LastPos, Dirty = nil, false;
		end;
	end);
	self:Connection(UserInputService.InputChanged, function(Input)
		if not Resizing then return end;
		if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then return end;
		LastPos = Input.Position;
		Dirty   = true;
	end);
	self:Connection(RunService.RenderStepped, function()
		if not Resizing or not Dirty or not LastPos then return end;
		Dirty = false;
		local S = Library:_GetUIScaleOf(TargetFrame);
		ResizeMax = Maximum or (TargetFrame.Parent.AbsoluteSize / S);
		local Delta = Start + UDim2.new(0, LastPos.X / S, 0, LastPos.Y / S);
		TargetFrame.Size = UDim2.new(
			0, math.clamp(Delta.X.Offset, Minimum.X, ResizeMax.X),
			0, math.clamp(Delta.Y.Offset, Minimum.Y, ResizeMax.Y)
		);
	end);
	return Grip;
end;
function Library:AddGlowing(frame,color,transparency)
	local glow = Instance.new("ImageLabel", frame);
	glow.Name = "GlowEffect";
	glow.Image = "rbxassetid://18245826428";
	glow.ScaleType = Enum.ScaleType.Slice;
	glow.SliceCenter = Rect.new(10, 10, 60, 60);
	glow.ImageColor3 = color;
	glow.ImageTransparency = transparency;
	glow.BackgroundTransparency = 1;
	glow.Size = UDim2.new(1, 40, 1, 40);
	glow.Position = UDim2.new(0, -10, 0, -20);
	glow.ZIndex = -1;
end
function Library:AddGlowingV2(frame,color,transparency)
	pcall(function()
		local glow = Library:CreateInstance("UIShadow");
		glow.BlurRadius = UDim.new(0, 10);
		glow.Color = color;
		glow.Transparency = transparency;
		glow.Parent = frame;
		glow.Enabled = true;
		if color == Library.Accent then
			table.insert(Library.AccentParts, { Inst = glow, Prop = "Color" });
		end;
	end);
end
do
    -- The original file is fs Tahoma 8px Regular; ProggyClean is its cache alias.
    local ok, face = pcall(function()
        if type(getcustomasset)~="function" or type(writefile)~="function" or type(isfile)~="function" then return nil end
        local Asset = Library:RegisterFont("ProggyClean", "https://github.com/networph-private874612748471/curly-octo-memory/raw/refs/heads/main/fs-tahoma-8px.ttf", 400, "normal");
        if Asset and Asset~="" then return Font.new(Asset,Enum.FontWeight.Regular,Enum.FontStyle.Normal) end
    end)
    if ok and face then ProggyCleanFont=face end
    getgenv().proggyfont=ProggyCleanFont
end
function Library:Tooltip(Inst, Text)
	if not Inst or not Text or Text == "" then return end;
	Inst:SetAttribute("SearchTooltip", tostring(Text));
	if not self._TooltipFrame then
		local Gui = self:CreateInstance("ScreenGui", {
			Name           = "Tooltip";
			Parent         = (gethui and gethui()) or CoreGui;
			IgnoreGuiInset = true;
			ResetOnSpawn   = false;
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
			DisplayOrder   = 9999;
		});
		local Frame = self:CreateInstance("CanvasGroup", {
			Name              = "Box";
			Parent            = Gui;
			Size              = UDim2.new(0, 0, 0, 0);
			AutomaticSize     = Enum.AutomaticSize.XY;
			BackgroundColor3  = Color3.fromHex("000000");
			BorderSizePixel   = 0;
			Visible           = false;
			GroupTransparency = 1;
			ZIndex            = 200;
		});
		self:CreateInstance("UIPadding", {
			Parent = Frame; PaddingLeft = UDim.new(0, 1); PaddingRight = UDim.new(0, 1);
			PaddingTop = UDim.new(0, 1); PaddingBottom = UDim.new(0, 1);
		});
		local Gray = self:CreateInstance("Frame", {
			Parent           = Frame;
			Size             = UDim2.new(0, 0, 0, 0);
			AutomaticSize    = Enum.AutomaticSize.XY;
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		self:CreateInstance("UIPadding", {
			Parent = Gray; PaddingLeft = UDim.new(0, 1); PaddingRight = UDim.new(0, 1);
			PaddingTop = UDim.new(0, 1); PaddingBottom = UDim.new(0, 1);
		});
		local Inside = self:CreateInstance("Frame", {
			Parent           = Gray;
			Size             = UDim2.new(0, 0, 0, 0);
			AutomaticSize    = Enum.AutomaticSize.XY;
			BackgroundColor3 = Color3.fromHex("111111");
			BorderSizePixel  = 0;
		});
		self:CreateInstance("UIPadding", {
			Parent = Inside; PaddingLeft = UDim.new(0, 6); PaddingRight = UDim.new(0, 6);
			PaddingTop = UDim.new(0, 3); PaddingBottom = UDim.new(0, 3);
		});
		local Lbl = self:CreateInstance("TextLabel", {
			Name                   = "Text";
			Parent                 = Inside;
			Size                   = UDim2.new(0, 0, 0, 0);
			AutomaticSize          = Enum.AutomaticSize.XY;
			BackgroundTransparency = 1;
			Text                   = "";
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		self._TooltipGui   = Gui;
		self._TooltipFrame = Frame;
		self._TooltipLabel = Lbl;
		local function constrain()
            local vp=Library:_View(Gui)
            local scale=Library:_GetUIScaleOf(Frame)
            return math.clamp(math.floor((vp.X-32)/scale),80,260)
        end
        
        Lbl.TextWrapped=true
        local bounds=Library:CreateInstance('UISizeConstraint',{Parent=Lbl,MaxSize=Vector2.new(constrain(),500)})
        self:Connection(Gui:GetPropertyChangedSignal('AbsoluteSize'),function() bounds.MaxSize=Vector2.new(constrain(),500) end)
		self:Connection(RunService.Heartbeat, function()
			local ActiveInst = self._TooltipActive;
			if not ActiveInst then return end;
			if not ActiveInst.Parent or not self:IsEffectivelyVisible(ActiveInst) or self._ShownPopup then
				self:_HideTooltip();
				return;
			end;
			if self._TooltipTouch then return end;
			local MousePos = UserInputService:GetMouseLocation();
			local Adjusted = MousePos - GuiService:GetGuiInset();
			local AbsPos   = ActiveInst.AbsolutePosition;
			local AbsSize  = ActiveInst.AbsoluteSize;
			if Adjusted.X < AbsPos.X or Adjusted.X > AbsPos.X + AbsSize.X
				or Adjusted.Y < AbsPos.Y or Adjusted.Y > AbsPos.Y + AbsSize.Y then
				self:_HideTooltip();
			end;
		end);
	end;
	local Frame    = self._TooltipFrame;
	local Lbl      = self._TooltipLabel;
	local InInfo   = TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out);
	local OutInfo  = TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.In);
	local SwapInfo = TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.In);
	function self:_HideTooltip()
		if not self._TooltipActive then return end;
		self._TooltipActive = nil;
		self._TooltipTouch  = nil;
		local Mine = (self._TooltipToken or 0) + 1;
		self._TooltipToken = Mine;
		Library:Tween(Frame, OutInfo, { GroupTransparency = 1 }):Play();
		task.delay(OutInfo.Time, function()
			if self._TooltipToken == Mine then Frame.Visible = false end;
		end);
	end;
	self:Connection(Inst.MouseEnter,function()
        if UserInputService:GetLastInputType()==Enum.UserInputType.Touch then return end
        self._TooltipTouch  = nil;
		self._TooltipActive = Inst;
		self._TooltipToken  = (self._TooltipToken or 0) + 1;
		local Mine = self._TooltipToken;
		local function FadeIn()
			Lbl.Text                = tostring(Text);
			Frame.Visible           = true;
			Frame.GroupTransparency = 1;
			Library:Tween(Frame, InInfo, { GroupTransparency = 0 }):Play();
		end;
		if Frame.Visible and Frame.GroupTransparency < 1 then
			Library:Tween(Frame, SwapInfo, { GroupTransparency = 1 }):Play();
			task.delay(SwapInfo.Time, function()
				if self._TooltipToken == Mine then FadeIn() end;
			end);
		else
			FadeIn();
		end;
	end);
	self:Connection(Inst.MouseMoved, function(X, Y)
		if self._TooltipActive ~= Inst then return end;
		local x,y=Library:_Point()
        Frame.Position=UDim2.fromOffset(Library:ClampPopupXY(Frame,x+14,y+12))
	end);
	self:Connection(Inst.MouseLeave, function()
		if self._TooltipActive ~= Inst then return end;
		self:_HideTooltip();
	end);
	if IsMobilePlatform then
		local HoldToken = 0;
		local HoldStart = nil;
		self:Connection(Inst.InputBegan, function(Input)
			if Input.UserInputType ~= Enum.UserInputType.Touch then return end;
			if Inst:GetAttribute("CoincideLP") then return end;
			HoldToken += 1;
			local Mine = HoldToken;
			HoldStart = Vector2.new(Input.Position.X, Input.Position.Y);
			task.delay(0.65, function()
				if Mine ~= HoldToken or not HoldStart then return end;
				if Inst:GetAttribute("CoincideLP") then return end;
				self._TooltipActive     = Inst;
				self._TooltipTouch      = true;
				self._TooltipToken      = (self._TooltipToken or 0) + 1;
				Lbl.Text                = tostring(Text);
				Frame.Visible           = true;
				Frame.GroupTransparency = 1;
				local Cam = Workspace.CurrentCamera;
				local Vp = Cam and Cam.ViewportSize or Vector2.new(800, 600);
				local Tx = math.clamp(HoldStart.X + 12, 4, math.max(Vp.X - 170, 4));
				local Ty = math.max(HoldStart.Y - 40, 4);
				Frame.Position=UDim2.fromOffset(Library:ClampPopupXY(Frame,Tx,Ty))
                if Library._ControlGesture and Library._ControlGesture.btn==Inst then
                    Library._ControlGesture.done(nil,true); Library._ControlGesture=nil
                end
				Library:Tween(Frame, InInfo, { GroupTransparency = 0 }):Play();
			end);
		end);
		self:Connection(Inst.InputChanged, function(Input)
			if Input.UserInputType ~= Enum.UserInputType.Touch or not HoldStart then return end;
			if (Vector2.new(Input.Position.X, Input.Position.Y) - HoldStart).Magnitude > 16 then
				HoldToken += 1;
				HoldStart = nil;
				if self._TooltipActive == Inst then self:_HideTooltip() end;
			end;
		end);
		self:Connection(Inst.InputEnded, function(Input)
			if Input.UserInputType ~= Enum.UserInputType.Touch then return end;
			HoldToken += 1;
			HoldStart = nil;
			if self._TooltipActive == Inst then self:_HideTooltip() end;
		end);
	end;
end;
-- Keyboard and mouse bindings share one dispatcher. Capture always wins; menu
-- shortcuts take precedence over ordinary actions, even when both slots match.
local Keys = {}
Library.MenuKeybind=Enum.KeyCode.RightShift
Library.MenuKeybindAlt=Enum.KeyCode.Insert
do
    local KC,UT,UIS=Enum.KeyCode,Enum.UserInputType,UserInputService
    local buckets,down,held={},{},{}
    local aliases={}
    for item,short in pairs(Library.KeyNames) do aliases[string.lower(short)]=item end
    for _,item in ipairs(KC:GetEnumItems()) do aliases[string.lower(item.Name)]=item end
    for _,item in ipairs({UT.MouseButton1,UT.MouseButton2,UT.MouseButton3}) do aliases[string.lower(item.Name)]=item end
    aliases.rshift=KC.RightShift;aliases.lshift=KC.LeftShift
    aliases.rctrl=KC.RightControl;aliases.lctrl=KC.LeftControl
    aliases.lalt=KC.LeftAlt;aliases.ralt=KC.RightAlt
    aliases.ls=KC.LeftShift;aliases.rs=KC.RightShift
    aliases.lc=KC.LeftControl;aliases.rc=KC.RightControl
    aliases.la=KC.LeftAlt;aliases.ra=KC.RightAlt
    aliases.del=KC.Delete;aliases.enter=KC.Return;aliases.esc=KC.Escape
    function Keys.parse(value)
        if value==nil or value==false then return nil,true end
        if type(value)=='string' then
            local name=(value:match('^%s*(.-)%s*$') or ''):lower():gsub('^enum%.',''):gsub('^keycode%.',''):gsub('^userinputtype%.','')
            if name=='' or name=='none' or name=='unbound' then return nil,true end
            local k=aliases[name]
            if not k then return nil,false end
            value=k
        end
        if typeof(value)~='EnumItem' then return nil,false end
        if value==UT.MouseButton1 or value==UT.MouseButton2 or value==UT.MouseButton3 then return value,true end
        if value.EnumType~=KC or value.Name=='Unknown' or value.Name=='None' or value.Value>=1000 then return nil,false end
        return value,true
    end
    function Keys.isKeyboard(k)
        return typeof(k)=='EnumItem' and k.EnumType==KC and k.Name~='Unknown' and k.Name~='None' and k.Value<1000
    end
    function Keys.name(key)
        if not key then return 'None' end
        return Library.KeyNames[key] or key.Name
    end
    function Keys.decode(data)
        if type(data)=='table' and typeof(data)~='EnumItem' then
            if data._t~='Key' then return nil,false end
            return Keys.parse(data.k)
        end
        return Keys.parse(data)
    end
    function Keys.save(key,mode)
        return {_t='Key',m=mode,k=key and (key.EnumType==KC and 'KeyCode.' or 'UserInputType.')..key.Name or nil}
    end
    function Keys.menuKey(k)
        return Keys.isKeyboard(k) and (k==Library.MenuKeybind or k==Library.MenuKeybindAlt)
    end
    function Library:HasMenuKeybind()
        return UIS.KeyboardEnabled and (Keys.isKeyboard(self.MenuKeybind) or Keys.isKeyboard(self.MenuKeybindAlt))
    end
    function Keys.release(r)
        if not r.held then return end
        held[r]=nil;r.held=nil
        if r.mode()=='hold' then r.set(false) end
    end
    local function releaseAll()
        local old=held;held={}
        for r in pairs(old) do Keys.release(r) end
    end
    function Keys.move(r,key)
        if r.key==key then return end
        Keys.release(r)
        if r.key and buckets[r.key] then
            local group=buckets[r.key];group[r]=nil
            if not next(group) then buckets[r.key]=nil end
        end
        r.key=key
        if key then
            local group=buckets[key] or {};buckets[key]=group;group[r]=true
        end
    end
    function Keys.capture(btn,handle,cancel)
        Library:_OwnPopup(btn,cancel)
        releaseAll()
        Library._KeyCapture=btn
        Keys.accept=handle
    end
    function Keys.stop(btn)
        if Library._KeyCapture~=btn then return end
        Library._KeyCapture=nil;Keys.accept=nil;Library:_DropPopup(btn)
    end
    local function cancelCapture()
        if Library._KeyCapture then Library:_DismissPopup() end
    end
    local function keyOf(i)
        local t=i.UserInputType
        if t==UT.Keyboard then return Keys.isKeyboard(i.KeyCode) and i.KeyCode or nil end
        if t==UT.MouseButton1 or t==UT.MouseButton2 or t==UT.MouseButton3 then return t end
    end
    local function searchChord(k)
        return k==KC.F and (UIS:IsKeyDown(KC.LeftControl) or UIS:IsKeyDown(KC.RightControl))
    end
    Library:Connection(UIS.InputBegan,function(i,processed)
        if Library.Unloaded then return end
        Library._CapturedInput=nil
        local key=keyOf(i)
        if Keys.accept then
            Library._CapturedInput=i
            if i.UserInputType==UT.Touch or UIS:GetFocusedTextBox() then cancelCapture();return end
            if not key or down[key] then return end
            if key==KC.Escape then cancelCapture();return end
            if processed or searchChord(key) then cancelCapture();return end
            down[key]=true
            Keys.accept(key)
            return
        end
        if not key or down[key] or processed or UIS:GetFocusedTextBox() or searchChord(key) then return end
        if Keys.menuKey(key) then
            down[key]=true
            local win=Library.CurrentlyOpen
            if win and not win.Destroyed then win:Toggle() end
            return
        end
        local group=buckets[key]
        if not group then return end
        down[key]=true
        -- Snapshot matched actions only; a callback may rebind or delete a row.
        local targets={}
        for r in pairs(group) do targets[#targets+1]=r end
        for _,r in ipairs(targets) do
            if not Library.Unloaded and r.key==key and r.btn.Parent and r.mode()~='always' and not r.held then
                r.held=key;held[r]=true
                task.spawn(r.set,r.mode()=='hold' or not r.state())
            end
        end
    end)
    Library:Connection(UIS.InputEnded,function(i)
        if Library._CapturedInput==i then Library._CapturedInput=nil end
        local key=keyOf(i)
        if not key then return end
        down[key]=nil
        for r in pairs(held) do if r.held==key then Keys.release(r) end end
    end)
    if UIS.WindowFocusReleased then Library:Connection(UIS.WindowFocusReleased,function()
        table.clear(down);Library._CapturedInput=nil;cancelCapture();releaseAll()
    end) end
    if UIS.TextBoxFocused then Library:Connection(UIS.TextBoxFocused,function() cancelCapture();releaseAll() end) end
    function Keys.shutdown()
        cancelCapture();releaseAll();table.clear(down);table.clear(buckets);Library._CapturedInput=nil
    end
end

-- Menu inputs are one-shot commands, not Hold/Always actions. The settings
-- rows and CreateWindow options refer to these same two library-wide slots.
do
    local primary,backup='MenuKeybind','MenuKeybindAlt'
    local rows=setmetatable({},{__mode='k'})
    local function allowed(raw)
        local key,ok=Keys.parse(raw)
        if not ok or (key and (not Keys.isKeyboard(key) or key==Enum.KeyCode.Escape)) then return nil,false end
        return key,true
    end
    function Keys.updateSlot(slot,raw)
        local key,ok=allowed(raw)
        if not ok then return false end
        Library[slot]=key
        for row,id in pairs(rows) do
            if id==slot and row.Container.Parent then row:_ReflectKey(key) end
        end
        if not Library.Unloaded and Library._SyncMobileMenuButton then
            local win=Library.CurrentlyOpen
            if win and not win.Visible and not win.Minimized and not Library:HasMenuKeybind() and not Library.MobileMenuButton then
                Library.CreateMobileMenuButton()
            end
            Library:_SyncMobileMenuButton()
        end
        return true
    end
    function Keys.attachMenu(row,slot)
        rows[row]=slot
        row.Container.Destroying:Connect(function() rows[row]=nil end)
    end
    function Library:SetMenuKeybind(key) return Keys.updateSlot(primary,key) end
    function Library:SetMenuKeybindAlt(key) return Keys.updateSlot(backup,key) end
    function Library:ResetMenuKeys()
        self:SetMenuKeybind(Enum.KeyCode.RightShift)
        self:SetMenuKeybindAlt(Enum.KeyCode.Insert)
    end
    function Keys.menuRow(section,slot,label,flag)
        local row=section:Keybind({
            Name=label,Flag=flag,Default=Library[slot],MenuSlot=slot,Mode='Toggle',NoUI=true,
            Tooltip='Click to bind a keyboard key. Esc cancels. Backspace or Delete clears. Right-click for options.'
        })
        local entry=Library.Options[flag]
        entry.Type='KeyPicker';entry.IsMenuSlot=true
        function entry:GetKey() return row:GetKey() end
        function entry:SetKey(k) return row:SetKey(k) end
        function entry:GetMode() return 'toggle' end
        function entry:SetValue(k) return row:SetKey(k) end
        function entry:GetState() return Library.CurrentlyOpen~=nil and Library.CurrentlyOpen.Visible end
        function entry:SetMode() return false end
        entry.Value=Keys.name(row:GetKey());entry.Mode='Toggle'
        row._MenuEntry=entry
        return row
    end
end

local function BuildSection(Host, SecOpts)
	SecOpts = typeof(SecOpts) == "table" and SecOpts or { Name = tostring(SecOpts) };
	local SecName = tostring(SecOpts.Name or SecOpts.Title or "section");
	local Side    = string.lower(tostring(SecOpts.Side or "Left"));
	local Column  = (Side == "right") and Host.Right or Host.Left;
    local topH = IsMobilePlatform and 36 or 30
    local Sec=Library:CreateInstance('Frame',{
        Name='Section_'..SecName,Parent=Column,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=Color3.fromHex('181818'),BorderSizePixel=0})
    Library:CreateInstance('UIStroke',{Parent=Sec,Thickness=1,LineJoinMode=Enum.LineJoinMode.Miter,Color=Color3.fromHex('393939')})
    local TopLine=Library:CreateInstance('Frame',{Parent=Sec,Name='TopLine',Position=UDim2.fromOffset(11,(topH-12)/2),
        Size=UDim2.fromOffset(3,12),BorderSizePixel=0,BackgroundColor3=Library.Accent})
    Library:RegisterAccent(TopLine)
    local edge=Library:CreateInstance('Frame',{Name='FlowEdge',Parent=Sec,Position=UDim2.fromOffset(0,0),
        Size=UDim2.new(1,0,0,1),BackgroundTransparency=0.14,BorderSizePixel=0,ZIndex=4})
    Library:_FlowLine(edge)
    local SecTitle=Library:CreateInstance('TextLabel',{Name='Title',Parent=Sec,Position=UDim2.fromOffset(21,0),Size=UDim2.new(1,-53,0,topH),
        TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=Color3.fromHex('F5F5F5'),
        TextSize=12,Text=SecName,BackgroundTransparency=1})
    local Body=Library:CreateInstance('Frame',{Name='Body',Parent=Sec,Position=UDim2.fromOffset(11,topH),
        Size=UDim2.new(1,-22,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
    Library:CreateInstance('UIListLayout',{Parent=Body,FillDirection=Enum.FillDirection.Vertical,SortOrder=Enum.SortOrder.LayoutOrder,
        Padding=UDim.new(0,IsMobilePlatform and 4 or 7)})
    Library:CreateInstance('UIPadding',{Parent=Body,PaddingBottom=UDim.new(0,11)})
    local SecRef={Name=SecName,Frame=Sec,Title=SecTitle,Body=Body}
    Library._SearchSectionRefs=Library._SearchSectionRefs or setmetatable({}, {__mode='k'})
    Library._SearchSectionRefs[Sec]=SecRef
    local CollapseBtn=Library:CreateInstance('TextButton',{Name='Collapse',Parent=Sec,Position=UDim2.fromOffset(0,0),
        Size=UDim2.new(1,0,0,topH),Text='−',TextSize=16,TextColor3=Color3.fromHex('BDBDBD'),BackgroundTransparency=1,
        TextXAlignment=Enum.TextXAlignment.Right,ZIndex=5})
    Library:CreateInstance('UIPadding',{Parent=CollapseBtn,PaddingRight=UDim.new(0,12)})
    local Collapsed=false
    local foldID=0
    function SecRef:SetCollapsed(b)
        b=not not b
        if Collapsed==b then return end
        Library:_DismissPopup()
        foldID+=1
        local mine=foldID
        Collapsed=b; CollapseBtn.Text=b and '+' or '−'
        Library:_StopMotion(Sec,false)
        local function settle()
            if mine~=foldID or not Sec.Parent then return end
            Body.Visible=not b; Body.Interactable=not b
            Sec.ClipsDescendants=b
            Sec.Size=UDim2.new(1,0,0,b and topH or 0)
            Sec.AutomaticSize=b and Enum.AutomaticSize.None or Enum.AutomaticSize.Y
        end
        if Library._ReduceAnimations or not Library:IsEffectivelyVisible(Sec) or Sec.AbsoluteSize.Y<=0 then
            settle(); return
        end
        local start=math.max(topH,Sec.AbsoluteSize.Y/Library:_GetUIScaleOf(Sec))
        Sec.AutomaticSize=Enum.AutomaticSize.None
        Sec.Size=UDim2.new(1,0,0,start); Sec.ClipsDescendants=true
        Body.Interactable=not b; Body.Visible=true
        local function play()
            if mine~=foldID or not Sec.Parent then return end
            local target=b and topH or topH+Body.AbsoluteSize.Y/Library:_GetUIScaleOf(Body)
            if math.abs(target-start)<0.5 or not Library:IsEffectivelyVisible(Sec) then settle(); return end
            Library:_Motion(Sec,0.20,{Size=UDim2.new(1,0,0,target)},settle)
        end
        if b then play() else task.defer(play) end
    end
    function SecRef:IsCollapsed() return Collapsed end
    function SecRef:ToggleCollapsed() self:SetCollapsed(not Collapsed) end
    SecRef.CollapseButton=CollapseBtn
    CollapseBtn.Activated:Connect(function() SecRef:ToggleCollapsed() end)
    CollapseBtn.MouseEnter:Connect(function() CollapseBtn.TextColor3=Library.Accent end)
    CollapseBtn.MouseLeave:Connect(function() CollapseBtn.TextColor3=Color3.fromHex('BDBDBD') end)
    if SecOpts.Collapsed then SecRef:SetCollapsed(true) end

	function SecRef:Tabbox(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Box = Library:CreateInstance("Frame", {
			Name                   = "Tabbox";
			Parent                 = Body;
			Size                   = UDim2.new(1, 0, 0, 0);
			AutomaticSize          = Enum.AutomaticSize.Y;
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Strip = Library:CreateInstance("Frame", {
			Name                   = "Tabs";
			Parent                 = Box;
			Size                   = UDim2.new(1, 0, 0, IsMobilePlatform and 36 or 28);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		Library:CreateInstance("UIListLayout", {
			Parent        = Strip;
			FillDirection = Enum.FillDirection.Horizontal;
			SortOrder     = Enum.SortOrder.LayoutOrder;
			Padding       = UDim.new(0, 0);
		});
		local Pages = Library:CreateInstance("Frame", {
			Name                   = "Pages";
			Parent                 = Box;
			Position               = UDim2.new(0, 0, 0, IsMobilePlatform and 43 or 35);
			Size                   = UDim2.new(1, 0, 0, 0);
			AutomaticSize          = Enum.AutomaticSize.Y;
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local BoxRef = { Frame = Box, _Tabs = {} };
		local TabSwitchInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
		local function Activate(TabObj)
            Library:_DismissPopup()
			for _, T in ipairs(BoxRef._Tabs) do
				local On = (T == TabObj);
				T._Btn.TextColor3       = On and Color3.fromHex("FFFFFF") or Color3.fromHex("B5B5B5");
				T._Btn.BackgroundColor3 = On and Color3.fromHex("303030") or Color3.fromHex("141414");
				Library:Tween(T._Line, TabSwitchInfo, { BackgroundTransparency = On and 0 or 1 }):Play();
				if On then
					T.Body.Visible = true;
					T.Body.GroupTransparency = 1;
					T.Body.Position = UDim2.fromOffset(0, 6);
					Library:Tween(T.Body, TabSwitchInfo, {
						GroupTransparency = 0;
						Position          = UDim2.fromOffset(0, 0);
					}):Play();
				else
					T.Body.Visible = false;
					T.Body.GroupTransparency = 1;
				end;
			end;
		end;
		function BoxRef:Tab(A)
			local Name = typeof(A) == "table" and tostring(A.Name or A.Text or A.Title or "Tab") or tostring(A);
			local Btn = Library:CreateInstance("TextButton", {
				Name                   = "Tab_" .. Name;
				Parent                 = Strip;
				Size                   = UDim2.new(1, 0, 1, 0);
				BackgroundColor3       = Color3.fromHex("141414");
				BorderSizePixel        = 0;
				AutoButtonColor        = false;
				Text                   = Name; TextTruncate=Enum.TextTruncate.AtEnd;
				TextColor3             = Color3.fromHex("B5B5B5");
				TextSize               = 12;
			});
			if ProggyCleanFont then Btn.FontFace = ProggyCleanFont end;
			Library:CreateInstance("UIStroke", {
				Parent  = Btn;
				Color   = Color3.fromHex("000000");
				Thickness = 1;
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
			});
			local Line = Library:CreateInstance("Frame", {
				Parent                 = Btn;
				AnchorPoint            = Vector2.new(0, 1);
				Position               = UDim2.new(0, 0, 1, 0);
				Size                   = UDim2.new(1, 0, 0, 2);
				BackgroundColor3       = Library.Accent;
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				ZIndex                 = 2;
			});
            Library:_FlowLine(Line)
			local PageBody = Library:CreateInstance("CanvasGroup", {
				Name                   = "Page_" .. Name;
				Parent                 = Pages;
				Size                   = UDim2.new(1, 0, 0, 0);
				AutomaticSize          = Enum.AutomaticSize.Y;
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				GroupTransparency      = 1;
				Visible                = false;
			});
			Library:CreateInstance("UIListLayout", {
				Parent        = PageBody;
				FillDirection = Enum.FillDirection.Vertical;
				SortOrder     = Enum.SortOrder.LayoutOrder;
				Padding       = UDim.new(0, 4);
			});
			Library:CreateInstance("UIPadding", {
				Parent        = PageBody;
				PaddingBottom = UDim.new(0, 4);
			});
			local TabObj = setmetatable({ Name = Name, Body = PageBody, Frame = PageBody }, { __index = SecRef });
			TabObj._Btn  = Btn;
			TabObj._Line = Line;
			Library._SearchTabboxRefs = Library._SearchTabboxRefs or setmetatable({}, { __mode = "k" });
			Library._SearchTabboxRefs[PageBody] = TabObj;
			function TabObj:Activate() Activate(self) end;
			Library:Connection(Btn.Activated, function() Activate(TabObj) end);
			table.insert(BoxRef._Tabs, TabObj);
			local N = #BoxRef._Tabs;
			for _, T in ipairs(BoxRef._Tabs) do T._Btn.Size = UDim2.new(1 / N, 0, 1, 0) end;
			if Library._EnhanceSection then Library._EnhanceSection(TabObj) end;
			if N == 1 then Activate(TabObj) end;
			return TabObj;
		end;
		BoxRef.AddTab = BoxRef.Tab;
		return BoxRef;
	end;
	SecRef.AddTabbox = SecRef.Tabbox;

		local UIS, UT, KC = UserInputService, Enum.UserInputType, Enum.KeyCode
	local TouchUI = IsMobilePlatform or UIS.TouchEnabled
	local LineH = TouchUI and 36 or 22
	local ItemH = TouchUI and 36 or 23
	local function Inside(b,x,y)
		local p,s = b.AbsolutePosition,b.AbsoluteSize
		return x>=p.X and y>=p.Y and x<p.X+s.X and y<p.Y+s.Y
	end
	local function Live(b)
		return not Library.Unloaded and b.Parent and Library:IsEffectivelyVisible(b)
	end
	if not Library._ControlInput then
		Library._ControlInput = true
		local function finish(i,cancel)
			local g = Library._ControlGesture
			if not g or (i and i~=g.id and not (g.mouse and i.UserInputType==UT.MouseButton1)) then return end
			Library._ControlGesture = nil
			g.done(i,cancel or i.UserInputState==Enum.UserInputState.Cancel)
		end
		Library:Connection(UIS.InputChanged,function(i)
			local g = Library._ControlGesture
			if not g or not (i==g.id or (g.mouse and i.UserInputType==UT.MouseMovement)) then return end
			if i.UserInputState==Enum.UserInputState.Cancel or not Live(g.btn) then finish(nil,true)
			else g.move(i) end
		end)
		Library:Connection(UIS.InputEnded,function(i) finish(i,false) end)
		local function reset()
			finish(nil,true)
			Library:_DismissPopup()
		end
		if UIS.WindowFocusReleased then Library:Connection(UIS.WindowFocusReleased,reset) end
		Library._CancelControlDrag=function() finish(nil,true) end
        Library:OnUnload(reset)
	end
	local function Pointer(btn,id,move,done)
		local g={btn=btn,id=id,move=move,done=done,mouse=id.UserInputType==UT.MouseButton1}
		Library._ControlGesture=g
		return g
	end
	local function Tap(btn,action,hold,allow)
		local pending
		if hold then btn:SetAttribute('CoincideLP',true) end
		btn.InputBegan:Connect(function(i)
			if i.UserInputType~=UT.Touch or Library._ControlGesture or not Live(btn) then return end
			local x,y=Library:_Point(i)
			if allow and not allow(x,y) then return end
			local pos=btn.AbsolutePosition
			local function check(v,cancel)
				if pending~=i then return end
				if cancel or not Live(btn) then pending=nil; return end
				local a,b=Library:_Point(v)
				if (x-a)^2+(y-b)^2>81 or (btn.AbsolutePosition-pos).Magnitude>5 then pending=nil end
			end
			pending=i
			local g=Pointer(btn,i,check,check)
			if hold then
				task.delay(0.52,function()
					if Library._ControlGesture~=g then return end
					check(i)
					if pending==i then pending=nil; hold() end
				end)
			end
		end)
		btn.Activated:Connect(function(i)
			if not Live(btn) then return end
			if i and i.UserInputType==UT.Touch then
				if pending~=i or i.UserInputState==Enum.UserInputState.Cancel then return end
				local g=Library._ControlGesture
				if g and g.id==i then g.move(i) end
				if pending~=i then return end
				pending=nil
			elseif i and i.UserInputType==UT.MouseButton1 and Library._ControlGesture then return end
			if allow and i and (i.UserInputType==UT.Touch or i.UserInputType==UT.MouseButton1)
				and not allow(Library:_Point(i)) then return end
			action(i)
		end)
	end
	local function EditKeys(box,restore)
		box.InputBegan:Connect(function(i)
			if i.KeyCode==KC.Escape and box:IsFocused() then restore(); box:ReleaseFocus(false) end
		end)
		if box.ReturnPressedFromOnScreenKeyboard then
			box.ReturnPressedFromOnScreenKeyboard:Connect(function()
				if box:IsFocused() then box:ReleaseFocus(true) end
			end)
		end
	end
	-- Popups live on the ScreenGui, outside the window's UIScale.
	local function Flyout(row,anchor,popup,scroll,count,limit,right,refresh)
        local opened,follow,outside
        local function close(immediate)
            if not opened then return end
            opened=false
            Library:_DropPopup(popup)
            if Library._OpenDropdown==close then Library._OpenDropdown=nil end
            if outside then outside:Disconnect(); outside=nil end
            if follow then follow:Disconnect(); follow=nil end
            refresh(false)
            if not popup.Parent then Library:_StopMotion(popup,false); return end
            popup.Interactable=false
            Library:_Motion(popup,immediate==true and 0 or 0.14,{GroupTransparency=1},function()
                if not opened then popup.Visible=false end
            end)
        end
		local function place()
			if not opened then return end
			if not Live(anchor) or not popup.Parent or count()==0 then close(); return end
			local a,s=anchor.AbsolutePosition,anchor.AbsoluteSize
			local c=anchor.Parent
			while c and c~=Host.Gui do
				if c:IsA('GuiObject') and (c.ClipsDescendants or c:IsA('ScrollingFrame')) then
					local p,z=c.AbsolutePosition,c.AbsoluteSize
					if z.X>0 and z.Y>0 and (a.Y+s.Y<=p.Y or a.Y>=p.Y+z.Y or a.X+s.X<=p.X or a.X>=p.X+z.X) then close(); return end
				end
				c=c.Parent
			end
			local origin=popup.Parent.AbsolutePosition
			local vp=Library:_View(popup.Parent)
			local scale=Library:_GetUIScaleOf(popup)
			local below=origin.Y+vp.Y-a.Y-s.Y-8
			local above=a.Y-origin.Y-8
			local h=math.min(limit,count())*ItemH+4
			local up=h*scale>below and above>below
			h=math.min(h,math.max(ItemH+4,math.floor((up and above or below)/scale)))
			local w=math.min(right and 128 or math.max(s.X/scale,70),(vp.X-10)/scale)
			local size=UDim2.fromOffset(math.max(1,w),h)
			if popup.Size~=size then popup.Size=size end
			local x=right and a.X+s.X-w*scale or a.X
			local y=up and a.Y-h*scale-3 or a.Y+s.Y+3
			local pos=UDim2.fromOffset(Library:ClampPopupXY(popup,x,y))
			if popup.Position~=pos then popup.Position=pos end
		end
		local function toggle()
			if opened then close(); return end
			if not Live(anchor) or count()==0 then return end
			Library:_OwnPopup(popup,close)
			opened=true
			if not right then Library._OpenDropdown=close end
			place()
			if not opened then return end
			scroll.CanvasPosition=Vector2.new(0,0)
			refresh(true)
            if not popup.Visible then popup.GroupTransparency=1 end
            popup.Visible=true; popup.Interactable=true
            Library:_Motion(popup,0.16,{GroupTransparency=0})
			follow=RunService.RenderStepped:Connect(place)
			outside=UIS.InputBegan:Connect(function(i)
				if i.KeyCode==KC.Escape then close(); return end
				local t=i.UserInputType
				if t==UT.Touch or t==UT.MouseButton1 or t==UT.MouseButton2 then
					local x,y=Library:_Point(i)
					if not Inside(popup,x,y) and not Inside(anchor,x,y) then close() end
				end
			end)
		end
		row:GetPropertyChangedSignal('Visible'):Connect(function() if not row.Visible then close() end end)
        row.Destroying:Connect(function() close(true); Library:_StopMotion(popup,false); popup:Destroy() end)
        popup.Destroying:Connect(function() close(true); Library:_StopMotion(popup,false) end)
		return toggle,close,place
	end
    local function WireKey(btn,display,readKey,writeKey,mode,setMode,state,setState,attached,slot)
        local route={btn=btn,mode=mode,state=state,set=setState}
        local listening,follow
        local function paintKey()
            display.Text=listening and 'Press key' or Keys.name(readKey())
            display.TextColor3=listening and Library.Accent or Color3.fromHex('FFFFFF')
            display.BackgroundColor3=Color3.fromHex('383838')
            display.BackgroundTransparency=listening and 0 or 1
        end
        local function stop()
            if not listening then return end
            listening=nil
            if follow then follow:Disconnect();follow=nil end
            Keys.stop(btn)
            if display.Parent then paintKey() end
        end
        local function clear()
            stop();Keys.release(route);writeKey(nil)
        end
        local function accept(k)
            if not listening or not Live(btn) then stop();return end
            stop()
            if k==KC.Backspace or k==KC.Delete then clear();return end
            if slot and not Keys.isKeyboard(k) then
                Library:Notify('Menu shortcuts use keyboard keys only.',2);return
            end
            if not slot and Keys.menuKey(k) then
                Library:Notify('That key opens the menu. Choose another key.',2);return
            end
            writeKey(k)
        end
        local function listen()
            if listening then stop();return end
            if not Live(btn) or UIS:GetFocusedTextBox() then return end
            Keys.capture(btn,accept,stop)
            local session={}
            listening=session;paintKey()
            follow=RunService.RenderStepped:Connect(function()
                if not Live(btn) or UIS:GetFocusedTextBox() then stop() end
            end)
            task.delay(8,function() if listening==session then stop() end end)
        end
        local actions=slot and {'Bind key','Clear','Reset'} or {'Toggle','Hold','Always','Bind key','Clear'}
        local popup=Library:CreateInstance('CanvasGroup',{Name='KeybindPopup_'..btn.Name,Parent=Host.Gui,
            BackgroundColor3=Color3.fromHex('393939'),BorderSizePixel=0,Visible=false,ClipsDescendants=true,ZIndex=50})
        local list=Library:CreateInstance('ScrollingFrame',{Parent=popup,Position=UDim2.fromOffset(2,2),Size=UDim2.new(1,-4,1,-4),
            CanvasSize=UDim2.fromOffset(0,#actions*ItemH),Active=true,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,
            BackgroundColor3=Color3.fromHex('131313'),BorderSizePixel=0,ZIndex=51})
        local buttons={}
        local function paint()
            for _,b in ipairs(buttons) do
                local picked=not slot and b.Text:lower()==mode()
                b.BackgroundTransparency=picked and 0 or 1
                b.TextColor3=picked and Library.Accent or Color3.fromHex('D0D0D0')
            end
        end
        local menu,close=Flyout(btn,btn,popup,list,function() return #actions end,#actions,true,paint)
        for j,text in ipairs(actions) do
            local b=Library:CreateInstance('TextButton',{Name='Action_'..text,Parent=list,Text=text,
                Size=UDim2.new(1,-4,0,ItemH),Position=UDim2.fromOffset(0,(j-1)*ItemH),BackgroundTransparency=1,
                BorderSizePixel=0,BackgroundColor3=Color3.fromHex('303030'),TextSize=TouchUI and 14 or 13,
                TextColor3=Color3.fromHex('FFFFFF'),ZIndex=52})
            buttons[j]=b
            Tap(b,function()
                close()
                if text=='Bind key' then listen()
                elseif text=='Clear' then clear()
                elseif text=='Reset' then writeKey(slot=='MenuKeybind' and KC.RightShift or KC.Insert)
                else setMode(text);paint() end
            end)
        end
        local function options()
            if not Live(btn) then return end
            if listening then stop() else menu() end
        end
        Tap(btn,function(i)
            if not i or i.UserInputType~=UT.Touch then listen();return end
            local x=Library:_Point(i)
            if not attached and not slot and x<btn.AbsolutePosition.X+btn.AbsoluteSize.X-64*Library:_GetUIScaleOf(btn) and mode()=='toggle' then
                setState(not state())
            else options() end
        end,options)
        btn.MouseButton2Click:Connect(options)
        btn:GetPropertyChangedSignal('Visible'):Connect(function() if not btn.Visible then stop() end end)
        btn.Destroying:Connect(function() stop();Keys.move(route,nil) end)
        if not slot then Keys.move(route,readKey()) end
        paintKey()
        return function() stop();Keys.release(route) end,popup,function()
            if not slot then Keys.move(route,readKey()) end
            paintKey();paint()
        end
    end
function SecRef:Toggle(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "Toggle");
		local Default  = Opts.Default == true;
		local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local Flag     = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
		local State    = Default;
		Library.Flags[Flag] = State;
		Library:Log("Added Toggle Opts: "..Name,Default)
		local Risk = Opts.Risk and string.lower(tostring(Opts.Risk))
			or (Opts.Risky and "risky") or (Opts.Warning and "warning") or nil;
		local OnColor  = Color3.fromHex("FFFFFF");
		local OffColor = Color3.fromHex("B5B5B5");
		if Risk == "risky" or Risk == "danger" or Risk == "red" then
			OnColor  = Color3.fromHex("D4D4D4");
			OffColor = OnColor:Lerp(Color3.fromHex("4A4A4A"), 0.45);
		elseif Risk == "warning" or Risk == "warn" or Risk == "yellow" then
			OnColor  = Color3.fromHex("E6E6E6");
			OffColor = OnColor:Lerp(Color3.fromHex("4A4A4A"), 0.45);
		end;
		local Row = Library:CreateInstance("TextButton", {
			Name                   = "Toggle_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, LineH);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			AutoButtonColor        = false;
			Text                   = "";
		});
		local Box = Library:CreateInstance("Frame", {
			Name             = "Box";
			Parent           = Row;
			AnchorPoint      = Vector2.new(0, 0.5);
			Position         = UDim2.new(0, 0, 0.5, 0);
			Size             = UDim2.fromOffset(16, 16);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
		});
		local BoxGray = Library:CreateInstance("Frame", {
			Name             = "Gray";
			Parent           = Box;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		local BoxInside = Library:CreateInstance("Frame", {
			Name             = "Inside";
			Parent           = BoxGray;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("111111");
			BorderSizePixel  = 0;
		});
		local Fill = Library:CreateInstance("Frame", {
			Name                   = "Fill";
			Parent                 = BoxInside;
			AnchorPoint            = Vector2.new(0.5, 0.5);
			Position               = UDim2.new(0.5, 0, 0.5, 0);
			Size                   = UDim2.new(0, 0, 0, 0);
			BackgroundColor3       = Color3.fromHex("FFFFFF");
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		Library:RegisterAccent(Fill);
		local Lbl = Library:CreateInstance("TextLabel", {
			Name                   = "Label";
			Parent                 = Row;
			AnchorPoint            = Vector2.new(0, 0.5);
			Position               = UDim2.new(0, 20, 0.5, 0);
			Size                   = UDim2.new(1, -20, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			Text                   = Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		Lbl.TextTruncate = Enum.TextTruncate.AtEnd;
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		local TweenIn  = TweenInfo.new(0.16, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out);
		local TweenOut = TweenInfo.new(0.14, Enum.EasingStyle.Quad,  Enum.EasingDirection.In);
		local function Render()
			local Info = State and TweenIn or TweenOut;
			Library:Tween(Fill, Info, {
				Size                   = State and UDim2.new(1, -2, 1, -2) or UDim2.new(0, 0, 0, 0);
				BackgroundTransparency = State and 0 or 1;
			}):Play();
			Library:Tween(Lbl, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				TextColor3 = State and OnColor or OffColor;
			}):Play();
		end;
		Fill.Size                   = State and UDim2.new(1, -2, 1, -2) or UDim2.new(0, 0, 0, 0);
		Fill.BackgroundTransparency = State and 0 or 1;
		Lbl.TextColor3              = State and OnColor or OffColor;
		local Listeners = {};
        local boundMode
		local function SetState(V, Fire)
            if boundMode=='always' then V=true end
			V = V == true;
			if V == State then return end;
			State = V;
			Library.Flags[Flag] = State;
			Render();
			if Fire ~= false then Callback(State) end;
			for _, Fn in Listeners do Fn(State) end;
            if boundMode then Library:NotifyKeybind() end
		end;
		if Opts.Tooltip then Library:Tooltip(Row, Opts.Tooltip) end;
		local Obj = { Container = Row, Box = Box, Fill = Fill };
		Tap(Row,function() SetState(not State) end,nil,function(x)
			return not Obj._RightOffset or x < Row.AbsolutePosition.X + Row.AbsoluteSize.X - Obj._RightOffset*Library:_GetUIScaleOf(Row)
		end)
		function Obj:Get() return State end;
		function Obj:Set(V) SetState(V) end;
		Library.Options[Flag] = {
            Save=function() return boundMode~='hold' and State end,
            Load=function(data) if boundMode~='hold' then SetState(data==true) end end,
		};
		function Obj:OnChange(Fn)
			if typeof(Fn) ~= "function" then return end;
			table.insert(Listeners, Fn);
			Fn(State);
		end;
		function Obj:AddKeybind(BindOpts)
			if self._HasKeybind then return self end;
			self._HasKeybind = true;
			BindOpts = typeof(BindOpts) == "table" and BindOpts or {};
			local BindMode = string.lower(tostring(BindOpts.Mode or "Toggle"));
			if BindMode ~= "toggle" and BindMode ~= "hold" and BindMode ~= "always" then BindMode = "toggle" end;
            local Key=Keys.parse(BindOpts.Default)
            boundMode=BindMode
			local BindFlag      = tostring(BindOpts.Flag or (Flag .. "_Key"));
			local BindOnChanged = typeof(BindOpts.OnChanged) == "function" and BindOpts.OnChanged or nil;
			local MenuVisible   = BindOpts.MenuVisible ~= false and BindOpts.NoUI ~= true;
            local KeyText=Keys.name
			local KBoxW = TouchUI and 62 or 52;
			local Off = self._RightOffset or 0;
			local KBtn = Library:CreateInstance("TextButton", {
				Name             = "Keybind";
				Parent           = Row;
				AnchorPoint      = Vector2.new(1, 0.5);
				Position         = UDim2.new(1, -Off, 0.5, 0);
				Size             = UDim2.fromOffset(KBoxW, LineH);
				BackgroundColor3 = Color3.fromHex("000000");
				BorderSizePixel  = 0;
				AutoButtonColor  = false;
				Text             = "";
			});
			local KGray = Library:CreateInstance("Frame", {
				Name             = "Gray";
				Parent           = KBtn;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("464646");
				BorderSizePixel  = 0;
			});
			local KInside = Library:CreateInstance("Frame", {
				Name             = "Inside";
				Parent           = KGray;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("FFFFFF");
				BorderSizePixel  = 0;
			});
			Library:CreateInstance("UIGradient", {
				Parent   = KInside;
				Rotation = 90;
				Color    = NewColorSequence({
					NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
					NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
				});
			});
			local KLbl = Library:CreateInstance("TextLabel", {
				Name                   = "Display";
				Parent                 = KInside;
				Size                   = UDim2.new(1, 0, 1, 0);
				BackgroundTransparency = 1;
				Text                   = KeyText(Key);
				TextColor3             = Color3.fromHex("FFFFFF");
				TextSize               = 12;
				TextXAlignment         = Enum.TextXAlignment.Center;
				TextYAlignment         = Enum.TextYAlignment.Center;
			});
			if ProggyCleanFont then KLbl.FontFace = ProggyCleanFont end;
			KLbl.TextTruncate=Enum.TextTruncate.AtEnd
            local CancelListen,KeyPopup,Refresh=WireKey(KBtn,KLbl,function() return Key end,
                function(k) self.KeybindObj.SetKey(k) end,
                function() return BindMode end,function(m) self.KeybindObj.SetMode(m) end,
                function() return State end,SetState,true)
            self.KeybindPopup=KeyPopup
			local BindEntry = Library:RegisterKeybind({
				Name     = Name;
				Mode     = BindMode;
				GetMode  = function() return BindMode end;
				GetKey   = function() return Key end;
				GetState = function() return State end;
				SetState = function(V) if BindMode == "toggle" then SetState(V) end end;
				Toggle   = function() if BindMode == "toggle" then SetState(not State) end end;
				GetMenuVisible = function() return MenuVisible end;
				SetMenuVisible = function(V)
					MenuVisible = V == true;
					Library:NotifyKeybind();
				end;
			});
            KBtn.Destroying:Connect(function() Library:UnregisterKeybind(BindEntry) end)
			if BindMode == "always" then SetState(true) end;
			self._RightOffset = Off + KBoxW + 4;
			Lbl.Size = UDim2.new(1, -20 - self._RightOffset, 1, 0);
			self.Keybind        = KBtn;
			self.KeybindDisplay = KLbl;
			self.KeybindObj = {
				GetKey   = function() return Key end;
				GetState = function() return State end;
				GetMode  = function() return BindMode end;
                SetKey = function(value)
                    local k,ok=Keys.parse(value)
                    if not ok then return false end
                    CancelListen()
                    if Key==k then return true end
                    Key=k;Refresh()
                    if BindOnChanged then BindOnChanged(k) end
                    Library:NotifyKeybind()
                    return true
                end;
				SetMode = function(M)
					M = string.lower(tostring(M or "toggle"));
					if M ~= "toggle" and M ~= "hold" and M ~= "always" then return end;
                    if BindMode==M then return end
                    CancelListen()
                    local prior=BindMode
                    BindMode=M;BindEntry.Mode=M;boundMode=M
                    if M=='hold' or prior=='always' then SetState(false) end
                    if M=='always' then SetState(true) end
                    if BindOpts.OnModeChanged then BindOpts.OnModeChanged(M) end
                    Refresh();Library:NotifyKeybind()
				end;
				GetMenuVisible = function() return MenuVisible end;
				SetMenuVisible = function(V) BindEntry.SetMenuVisible(V) end;
				SetText = function(T)
					Name = tostring(T);
					Lbl.Text = Name;
					BindEntry.Name = Name;
					Library:NotifyKeybind();
				end;
			};
            Library.Options[BindFlag]={
                Save=function() return Keys.save(Key,BindMode) end,
                Load=function(data)
                    local k,ok=Keys.decode(data)
                    if not ok then return end
                    if typeof(data)=='table' and data.m then self.KeybindObj.SetMode(data.m) end
                    self.KeybindObj.SetKey(k)
                end,
            }
			return self;
		end;
		function Obj:AddColorpicker(CpOpts)
			CpOpts = typeof(CpOpts) == "table" and CpOpts or {};
			local Color    = typeof(CpOpts.Default) == "Color3" and CpOpts.Default or Color3.fromRGB(255,255,255);
			local Alpha    = tonumber(CpOpts.Alpha) or 1;
			local Callback = typeof(CpOpts.Callback) == "function" and CpOpts.Callback or function() end;
			self._Colors   = (self._Colors or 0) + 1;
			local Flag     = tostring(CpOpts.Flag or CpOpts.Pointer or ("_" .. Name .. "Color" .. self._Colors));
			local touch = IsMobilePlatform or UserInputService.TouchEnabled;
			local A         = math.clamp(Alpha, 0, 1);
			Library.Flags[Flag] = Color;
			Library:Log("Added color picker 0x0")
			local SwW, SwH = touch and 35 or 25, touch and 30 or 15;
			local Off = self._RightOffset or 0;
			local Swatch = Library:CreateInstance("TextButton", {
				Name             = "ToggleSwatch";
				Parent           = Row;
				AnchorPoint      = Vector2.new(1, 0.5);
				Position         = UDim2.new(1, -Off, 0.5, 0);
				Size             = UDim2.fromOffset(SwW, SwH);
				AutoButtonColor  = false;
				Text             = "";
				BackgroundColor3 = Color3.fromHex("000000");
				BorderSizePixel  = 0;
			});
			local SwInline = Library:CreateInstance("Frame", {
				Parent           = Swatch;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("292929");
				BorderSizePixel  = 0;
			});
			local SwHandle = Library:CreateInstance("Frame", {
				Parent           = SwInline;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromRGB(255, 255, 255);
				BorderSizePixel  = 0;
			});
			Library:CreateInstance("ImageLabel", {
				Parent                 = SwHandle;
				Size                   = UDim2.new(1, 0, 1, 0);
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				Image                  = "rbxassetid://18274452449";
				ScaleType              = Enum.ScaleType.Tile;
				TileSize               = UDim2.new(0, 6, 0, 6);
				ZIndex                 = 2;
			});
			local SwFill = Library:CreateInstance("Frame", {
				Parent                 = SwHandle;
				Size                   = UDim2.new(1, 0, 1, 0);
				BackgroundColor3       = Color;
				BackgroundTransparency = 1 - A;
				BorderSizePixel        = 0;
				ZIndex                 = 3;
			});
			Library:CreateInstance("UIGradient", {
				Parent   = SwFill;
				Rotation = 90;
				Color    = NewColorSequence({
					NewColorSequenceKeypoint(0, Color3.fromRGB(255, 255, 255));
					NewColorSequenceKeypoint(1, Color3.fromRGB(167, 167, 167));
				});
			});
			self._RightOffset = Off + SwW + 4;
			Lbl.Size = UDim2.new(1, -20 - self._RightOffset, 1, 0);
			SecRef:_AttachPicker(Row, Swatch, SwFill, Color, A, Callback, Flag, "TogglePicker");
			return self;
		end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Row.Visible = S end);
		end;
		return Obj;
	end;
function SecRef:Slider(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "Slider");
	local Min      = tonumber(Opts.Min) or 0;
	local Max      = tonumber(Opts.Max) or 100;
	if Min>Max then Min,Max=Max,Min end
	local digits=math.clamp(math.floor(tonumber(Opts.Decimals) or 0),0,8)
	local Step = tonumber(Opts.Step) or 10^(-digits);
	if Step <= 0 then Step = 1 end;
	local Suffix   = tostring(Opts.Suffix or "");
	local Decimals=digits
	if Opts.Decimals==nil then
		while Decimals<8 and math.abs(Step*10^Decimals-math.round(Step*10^Decimals))>1e-7 do Decimals+=1 end
	end
	local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
	local Flag     = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
	local Value    = math.clamp(tonumber(Opts.Default) or Min, Min, Max);
	local IncreaseNumber = tonumber(Opts.IncreaseNumber) or Step;
	Library.Flags[Flag] = Value;
	Library:Log("Added Slider Opts: "..Name,IncreaseNumber)
	local FieldHeight = LineH
	local StepW=TouchUI and 34 or 21
	local TrackH=TouchUI and 32 or 18
	local Container = Library:CreateInstance("Frame", {
Name                   = "Slider_" .. Name;
Parent                 = self.Body;
Size                   = UDim2.new(1, 0, 0, FieldHeight + TrackH);
BackgroundTransparency = 1;
BorderSizePixel        = 0;
	});
	local Lbl = Library:CreateInstance("TextLabel", {
Name                   = "Label";
Parent                 = Container;
Position               = UDim2.new(0, 0, 0, 0);
Size                   = UDim2.new(1, -76, 0, FieldHeight);
TextTruncate           = Enum.TextTruncate.AtEnd;
BackgroundTransparency = 1;
BorderSizePixel        = 0;
Text                   = Name;
TextColor3             = Color3.fromHex("FFFFFF");
TextSize               = 12;
TextXAlignment         = Enum.TextXAlignment.Left;
TextYAlignment         = Enum.TextYAlignment.Center;
	});
	local ValLbl = Library:CreateInstance("TextBox", {
Name                   = "Value";
Parent                 = Container;
AnchorPoint            = Vector2.new(1, 0);
Position               = UDim2.new(1, -2*StepW-4, 0, 0);
Size                   = UDim2.fromOffset(44, FieldHeight);
ClearTextOnFocus       = false;
MultiLine              = false;
TextEditable           = true;
Active                 = true;
ClipsDescendants       = true;
BackgroundColor3       = Color3.fromHex("242424");
BackgroundTransparency = 1;
BorderSizePixel        = 0;
TextColor3             = Color3.fromHex("B5B5B5");
TextSize               = 12;
TextXAlignment         = Enum.TextXAlignment.Right;
TextYAlignment         = Enum.TextYAlignment.Center;
Text                   = "";
	});
	if ProggyCleanFont then
Lbl.FontFace    = ProggyCleanFont;
ValLbl.FontFace = ProggyCleanFont;
	end;
	local ButtonContainer = Library:CreateInstance("Frame", {
Name                   = "ButtonContainer";
Parent                 = Container;
AnchorPoint            = Vector2.new(1, 0);
Position               = UDim2.new(1, 0, 0, 0);
Size                   = UDim2.fromOffset(2*StepW, FieldHeight);
BackgroundTransparency = 1;
BorderSizePixel        = 0;
	});
	Library:CreateInstance("UIListLayout", {
Parent        = ButtonContainer;
FillDirection = Enum.FillDirection.Horizontal;
SortOrder     = Enum.SortOrder.LayoutOrder;
Padding       = UDim.new(0, 0);
	});
	local MinusBtn = Library:CreateInstance("TextButton", {
Name                   = "MinusBtn";
Parent                 = ButtonContainer;
Size                   = UDim2.new(0, StepW, 1, 0);
BackgroundTransparency = 1;
BorderSizePixel        = 0;
AutoButtonColor        = false;
Text                   = "";
LayoutOrder            = 1;
	});
	local MinusLabel = Library:CreateInstance("TextLabel", {
Name                   = "Label";
Parent                 = MinusBtn;
Size                   = UDim2.new(1, 0, 1, 0);
BackgroundTransparency = 1;
Text                   = "−";
TextColor3             = Color3.fromHex("B5B5B5");
TextSize               = 12;
TextXAlignment         = Enum.TextXAlignment.Center;
TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then MinusLabel.FontFace = ProggyCleanFont end;
	local PlusBtn = Library:CreateInstance("TextButton", {
Name                   = "PlusBtn";
Parent                 = ButtonContainer;
Size                   = UDim2.new(0, StepW, 1, 0);
BackgroundTransparency = 1;
BorderSizePixel        = 0;
AutoButtonColor        = false;
Text                   = "";
LayoutOrder            = 2;
	});
	local PlusLabel = Library:CreateInstance("TextLabel", {
Name                   = "Label";
Parent                 = PlusBtn;
Size                   = UDim2.new(1, 0, 1, 0);
BackgroundTransparency = 1;
Text                   = "+";
TextColor3             = Color3.fromHex("B5B5B5");
TextSize               = 12;
TextXAlignment         = Enum.TextXAlignment.Center;
TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then PlusLabel.FontFace = ProggyCleanFont end;
	local Track = Library:CreateInstance("TextButton", {
Name             = "Track";
Parent           = Container;
AnchorPoint      = Vector2.new(0, 1);
Position         = UDim2.new(0, 0, 1, 0);
Size             = UDim2.new(1, 0, 0, TrackH);
BackgroundTransparency=1;
BackgroundColor3 = Color3.fromHex("000000");
BorderSizePixel  = 0;
AutoButtonColor  = false;
Text             = "";
	});
	local Rail=Library:CreateInstance('Frame',{Parent=Track,BackgroundColor3=Color3.fromHex('000000'),
		BorderSizePixel=0,Position=UDim2.new(0,0,0.5,-6),Size=UDim2.new(1,0,0,12)})
	local TrackGray = Library:CreateInstance("Frame", {
Parent           = Rail;
Position         = UDim2.new(0, 1, 0, 1);
Size             = UDim2.new(1, -2, 1, -2);
BackgroundColor3 = Color3.fromHex("464646");
BorderSizePixel  = 0;
	});
	local TrackInside = Library:CreateInstance("Frame", {
Parent           = TrackGray;
Position         = UDim2.new(0, 1, 0, 1);
Size             = UDim2.new(1, -2, 1, -2);
BackgroundColor3 = Color3.fromHex("111111");
BorderSizePixel  = 0;
	});
	local Fill = Library:CreateInstance("Frame", {
Name             = "Fill";
Parent           = TrackInside;
Position         = UDim2.new(0, 1, 0, 1);
Size             = UDim2.new(0, 0, 1, -2);
BackgroundColor3 = Color3.fromHex("FFFFFF");
BorderSizePixel  = 0;
	});
	Library:RegisterAccent(Fill);
	local Editing = false;
	local InitialText = "";
	
	local function NumberText(V)
		if Decimals > 0 then return string.format("%." .. Decimals .. "f", V) end;
		return tostring(math.round(V));
	end;
	local function FieldWidth(Text, InEdit)
		local Width = math.clamp((utf8.len(Text) or #Text) * 7 + 8, InEdit and 64 or (IsMobilePlatform and 46 or 36), 104);
		ValLbl.Size = UDim2.fromOffset(Width, FieldHeight);
		Lbl.Size = UDim2.new(1, -Width - 2*StepW - 8, 0, FieldHeight);
	end;
	local function Ratio()
		return Max > Min and (Value - Min) / (Max - Min) or 0;
	end;
    local firstFill=true
    local function fill()
        local instant=firstFill or not Library:IsEffectivelyVisible(Track)
        firstFill=false
        Library:_FollowFill(Fill,Ratio(),instant)
    end
	local function Render()
		fill()
		if Editing then return end;
		local Display = NumberText(Value) .. Suffix;
		ValLbl.Text = Display;
		FieldWidth(Display, false);
	end;
	Render();
	Library:OnAccent(function(c) if ValLbl.Parent and not Editing then ValLbl.TextColor3=c end end)
    local function EndEdit()
		Editing = false;
		ValLbl.BackgroundTransparency = 1;
		ValLbl.TextColor3 = Library.Accent;
	end;
	local function SetVal(V, Fire)
		-- A drag or a configuration update supersedes an unfinished edit.
		if Editing then
			EndEdit();
			if ValLbl:IsFocused() then ValLbl:ReleaseFocus(false) end;
		end;
		if V~=V or math.abs(V)==math.huge then Render(); return end
		V = V>=Max and Max or math.clamp(math.floor((V - Min) / Step + 0.5) * Step + Min, Min, Max);
		if V==Value or math.abs(V-Value)<Step*1e-8 and V~=Min and V~=Max then Render(); return end;
		Value = V;
		Library.Flags[Flag] = Value;
		Render();
		if Fire ~= false then Callback(Value) end;
	end;
	local function ParseNumber(Text)
		Text = Text:match("^%s*(.-)%s*$");
		if Suffix ~= "" and Text:sub(-#Suffix) == Suffix then
			Text = Text:sub(1, -#Suffix - 1):gsub("%s+$", "");
		end;
		Text = Text:gsub(",", "."):gsub("−", "-");
		if not Text:match("^[+-]?%d*%.?%d*$") then return nil end;
		local N = tonumber(Text);
		if N and N == N and math.abs(N) < math.huge then return math.clamp(N, Min, Max) end;
		return nil;
	end;
	Library:Connection(ValLbl.Focused, function()
		if Editing then return end;
		Editing = true;
		InitialText = NumberText(Value);
		ValLbl.Text = InitialText;
		FieldWidth(InitialText, true);
		ValLbl.BackgroundTransparency = 0;
		ValLbl.TextColor3 = Color3.fromHex("FFFFFF");
		task.defer(function()
			if Editing and ValLbl.Parent and ValLbl:IsFocused() and ValLbl.Text == InitialText then
				ValLbl.CursorPosition = #InitialText + 1;
				ValLbl.SelectionStart = 1;
			end;
		end);
	end);
	Library:Connection(ValLbl.FocusLost, function(_, Input)
		if not Editing then return end;
		local Text = ValLbl.Text;
		EndEdit();
		local Cancelled = Input and Input.KeyCode == Enum.KeyCode.Escape;
		if not Cancelled and not Library.Unloaded and Text ~= InitialText then
			local N = ParseNumber(Text);
			if N then SetVal(N); return end;
		end;
		Render();
	end);
	EditKeys(ValLbl,function() ValLbl.Text=InitialText end)
	local function UpdateFromInput(Px)
local AbsX, AbsW = Track.AbsolutePosition.X, Track.AbsoluteSize.X;
if AbsW <= 0 then return end;
local T = math.clamp((Px - AbsX) / AbsW, 0, 1);
SetVal(Min + T * (Max - Min));
	end;
	Track.InputBegan:Connect(function(i)
		local mouse=i.UserInputType==UT.MouseButton1
		if not (mouse or i.UserInputType==UT.Touch) or Library._ControlGesture or not Live(Track) then return end
		local x,y=Library:_Point(i)
		local scroll=Track:FindFirstAncestorOfClass('ScrollingFrame')
		local originalY=Track.AbsolutePosition.Y
		local dragging,vertical,locked=mouse,false,false
		local function move(v,last)
			if vertical then return end
			local a,b=Library:_Point(v)
			if not dragging then
				local dx,dy=math.abs(a-x),math.abs(b-y)
				if math.abs(Track.AbsolutePosition.Y-originalY)>5 or (dy>=7 and dy*1.2>=dx) then vertical=true; return end
				if dx<7 then
					if last and Inside(Track,a,b) then UpdateFromInput(a) end
					return
				end
				dragging=true
				if not last and scroll and scroll.ScrollingEnabled~=false then
					locked=true; scroll.ScrollingEnabled=false
				end
			end
			UpdateFromInput(a)
		end
		local function done(v,cancel)
			if locked and scroll.Parent then scroll.ScrollingEnabled=true end
			locked=false
			if not mouse and not cancel and Live(Track) then move(v,true) end
		end
		Pointer(Track,i,move,done)
		if mouse then UpdateFromInput(x) end
	end)
	local function abort()
		local g=Library._ControlGesture
		if g and g.btn==Track then Library._ControlGesture=nil; g.done(nil,true) end
	end
	Track.Destroying:Connect(abort)
	Container:GetPropertyChangedSignal('Visible'):Connect(abort)
	Tap(MinusBtn,function() SetVal(Value-IncreaseNumber) end)
	Tap(PlusBtn,function() SetVal(Value+IncreaseNumber) end)
	if Opts.Tooltip then Library:Tooltip(Container, Opts.Tooltip) end;
	if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
Opts.Dependency:OnChange(function(S) Container.Visible = S end);
	end;
	local Obj = { Container = Container, Track = Track, Fill = Fill, ValueBox = ValLbl };
	function Obj:Get() return Value end;
	function Obj:Set(V) SetVal(tonumber(V) or Value) end;
    if Flag=='MobileUIScale' then
        function Obj:_SyncScale(n) if Value~=n then SetVal(n,false) end end
    end
	Library.Options[Flag] = {
		Save = function() return Value end;
		Load = function(Data) SetVal(tonumber(Data) or Value) end;
	};
	return Obj;
end;
	function SecRef:Button(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "Button");
		local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local Row = Library:CreateInstance("Frame", {
			Name                   = "ButtonRow_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, TouchUI and 36 or 26);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		Library:CreateInstance("UIListLayout", {
			Parent        = Row;
			FillDirection = Enum.FillDirection.Horizontal;
			SortOrder     = Enum.SortOrder.LayoutOrder;
			Padding       = UDim.new(0, 4);
		});
		local Buttons = {};
		local function Resize()
			local N = #Buttons;
			if N == 0 then return end;
			local Gap = 4 * (N - 1);
			for _, B in Buttons do
				B.Btn.Size = UDim2.new(1 / N, -(Gap / N), 1, 0);
			end;
		end;
		local function MakeBtn(BtnName, BtnCB, Confirm)
			local Btn = Library:CreateInstance("TextButton", {
				Name                   = "Btn_" .. BtnName;
				Parent                 = Row;
				BackgroundColor3       = Color3.fromHex("000000");
				BorderSizePixel        = 0;
				AutoButtonColor        = false;
				Text                   = "";
				LayoutOrder            = #Buttons + 1;
			});
			local BGray = Library:CreateInstance("Frame", {
				Parent           = Btn;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("464646");
				BorderSizePixel  = 0;
			});
			local BInside = Library:CreateInstance("Frame", {
				Parent           = BGray;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("FFFFFF");
				BorderSizePixel  = 0;
			});
			Library:CreateInstance("UIGradient", {
				Parent   = BInside;
				Rotation = 90;
				Color    = NewColorSequence({
					NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
					NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
				});
			});
			local Lbl = Library:CreateInstance("TextLabel", {
				Name                   = "Label";
				Parent                 = BInside;
				Size                   = UDim2.new(1, 0, 1, 0);
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				Text                   = BtnName;
				TextColor3             = Color3.fromHex("FFFFFF");
				TextSize               = 12;
				TextXAlignment         = Enum.TextXAlignment.Center;
				TextYAlignment         = Enum.TextYAlignment.Center;
			});
			Lbl.TextTruncate=Enum.TextTruncate.AtEnd
			if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
			local ClickIn  = TweenInfo.new(0.1,  Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
			local ClickOut = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
            local function FlashBg()
                if Library._ReduceAnimations then return end
                Library:_Motion(BInside,0.085,{BackgroundColor3=Color3.fromHex('999999')},function()
                    Library:_Motion(BInside,0.22,{BackgroundColor3=Color3.fromHex('FFFFFF')})
                end)
            end
			if Confirm then
				local Confirming = false;
				local Token      = 0;
				Tap(Btn,function()
					if Confirming then
						Confirming = false;
						Token = Token + 1;
						Lbl.Text = BtnName;
						Library:Tween(Lbl, ClickOut, { TextColor3 = Color3.fromHex("FFFFFF") }):Play();
						FlashBg();
						BtnCB();
					else
						Confirming = true;
						Token = Token + 1;
						local Mine = Token;
						Lbl.Text = "Confirm?";
						Library:Tween(Lbl, ClickIn, { TextColor3 = Library.Accent:Lerp(Color3.new(0,0,0),0.21) }):Play();
						task.delay(3, function()
							if Token == Mine and Btn.Parent and not Library.Unloaded then
								Confirming = false;
								Lbl.Text = BtnName;
								Library:Tween(Lbl, ClickOut, { TextColor3 = Color3.fromHex("FFFFFF") }):Play();
							end;
						end);
					end;
				end);
			else
				Tap(Btn,function()
					FlashBg();
					Library:Tween(Lbl, ClickIn, { TextColor3 = Library.Accent:Lerp(Color3.new(0,0,0),0.21) }):Play();
					task.delay(ClickIn.Time, function()
					if Library.Unloaded or not Btn.Parent then return end
						Library:Tween(Lbl, ClickOut, { TextColor3 = Color3.fromHex("FFFFFF") }):Play();
					end);
					BtnCB();
				end);
			end;
			local BRef = { Btn = Btn, Label = Lbl };
			table.insert(Buttons, BRef);
			Resize();
			return BRef;
		end;
		MakeBtn(Name, Callback, Opts.Confirm);
		if Opts.Tooltip then Library:Tooltip(Row, Opts.Tooltip) end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Row.Visible = S end);
		end;
		local Obj = { Container = Row };
		function Obj:Button(MoreOpts)
			MoreOpts = typeof(MoreOpts) == "table" and MoreOpts or {};
			local N = tostring(MoreOpts.Name or MoreOpts.Title or MoreOpts.Text or "Button");
			local CB = typeof(MoreOpts.Callback) == "function" and MoreOpts.Callback or function() end;
			MakeBtn(N, CB, MoreOpts.Confirm);
			return self;
		end;
		return Obj;
	end;
	function SecRef:Colorpicker(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "Color");
		local Color    = typeof(Opts.Default) == "Color3" and Opts.Default or Color3.fromRGB(255, 255, 255);
		local Alpha    = tonumber(Opts.Alpha) or 1;
		local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local Flag     = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
		local touch = IsMobilePlatform or UserInputService.TouchEnabled;
		local A        = math.clamp(Alpha, 0, 1);
		local Row = Library:CreateInstance("Frame", {
			Name                   = "Colorpicker_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, touch and 36 or 21);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Lbl = Library:CreateInstance("TextLabel", {
			Name                   = "Label";
			Parent                 = Row;
			AnchorPoint            = Vector2.new(0, 0.5);
			Position               = UDim2.new(0, 0, 0.5, 0);
			Size                   = UDim2.new(1, touch and -44 or -32, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			Text                   = Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		local Swatch = Library:CreateInstance("TextButton", {
			Name             = "Swatch";
			Parent           = Row;
			AnchorPoint      = Vector2.new(1, 0.5);
			Position         = UDim2.new(1, 0, 0.5, 0);
			Size             = UDim2.fromOffset(touch and 38 or 27, touch and 30 or 15);
			AutoButtonColor  = false;
			Text             = "";
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
		});
		local SwatchInline = Library:CreateInstance("Frame", {
			Name             = "Inline";
			Parent           = Swatch;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("292929");
			BorderSizePixel  = 0;
		});
		local SwatchHandle = Library:CreateInstance("Frame", {
			Name             = "Handle";
			Parent           = SwatchInline;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			BorderSizePixel  = 0;
		});
		Library:CreateInstance("ImageLabel", {
			Name             = "Checkers";
			Parent           = SwatchHandle;
			Size             = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel  = 0;
			Image            = "rbxassetid://18274452449";
			ScaleType        = Enum.ScaleType.Tile;
			TileSize         = UDim2.new(0, 6, 0, 6);
			ZIndex           = 2;
		});
		local SwatchFill = Library:CreateInstance("Frame", {
			Name                   = "Fill";
			Parent                 = SwatchHandle;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundColor3       = Color;
			BackgroundTransparency = 1 - A;
			BorderSizePixel        = 0;
			ZIndex                 = 3;
		});
		Library:CreateInstance("UIGradient", {
			Parent   = SwatchFill;
			Rotation = 90;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromRGB(255, 255, 255));
				NewColorSequenceKeypoint(1, Color3.fromRGB(167, 167, 167));
			});
		});
		if Opts.Tooltip then Library:Tooltip(Row, Opts.Tooltip) end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Row.Visible = S end);
		end;
		return SecRef:_AttachPicker(Row, Swatch, SwatchFill, Color, A, Callback, Flag, "Picker_" .. Name);
	end;
	function SecRef:_AttachPicker(Row, Swatch, SwatchFill, Color, A, Callback, Flag, title)
		local H, S, V = Color3.toHSV(Color);
		local touch = IsMobilePlatform or UserInputService.TouchEnabled;
		local W, Hgt = touch and 274 or 218, touch and 304 or 248;
		local connections = {};
		local function track(signal, fn)
			table.insert(connections, Library:Connection(signal, fn));
		end;
		local PickerHolder = Library:CreateInstance("CanvasGroup", {
			Name              = title; Active = true;
			Parent            = Host.Gui;
			Size              = UDim2.fromOffset(W, Hgt);
			BackgroundColor3  = Color3.fromHex("111111");
			BorderSizePixel   = 0;
			Visible           = false;
			GroupTransparency = 1;
			ZIndex            = 50;
		});
		local PickerOuterStroke = Library:CreateInstance("UIStroke", {
			Parent          = PickerHolder;
			Color           = Color3.fromHex("000000");
			Thickness       = 1;
			Transparency    = 1;
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		});
		local PickerInner = Library:CreateInstance("Frame", {
			Name                   = "InnerOutline";
			Parent                 = PickerHolder;
			Position               = UDim2.new(0, 1, 0, 1);
			Size                   = UDim2.new(1, -2, 1, -2);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			ZIndex                 = 51;
		});
		local PickerInnerStroke = Library:CreateInstance("UIStroke", {
			Parent          = PickerInner;
			Color           = Color3.fromHex("464646");
			Thickness       = 1;
			Transparency    = 1;
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		});
		local PickerBody = Library:CreateInstance("Frame", {
			Name                   = "Body";
			Parent                 = PickerHolder;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			ZIndex                 = 52;
		});
		Library:CreateInstance("UIPadding", {
			Parent        = PickerBody;
			PaddingTop    = UDim.new(0, 8);
			PaddingBottom = UDim.new(0, 8);
			PaddingLeft   = UDim.new(0, 8);
			PaddingRight  = UDim.new(0, 8);
		});
		local MainBg = Library:CreateInstance("Frame", {
			Name                   = "Main";
			Parent                 = PickerBody;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			ZIndex                 = 53;
		});
		local TabBar = Library:CreateInstance("Frame", {
			Name                   = "TabBar";
			Parent                 = MainBg;
			Position               = UDim2.new(0, 0, 0, 0);
			Size                   = UDim2.new(1, 0, 0, 20);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			ZIndex                 = 54;
		});
		local CpInactiveSeq = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("222222"));
			NewColorSequenceKeypoint(1, Color3.fromHex("141414"));
		});
		local CpActiveSeq = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("151515"));
		});
		local CpAnimInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out);
		local CpInactiveA, CpInactiveB = Color3.fromHex("222222"), Color3.fromHex("141414");
		local CpActiveA,   CpActiveB   = Color3.fromHex("161616"), Color3.fromHex("151515");
		local CpOutlineNames = { "TopBlack", "TopGray", "BottomBlack", "BottomGray", "LeftBlack", "LeftGray", "RightBlack", "RightGray" };
		local ColorPage, AnimationsPanel;
		local CpTabToken = 0;
		local TabButtons = {};
		local function MakeCpTab(Name, Idx, Total)
			local Btn = Library:CreateInstance("TextButton", {
				Name                   = "Tab_" .. Name;
				Parent                 = TabBar;
				Size                   = UDim2.new(1 / Total, 0, 1, 0);
				Position               = UDim2.new((Idx - 1) / Total, 0, 0, 0);
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				AutoButtonColor        = false;
				Text                   = "";
			});
			local Bg = Library:CreateInstance("Frame", {
				Name             = "Bg";
				Parent           = Btn;
				Size             = UDim2.new(1, 0, 1, 0);
				BackgroundColor3 = Color3.fromHex("FFFFFF");
				BorderSizePixel  = 0;
			});
			local BgGrad = Library:CreateInstance("UIGradient", {
				Parent   = Bg;
				Rotation = 90;
				Color    = CpInactiveSeq;
			});
			local function MakePiece(Anchor, Pos, Sz, Color, ZIdx)
				return Library:CreateInstance("Frame", {
					Parent                 = Bg;
					AnchorPoint            = Anchor;
					Position               = Pos;
					Size                   = Sz;
					BackgroundColor3       = Color3.fromHex(Color);
					BorderSizePixel        = 0;
					BackgroundTransparency = 1;
					ZIndex                 = ZIdx;
				});
			end;
			local TopBlack    = MakePiece(Vector2.new(0, 0), UDim2.new(0, 0, 0, 0),  UDim2.new(1, 0, 0, 1),  "000000", 4);
			local TopGray     = MakePiece(Vector2.new(0, 0), UDim2.new(0, 1, 0, 1),  UDim2.new(1, -2, 0, 1), "464646", 4);
			local BottomBlack = MakePiece(Vector2.new(0, 1), UDim2.new(0, 0, 1, 0),  UDim2.new(1, 0, 0, 1),  "000000", 4);
			local BottomGray  = MakePiece(Vector2.new(0, 1), UDim2.new(0, 1, 1, -1), UDim2.new(1, -2, 0, 1), "464646", 4);
			local LeftBlack   = MakePiece(Vector2.new(0, 0), UDim2.new(0, 0, 0, 0),  UDim2.new(0, 1, 1, 0),  "000000", 3);
			local LeftGray    = MakePiece(Vector2.new(0, 0), UDim2.new(0, 1, 0, 1),  UDim2.new(0, 1, 1, -2), "464646", 3);
			local RightBlack  = MakePiece(Vector2.new(1, 0), UDim2.new(1, 0, 0, 0),  UDim2.new(0, 1, 1, 0),  "000000", 3);
			local RightGray   = MakePiece(Vector2.new(1, 0), UDim2.new(1, -1, 0, 1), UDim2.new(0, 1, 1, -2), "464646", 3);
			local TopGradient = Library:CreateInstance("Frame", {
				Parent                 = Bg;
				AnchorPoint            = Vector2.new(0, 0);
				Position               = UDim2.new(0, 0, 0, 0);
				Size                   = UDim2.new(1, 0, 0, 1);
				BackgroundColor3       = Color3.fromHex("FFFFFF");
				BorderSizePixel        = 0;
				BackgroundTransparency = 1;
				ZIndex                 = 5;
			});
			local Grad = Library:CreateInstance("UIGradient", { Parent = TopGradient; Rotation = 0 });
			Library:RegisterAccentGradient(Grad);
			local Lbl = Library:CreateInstance("TextLabel", {
				Name                   = "Label";
				Parent                 = Bg;
				Size                   = UDim2.new(1, 0, 1, 0);
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				Text                   = Name;
				TextSize               = 12;
				TextColor3             = Color3.fromHex("FFFFFF");
				TextXAlignment         = Enum.TextXAlignment.Center;
				TextYAlignment         = Enum.TextYAlignment.Center;
				ZIndex                 = 6;
			});
			if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
			local Entry = {
				Btn = Btn, Bg = Bg, Lbl = Lbl, BgGrad = BgGrad, TopGradient = TopGradient;
				TopBlack = TopBlack, TopGray = TopGray;
				BottomBlack = BottomBlack, BottomGray = BottomGray;
				LeftBlack = LeftBlack, LeftGray = LeftGray;
				RightBlack = RightBlack, RightGray = RightGray;
				GradT = 0; GradTarget = 0;
			};
			local function ApplyGrad()
				BgGrad.Color = NewColorSequence({
					NewColorSequenceKeypoint(0, CpInactiveA:Lerp(CpActiveA, Entry.GradT));
					NewColorSequenceKeypoint(1, CpInactiveB:Lerp(CpActiveB, Entry.GradT));
				});
			end;
			ApplyGrad();
			track(RunService.Heartbeat, function(Dt)
				if math.abs(Entry.GradTarget - Entry.GradT) < 0.001 then
					if Entry.GradT ~= Entry.GradTarget then
						Entry.GradT = Entry.GradTarget;
						ApplyGrad();
					end;
					return;
				end;
				Entry.GradT = Entry.GradT + (Entry.GradTarget - Entry.GradT) * (1 - math.exp(-Dt * 16));
				ApplyGrad();
			end);
			table.insert(TabButtons, Entry);
			return Btn;
		end;
		local ColorTabBtn = MakeCpTab("Color", 1, 2);
		local AnimationsTabBtn = MakeCpTab("Animations", 2, 2);
		local activeTab = 1;
		local function SetCpTab(I)
			activeTab = I;
			for i, T in TabButtons do
				if i == I then
					T.GradTarget = 1;
					Library:Tween(T.TopGradient, CpAnimInfo, { BackgroundTransparency = 0 }):Play();
					for _, N in CpOutlineNames do
						Library:Tween(T[N], CpAnimInfo, { BackgroundTransparency = 1 }):Play();
					end;
				else
					T.GradTarget = 0;
					Library:Tween(T.TopGradient, CpAnimInfo, { BackgroundTransparency = 1 }):Play();
					for _, N in CpOutlineNames do
						Library:Tween(T[N], CpAnimInfo, { BackgroundTransparency = 0 }):Play();
					end;
				end;
			end;
			if ColorPage and AnimationsPanel then
				CpTabToken = CpTabToken + 1;
				local Mine = CpTabToken;
				ColorPage.Visible       = true;
				AnimationsPanel.Visible = true;
				if I == 1 then
					Library:Tween(ColorPage,       CpAnimInfo, { GroupTransparency = 0 }):Play();
					Library:Tween(AnimationsPanel, CpAnimInfo, { GroupTransparency = 1 }):Play();
				else
					Library:Tween(ColorPage,       CpAnimInfo, { GroupTransparency = 1 }):Play();
					Library:Tween(AnimationsPanel, CpAnimInfo, { GroupTransparency = 0 }):Play();
				end;
				task.delay(CpAnimInfo.Time, function()
					if CpTabToken ~= Mine or not PickerHolder.Parent then return end;
					if I == 1 then AnimationsPanel.Visible = false end;
					if I == 2 then ColorPage.Visible = false end;
				end);
			end;
		end;
		SetCpTab(1);
		ColorPage = Library:CreateInstance("CanvasGroup", {
			Name                   = "ColorPage";
			Parent                 = MainBg;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			GroupTransparency      = 0;
			ZIndex                 = 54;
		});
		AnimationsPanel = Library:CreateInstance("CanvasGroup", {
			Name              = "AnimationsPanel";
			Parent            = MainBg;
			Position          = UDim2.new(0, 0, 0, touch and 38 or 28);
			Size              = UDim2.new(1, 0, 1, touch and -38 or -28);
			BackgroundColor3  = Color3.fromHex("111111");
			BorderSizePixel   = 0;
			Visible           = false;
			GroupTransparency = 1;
			ZIndex            = 55;
		});
		local Mode  = "Solid";
		local Speed = 50;
		local function FontIt(L) if ProggyCleanFont then L.FontFace = ProggyCleanFont end end;
		local function AnimLbl(Text, Y)
			local L = Library:CreateInstance("TextLabel", {
				Parent                 = AnimationsPanel;
				Position               = UDim2.new(0, 0, 0, Y);
				Size                   = UDim2.new(1, 0, 0, 12);
				BackgroundTransparency = 1;
				Text                   = Text;
				TextColor3             = Color3.fromHex("FFFFFF");
				TextSize               = 12;
				TextXAlignment         = Enum.TextXAlignment.Left;
			});
			FontIt(L);
			return L;
		end;
		AnimLbl("Mode", 0);
		local ModeBox = Library:CreateInstance("TextButton", {
			Parent           = AnimationsPanel;
			Position         = UDim2.new(0, 0, 0, 14);
			Size             = UDim2.new(1, 0, 0, 21);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
		});
		Library:CreateInstance("Frame", {
			Parent           = ModeBox;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		local ModeInside = Library:CreateInstance("Frame", {
			Parent           = ModeBox:FindFirstChildOfClass("Frame");
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		Library:CreateInstance("UIGradient", {
			Parent   = ModeInside;
			Rotation = 90;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
				NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
			});
		});
		local ModeVal = Library:CreateInstance("TextLabel", {
			Parent                 = ModeInside;
			Position               = UDim2.new(0, 4, 0, 0);
			Size                   = UDim2.new(1, -14, 1, 0);
			BackgroundTransparency = 1;
			Text                   = Mode;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		}); FontIt(ModeVal);
		local ModeArrow = Library:CreateInstance("Frame", {
			Parent                 = ModeInside;
			AnchorPoint            = Vector2.new(1, 0.5);
			Position               = UDim2.new(1, -4, 0.5, 0);
			Size                   = UDim2.fromOffset(7, 7);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		Library:CreateInstance("Frame", {
			Parent           = ModeArrow;
			AnchorPoint      = Vector2.new(0.5, 0.5);
			Position         = UDim2.new(0.5, 0, 0.5, 0);
			Size             = UDim2.fromOffset(7, 1);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		local ModeArrowV = Library:CreateInstance("Frame", {
			Parent           = ModeArrow;
			AnchorPoint      = Vector2.new(0.5, 0.5);
			Position         = UDim2.new(0.5, 0, 0.5, 0);
			Size             = UDim2.fromOffset(1, 7);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		local function SetModeArrow(Plus) ModeArrowV.Visible = Plus end;
		local ModePopup = Library:CreateInstance("CanvasGroup", {
			Parent            = AnimationsPanel;
			Position          = UDim2.new(0, 0, 0, 36);
			Size              = UDim2.new(1, 0, 0, 44);
			BackgroundColor3  = Color3.fromHex("000000");
			BorderSizePixel   = 0;
			Visible           = false;
			GroupTransparency = 1;
			ZIndex            = 60;
		});
		local ModePopupGray = Library:CreateInstance("Frame", {
			Parent           = ModePopup;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
			ZIndex           = 60;
		});
		local ModePopupInside = Library:CreateInstance("Frame", {
			Parent           = ModePopupGray;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("111111");
			BorderSizePixel  = 0;
			ZIndex           = 61;
		});
		Library:CreateInstance("UIListLayout", {
			Parent        = ModePopupInside;
			FillDirection = Enum.FillDirection.Vertical;
			SortOrder     = Enum.SortOrder.LayoutOrder;
			Padding       = UDim.new(0, 0);
		});
		local ModeOptionBtns = {};
		local function RefreshModeOpts()
			for N, B in ModeOptionBtns do
				B.TextColor3 = (N == Mode) and Library.Accent or Color3.fromHex("ADADAD");
			end;
		end;
		Library:OnAccent(RefreshModeOpts);
		local ModePopupOpen = false;
		local ModePopupToken = 0;
		local ModePopupInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out);
		local ModePopupBaseY = 36;
		local ModePopupSlide = 6;
		local function CloseModePopup()
			if not ModePopupOpen then return end;
			ModePopupOpen = false;
			ModePopupToken = ModePopupToken + 1;
			local Mine = ModePopupToken;
			SetModeArrow(true);
			Library:Tween(ModePopup, ModePopupInfo, {
				GroupTransparency = 1;
				Position          = UDim2.new(0, 0, 0, ModePopupBaseY - ModePopupSlide);
			}):Play();
			task.delay(ModePopupInfo.Time, function()
				if ModePopupToken == Mine and PickerHolder.Parent then ModePopup.Visible = false end;
			end);
		end;
		local function OpenModePopup()
			if ModePopupOpen then return end;
			ModePopupOpen = true;
			ModePopupToken = ModePopupToken + 1;
			SetModeArrow(false);
			ModePopup.GroupTransparency = 1;
			ModePopup.Position          = UDim2.new(0, 0, 0, ModePopupBaseY - ModePopupSlide);
			ModePopup.Visible           = true;
			Library:Tween(ModePopup, ModePopupInfo, {
				GroupTransparency = 0;
				Position          = UDim2.new(0, 0, 0, ModePopupBaseY);
			}):Play();
		end;
		local function AddModeOpt(Name, Idx)
			local Btn = Library:CreateInstance("TextButton", {
				Parent                 = ModePopupInside;
				Size                   = UDim2.new(1, 0, 0, 14);
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				AutoButtonColor        = false;
				Text                   = Name;
				TextColor3             = (Name == Mode) and Library.Accent or Color3.fromHex("ADADAD");
				TextSize               = 12;
				TextXAlignment         = Enum.TextXAlignment.Left;
				LayoutOrder            = Idx;
				ZIndex                 = 62;
			});
			Library:CreateInstance("UIPadding", { Parent = Btn; PaddingLeft = UDim.new(0, 5) });
			FontIt(Btn);
			ModeOptionBtns[Name] = Btn;
			Btn.Activated:Connect(function()
				Mode = Name;
				ModeVal.Text = Mode;
				RefreshModeOpts();
				CloseModePopup();
			end);
		end;
		AddModeOpt("Solid",   1);
		AddModeOpt("Rainbow", 2);
		AddModeOpt("Fading",  3);
		ModeBox.Activated:Connect(function()
			if ModePopupOpen then CloseModePopup() else OpenModePopup() end;
		end);
		AnimLbl("Speed", touch and 56 or 42);
		local SpeedVal = Library:CreateInstance("TextLabel", {
			Parent                 = AnimationsPanel;
			AnchorPoint            = Vector2.new(1, 0);
			Position               = UDim2.new(1, 0, 0, touch and 56 or 42);
			Size                   = UDim2.new(0, 40, 0, 12);
			BackgroundTransparency = 1;
			Text                   = "50%";
			TextColor3             = Color3.fromHex("B5B5B5");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Right;
		}); FontIt(SpeedVal);
		local SpTrack = Library:CreateInstance("TextButton", {
			Parent           = AnimationsPanel;
			Position         = UDim2.new(0, 0, 0, touch and 74 or 58);
			Size             = UDim2.new(1, 0, 0, 10);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
		});
		local SpGray = Library:CreateInstance("Frame", {
			Parent = SpTrack; Position = UDim2.new(0, 1, 0, 1);
			Size = UDim2.new(1, -2, 1, -2); BackgroundColor3 = Color3.fromHex("464646"); BorderSizePixel = 0;
		});
		local SpInside = Library:CreateInstance("Frame", {
			Parent = SpGray; Position = UDim2.new(0, 1, 0, 1);
			Size = UDim2.new(1, -2, 1, -2); BackgroundColor3 = Color3.fromHex("111111"); BorderSizePixel = 0;
		});
		local SpFill = Library:CreateInstance("Frame", {
			Parent           = SpInside;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(0.5, -2, 1, -2);
			BackgroundColor3 = Library.Accent;
			BorderSizePixel  = 0;
		});
		Library:RegisterAccent(SpFill);
		SpTrack.Name = "SpeedTrack"; SpeedVal.Name = "SpeedValue";
		ModeBox.Name = "ModeBox"; ModePopup.Name = "ModePopup";
		SpFill.Position = UDim2.fromOffset(0, 1);
		SpFill.Size = UDim2.new(0.5, 0, 1, -2);
		if touch then
			ModeBox.Size = UDim2.new(1, 0, 0, 32);
			ModePopupBaseY = 48;
			ModePopup.Size = UDim2.new(1, 0, 0, 106);
			for _, b in ModeOptionBtns do b.Size = UDim2.new(1, 0, 0, 34) end;
			SpTrack.Size = UDim2.new(1, 0, 0, 28);
		else
			ModePopup.Size = UDim2.new(1, 0, 0, 46);
		end;
		local SpVisualT = 0.5;
		local SpTargetT = 0.5;
		track(RunService.Heartbeat, function(Dt)
			if math.abs(SpTargetT - SpVisualT) < 0.001 then return end;
			local Alpha = 1 - math.exp(-Dt * 14);
			SpVisualT = SpVisualT + (SpTargetT - SpVisualT) * Alpha;
			SpFill.Size = UDim2.new(SpVisualT, 0, 1, -2);
		end);
		local SatValArea = Library:CreateInstance("Frame", {
			Name             = "SatVal";
			Parent           = ColorPage;
			Position         = UDim2.new(0, 0, 0, touch and 38 or 26);
			Size             = UDim2.new(1, touch and -64 or -30, 1, touch and -106 or -68);
			BackgroundColor3 = Color3.fromRGB(255, 0, 0);
			BorderSizePixel  = 0;
			ZIndex           = 55;
		});
		Library:CreateInstance("UIStroke", {
			Parent          = SatValArea;
			Color           = Color3.fromHex("000000");
			Thickness       = 1;
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		});
		local SatLayer = Library:CreateInstance("TextButton", {
			Name             = "Sat";
			Parent           = SatValArea;
			Size             = UDim2.new(1, 0, 1, 0);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
			ZIndex           = 56;
		});
		Library:CreateInstance("UIGradient", {
			Parent       = SatLayer;
			Rotation     = 270;
			Transparency = NewNumberSequence({
				NewNumberSequenceKeypoint(0, 0);
				NewNumberSequenceKeypoint(1, 1);
			});
			Color = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromRGB(0, 0, 0));
				NewColorSequenceKeypoint(1, Color3.fromRGB(0, 0, 0));
			});
		});
		local ValLayer = Library:CreateInstance("TextButton", {
			Name             = "Val";
			Parent           = SatValArea;
			Size             = UDim2.new(1, 0, 1, 0);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
			ZIndex           = 57;
		});
		Library:CreateInstance("UIGradient", {
			Parent       = ValLayer;
			Transparency = NewNumberSequence({
				NewNumberSequenceKeypoint(0, 0);
				NewNumberSequenceKeypoint(1, 1);
			});
		});
		-- Composite white-to-hue first and value (black) on top, not the reverse.
		SatLayer.ZIndex, ValLayer.ZIndex = 57, 56;
		local SatValMarker = Library:CreateInstance("Frame", {
			Name             = "Marker";
			Parent           = SatValArea;
			Size             = UDim2.new(0, 2, 0, 2);
			BorderSizePixel  = 1;
			BorderColor3     = Color3.fromRGB(0, 0, 0);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			ZIndex           = 58;
		});
		local HueArea = Library:CreateInstance("TextButton", {
			Name             = "Hue";
			Parent           = ColorPage;
			AnchorPoint      = Vector2.new(1, 0);
			Position         = UDim2.new(1, touch and -32 or -14, 0, touch and 38 or 26);
			Size             = UDim2.new(0, touch and 26 or 12, 1, touch and -106 or -68);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
			ZIndex           = 55;
		});
		Library:CreateInstance("UIStroke", {
			Parent          = HueArea;
			Color           = Color3.fromHex("000000");
			Thickness       = 1;
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		});
		Library:CreateInstance("UIGradient", {
			Parent   = HueArea;
			Rotation = 270;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0,    Color3.fromRGB(255, 0, 0));
				NewColorSequenceKeypoint(0.17, Color3.fromRGB(255, 255, 0));
				NewColorSequenceKeypoint(0.33, Color3.fromRGB(0, 255, 0));
				NewColorSequenceKeypoint(0.5,  Color3.fromRGB(0, 255, 255));
				NewColorSequenceKeypoint(0.67, Color3.fromRGB(0, 0, 255));
				NewColorSequenceKeypoint(0.83, Color3.fromRGB(255, 0, 255));
				NewColorSequenceKeypoint(1,    Color3.fromRGB(255, 0, 0));
			});
		});
		local HueMarker = Library:CreateInstance("Frame", {
			Name             = "Marker";
			Parent           = HueArea;
			Size             = UDim2.new(1, 0, 0, 2);
			BorderSizePixel  = 1;
			BorderColor3     = Color3.fromRGB(0, 0, 0);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			ZIndex           = 56;
		});
		local AlphaArea = Library:CreateInstance("TextButton", {
			Name             = "Alpha";
			Parent           = ColorPage;
			AnchorPoint      = Vector2.new(1, 0);
			Position         = UDim2.new(1, 0, 0, touch and 38 or 26);
			Size             = UDim2.new(0, touch and 26 or 12, 1, touch and -106 or -68);
			BackgroundColor3 = Color;
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
			ZIndex           = 55;
		});
		Library:CreateInstance("UIStroke", {
			Parent          = AlphaArea;
			Color           = Color3.fromHex("000000");
			Thickness       = 1;
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		});
		local AlphaCheckers = Library:CreateInstance("ImageLabel", {
			Name                   = "Checkers";
			Parent                 = AlphaArea;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			Image                  = "rbxassetid://18274452449";
			ScaleType              = Enum.ScaleType.Tile;
			TileSize               = UDim2.new(0, 6, 0, 6);
			ZIndex                 = 56;
		});
		Library:CreateInstance("UIGradient", {
			Parent       = AlphaCheckers;
			Rotation     = 270;
			Transparency = NewNumberSequence({
				NewNumberSequenceKeypoint(0, 0);
				NewNumberSequenceKeypoint(1, 1);
			});
		});
		local AlphaMarker = Library:CreateInstance("Frame", {
			Name             = "Marker";
			Parent           = AlphaArea;
			Size             = UDim2.new(1, 0, 0, 2);
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			BorderSizePixel  = 1;
			BorderColor3     = Color3.fromRGB(0, 0, 0);
			ZIndex           = 57;
		});
		local function MakeInput(YOffFromBottom)
			local Box = Library:CreateInstance("Frame", {
				Parent           = ColorPage;
				AnchorPoint      = Vector2.new(0, 1);
				Position         = UDim2.new(0, 0, 1, -YOffFromBottom);
				Size             = UDim2.new(1, 0, 0, touch and 29 or 18);
				BackgroundColor3 = Color3.fromHex("000000");
				BorderSizePixel  = 0;
				ZIndex           = 55;
			});
			local Gray = Library:CreateInstance("Frame", {
				Parent           = Box;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("464646");
				BorderSizePixel  = 0;
			});
			local Inside = Library:CreateInstance("Frame", {
				Parent           = Gray;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.fromHex("FFFFFF");
				BorderSizePixel  = 0;
			});
			Library:CreateInstance("UIGradient", {
				Parent   = Inside;
				Rotation = 90;
				Color    = NewColorSequence({
					NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
					NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
				});
			});
			local Input = Library:CreateInstance("TextBox", {
				Parent                 = Inside;
				Size                   = UDim2.new(1, -6, 1, 0);
				Position               = UDim2.new(0, 3, 0, 0);
				BackgroundTransparency = 1;
				BorderSizePixel        = 0;
				ClearTextOnFocus       = false;
				Text                   = "";
				PlaceholderColor3      = Color3.fromHex("939393");
				TextColor3             = Color3.fromHex("FFFFFF");
				TextSize               = 12;
				TextXAlignment         = Enum.TextXAlignment.Center;
				TextYAlignment         = Enum.TextYAlignment.Center;
				ClipsDescendants       = true;
			});
			if ProggyCleanFont then Input.FontFace = ProggyCleanFont end;
			return Input;
		end;
		local HexInput = MakeInput(0);
		HexInput.PlaceholderText = "Hex";
		local RgbInput = MakeInput(touch and 33 or 20);
		RgbInput.PlaceholderText = "R, G, B";
		local function RgbString(C)
			return string.format("%d, %d, %d", math.round(C.R * 255), math.round(C.G * 255), math.round(C.B * 255));
		end;
		local prevColor,prevAlpha
        local function ApplyState()
            local C = Color3.fromHSV(H, S, V);
			Color                              = C;
			SwatchFill.BackgroundColor3        = C;
			SwatchFill.BackgroundTransparency  = 1 - A;
			AlphaArea.BackgroundColor3         = C;
			SatValArea.BackgroundColor3        = Color3.fromHSV(H, 1, 1);
			local SOff = (S < 1) and 0 or -3;
			local VOff = ((1 - V) < 1) and 0 or -3;
			SatValMarker.Position = UDim2.new(S, SOff, 1 - V, VOff);
			local HOff = ((1 - H) < 1) and 0 or -2;
			HueMarker.Position = UDim2.new(0, 0, 1 - H, HOff);
			local AOff = ((1 - A) < 1) and 0 or -2;
			AlphaMarker.Position = UDim2.new(0, 0, 1 - A, AOff);
			if not RgbInput:IsFocused() then RgbInput.Text = RgbString(C) end;
			if not HexInput:IsFocused() then HexInput.Text = C:ToHex() end;
			Library.Flags[Flag]=C
            if prevColor~=C or prevAlpha~=A then
                prevColor,prevAlpha=C,A
                Callback(C,A)
            end
		end;
		ApplyState();
		local FadeColorA = Color3.fromRGB(255, 0, 0);
		local FadeColorB = Color3.fromRGB(0, 0, 255);
		track(RunService.Heartbeat, function(Dt)
			if Mode == "Rainbow" then
				H = (H + Dt * (Speed / 100)) % 1;
				ApplyState();
			elseif Mode == "Fading" then
				local T = (math.sin(tick() * (Speed / 25)) + 1) * 0.5;
				local C = FadeColorA:Lerp(FadeColorB, T);
				H, S, V = Color3.toHSV(C);
				ApplyState();
			end;
		end);
		RgbInput.FocusLost:Connect(function()
			local r, g, b = string.match(RgbInput.Text, "^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$");
			r, g, b = tonumber(r), tonumber(g), tonumber(b);
			if r and g and b and r <= 255 and g <= 255 and b <= 255 then
				H, S, V = Color3.toHSV(Color3.fromRGB(r, g, b));
			end;
			ApplyState();
		end);
		HexInput.FocusLost:Connect(function()
			local Text = string.gsub(HexInput.Text, "^#", "");
			if #Text == 6 and Text:match("^%x+$") then
				local ok, C = pcall(Color3.fromHex, Text);
				if ok and C then H, S, V = Color3.toHSV(C) end;
			end;
			ApplyState();
		end);
		local open, token, destroyed = false, 0, false;
		local drag, movedTab, positionTween;
		local fit = PickerHolder:FindFirstChildOfClass("UIScale") or Library:CreateInstance("UIScale", {Parent = PickerHolder; Scale = 1});
		local function anchor()
			local root = PickerHolder.Parent;
			local vp = Library:_View(root);
			local scale = Library:_GetUIScaleOf(root);
			fit.Scale = math.min(math.max(tonumber(Library._UIScaleValue) or 1, touch and 0.9 or 0.65),
				math.max(0.01, (vp.X-12)/W), math.max(0.01, (vp.Y-12)/Hgt)) / scale;
			local p, s = Swatch.AbsolutePosition, Swatch.AbsoluteSize;
			local w, h = W*scale*fit.Scale, Hgt*scale*fit.Scale;
			local x, y = p.X + s.X - w, p.Y + s.Y + 5;
			if y + h > root.AbsolutePosition.Y + vp.Y - 5 then
				if p.Y - h - 5 >= root.AbsolutePosition.Y + 5 then y = p.Y - h - 5;
				elseif p.X - w - 6 >= root.AbsolutePosition.X + 5 then x, y = p.X - w - 6, p.Y + s.Y/2 - h/2;
				elseif p.X+s.X+w+6 <= root.AbsolutePosition.X+vp.X-5 then x, y = p.X+s.X+6, p.Y + s.Y/2 - h/2 end;
			end;
			return UDim2.fromOffset(Library:ClampPopupXY(PickerHolder, x, y));
		end;
		local function moveTo(p)
			if positionTween then positionTween:Cancel(); positionTween = nil end;
			PickerHolder.Position = p;
		end;
		local function show(b)
			if destroyed or open == b or (b and (Library.Unloaded or not Swatch.Parent or not Library:IsEffectivelyVisible(Swatch))) then return end;
			token += 1;
			local mine = token;
			open, drag, movedTab = b, nil, false;
            PickerHolder.Interactable=b
			if b then
				Library:_OwnPopup(PickerHolder, function() show(false) end);
				PickerHolder.Visible = true;
			else
				Library:_DropPopup(PickerHolder);
				CloseModePopup();
				if RgbInput:IsFocused() then RgbInput:ReleaseFocus() end;
				if HexInput:IsFocused() then HexInput:ReleaseFocus() end;
			end;
			local p = b and anchor() or PickerHolder.Position;
			local off = UDim2.fromOffset(p.X.Offset, math.max(5, p.Y.Offset-10));
			local t = b and 0 or 1;
			if Library._ReduceAnimations then
				moveTo(p);
				PickerHolder.Visible = b;
				PickerHolder.GroupTransparency = t;
				PickerOuterStroke.Transparency, PickerInnerStroke.Transparency = t, t;
				return;
			end;
			local info = TweenInfo.new(b and 0.2 or 0.16, Enum.EasingStyle.Quad, b and Enum.EasingDirection.Out or Enum.EasingDirection.In);
			moveTo(b and off or p);
			positionTween = Library:Tween(PickerHolder, info, { Position = b and p or off });
			positionTween:Play();
			Library:Tween(PickerHolder, info, { GroupTransparency = t }):Play();
			Library:Tween(PickerOuterStroke, info, { Transparency = t }):Play();
			Library:Tween(PickerInnerStroke, info, { Transparency = t }):Play();
			if not b then task.delay(info.Time / math.max(Library.AnimationSpeed or 1, 0.05), function()
				if mine == token and not destroyed and not open then PickerHolder.Visible = false end;
			end) end;
		end;
		local function update(i)
			local g = drag;
			if not g or not open then return end;
			local x, y = Library:_Point(i);
			local target = g.target;
			if target == TabBar then
				local dx, dy = x - g.x, y - g.y;
				if not movedTab and dx*dx + dy*dy < 36 then return end;
				movedTab = true;
				moveTo(UDim2.fromOffset(Library:ClampPopupXY(PickerHolder, g.origin.X + dx, g.origin.Y + dy)));
				return;
			end;
			local p, sz = target.AbsolutePosition, target.AbsoluteSize;
			if sz.X <= 0 or sz.Y <= 0 then return end;
			local u = math.clamp((x-p.X)/sz.X, 0, 1);
			local v = 1 - math.clamp((y-p.Y)/sz.Y, 0, 1);
			if target == SpTrack then
				Speed = math.round(u*100);
				SpeedVal.Text = Speed .. "%";
				SpTargetT = Speed/100;
				if Library._ReduceAnimations then SpVisualT = SpTargetT; SpFill.Size = UDim2.new(SpTargetT, 0, 1, -2) end;
				return;
			elseif target == SatValArea then S, V = u, v;
			elseif target == HueArea then H = v;
			elseif target == AlphaArea then A = v end;
			ApplyState();
		end;
		local function start(button, target)
			button.InputBegan:Connect(function(i)
				if drag or not open or not button.Parent then return end;
				local kind = i.UserInputType;
				if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end;
				if target == TabBar then
					movedTab = false;
					if Library.CantDragForced or Library.CanDrag == false then return end;
				elseif target == SpTrack then
					if activeTab ~= 2 or ModePopupOpen then return end;
				elseif activeTab ~= 1 then return end;
				local x, y = Library:_Point(i);
				drag = {id=i, target=target, x=x, y=y, origin=PickerHolder.AbsolutePosition, mouse=kind==Enum.UserInputType.MouseButton1};
				update(i);
			end);
		end;
		start(SatLayer, SatValArea); start(ValLayer, SatValArea); start(SatValArea, SatValArea);
		start(HueArea, HueArea); start(AlphaArea, AlphaArea); start(SpTrack, SpTrack);
		start(TabBar, TabBar); start(ColorTabBtn, TabBar); start(AnimationsTabBtn, TabBar);
		for i, tab in TabButtons do
			tab.Btn.Activated:Connect(function(input)
				if not open or movedTab or (drag and drag.id ~= input) then return end;
				CloseModePopup(); SetCpTab(i);
			end);
		end;
		track(UserInputService.InputChanged, function(i)
			if drag and (i == drag.id or (drag.mouse and i.UserInputType == Enum.UserInputType.MouseMovement)) then
				if i.UserInputState == Enum.UserInputState.Cancel then drag = nil else update(i) end;
			end;
		end);
		track(UserInputService.InputEnded, function(i)
			if drag and (drag.id == i or (drag.mouse and i.UserInputType == Enum.UserInputType.MouseButton1)) then drag = nil end;
		end);
		track(UserInputService.InputBegan, function(i)
			if not open then return end;
			if i.KeyCode == Enum.KeyCode.Escape then
				if ModePopupOpen then CloseModePopup() else show(false) end;
				return;
			end;
			local t = i.UserInputType;
			if drag or (t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.MouseButton2 and t ~= Enum.UserInputType.Touch) then return end;
			local x,y = Library:_Point(i);
			if ModePopupOpen and not CpHit(ModePopup,x,y) and not CpHit(ModeBox,x,y) then CloseModePopup() end;
			if not CpHit(PickerHolder,x,y) and not CpHit(Swatch,x,y) then show(false) end;
		end);
		if UserInputService.WindowFocusReleased then track(UserInputService.WindowFocusReleased, function() show(false) end) end;
		local function reflow()
			if not open then return end;
			if not Swatch.Parent or not Library:IsEffectivelyVisible(Swatch) then show(false); return end;
			if not drag then moveTo(anchor()) end;
		end;
		track(PickerHolder.Parent:GetPropertyChangedSignal("AbsoluteSize"), reflow);
		track(Swatch:GetPropertyChangedSignal("AbsolutePosition"), reflow);
		track(Row:GetPropertyChangedSignal("Visible"), reflow);
		local touchStart;
		Swatch.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then
				touchStart = {id=i, pos=i.Position, abs=Swatch.AbsolutePosition};
			end;
		end);
		Swatch.Activated:Connect(function(i)
			if i and i.UserInputType == Enum.UserInputType.Touch and touchStart then
				if i ~= touchStart.id or (i.Position-touchStart.pos).Magnitude > 10 or (Swatch.AbsolutePosition-touchStart.abs).Magnitude > 5 then return end;
				touchStart = nil;
			end;
			if not drag then show(not open) end;
		end);
		Library:_RegisterCpSwatch(Swatch);
		Library:_EnhanceColorPickerPopup(PickerHolder, TabBar, function() show(false) end);
		local function dispose()
			if destroyed then return end;
			destroyed, open, drag = true, false, nil;
			Library:_DropPopup(PickerHolder);
			for _, conn in connections do conn:Disconnect() end;
			local idx = table.find(Library.AccentCallbacks, RefreshModeOpts);
			if idx then table.remove(Library.AccentCallbacks, idx) end;
		end;
		PickerHolder.Destroying:Connect(dispose);
		local function detach()
			if destroyed then return end;
			dispose(); PickerHolder:Destroy();
		end;
		track(Row.Destroying, detach);
		track(Swatch.Destroying, detach);
		local CpObj = { Container = Row, Swatch = Swatch, Picker = PickerHolder };
		function CpObj:Get() return Color, A end;
		function CpObj:Set(c, alpha)
			if typeof(c) == "Color3" then H, S, V = Color3.toHSV(c) end;
			if tonumber(alpha) then A = math.clamp(tonumber(alpha), 0, 1) end;
			ApplyState();
		end;
		Library.Options[Flag] = {
			Save = function() return { _t = "Color", v = Color:ToHex(), a = A } end;
			Load = function(data)
				if typeof(data) == "table" and typeof(data.v) == "string" then
					local ok, c = pcall(Color3.fromHex, data.v);
					if ok then CpObj:Set(c, data.a) end;
				end;
			end;
		};
		return CpObj;
	end;
	function SecRef:Dropdown(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "Dropdown");
		local Options  = typeof(Opts.Options) == "table" and Opts.Options or {};
		local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local Flag     = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
		local Multi    = Opts.Multi == true;
		Library:Log("Added Dropdown Opts: "..Name,Multi)
		local function Selection(data)
			local result={}
			if typeof(data)=='table' then
				for k,v in data do
					if typeof(k)=='number' then result[tostring(v)]=true
					elseif v then result[tostring(k)]=true end
				end
			elseif data~=nil then result[tostring(data)]=true end
			return result
		end
		local Value=Multi and Selection(Opts.Default) or tostring(Opts.Default or Options[1] or '')

		Library.Flags[Flag] = Value;
		local Container = Library:CreateInstance("Frame", {
			Name                   = "Dropdown_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, LineH+19);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Lbl = Library:CreateInstance("TextLabel", {
			Name                   = "Label";
			Parent                 = Container;
			Position               = UDim2.new(0, 0, 0, 0);
			Size                   = UDim2.new(1, 0, 0, 17);
			BackgroundTransparency = 1;
			Text                   = Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		Lbl.TextTruncate=Enum.TextTruncate.AtEnd
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		local Box = Library:CreateInstance("TextButton", {
			Name             = "Box";
			Parent           = Container;
			AnchorPoint      = Vector2.new(0, 1);
			Position         = UDim2.new(0, 0, 1, 0);
			Size             = UDim2.new(1, 0, 0, LineH);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
			AutoButtonColor  = false;
			Text             = "";
		});
		local BoxGray = Library:CreateInstance("Frame", {
			Parent           = Box;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		local BoxInside = Library:CreateInstance("Frame", {
			Parent           = BoxGray;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		Library:CreateInstance("UIGradient", {
			Parent   = BoxInside;
			Rotation = 90;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
				NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
			});
		});
		local ValLbl = Library:CreateInstance("TextLabel", {
			Name                   = "Value";
			Parent                 = BoxInside;
			Position               = UDim2.new(0, 4, 0, 0);
			Size                   = UDim2.new(1, -14, 1, 0);
			BackgroundTransparency = 1;
			Text                   = "";
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
			TextTruncate           = Enum.TextTruncate.AtEnd;
			ClipsDescendants       = true;
		});
		local Arrow = Library:CreateInstance("Frame", {
			Name                   = "Arrow";
			Parent                 = BoxInside;
			AnchorPoint            = Vector2.new(1, 0.5);
			Position               = UDim2.new(1, -4, 0.5, 0);
			Size                   = UDim2.fromOffset(7, 7);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		Library:CreateInstance("Frame", {
			Name             = "Horiz";
			Parent           = Arrow;
			AnchorPoint      = Vector2.new(0.5, 0.5);
			Position         = UDim2.new(0.5, 0, 0.5, 0);
			Size             = UDim2.fromOffset(7, 1);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		local ArrowV = Library:CreateInstance("Frame", {
			Name             = "Vert";
			Parent           = Arrow;
			AnchorPoint      = Vector2.new(0.5, 0.5);
			Position         = UDim2.new(0.5, 0, 0.5, 0);
			Size             = UDim2.fromOffset(1, 7);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		local function SetArrow(Plus) ArrowV.Visible = Plus end;
		if ProggyCleanFont then
			ValLbl.FontFace = ProggyCleanFont;
		end;
		local Popup = Library:CreateInstance("CanvasGroup", {
			Name              = "DropdownPopup";
			Parent            = Host.Gui;
			Size              = UDim2.new(0, 100, 0, 0);
			BackgroundColor3  = Color3.fromHex("000000");
			BorderSizePixel   = 0;
			Visible           = false;
			GroupTransparency = 1;
			ClipsDescendants  = true;
			ZIndex            = 50;
		});
		Library:CreateInstance("UIPadding", {
			Parent        = Popup;
			PaddingLeft   = UDim.new(0, 1);
			PaddingRight  = UDim.new(0, 1);
			PaddingTop    = UDim.new(0, 1);
			PaddingBottom = UDim.new(0, 1);
		});
		local PopupGray = Library:CreateInstance("Frame", {
			Parent           = Popup;
			Position         = UDim2.new(0, 0, 0, 0);
			Size             = UDim2.new(1, 0, 1, 0);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
			ZIndex           = 50;
		});
		Library:CreateInstance("UIPadding", {
			Parent        = PopupGray;
			PaddingLeft   = UDim.new(0, 1);
			PaddingRight  = UDim.new(0, 1);
			PaddingTop    = UDim.new(0, 1);
			PaddingBottom = UDim.new(0, 1);
		});
		local PopupInside = Library:CreateInstance("ScrollingFrame", {
			Parent                 = PopupGray;
			Position               = UDim2.new(0, 0, 0, 0);
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundColor3       = Color3.fromHex("111111");
			BorderSizePixel        = 0;
			CanvasSize             = UDim2.fromOffset(0, 0);
			AutomaticCanvasSize    = Enum.AutomaticSize.None;
			ScrollBarThickness     = TouchUI and 6 or 4;
			ScrollBarImageColor3   = Color3.fromHex("808080");
			ScrollingDirection     = Enum.ScrollingDirection.Y;
			Active                 = true;
			ClipsDescendants       = true;
			ZIndex                 = 50;
		});
		Library:RegisterAccent(PopupInside, "ScrollBarImageColor3");
		Library:CreateInstance("UIListLayout", {
			Parent        = PopupInside;
			FillDirection = Enum.FillDirection.Vertical;
			SortOrder     = Enum.SortOrder.LayoutOrder;
			Padding       = UDim.new(0, 0);
		});
		local OptionButtons={}
		local maxCount=math.max(1,math.floor(tonumber(Opts.MaxVisibleItems or Opts.MaxVisibleDropdownItems) or 8))
		local OpenPopup,ClosePopup,Place=Flyout(Container,Box,Popup,PopupInside,
			function() return #OptionButtons end,maxCount,false,function(on) SetArrow(not on) end)
		local function IsSelected(Opt)
			Opt = tostring(Opt);
			if Multi then return Value[Opt] == true end;
			return Opt == Value;
		end;
		local function DisplayText()
			if not Multi then return tostring(Value) end;
			local Sel = {};
			for _, Opt in Options do
				if Value[tostring(Opt)] then table.insert(Sel, tostring(Opt)) end;
			end;
			return (#Sel > 0) and table.concat(Sel, ", ") or "None";
		end;
		local OptColorInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
		local function RefreshColors()
			if not Popup.Parent then return end
			for _, B in OptionButtons do
				local Target = IsSelected(B.Text) and Library.Accent or Color3.fromHex("ADADAD");
				Library:Tween(B, OptColorInfo, { TextColor3 = Target; BackgroundColor3 = Color3.fromHex("303030"); BackgroundTransparency = IsSelected(B.Text) and 0 or 1 }):Play();
			end;
		end;
		local function SetVal(V, Fire)
			V = tostring(V);
			if Multi then
				Value[V] = (not Value[V]) or nil;
			else
				if V == Value then return end;
				Value = V;
			end;
			Library.Flags[Flag] = Value;
			ValLbl.Text = DisplayText();
			RefreshColors();
			if Fire ~= false then Callback(Value) end;
		end;
		local function BuildOptions()
			for _, C in PopupInside:GetChildren() do
				if C:IsA("TextButton") then C:Destroy() end;
			end;
			table.clear(OptionButtons);
			for I, Opt in Options do
				local Btn = Library:CreateInstance("TextButton", {
					Name                   = "Option_" .. tostring(Opt);
					Parent                 = PopupInside;
					Size                   = UDim2.new(1, -PopupInside.ScrollBarThickness, 0, ItemH);
					TextTruncate=Enum.TextTruncate.AtEnd;
					BackgroundColor3       = Color3.fromHex("111111");
					BorderSizePixel        = 0;
					AutoButtonColor        = false;
					Text                   = tostring(Opt);
					TextColor3             = IsSelected(Opt) and Library.Accent or Color3.fromHex("ADADAD");
					TextSize               = 12;
					TextXAlignment         = Enum.TextXAlignment.Left;
					TextYAlignment         = Enum.TextYAlignment.Center;
					LayoutOrder            = I;
					ZIndex                 = 51;
				});
				Library:CreateInstance("UIPadding", {
					Parent      = Btn;
					PaddingLeft = UDim.new(0, 5);
				});
				if ProggyCleanFont then Btn.FontFace = ProggyCleanFont end;
				Tap(Btn,function()
					if not Multi then ClosePopup() end
					SetVal(Btn.Text)
				end)
				table.insert(OptionButtons, Btn);
			end;
			PopupInside.CanvasPosition = Vector2.new(0, 0);
			PopupInside.CanvasSize=UDim2.fromOffset(0,#OptionButtons*ItemH)
			Place()
		end;
		BuildOptions();
		ValLbl.Text = DisplayText();
		Library:OnAccent(RefreshColors);
		Tap(Box,OpenPopup)
		if Opts.Tooltip then Library:Tooltip(Box, Opts.Tooltip) end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Container.Visible = S end);
		end;
		local Obj = { Container = Container, Box = Box, Popup = Popup };
		function Obj:Get() return Value end;
        if Flag=='PageStyle' or Flag=='TabStyle' then
            function Obj:_SyncStyle(style) SetVal(style,false) end
        end
		function Obj:Set(V)
			if Multi then
				local nextValue=Selection(V)
				local changed=false
				for key in nextValue do if not Value[key] then changed=true; break end end
				for key in Value do if not nextValue[key] then changed=true; break end end
				if not changed then return end
				Value=nextValue
				Library.Flags[Flag] = Value;
				ValLbl.Text = DisplayText();
				RefreshColors();
				Callback(Value);
			else
				SetVal(V);
			end;
		end;
		function Obj:SetOptions(Opts2)
			Options = typeof(Opts2) == "table" and Opts2 or {};
			BuildOptions();
			ValLbl.Text = DisplayText();
		end;
		Library.Options[Flag] = {
			Save = function() return Value end;
			Load = function(Data)
				if Multi then
					Obj:Set(Data)
				elseif Data ~= nil then
					SetVal(tostring(Data));
				end;
			end;
		};
		return Obj;
	end;
	function SecRef:Textbox(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name        = tostring(Opts.Name or Opts.Title or Opts.Text or "Textbox");
		local Default     = tostring(Opts.Default or "");
		local Placeholder = tostring(Opts.Placeholder or "...");
		local Numeric     = Opts.Numeric == true;
		local Callback    = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local Flag        = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
		Library.Flags[Flag] = Default;
		local Container = Library:CreateInstance("Frame", {
			Name                   = "Textbox_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, LineH+19);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Lbl = Library:CreateInstance("TextLabel", {
			Name                   = "Label";
			Parent                 = Container;
			Position               = UDim2.new(0, 0, 0, 0);
			Size                   = UDim2.new(1, 0, 0, 17);
			BackgroundTransparency = 1;
			Text                   = Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		Lbl.TextTruncate=Enum.TextTruncate.AtEnd
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		local Box = Library:CreateInstance("Frame", {
			Name             = "Box";
			Parent           = Container;
			AnchorPoint      = Vector2.new(0, 1);
			Position         = UDim2.new(0, 0, 1, 0);
			Size             = UDim2.new(1, 0, 0, LineH);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
		});
		local BoxGray = Library:CreateInstance("Frame", {
			Parent           = Box;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		local BoxInside = Library:CreateInstance("Frame", {
			Parent           = BoxGray;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		Library:CreateInstance("UIGradient", {
			Parent   = BoxInside;
			Rotation = 90;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
				NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
			});
		});
		local Input = Library:CreateInstance("TextBox", {
			Name                   = "Input";
			Parent                 = BoxInside;
			Position               = UDim2.new(0, 4, 0, 0);
			Size                   = UDim2.new(1, -8, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			ClearTextOnFocus       = false;
			Text                   = Default;
			PlaceholderText        = Placeholder;
			PlaceholderColor3      = Color3.fromHex("939393");
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
			ClipsDescendants       = true;
		});
		if ProggyCleanFont then Input.FontFace = ProggyCleanFont end;
		local committed=Default
		local function Commit(V, Fire)
			V = tostring(V);
			if Numeric then
				local Num=tonumber((V:gsub(',', '.'):gsub('−','-')))
				if Num and (Num~=Num or math.abs(Num)==math.huge) then Num=nil end
				V = Num and tostring(Num) or "";
			end;
			Input.Text = V;
			Library.Flags[Flag] = V;
			if committed==V then return end
			committed=V
			if Fire ~= false then Callback(V) end;
		end;
		EditKeys(Input,function() Input.Text=committed end)
		Input.FocusLost:Connect(function(_,i)
			if Library.Unloaded or (i and i.KeyCode==KC.Escape) then Input.Text=committed; return end
			if Input.Text~=committed then Commit(Input.Text) end
		end)
		if Opts.Tooltip then Library:Tooltip(Box, Opts.Tooltip) end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Container.Visible = S end);
		end;
		local Obj = { Container = Container, Box = Box, Input = Input };
		function Obj:Get() return Input.Text end;
		function Obj:Set(V) Commit(V, false) end;
		Library.Options[Flag] = {
			Save = function() return Input.Text end;
			Load = function(Data) Commit(tostring(Data)) end;
		};
		return Obj;
	end;
	function SecRef:Keybind(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "Keybind");
		local Mode     = string.lower(tostring(Opts.Mode or "Toggle"));
		if Mode ~= "toggle" and Mode ~= "hold" and Mode ~= "always" then Mode = "toggle" end;
		local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local OnChanged = typeof(Opts.OnChanged) == "function" and Opts.OnChanged or nil;
		local Flag     = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
        local slot=Opts.MenuSlot
        if slot then Mode='toggle' end
        local Key=Keys.parse(Opts.Default)
		local State    = Mode == "always";
		local MenuVisible = Opts.MenuVisible ~= false and Opts.NoUI ~= true;
		Library.Flags[Flag] = State;
        local KeyDisplay=Keys.name
		local function SetState(V, Fire)
			V = V == true;
			if V == State then return end;
			State = V;
			Library.Flags[Flag] = State;
			if Fire ~= false then Callback(State) end;
			Library:NotifyKeybind();
		end;
		local Row = Library:CreateInstance("TextButton", {
			Name                   = "Keybind_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, LineH);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			AutoButtonColor        = false;
			Text                   = "";
		});
		local Lbl = Library:CreateInstance("TextLabel", {
			Name                   = "Label";
			Parent                 = Row;
			AnchorPoint            = Vector2.new(0, 0.5);
			Position               = UDim2.new(0, 0, 0.5, 0);
			Size                   = UDim2.new(1, -70, 1, 0);
			TextTruncate=Enum.TextTruncate.AtEnd;
			BackgroundTransparency = 1;
			Text                   = Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		local Box = Library:CreateInstance("Frame", {
			Name             = "KeyBox";
			Parent           = Row;
			AnchorPoint      = Vector2.new(1, 0.5);
			Position         = UDim2.new(1, 0, 0.5, 0);
			Size             = UDim2.fromOffset(64, LineH);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
		});
		local BoxGray = Library:CreateInstance("Frame", {
			Parent           = Box;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		local BoxInside = Library:CreateInstance("Frame", {
			Parent           = BoxGray;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
		});
		Library:CreateInstance("UIGradient", {
			Parent   = BoxInside;
			Rotation = 90;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
				NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
			});
		});
		local Display = Library:CreateInstance("TextLabel", {
			Name                   = "Display";
			Parent                 = BoxInside;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			Text                   = KeyDisplay(Key);
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Center;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		if ProggyCleanFont then Display.FontFace = ProggyCleanFont end;
		Display.TextTruncate=Enum.TextTruncate.AtEnd
		local Obj
        local CancelListen,Popup,RefreshKey=WireKey(Row,Display,function() return Key end,function(k) Obj:SetKey(k) end,
            function() return Mode end,function(m) Obj:SetMode(m) end,function() return State end,SetState,false,slot)
		if Opts.Tooltip then Library:Tooltip(Row, Opts.Tooltip) end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Row.Visible = S end);
		end;
        local BindEntry=not slot and Library:RegisterKeybind({
			Name     = Name;
			GetMode  = function() return Mode end;
			GetKey   = function() return Key end;
			GetState = function() return State end;
			SetState = function(V) if Mode == "toggle" then SetState(V) end end;
			Toggle   = function() if Mode == "toggle" then SetState(not State) end end;
			GetMenuVisible = function() return MenuVisible end;
			SetMenuVisible = function(V)
				MenuVisible = V == true;
				Library:NotifyKeybind();
			end;
		});
		Obj = { Container = Row, Box = Box, Display = Display, Popup = Popup };
        if slot then Keys.attachMenu(Obj,slot)
        else Row.Destroying:Connect(function() Library:UnregisterKeybind(BindEntry) end) end
        function Obj:Get() return State end
        function Obj:GetKey() if slot then return Library[slot] end;return Key end
        function Obj:_ReflectKey(k)
            CancelListen()
            local changed=Key~=k
            Key=k;RefreshKey()
            if self._MenuEntry then self._MenuEntry.Value=Keys.name(k) end
            if changed and OnChanged then OnChanged(k) end
            if changed and not slot then Library:NotifyKeybind() end
        end
        function Obj:SetKey(value)
            if slot then return Keys.updateSlot(slot,value) end
            local k,ok=Keys.parse(value)
            if not ok then return false end
            self:_ReflectKey(k);return true
        end
		function Obj:GetMode() return Mode end;
		function Obj:SetMode(M)
            if slot then return false end
            M=string.lower(tostring(M or 'toggle'))
            if M~='toggle' and M~='hold' and M~='always' then return false end
            if Mode==M then return true end
            CancelListen()
            local prior=Mode
            Mode=M
            if Mode=='hold' or prior=='always' then SetState(false) end
            if Mode=='always' then SetState(true) end
            if Opts.OnModeChanged then Opts.OnModeChanged(M) end
            RefreshKey();Library:NotifyKeybind();return true
        end
        function Obj:SetState(V) if not slot and Mode=='toggle' then SetState(V) end end
        function Obj:GetMenuVisible() return MenuVisible end
        function Obj:SetMenuVisible(V) if BindEntry then BindEntry.SetMenuVisible(V) end end
        function Obj:SetText(T)
            Name=tostring(T);Lbl.Text=Name
            if BindEntry then BindEntry.Name=Name;Library:NotifyKeybind() end
        end
        Library.Options[Flag]={
            Save=function() return Keys.save(Obj:GetKey(),Mode) end,
            Load=function(data)
                local k,ok=Keys.decode(data)
                if not ok then return end
                if not slot and typeof(data)=='table' and data.m then Obj:SetMode(data.m) end
                Obj:SetKey(k)
            end,
        }
		return Obj;
	end;
	function SecRef:List(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Name     = tostring(Opts.Name or Opts.Title or Opts.Text or "List");
		local Options  = typeof(Opts.Options) == "table" and Opts.Options or {};
		local Multi    = Opts.Multi == true;
		local Height   = tonumber(Opts.Height) or 100;
		local Callback = typeof(Opts.Callback) == "function" and Opts.Callback or function() end;
		local Flag     = tostring(Opts.Flag or Opts.Pointer or ("_" .. Name));
		local Value;
		if Multi then
			Value = {};
			if typeof(Opts.Default) == "table" then
				for _, V in Opts.Default do Value[tostring(V)] = true end;
			end;
		else
			Value = tostring(Opts.Default or Options[1] or "");
		end;
		Library.Flags[Flag] = Value;
		local Container = Library:CreateInstance("Frame", {
			Name                   = "List_" .. Name;
			Parent                 = self.Body;
			Size                   = UDim2.new(1, 0, 0, Height + 16);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Lbl = Library:CreateInstance("TextLabel", {
			Parent                 = Container;
			Size                   = UDim2.new(1, 0, 0, 12);
			BackgroundTransparency = 1;
			Text                   = Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		local Box = Library:CreateInstance("Frame", {
			Name             = "Box";
			Parent           = Container;
			AnchorPoint      = Vector2.new(0, 1);
			Position         = UDim2.new(0, 0, 1, 0);
			Size             = UDim2.new(1, 0, 0, Height);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
		});
		local BoxGray = Library:CreateInstance("Frame", {
			Parent = Box; Position = UDim2.new(0, 1, 0, 1);
			Size = UDim2.new(1, -2, 1, -2); BackgroundColor3 = Color3.fromHex("464646"); BorderSizePixel = 0;
		});
		local BoxInside = Library:CreateInstance("Frame", {
			Parent = BoxGray; Position = UDim2.new(0, 1, 0, 1);
			Size = UDim2.new(1, -2, 1, -2); BackgroundColor3 = Color3.fromHex("FFFFFF"); BorderSizePixel = 0;
		});
		Library:CreateInstance("UIGradient", {
			Parent = BoxInside; Rotation = 90;
			Color = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
				NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
			});
		});
		local Scroller = Library:CreateInstance("ScrollingFrame", {
			Parent                 = BoxInside;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			CanvasSize             = UDim2.new(0, 0, 0, 0);
			AutomaticCanvasSize    = Enum.AutomaticSize.Y;
			ScrollBarThickness     = 2;
			ScrollBarImageColor3   = Library.Accent;
			ScrollingDirection     = Enum.ScrollingDirection.Y;
			ClipsDescendants       = true;
		});
		Library:RegisterAccent(Scroller, "ScrollBarImageColor3");
		Library:_AttachScrollbar(Scroller);
		Library:CreateInstance("UIListLayout", {
			Parent        = Scroller;
			FillDirection = Enum.FillDirection.Vertical;
			SortOrder     = Enum.SortOrder.LayoutOrder;
		});
		Library:CreateInstance("UIPadding", {
			Parent     = Scroller;
			PaddingTop = UDim.new(0, 2);
		});
		local OptionButtons = {};
		local function IsSelected(Opt)
			Opt = tostring(Opt);
			if Multi then return Value[Opt] == true end;
			return Opt == Value;
		end;
		local OptColorInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
		local function RefreshColors()
			for _, B in OptionButtons do
				local Target = IsSelected(B.Text) and Library.Accent or Color3.fromHex("ADADAD");
				Library:Tween(B, OptColorInfo, { TextColor3 = Target; BackgroundColor3 = Color3.fromHex("303030"); BackgroundTransparency = IsSelected(B.Text) and 0 or 1 }):Play();
			end;
		end;
		local function SetVal(V, Fire)
			V = tostring(V);
			if Multi then
				Value[V] = (not Value[V]) or nil;
			else
				if V == Value then return end;
				Value = V;
			end;
			Library.Flags[Flag] = Value;
			RefreshColors();
			if Fire ~= false then Callback(Value) end;
		end;
		local function BuildOptions()
			for _, C in Scroller:GetChildren() do
				if C:IsA("TextButton") then C:Destroy() end;
			end;
			table.clear(OptionButtons);
			for I, Opt in Options do
				local Btn = Library:CreateInstance("TextButton", {
					Name                   = "Opt_" .. tostring(Opt);
					Parent                 = Scroller;
					Size                   = UDim2.new(1, -6, 0, ItemH); TextTruncate=Enum.TextTruncate.AtEnd;
					BackgroundTransparency = 1;
					BorderSizePixel        = 0;
					AutoButtonColor        = false;
					Text                   = tostring(Opt);
					TextColor3             = IsSelected(Opt) and Library.Accent or Color3.fromHex("ADADAD");
					TextSize               = 12;
					TextXAlignment         = Enum.TextXAlignment.Left;
					LayoutOrder            = I;
				});
				Library:CreateInstance("UIPadding", { Parent = Btn; PaddingLeft = UDim.new(0, 5) });
				if ProggyCleanFont then Btn.FontFace = ProggyCleanFont end;
				Tap(Btn,function() SetVal(Btn.Text) end);
				table.insert(OptionButtons, Btn);
			end;
		end;
		BuildOptions();
		Library:OnAccent(RefreshColors);
		if Opts.Tooltip then Library:Tooltip(Box, Opts.Tooltip) end;
		if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
			Opts.Dependency:OnChange(function(S) Container.Visible = S end);
		end;
		local Obj = { Container = Container, Box = Box, Scroller = Scroller };
		function Obj:Get() return Value end;
		function Obj:Set(V) SetVal(V) end;
		function Obj:SetOptions(Opts2)
			Options = typeof(Opts2) == "table" and Opts2 or {};
			if not Multi and not table.find(Options,Value) then
                Value=tostring(Options[1] or ''); Library.Flags[Flag]=Value
            end
            BuildOptions(); Scroller.CanvasPosition=Vector2.zero
        end
        Library.Options[Flag] = {
			Save = function() return Value end;
			Load = function(Data)
				if Multi then
					if typeof(Data) == "table" then
						Value = {};
						for K2, On in Data do
							if On then Value[tostring(K2)] = true end;
						end;
						Library.Flags[Flag] = Value;
						RefreshColors();
						Callback(Value);
					end;
				elseif Data ~= nil then
					SetVal(tostring(Data));
				end;
			end;
		};
		return Obj;
	end;
	function SecRef:Preview(Opts)
		return Library:_BuildPreview(self.Body, Opts);
	end;
	return SecRef;
end;
-- Compact, independent surface; shared font, theme and flow clock.
local function refreshMiniBrand()
    if Library.Unloaded then return end
    for _,win in ipairs(Library._Windows or {}) do
        if win.Minimized and win.Mini then win.Mini:SyncIcon() end
    end
end
local function createMiniStrip(win,opts,titleLabel,touch)
    local offset,rect,hex=UDim2.fromOffset,UDim2.new,Color3.fromHex
    local white,muted=hex('FFFFFF'),hex('AAAAAA')
    local function make(cls,parent,props)
        props.Parent=parent
        if cls=='Frame' or cls=='CanvasGroup' or cls=='TextButton' or cls=='TextLabel' or cls=='ImageLabel' then
            props.BorderSizePixel=0
            if not props.BackgroundColor3 then props.BackgroundTransparency=1 end
        end
        return Library:CreateInstance(cls,props)
    end
    local gui=make('ScreenGui',win.Gui.Parent,{
        Name='XoneScriptKMini',DisplayOrder=65,Enabled=false,IgnoreGuiInset=false,
        ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    })
    local touchSize=touch or UserInputService.TouchEnabled
    local height=touchSize and 52 or 46
    local actionW=touchSize and 44 or 36
    local reserve=2*actionW+5
    local root=make('CanvasGroup',gui,{Name='MiniBar',Active=true,Interactable=false,
        Size=offset(232,height),BackgroundColor3=hex('050505'),GroupTransparency=1})
    local scaleNode=make('UIScale',root,{Name='MiniScale',Scale=1})
    local surface=make('Frame',root,{Name='Surface',Position=offset(1,1),Size=rect(1,-2,1,-2),BackgroundColor3=white})
    make('UIGradient',surface,{Rotation=90,Color=NewColorSequence({
        NewColorSequenceKeypoint(0,hex('1F1F1F')),NewColorSequenceKeypoint(.58,hex('151515')),
        NewColorSequenceKeypoint(1,hex('0E0E0E'))})})
    local border=make('UIStroke',surface,{Color=hex('494949'),Thickness=1,LineJoinMode=Enum.LineJoinMode.Miter,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
    local edge=make('Frame',root,{Name='TopLine',Position=offset(1,1),Size=rect(1,-2,0,2),BackgroundColor3=white,ZIndex=6})
    local flow=Library:_FlowLine(edge)
    local glow=make('Frame',root,{Name='TopLight',Position=offset(2,3),Size=rect(1,-4,0,9),BackgroundColor3=white,ZIndex=1})
    make('UIGradient',glow,{Rotation=90,Transparency=NewNumberSequence({
        NewNumberSequenceKeypoint(0,0.941),NewNumberSequenceKeypoint(1,1)})})
    local drag=make('Frame',root,{Name='DragArea',Active=true,Size=rect(1,-reserve,1,0),ZIndex=2})
    local icon=make('ImageLabel',drag,{Name='WatermarkIcon',Size=offset(24,24),AnchorPoint=Vector2.new(0,.5),
        Position=rect(0,12,.5,1),ScaleType=Enum.ScaleType.Fit,Image='',ImageColor3=white,Active=false,Visible=false})
    local function text(name,color,sz)
        return make('TextLabel',drag,{Name=name,Text='',TextSize=sz,TextColor3=color,
            TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left,
            TextYAlignment=Enum.TextYAlignment.Center,Active=false})
    end
    local caption=text('Title',hex('F7F7F7'),16)
    local path=text('Location',hex('ABABAB'),12)
    local divider=make('Frame',root,{Name='Divider',BackgroundColor3=hex('393939'),
        Position=rect(1,-reserve,0,11),Size=rect(0,1,1,-20),ZIndex=3})
    local function piece(parent,x,y,w,h,rotation)
        return make('Frame',parent,{AnchorPoint=Vector2.new(.5,.5),Position=offset(x,y),
            Size=offset(w,h),BackgroundColor3=muted,Rotation=rotation or 0,Active=false})
    end
    local api={Gui=gui,Root=root,Title=caption,Location=path,Drag=drag,Icon=icon}
    local links,positions,iconLinks={},{},{}
    local pointer,lastScreen,lastSlot,shown,removed
    local function bind(signal,fn) table.insert(links,signal:Connect(fn)) end
    local function action(name,x,isRestore)
        local b=make('TextButton',root,{Name=name,Position=rect(1,x,0,3),Size=offset(actionW,height-5),
            AutoButtonColor=false,Active=true,Text='',ZIndex=4})
        local pad=make('Frame',b,{Name='Feedback',Position=offset(3,4),Size=rect(1,-6,1,-8),
            BackgroundColor3=white,BackgroundTransparency=1,ZIndex=1,Active=false})
        local glyph=make('Frame',b,{Name='Glyph',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
            Size=offset(16,16),Active=false,ZIndex=2})
        if isRestore then
            for _,dx in ipairs({-1,1}) do
                for _,dy in ipairs({-1,1}) do
                    piece(glyph,8+dx*4.5,8+dy*6,5,2)
                    piece(glyph,8+dx*6,8+dy*4.5,2,5)
                end
            end
        else
            piece(glyph,8,8,16,2,45);piece(glyph,8,8,16,2,-45)
        end
        local hover,down=false,false
        local function paint(snap)
            if removed or not shown then return end
            local dt=snap and 0 or down and .07 or .13
            local color=(down or hover) and white or isRestore and hex('DEDEDE') or muted
            Library:_Motion(pad,dt,{BackgroundTransparency=down and .84 or hover and .92 or 1})
            for _,v in ipairs(glyph:GetChildren()) do Library:_Motion(v,dt,{BackgroundColor3=color}) end
        end
        bind(b.MouseEnter,function() if not touch then hover=true;paint() end end)
        bind(b.MouseLeave,function() hover=false;down=false;paint() end)
        local function press(i,value)
            if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
                down=value;paint()
            end
        end
        bind(b.InputBegan,function(i) press(i,true) end)
        bind(b.InputEnded,function(i) press(i,false) end)
        return b,function() hover=false;down=false;paint(true) end
    end
    local restore,resetRestore=action('Restore',-reserve,true)
    local close,resetClose=action('Close',-actionW-5,false)
    api.Restore,api.Close=restore,close
    local function stop()
        if pointer and not removed then Library:_Motion(border,.14,{Color=hex('494949')}) end
        pointer=nil
        if Library._Moving==root then Library._Moving=nil; Library.IsDragging=false end
    end
    -- Store the drag point as a fraction of the usable rectangle, not the screen.
    -- This keeps all four margins stable across DPI changes and rotations.
    local safeX,safeY,travelX,travelY
    local function clamp(x,y)
        return offset(math.round(math.clamp(x,safeX,safeX+travelX)),
            math.round(math.clamp(y,safeY,safeY+travelY)))
    end
    local function remember()
        local p=root.Position
        local prior=positions[lastSlot] or Vector2.new(.5,0)
        local x=travelX>=1 and math.clamp((p.X.Offset-safeX)/travelX,0,1) or prior.X
        local y=travelY>=1 and math.clamp((p.Y.Offset-safeY)/travelY,0,1) or prior.Y
        positions[lastSlot]=Vector2.new(x,y)
    end
    local function location()
        local p=win._ActivePage
        local tab=win.ActiveTab
        local a=p and p.Name or ''
        local b=tab and (tab.Label and tab.Label.Text or tab.Name) or ''
        if a=='' then return b end
        if b=='' or a==b then return a end
        return a..'  /  '..b
    end
    local function estimate(value,unit)
        local length=0
        for _,c in utf8.codes(value) do
            length+=c>=0x2E80 and unit*2 or unit
            if length>200 then break end
        end
        return length
    end
    local function fit()
        if removed or not shown then return end
        local vp=Library:_View(gui)
        local slot=vp.X<vp.Y and 'portrait' or 'landscape'
        local title=tostring(opts.MiniTitle or titleLabel.Text)
        local where=location()
        local left=icon.Visible and 46 or 14
        local textWidth=math.clamp(math.ceil(math.max(estimate(title,7.5),estimate(where,5.6)))+8,96,186)
        local width=left+textWidth+reserve+10
        -- The strip owns one UIScale. Never multiply it by the main window's
        -- content fit, mobile style, preview reservation, or temporary fade scale.
        local requested=tonumber(Library._UIScaleValue) or 1
        safeX=math.min(7,math.floor(vp.X*.02)); safeY=math.min(7,math.floor(vp.Y*.02))
        local availableX,availableY=math.max(1,vp.X-2*safeX),math.max(1,vp.Y-2*safeY)
        local target=math.min(requested,availableX/width,availableY/height)
        if vp~=lastScreen or api.Width~=width*target or api.Height~=height*target then stop() end
        lastScreen,lastSlot=vp,slot
        api.Width,api.Height=width*target,height*target
        travelX=math.max(0,availableX-api.Width);travelY=math.max(0,availableY-api.Height)
        root.Size=offset(width,height)
        scaleNode.Scale=target
        caption.Text=title;path.Text=where;path.Visible=where~=''
        caption.Position=rect(0,left,.5,where~='' and -16 or -8)
        caption.Size=offset(textWidth,18)
        path.Position=rect(0,left,.5,2);path.Size=offset(textWidth,15)
        local pos=positions[slot]
        if pos then
            root.Position=clamp(safeX+pos.X*travelX,safeY+pos.Y*travelY)
        else
            -- No need to detour around Toggle UI / Lock UI; they are hidden here.
            root.Position=clamp(safeX+travelX/2,math.min(20,safeY+travelY*.15))
        end
    end
    -- Share the HUD's resolved image, not a duplicate download or a copy of its text.
    -- Hiding the HUD does not disable the mini logo. Explicit SetIcon(false) does.
    local boundLogo
    local function detachIcon()
        for _,c in ipairs(iconLinks) do c:Disconnect() end
        table.clear(iconLinks);boundLogo=nil
    end
    local function imageAsset(source)
        if type(source)=='number' then return 'rbxassetid://'..tostring(source) end
        if type(source)~='string' or source=='' then return nil end
        if source:match('^%d+$') then return 'rbxassetid://'..source end
        if source:match('^rbxasset') or source:match('^rbxthumb://') or source:match('^rbxgameasset://') then return source end
        -- Do not block the menu on an HTTP request. Library:Watermark and
        -- Library:SetLogo already resolve URL/file inputs before we see them.
        return nil
    end
    local function syncImage()
        if removed or not shown then return end
        local uri,tint,alpha=nil,white,0
        if opts.MiniIcon~=nil then
            uri=imageAsset(opts.MiniIcon)
        elseif boundLogo and boundLogo.Parent then
            if boundLogo.Visible then
                uri=boundLogo.Image;tint=boundLogo.ImageColor3;alpha=boundLogo.ImageTransparency
            end
        elseif Library._CustomLogo~=false then
            uri=Library._MiniResolvedLogo or imageAsset(Library._CustomLogo) or Library.DefaultLogo
        end
        local has=type(uri)=='string' and uri~='' and alpha<1
        local resize=icon.Visible~=has
        icon.Image=has and uri or '';icon.ImageColor3=tint;icon.ImageTransparency=alpha;icon.Visible=has
        if resize then fit() end
    end
    function api:SyncIcon()
        if removed or not shown then return end
        local wm=Library._Watermark
        local current=opts.MiniIcon==nil and wm and not wm.Destroyed and wm.IconImage or nil
        if current~=boundLogo then
            detachIcon();boundLogo=current
            if current then
                for _,key in ipairs({'Image','ImageColor3','ImageTransparency','Visible'}) do
                    table.insert(iconLinks,current:GetPropertyChangedSignal(key):Connect(syncImage))
                end
            end
        end
        syncImage()
    end
    bind(drag.InputBegan,function(i)
        local ut=i.UserInputType
        if ut~=Enum.UserInputType.Touch and ut~=Enum.UserInputType.MouseButton1 then return end
        if not shown or pointer or Library._Moving or Library.CantDragForced or Library.CanDrag==false then return end
        Library._Moving=root
        Library:_Motion(border,.12,{Color=hex('909090')})
        pointer={owner=i,at=i.Position,pos=root.Position}
    end)
    bind(UserInputService.InputChanged,function(i)
        local p=pointer
        if not p then return end
        if p.owner.UserInputType==Enum.UserInputType.Touch then
            if i~=p.owner then return end
        elseif i.UserInputType~=Enum.UserInputType.MouseMovement then return end
        if not shown or i.UserInputState==Enum.UserInputState.Cancel or Library.CantDragForced then stop();return end
        local dx,dy=i.Position.X-p.at.X,i.Position.Y-p.at.Y
        if not Library.IsDragging and dx*dx+dy*dy<16 then return end
        Library.IsDragging=true
        root.Position=clamp(p.pos.X.Offset+dx,p.pos.Y.Offset+dy)
        remember()
    end)
    bind(UserInputService.InputEnded,function(i)
        if pointer and (pointer.owner==i or (pointer.owner.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseButton1)) then stop() end
    end)
    if UserInputService.WindowFocusReleased then bind(UserInputService.WindowFocusReleased,stop) end
    bind(gui:GetPropertyChangedSignal('AbsoluteSize'),fit)
    bind(titleLabel:GetPropertyChangedSignal('Text'),fit)
    bind(restore.Activated,function() if shown then win:Restore() end end)
    bind(close.Activated,function() if shown then win:HideMini() end end)
    function api:Refresh() fit() end
    function api:Reset() stop();table.clear(positions);fit() end
    function api:Show(state)
        if removed or shown==state then return end
        shown=state
        stop()
        if state then
            -- Suppress the phone controls before enabling this overlay.
            Library:_SyncMobileMenuButton()
            gui.Enabled=true
            self:SyncIcon();fit()
            resetRestore();resetClose()
            flow.Offset=flowOffset()
        else
            detachIcon()
        end
        root.Interactable=state
        Library:_Motion(root,state and .19 or .12,{GroupTransparency=state and 0 or 1},function()
            if not removed and not shown and gui.Parent then
                gui.Enabled=false
                -- Restore the original controls only after the last visible frame.
                Library:_SyncMobileMenuButton()
            end
        end)
    end
    function api:Destroy()
        if removed then return end
        removed=true; shown=false;stop()
        detachIcon()
        local at=table.find(Library.AccentGradients,flow)
        if at then table.remove(Library.AccentGradients,at) end
        for _,link in ipairs(links) do link:Disconnect() end
        table.clear(links);Library:_FinishMotion(false,gui)
        local index=table.find(Library._MobileRegistry,gui)
        if index then table.remove(Library._MobileRegistry,index) end
        gui:Destroy()
    end
    return api
end

-- ConfigFolder is shared by the library's configuration APIs and its add-ons.
-- Keep Directory for fonts, images, logs and the existing instance identity.
local function configRoot(path)
    assert(type(path)=='string','ConfigFolder must be a relative folder name')
    path=path:match('^%s*(.-)%s*$'):gsub('\\','/'):gsub('/+','/')
    assert(path:sub(1,1)~='/' and not path:find('[<>:"|%?%*%c]'),'Invalid ConfigFolder path')
    local parts={}
    for part in path:gmatch('[^/]+') do
        part=part:match('^%s*(.-)%s*$')
        assert(part~='' and part~='.' and part~='..' and part:sub(-1)~='.', 'Invalid ConfigFolder segment')
        table.insert(parts,part)
    end
    return #parts>0 and table.concat(parts,'/') or Library.Directory
end
local function ensureConfigTree(folder)
    if type(makefolder)~='function' then return end
    local path=''
    for part in (folder..'/Configs'):gmatch('[^/]+') do
        path=path=='' and part or path..'/'..part
        local ok,exists=false,false
        if type(isfolder)=='function' then ok,exists=pcall(isfolder,path) end
        if not ok or not exists then pcall(makefolder,path) end
    end
end
function Library:SetConfigFolder(path)
    local folder=configRoot(path or self.Directory)
    self.ConfigFolder=folder
    ensureConfigTree(folder)
    for _,name in ipairs({'SaveManager','ThemeManager'}) do
        local manager=self.Addons and self.Addons[name]
        if manager and type(manager.SetFolder)=='function' then manager:SetFolder(folder) end
    end
    for _,win in ipairs(self._Windows or {}) do win.ConfigFolder=folder end
    return folder
end
local function nativeConfigPath(lib,name)
    if type(name)~='string' and type(name)~='number' then return nil end
    local id=tostring(name):match('^%s*(.-)%s*$')
    if id=='' or id=='.' or id=='..' or id:find('[/\\<>:"|%?%*%c]') then return nil end
    return (lib.ConfigFolder or lib.Directory)..'/Configs/'..id..'.json'
end

-- Navigation preferences are library-wide like UI Scale. The user's choice is
-- stored, not the temporary layout computed for a particular screen width.
Library.PageStyle='Auto'
Library.TabStyle='Native'
local styleControls={PageStyle=setmetatable({},{__mode='k'}),TabStyle=setmetatable({},{__mode='k'})}
local function setStyle(key,v)
    local name=string.lower(tostring(v or ''))
    local style
    if name=='sidebar' or name=='left' or name=='侧边栏' then
        style='Sidebar'
    elseif name=='native' or name=='top' or name=='顶部' then
        style='Native'
    else
        style=key=='PageStyle' and 'Auto' or 'Native'
    end
    local changed=Library[key]~=style
    Library[key]=style
    Library.Flags[key]=style
    for control in pairs(styleControls[key]) do
        if control.Container.Parent and control:Get()~=style then control:_SyncStyle(style) end
    end
    if changed then
        Library:_DismissPopup()
        for _,win in ipairs(Library._Windows or {}) do
            if not win.Destroyed and win.Gui.Parent and win._LayoutNow then win._LayoutNow(false) end
        end
    end
    return style
end
function Library:SetPageStyle(style) return setStyle('PageStyle',style) end
function Library:SetTabStyle(style) return setStyle('TabStyle',style) end
function Library:_ApplyTabLayout(win) if win and win._LayoutNow then win._LayoutNow() end end

local ApplySettingsContents = nil;
function Library:Window(Opts)
    Opts = typeof(Opts)=='table' and Opts or {}
    if Opts.ConfigFolder~=nil then self:SetConfigFolder(Opts.ConfigFolder) end
    if Opts.PageStyle~=nil then self:SetPageStyle(Opts.PageStyle) end
    if Opts.TabStyle~=nil then self:SetTabStyle(Opts.TabStyle) end
    if Opts.MenuKeybind~=nil then self:SetMenuKeybind(Opts.MenuKeybind) end
    if Opts.MenuKeybindAlt~=nil then self:SetMenuKeybindAlt(Opts.MenuKeybindAlt) end
    local touch = IsMobilePlatform
    local function ui(class, parent, props)
        props.Parent = parent
        if class=='TextLabel' or class=='TextButton' or class=='TextBox' or class=='Frame' or class=='CanvasGroup' or class=='ImageLabel' or class=='ScrollingFrame' then
            props.BorderSizePixel=0
            if not props.BackgroundColor3 then props.BackgroundTransparency=1 end
        end
        return Library:CreateInstance(class,props)
    end
    local rgb,box,rect = Color3.fromHex,UDim2.fromOffset,UDim2.new
    local full = UDim2.fromScale(1,1)
    local ink,muted,line = rgb('FFFFFF'),rgb('B9B9B9'),rgb('393939')
    local function stroke(obj,c) return ui('UIStroke',obj,{Color=c,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Miter}) end
    local function label(p,str,sz)
        return ui('TextLabel',p,{Name='Label',Text=str,TextSize=sz,TextColor3=ink,
            TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,Size=full})
    end
    local Gui = ui('ScreenGui',(gethui and gethui()) or CoreGui,{
        Name='XoneScriptKTallWindow', IgnoreGuiInset=false, ResetOnSpawn=false, Enabled=true,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=45})
    local Outer = ui('CanvasGroup',Gui,{Name='Outer',GroupTransparency=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
        Size=box(730,516),Active=true,BackgroundColor3=rgb('0A0A0A')})
    stroke(Outer,rgb('000000'))
    local inner=ui('Frame',Outer,{Name='InnerOutline',Position=box(1,1),Size=rect(1,-2,1,-2),ZIndex=22})
    stroke(inner,rgb('545454'))
    local edge=ui('Frame',Outer,{Name='ClassicTopLine',Position=box(1,1),Size=rect(1,-2,0,2),BackgroundColor3=rgb('FFFFFF'),ZIndex=23})
    Library:RegisterAccentGradient(Library:CreateInstance('UIGradient',{Parent=edge,Rotation=0}))
    local AnimScale = ui('UIScale',Outer,{Scale=1})
    local header = ui('Frame',Outer,{Name='Header',BackgroundColor3=rgb('141414'),ZIndex=20})
    ui('Frame',header,{Size=rect(1,0,0,10),Position=rect(0,0,1,-10),BackgroundColor3=rgb('141414')})
    local TopLine = ui('Frame',header,{Name='TopLine',Size=rect(1,0,0,1),Position=rect(0,0,1,-1),BackgroundColor3=line})
    local drag = ui('Frame',header,{Name='DragArea',Active=true,ZIndex=2})
    local title = label(drag,tostring(Opts.Title or Opts.Name or 'XoneScriptK'),12)
    title.Name='Title'
    local logo = Opts.Logo
    if logo==nil then logo=Opts.Icon end
    if logo==nil then logo=Library._CustomLogo end
    local start=16
    if logo and Library._ResolveLogo then
        local asset=Library:_ResolveLogo(logo)
        if asset then
            local image=ui('ImageLabel',drag,{Name='TitleLogo',Size=box(22,22),Position=rect(0,13,0.5,-11),Image=asset})
            table.insert(Library._LogoInstances or {},image); start=42
        end
    end
    title.Position=box(start,0); title.Size=rect(1,-start-4,1,0)
    self:Draggable(Outer,drag)
    local Content=ui('Frame',Outer,{Name='Content'})
    local Window={Gui=Gui,Outer=Outer,Content=Content,TopLine=TopLine,Header=header,Visible=true,_Tabs={},_Pages={},_SearchMatches={}}
    local function action(name,txt)
        local b=ui('TextButton',header,{Name=name,Text=txt,TextSize=17,TextColor3=muted,AutoButtonColor=false,ZIndex=4})
        b.MouseEnter:Connect(function() b.BackgroundColor3=line; b.BackgroundTransparency=0 end)
        b.MouseLeave:Connect(function() b.BackgroundTransparency=1 end)
        return b
    end
    local hide=action('Minimize','−')
    -- The title-bar button minimizes. Hotkeys/Toggle UI retain their normal hide/show action.
    Window.Minimized=false
    function Window:Minimize()
        if self.Destroyed or Library.Unloaded or self.Minimized or not Gui.Parent then return end
        if not self.Mini then self.Mini=createMiniStrip(self,Opts,title,touch) end
        Library.CurrentlyOpen=self
        self.Minimized=true
        self:SetVisible(false)
        if self.Minimized and not self.Destroyed then self.Mini:Show(true) end
    end
    function Window:Restore()
        if self.Destroyed or Library.Unloaded then return end
        self:SetVisible(true)
    end
    function Window:HideMini()
        if self.Destroyed or not self.Minimized then return end
        self.Minimized=false
        self.Mini:Show(false)
        self:SetVisible(false)
    end
    function Window:IsMinimized() return self.Minimized==true end
    hide.Activated:Connect(function() Window:Minimize() end)
    local SearchRoot=ui('Frame',header,{Name='SearchRoot',Visible=Opts.DisableSearch~=true,ZIndex=8})
    local SearchResults=ui('ScrollingFrame',SearchRoot,{Name='Results',AnchorPoint=Vector2.new(1,0),Position=rect(1,0,1,6),
        BackgroundColor3=rgb('141414'),CanvasSize=box(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
        ScrollBarImageColor3=Library.Accent,ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,Active=true,Visible=false,ZIndex=100})
    stroke(SearchResults,line)
    ui('UIListLayout',SearchResults,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,2)})
    ui('UIPadding',SearchResults,{PaddingTop=UDim.new(0,3),PaddingRight=UDim.new(0,4),PaddingBottom=UDim.new(0,3),PaddingLeft=UDim.new(0,3)})
    Library:RegisterAccent(SearchResults,'ScrollBarImageColor3')
    local SearchInput=ui('TextBox',SearchRoot,{Name='Input',Size=full,BackgroundColor3=rgb('090909'),Text='',
        PlaceholderText=tostring(Opts.SearchPlaceholder or (touch and 'Search' or 'Search   ·   Ctrl+F')), 
        TextColor3=ink,PlaceholderColor3=muted,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,ClearTextOnFocus=false,ZIndex=101})
    ui('UIPadding',SearchInput,{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,6)})
    local rim=stroke(SearchInput,line)
    Window.SearchRoot,Window.SearchInput,Window.SearchResults=SearchRoot,SearchInput,SearchResults
    local W,H,scale,head=730,516,1,50
    -- Footer stays outside the scrolling page and shares the window's UIScale.
    Window.ConfigFolder=Library.ConfigFolder or Library.Directory
    local function bottomText(value)
        if value==nil or value==false then return '' end
        return (tostring(value):gsub('[\r\n\t]+',' '):match('^%s*(.-)%s*$'))
    end
    Window.Footer=bottomText(Opts.Footer)
    Window.Version=bottomText(Opts.Version)
    local footH=0
    local function fitFooter()
        local haveText,haveVersion=Window.Footer~='',Window.Version~=''
        if not haveText and not haveVersion then
            footH=0
            if Window.FooterBar then Window.FooterBar.Visible=false end
            return
        end
        if not Window.FooterBar then
            local foot=ui('Frame',Outer,{Name='Footer',BackgroundColor3=rgb('111111'),
                AnchorPoint=Vector2.new(0,1),Position=rect(0,2,1,-2),Active=false,ZIndex=6,ClipsDescendants=true})
            ui('Frame',foot,{Name='Separator',BackgroundColor3=rgb('303030'),Size=rect(1,0,0,1),Active=false})
            local left=label(foot,'',12)
            left.Name='FooterText';left.TextColor3=rgb('AAAAAA')
            local right=label(foot,'',12)
            right.Name='Version';right.TextColor3=rgb('AAAAAA');right.TextXAlignment=Enum.TextXAlignment.Right
            Window.FooterBar=foot;Window.FooterLabel=left;Window.VersionLabel=right
        end
        -- Use a shallower row on short phone windows; do not cover the resize handle.
        footH=(H<275 and 20 or (touch and 26 or 24))
        local left,right=Window.FooterLabel,Window.VersionLabel
        local bar=Window.FooterBar
        bar.Visible=true;bar.Size=rect(1,-4,0,footH-2)
        local leftPad=10
        local grip=Window.ResizeGrip
        local rightPad=math.max(26,grip and grip.Size.X.Offset+4 or 26)
        local room=math.max(0,W-4-leftPad-rightPad)
        local gap=haveText and haveVersion and 10 or 0
        local vw=haveVersion and (haveText and math.min(118,math.floor(room*.4)) or room) or 0
        left.Text=Window.Footer;left.Visible=haveText
        left.Position=box(leftPad,1);left.Size=rect(0,math.max(0,room-vw-gap),1,-1)
        right.Text=Window.Version;right.Visible=haveVersion
        right.Position=box(leftPad+room-vw,1);right.Size=rect(0,vw,1,-1)
    end
    local function updateFooter(key,value)
        if Window.Destroyed or Library.Unloaded then return Window end
        local text=bottomText(value)
        if Window[key]==text then return Window end
        local wasVisible=footH>0
        Window[key]=text
        if wasVisible~=(Window.Footer~='' or Window.Version~='') then
            Window._RefitScale()
        else
            fitFooter()
        end
        return Window
    end
    function Window:SetFooter(value) return updateFooter('Footer',value) end
    function Window:SetVersion(value) return updateFooter('Version',value) end
    local function bind(signal,fn)
        local c=Library:Connection(signal,fn)
        Window._binds=Window._binds or {}; table.insert(Window._binds,c)
    end
    	local function NormalizeSearch(Text)
		return string.lower((string.gsub(tostring(Text or ""), "%s+", "")));
	end;
	local function SearchScore(Text, Query)
		local Haystack = NormalizeSearch(Text);
		if Haystack == "" then return nil end;
		local Start = string.find(Haystack, Query, 1, true);
		if Start then
			return 1000 - (Start - 1) * 4 - math.max(#Haystack - #Query, 0) * 0.05;
		end;
		if Query:find("[\128-\255]") then return nil end;
		local Position = 0;
		local First, Last = nil, nil;
		local Gaps = 0;
		for I = 1, #Query do
			local Found = string.find(Haystack, string.sub(Query, I, I), Position + 1, true);
			if not Found then return nil end;
			First = First or Found;
			if Position > 0 then Gaps += Found - Position - 1 end;
			Position = Found;
			Last = Found;
		end;
		return 500 - Gaps * 3 - math.max((Last or 0) - (First or 0) - #Query, 0) * 0.2 - (First or 1);
	end;
	local function ReadableControlName(Container)
		if Container:IsA("TextLabel") or Container:IsA("TextButton") or Container:IsA("TextBox") then
			if Container.Text ~= "" then return Container.Text end;
		end;
		local Label = Container:FindFirstChild("Label", true);
		if Label and (Label:IsA("TextLabel") or Label:IsA("TextButton")) and Label.Text ~= "" then
			return Label.Text;
		end;
		local Name = string.gsub(Container.Name, "^%w+_", "");
		if Name ~= "Frame" and Name ~= "Holder" and Name ~= "Container" and Name ~= "Row" then return Name end;
		for _, Child in ipairs(Container:GetDescendants()) do
			if (Child:IsA("TextLabel") or Child:IsA("TextButton")) and Child.Text ~= "" then return Child.Text end;
		end;
		return nil;
	end;
	local function SearchTextFor(Container)
		local Parts = {};
		local Seen = {};
		local function Add(Text)
			Text = tostring(Text or "");
			if Text ~= "" and not Seen[Text] then Seen[Text] = true; table.insert(Parts, Text) end;
		end;
		Add(Container:GetAttribute("SearchTooltip"));
		if Container:IsA("TextLabel") or Container:IsA("TextButton") or Container:IsA("TextBox") then Add(Container.Text) end;
		for _, Child in ipairs(Container:GetDescendants()) do
			if Child:IsA("TextLabel") or Child:IsA("TextButton") or Child:IsA("TextBox") then Add(Child.Text) end;
			Add(Child:GetAttribute("SearchTooltip"));
		end;
		return table.concat(Parts, " ");
	end;
    local function ActivateSearchTab(tab) tab:SetActive(true) end
	function Window:RevealSearchResult(Entry)
		if not Entry or not Entry.Tab or not Entry.Tab.Page.Parent then return end;
		self:ClearSearch();
		if SearchInput:IsFocused() then SearchInput:ReleaseFocus() end;
		if Entry.TabboxPage then
			local TabboxTab = Library._SearchTabboxRefs and Library._SearchTabboxRefs[Entry.TabboxPage];
			if TabboxTab then TabboxTab:Activate() end;
		end;
		ActivateSearchTab(Entry.Tab);
		local SectionRef = Entry.Section and Library._SearchSectionRefs and Library._SearchSectionRefs[Entry.Section] or nil;
		if SectionRef and SectionRef:IsCollapsed() then SectionRef:SetCollapsed(false) end;
		local Container = Entry.Container;
		local Column = Entry.Section and Entry.Section.Parent or Entry.Column;
		if not (Container and Column) then return end;
		local Token = (self._SearchRevealToken or 0) + 1;
		self._SearchRevealToken = Token;
		task.delay(0.24, function()
			if self._SearchRevealToken ~= Token or not Container.Parent or not Column.Parent then return end;
			if not Entry.Tab.Page.Visible then return end;
			Column=Entry.Section and Entry.Section.Parent or Column
            if not Column then return end
            local Target = Column.CanvasPosition.Y + (Container.AbsolutePosition.Y - Column.AbsolutePosition.Y) / Library:_GetUIScaleOf(Column) - 8;
			Column.CanvasPosition = Vector2.new(0, math.max(0, Target));
			local Old = Container:FindFirstChild("SearchHighlight");
			if Old then Old:Destroy() end;
			local Highlight = Library:CreateInstance("UIStroke", {
				Name           = "SearchHighlight";
				Parent         = Container;
				Color          = Library.Accent;
				Thickness      = 1;
				Transparency   = 0;
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
			});
			Library:Tween(Highlight, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1;
			}):Play();
			task.delay(0.85, function() if Highlight.Parent then Highlight:Destroy() end end);
		end);
	end;
	function Window:UpdateSearch(Text)
		Text = tostring(Text or "");
		if SearchInput.Text ~= Text then SearchInput.Text = Text; return end;
		for _, Child in ipairs(SearchResults:GetChildren()) do
			if Child:IsA("GuiObject") then Child:Destroy() end;
		end;
		SearchResults.CanvasPosition = Vector2.zero;
		self._SearchMatches = {};
		local Query = NormalizeSearch(Text):sub(1,160);
		if not SearchRoot.Visible or Query == "" then SearchResults.Visible = false; return end;
		local Entries = {};
		local Order = 0;
		local function AddEntry(Entry)
			Order += 1;
			Entry.Order = Order;
			local NameScore = SearchScore(Entry.Name, Query);
			local ExtraScore = Entry.SearchText and SearchScore(Entry.SearchText, Query) or nil;
			Entry.Score = math.max(NameScore or -math.huge, ExtraScore and (ExtraScore - 80) or -math.huge);
			if Entry.Score > -math.huge then table.insert(Entries, Entry) end;
		end;
		for _,pg in ipairs(self._Pages) do
            local t=pg.LastTab or pg.Tabs[1]
            if t and pg.Name~=t.Name then AddEntry({Name=pg.Name,Tab=t,Path='Page'}) end
        end
        for _, Tab in ipairs(self._Tabs) do
			AddEntry({ Name = Tab.Name, SearchText = Tab.Name, Tab = Tab, Path = Tab.PageRef and Tab.PageRef.Name or "Tab" });
			for _, Column in ipairs({ Tab.Left, Tab.Right }) do
				for _, Section in ipairs(Column:GetChildren()) do
					if Section:IsA("GuiObject") and Section.Name:match("^Section_") then
						local Body = Section:FindFirstChild("Body");
						local SectionName = Section.Name:sub(9);
						local Title = Section:FindFirstChild("Title");
						if Title and Title:IsA("TextLabel") then SectionName = Title.Text end;
						if Body then
							AddEntry({
								Name = SectionName; SearchText = SectionName; Tab = Tab; Path = Tab.Name;
								Section = Section; Container = Section; Column = Column;
							});
							local function AddControls(Parent, TabboxPage)
								for _, Control in ipairs(Parent:GetChildren()) do
									if Control:IsA("GuiObject") and Control.Name == "Tabbox" then
										local Pages = Control:FindFirstChild("Pages");
										if Pages then
											for _, PageBody in ipairs(Pages:GetChildren()) do
												if PageBody:IsA("GuiObject") then AddControls(PageBody, PageBody) end;
											end;
										end;
									elseif Control:IsA("GuiObject") and Control.Visible then
										local ControlName = ReadableControlName(Control);
										if ControlName then
											local Path = (Tab.PageRef and Tab.PageRef.Name .. " / " or "") .. Tab.Name .. " / " .. SectionName;
											if TabboxPage then Path = Path .. " / " .. TabboxPage.Name:sub(6) end;
											AddEntry({
												Name = ControlName; SearchText = ControlName .. " " .. SearchTextFor(Control);
												Tab = Tab; Path = Path; Section = Section; Container = Control;
												Column = Column; TabboxPage = TabboxPage;
											});
										end;
									end;
								end;
							end;
							AddControls(Body, nil);
						end;
					end;
				end;
			end;
		end;
		table.sort(Entries, function(A, B)
			if math.abs(A.Score - B.Score) > 0.001 then return A.Score > B.Score end;
			return A.Order < B.Order;
		end);
		local Count = math.min(#Entries, 8);
		for I = 1, Count do self._SearchMatches[I] = Entries[I] end;
		local Rows = math.max(Count, 1);
		SearchResults.Size = box(math.min(W-100,250),math.min(H-head-10, math.min(Rows,5)*39+8));
		if Count == 0 then
			local Empty = Library:CreateInstance("TextLabel", {
				Parent = SearchResults; Size = UDim2.new(1, 0, 0, 31); BackgroundTransparency = 1;
				Text = "No results"; TextColor3 = Color3.fromHex("ADADAD"); TextSize = 13; ZIndex = 101;
			});
			if ProggyCleanFont then Empty.FontFace = ProggyCleanFont end;
		else
			for I = 1, Count do
				local Entry = Entries[I];
				local Button = Library:CreateInstance("TextButton", {
					Parent = SearchResults; Size = UDim2.new(1, 0, 0, 37); BackgroundColor3 = Color3.fromHex("141414");
					BorderSizePixel = 0; AutoButtonColor = false; Text = ""; LayoutOrder = I; ZIndex = 101;
				});
				local NameLabel = Library:CreateInstance("TextLabel", {
					Parent = Button; Position = UDim2.fromOffset(5, 2); Size = UDim2.new(1, -10, 0, 15);
					BackgroundTransparency = 1; Text = Entry.Name; TextColor3 = Color3.fromHex("FFFFFF");
					TextSize = 13; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd; ZIndex = 102;
				});
				local PathLabel = Library:CreateInstance("TextLabel", {
					Parent = Button; Position = UDim2.fromOffset(5, 17); Size = UDim2.new(1, -10, 0, 12);
					BackgroundTransparency = 1; Text = Entry.Path; TextColor3 = Color3.fromHex("ADADAD");
					TextSize = 11; TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd; ZIndex = 102;
				});
				if ProggyCleanFont then NameLabel.FontFace = ProggyCleanFont; PathLabel.FontFace = ProggyCleanFont end;
				Button.MouseEnter:Connect(function() Button.BackgroundColor3 = Color3.fromHex("303030") end);
				Button.MouseLeave:Connect(function() Button.BackgroundColor3 = Color3.fromHex("141414") end);
				Button.Activated:Connect(function() self:RevealSearchResult(Entry) end);
			end;
		end;
		SearchResults.Visible = true;
	end;
	function Window:ClearSearch()
		SearchInput.Text = "";
		SearchResults.Visible = false;
		self._SearchMatches = {};
	end;
	function Window:FocusSearch()
		if SearchRoot.Visible and self.Visible and Gui.Enabled then SearchInput:CaptureFocus() end;
	end;
	function Library:UpdateSearch(Text)
		local Win = self.CurrentlyOpen;
		if Win and Win.UpdateSearch then Win:UpdateSearch(Text) end;
	end;
	Library:Connection(SearchInput:GetPropertyChangedSignal("Text"), function()
		Window:UpdateSearch(SearchInput.Text);
	end);

    local function contains(obj,x,y)
        local p,s=obj.AbsolutePosition,obj.AbsoluteSize
        return x>=p.X and y>=p.Y and x<p.X+s.X and y<p.Y+s.Y
    end
    SearchInput.Focused:Connect(function()
        Library:_DismissPopup(); rim.Color=Library.Accent
        if SearchInput.Text~='' then Window:UpdateSearch(SearchInput.Text) end
    end)
    SearchInput.FocusLost:Connect(function(enter)
        rim.Color=line
        if enter and Window._SearchMatches[1] then Window:RevealSearchResult(Window._SearchMatches[1]) end
    end)
    bind(UserInputService.InputBegan,function(i,processed)
        if Library._KeyCapture or Library._CapturedInput==i or not Window.Visible or Library.CurrentlyOpen~=Window then return end
        if i.KeyCode==Enum.KeyCode.Escape then
            Library:_DismissPopup(); Window:ClearSearch()
            if SearchInput:IsFocused() then SearchInput:ReleaseFocus() end
        elseif not processed and i.KeyCode==Enum.KeyCode.F and not UserInputService:GetFocusedTextBox() and
           (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then Window:FocusSearch()
        elseif SearchResults.Visible and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1) then
            local x,y=Library:_Point(i)
            if not contains(SearchRoot,x,y) and not contains(SearchResults,x,y) then Window:ClearSearch() end
        end
    end)
    	local PageIcons = {
		["crosshair"] = { 16898613044, 453, 869 },
		["users"] = { 16898613869, 967, 98 },
		["eye"] = { 16898613353, 771, 563 },
		["settings"] = { 16898613777, 771, 257 },
		["layers"] = { 16898613509, 98, 967 },
		["home"] = { 16898613509, 820, 147 },
		["sword"] = { 16898613777, 710, 967 },
		["box"] = { 16898612819, 771, 196 },
		["image"] = { 16898613509, 306, 918 },
		["folder"] = { 16898613353, 404, 967 },
		["sliders"] = { 16898613777, 404, 771 },
		["play"] = { 16898613699, 918, 257 },
		["wrench"] = { 16898613869, 820, 906 },
		["files"] = { 16898613353, 771, 710 },
		["monitor"] = { 16898613613, 404, 820 },
		["target"] = { 16898613869, 514, 771 },
		["palette"] = { 16898613613, 453, 918 },
		["layout-grid"] = { 16898613509, 918, 404 },
	}
	PageIcons.house = PageIcons.home
	local function Initial(value)
		local text = tostring(value or "")
		if text == "" then return "?" end
		local stop = utf8.offset(text, 2) or (#text + 1)
		return string.upper(string.sub(text, 1, stop - 1))
	end
	local function ResolvePageIcon(Icon)
		local sprite = type(Icon) == "string" and PageIcons[string.lower(Icon)]
		if sprite then return "rbxassetid://" .. tostring(sprite[1]), nil, sprite end
		if typeof(Icon) == "number" then return "rbxassetid://" .. tostring(Icon), nil end;
		if typeof(Icon) == "string" and Icon ~= "" then
			if string.match(Icon, "^%d+$") then return "rbxassetid://" .. Icon, nil end;
			if string.match(Icon, "^rbxassetid://") or string.match(Icon, "^rbxasset://")
				or string.match(Icon, "^rbxthumb://") or string.match(Icon, "^https?://") then
				return Icon, nil;
			end;
			return nil, Initial(Icon);
		end;
		return nil, nil;
	end;

    local function strip(name,z)
        local bar=ui('ScrollingFrame',Content,{Name=name,CanvasSize=box(0,0),ScrollingDirection=Enum.ScrollingDirection.X,
            ScrollBarThickness=2,ScrollBarImageColor3=line,ClipsDescendants=true,Active=true,Visible=false,ZIndex=z,
            ElasticBehavior=Enum.ElasticBehavior.Never})
        return bar
    end
    Window.PageBar=strip('PageBar',5); Window.TabBar=strip('TabBar',4)
    local rail=ui('Frame',Content,{Name='RailLine',BackgroundColor3=line,ZIndex=3,Active=false,Interactable=false})
    -- XoneScriptK / two-level navigation. Decorations never own input or canvas size.
    local Nav={}
    do
        local function deco(parent,name,color,z)
            return ui('Frame',parent,{Name=name,BackgroundColor3=rgb(color),BorderSizePixel=0,
                Active=false,Interactable=false,Selectable=false,ZIndex=z,Visible=false})
        end
        local pageDeck=deco(Content,'PageDeck','101010',2)
        local tabDeck=deco(Content,'TabDeck','141414',2)
        local seam=deco(Content,'PageDivider','363636',3)
        local rule=deco(tabDeck,'TabBaseline','383838',2)
        local counter=deco(Content,'TabIndex','141414',6)
        counter.BackgroundTransparency=1
        local function typeLabel(name,txt,x,w,c)
            local t=label(counter,txt,12)
            t.Name=name;t.Position=box(x,0);t.Size=rect(0,w,1,0)
            t.TextColor3=rgb(c);t.TextXAlignment=Enum.TextXAlignment.Center
            t.Active=false;t.Interactable=false;t.Selectable=false
            return t
        end
        local number=typeLabel('Current','01',1,18,'EAEAEA')
        local total=typeLabel('Total','02',30,18,'858585')
        local slash=deco(counter,'Slash','636363',1)
        slash.Visible=true;slash.Size=box(1,10);slash.Position=rect(0,24,.5,-5);slash.Rotation=20
        Window.NavChrome={Pages=pageDeck,Tabs=tabDeck,Divider=seam,Rule=rule,Counter=counter}
        function Nav.layout(side,pageHeight,ch,show,vertical)
            local bar,sub=Window.PageBar,Window.TabBar
            local top=bar.Visible and side==0
            pageDeck.Visible=bar.Visible
            seam.Visible=top
            if top then
                pageDeck.Position=box(2,0);pageDeck.Size=box(W-4,pageHeight+7)
                seam.Position=box(2,pageHeight+7);seam.Size=box(W-4,1)
            elseif bar.Visible then
                pageDeck.Position=box(2,0);pageDeck.Size=box(side-2,ch)
            end
            tabDeck.Visible=show;rule.Visible=show
            if not show then counter.Visible=false;return end
            tabDeck.Position=sub.Position;tabDeck.Size=sub.Size
            if vertical then
                rule.Size=rect(0,1,1,0);rule.Position=rect(1,-4,0,0)
            else
                rule.Size=rect(1,0,0,1);rule.Position=rect(0,0,1,-3)
            end
        end
        function Nav.ordinal(tab,animated)
            local sub=Window.TabBar
            if not tab or not sub.Visible then counter.Visible=false; return end
            local vertical=Window._Layout.VerticalTabs
            local items=tab.PageRef and tab.PageRef.Tabs or Window._Tabs
            local count=#items
            local space=vertical and sub.Size.Y.Offset-sub.CanvasSize.Y.Offset or sub.Size.X.Offset-sub.CanvasSize.X.Offset
            local ok=count<100 and space>=(vertical and 42 or 66)
            local changed=Nav.last~=tab
            Nav.last=tab;counter.Visible=ok
            if not ok then return end
            local x,y=sub.Position.X.Offset,sub.Position.Y.Offset
            local w,h=sub.Size.X.Offset,sub.Size.Y.Offset
            counter.Size=box(49,18)
            counter.Position=vertical and box(x+25,y+h-28) or box(x+w-57,y+math.floor((h-20)/2))
            local num=tab._NavOrder or 1
            number.Text=string.format('%02d',num); total.Text=string.format('%02d',count)
            local tint=Library.Accent
            number.TextColor3=ink:Lerp(tint,0.38)
            if changed and animated and Window.Visible and not Library._ReduceAnimations then
                number.TextTransparency=0.5
                Library:_Motion(number,0.18,{TextTransparency=0})
            elseif not animated then
                Library:_StopMotion(number,false);number.TextTransparency=0
            end
        end
    end

    local empty=label(Content,'No tabs yet',14); empty.TextColor3=muted; empty.TextXAlignment=Enum.TextXAlignment.Center
    -- XoneScriptK / Page rail 1.1
    -- One shared focus surface on the scroll canvas. Buttons stay fixed and
    -- clickable while the light moves; only the selected page owns the shine.
    local pageFocus=ui('Frame',Window.PageBar,{
        Name='PageFocus',Size=box(0,0),Position=box(0,0),BackgroundColor3=ink,
        BackgroundTransparency=0,Active=false,Interactable=false,Visible=false,ZIndex=1
    })
    Window.PageIndicator=pageFocus
    local wash=Library:CreateInstance('UIGradient',{
        Parent=pageFocus,Name='Falloff',Rotation=0,
        Transparency=NewNumberSequence({
            NewNumberSequenceKeypoint(0,0.80),NewNumberSequenceKeypoint(0.16,0.87),
            NewNumberSequenceKeypoint(0.55,0.94),NewNumberSequenceKeypoint(1,1)
        })
    })
    local spine=ui('Frame',pageFocus,{Name='Spine',Active=false,Interactable=false,
        BackgroundColor3=ink,Size=box(0,0),ZIndex=2})
    local selectedPage,selectionSide,selectionWidth,selectionHeight
    local function placeSelection(animated)
        local current=Window._ActivePage
        if not current or not Window.PageBar.Visible then
            Library:_StopMotion(pageFocus,false)
            pageFocus.Visible=false
            if selectedPage then selectedPage.Mark.Visible=false end
            selectedPage=nil
            return
        end
        local side=Window._PageBarW
        local vertical=side>0
        local w,h=current.Button.Size.X.Offset,current.Button.Size.Y.Offset
        local destination=current.Button.Position
        local changed=selectedPage~=current
        local reflow=selectionSide~=side or selectionWidth~=w or selectionHeight~=h
        if selectedPage and changed then selectedPage.Mark.Visible=false end
        if reflow then
            wash.Rotation=vertical and 0 or 90
            pageFocus.Size=box(w,h)
            if vertical then
                spine.Position=box(0,5); spine.Size=box(3,h-10)
            else
                local span=math.clamp(math.floor(w*0.62),30,68)
                spine.Position=box(math.floor((w-span)/2),0); spine.Size=box(span,2)
            end
        end
        local tint=Library.Accent
        if tint.R+tint.G+tint.B<0.95 then tint=ink end
        pageFocus.BackgroundColor3=ink:Lerp(tint,0.32)
        spine.BackgroundColor3=tint
        local mark=current.Mark
        if changed or reflow then
            local g=mark:FindFirstChildOfClass('UIGradient')
            g.Rotation=vertical and 90 or 0
            g.Offset=vertical and Vector2.new(0,flowOffset().X) or flowOffset()
        end
        mark.Visible=true
        local slide=changed and selectedPage~=nil and animated and Window.Visible and not reflow
        pageFocus.Visible=true
        if changed or reflow or not animated then
            -- Use the current interpolated position on a rapid second selection.
            -- Skip long journeys when search jumps outside the visible viewport.
            local maxTravel=vertical and Window.PageBar.Size.Y.Offset or Window.PageBar.Size.X.Offset
            local distance=vertical and math.abs(pageFocus.Position.Y.Offset-destination.Y.Offset)
                or math.abs(pageFocus.Position.X.Offset-destination.X.Offset)
            if distance>maxTravel then slide=false end
            Library:_Motion(pageFocus,slide and 0.22 or 0,{Position=destination})
        end
        selectedPage,selectionSide,selectionWidth,selectionHeight=current,side,w,h
    end
    -- Keep the icon and caption centred as one group. TextBounds can change
    -- once the cached font loads, so only the horizontal icon is adjusted.
    local function rowIcon(p)
        local w=p.Button.Size.X.Offset
        local bounds=p.Label.TextBounds
        local measured=bounds and bounds.X or 0
        if measured<=0 then measured=(utf8.len(p.Name) or #p.Name)*5 end
        local length=math.clamp(measured,0,math.max(0,w-28))
        return rect(.5,-math.floor(length/2)-11,.5,-7)
    end
    local function paintPage(p,active,animated)
        local side=Window._PageBarW
        local narrow=side==0
        local hover=p.Hover and not active
        local key=active and 2 or hover and 1 or 0
        local w=p.Button.Size.X.Offset
        if p._pageKey==key and p._pageSide==side and p._pageTint==Library.Accent and p._pageW==w then return end
        local dt=(animated and p._pageSide==side and Window.Visible) and (active and 0.20 or 0.15) or 0
        p._pageKey,p._pageSide,p._pageTint,p._pageW=key,side,Library.Accent,w
        local icon=p.IconImage
        local compact=side>0 and side<80
        if p._iconOnly~=compact then
            p._iconOnly=compact
            p.Label.Visible=not (compact and icon~=nil)
            p.Label.Text=compact and not icon and Initial(p.Name) or p.Name
        end
        local rowWithIcon=narrow and icon and w>=78 and (utf8.len(p.Name) or #p.Name)*6+26<=w
        local left=rowWithIcon and 23 or (narrow or compact) and 3 or icon and (side>110 and 35 or 26) or 10
        local shift=(narrow or compact) and 0 or active and (side>110 and 4 or 3) or hover and 1 or 0
        local idle=rgb('A0A0A0')
        local col=active and Library.Accent or hover and rgb('E0E0E0') or idle
        if col.R+col.G+col.B<0.95 then col=ink end
        p.Label.TextXAlignment=(narrow or compact) and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        Library:_Motion(p.Label,dt,{
            Position=box(left+shift,0),Size=rect(1,-left-shift-3,1,0),TextColor3=active and ink or col
        })
        if icon then
            icon.Visible=not narrow or rowWithIcon==true
            local point=narrow and rowIcon(p) or compact and rect(.5,-7,.5,-7) or rect(0,(side>110 and 11 or 6)+shift,.5,-7)
            Library:_Motion(icon,dt,{ImageColor3=col,Position=point})
        end
        Library:_Motion(p.Button,dt,{BackgroundTransparency=hover and 0.72 or 1})
    end
    -- Tab focus / raised graphite surface, fine rim, luminous edge on the content side.
    -- Only this one surface moves. The buttons, labels and mouse/touch targets stay put.
    local tabFocus=ui('Frame',Window.TabBar,{
        Name='TabFocus',Size=box(0,0),Position=box(0,0),Visible=false,
        Active=false,Interactable=false,BackgroundTransparency=1,ZIndex=1
    })
    Window.TabIndicator=tabFocus
    local beam=ui('Frame',tabFocus,{
        Name='Beam',Size=box(0,0),BackgroundColor3=ink,Active=false,Interactable=false,ZIndex=4
    })
    do
        local function surface(parent,name,color,z)
            return ui('Frame',parent,{Name=name,BackgroundColor3=rgb(color),Size=full,
                BackgroundTransparency=0,Active=false,Interactable=false,Selectable=false,ZIndex=z})
        end
        local rim=surface(tabFocus,'TabRim','454545',1)
        local panel=surface(rim,'Graphite','191919',1)
        panel.Position=box(1,1);panel.Size=rect(1,-2,1,-2)
        local bloom=surface(panel,'Glow','FFFFFF',2)
        local wash=Library:CreateInstance('UIGradient',{
            Parent=bloom,Name='Wash',Rotation=90,
            Transparency=NewNumberSequence({
                NewNumberSequenceKeypoint(0,0.971),NewNumberSequenceKeypoint(0.60,0.925),
                NewNumberSequenceKeypoint(0.91,0.86),NewNumberSequenceKeypoint(1,0.81)
            })
        })
        local penumbra=surface(beam,'Halo','FFFFFF',1)
        local haze=Library:CreateInstance('UIGradient',{Parent=penumbra,Name='Feather',Rotation=90,
            Transparency=NewNumberSequence({NewNumberSequenceKeypoint(0,1),
                NewNumberSequenceKeypoint(.68,.966),NewNumberSequenceKeypoint(1,.825)})})
        -- An interrupted switch starts at the live focus position. A new tab group or
        -- layout axis snaps to its own coordinates instead of crossing unrelated labels.
        function Nav.focus(w,h,vertical,tint,reflow,slide,enter)
            if reflow then
                tabFocus.Size=box(w,h)
                rim.Position=box(2,2)
                rim.Size=vertical and box(w-6,h-4) or box(w-4,h-5)
                wash.Rotation=vertical and 0 or 90
                haze.Rotation=wash.Rotation
                penumbra.Position=vertical and box(-8,0) or box(0,-8)
                penumbra.Size=vertical and rect(0,8,1,0) or rect(1,0,0,8)
            end
            rim.BackgroundColor3=rgb('292929'):Lerp(tint,0.15)
            bloom.BackgroundColor3=ink:Lerp(tint,0.60)
            beam.BackgroundColor3=tint
            penumbra.BackgroundColor3=tint
            local len=vertical and math.max(12,h-12) or math.max(24,w-12)
            local function fit(length)
                local start=math.floor(((vertical and h or w)-length)/2)
                if vertical then return {Position=box(w-5,start),Size=box(2,length)} end
                return {Position=box(start,h-4),Size=box(length,2)}
            end
            if slide and not Library._ReduceAnimations then
                -- Retract and expand without resetting on rapid input. _Motion cancels
                -- the old completion guard and a layout change snaps to the new axis.
                Library:_Motion(beam,.085,fit(math.max(10,math.floor(len*.50))),function()
                    Library:_Motion(beam,.20,fit(len))
                end)
            elseif enter and not Library._ReduceAnimations then
                Library:_Motion(beam,0,fit(math.max(8,math.floor(len*.36))))
                Library:_Motion(beam,.23,fit(len))
            else
                Library:_Motion(beam,0,fit(len))
            end
        end
    end
    local lastTab,lastAxis,lastW,lastH,lastX,lastY
    local function alignTab(animated)
        local t=Window.ActiveTab
        local bar=Window.TabBar
        if not t or not bar.Visible or not t.Button.Visible then
            if lastTab then lastTab.Mark.Visible=false end
            Library:_StopMotion(tabFocus,false);Library:_StopMotion(beam,false)
            tabFocus.Visible=false;lastTab=nil
            Nav.ordinal(nil,false)
            return
        end
        local vertical=Window._Layout.VerticalTabs
        local w,h=t.Button.Size.X.Offset,t.Button.Size.Y.Offset
        local pos=t.Button.Position
        local x,y=pos.X.Offset,pos.Y.Offset
        local changed=t~=lastTab
        local reflow=vertical~=lastAxis or w~=lastW or h~=lastH or not lastTab
        local tint=Library.Accent
        if tint.R+tint.G+tint.B<0.95 then tint=ink end
        if changed and lastTab then lastTab.Mark.Visible=false end
        local mark=t.Mark
        if changed or reflow then
            local g=mark:FindFirstChildOfClass('UIGradient')
            g.Rotation=vertical and 90 or 0
            local off=flowOffset()
            g.Offset=vertical and Vector2.new(0,off.X) or off
        end
        mark.Visible=true;tabFocus.Visible=true
        local motion=changed and animated and Window.Visible and not Library._ReduceAnimations
        local slide=motion and not reflow and lastTab and lastTab.PageRef==t.PageRef and lastTab.Button.Visible
        if slide then
            local p=tabFocus.Position
            local distance=vertical and math.abs(p.Y.Offset-y) or math.abs(p.X.Offset-x)
            local extent=vertical and bar.Size.Y.Offset or bar.Size.X.Offset
            if distance>=extent then slide=false end
        end
        Nav.focus(w,h,vertical,tint,reflow,slide,motion and not slide)
        if changed or reflow or x~=lastX or y~=lastY or not animated then
            Library:_Motion(tabFocus,slide and .205 or 0,{Position=pos})
        end
        Nav.ordinal(t,motion)
        lastTab,lastAxis,lastW,lastH,lastX,lastY=t,vertical,w,h,x,y
    end
    local function navButton(parent,name,text,isPage)
        local b=ui('TextButton',parent,{Name=name,Text='',BackgroundColor3=line,BackgroundTransparency=1,AutoButtonColor=false})
        local lbl=label(b,text,12)
        lbl.TextXAlignment=Enum.TextXAlignment.Center
        if isPage then
            b.ZIndex=3
            local sweep=ui('Frame',spine,{Name='Selected',Active=false,Interactable=false,Size=full,
                BackgroundColor3=ink,BackgroundTransparency=0.32,Visible=false,ZIndex=2})
            Library:_FlowLine(sweep).Name='PageSweep'
            return b,lbl,sweep
        end
        b.ZIndex=3
        local mark=ui('Frame',beam,{Name='Selected',Size=full,BackgroundColor3=ink,
            BackgroundTransparency=0.20,Active=false,Interactable=false,Visible=false,ZIndex=2})
        Library:_FlowLine(mark).Name='TabSweep'
        return b,lbl,mark
    end
    local function paint(t,active,animate)
        if t.Tabs then return paintPage(t,active,animate) end
        local hover=not active and t.Hover and t.Button.Visible
        local key=active and 2 or hover and 1 or 0
        local vertical=Window._Layout and Window._Layout.VerticalTabs or false
        if key==t._navKey and t._navAxis==vertical and t._navAccent==Library.Accent then return end
        local dt=(animate and Window.Visible and t.Button.Visible and t._navAxis==vertical) and 0.16 or 0
        t._navKey,t._navAxis,t._navAccent,t._paintedActive=key,vertical,Library.Accent,active
        local color=active and ink or hover and rgb('E1E1E1') or rgb('ACACAC')
        local lift=not vertical and (active and -2 or -1) or 0
        local nudge=vertical and (active and 2 or hover and 1 or 0) or 0
        Library:_Motion(t.Label,dt,{TextColor3=color,Position=box(nudge,lift)})
        Library:_Motion(t.Button,dt,{BackgroundTransparency=hover and 0.74 or 1})
    end
    local function paintNav(animated)
        placeSelection(animated)
        alignTab(animated)
        for _,p in ipairs(Window._Pages) do paint(p,p==Window._ActivePage,animated) end
        for _,t in ipairs(Window._Tabs) do paint(t,t.Active,animated) end
    end
    local function wire(t,fn)
        t.Button.Activated:Connect(fn)
        t.Button.MouseEnter:Connect(function() if not touch then t.Hover=true; paint(t,t==Window._ActivePage or t.Active==true,true) end end)
        t.Button.MouseLeave:Connect(function() if t.Hover then t.Hover=false; paint(t,t==Window._ActivePage or t.Active==true,true) end end)
    end
    Window._RefreshPageButtons=paintNav
    Library:OnAccent(function() if Gui.Parent then paintNav(false) end end)
    -- The new content is visible immediately. The existing fade layer adds
    -- only a light tint; it never intercepts clicks or masks the entire page.
    local curtain=ui('Frame',Content,{Name='TabFade',BackgroundColor3=Outer.BackgroundColor3,
        BackgroundTransparency=1,Visible=false,Active=false,Interactable=false,ZIndex=3})
    local function enterTab(tab)
        if not tab or not Window.Visible or Library._ReduceAnimations then return end
        local rate=math.max(.05,Library.AnimationSpeed or 1)
        tab.Page.Position=tab._PageHome+box(0,8)
        curtain.Size=tab.Page.Size;curtain.Position=tab._PageHome
        curtain.BackgroundTransparency=0.82;curtain.Visible=true
        Library:_Motion(tab.Page,math.min(0.16,0.24*rate),{Position=tab._PageHome})
        Library:_Motion(curtain,math.min(0.11,0.16*rate),{BackgroundTransparency=1},function() curtain.Visible=false end)
    end
    local function reveal(bar,list,vertical,w,h,itemW,itemH,selected)
        local extent=math.max(0,#list*((vertical and itemH or itemW)+4)-4)
        local length=vertical and h or w
        bar.ScrollingDirection=vertical and Enum.ScrollingDirection.Y or Enum.ScrollingDirection.X
        bar.Size=box(w,h); bar.CanvasSize=vertical and box(0,extent) or box(extent,0)
        local scroll=vertical and bar.CanvasPosition.Y or bar.CanvasPosition.X
        for k,v in ipairs(list) do
            local off=(k-1)*((vertical and itemH or itemW)+4)
            v.Button.Position=vertical and box(0,off) or box(off,0)
            v.Button.Size=box(itemW,itemH)
            v._NavOrder=k
            if v.Divider then v.Divider.Visible=not vertical and k<#list end
            if v==selected then
                if scroll>off then scroll=off elseif off+(vertical and itemH or itemW)>scroll+length then
                    scroll=off+(vertical and itemH or itemW)-length
                end
            end
        end
        scroll=math.clamp(scroll,0,math.max(0,extent-length))
        bar.CanvasPosition=vertical and Vector2.new(0,scroll) or Vector2.new(scroll,0)
    end
    local function layout(animated)
        Library:_StopMotion(curtain,false); curtain.Visible=false
        local pages=Window._Pages
        local many=#pages>1
        local narrow=W<550
        local pageHeight=touch and 39 or 36
        local row=touch and 38 or 34
        local inset=touch and 8 or 12
        local useRail=many and (Library.PageStyle=='Sidebar' or (Library.PageStyle=='Auto' and not narrow))
        local side=useRail and (W>=710 and 136 or W>=410 and 106 or 52) or 0
        local padTop=many and not useRail and (pageHeight+6) or 0
        local ch=H-head-(footH>0 and (footH+(H<275 and 0 or 4)) or inset)
        local bar,sub=Window.PageBar,Window.TabBar
        bar.Visible=many; rail.Visible=side>0
        Window._PageBarW=side
        if many then
            bar.Position=box(8,side==0 and 5 or 10)
            rail.Position=box(side,0);rail.Size=box(1,ch)
            if side==0 then
                local bw=math.max(72,math.floor((W-16-(#pages-1)*4)/#pages))
                reveal(bar,pages,false,W-16,pageHeight,bw,pageHeight,Window._ActivePage)
            else
                reveal(bar,pages,true,side-16,ch-10,side-18,pageHeight,Window._ActivePage)
            end
        end
        local tabs=Window._ActivePage and Window._ActivePage.Tabs or Window._Tabs
        local show=#tabs>1
        local vertical=show and Library.TabStyle=='Sidebar' and not narrow and (side==0 or W>=715)
        local x,y=side+inset,padTop+4
        sub.Visible=show
        if show then
            sub.Position=box(x,y)
            if vertical then
                reveal(sub,tabs,true,104,ch-y,100,row,Window.ActiveTab); x+=112
            else
                local width=W-x-inset
                local tw=math.clamp(math.floor((width+4)/#tabs)-4,78,92)
                reveal(sub,tabs,false,width,row,tw,row,Window.ActiveTab); y+=row+3
            end
        end
        Nav.layout(side,pageHeight,ch,show,vertical)
        local pageW,pageH=W-x-inset,ch-y
        Window.Compact=pageW<470
        Window._Layout={W=W,H=H,Scale=scale,PageW=pageW,PageH=pageH,Top=y,Left=x,Side=side,Stacked=Window.Compact,VerticalTabs=vertical,HasSub=show,FooterH=footH}
        local home=box(x,y);local size=box(pageW,pageH)
        for _,t in ipairs(Window._Tabs) do
            local inPage=t.PageRef==Window._ActivePage
            if t.Button.Visible~=inPage then t.Button.Visible=inPage end
            local wasSliding=running[t.Page]~=nil
            if wasSliding then Library:_StopMotion(t.Page,false) end
            if wasSliding or not t._PageHome or t._PageHome.X.Offset~=x or t._PageHome.Y.Offset~=y then
                t._PageHome=home;t.Page.Position=home
            end
            if t._width~=pageW or t._height~=pageH then
                t._width,t._height=pageW,pageH
                t.Page.Size=size
            end
            if t._stacked~=Window.Compact or t._ColumnsDirty then t:_Reflow(Window.Compact) end
        end
        empty.Visible=#tabs==0; empty.Position=box(x,y); empty.Size=box(pageW,pageH)
        paintNav(animated==true)
    end
    Window._LayoutNow=layout

    -- Selection changes are not viewport changes. Keep each tab's content
    -- tree, scroll position and column assignment intact until geometry changes.
    local function scrollTo(bar,item,vertical)
        if not item or not bar.Visible then return end
        local pos,size=item.Button.Position,item.Button.Size
        local a=vertical and pos.Y.Offset or pos.X.Offset
        local b=a+(vertical and size.Y.Offset or size.X.Offset)
        local length=vertical and bar.Size.Y.Offset or bar.Size.X.Offset
        local current=vertical and bar.CanvasPosition.Y or bar.CanvasPosition.X
        local nextPos=current
        if a<current then nextPos=a elseif b>current+length then nextPos=b-length end
        if current~=nextPos then
            bar.CanvasPosition=vertical and Vector2.new(0,nextPos) or Vector2.new(nextPos,0)
        end
    end
    local function selectTab(page,tab)
        local prev,oldPage=Window.ActiveTab,Window._ActivePage
        if tab==prev and page==oldPage and (not tab or tab.Active) then return end
        Library:_DismissPopup()
        if SearchInput.Text~='' or SearchResults.Visible then Window:ClearSearch() end
        if Library._CancelControlDrag then Library._CancelControlDrag() end
        Window._SearchRevealToken=(Window._SearchRevealToken or 0)+1
        if prev then
            prev.Active=false;prev.Hover=false
            prev.Page.Visible=false
            if running[prev.Page] then
                Library:_StopMotion(prev.Page,false)
                prev.Page.Position=prev._PageHome
            end
            if not prev.Left.ScrollingEnabled then prev.Left.ScrollingEnabled=true end
            if not prev.Right.ScrollingEnabled then prev.Right.ScrollingEnabled=true end
        end
        Window._ActivePage=page;Window.ActiveTab=tab
        if tab then
            if page then page.LastTab=tab end
            tab.Active=true;tab.Hover=false
        end
        if Window.Minimized and Window.Mini then Window.Mini:Refresh() end

        -- Resolve preview visibility first. If it needs a different amount of
        -- space, the following pass sizes the host and lays out the tabs once.
        Window._SwitchingTab=true
        for _,obj in ipairs(Window._Satellites or {}) do
            if not obj.Destroyed and obj._RefreshBinding then obj:_RefreshBinding() end
        end
        Window._SwitchingTab=nil
        local family=page and page.Tabs or Window._Tabs
        local spec=Window._Layout
        local fullPass=not spec or spec.W~=W or spec.H~=H or spec.Scale~=scale or
            spec.HasSub~=(#family>1) or (tab and not tab._PageHome)
        local animate=prev~=nil and Window.Visible
        if fullPass then
            layout(animate)
        else
            if oldPage~=page then
                if oldPage then
                    for _,t in ipairs(oldPage.Tabs) do
                        t.Button.Visible=false
                        if t.Hover then t.Hover=false;paint(t,false,false) end
                    end
                end
                for _,t in ipairs(family) do t.Button.Visible=true end
                if #family>1 then
                    local bar=Window.TabBar
                    local row=touch and 38 or 34
                    if spec.VerticalTabs then
                        reveal(bar,family,true,104,bar.Size.Y.Offset,100,row,tab)
                    else
                        local width=bar.Size.X.Offset
                        local tw=math.clamp(math.floor((width+4)/#family)-4,78,92)
                        reveal(bar,family,false,width,row,tw,row,tab)
                    end
                end
                empty.Visible=#family==0
                scrollTo(Window.PageBar,page,spec.Side>0)
                placeSelection(animate)
                if oldPage then paint(oldPage,false,animate) end
                if page then paint(page,true,animate) end
            else
                scrollTo(Window.TabBar,tab,spec.VerticalTabs)
            end
            alignTab(animate)
            if prev then paint(prev,false,animate) end
            if tab then paint(tab,true,animate) end
        end
        if Window._PlaceAfterSwitch then
            Window._PlaceAfterSwitch=nil
            local preview=Window._PreviewDock
            if preview and not preview.Destroyed then preview:_Place() end
        end
        if tab then
            if tab._ColumnsDirty then tab:_Reflow(Window.Compact) end
            tab.Page.Visible=true
        end
        if animate and tab and not Library._ReduceAnimations then
            enterTab(tab)
        elseif curtain.Visible then
            Library:_StopMotion(curtain,false);curtain.Visible=false
        end
    end
    	local PageApi = {};
	PageApi.__index = PageApi;
	function PageApi:AddTab(NameOrOpts)
		local TabOpts = typeof(NameOrOpts) == "table" and NameOrOpts or { Name = tostring(NameOrOpts) };
		local Copy = {};
		for K, V in pairs(TabOpts) do Copy[K] = V end;
		Copy.Page = self;
		return Window:Tab(Copy);
	end;
	PageApi.Tab = PageApi.AddTab;
	function PageApi:Select()
		Window:SetPage(self);
		return self;
	end;
	PageApi.Show = PageApi.Select;
	function PageApi:GetTabs()
		return self.Tabs;
	end;
	function PageApi:GetTab(Name)
		for _, T in ipairs(self.Tabs) do
			if T == Name or T.Name == Name then return T end;
		end;
		return nil;
	end;

    function Window:AddPage(name,icon)
        if type(name)=='table' then icon=name.Icon or icon; name=name.Name or name.Title or name.Text end
        local p=setmetatable({Name=tostring(name or 'Page '..(#self._Pages+1)),Icon=icon,Window=self,Tabs={}},PageApi)
        p.IconAsset,p.Glyph,p.Sprite=ResolvePageIcon(icon)
        table.insert(self._Pages,p)
        if #self._Pages==1 then
            self._ActivePage=p
            for _,t in ipairs(self._Tabs) do
                t.PageRef=p; table.insert(p.Tabs,t); if t.Active then p.LastTab=t end
            end
        end
        p.Button,p.Label,p.Mark=navButton(self.PageBar,'Page_'..p.Name,p.Name,true)
        if p.IconAsset then
            p.IconImage=ui('ImageLabel',p.Button,{Name='Icon',Size=box(15,15),Image=p.IconAsset,
                ImageRectSize=p.Sprite and Vector2.new(48,48) or Vector2.zero,
                ImageRectOffset=p.Sprite and Vector2.new(p.Sprite[2],p.Sprite[3]) or Vector2.zero,ScaleType=Enum.ScaleType.Fit})
        end
        if p.IconImage then
            p.Label:GetPropertyChangedSignal('TextBounds'):Connect(function()
                if not Window.Destroyed and Window._PageBarW==0 and p.IconImage.Visible then
                    local point=rowIcon(p)
                    if p.IconImage.Position~=point then p.IconImage.Position=point end
                end
            end)
        end
        p.Divider=ui('Frame',p.Button,{Name='PageTick',Visible=false,Active=false,Interactable=false,
            Position=rect(1,1,.5,-6),Size=box(1,12),BackgroundColor3=rgb('373737')})
        wire(p,function() self:SetPage(p) end)
        layout(); return p
    end
    Window.Page=Window.AddPage
    function Window:GetPage(name)
        for _,p in ipairs(self._Pages) do if name==p or name==p.Name then return p end end
    end
    function Window:SetPage(name)
        local p=self:GetPage(name)
        if p then selectTab(p,p.LastTab or p.Tabs[1]) end
        return self._ActivePage
    end
    function Window:Tab(opts)
        if type(opts)~='table' then opts={Name=opts} end
        local name=tostring(opts.Name or opts.Title or opts.Text or 'Tab')
        local t={Name=name,PageRef=self:GetPage(opts.Page) or self._ActivePage,Active=false,_Sections={}}
        t.Button,t.Label,t.Mark=navButton(self.TabBar,'Tab_'..name,opts.DisplayName or name,false)
        t.Bg=t.Button; t.TopGradient=t.Mark
        t.Page=ui('Frame',Content,{Name='Page_'..name,ClipsDescendants=true,Visible=false})
        local function column(colName)
            local col=ui('ScrollingFrame',t.Page,{Name=colName,CanvasSize=box(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
                ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=touch and 3 or 4,ScrollBarImageTransparency=0.28,
                ClipsDescendants=true,Active=true})
            Library:RegisterAccent(col,'ScrollBarImageColor3')
            ui('UIListLayout',col,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,10)})
            ui('UIPadding',col,{PaddingTop=UDim.new(0,7),PaddingLeft=UDim.new(0,2),PaddingRight=UDim.new(0,7),PaddingBottom=UDim.new(0,14)})
            return col
        end
        t.Left,t.Right=column('Left'),column('Right')
        local function onRemoved(frame)
            if t._flowing or not frame:IsA('Frame') then return end
            if frame.Parent~=t.Left and frame.Parent~=t.Right then t._ColumnsDirty=true end
        end
        t.Left.ChildRemoved:Connect(onRemoved)
        t.Right.ChildRemoved:Connect(onRemoved)
        function t:_Reflow(single)
            self._flowing=true
            local l,r=false,false
            for index,sec in ipairs(self._Sections) do
                local frame=sec.Frame
                if frame.Parent==self.Left or frame.Parent==self.Right then
                    local right=sec._Right
                    if right then r=true else l=true end
                    local dest=right and not single and self.Right or self.Left
                    if frame.Parent~=dest then frame.Parent=dest end
                    local order=right and index+100000 or index
                    if frame.LayoutOrder~=order then frame.LayoutOrder=order end
                end
            end
            self.Left.Visible=single or l or not r; self.Right.Visible=not single and r
            local split=self.Right.Visible and self.Left.Visible
            self.Left.Size=split and rect(0.5,-2,1,0) or full
            self.Right.Size=self.Left.Size; self.Right.Position=split and rect(0.5,2,0,0) or box(0,0)
            self._flowing=false;self._ColumnsDirty=false;self._stacked=single
        end
        function t:SetActive(on)
            if on then selectTab(self.PageRef,self) elseif self.Active then selectTab(self.PageRef,nil) end
            return self
        end
        function t:Select() return self:SetActive(true) end
        function t:Section(s)
            local sec=BuildSection({Left=self.Left,Right=self.Right,Page=self.Page,Gui=Gui},s)
            sec._Right=sec.Frame.Parent==self.Right
            table.insert(self._Sections,sec)
            self:_Reflow(Window.Compact)
            return sec
        end
        function t:ApplySettings()
            if not self.SettingsControls then self.SettingsControls=ApplySettingsContents(self) end
            Library._SettingsTab=self; return self
        end
        wire(t,function() t:SetActive(true) end)
        table.insert(self._Tabs,t)
        if t.PageRef then table.insert(t.PageRef.Tabs,t) end
        		local function ScheduleSearchRefresh()
			if SearchInput.Text == "" or not (SearchResults.Visible or SearchInput:IsFocused()) then return end;
			self._SearchRefreshToken = (self._SearchRefreshToken or 0) + 1;
			local Token = self._SearchRefreshToken;
			task.defer(function()
				if self._SearchRefreshToken == Token and SearchInput.Parent then self:UpdateSearch(SearchInput.Text) end;
			end);
		end;
		Library:Connection(t.Page.DescendantAdded, ScheduleSearchRefresh);
		Library:Connection(t.Page.DescendantRemoving, ScheduleSearchRefresh);

        if not self.ActiveTab and self._ActivePage==t.PageRef then selectTab(t.PageRef,t) else layout() end
        return t
    end
    local minW,minH=math.max(268,tonumber(Opts.MinWidth) or 310),math.max(190,tonumber(Opts.MinHeight) or 236)
    local requested=Vector2.new(math.max(minW,tonumber(Opts.Width) or 730),math.max(minH,tonumber(Opts.Height) or 516))
-- XoneScriptK / Mono Flow | corner resize 1.1
    local lastView,resize
    -- Bottom-right grip: both input modes work on hybrid devices. Normal GUI
    -- offsets are in logical units; pointer positions are in screen pixels.
    local touchTarget=touch or UserInputService.TouchEnabled
    local grip=ui('TextButton',Outer,{
        Name='Resize',AnchorPoint=Vector2.new(1,1),Position=rect(1,-2,1,-2),
        Size=box(24,24),ZIndex=31,Text='',Active=true,Selectable=false,
        AutoButtonColor=false,BackgroundTransparency=1
    })
    Window.ResizeGrip=grip
    local points={}
    for y=0,2 do
        for x=0,2-y do
            local dot=ui('Frame',grip,{Name='GripDot',Active=false,AnchorPoint=Vector2.new(1,1),
                ZIndex=32,Size=box(2,2),BackgroundColor3=Library.Accent,BackgroundTransparency=0.17})
            Library:RegisterAccent(dot,'BackgroundColor3')
            table.insert(points,{dot,x,y})
        end
    end
    local hover=false
    local function feedback()
        if Library.Unloaded or not grip.Parent then return end
        local value=resize and 0 or hover and 0.04 or 0.17
        for _,item in ipairs(points) do
            Library:_Motion(item[1],0.12,{BackgroundTransparency=value})
        end
    end
    local function sizeGrip()
        local side=math.clamp(math.ceil((touchTarget and 34 or 22)/scale),17,48)
        local pitch=math.clamp(math.round((touchTarget and 5 or 4)/scale),4,8)
        local dotSize=math.clamp(math.round((touchTarget and 3 or 2)/scale),2,pitch-1)
        grip.Size=box(side,side)
        for _,item in ipairs(points) do
            item[1].Size=box(dotSize,dotSize)
            item[1].Position=rect(1,-3-item[2]*pitch,1,-3-item[3]*pitch)
        end
    end
    local function stopResize()
        if not resize then return end
        resize=nil
        if Library._Moving==grip then Library._Moving=nil end
        feedback()
    end
    grip.MouseEnter:Connect(function() hover=true; feedback() end)
    grip.MouseLeave:Connect(function() hover=false; feedback() end)
    local function slot(view)
        if not touch then return 'desktop' end
        return view.Y>view.X and 'portrait' or 'landscape'
    end
    local manual={}
    local function refit()
        if not Gui.Parent then return end
        if not Window._SwitchingTab then Library:_StopMotion(AnimScale,false) end
        local vp=Library:_View(Gui)
        local portrait=vp.Y>vp.X
        local wLimit,hLimit=math.max(1,vp.X-20),math.max(1,vp.Y-22)
        if lastView and lastView~=vp then
            Library:_DismissPopup(); Window:ClearSearch(); stopResize()
        end
        lastView=vp
        local factor=tonumber(Library._UIScaleValue) or 1
        local desiredW,desiredH=requested.X,requested.Y
        if touch then
            if portrait then
                desiredW=math.min(520,wLimit); desiredH=math.min(740,hLimit)
            else
                desiredW=math.clamp(desiredW,600,796); desiredH=math.min(desiredH,490)
            end
            if typeof(Opts.MobileFit)=='Vector2' then
                local m=Opts.MobileFit
                factor*=math.clamp(math.min(wLimit/math.max(1,m.X),hLimit/math.max(1,m.Y)),0.85,1.3)
            end
        end
        local custom=manual[slot(vp)]
        if custom then desiredW,desiredH=custom.X,custom.Y end
        local oldScale=scale
        scale=math.max(0.01,math.min(factor,wLimit/minW,hLimit/minH))
        local attached=Window._PreviewDock
        if attached and not attached.Destroyed then
            scale,desiredW,desiredH=attached:_Reserve(vp,scale,desiredW,desiredH,minW,minH)
        end
        if resize and scale~=oldScale then stopResize() end
        if not resize then sizeGrip() end
        W=math.max(minW,math.floor(math.min(desiredW,wLimit/scale)+0.001))
        H=math.max(minH,math.floor(math.min(desiredH,hLimit/scale)+0.001))
        head=touch and (portrait and 48 or 44) or 50
        if Window._SwitchingTab then
            Window._PlaceAfterSwitch=true
            local old=Window._Layout
            if old and old.W==W and old.H==H and old.Scale==scale then return end
            Library:_StopMotion(AnimScale,false)
        end
        Window._Fitting=true
        Outer.Size=box(W,H); AnimScale.Scale=scale
        local size=Vector2.new(W*scale,H*scale)
        Outer.Position=Library:_BoundPosition(Outer,Outer.Position,size)
        fitFooter()
        Content.Position=box(0,head); Content.Size=rect(1,0,1,-head-footH)
        header.Size=rect(1,0,0,head)
        local bw=touch and 38 or 32
        hide.Position=rect(1,-bw-6,0.5,-bw/2); hide.Size=box(bw,bw)
        local right=bw+15
        local searchW=SearchRoot.Visible and math.clamp(math.floor(W*0.32),72,205) or 0
        SearchRoot.Position=rect(1,-right-searchW,0.5,touch and -17 or -15)
        SearchRoot.Size=box(searchW,touch and 34 or 30)
        drag.Size=rect(1,-right-searchW-3,1,0)
        if not Window._SwitchingTab then layout() end
        Window._Fitting=false
        if not Window._SwitchingTab and attached and not attached.Destroyed then attached:_Place() end
        if Window.Minimized and Window.Mini then Window.Mini:Refresh() end
    end
    Window._RefitScale=refit
    function Window:ResetLayout()
        if self.Mini then self.Mini:Reset() end
        stopResize(); table.clear(manual); Outer.Position=UDim2.fromScale(0.5,0.5)
        requested=Vector2.new(math.max(minW,tonumber(Opts.Width) or 730),math.max(minH,tonumber(Opts.Height) or 516))
        if self._PreviewDock then self._PreviewDock:ResetDock() else refit() end
    end
    local inputType=Enum.UserInputType
    grip.InputBegan:Connect(function(i)
        local finger=i.UserInputType==inputType.Touch
        if not finger and i.UserInputType~=inputType.MouseButton1 then return end
        if Window.Destroyed or not Window.Visible or not Gui.Enabled or Library.Unloaded then return end
        if resize or Library._Moving or Library._ControlGesture or Library.CantDragForced or Library.CanDrag==false then return end
        Library:_DismissPopup()
        local focused=UserInputService:GetFocusedTextBox()
        if focused and focused:IsDescendantOf(Gui) then focused:ReleaseFocus() end
        if not Window.Visible or Library.Unloaded or Window.Destroyed then return end
        Library:_StopMotion(AnimScale,false); AnimScale.Scale=scale
        local view=Library:_View(Gui)
        if view~=lastView then refit() end
        local p=Outer.Position
        local left=p.X.Scale*view.X+p.X.Offset-W*scale*0.5
        local top=p.Y.Scale*view.Y+p.Y.Offset-H*scale*0.5
        local right,bottom=view.X-3,view.Y-3
        local attached=Window._PreviewDock
        if attached and attached._Visible then
            right,bottom=attached:_ResizeRoom(left,top,view)
            right=math.min(right,view.X-3); bottom=math.min(bottom,view.Y-3)
        end
        resize={id=i,finger=finger,origin=i.Position,w=W,h=H,center=p,scale=scale,view=view,
            maxW=math.max(W,math.floor(math.min(view.X-20,right-left)/scale+0.001)),
            maxH=math.max(H,math.floor(math.min(view.Y-22,bottom-top)/scale+0.001))}
        Library._Moving=grip
        feedback()
    end)
    local function applyResize(i)
        local r=resize
        if not r then return end
        if not Window.Visible or not Gui.Enabled or not grip.Parent or Library.Unloaded or Library.CantDragForced
            or r.view~=Library:_View(Gui) or r.scale~=scale or i.UserInputState==Enum.UserInputState.Cancel then
            stopResize(); return
        end
        local delta=i.Position-r.origin
        local newW=math.clamp(math.round(r.w+delta.X/r.scale),minW,r.maxW)
        local newH=math.clamp(math.round(r.h+delta.Y/r.scale),minH,r.maxH)
        if W==newW and H==newH then return end
        manual[slot(r.view)]=Vector2.new(newW,newH)
        -- Keep the top-left pinned even after a clamp, not just while unconstrained.
        if Window._PreviewDock then Window._PreviewDock:_UserResize() end
        Window._Fitting=true
        Outer.Position=r.center+box((newW-r.w)*r.scale*0.5,(newH-r.h)*r.scale*0.5)
        refit()
    end
    bind(UserInputService.InputChanged,function(i)
        local r=resize
        if not r then return end
        if r.finger then
            if i~=r.id then return end
        elseif i.UserInputType~=inputType.MouseMovement then return end
        applyResize(i)
    end)
    bind(UserInputService.InputEnded,function(i)
        local r=resize
        if not r then return end
        if r.finger then
            if i~=r.id then return end
            -- A touch can deliver its last position only on release.
            applyResize(i)
        elseif i.UserInputType~=inputType.MouseButton1 then return end
        stopResize()
    end)
    if UserInputService.WindowFocusReleased then bind(UserInputService.WindowFocusReleased,stopResize) end
    grip.Destroying:Connect(stopResize)
    local camLink
    local function bindCamera()
        if camLink then camLink:Disconnect() end
        local cam=Workspace.CurrentCamera
        if cam then camLink=cam:GetPropertyChangedSignal('ViewportSize'):Connect(refit) end
        refit()
    end
    bind(Workspace:GetPropertyChangedSignal('CurrentCamera'),bindCamera)
    bind(Gui:GetPropertyChangedSignal('AbsoluteSize'),refit)
    Library._UIScaleHooks=Library._UIScaleHooks or {}
    table.insert(Library._UIScaleHooks,refit)
    local function cleanup()
        Window.Minimized=false
        if Window.Mini then Window.Mini:Destroy();Window.Mini=nil end
        stopResize()
        Library:_FinishMotion(false,Gui)
        if camLink then camLink:Disconnect(); camLink=nil end
        local idx=table.find(Library._UIScaleHooks,refit)
        if idx then table.remove(Library._UIScaleHooks,idx) end
        for _,c in ipairs(Window._binds or {}) do c:Disconnect() end
    end
    Library:OnUnload(cleanup)
    function Window:SetVisible(state)
        if self.Destroyed then return end
        state=not not state
        if state and self.Minimized then
            self.Minimized=false
            if self.Mini then self.Mini:Show(false) end
        end
        if not state then
            if not self.Minimized and not Library:HasMenuKeybind() and not Library.MobileMenuButton then
                Library.CreateMobileMenuButton()
            end
            stopResize(); Library:_DismissPopup(); self:ClearSearch()
            if Library._CancelControlDrag then Library._CancelControlDrag() end
            local tb=UserInputService:GetFocusedTextBox()
            if tb and tb:IsDescendantOf(Gui) then tb:ReleaseFocus() end
        end
        local changed=self.Visible~=state
        self.Visible=state
        if changed then
            for _,sat in ipairs(self._Satellites or {}) do
                if sat._DesktopPreview and not sat.Destroyed then sat:_RefreshBinding() end
            end
        end
        if changed then
            local wasEnabled=Gui.Enabled
            Library:_StopMotion(Outer,false)
            Library:_StopMotion(AnimScale,false)
            if state then
                Library.CurrentlyOpen=self
                local previousScale=AnimScale.Scale
                refit()
                if not wasEnabled then
                    Outer.GroupTransparency=1
                    AnimScale.Scale=0.965*scale
                else
                    AnimScale.Scale=previousScale
                end
                Gui.Enabled=true
            end
            Outer.Interactable=state
            local function settle()
                if self.Destroyed or not Gui.Parent or self.Visible~=state then return end
                Gui.Enabled=state
                Outer.GroupTransparency=state and 0 or 1
                Library:_StopMotion(AnimScale,false)
                AnimScale.Scale=scale
            end
            if not state and not wasEnabled then
                settle()
            else
                Library:_Motion(AnimScale,state and 0.24 or 0.16,{Scale=state and scale or 0.965*scale})
                Library:_Motion(Outer,state and 0.24 or 0.2,{GroupTransparency=state and 0 or 1},settle)
            end
        end
        if Library._SyncMobileMenuButton then Library:_SyncMobileMenuButton() end
    end
    function Window:Toggle() self:SetVisible(not self.Visible) end
    function Window:Destroy()
        if self.Destroyed then return end
        self:SetVisible(false); self.Destroyed=true; cleanup()
        if self._PreviewDock then self._PreviewDock:Destroy() end
        local ix=table.find(Library._Windows,self)
        if ix then table.remove(Library._Windows,ix) end
        Gui:Destroy()
        if Library.CurrentlyOpen==self then Library.CurrentlyOpen=Library._Windows[#Library._Windows] end
        if Library._SyncMobileMenuButton then Library:_SyncMobileMenuButton() end
    end
    Library.CurrentlyOpen=Window
    Library._Windows=Library._Windows or {}; table.insert(Library._Windows,Window)
    bindCamera()
    if Library._SyncMobileMenuButton then Library:_SyncMobileMenuButton() end
    -- Wait for the first batch of tabs, and skip intro if already toggled.
    task.defer(function()
        if Window.Destroyed or Library.Unloaded or not Gui.Parent or not Window.Visible or Library._ReduceAnimations then return end
        if running[Outer] or not Window.ActiveTab then return end
        Outer.GroupTransparency=1; AnimScale.Scale=0.965*scale
        Library:_Motion(AnimScale,0.24,{Scale=scale})
        Library:_Motion(Outer,0.24,{GroupTransparency=0})
    end)
    return Window
end

function Library:KeybindList(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	if Library._KeybindList and not Library._KeybindList.Destroyed then Library._KeybindList:Destroy() end;
	local Title = tostring(Opts.Title or Opts.Text or "Keybinds");
	local Width = math.clamp(tonumber(Opts.Width) or 210, 150, 360);
	local ShowToggleState = Opts.ShowToggleState ~= false and Library.ShowToggleFrameInKeybinds ~= false;
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "KeybindList";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
		DisplayOrder   = 20;
	});
	local SatAnchor = Opts.AnchorPoint or Vector2.new(1, 0);
	local SatPos = Opts.Position or UDim2.new(1, -10, 0, 210);
	if IsMobilePlatform and not Opts.Position then SatPos = UDim2.new(1, -8, 0, 38) end;
	local Frame = self:CreateInstance("Frame", {
		Name             = "Keybinds";
		Parent           = Gui;
		AnchorPoint      = SatAnchor;
		Position         = SatPos;
		Size             = UDim2.new(0, Width, 0, 0);
		AutomaticSize    = Enum.AutomaticSize.Y;
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ClipsDescendants = false;
	});
	pcall(function() Library:AddGlowingV2(Frame, Library.Accent, 0.4) end);
	self:CreateInstance("UIGradient", {
		Parent   = Frame;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("222222"));
			NewColorSequenceKeypoint(1, Color3.fromHex("141414"));
		});
	});
	local function Edge(Parent, Anchor, Pos, Sz, Color)
		self:CreateInstance("Frame", {
			Parent           = Parent;
			AnchorPoint      = Anchor;
			Position         = Pos;
			Size             = Sz;
			BackgroundColor3 = Color3.fromHex(Color);
			BorderSizePixel  = 0;
			ZIndex           = 5;
		});
	end;
	Edge(Frame, Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 1), "000000");
	local TopLine = self:CreateInstance("Frame", {
		Name             = "TopLine";
		Parent           = Frame;
		Position         = UDim2.new(0, 0, 0, 1);
		Size             = UDim2.new(1, 0, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 5;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", { Parent = TopLine; Rotation = 0 }));
	Edge(Frame, Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, 1), "000000");
	Edge(Frame, Vector2.new(0, 1), UDim2.new(0, 1, 1, -1), UDim2.new(1, -2, 0, 1), "464646");
	Edge(Frame, Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(0, 1, 1, 0), "000000");
	Edge(Frame, Vector2.new(0, 0), UDim2.new(0, 1, 0, 2), UDim2.new(0, 1, 1, -3), "464646");
	Edge(Frame, Vector2.new(1, 0), UDim2.new(1, 0, 0, 0), UDim2.new(0, 1, 1, 0), "000000");
	Edge(Frame, Vector2.new(1, 0), UDim2.new(1, -1, 0, 2), UDim2.new(0, 1, 1, -3), "464646");
	local Inner = self:CreateInstance("Frame", {
		Name                   = "Inner";
		Parent                 = Frame;
		Position               = UDim2.new(0, 8, 0, 5);
		Size                   = UDim2.new(1, -16, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIListLayout", {
		Parent        = Inner;
		FillDirection = Enum.FillDirection.Vertical;
		SortOrder     = Enum.SortOrder.LayoutOrder;
		Padding       = UDim.new(0, 3);
	});
	self:CreateInstance("UIPadding", { Parent = Inner; PaddingBottom = UDim.new(0, 7) });
	local Header = self:CreateInstance("Frame", {
		Name                   = "Header";
		Parent                 = Inner;
		Size                   = UDim2.new(1, 0, 0, IsMobilePlatform and 34 or 24);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		LayoutOrder            = 1;
		Active                 = true;
	});
	local TitleLbl = self:CreateInstance("TextLabel", {
		Name                   = "Title";
		Parent                 = Header;
		Size                   = UDim2.new(1, IsMobilePlatform and -70 or -50, 1, 0);
		BackgroundTransparency = 1;
		Text                   = Title;
		TextColor3             = Color3.fromHex("FFFFFF");
		TextSize               = 12;
		TextTruncate           = Enum.TextTruncate.AtEnd;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then TitleLbl.FontFace = ProggyCleanFont end;
	local function HeaderButton(Name, Text, X)
		local Btn = self:CreateInstance("TextButton", {
			Name                   = Name;
			Parent                 = Header;
			AnchorPoint            = Vector2.new(1, 0.5);
			Position               = UDim2.new(1, X, 0.5, 0);
			Size                   = UDim2.fromOffset(IsMobilePlatform and 32 or 22,IsMobilePlatform and 32 or 22);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			AutoButtonColor        = false;
			Text                   = Text;
			TextColor3             = Color3.fromHex("B5B5B5");
			TextSize               = 13;
		});
		if ProggyCleanFont then Btn.FontFace = ProggyCleanFont end;
		Btn.MouseEnter:Connect(function() Btn.TextColor3 = Color3.fromHex("FFFFFF") end);
		Btn.MouseLeave:Connect(function() Btn.TextColor3 = Color3.fromHex("B5B5B5") end);
		return Btn;
	end;
	local SettingsBtn = HeaderButton("Visibility", "...", IsMobilePlatform and -35 or -24);
	local CollapseBtn = HeaderButton("Collapse", "-", 0);
	local Entries = self:CreateInstance("Frame", {
		Name                   = "Entries";
		Parent                 = Inner;
		Size                   = UDim2.new(1, 0, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		LayoutOrder            = 2;
	});
	self:CreateInstance("UIListLayout", {
		Parent        = Entries;
		FillDirection = Enum.FillDirection.Vertical;
		SortOrder     = Enum.SortOrder.LayoutOrder;
		Padding       = UDim.new(0, 3);
	});
	local EmptyLbl = self:CreateInstance("TextLabel", {
		Name                   = "Empty";
		Parent                 = Entries;
		Size                   = UDim2.new(1, 0, 0, 14);
		BackgroundTransparency = 1;
		Text                   = tostring(Opts.EmptyText or "No keybinds");
		TextColor3             = Color3.fromHex("969696");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		Visible                = false;
		LayoutOrder            = -1;
	});
	if ProggyCleanFont then EmptyLbl.FontFace = ProggyCleanFont end;
	local SettingsFrame = self:CreateInstance("Frame", {
		Name             = "VisibleKeybinds";
		Parent           = Gui;
		Size             = UDim2.new(0, Width + 35, 0, 0);
		AutomaticSize    = Enum.AutomaticSize.Y;
		BackgroundColor3 = Color3.fromHex("171717");
		BorderSizePixel  = 0;
		Visible          = false;
		ZIndex           = 30;
	});
	self:CreateInstance("UIStroke", { Parent = SettingsFrame; Color = Color3.fromHex("464646"); Thickness = 1 });
	local SettingsInner = self:CreateInstance("Frame", {
		Parent                 = SettingsFrame;
		Position               = UDim2.new(0, 8, 0, 5);
		Size                   = UDim2.new(1, -16, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		ZIndex                 = 31;
	});
	self:CreateInstance("UIListLayout", {
		Parent = SettingsInner; FillDirection = Enum.FillDirection.Vertical;
		SortOrder = Enum.SortOrder.LayoutOrder; Padding = UDim.new(0, 3);
	});
	self:CreateInstance("UIPadding", { Parent = SettingsInner; PaddingBottom = UDim.new(0, 7) });
	local SettingsHeader = self:CreateInstance("Frame", {
		Parent = SettingsInner; Size = UDim2.new(1, 0, 0, IsMobilePlatform and 34 or 24);
		BackgroundTransparency = 1; LayoutOrder = 1; Active = true; ZIndex = 31;
	});
	local SettingsTitle = self:CreateInstance("TextLabel", {
		Parent = SettingsHeader; Size = UDim2.new(1, -22, 1, 0); BackgroundTransparency = 1;
		Text = "Visible Keybinds"; TextColor3 = Color3.fromHex("FFFFFF"); TextSize = 12;
		TextXAlignment = Enum.TextXAlignment.Left; ZIndex = 32;
	});
	if ProggyCleanFont then SettingsTitle.FontFace = ProggyCleanFont end;
	local CloseSettings = self:CreateInstance("TextButton", {
		Parent = SettingsHeader; AnchorPoint = Vector2.new(1, 0.5); Position = UDim2.new(1, 0, 0.5, 0);
		Size = UDim2.fromOffset(IsMobilePlatform and 32 or 22,IsMobilePlatform and 32 or 22); BackgroundTransparency = 1; AutoButtonColor = false;
		Text = "x"; TextColor3 = Color3.fromHex("B5B5B5"); TextSize = 13; ZIndex = 32;
	});
	if ProggyCleanFont then CloseSettings.FontFace = ProggyCleanFont end;
	local SettingsEntries = self:CreateInstance("Frame", {
		Parent = SettingsInner; Size = UDim2.new(1, 0, 0, 0); AutomaticSize = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1; LayoutOrder = 2; ZIndex = 31;
	});
	self:CreateInstance("UIListLayout", {
		Parent = SettingsEntries; FillDirection = Enum.FillDirection.Vertical;
		SortOrder = Enum.SortOrder.LayoutOrder; Padding = UDim.new(0, 3);
	});
	self:Draggable(Frame, Header);
	self:Draggable(SettingsFrame, SettingsHeader);
	local function KeyName(Key)
		if Key == nil then return "None" end;
		if typeof(Key) == "EnumItem" then return Library.KeyNames[Key] or Key.Name end;
		return tostring(Key);
	end;
	local function Read(Value, Default)
		if typeof(Value) ~= "function" then return Default end;
		local Ok, Result = pcall(Value);
		if Ok then return Result end;
		return Default;
	end;
	local function ModeTitle(Mode)
		Mode = string.lower(tostring(Mode or "toggle"));
		return Mode:sub(1, 1):upper() .. Mode:sub(2);
	end;
	local Obj = {
		Gui = Gui, Frame = Frame, Outer = Frame, TitleLabel = TitleLbl,
		SettingsFrame = SettingsFrame, SettingsContainer = SettingsEntries,
		Container = Entries, Collapsed = false, SettingsOpen = false,
		VisibilityControl = false, _Visible = Opts.Visible ~= false, Destroyed = false,
	};
	local Rows, SettingsRows = {}, {};
	local ActiveFade, FadeOriginals, RemoveListener;
	local Rebuild, RebuildSettings, PositionSettings;
	local function CreateCheckbox(Parent, Checked, Z)
		local Box = self:CreateInstance("Frame", {
			Parent = Parent; AnchorPoint = Vector2.new(0, 0.5); Position = UDim2.new(0, 0, 0.5, 0);
			Size = UDim2.fromOffset(11, 11); BackgroundColor3 = Color3.fromHex("050505");
			BorderSizePixel = 0; ZIndex = Z or 1;
		});
		self:CreateInstance("UIStroke", { Parent = Box; Color = Color3.fromHex("464646"); Thickness = 1 });
		local Fill = self:CreateInstance("Frame", {
			Parent = Box; AnchorPoint = Vector2.new(0.5, 0.5); Position = UDim2.new(0.5, 0, 0.5, 0);
			Size = Checked and UDim2.new(1, -4, 1, -4) or UDim2.fromOffset(0, 0);
			BackgroundColor3 = Library.Accent; BackgroundTransparency = Checked and 0 or 1;
			BorderSizePixel = 0; ZIndex = (Z or 1) + 1;
		});
		Library:RegisterAccent(Fill);
		return Box, Fill;
	end;
	PositionSettings = function()
		if not Obj.SettingsOpen then return end;
        local P,S,SS=Frame.AbsolutePosition,Frame.AbsoluteSize,SettingsFrame.AbsoluteSize
        local x=P.X-SS.X-8
        if x<Gui.AbsolutePosition.X then x=P.X+S.X+8 end
        SettingsFrame.Position=UDim2.fromOffset(Library:ClampPopupXY(SettingsFrame,x,P.Y))
	end;
	RebuildSettings = function()
		local Seen = {};
		for I, Entry in Library.Keybinds do
			Seen[Entry] = true;
			local Data = SettingsRows[Entry];
			if not Data then
				local Row = self:CreateInstance("TextButton", {
					Parent = SettingsEntries; Size = UDim2.new(1, 0, 0, IsMobilePlatform and 32 or 21); BackgroundTransparency = 1;
					AutoButtonColor = false; Text = ""; ZIndex = 31;
				});
				local Box, Fill = CreateCheckbox(Row, false, 31);
				local Lbl = self:CreateInstance("TextLabel", {
					Parent = Row; Position = UDim2.new(0, 17, 0, 0); Size = UDim2.new(1, -17, 1, 0);
					BackgroundTransparency = 1; TextColor3 = Color3.fromHex("FFFFFF");
					TextSize = 12; TextTruncate = Enum.TextTruncate.AtEnd; TextXAlignment = Enum.TextXAlignment.Left; ZIndex = 32;
				});
				if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
				Row.Activated:Connect(function()
					if Entry.SetMenuVisible then
						local Visible = Read(Entry.GetMenuVisible, Entry.MenuVisible ~= false) ~= false;
						Entry.SetMenuVisible(not Visible);
					end;
				end);
				Data = { Row = Row, Box = Box, Fill = Fill, Label = Lbl };
				SettingsRows[Entry] = Data;
			end;
			local Visible = Read(Entry.GetMenuVisible, Entry.MenuVisible ~= false) ~= false;
			local Key = Read(Entry.GetKey, nil);
			local Mode = string.lower(Read(Entry.GetMode, Entry.Mode or "toggle"));
			Data.Row.LayoutOrder = I;
			Data.Fill.Size = Visible and UDim2.new(1, -4, 1, -4) or UDim2.fromOffset(0, 0);
			Data.Fill.BackgroundTransparency = Visible and 0 or 1;
			Data.Label.Text = string.format("[%s] %s (%s)", KeyName(Key), tostring(Entry.Name or "?"), ModeTitle(Mode));
			Data.Label.TextTransparency = Visible and 0 or 0.5;
		end;
		for Entry, Data in SettingsRows do
			if not Seen[Entry] then Data.Row:Destroy(); SettingsRows[Entry] = nil end;
		end;
		task.defer(PositionSettings);
	end;
	Rebuild = function()
		if Obj.Destroyed then return end;
		local Seen, Count = {}, 0;
		for I, Entry in Library.Keybinds do
			local Key = Read(Entry.GetKey, nil);
			local Visible = Read(Entry.GetMenuVisible, Entry.MenuVisible ~= false) ~= false;
			if Key ~= nil and Visible then
				Seen[Entry] = true;
				Count += 1;
				local Mode = string.lower(Read(Entry.GetMode, Entry.Mode or "toggle"));
				local State = Read(Entry.GetState, false) == true or Mode == "always";
				local ShowCheck = ShowToggleState and Mode == "toggle";
				local Data = Rows[Entry];
				if Data and Data.ShowCheck ~= ShowCheck then Data.Row:Destroy(); Rows[Entry] = nil; Data = nil end;
				if not Data then
					local Row = self:CreateInstance("TextButton", {
						Name = "Entry"; Parent = Entries; BackgroundTransparency = 1; BorderSizePixel = 0;
						Size = UDim2.new(1, 0, 0, IsMobilePlatform and 32 or 21); AutoButtonColor = false; Text = "";
					});
					local Box, Fill;
					if ShowCheck then Box, Fill = CreateCheckbox(Row, false) end;
					local NameLbl = self:CreateInstance("TextLabel", {
						Parent = Row; Position = UDim2.new(0, ShowCheck and 17 or 0, 0, 0);
						Size = UDim2.new(1, ShowCheck and -17 or 0, 1, 0); BackgroundTransparency = 1;
						TextSize = 12; TextTruncate = Enum.TextTruncate.AtEnd;
						TextXAlignment = Enum.TextXAlignment.Left; TextYAlignment = Enum.TextYAlignment.Center;
					});
					if ProggyCleanFont then NameLbl.FontFace = ProggyCleanFont end;
					Row.Activated:Connect(function()
						local CurrentMode = string.lower(Read(Entry.GetMode, Entry.Mode or "toggle"));
						if CurrentMode ~= "toggle" then return end;
						if Entry.Toggle then pcall(Entry.Toggle)
						elseif Entry.SetState then pcall(Entry.SetState, not Read(Entry.GetState, false)) end;
					end);
					Row.MouseEnter:Connect(function()
						local CurrentMode = string.lower(Read(Entry.GetMode, Entry.Mode or "toggle"));
						if CurrentMode == "toggle" then NameLbl.TextTransparency = 0 end;
					end);
					Row.MouseLeave:Connect(function()
						local CurrentState = Read(Entry.GetState, false) == true;
						NameLbl.TextTransparency = CurrentState and 0 or 0.45;
					end);
					Data = { Row = Row, Label = NameLbl, Box = Box, Fill = Fill, ShowCheck = ShowCheck };
					Rows[Entry] = Data;
				end;
				Data.Row.LayoutOrder = I;
				Data.Label.Text = string.format("[%s] %s (%s)", KeyName(Key), tostring(Entry.Name or "?"), ModeTitle(Mode));
				Data.Label.TextColor3 = State and Color3.fromHex("FFFFFF") or Color3.fromHex("CCCCCC");
				Data.Label.TextTransparency = (State or Mode == "always") and 0 or 0.45;
				if Data.Fill then
					Data.Fill.Size = State and UDim2.new(1, -4, 1, -4) or UDim2.fromOffset(0, 0);
					Data.Fill.BackgroundTransparency = State and 0 or 1;
				end;
			end;
		end;
		for Entry, Data in Rows do
			if not Seen[Entry] then Data.Row:Destroy(); Rows[Entry] = nil end;
		end;
		EmptyLbl.Visible = Opts.ShowEmpty == true and Count == 0;
		if Obj.SettingsOpen then RebuildSettings() end;
	end;
	local function CaptureFade()
		local Map = {};
		local Types = {
			Frame = {"BackgroundTransparency"}; TextLabel = {"BackgroundTransparency", "TextTransparency"};
			TextButton = {"BackgroundTransparency", "TextTransparency"}; UIStroke = {"Transparency"};
			UIShadow = {"Transparency"}; ImageLabel = {"BackgroundTransparency", "ImageTransparency"};
		};
		local function Cap(Inst)
			local Props = Types[Inst.ClassName];
			if not Props then return end;
			local PMap = {};
			for _, Prop in Props do
				local Ok, Value = pcall(function() return Inst[Prop] end);
				if Ok then PMap[Prop] = Value end;
			end;
			Map[Inst] = PMap;
		end;
		Cap(Frame);
		for _, D in Frame:GetDescendants() do Cap(D) end;
		return Map;
	end;
    function Obj:Refresh()
        Rebuild()
        if self._Visible and Gui.Enabled and not ActiveFade then FadeOriginals=nil end
    end
	function Obj:SetTitle(NewTitle) TitleLbl.Text = tostring(NewTitle) end;
	function Obj:SetCollapsed(Collapsed)
		self.Collapsed = Collapsed == true;
		Entries.Visible = not self.Collapsed;
		CollapseBtn.Text = self.Collapsed and "+" or "-";
		if self.Collapsed then
			Frame.AutomaticSize = Enum.AutomaticSize.None;
			Frame.Size = UDim2.new(0, Width, 0, IsMobilePlatform and 46 or 36);
		else
			Frame.AutomaticSize = Enum.AutomaticSize.Y;
			Frame.Size = UDim2.new(0, Width, 0, 0);
		end;
		task.defer(PositionSettings);
	end;
	function Obj:ToggleCollapsed() self:SetCollapsed(not self.Collapsed) end;
	function Obj:SetSettingsOpen(Open)
		Open = Open == true;
		if Open and not self.VisibilityControl then return end;
		self.SettingsOpen = Open;
		SettingsFrame.Visible = Open;
		if Open then RebuildSettings() end;
		task.defer(PositionSettings);
	end;
	function Obj:ToggleSettings() self:SetSettingsOpen(not self.SettingsOpen) end;
	function Obj:SetVisibilityControl(Enabled)
		self.VisibilityControl = Enabled == true;
		SettingsBtn.Visible = self.VisibilityControl;
		if not self.VisibilityControl then self:SetSettingsOpen(false) end;
	end;
	function Obj:SetToggleStateVisible(Visible)
		ShowToggleState = Visible == true;
		self:Refresh();
	end;
	function Obj:SetPosition(Position) Frame.Position = Position; task.defer(PositionSettings) end;
	function Obj:SetVisible(State)
		State = State and true or false;
		if self.Destroyed then return end;
		if self._Visible == State and Gui.Enabled == State and not ActiveFade then return end;
		self._Visible = State;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if not State then self:SetSettingsOpen(false) end;
		if Library._ReduceAnimations then
			if State or not FadeOriginals then
				FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
			end;
			Library:_SnapFadeGroup(FadeOriginals, State and "in" or "out");
			Gui.Enabled = State;
			return;
		end;
		FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
		if State then
			Gui.Enabled = true;
            ActiveFade=Library:_FadeGroup(FadeOriginals,'in',0.22,Enum.EasingStyle.Quint,Enum.EasingDirection.Out,function()
                ActiveFade=nil
                if self._Visible and not self.Destroyed then Rebuild();FadeOriginals=nil end
            end)
		else
			ActiveFade = Library:_FadeGroup(FadeOriginals, "out", 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, function()
				if not self._Visible then Gui.Enabled = false end;
				ActiveFade = nil;
			end);
		end;
	end;
	function Obj:Toggle() self:SetVisible(not self._Visible) end;
	function Obj:GetVisible() return self._Visible end;
	function Obj:Destroy()
		if self.Destroyed then return end;
		self.Destroyed = true;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if RemoveListener then RemoveListener(); RemoveListener = nil end;
		Gui:Destroy();
		if Library._KeybindList == self then Library._KeybindList = nil end;
		if Library.KeybindMenu == self then Library.KeybindMenu = nil end;
		if Library.KeybindFrame == Frame then Library.KeybindFrame = nil end;
		if Library.KeybindContainer == Entries then Library.KeybindContainer = nil end;
		local Index = table.find(Library._SatelliteWindows or {}, self);
		if Index then table.remove(Library._SatelliteWindows, Index) end;
	end;
	SettingsBtn.Activated:Connect(function() Obj:ToggleSettings() end);
	CollapseBtn.Activated:Connect(function() Obj:ToggleCollapsed() end);
	CloseSettings.Activated:Connect(function() Obj:SetSettingsOpen(false) end);
	Frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() if Obj.SettingsOpen then PositionSettings() end end);
	Library:_MakeSatelliteBindable(Obj);
	Library._KeybindList = Obj;
	Library.KeybindMenu = Obj;
	Library.KeybindFrame = Frame;
	Library.KeybindContainer = Entries;
	Obj:SetVisibilityControl(Opts.VisibilityControl == true);
	Obj:SetCollapsed(Opts.Collapsed == true);
	Rebuild();
	FadeOriginals = CaptureFade();
	if not Obj._Visible then
		Library:_SnapFadeGroup(FadeOriginals, "out");
		Gui.Enabled = false;
	end;
	RemoveListener = Library:OnKeybindChange(function() Obj:Refresh() end);
	return Obj;
end;
function Library:Watermark(Opts)
	if typeof(Opts) == "string" or typeof(Opts) == "number" then Opts = { Text = tostring(Opts) } end;
	Opts = typeof(Opts) == "table" and Opts or {};
    local initial=Opts.Text
    local title=Opts.Title
    if title==nil then title=Opts.Prefix end
    if title==nil and initial~=nil then
        title=tostring(initial):match('^%s*([^|]-)%s*|') or tostring(initial)
    end
    if title==nil then title='XoneScriptK' end
    title=title==false and '' or tostring(title)
    local Text=initial~=nil and tostring(initial) or title
	local Height = math.clamp(tonumber(Opts.Height) or 24, 20, 200);
	local Position = typeof(Opts.Position) == "UDim2" and Opts.Position or UDim2.fromOffset(10, 110);
	local AnchorPoint = typeof(Opts.AnchorPoint) == "Vector2" and Opts.AnchorPoint or Vector2.zero;
	local Gui = self:CreateInstance("ScreenGui", {
		Name = "Watermark";
		Parent = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	local Frame = self:CreateInstance("Frame", {
		Name             = "Watermark";
		Parent           = Gui;
		AnchorPoint      = AnchorPoint;
		Position         = Position;
		Size             = UDim2.new(0, 0, 0, Height);
		AutomaticSize    = Enum.AutomaticSize.X;
		BackgroundColor3 = Color3.fromHex("000000");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIPadding", {
		Parent = Frame; PaddingLeft = UDim.new(0, 1); PaddingRight = UDim.new(0, 1);
		PaddingTop = UDim.new(0, 1); PaddingBottom = UDim.new(0, 1);
	});
	local Gray = self:CreateInstance("Frame", {
		Name = "Gray"; Parent = Frame; Size = UDim2.new(0, 0, 1, 0);
		AutomaticSize = Enum.AutomaticSize.X; BackgroundColor3 = Color3.fromHex("464646"); BorderSizePixel = 0;
	});
	self:CreateInstance("UIPadding", {
		Parent = Gray; PaddingLeft = UDim.new(0, 1); PaddingRight = UDim.new(0, 1);
		PaddingTop = UDim.new(0, 1); PaddingBottom = UDim.new(0, 1);
	});
	local GradRing = self:CreateInstance("Frame", {
		Name = "GradientRing"; Parent = Gray; Size = UDim2.new(0, 0, 1, 0);
		AutomaticSize = Enum.AutomaticSize.X; BackgroundColor3 = Color3.fromHex("FFFFFF"); BorderSizePixel = 0;
	});
	local RingGradient = self:CreateInstance("UIGradient", { Parent = GradRing; Rotation = 0 });
	Library:RegisterAccentGradient(RingGradient);
	self:CreateInstance("UIPadding", {
		Parent = GradRing; PaddingLeft = UDim.new(0, 1); PaddingRight = UDim.new(0, 1);
		PaddingTop = UDim.new(0, 1); PaddingBottom = UDim.new(0, 1);
	});
	local Inside = self:CreateInstance("Frame", {
		Name = "Inside"; Parent = GradRing; Size = UDim2.new(0, 0, 1, 0);
		AutomaticSize = Enum.AutomaticSize.X; BackgroundColor3 = Color3.fromHex("FFFFFF"); BorderSizePixel = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent = Inside; Rotation = 90; Color = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("222222"));
			NewColorSequenceKeypoint(1, Color3.fromHex("141414"));
		});
	});
	local InsidePadding = self:CreateInstance("UIPadding", {
		Parent = Inside; PaddingLeft = UDim.new(0, 8); PaddingRight = UDim.new(0, 8);
	});
	self:CreateInstance("UIListLayout", {
		Parent = Inside; FillDirection = Enum.FillDirection.Horizontal; SortOrder = Enum.SortOrder.LayoutOrder;
		VerticalAlignment = Enum.VerticalAlignment.Center; Padding = UDim.new(0, 6);
	});
	local Logo = self:CreateInstance("ImageLabel", {
		Name = "Logo"; Parent = Inside; Size = UDim2.fromOffset(16, 16);
		BackgroundTransparency = 1; Visible = false; LayoutOrder = 1;
	});
	local Lbl = self:CreateInstance("TextLabel", {
		Name = "Label"; Parent = Inside; Size = UDim2.new(0, 0, 1, 0);
		AutomaticSize = Enum.AutomaticSize.X; BackgroundTransparency = 1; Text = Text;
		TextColor3 = typeof(Opts.TextColor) == "Color3" and Opts.TextColor or Color3.fromHex("FFFFFF");
		TextSize = 12; TextXAlignment = Enum.TextXAlignment.Left; TextYAlignment = Enum.TextYAlignment.Center;
		LayoutOrder = 2;
	});
	if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
	if Opts._RegisterWatermark ~= false then
		self._LogoInstances = self._LogoInstances or {};
		table.insert(self._LogoInstances, Logo);
	end;
	self:Draggable(Frame);
	local Obj = {
		Gui = Gui; Frame = Frame; Label = Lbl; IconImage = Logo;
        Title = title;
		Visible = Opts.Visible ~= false; Destroyed = false;
		_AutoUpdate = Opts.AutoUpdate ~= false; RefreshRate = tonumber(Opts.RefreshRate);
	};
	function Obj:SetText(NewText) Lbl.Text = tostring(NewText or "") end;
	function Obj:GetText() return Lbl.Text end;
    function Obj:SetTitle(value)
        if self.Destroyed then return self end
        self.Title=value==nil and 'XoneScriptK' or value==false and '' or tostring(value)
        if self._AutoUpdate and Library._Watermark==self and Library._RenderWatermark then
            Library._RenderWatermark(self)
        else
            self:SetText(self.Title)
        end
        return self
    end
    function Obj:GetTitle() return self.Title end
	function Obj:SetVisible(State)
		self.Visible = State == true;
		Gui.Enabled = self.Visible;
	end;
	function Obj:GetVisible() return self.Visible end;
	function Obj:Toggle() self:SetVisible(not self.Visible) end;
	function Obj:SetPosition(NewPosition)
		if typeof(NewPosition) == "Vector2" then NewPosition = UDim2.fromOffset(NewPosition.X, NewPosition.Y) end;
		assert(typeof(NewPosition) == "UDim2", "Position must be a UDim2 or Vector2.");
		Frame.Position = NewPosition;
	end;
	function Obj:GetPosition() return Frame.Position end;
	function Obj:SetAnchorPoint(NewAnchor)
		assert(typeof(NewAnchor) == "Vector2", "AnchorPoint must be a Vector2.");
		Frame.AnchorPoint = NewAnchor;
	end;
	function Obj:SetIcon(NewIcon)
		self.Icon = NewIcon;
		local Asset = (NewIcon ~= nil and NewIcon ~= false) and Library._ResolveLogo and Library:_ResolveLogo(NewIcon) or nil;
		Logo.Visible = Asset ~= nil;
		if Asset then Logo.Image = Asset end;
		return Asset ~= nil;
	end;
	function Obj:SetIconPosition(NewPosition)
		NewPosition = string.lower(tostring(NewPosition or "left"));
		assert(NewPosition == "left" or NewPosition == "right", "IconPosition must be 'left' or 'right'.");
		Logo.LayoutOrder = NewPosition == "left" and 1 or 2;
		Lbl.LayoutOrder = NewPosition == "left" and 2 or 1;
	end;
	function Obj:SetIconSize(NewSize)
		assert(typeof(NewSize) == "number" and NewSize > 0, "Icon size must be greater than 0.");
		Logo.Size = UDim2.fromOffset(NewSize, NewSize);
	end;
	function Obj:SetIconColor(Color)
		assert(typeof(Color) == "Color3", "Icon color must be a Color3.");
		Logo.ImageColor3 = Color;
	end;
	function Obj:SetTextColor(Color)
		assert(typeof(Color) == "Color3", "Text color must be a Color3.");
		Lbl.TextColor3 = Color;
	end;
	function Obj:SetHeight(NewHeight)
		assert(typeof(NewHeight) == "number", "Height must be a number.");
		Frame.Size = UDim2.new(0, 0, 0, math.clamp(NewHeight, 20, 200));
	end;
	function Obj:SetPadding(Left, Right)
		Left = math.max(0, tonumber(Left) or 8);
		Right = math.max(0, tonumber(Right) or Left);
		InsidePadding.PaddingLeft = UDim.new(0, Left);
		InsidePadding.PaddingRight = UDim.new(0, Right);
	end;
	function Obj:SetDraggable(Enabled) Frame:SetAttribute("DraggingDisabled", Enabled == false) end;
	function Obj:SetAutoUpdate(Enabled) self._AutoUpdate = Enabled == true end;
	function Obj:SetRefreshRate(Rate)
		assert(typeof(Rate) == "number" and Rate >= 0, "Refresh rate must be a non-negative number.");
		self.RefreshRate = Rate;
	end;
	function Obj:Destroy()
		if self.Destroyed then return end;
		self.Destroyed = true;
		Gui:Destroy();
		local LogoIndex = table.find(Library._LogoInstances or {}, Logo);
		if LogoIndex then table.remove(Library._LogoInstances, LogoIndex) end;
		if Library._Watermark == self then Library._Watermark = nil; refreshMiniBrand() end;
	end;
	Obj.SetLogo = Obj.SetIcon;
	Obj.SetEnabled = Obj.SetVisible;
	Obj:SetIconSize(tonumber(Opts.IconSize) or 16);
	Obj:SetIconPosition(Opts.IconPosition or "left");
	Obj:SetPadding(Opts.PaddingLeft or Opts.Padding, Opts.PaddingRight or Opts.Padding);
	local InitialIcon = Opts.Logo;
	if InitialIcon == nil then InitialIcon = Opts.Icon end;
	if InitialIcon == nil then InitialIcon = self._CustomLogo end;
	Obj:SetIcon(InitialIcon);
	Obj:SetDraggable(Opts.Draggable ~= false);
	Obj:SetVisible(Opts.Visible ~= false);
	if Opts._RegisterWatermark ~= false then Library._Watermark = Obj; refreshMiniBrand() end;
	return Obj;
end;
function Library:AddWatermark(Opts) return self:Watermark(Opts) end;
function Library:AddDraggableLabel(Opts, Icon, IconPosition)
	local Info = {};
	if typeof(Opts) == "table" then
		for K, V in pairs(Opts) do Info[K] = V end;
	else
		Info.Text = tostring(Opts or "");
		Info.Icon = Icon;
		Info.IconPosition = IconPosition;
	end;
	Info.Position = Info.Position or UDim2.fromOffset(6, 6);
	Info.AutoUpdate = false;
	Info._RegisterWatermark = false;
	if Info.Icon == nil and Info.Logo == nil then Info.Logo = false end;
	return self:Watermark(Info);
end;
function Library:SetWatermark(Text)
	if not self._Watermark then self:Watermark({ Text = Text, AutoUpdate = false }) return end;
	self._Watermark:SetText(Text);
end;
function Library:SetWatermarkVisibility(Visible)
	if self._Watermark then self._Watermark:SetVisible(Visible) end;
end;
Library._NotifyPosition = "TopRight";
function Library:_ApplyNotifyPosition()
	local Stack = self._NotifyStack;
	if not Stack then return end;
	local Right = self._NotifyPosition == "TopRight";
	Stack.AnchorPoint = Right and Vector2.new(1, 0) or Vector2.new(0, 0);
	Stack.Position    = Right and UDim2.new(1, -10, 0, 10) or UDim2.new(0, 10, 0, 10);
	local Layout = Stack:FindFirstChildOfClass("UIListLayout");
	if Layout then
		Layout.HorizontalAlignment = Right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left;
	end;
end;
function Library:SetNotifyPosition(Pos)
	Pos = tostring(Pos or "");
	if Pos == "Top Left" or Pos == "TopLeft" or Pos == "Left" or Pos == "左上角" then
		self._NotifyPosition = "TopLeft";
	else
		self._NotifyPosition = "TopRight";
	end;
	self:_ApplyNotifyPosition();
end;
function Library:Notify(Text, Time, Color)
    Text = tostring(Text or "");
    Time = tonumber(Time) or 3;
    Color = Color or Library.Accent or Color3.fromHex("FFFFFF");
    if not self._NotifyStack then
        local Gui = self:CreateInstance("ScreenGui", {
            Name           = "Notifications"; DisplayOrder=120;
            Parent         = (gethui and gethui()) or CoreGui;
            IgnoreGuiInset = true;
            ResetOnSpawn   = false;
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
        });
        local Stack = self:CreateInstance("Frame", {
            Name                   = "Stack";
            Parent                 = Gui;
            AnchorPoint            = Vector2.new(0, 0);
            Position               = UDim2.new(0, 10, 0, 200);
            Size                   = UDim2.new(0, 200, 1, -210);
            BackgroundTransparency = 1;
            BorderSizePixel        = 0;
        });
        self:CreateInstance("UIListLayout", {
            Parent              = Stack;
            FillDirection       = Enum.FillDirection.Vertical;
            SortOrder           = Enum.SortOrder.LayoutOrder;
            VerticalAlignment   = Enum.VerticalAlignment.Top;
            HorizontalAlignment = Enum.HorizontalAlignment.Left;
            Padding             = UDim.new(0, 6);
        });
        self._NotifyGui   = Gui;
        self._NotifyStack = Stack;
        self._NotifyOrder = 0;
        self:_ApplyNotifyPosition();
    end;
    self._NotifyOrder = self._NotifyOrder + 1;
    local SlideX = (self._NotifyPosition == "TopRight") and 60 or -60;
    local Wrapper = self:CreateInstance("Frame", {
        Name                   = "NotifWrapper";
        Parent                 = self._NotifyStack;
        Size                   = UDim2.new(0, 0, 0, 0);
        AutomaticSize          = Enum.AutomaticSize.XY;
        BackgroundTransparency = 1;
        BorderSizePixel        = 0;
        LayoutOrder            = self._NotifyOrder;
        ClipsDescendants       = false;
    });
    local Outer = self:CreateInstance("CanvasGroup", {
        Name              = "Notification";
        Parent            = Wrapper;
        AnchorPoint       = Vector2.new(0, 0);
        Position          = UDim2.new(0, SlideX, 0, 0);
        Size              = UDim2.new(0, 0, 0, 0);
        AutomaticSize     = Enum.AutomaticSize.XY;
        BackgroundColor3  = Color3.fromHex("000000");
        BorderSizePixel   = 0;
        GroupTransparency = 1;
    });
    self:CreateInstance("UIPadding", {
        Parent        = Outer;
        PaddingBottom = UDim.new(0, 2);
    });
    local Inline = self:CreateInstance("Frame", {
        Name             = "Inline";
        Parent           = Outer;
        Position         = UDim2.new(0, 1, 0, 1);
        Size             = UDim2.new(1, -2, 1, 0);
        BackgroundColor3 = Color3.fromHex("464646");
        BorderSizePixel  = 0;
    });
    self:CreateInstance("UIPadding", {
        Parent        = Inline;
        PaddingBottom = UDim.new(0, 2);
    });
    local Background = self:CreateInstance("Frame", {
        Name             = "Background";
        Parent           = Inline;
        Position         = UDim2.new(0, 1, 0, 1);
        Size             = UDim2.new(1, -2, 1, 0);
        BackgroundColor3 = Color3.fromHex("FFFFFF");
        BorderSizePixel  = 0;
    });
    self:CreateInstance("UIGradient", {
        Parent   = Background;
        Rotation = 90;
        Color    = NewColorSequence({
            NewColorSequenceKeypoint(0, Color3.fromHex("262626"));
            NewColorSequenceKeypoint(1, Color3.fromHex("191919"));
        });
    });
    local Title = self:CreateInstance("TextLabel", {
        Name                   = "Title";
        Parent                 = Background;
        Position               = UDim2.new(0, 4, 0, 4);
        Size                   = UDim2.new(0, 0, 0, 0);
        AutomaticSize          = Enum.AutomaticSize.XY;
        BackgroundTransparency = 1;
        BorderSizePixel        = 0;
        Text                   = Text;
        TextColor3             = Color3.fromHex("A0A0A0");
        TextSize               = 12;
        TextXAlignment         = Enum.TextXAlignment.Left;
        TextYAlignment         = Enum.TextYAlignment.Top;
        RichText               = true;
    });
    if ProggyCleanFont then Title.FontFace = ProggyCleanFont end;
    self:CreateInstance("UIStroke", {
        Parent          = Title;
        Color           = Color3.fromHex("000000");
        Thickness       = 1;
        ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual;
        LineJoinMode    = Enum.LineJoinMode.Miter;
    });
    self:CreateInstance("UIPadding", {
        Parent        = Title;
        PaddingRight  = UDim.new(0, 7);
        PaddingBottom = UDim.new(0, 3);
    });
    local Liner = self:CreateInstance("Frame", {
        Name             = "Liner";
        Parent           = Outer;
        Position         = UDim2.new(0, 2, 0, 2);
        Size             = UDim2.new(0, 2, 1, -4);
        BackgroundColor3 = Color;
        BorderSizePixel  = 0;
        ZIndex           = 2;
    });
    local DurationLiner = self:CreateInstance("Frame", {
        Name             = "DurationLiner";
        Parent           = Outer;
        Position         = UDim2.new(0, 2, 1, -1);
        Size             = UDim2.new(1, -4, 0, 1);
        BackgroundColor3 = Color;
        BorderSizePixel  = 0;
        ZIndex           = 3;
    });
    local InInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
    local OutInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In);
    task.defer(function()
        if not (Wrapper.Parent and Outer.Parent) then return end;
        local W = Outer.AbsoluteSize.X;
        if W and W > 0 then
            Wrapper.AutomaticSize    = Enum.AutomaticSize.Y;
            Wrapper.Size             = UDim2.new(0, W, 0, 0);
            Wrapper.ClipsDescendants = true;
        end;
        Outer.Position = UDim2.new(0, SlideX, 0, 0);
        TweenService:Create(Outer, InInfo, {
            Position          = UDim2.new(0, 0, 0, 0);
            GroupTransparency = 0;
        }):Play();
    end);
    task.spawn(function()
        task.wait(0.1);
        local TargetWidth = Outer.AbsoluteSize.X - 4;
        if TargetWidth > 0 then
            TweenService:Create(DurationLiner, TweenInfo.new(Time, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
                Size = UDim2.new(0, 0, 0, 1);
            }):Play();
        end
    end);
    task.delay(Time, function()
        if not Wrapper.Parent then return end;
        TweenService:Create(Outer, OutInfo, {
            Position          = UDim2.new(0, SlideX, 0, 0);
            GroupTransparency = 1;
        }):Play();
        task.delay(OutInfo.Time, function()
            if Wrapper and Wrapper.Parent then Wrapper:Destroy() end;
        end);
    end);
    return Wrapper;
end;
function Library:Playerlist(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Title = tostring(Opts.Title or "Playerlist");
	local Width = tonumber(Opts.Width) or 240;
	local Height = tonumber(Opts.Height) or 400;
	Width, Height = ClampWindowSize(Width, Height);
	local MobilePos = nil;
	if IsMobilePlatform then
		local Cam = workspace.CurrentCamera;
		local Vp  = (Cam and Cam.ViewportSize) or Vector2.new(800, 600);
		Width  = math.min(Width,  math.max(math.floor(Vp.X) - 24, 160));
		Height = math.min(Height, math.max(math.floor(Vp.Y) - 90, 160));
		MobilePos = UDim2.new(1, -8, 0, 38);
	end;
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "PlayerlistGui";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	local Outer = self:CreateInstance("Frame", {
		Name             = "Outer";
		Parent           = Gui;
		AnchorPoint      = Vector2.new(1, 0);
		Position         = MobilePos or UDim2.fromOffset(0, 0);
		Size             = UDim2.fromOffset(Width, Height);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	Library:AddGlowingV2(Outer,Library.Accent,0.4)
	self:CreateInstance("UIGradient", {
		Parent   = Outer;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("212121"));
			NewColorSequenceKeypoint(1, Color3.fromHex("1A1A1A"));
		});
	});
	self:CreateInstance("UIStroke", {
		Parent          = Outer;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local InnerOutline = self:CreateInstance("Frame", {
		Parent                 = Outer;
		Position               = UDim2.new(0, 1, 0, 1);
		Size                   = UDim2.new(1, -2, 1, -2);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIStroke", {
		Parent          = InnerOutline;
		Color           = Color3.fromHex("464646");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local TopLine = self:CreateInstance("Frame", {
		Parent           = Outer;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 10;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", {
		Parent = TopLine; Rotation = 0;
	}));
	local TitleLbl = self:CreateInstance("TextLabel", {
		Parent                 = Outer;
		Position               = UDim2.new(0, 6, 0, 9);
		Size                   = UDim2.new(0, 200, 0, 18);
		BackgroundTransparency = 1;
		Text                   = Title;
		TextColor3             = Color3.fromHex("FFFFFF");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then TitleLbl.FontFace = ProggyCleanFont end;
	local Content = self:CreateInstance("Frame", {
		Parent           = Outer;
		Position         = UDim2.new(0, 5, 0, 34);
		Size             = UDim2.new(1, -10, 1, IsMobilePlatform and -83 or -72);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});

	self:CreateInstance("UIGradient", {
		Parent   = Content;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("101010"));
		});
	});
	local function ContentEdge(Anchor, Pos, Sz, Color)
		self:CreateInstance("Frame", {
			Parent           = Content;
			AnchorPoint      = Anchor;
			Position         = Pos;
			Size             = Sz;
			BackgroundColor3 = Color3.fromHex(Color);
			BorderSizePixel  = 0;
			ZIndex           = 10;
		});
	end;
	ContentEdge(Vector2.new(0,0), UDim2.new(0,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(0,0), UDim2.new(0,1,0,1),   UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,-1,0,1),  UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,0,1,0),   UDim2.new(1,0,0,1),   "000000");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,1,1,-1),  UDim2.new(1,-2,0,1),  "464646");
	local SearchBox = self:CreateInstance("Frame", {
		Parent           = Outer;
		AnchorPoint      = Vector2.new(0, 1);
		Position         = UDim2.new(0, 5, 1, -5);
		Size             = UDim2.new(1, -10, 0, IsMobilePlatform and 34 or 24);
		BackgroundColor3 = Color3.fromHex("000000");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("Frame", {
		Parent           = SearchBox;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("464646");
		BorderSizePixel  = 0;
	});
	local SearchBoxInside = self:CreateInstance("Frame", {
		Parent           = SearchBox:FindFirstChildOfClass("Frame");
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent   = SearchBoxInside;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
			NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
		});
	});
	local SearchInput = self:CreateInstance("TextBox", {
		Parent            = SearchBoxInside;
		Position          = UDim2.new(0, 4, 0, 0);
		Size              = UDim2.new(1, -8, 1, 0);
		BackgroundTransparency = 1;
		BorderSizePixel   = 0;
		ClearTextOnFocus  = false;
		Text              = "";
		PlaceholderText   = "Type here...";
		PlaceholderColor3 = Color3.fromHex("939393");
		TextColor3        = Color3.fromHex("FFFFFF");
		TextSize          = 12;
		TextXAlignment    = Enum.TextXAlignment.Left;
		TextYAlignment    = Enum.TextYAlignment.Center;
		ClipsDescendants  = true;
	});
	if ProggyCleanFont then SearchInput.FontFace = ProggyCleanFont end;
	local PlayerListScroll = self:CreateInstance("ScrollingFrame", {
		Parent               = Content;
		Position             = UDim2.new(0, 2, 0, 2);
		Size                 = UDim2.new(1, -4, 1, -4);
		BackgroundTransparency = 1;
		BorderSizePixel      = 0;
		CanvasSize           = UDim2.new(0, 0, 0, 0);
		AutomaticCanvasSize  = Enum.AutomaticSize.Y;
		ScrollBarThickness   = 2;
		ScrollBarImageColor3 = Library.Accent;
		ScrollingDirection   = Enum.ScrollingDirection.Y;
		ClipsDescendants     = true;
	});
	Library:RegisterAccent(PlayerListScroll, "ScrollBarImageColor3");
	Library:_AttachScrollbar(PlayerListScroll);
	self:CreateInstance("UIListLayout", {
		Parent        = PlayerListScroll;
		FillDirection = Enum.FillDirection.Vertical;
		SortOrder     = Enum.SortOrder.LayoutOrder;
		Padding       = UDim.new(0, 1);
	});
	self:CreateInstance("UIPadding", {
		Parent   = PlayerListScroll;
		PaddingTop = UDim.new(0, 2);
		PaddingBottom = UDim.new(0, 12);
	});
    if not Opts.Parent then self:Draggable(Outer,TitleLbl) end
    local LP=game:GetService('Players').LocalPlayer
	local Players     = game:GetService("Players");
	local PlayerStates = {};
	local RowRefs     = {};
	if not getgenv().friendlys or type(getgenv().friendlys) ~= "table" then
		getgenv().friendlys = {};
	end;
	if not getgenv().prioritys or type(getgenv().prioritys) ~= "table" then
		getgenv().prioritys = {};
	end;
	local function IsInTable(tbl, playerName)
		if not tbl or type(tbl) ~= "table" then return false end;
		for _, name in pairs(tbl) do
			if type(name) == "string" and name:lower() == playerName:lower() then
				return true;
			end;
		end;
		return false;
	end;
	local function RemoveFromTable(tbl, playerName)
		if not tbl or type(tbl) ~= "table" then return end;
		for i = #tbl, 1, -1 do
			if type(tbl[i]) == "string" and tbl[i]:lower() == playerName:lower() then
				table.remove(tbl, i);
			end;
		end;
	end;
	local function AddToTable(tbl, playerName)
		if not tbl or type(tbl) ~= "table" then return end;
		if not IsInTable(tbl, playerName) then
			table.insert(tbl, playerName);
		end;
	end;
	local function GetStateFromTables(Player)
		if IsInTable(getgenv().friendlys, Player.Name) then
			return "Friendly";
		elseif IsInTable(getgenv().prioritys, Player.Name) then
			return "Priority";
		end;
		return "Neutral";
	end;
	local function UpdatePlayerState(Player, NewState)
		RemoveFromTable(getgenv().friendlys, Player.Name);
		RemoveFromTable(getgenv().prioritys, Player.Name);
		if NewState == "Friendly" then
			AddToTable(getgenv().friendlys, Player.Name);
		elseif NewState == "Priority" then
			AddToTable(getgenv().prioritys, Player.Name);
		end;
		PlayerStates[Player] = NewState;
	end;
	local function GetStateColor(Player, State)
		if Player == LP then return Library.Accent end;
		if State == "Friendly" then return Color3.fromRGB(210, 210, 210) end;
		if State == "Priority" then return Color3.fromRGB(255, 255, 255) end;
		return Color3.fromHex("A0A0A0");
	end;
	local function GetStateText(Player, State)
		if Player == LP then return "LocalPlayer" end;
		return State or "Neutral";
	end;
	local function IsModerator(Player)
		local moderators = getgenv().moderators;
		if not moderators or type(moderators) ~= "table" then return false end;
		for _, modName in pairs(moderators) do
			if type(modName) == "string" and modName:lower() == Player.Name:lower() then
				return true;
			end;
		end;
		return false;
	end;
	local function BuildRow(Player, Idx)
		local State = GetStateFromTables(Player);
		PlayerStates[Player] = State;
		local IsMod = IsModerator(Player);
		local Row = self:CreateInstance("Frame", {
			Name             = "Row_" .. Player.Name;
			Parent           = PlayerListScroll;
			Size             = UDim2.new(1, 0, 0, IsMobilePlatform and 36 or 24);
			BackgroundColor3 = Color3.fromHex("1E1E1E");
			BackgroundTransparency = 1;
			BorderSizePixel  = 0;
			LayoutOrder      = Idx;
		});

		self:CreateInstance("Frame", {
			Parent           = Row;
			AnchorPoint      = Vector2.new(0, 1);
			Position         = UDim2.new(0, 0, 1, 0);
			Size             = UDim2.new(1, 0, 0, 1);
			BackgroundColor3 = Color3.fromHex("222222");
			BorderSizePixel  = 0;
			ZIndex           = 2;
		});
		local Btn = self:CreateInstance("TextButton", {
			Parent                 = Row;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			AutoButtonColor        = false;
			Text                   = "";
			ZIndex                 = 4;
		});
		local NameLbl = self:CreateInstance("TextLabel", {
			Parent                 = Row;
			AnchorPoint            = Vector2.new(0, 0.5);
			Position               = UDim2.new(0, 4, 0.5, 0);
			Size                   = UDim2.new(0.45, 0, 1, 0);
			BackgroundTransparency = 1;
			Text                   = Player.Name;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
			TextTruncate           = Enum.TextTruncate.AtEnd;
			ZIndex                 = 5;
		});
		if ProggyCleanFont then NameLbl.FontFace = ProggyCleanFont end;
		local ModLbl = self:CreateInstance("TextLabel", {
			Name                   = "ModLbl";
			Parent                 = Row;
			AnchorPoint            = Vector2.new(0, 0.5);
			Position               = UDim2.new(0.45, 4, 0.5, 0);
			Size                   = UDim2.new(0.10, 0, 1, 0);
			BackgroundTransparency = 1;
			Text                   = "";
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
			ZIndex                 = 5;
		});
		if ProggyCleanFont then ModLbl.FontFace = ProggyCleanFont end;
		if IsMod then
			ModLbl.RichText = true;
			ModLbl.Text = '[<font color="#' .. Library.Accent:ToHex() .. '">M</font>]';
		end;
		local StateLbl = self:CreateInstance("TextLabel", {
			Name                   = "StateLbl";
			Parent                 = Row;
			AnchorPoint            = Vector2.new(1, 0.5);
			Position               = UDim2.new(1, -4, 0.5, 0);
			Size                   = UDim2.new(0.45, 0, 1, 0);
			BackgroundTransparency = 1;
			Text                   = GetStateText(Player, State);
			TextColor3             = GetStateColor(Player, State);
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Right;
			TextYAlignment         = Enum.TextYAlignment.Center;
			ZIndex                 = 5;
		});
		if ProggyCleanFont then StateLbl.FontFace = ProggyCleanFont end;
		Btn.MouseEnter:Connect(function()
			TweenService:Create(Row, TweenInfo.new(0.1), { BackgroundTransparency = 0.7 }):Play();
		end);
		Btn.MouseLeave:Connect(function()
			TweenService:Create(Row, TweenInfo.new(0.1), { BackgroundTransparency = 1 }):Play();
		end);
		if Player ~= LP then
			Btn.Activated:Connect(function()
				local Cur = GetStateFromTables(Player);
				local Next = Cur == "Neutral" and "Friendly" or Cur == "Friendly" and "Priority" or "Neutral";
				UpdatePlayerState(Player, Next);
				TweenService:Create(Row, TweenInfo.new(0.08), { BackgroundTransparency = 0.25 }):Play();
				task.delay(0.1, function()
					TweenService:Create(Row, TweenInfo.new(0.14), { BackgroundTransparency = 1 }):Play();
				end);
				StateLbl.Text       = GetStateText(Player, Next);
				StateLbl.TextColor3 = GetStateColor(Player, Next);
			end);
		end;
		return Row;
	end;
	local function RefreshPlayerList()
        if not Outer.Parent or Library.Unloaded then return end
		for _, Ref in RowRefs do
			if Ref and Ref.Parent then Ref:Destroy() end;
		end;
		table.clear(RowRefs);
		local SearchText = string.lower(SearchInput.Text);
		local Idx = 0;
		if LP and (SearchText == "" or string.find(string.lower(LP.Name), SearchText, 1, true)) then
			table.insert(RowRefs, BuildRow(LP, Idx));
			Idx += 1;
		end;
		for _, Player in Players:GetPlayers() do
			if Player ~= LP then
				if SearchText == "" or string.find(string.lower(Player.Name), SearchText, 1, true) then
					table.insert(RowRefs, BuildRow(Player, Idx));
					Idx += 1;
				end;
			end;
		end;
	end;
	RefreshPlayerList();
	local added=Library:Connection(Players.PlayerAdded,function() RefreshPlayerList() end);
	local removed=Library:Connection(Players.PlayerRemoving,function(Player)
		RemoveFromTable(getgenv().friendlys, Player.Name);
		RemoveFromTable(getgenv().prioritys, Player.Name);
		task.defer(RefreshPlayerList);
	end);
	SearchInput:GetPropertyChangedSignal("Text"):Connect(RefreshPlayerList);
    Outer.Destroying:Connect(function() added:Disconnect(); removed:Disconnect() end)
    if Opts.Parent then
        local scale=Outer:FindFirstChildOfClass('UIScale')
        if scale then scale:Destroy() end
        Outer.Parent=Opts.Parent; Outer.AnchorPoint=Vector2.zero; Outer.Position=UDim2.fromOffset(0,0)
        Outer.Size=UDim2.new(1,0,0,Height); Gui:Destroy()
        local row={Outer=Outer,Destroyed=false}
        function row:SetVisible(v) if not self.Destroyed then Outer.Visible=not not v end end
        function row:Refresh() RefreshPlayerList() end
        function row:Destroy()
            if self.Destroyed then return end
            self.Destroyed=true; added:Disconnect(); removed:Disconnect(); Outer:Destroy()
        end
        Library._Playerlist=row
        return row
    end
	local FadeOriginals = nil;
	local ActiveFade = nil;
	local function CaptureFade()
		local Map = {};
		local Types = {
			Frame = {"BackgroundTransparency"};
			TextLabel = {"BackgroundTransparency","TextTransparency"};
			TextButton = {"BackgroundTransparency","TextTransparency"};
			TextBox = {"BackgroundTransparency","TextTransparency"};
			ScrollingFrame = {"BackgroundTransparency"};
			UIStroke = {"Transparency"};
			UIShadow = {"Transparency"};
		};
		local function Cap(Inst)
			local Props = Types[Inst.ClassName];
			if not Props then return end;
			local PMap = {};
			for _, P in Props do
				local Ok, V = pcall(function() return Inst[P] end);
				if Ok then PMap[P] = V end;
			end;
			Map[Inst] = PMap;
		end;
		Cap(Outer);
		for _, D in Outer:GetDescendants() do Cap(D) end;
		return Map;
	end;
	local Obj = { Gui = Gui, Outer = Outer, _Visible = true };
	function Obj:SetVisible(State)
		State = State and true or false;
		if self._Visible == State and Gui.Enabled == State and not ActiveFade then return end;
		self._Visible = State;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if Library._ReduceAnimations then
			Library:_SnapFadeGroup(FadeOriginals, State and "in" or "out");
			Gui.Enabled = State; return;
		end;
		if not State then
			FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
		elseif not FadeOriginals then
			FadeOriginals = CaptureFade();
		end;
		if State then
			Gui.Enabled = true;
			ActiveFade = Library:_FadeGroup(FadeOriginals, "in", 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
				ActiveFade = nil;
			end);
		else
			ActiveFade = Library:_FadeGroup(FadeOriginals, "out", 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, function()
				if not self._Visible then Gui.Enabled = false end;
				ActiveFade = nil;
			end);
		end;
	end;
	Library:_MakeSatelliteBindable(Obj);
	function Obj:PositionNextTo(Window)
		local WinOuter = Window.Outer;
		if not WinOuter then return end;
		local function UpdatePos()
			local WinPos  = WinOuter.AbsolutePosition;
			local WinSize = WinOuter.AbsoluteSize;
			Outer.AnchorPoint = Vector2.new(1, 0);
			Outer.Position = UDim2.fromOffset(WinPos.X - 2, WinPos.Y + GuiInset);
		end;
		task.defer(UpdatePos);
		WinOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePos);
		WinOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePos);
	end;
	function Obj:PositionBelow(OtherObj)
		local OtherOuter = OtherObj.Outer;
		if not OtherOuter then return end;
		local function UpdatePos()
			local P = OtherOuter.AbsolutePosition;
			local S = OtherOuter.AbsoluteSize;
			Outer.AnchorPoint = Vector2.new(0, 0);
			Outer.Position = UDim2.fromOffset(P.X, P.Y + S.Y + 2 + GuiInset);
		end;
		task.defer(UpdatePos);
		OtherOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePos);
		OtherOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePos);
	end;
	function Obj:Refresh() RefreshPlayerList() end;
	function Obj:Destroy() Gui:Destroy() end;
	Library:_AutoBindSatellite(Obj, Opts, "Players");
	Library._Playerlist = Obj;
	return Obj;
end;
ApplySettingsContents = function(self)
		local SecMenu = self:Section({ Name = "Menu", Side = "Left" });
        local PageStyleDropdown = SecMenu:Dropdown({
            Name = "Page Style"; Flag = "PageStyle";
            Options = { "Auto", "Sidebar", "Native" };
            Default = Library.PageStyle;
            Tooltip = "Auto adapts to width. Sidebar places pages on the left. Native places them at the top.";
            Callback = function(V) Library:SetPageStyle(V) end;
        });
        local TabStyleDropdown = SecMenu:Dropdown({
            Name = "Tab Style"; Flag = "TabStyle";
            Options = { "Sidebar", "Native" };
            Default = Library.TabStyle;
            Callback = function(V) Library:SetTabStyle(V) end;
        });
        styleControls.PageStyle[PageStyleDropdown]=true
        styleControls.TabStyle[TabStyleDropdown]=true
		SecMenu:Dropdown({
			Name    = "Notification Position"; Flag = "NotifyPosition";
			Options = { "Top Right", "Top Left" };
			Default = "Top Right";
			Callback = function(V) Library:SetNotifyPosition(V) end;
		});
		SecMenu:Dropdown({
			Name    = "Easing Style"; Flag = "MenuEaseStyle";
			Options = { "Linear", "Cubic", "Quad", "Quart", "Quint", "Sine", "Exponential", "Circular", "Back", "Elastic", "Bounce" };
			Default = "Quint";
			Callback = function(V) Library.EasingStyle = Enum.EasingStyle[V] end;
		});
		SecMenu:Dropdown({
			Name = "Easing Direction"; Flag = "MenuEaseDir";
			Options = { "In", "Out", "InOut" };
			Default = "Out";
			Callback = function(V) Library.EasingDirection = Enum.EasingDirection[V] end;
		});
		Library.EasingStyle     = Enum.EasingStyle.Quint;
		Library.EasingDirection = Enum.EasingDirection.Out;
		SecMenu:Slider({
			Name = "Tweening Speed"; Flag = "TweeningSpeed";
			Min = 0.05, Max = 2, Step = 0.05, Decimals = 2, Default = 1;
			Callback = function(V) Library.AnimationSpeed = V end;
		});
		local UIScaleSlider = SecMenu:Slider({
			Name = "UI Scale"; Flag = "MobileUIScale";
			Min = 50; Max = 300; Step = 5; Decimals = 0; Suffix = "%";
			Default = math.clamp(math.floor((Library._UIScaleValue or 1) * 100 + 0.5), 50, 300);
            Tooltip = "Manual size; Auto UI Scale fits the screen and adjusts for high resolutions";
			Callback = function(V) Library:SetDPIScale(V) end;
		});
        Library._ScaleControl=UIScaleSlider
		SecMenu:Button({
			Name = "Auto UI Scale";
			Tooltip = "Fit the menu to the screen automatically";
			Callback = function()
                Library:SetAutoUIScale();
				Library:Notify("UI scale: auto", 2);
			end;
		});
		local LiteToggle = SecMenu:Toggle({
			Name = "Lite Animations"; Flag = "MobileLiteAnim";
			Default = Library._ReduceAnimations == true;
            Tooltip = "Turn off for moving highlights and full transitions";
			Callback = function(S) Library:SetReduceAnimations(S) end;
		});
		local MenuBtnToggle = nil;
		if IsMobilePlatform then
			MenuBtnToggle = SecMenu:Toggle({
				Name = "Floating Menu Button"; Flag = "MobileMenuBtn";
				Default = Library._MobileMenuButtonEnabled ~= false;
				Tooltip = "Shows Toggle UI / Lock UI when the mini bar is not in use";
				Callback = function(S)
					Library._MobileMenuButtonEnabled = S;
					if S and Library.CreateMobileMenuButton then Library:CreateMobileMenuButton() end;
					Library:_SyncMobileMenuButton();
				end;
			});
		end;
        local MenuKeybindRow=Keys.menuRow(SecMenu,'MenuKeybind','Menu Keybind','_Menu Keybind')
        local backupFlag='MenuKey'
        local previous=rawget(Library.Options,backupFlag)
        if previous and not previous.IsMenuSlot then backupFlag='_Menu Keybind Alt' end
        local MenuKeybindAltRow=Keys.menuRow(SecMenu,'MenuKeybindAlt','Backup Menu Key',backupFlag)
        SecMenu:Button({Name='Reset menu keys',Callback=function()
            Library:ResetMenuKeys();Library:Notify('Menu keys: RightShift / Insert',2)
        end});
		SecMenu:Button({
			Name = "Unload"; Confirm = true;
			Tooltip = "Destroy the whole UI (Library:Unload)";
			Callback = function() Library:Unload() end;
		});
		local SecHud = self:Section({ Name = "HUD", Side = "Right" });
		local WatermarkToggle = SecHud:Toggle({
			Name     = "Watermark", Default = true;
			Callback = function(S) if Library._Watermark then Library._Watermark:SetVisible(S) end end;
		});
		SecHud:Dropdown({
			Name    = "Watermark Options";
			Multi   = true;
			Flag    = "WatermarkOpts";
			Options = { "Title", "Fps", "Ping", "Game Name", "User ID", "LocalPlayer Name", "Date" };
			Default = { "Title", "Fps", "Ping","Game Name","Date" };
		});
		SecHud:Slider({ Name = "Refresh Rate", Flag = "WatermarkRate", Min = 0, Max = 2, Step = 0.05, Decimals = 2, Default = 0.1 });
		local KeybindListToggle = SecHud:Toggle({
			Name     = "Keybind List", Default = not IsMobilePlatform;
			Callback = function(S) if Library._KeybindList then Library._KeybindList:SetVisible(S) end end;
		});
		do
			local LP = game:GetService("Players").LocalPlayer;
			local Fps, FpsAcc, FpsCnt = 60, 0, 0;
			Library:Connection(RunService.RenderStepped, function(Dt)
				FpsCnt = FpsCnt + 1; FpsAcc = FpsAcc + Dt;
				if FpsAcc >= 0.5 then
					Fps = math.round(FpsCnt / FpsAcc);
					FpsCnt, FpsAcc = 0, 0;
				end;
			end);
			local GameName = "Roblox";
			task.spawn(function()
				local Ok, Info = pcall(game.GetService(game, "MarketplaceService").GetProductInfo, game:GetService("MarketplaceService"), game.PlaceId);
				if Ok and Info and Info.Name then GameName = Info.Name end;
			end);
			local Acc = 0;
            -- Recompose the HUD from its fields. Never parse already-rendered stats
            -- back into the title, or overwrite it with a hardcoded library name.
            local function renderHUD(W)
                if not W or W.Destroyed or W._AutoUpdate==false then return end
                local fields=Library.Flags.WatermarkOpts or {}
                local parts={}
                if fields.Title and W.Title~='' then table.insert(parts,W.Title) end
                if fields.Fps then table.insert(parts,Fps..' fps') end
                if fields.Ping and LP then table.insert(parts,math.round(LP:GetNetworkPing()*1000)..' ms') end
                if fields['Game Name'] then table.insert(parts,GameName) end
                if fields['User ID'] and LP then table.insert(parts,tostring(LP.UserId)) end
                if fields['LocalPlayer Name'] and LP then table.insert(parts,LP.Name) end
                if fields.Date then table.insert(parts,os.date('%H:%M:%S')) end
                local body=table.concat(parts,' | ')
                local prefix=Library.Flags.MenuPrefix or ''
                local suffix=Library.Flags.MenuSuffix or ''
                if prefix~='' then body=prefix..(body~='' and ' ' or '')..body end
                if suffix~='' then body=body..(body~='' and ' ' or '')..suffix end
                if W:GetText()~=body then W:SetText(body) end
            end
            Library._RenderWatermark=renderHUD
            Library:Connection(RunService.Heartbeat,function(Dt)
                local W=Library._Watermark
                if not (W and W.Gui and W.Gui.Enabled) or W._AutoUpdate==false then return end
                Acc+=Dt
                if Acc<(tonumber(W.RefreshRate) or Library.Flags.WatermarkRate or .1) then return end
                Acc=0
                renderHUD(W)
            end)
		end;
		local Controls = {
			Sections = {
				Menu = SecMenu;
				HUD  = SecHud;
			};
            PageStyle = PageStyleDropdown;
            TabStyle = TabStyleDropdown;
			Watermark      = WatermarkToggle;
			KeybindList    = KeybindListToggle;
			UIScale        = UIScaleSlider;
			LiteAnimations = LiteToggle;
			MenuKeybind    = MenuKeybindRow;
            MenuKeybindAlt = MenuKeybindAltRow;
			FloatingButton = MenuBtnToggle;
			Unload = function() Library:Unload() end;
		};
		return Controls;
end;
function Library:SettingsTab(Window, Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	Window = Window or Opts.Window or Library.CurrentlyOpen;
	assert(Window and Window.Tab, "SettingsTab/SettingsWindow: no window to attach to — create a Library:Window(...) first (or pass Window = win)");
	local Tab = (Opts.Tab and Opts.Tab.Section) and Opts.Tab
		or Window:Tab({ Name = tostring(Opts.TabName or Opts.Name or Opts.Title or "Settings") });
	local Obj = { _Tab = Tab, _Window = Window, _Visible = true, Gui = nil, Outer = nil, Controls = nil };
	function Obj:Section(SecOpts)
		return Tab:Section(SecOpts);
	end;
	function Obj:ApplySettings()
		self.Controls = ApplySettingsContents(self);
		Tab.SettingsControls = self.Controls;
		Library._SettingsTab = Tab;
		return self;
	end;
	function Obj:SetVisible(State)
		self._Visible = State and true or false;
		if State then
			for _, T in ipairs(Window._Tabs or {}) do
				if T ~= Tab and T.Active then T:SetActive(false) end;
			end;
			Tab:SetActive(true);
		end;
	end;
	function Obj:SyncWithWindow(_) end;
	function Obj:PositionNextTo(_) end;
	function Obj:Destroy()
		if Tab.Button then Tab.Button:Destroy() end;
		if Tab.Page then Tab.Page:Destroy() end;
	end;
	Library._SettingsWindow = Obj;
	return Obj;
end;
function Library:SettingsWindow(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	return Library:SettingsTab(Opts.Window or Library.CurrentlyOpen, Opts);
end;
function Library:GetSettings()
	return Library._SettingsWindow or Library._SettingsTab;
end;
function Library:_BuildPreview(Parent, Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Height = tonumber(Opts.Height) or 260;
	local Settings = {
		Enabled        = Opts.Enabled == true;
		Box            = false;
		BoxColorHigh   = { Color = Color3.fromRGB(255, 255, 255), Alpha = 1 };
		BoxColorLow    = { Color = Color3.fromRGB(255, 255, 255), Alpha = 1 };
		Fill           = false;
		FillColorHigh  = { Color = Color3.fromRGB(255, 255, 255), Alpha = 0.5 };
		FillColorLow   = { Color = Color3.fromRGB(255, 255, 255), Alpha = 0.5 };
		Glow           = false;
		GlowColorHigh  = { Color = Color3.fromRGB(255, 255, 255), Alpha = 0.5 };
		GlowColorLow   = { Color = Color3.fromRGB(255, 255, 255), Alpha = 0.5 };
		Healthbar      = false;
		HealthbarText  = false;
		HealthHigh     = { Color = Color3.fromRGB(38, 255, 0),  Alpha = 1 };
		HealthMid      = { Color = Color3.fromRGB(255, 179, 0), Alpha = 1 };
		HealthLow      = { Color = Color3.fromRGB(255, 0, 0),   Alpha = 1 };
		Name           = false;
		NameColor      = { Color = Color3.fromRGB(255, 255, 255), Alpha = 1 };
		Distance       = false;
		DistanceColor  = { Color = Color3.fromRGB(255, 255, 255), Alpha = 1 };
		Weapon         = false;
		WeaponColor    = { Color = Color3.fromRGB(255, 255, 255), Alpha = 1 };
		Flags          = false;
		FlagsColor     = { Color = Color3.fromRGB(255, 255, 255), Alpha = 1 };
		BoxRotation    = 90;
		FillRotation   = 90;
		GlowRotation   = 90;
		AutoRotate     = true;
		RotationSpeed  = 0.01;
		ZoomMultiplier = 2;
		BoxType        = "Normal";
		BoxThickness   = 1;
		OutlineEnabled = false;
		OutlineColor   = { Color = Color3.fromRGB(0, 0, 0), Alpha = 0.5 };
		FillColorMid   = { Color = Color3.fromRGB(255, 255, 255), Alpha = 0.5 };
		Skeleton       = false;
		Chams          = false;
		ChamsColor     = { Color = Color3.fromRGB(59, 144, 204), Alpha = 0.4 };
	};
	local Container = Library:CreateInstance("Frame", {
		Name             = "Preview";
		Parent           = Parent;
		Size             = Opts.Size or UDim2.new(1, 0, 0, Height);
		BackgroundColor3 = Color3.fromHex("000000");
		BorderSizePixel  = 0;
	});
	local BoxGray = Library:CreateInstance("Frame", {
		Parent = Container; Position = UDim2.new(0, 1, 0, 1);
		Size = UDim2.new(1, -2, 1, -2); BackgroundColor3 = Color3.fromHex(Opts.ClassicWindow and "393939" or "464646"); BorderSizePixel = 0;
	});
	local BoxInside = Library:CreateInstance("Frame", {
		Parent = BoxGray; Position = UDim2.new(0, 1, 0, 1);
		Size = UDim2.new(1, -2, 1, -2); BackgroundColor3 = Color3.fromHex("FFFFFF"); BorderSizePixel = 0;
	});
	Library:CreateInstance("UIGradient", {
		Parent = BoxInside; Rotation = 90;
		Color = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("101010"));
		});
	});
	local Area = Library:CreateInstance("TextButton", {
		Name                   = "Area";
		Parent                 = BoxInside;
		Size                   = UDim2.new(1, 0, 1, 0);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		AutoButtonColor        = false;
		Text                   = "";
		ClipsDescendants       = true;
	});
	local Viewport = Library:CreateInstance("ViewportFrame", {
		Name                   = "Viewport";
		Parent                 = Area;
		AnchorPoint            = Vector2.new(0.5, 0.5);
		Position               = UDim2.new(0.5, 0, 0.5, 0);
		Size                   = UDim2.new(0, Height, 0, Height);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	local ChamsFrame = Library:CreateInstance("Frame", {
		Name                   = "ChamsFrame";
		Parent                 = Area;
		AnchorPoint            = Vector2.new(0.5, 0.5);
		Position               = UDim2.new(0.5, 0, 0.5, 0);
		Size                   = UDim2.new(0, Height, 0, Height);
		BackgroundColor3       = Color3.fromRGB(59, 144, 204);
		BackgroundTransparency = 0.6;
		BorderSizePixel        = 0;
		Visible                = false;
		ZIndex                 = 1;
	});
	Library:CreateInstance("UICorner", { Parent = ChamsFrame; CornerRadius = UDim.new(0.05, 0) });
	local Esp = Library:CreateInstance("Frame", {
		Name                   = "Esp";
		Parent                 = Area;
		AnchorPoint            = Vector2.new(0.5, 0);
		Size                   = UDim2.new(0, 150, 0, 250);
		BackgroundColor3       = Color3.fromRGB(255, 255, 255);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		Visible                = false;
		ZIndex                 = 2;
	});
	local FillGradient = Library:CreateInstance("UIGradient", {
		Parent       = Esp;
		Rotation     = 90;
		Transparency = NewNumberSequence({
			NewNumberSequenceKeypoint(0, 1);
			NewNumberSequenceKeypoint(1, 0);
		});
	});
	local BoxOutline = Library:CreateInstance("UIStroke", {
		Parent       = Esp;
		Thickness    = 3;
		Color        = Color3.fromHex("000000");
		LineJoinMode = Enum.LineJoinMode.Miter;
		Transparency = 0.5;
		Enabled      = false;
	});
	local BoxAccent = Library:CreateInstance("UIStroke", {
		Parent       = Esp;
		Thickness    = 1;
		Color        = Color3.fromRGB(255, 255, 255);
		LineJoinMode = Enum.LineJoinMode.Miter;
		Enabled      = false;
	});
	local BoxGradient = Library:CreateInstance("UIGradient", { Parent = BoxAccent; Rotation = 90 });
	local BoxCircleCorner = Library:CreateInstance("UICorner", {
		Parent       = Esp;
		CornerRadius = UDim.new(0, 0);
	});
	local CornerFrames = {};
	for i = 1, 8 do
		local cf = Library:CreateInstance("Frame", {
			Parent           = Esp;
			BackgroundColor3 = Color3.fromRGB(255, 255, 255);
			BorderSizePixel  = 0;
			Visible          = false;
			ZIndex           = 3;
		});
		Library:CreateInstance("UIStroke", {
			Parent       = cf;
			Thickness    = 1;
			Color        = Color3.fromRGB(0, 0, 0);
			Transparency = 0.5;
			LineJoinMode = Enum.LineJoinMode.Miter;
			Enabled      = false;
		});
		CornerFrames[i] = cf;
	end;
	local Glow = Library:CreateInstance("ImageLabel", {
		Name                   = "Glow";
		Parent                 = Esp;
		Position               = UDim2.new(0, -23, 0, -23);
		Size                   = UDim2.new(1, 45, 1, 45);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		Image                  = "rbxassetid://18245826428";
		ImageColor3            = Color3.fromRGB(255, 255, 255);
		ImageTransparency      = 0.8;
		ScaleType              = Enum.ScaleType.Slice;
		SliceCenter            = Rect.new(Vector2.new(21, 21), Vector2.new(80, 80));
		Visible                = false;
	});
	local GlowGradient = Library:CreateInstance("UIGradient", { Parent = Glow; Rotation = 90 });
	local Healthbar = Library:CreateInstance("Frame", {
		Name                   = "Healthbar";
		Parent                 = Esp;
		AnchorPoint            = Vector2.new(1, 0);
		Position               = UDim2.new(0, -4, 0, -2);
		Size                   = UDim2.new(0, 4, 1, 4);
		BackgroundColor3       = Color3.fromRGB(0, 0, 0);
		BackgroundTransparency = 0.5;
		BorderSizePixel        = 0;
		Visible                = false;
		ZIndex                 = 2;
	});
	local HealthAccent = Library:CreateInstance("Frame", {
		Parent           = Healthbar;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromRGB(255, 255, 255);
		BorderSizePixel  = 0;
		ZIndex           = 2;
	});
	local HealthGradient = Library:CreateInstance("UIGradient", {
		Parent   = HealthAccent;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0,   Settings.HealthHigh.Color);
			NewColorSequenceKeypoint(0.5, Settings.HealthMid.Color);
			NewColorSequenceKeypoint(1,   Settings.HealthLow.Color);
		});
	});
	local HealthFade = Library:CreateInstance("Frame", {
		Parent           = Healthbar;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 0);
		BackgroundColor3 = Color3.fromRGB(0, 0, 0);
		BorderSizePixel  = 0;
		ZIndex           = 3;
	});
	local HealthText = Library:CreateInstance("TextLabel", {
		Name                   = "HealthText";
		Parent                 = Healthbar;
		AnchorPoint            = Vector2.new(1, 0.5);
		Position               = UDim2.new(0, -2, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.XY;
		BackgroundTransparency = 1;
		Text                   = "100";
		TextColor3             = Color3.fromRGB(0, 255, 0);
		TextSize               = 12;
		Visible                = false;
		ZIndex                 = 2;
	});
	Library:CreateInstance("UIStroke", { Parent = HealthText; LineJoinMode = Enum.LineJoinMode.Miter; Transparency = 0.5 });
	local NameLbl = Library:CreateInstance("TextLabel", {
		Name                   = "Name";
		Parent                 = Esp;
		AnchorPoint            = Vector2.new(0.5, 1);
		Position               = UDim2.new(0.5, 0, 0, -4);
		AutomaticSize          = Enum.AutomaticSize.XY;
		BackgroundTransparency = 1;
		Text                   = "Player";
		TextColor3             = Color3.fromRGB(255, 255, 255);
		TextSize               = 12;
		Visible                = false;
		ZIndex                 = 2;
	});
	Library:CreateInstance("UIStroke", { Parent = NameLbl; LineJoinMode = Enum.LineJoinMode.Miter; Transparency = 0.5 });
	local BottomHolder = Library:CreateInstance("Frame", {
		Name                   = "Bottom";
		Parent                 = Esp;
		Position               = UDim2.new(0, -2, 1, 4);
		Size                   = UDim2.new(1, 4, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		ZIndex                 = 2;
	});
	Library:CreateInstance("UIListLayout", {
		Parent    = BottomHolder;
		Padding   = UDim.new(0, 1);
		SortOrder = Enum.SortOrder.LayoutOrder;
	});
	local DistLbl = Library:CreateInstance("TextLabel", {
		Name                   = "Distance";
		Parent                 = BottomHolder;
		Size                   = UDim2.new(1, 0, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		Text                   = "0st";
		TextColor3             = Color3.fromRGB(255, 255, 255);
		TextSize               = 12;
		Visible                = false;
		ZIndex                 = 2;
	});
	Library:CreateInstance("UIStroke", { Parent = DistLbl; LineJoinMode = Enum.LineJoinMode.Miter; Transparency = 0.5 });
	local WeaponLbl = Library:CreateInstance("TextLabel", {
		Name                   = "Weapon";
		Parent                 = BottomHolder;
		Size                   = UDim2.new(1, 0, 0, 0);
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		Text                   = "none";
		TextColor3             = Color3.fromRGB(255, 255, 255);
		TextSize               = 12;
		Visible                = false;
		ZIndex                 = 2;
	});
	Library:CreateInstance("UIStroke", { Parent = WeaponLbl; LineJoinMode = Enum.LineJoinMode.Miter; Transparency = 0.5 });
	local FlagsLbl = Library:CreateInstance("TextLabel", {
		Name                   = "Flags";
		Parent                 = Esp;
		Position               = UDim2.new(1, 4, 0, -2);
		AutomaticSize          = Enum.AutomaticSize.XY;
		BackgroundTransparency = 1;
		Text                   = "Flags";
		TextColor3             = Color3.fromRGB(255, 255, 255);
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		Visible                = false;
		ZIndex                 = 2;
	});
	Library:CreateInstance("UIStroke", { Parent = FlagsLbl; LineJoinMode = Enum.LineJoinMode.Miter; Transparency = 0.5 });
	if ProggyCleanFont then
		for _, L in { HealthText, NameLbl, DistLbl, WeaponLbl, FlagsLbl } do
			L.FontFace = ProggyCleanFont;
		end;
	end;
	local function UpdateCorners()
		local t          = Settings.BoxThickness;
		local col        = Settings.BoxColorHigh.Color;
		local vis        = Settings.Box and (Settings.BoxType == "Corner");
		local outEnabled = Settings.OutlineEnabled;
		local outColor   = Settings.OutlineColor.Color;
		local cornerData = {
			{ UDim2.new(0,    0,  0,    0), UDim2.new(0.25, 0, 0,    t) },
			{ UDim2.new(0,    0,  0,    0), UDim2.new(0,    t, 0.25, 0) },
			{ UDim2.new(0.75, 0,  0,    0), UDim2.new(0.25, 0, 0,    t) },
			{ UDim2.new(1,   -t,  0,    0), UDim2.new(0,    t, 0.25, 0) },
			{ UDim2.new(0,    0,  1,   -t), UDim2.new(0.25, 0, 0,    t) },
			{ UDim2.new(0,    0,  0.75, 0), UDim2.new(0,    t, 0.25, 0) },
			{ UDim2.new(0.75, 0,  1,   -t), UDim2.new(0.25, 0, 0,    t) },
			{ UDim2.new(1,   -t,  0.75, 0), UDim2.new(0,    t, 0.25, 0) },
		};
		for i, cf in CornerFrames do
			cf.Position         = cornerData[i][1];
			cf.Size             = cornerData[i][2];
			cf.BackgroundColor3 = col;
			cf.Visible          = vis;
			local stroke = cf:FindFirstChildOfClass("UIStroke");
			if stroke then
				stroke.Color   = outColor;
				stroke.Enabled = outEnabled;
			end;
		end;
		BoxCircleCorner.CornerRadius = (Settings.BoxType == "Circle")
			and UDim.new(0.5, 0) or UDim.new(0, 0);
	end;
	local function Render()
		local isCorner = Settings.BoxType == "Corner";
		local isCircle = Settings.BoxType == "Circle";
		local isNormal = not isCorner and not isCircle;
		BoxOutline.Enabled         = Settings.Box and isNormal and Settings.OutlineEnabled;
		BoxAccent.Enabled          = Settings.Box and (isNormal or isCircle);
		BoxAccent.Thickness        = Settings.BoxThickness;
		Esp.BackgroundTransparency = Settings.Fill and 0 or 1;
		Glow.Visible               = Settings.Glow;
		Healthbar.Visible          = Settings.Healthbar;
		HealthText.Visible         = Settings.HealthbarText;
		NameLbl.Visible            = Settings.Name;
		DistLbl.Visible            = Settings.Distance;
		WeaponLbl.Visible          = Settings.Weapon;
		FlagsLbl.Visible           = Settings.Flags;
		NameLbl.TextColor3   = Settings.NameColor.Color;
		DistLbl.TextColor3   = Settings.DistanceColor.Color;
		WeaponLbl.TextColor3 = Settings.WeaponColor.Color;
		FlagsLbl.TextColor3  = Settings.FlagsColor.Color;
		FillGradient.Color = NewColorSequence({
			NewColorSequenceKeypoint(0,   Settings.FillColorHigh.Color);
			NewColorSequenceKeypoint(0.5, Settings.FillColorMid.Color);
			NewColorSequenceKeypoint(1,   Settings.FillColorLow.Color);
		});
		FillGradient.Transparency = NewNumberSequence({
			NewNumberSequenceKeypoint(0,   1 - Settings.FillColorHigh.Alpha);
			NewNumberSequenceKeypoint(0.5, 1 - Settings.FillColorMid.Alpha);
			NewNumberSequenceKeypoint(1,   1 - Settings.FillColorLow.Alpha);
		});
		BoxGradient.Color = NewColorSequence({
			NewColorSequenceKeypoint(0, Settings.BoxColorHigh.Color);
			NewColorSequenceKeypoint(1, Settings.BoxColorLow.Color);
		});
		GlowGradient.Color = NewColorSequence({
			NewColorSequenceKeypoint(0, Settings.GlowColorHigh.Color);
			NewColorSequenceKeypoint(1, Settings.GlowColorLow.Color);
		});
		GlowGradient.Transparency = NewNumberSequence({
			NewNumberSequenceKeypoint(0, 1 - Settings.GlowColorHigh.Alpha);
			NewNumberSequenceKeypoint(1, 1 - Settings.GlowColorLow.Alpha);
		});
		HealthGradient.Color = NewColorSequence({
			NewColorSequenceKeypoint(0,   Settings.HealthHigh.Color);
			NewColorSequenceKeypoint(0.5, Settings.HealthMid.Color);
			NewColorSequenceKeypoint(1,   Settings.HealthLow.Color);
		});
		ChamsFrame.Visible                = Settings.Chams;
		ChamsFrame.BackgroundColor3       = Settings.ChamsColor.Color;
		ChamsFrame.BackgroundTransparency = 1 - Settings.ChamsColor.Alpha;
		FillGradient.Rotation = Settings.FillRotation;
		BoxGradient.Rotation  = Settings.BoxRotation;
		GlowGradient.Rotation = Settings.GlowRotation;
		UpdateCorners();
		if not Settings.Enabled then Esp.Visible = false end;
	end;
	Render();
	local ViewportCamera, Model, OriginalModel;
	local RotationX, RotationY = 0, 0;
	local Distance = 10;
	local Dragging = false;
	local Hovering = false;
	local LastPos  = Vector3.zero;
	local function StopViewing()
		ViewportCamera = nil;
		Model = nil;
		Viewport:ClearAllChildren();
	end;
	local function ViewModel(Item)
		if not Item then return end;
		StopViewing();
		if Item:IsA("Model") then
			if #Item:GetChildren()==0 then return end
            local saved=Item.Archivable
            Item.Archivable=true
            local ok,clone=pcall(function() return Item:Clone() end)
            Item.Archivable=saved
            if not ok or not clone then return end
            Model=clone
            for _,obj in ipairs(Model:GetDescendants()) do
                if obj:IsA('BaseScript') or obj:IsA('Sound') then obj:Destroy() end
            end
			Model.Parent = Viewport;
			if not Model.PrimaryPart then
				local Found = false;
				for _, Child in Model:GetDescendants() do
					if Child:IsA("BasePart") then
						Model.PrimaryPart = Child;
						Found = true;
						break;
					end;
				end;
				if not Found then Model:Destroy(); Model = nil; return end;
			end;
		elseif Item:IsA("BasePart") then
			Model = Instance.new("Model");
			Model.Parent = Viewport;
			local Clone = Item:Clone();
			Clone.Parent = Model;
			Clone.CFrame = CFrame.new();
			Model.PrimaryPart = Clone;
		else
			return;
		end;
		OriginalModel = Item;
		ViewportCamera = Library:CreateInstance("Camera", { Parent = Viewport; FieldOfView = 60 });
		Viewport.CurrentCamera = ViewportCamera;
	end;
	local function BoxSolve(Root)
		local UpVec    = Root.CFrame.UpVector;
		local RootPos  = Root.Position;
		local CamCF    = ViewportCamera.CFrame;
		local WorldTop    = RootPos + (UpVec * 1.8) + CamCF.UpVector;
		local WorldBottom = RootPos - (UpVec * 2.5) - CamCF.UpVector;
		local Dist = (RootPos - CamCF.Position).Magnitude;
		local HolderSize = Viewport.AbsoluteSize / Library:_GetUIScaleOf(Viewport);
		local Top = ViewportCamera:WorldToScreenPoint(WorldTop);
		Top = Vector2.new(Top.X * HolderSize.X, Top.Y * HolderSize.Y);
		local Bottom = ViewportCamera:WorldToScreenPoint(WorldBottom);
		Bottom = Vector2.new(Bottom.X * HolderSize.X, Bottom.Y * HolderSize.Y);
		local Width   = math.max(math.floor(math.abs(Top.X - Bottom.X)), 9);
		local BoxH    = math.max(math.floor(math.max(math.abs(Bottom.Y - Top.Y), Width / 2)), 12);
		local BoxSize = Vector2.new(math.floor(math.max(BoxH / 1.5, Width)), BoxH);
		local BoxPos  = Vector2.new(
			math.floor(Top.X * 0.5 + Bottom.X * 0.5 - BoxSize.X * 0.5),
			math.floor(math.min(Top.Y, Bottom.Y))
		);
		return BoxSize, BoxPos, math.floor(Dist * 0.333);
	end;
	local function ChangeHealth()
		local Value = math.abs(math.sin(tick()));
		local Eased = TweenService:GetValue(Value, Enum.EasingStyle.Exponential, Enum.EasingDirection.InOut);
		HealthFade.Size = UDim2.new(1, -2, 1 - Eased, 0);
		local C = Settings.HealthLow.Color:Lerp(Settings.HealthMid.Color, Eased):Lerp(Settings.HealthHigh.Color, Eased);
		HealthText.TextColor3 = C;
		HealthText.Text       = tostring(math.floor(Eased * 100 + 0.5));
		HealthText.Position   = UDim2.new(0, -2, 1 - Eased, 0);
	end;
    local disposed=false
    local viewLinks={}
    local pointer=nil
    local function trackView(signal,fn)
        local link=Library:Connection(signal,fn)
        table.insert(viewLinks,link)
    end
    local function clearPointer()
        pointer=nil;Dragging=false;Hovering=false
    end
    local function disposePreview()
        if disposed then return end
        disposed=true;clearPointer()
        for _,link in ipairs(viewLinks) do link:Disconnect() end
        table.clear(viewLinks)
    end
    Container.Destroying:Connect(disposePreview)
    if UserInputService.WindowFocusReleased then trackView(UserInputService.WindowFocusReleased,clearPointer) end
	Area.MouseEnter:Connect(function() Hovering = true end);
	Area.MouseLeave:Connect(function() Hovering = false end);
    trackView(Area.InputBegan,function(Input)
        if pointer or not Library:IsEffectivelyVisible(Area) or Library._Moving then return end
        if Input.UserInputType==Enum.UserInputType.MouseButton1 or Input.UserInputType==Enum.UserInputType.Touch then
            pointer=Input; Dragging=true; LastPos=Input.Position
        end
    end)
    trackView(UserInputService.InputEnded,function(Input)
        if pointer and (pointer==Input or (pointer.UserInputType==Enum.UserInputType.MouseButton1 and Input.UserInputType==pointer.UserInputType)) then
            Dragging=false;pointer=nil
        end
    end)
    trackView(UserInputService.InputChanged,function(Input)
        if not (Dragging or Hovering) then return end
        if disposed or not Library:IsEffectivelyVisible(Area) then clearPointer(); return end
        if pointer and ((pointer.UserInputType==Enum.UserInputType.Touch and Input==pointer) or
            (pointer.UserInputType==Enum.UserInputType.MouseButton1 and Input.UserInputType==Enum.UserInputType.MouseMovement)) then
			local Delta = Input.Position - LastPos;
			LastPos = Input.Position;
			RotationY = RotationY - Delta.X * 0.01;
			RotationX = math.clamp(RotationX - Delta.Y * 0.01, -math.pi / 2 + 0.1, math.pi / 2 - 0.1);
		elseif Hovering and Input.UserInputType == Enum.UserInputType.MouseWheel then
			local Mult = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 10 or Settings.ZoomMultiplier;
			Distance = math.clamp(Distance - Input.Position.Z * Mult, 1, 100);
		end;
	end);
	trackView(RunService.RenderStepped, function()
		if not (ViewportCamera and Model) then return end;
		if not Library:IsEffectivelyVisible(Area) then return end;
		if not Dragging and Settings.AutoRotate then
			RotationY = RotationY + Settings.RotationSpeed;
		end;
		local Root = Model.PrimaryPart or Model:FindFirstChild("HumanoidRootPart");
		if not Root then return end;
		local Center   = Root.Position;
		local Rotation = CFrame.Angles(0, RotationY, 0) * CFrame.Angles(RotationX, 0, 0);
		local CamCF    = CFrame.new(Center) * Rotation * CFrame.new(0, 0, Distance);
		ViewportCamera.CFrame = CFrame.lookAt(CamCF.Position, Center + Vector3.new(0, -1, 0));
		if Settings.Enabled then
			local BoxSize, BoxPos, Dist = BoxSolve(Root);
			Esp.Visible  = true;
            local cropY=0
            if Opts.ClassicWindow then
                cropY=(Area.AbsoluteSize.Y-Viewport.AbsoluteSize.Y)/(2*Library:_GetUIScaleOf(Viewport))
            end
            Esp.Position=UDim2.new(0.5,0,0,BoxPos.Y+cropY)
			Esp.Size     = UDim2.fromOffset(BoxSize.X, BoxSize.Y);
			DistLbl.Text = Dist .. "st";
			ChangeHealth();
		else
			Esp.Visible = false;
		end;
	end);
	task.defer(function()
		if disposed or Library.Unloaded or OriginalModel then return end;
		local LP = game:GetService("Players").LocalPlayer;
		if not LP or not Container.Parent then return end
        local function update(char)
            if not disposed and char and Container.Parent and not Library.Unloaded and (not OriginalModel or not OriginalModel.Parent) then ViewModel(char) end
        end
        update(LP.Character)
        trackView(LP.CharacterAdded,function(char) task.defer(update,char) end)
	end);
	if Opts.Tooltip then Library:Tooltip(Container, Opts.Tooltip) end;
	if Opts.Dependency and typeof(Opts.Dependency.OnChange) == "function" then
		Opts.Dependency:OnChange(function(S) Container.Visible = S end);
	end;
	local Obj = { Container = Container, Viewport = Viewport, Settings = Settings };
    Obj._CancelPointer=clearPointer
    Obj._DisposePreview=disposePreview
	function Obj:Get(Key) return Settings[Key] end;
	function Obj:Set(Key, Value, Alpha)
		local Cur = Settings[Key];
		if Cur == nil then return end;
		if typeof(Cur) == "table" and typeof(Value) == "Color3" then
			Cur.Color = Value;
			if Alpha ~= nil then Cur.Alpha = math.clamp(tonumber(Alpha) or 1, 0, 1) end;
		else
			Settings[Key] = Value;
		end;
		Render();
	end;
	function Obj:Update() Render() end;
	function Obj:SetText(Which, Text)
		local Map = { Name = NameLbl, Distance = DistLbl, Weapon = WeaponLbl, Flags = FlagsLbl };
		local L = Map[tostring(Which)];
		if L then L.Text = tostring(Text) end;
	end;
	function Obj:SyncFromESP(cfg)
		if type(cfg) ~= "table" then return end;
		Settings.Enabled      = cfg.Enabled == true;
		Settings.Box          = cfg.Boxes == true;
		local bc              = cfg.BoxColor or Color3.fromRGB(255, 255, 255);
		Settings.BoxColorHigh = { Color = bc, Alpha = 1 };
		Settings.BoxColorLow  = { Color = bc, Alpha = 1 };
		Settings.BoxType      = tostring(cfg.BoxType or "Normal");
		Settings.BoxThickness = tonumber(cfg.BoxThickness) or 1;
		local ol              = cfg.Outlines or {};
		Settings.OutlineEnabled = ol.Style ~= "None";
		Settings.OutlineColor   = { Color = ol.Color or Color3.fromRGB(0, 0, 0), Alpha = 1 };
		local bf = cfg.BoxFill or {};
		Settings.Fill = bf.Enabled == true;
		local bfg    = bf.Gradient or {};
		local fa     = 1 - (tonumber(bf.Transparency) or 0.9);
		if bfg.Enabled then
			Settings.FillColorHigh = { Color = bfg.Color1 or Color3.fromRGB(255, 255, 255), Alpha = fa };
			Settings.FillColorMid  = { Color = bfg.Color2 or Color3.fromRGB(255, 255, 255), Alpha = fa };
			Settings.FillColorLow  = { Color = bfg.Color3 or Color3.fromRGB(255, 255, 255), Alpha = fa };
		else
			local fc = bf.Color or Color3.fromRGB(255, 255, 255);
			Settings.FillColorHigh = { Color = fc, Alpha = fa };
			Settings.FillColorMid  = { Color = fc, Alpha = fa };
			Settings.FillColorLow  = { Color = fc, Alpha = fa };
		end;
		local hb  = cfg.HealthBar or {};
		Settings.Healthbar     = hb.Enabled == true;
		Settings.HealthbarText = hb.ShowText == true;
		local hbg = hb.Gradient or {};
		Settings.HealthHigh = { Color = hbg.Color1 or Color3.fromRGB(0, 255, 0),   Alpha = 1 };
		Settings.HealthMid  = { Color = hbg.Color2 or Color3.fromRGB(255, 255, 0), Alpha = 1 };
		Settings.HealthLow  = { Color = hbg.Color3 or Color3.fromRGB(255, 0, 0),   Alpha = 1 };
		Settings.Name        = cfg.Names == true;
		Settings.NameColor   = { Color = cfg.TextColor or Color3.fromRGB(255, 255, 255), Alpha = 1 };
		local dist = cfg.Distance or {};
		Settings.Distance      = dist.Enabled == true;
		Settings.DistanceColor = { Color = dist.Color or Color3.fromRGB(255, 255, 255), Alpha = 1 };
		local wep = cfg.Weapon or {};
		Settings.Weapon      = wep.Enabled == true;
		Settings.WeaponColor = { Color = wep.Color or Color3.fromRGB(255, 255, 255), Alpha = 1 };
		local flags = cfg.Flags or {};
		Settings.Flags = flags.Enabled == true;
		local skel = cfg.Skeleton or {};
		Settings.Skeleton = skel.Enabled == true;
		local chams = cfg.Chams or {};
		Settings.Chams = chams.Enabled == true;
		local mc = chams.MeshChams or {};
		Settings.ChamsColor = { Color = mc.FillColor or Color3.fromRGB(59, 144, 204), Alpha = 1 - (mc.FillTransparency or 0.6) };
		Render();
	end;
	function Obj:ViewModel(M) ViewModel(M) end;
	function Obj:Refresh() if OriginalModel then ViewModel(OriginalModel) end end;
	return Obj;
end;
function Library:SetESP(ESPModule)
	self._ESPModule = ESPModule;
end;
function Library:GetESP()
	return self._ESPModule;
end;
-- XoneScriptK / desktop preview 1.0
-- Desktop-only satellite. Both ScreenGuis share the same safe-area origin.
-- XoneScriptK / original Preview shell 1.1
local function desktopPreview(Opts,Gui,Outer,TitleLbl,Core,Width,Height)
    local obj={Gui=Gui,Outer=Outer,Preview=Core,Container=Core.Container,Viewport=Core.Viewport,
        Settings=Core.Settings,Destroyed=false,_Visible=false,_Floating=false,_DesktopPreview=true}
    local connect,connections=nil,{}
    connect=function(signal,fn)
        local c=signal:Connect(fn); table.insert(connections,c); return c
    end
    local host,mainMove,mainDestroy,manual,dragging,initialPos
    local mainSize,mainAbsolute,mainAbsoluteSize
    local scale=Library:CreateInstance('UIScale',{Parent=Outer,Name='PreviewScale',Scale=1})
    obj.Header=TitleLbl
    TitleLbl.Name='Title';TitleLbl.Active=true
    local function remove(list,value)
        local i=list and table.find(list,value)
        if i then table.remove(list,i) end
    end
    local function visible()
        return obj._Visible and not obj.Destroyed and not Library.Unloaded and Gui.Parent~=nil
    end
    local function safeScale(vp,mult)
        return math.max(0.001,math.min(mult,math.max(1,vp.X-16)/Width,math.max(1,vp.Y-16)/Height))
    end
    local gap=2 -- physical pixels between the two edges, even on high-DPI displays
    local pad=3
    local function setScale(s)
        if scale.Scale~=s then scale.Scale=s end
        obj._Scale=s
    end
    local function place(x,y,vp)
        local w,h=Width*obj._Scale,Height*obj._Scale
        x=math.clamp(x,pad,math.max(pad,vp.X-pad-w))
        y=math.clamp(y,pad,math.max(pad,vp.Y-pad-h))
        x,y=math.round(x),math.round(y)
        local position=Outer.Position
        if position.X.Offset~=x or position.Y.Offset~=y then Outer.Position=UDim2.fromOffset(x,y) end
    end
    -- Give the preview its own rectangle. Automatic space constraints are
    -- temporary and never overwrite the user's saved main-window dimensions.
    function obj:_Reserve(vp,s,w,h,minW,minH)
        if not visible() or not host then return s,w,h end
        local uw,uh=math.max(1,vp.X-20),math.max(1,vp.Y-22)
        local ps=safeScale(vp,s)
        local horizontal=(uw-gap)/(minW+Width)
        local vertical=(uh-gap)/(minH+Height)
        -- Prefer side-by-side on monitors; stack on narrow, tall PC windows.
        local stack=vp.Y>vp.X and (uw-Width*ps-gap<490*s) and vertical>horizontal
        local limit=stack and vertical or horizontal
        if vp.X<16+gap or vp.Y<16+gap then limit=0.001 end
        if s>limit then
            local desired=stack and Height or Width
            local available=(stack and uh or uw)-gap-(stack and minH or minW)*s
            if available/desired>=0.76 then ps=math.min(ps,available/desired)
            else s=math.min(s,math.max(0.001,limit));ps=math.min(s,ps) end
        end
        self._Stack=stack
        setScale(ps)
        if stack then h=math.min(h,(uh-gap-Height*ps)/s)
        else w=math.min(w,(uw-gap-Width*ps)/s) end
        return s,w,h
    end
    local busy=false
    local savedPosition
    function obj:_Place(measured)
        if busy or not visible() then return end
        local vp=Library:_View(host and host.Gui or Gui)
        if not host or self._Floating then
            if not host or not self._Scale then setScale(safeScale(vp,Library._UIScaleValue or 1)) end
            local m=manual or Vector2.new(vp.X-Width*self._Scale-pad,pad)
            place(m.X,m.Y,vp);return
        end
        if not self._Scale or not host._Layout or host.Destroyed then return end
        local main=host.Outer;local p=main.Position;local spec=host._Layout
        local w,h=spec.W*spec.Scale,spec.H*spec.Scale
        local pw,ph=Width*self._Scale,Height*self._Scale
        local left=p.X.Scale*vp.X+p.X.Offset-w/2
        local top=p.Y.Scale*vp.Y+p.Y.Offset-h/2
        if measured and main.AbsoluteSize.X>1 and main.AbsoluteSize.Y>1 then
            local origin=host.Gui.AbsolutePosition
            local size=main.AbsoluteSize
            local pos=main.AbsolutePosition-origin
            local x,y=pos.X,pos.Y
            if self._Side=='left' then x-=pw+gap
            elseif self._Side=='above' then y-=ph+gap
            elseif self._Side=='below' then y+=size.Y+gap
            else x+=size.X+gap end
            place(x,y,vp);return
        end
        local vx,vy=left,top
        local x,y=left,top
        local function choose(start,length,total,foot,near,far)
            local before=start-pad-gap
            local after=total-start-length-pad-gap
            local canNear=before+0.5>=foot
            local canFar=after+0.5>=foot
            local useNear=canNear and not canFar
            if not canFar and not canNear then
                useNear=before>after+1 or (math.abs(before-after)<=1 and self._Side==near)
            end
            if useNear then
                self._Side=near
                start=math.max(start,pad+gap+foot)
                return start,start-gap-foot
            end
            self._Side=far
            start=math.min(start,total-pad-length-gap-foot)
            return start,start+length+gap
        end
        if self._Stack then
            y,vy=choose(top,h,vp.Y,ph,'above','below')
        else
            x,vx=choose(left,w,vp.X,pw,'left','right')
        end
        if math.abs(x-left)>0.51 or math.abs(y-top)>0.51 then
            busy=true
            main.Position=UDim2.new(p.X.Scale,math.round(p.X.Offset+x-left),p.Y.Scale,math.round(p.Y.Offset+y-top))
            busy=false
        end
        place(vx,vy,vp)
    end
    function obj:_ResizeRoom(left,top,vp)
        if not visible() then return vp.X,vp.Y end
        local x,y=vp.X,vp.Y
        if self._Side=='right' then x=math.min(x,vp.X-pad-gap-Width*self._Scale) end
        if self._Side=='below' then y=math.min(y,vp.Y-pad-gap-Height*self._Scale) end
        return x,y
    end
    function obj:_UserResize()
        if visible() then savedPosition=nil;manual=nil;self._Floating=false end
    end
    local function placeAgain()
        if host and not host.Destroyed and host.Gui.Parent and not Library.Unloaded then
            host._RefitScale() -- already places the attached preview, or queues it for this switch
        else
            obj:_Place()
        end
    end
    local function restoreMain()
        if savedPosition and host and not host.Destroyed and host.Outer.Parent then
            busy=true; host.Outer.Position=savedPosition; busy=false
        end
        savedPosition=nil
    end
    -- Preserve :SetFloating() for callers without adding any buttons to the original shell.
    -- A manual displacement lasts until the next main-window movement or resize.
    function obj:SetFloating(state)
        if self.Destroyed then return end
        self._Floating=(state==true)
        manual=self._Floating and Vector2.new(Outer.Position.X.Offset,Outer.Position.Y.Offset) or nil
        if not self._Floating then self:_Place() end
    end
    function obj:ResetDock()
        manual=nil;self._Floating=false;self._Side=nil;savedPosition=nil
        placeAgain()
    end
    local function release()
        if Library._Moving==Outer then Library._Moving=nil end
        dragging,initialPos=nil,nil
    end
    function obj:SetVisible(state)
        if self.Destroyed then return end
        state=state==true
        if state==self._Visible then return end
        self._Visible=state
        if state then
            self._Floating=false;manual=nil
            if host then savedPosition=host.Outer.Position end
            Gui.Enabled=true;Outer.Interactable=true
            placeAgain()
        else
            release();Outer.Interactable=false
            Core:_CancelPointer()
            restoreMain()
            if host and not host.Destroyed and host.Gui.Parent then host._RefitScale() end
        end
        Library:_Motion(Outer,state and 0.22 or 0.18,{GroupTransparency=state and 0 or 1},function()
            if not obj.Destroyed and not obj._Visible then Gui.Enabled=false end
        end)
    end
    function obj:_RefreshBinding()
        if self.Destroyed or not self._BoundWindow then return end
        local win=self._BoundWindow
        local ok=win.Visible==true and not win.Destroyed
        if ok and self._BoundTab then
            local active=win.ActiveTab
            ok=active~=nil and (self._ExactTab and active==self._ExactTab or not self._ExactTab and
               string.find(string.lower(active.Name),self._BoundTab,1,true)~=nil)
        end
        self:SetVisible(ok)
    end
    local function unbind()
        if mainMove then mainMove:Disconnect();mainMove=nil end
        if mainSize then mainSize:Disconnect();mainSize=nil end
        if mainAbsolute then mainAbsolute:Disconnect();mainAbsolute=nil end
        if mainAbsoluteSize then mainAbsoluteSize:Disconnect();mainAbsoluteSize=nil end
        if mainDestroy then mainDestroy:Disconnect();mainDestroy=nil end
        if host and host._PreviewDock==obj then host._PreviewDock=nil end
        if obj._BoundWindow then remove(obj._BoundWindow._Satellites,obj) end
        obj._BoundWindow=nil;host=nil
    end
    function obj:PositionNextTo(win)
        if self.Destroyed or not win or not win.Outer then return self end
        if host==win and not self._Floating then placeAgain();return self end
        if host~=win then
            local previous=self._BoundWindow
            unbind();host=win;host._PreviewDock=self
            local function follow(measured)
                if not visible() or busy or not host or host._Fitting or host.Destroyed or dragging then return end
                manual=nil;obj._Floating=false
                if Library._Moving==host.Outer or Library._Moving==host.ResizeGrip then savedPosition=nil end
                obj:_Place(measured)
            end
            mainMove=win.Outer:GetPropertyChangedSignal('Position'):Connect(function() follow(false) end)
            mainSize=win.Outer:GetPropertyChangedSignal('Size'):Connect(function() follow(false) end)
            mainAbsolute=win.Outer:GetPropertyChangedSignal('AbsolutePosition'):Connect(function() follow(true) end)
            mainAbsoluteSize=win.Outer:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() follow(true) end)
            mainDestroy=host.Gui.Destroying:Connect(function() obj:Destroy() end)
            if previous then self:SyncWithWindow(win) end
        end
        self:ResetDock();return self
    end
    function obj:SyncWithWindow(win)
        if self.Destroyed or not win then return self end
        if self._BoundWindow and self._BoundWindow~=win then remove(self._BoundWindow._Satellites,self) end
        self._BoundWindow=win
        win._Satellites=win._Satellites or {}
        if not table.find(win._Satellites,self) then table.insert(win._Satellites,self) end
        self:_RefreshBinding();return self
    end
    function obj:SyncWithTab(win,tab)
        self._ExactTab=type(tab)=='table' and tab or nil
        self._BoundTab=string.lower(tostring(self._ExactTab and self._ExactTab.Name or tab or ''))
        return self:SyncWithWindow(win)
    end
    function obj:Destroy()
        if self.Destroyed then return end
        self.Destroyed=true;self._Visible=false;release();restoreMain()
        local old=host;unbind()
        for _,c in ipairs(connections) do c:Disconnect() end
        table.clear(connections)
        Library:_FinishMotion(false,Gui);Core:_DisposePreview()
        remove(Library._SatelliteWindows,self);remove(Library._MobileRegistry,Gui)
        if Library._PreviewWindow==self then Library._PreviewWindow=nil end
        Gui:Destroy()
        if old and not old.Destroyed and old.Gui.Parent and not Library.Unloaded then old._RefitScale() end
    end
    for _,method in ipairs({'Get','Set','Update','SetText','ViewModel','Refresh','SyncFromESP'}) do
        obj[method]=function(self,...)
            if not self.Destroyed then return Core[method](Core,...) end
        end
    end
    local UT=Enum.UserInputType
    local function beginDrag(i)
        if not visible() or Library._Moving or Library.CantDragForced or Library.CanDrag==false or Library._ControlGesture then return end
        if i.UserInputType~=UT.MouseButton1 and i.UserInputType~=UT.Touch then return end
        -- The original outer frame is draggable, but the central area must still turn the model.
        local rect=Core.Container
        local pos,size=rect.AbsolutePosition,rect.AbsoluteSize
        if size.X>0 and size.Y>0 and i.Position.X>=pos.X and i.Position.X<pos.X+size.X
            and i.Position.Y>=pos.Y and i.Position.Y<pos.Y+size.Y then return end
        dragging=i;initialPos={point=i.Position,x=Outer.Position.X.Offset,y=Outer.Position.Y.Offset}
        Library._Moving=Outer
    end
    connect(Outer.InputBegan,beginDrag)
    connect(TitleLbl.InputBegan,beginDrag)
    connect(UserInputService.InputChanged,function(i)
        if not dragging then return end
        if dragging.UserInputType==UT.Touch then if dragging~=i then return end
        elseif i.UserInputType~=UT.MouseMovement then return end
        if not visible() or Library.CantDragForced or i.UserInputState==Enum.UserInputState.Cancel then release();return end
        local d=i.Position-initialPos.point
        if not obj._Floating and d.X*d.X+d.Y*d.Y<16 then return end
        obj._Floating=true
        manual=Vector2.new(initialPos.x+d.X,initialPos.y+d.Y)
        obj:_Place()
        manual=Vector2.new(Outer.Position.X.Offset,Outer.Position.Y.Offset)
    end)
    connect(UserInputService.InputEnded,function(i)
        if dragging and (i==dragging or (dragging.UserInputType==UT.MouseButton1 and i.UserInputType==UT.MouseButton1)) then release() end
    end)
    if UserInputService.WindowFocusReleased then connect(UserInputService.WindowFocusReleased,release) end
    connect(Gui:GetPropertyChangedSignal('AbsoluteSize'),function()
        release();manual=nil;obj._Floating=false;obj:_Place()
    end)
    Library._SatelliteWindows=Library._SatelliteWindows or {};table.insert(Library._SatelliteWindows,obj)
    Library._PreviewWindow=obj
    local win=Opts.Window or Library.CurrentlyOpen
    if win and Opts.BindTab and Opts.BindTab~=true then
        obj:SyncWithTab(win,Opts.BindTab)
    elseif Opts.Visible~=false then obj:SetVisible(true) end
    return obj
end

function Library:PreviewWindow(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Title  = tostring(Opts.Title or "Preview");
	local Width  = tonumber(Opts.Width) or 240;
	local Height = tonumber(Opts.Height) or 320;
	Width, Height = ClampWindowSize(Width, Height);
	local MobilePos = nil;
	if IsMobilePlatform then
		local Cam = workspace.CurrentCamera;
		local Vp  = (Cam and Cam.ViewportSize) or Vector2.new(800, 600);
		Width  = math.min(Width,  math.max(math.floor(Vp.X) - 24, 160));
		Height = math.min(Height, math.max(math.floor(Vp.Y) - 90, 160));
		MobilePos = UDim2.new(1, -(Width + 8), 0, 38);
	end;
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "PreviewGui";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = IsMobilePlatform;
        Enabled = IsMobilePlatform; DisplayOrder = IsMobilePlatform and 0 or 46;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	local Outer = self:CreateInstance(IsMobilePlatform and "Frame" or "CanvasGroup", {
		Name             = "Outer";
		Parent           = Gui;
		Position         = MobilePos or UDim2.fromOffset(0, 0);
		Size             = UDim2.fromOffset(Width, Height);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
    Library:AddGlowingV2(Outer,Library.Accent,0.4)
    local surface=Outer
    if not IsMobilePlatform then
        Outer.BackgroundTransparency=1
        surface=self:CreateInstance('Frame',{
            Name='WindowBackground',Parent=Outer,Size=UDim2.fromScale(1,1),BorderSizePixel=0,
            BackgroundColor3=Color3.fromHex('FFFFFF'),ZIndex=0,Active=false,
        })
    end
    self:CreateInstance('UIGradient',{Parent=surface,Rotation=90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("212121"));
			NewColorSequenceKeypoint(1, Color3.fromHex("1A1A1A"));
		});
	});
	self:CreateInstance("UIStroke", {
		Parent          = Outer;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local InnerOutline = self:CreateInstance("Frame", {
		Parent                 = Outer;
		Position               = UDim2.new(0, 1, 0, 1);
		Size                   = UDim2.new(1, -2, 1, -2);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIStroke", {
		Parent          = InnerOutline;
		Color           = Color3.fromHex("393939");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local TopLine = self:CreateInstance("Frame", {
		Parent           = Outer;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 10;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", {
		Parent = TopLine; Rotation = 0;
	}));
	local TitleLbl = self:CreateInstance("TextLabel", {
		Parent                 = Outer;
		Position               = UDim2.new(0, 6, 0, 9);
		Size                   = UDim2.new(0, 200, 0, 18);
		BackgroundTransparency = 1;
		Text                   = Title;
		TextColor3             = Color3.fromHex("FFFFFF");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then TitleLbl.FontFace = ProggyCleanFont end;
	if IsMobilePlatform then self:Draggable(Outer,TitleLbl) end
    local Core = self:_BuildPreview(Outer, {
        ClassicWindow=not IsMobilePlatform;
        Height=Height;
        Size=UDim2.new(1,-10,1,-39);
        Enabled=Opts.Enabled;
    });
	Core.Container.Position = UDim2.new(0, 5, 0, 34);
    if not IsMobilePlatform then
        Outer.Active=true; Outer.Interactable=false; Outer.GroupTransparency=1
        return desktopPreview(Opts,Gui,Outer,TitleLbl,Core,Width,Height)
    end
	local FadeOriginals = nil;
	local ActiveFade = nil;
	local function CaptureFade()
		local Map = {};
		local Types = {
			Frame = {"BackgroundTransparency"};
			TextLabel = {"BackgroundTransparency","TextTransparency"};
			TextButton = {"BackgroundTransparency","TextTransparency"};
			ImageLabel = {"BackgroundTransparency","ImageTransparency"};
			ViewportFrame = {"ImageTransparency"};
			UIStroke = {"Transparency"};
			UIShadow = {"Transparency"};
		};
		local function Cap(Inst)
			local Props = Types[Inst.ClassName];
			if not Props then return end;
			local PMap = {};
			for _, P in Props do
				local Ok, V = pcall(function() return Inst[P] end);
				if Ok then PMap[P] = V end;
			end;
			Map[Inst] = PMap;
		end;
		Cap(Outer);
		for _, D in Outer:GetDescendants() do Cap(D) end;
		return Map;
	end;
	local Obj = { Gui = Gui, Outer = Outer, Preview = Core, _Visible = true };
	function Obj:SetVisible(State)
		State = State and true or false;
		if self._Visible == State and Gui.Enabled == State and not ActiveFade then return end;
		self._Visible = State;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if Library._ReduceAnimations then
			Library:_SnapFadeGroup(FadeOriginals, State and "in" or "out");
			Gui.Enabled = State; return;
		end;
		if not State then
			FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
		elseif not FadeOriginals then
			FadeOriginals = CaptureFade();
		end;
		if State then
			Gui.Enabled = true;
			ActiveFade = Library:_FadeGroup(FadeOriginals, "in", 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
				ActiveFade = nil;
			end);
		else
			ActiveFade = Library:_FadeGroup(FadeOriginals, "out", 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, function()
				if not self._Visible then Gui.Enabled = false end;
				ActiveFade = nil;
			end);
		end;
	end;
	Library:_MakeSatelliteBindable(Obj);
	function Obj:PositionNextTo(Window)
		local WinOuter = Window.Outer;
		if not WinOuter then return end;
		local function UpdatePos()
			local WinPos  = WinOuter.AbsolutePosition;
			local WinSize = WinOuter.AbsoluteSize;
			Outer.AnchorPoint = Vector2.new(0, 0);
			Outer.Position = UDim2.fromOffset(WinPos.X + WinSize.X + 2, WinPos.Y + GuiInset);
		end;
		task.defer(UpdatePos);
		WinOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePos);
		WinOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePos);
	end;
	Library:_AutoBindSatellite(Obj, Opts, "Visual");
	function Obj:Get(...) return Core:Get(...) end;
	function Obj:Set(...) return Core:Set(...) end;
	function Obj:Update(...) return Core:Update(...) end;
	function Obj:SetText(...) return Core:SetText(...) end;
	function Obj:ViewModel(...) return Core:ViewModel(...) end;
	function Obj:Refresh(...) return Core:Refresh(...) end;
	function Obj:SyncFromESP(...) return Core:SyncFromESP(...) end;
	function Obj:Destroy() Gui:Destroy() end;
	Library._PreviewWindow = Obj;
	return Obj;
end;
function Library:LogWindow(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Title  = tostring(Opts.Title or "Output");
	local Width  = tonumber(Opts.Width) or 240;
	local Height = tonumber(Opts.Height) or 200;
	local LogColors = {
		[0] = Color3.fromHex("A0A0A0");
		[1] = Color3.fromHex("CDCDCD");
		[2] = Color3.fromHex("E3E3E3");
		[3] = Color3.fromHex("FFFFFF");
		[4] = Color3.fromHex("DCDCDC");
	};
	local LogLabels = {
		[0] = "OUTPUT";
		[1] = "INFO";
		[2] = "WARN";
		[3] = "ERROR";
		[4] = "SUCCESS";
	};
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "LogWindowGui";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	local SatPos = UDim2.fromOffset(0, 0);
	if IsMobilePlatform then SatPos = UDim2.new(1, -8, 0, 38) end;
	local Outer = self:CreateInstance("Frame", {
		Name             = "Outer";
		Parent           = Gui;
		AnchorPoint      = Vector2.new(1, 0);
		Position         = SatPos;
		Size             = UDim2.fromOffset(Width, Height);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	Library:AddGlowingV2(Outer,Library.Accent,0.4)
	self:CreateInstance("UIGradient", {
		Parent   = Outer;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("212121"));
			NewColorSequenceKeypoint(1, Color3.fromHex("1A1A1A"));
		});
	});
	self:CreateInstance("UIStroke", {
		Parent          = Outer;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local InnerOutline = self:CreateInstance("Frame", {
		Parent                 = Outer;
		Position               = UDim2.new(0, 1, 0, 1);
		Size                   = UDim2.new(1, -2, 1, -2);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIStroke", {
		Parent          = InnerOutline;
		Color           = Color3.fromHex("464646");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local TopLine = self:CreateInstance("Frame", {
		Parent           = Outer;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 10;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", {
		Parent = TopLine; Rotation = 0;
	}));
	local TitleLbl = self:CreateInstance("TextLabel", {
		Parent                 = Outer;
		Position               = UDim2.new(0, 6, 0, 9);
		Size                   = UDim2.new(0, 200, 0, 18);
		BackgroundTransparency = 1;
		Text                   = Title;
		TextColor3             = Color3.fromHex("FFFFFF");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then TitleLbl.FontFace = ProggyCleanFont end;
	local Content = self:CreateInstance("Frame", {
		Parent           = Outer;
		Position         = UDim2.new(0, 5, 0, 34);
		Size             = UDim2.new(1, -10, 1, -50);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent   = Content;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("101010"));
		});
	});
	local function ContentEdge(Anchor, Pos, Sz, Color)
		self:CreateInstance("Frame", {
			Parent           = Content;
			AnchorPoint      = Anchor;
			Position         = Pos;
			Size             = Sz;
			BackgroundColor3 = Color3.fromHex(Color);
			BorderSizePixel  = 0;
			ZIndex           = 10;
		});
	end;
	ContentEdge(Vector2.new(0,0), UDim2.new(0,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(0,0), UDim2.new(0,1,0,1),   UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,-1,0,1),  UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,0,1,0),   UDim2.new(1,0,0,1),   "000000");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,1,1,-1),  UDim2.new(1,-2,0,1),  "464646");
	local LogScroll = self:CreateInstance("ScrollingFrame", {
		Parent               = Content;
		Position             = UDim2.new(0, 2, 0, 2);
		Size                 = UDim2.new(1, -4, 1, -4);
		BackgroundTransparency = 1;
		BorderSizePixel      = 0;
		CanvasSize           = UDim2.new(0, 0, 0, 0);
		AutomaticCanvasSize  = Enum.AutomaticSize.Y;
		ScrollBarThickness   = 2;
		ScrollBarImageColor3 = Library.Accent;
		ScrollingDirection   = Enum.ScrollingDirection.Y;
		ClipsDescendants     = true;
	});
	Library:RegisterAccent(LogScroll, "ScrollBarImageColor3");
	Library:_AttachScrollbar(LogScroll);
	self:CreateInstance("UIListLayout", {
		Parent        = LogScroll;
		FillDirection = Enum.FillDirection.Vertical;
		SortOrder     = Enum.SortOrder.LayoutOrder;
		Padding       = UDim.new(0, 1);
	});
	self:CreateInstance("UIPadding", {
		Parent     = LogScroll;
		PaddingTop = UDim.new(0, 2);
		PaddingLeft = UDim.new(0, 2);
		PaddingRight = UDim.new(0, 2);
	});
	local ClearBtn = self:CreateInstance("Frame", {
		Parent           = Outer;
		AnchorPoint      = Vector2.new(0, 1);
		Position         = UDim2.new(0, 5, 1, -5);
		Size             = UDim2.new(1, -10, 0, IsMobilePlatform and 34 or 24);
		BackgroundColor3 = Color3.fromHex("000000");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("Frame", {
		Parent           = ClearBtn;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("464646");
		BorderSizePixel  = 0;
	});
	local ClearInside = self:CreateInstance("Frame", {
		Parent           = ClearBtn:FindFirstChildOfClass("Frame");
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent   = ClearInside;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("1B1B1B"));
			NewColorSequenceKeypoint(1, Color3.fromHex("121212"));
		});
	});
	local ClearBtnClick = self:CreateInstance("TextButton", {
		Parent                 = ClearInside;
		Size                   = UDim2.new(1, 0, 1, 0);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		AutoButtonColor        = false;
		Text                   = "Clear Output";
		TextColor3             = Color3.fromHex("A0A0A0");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Center;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then ClearBtnClick.FontFace = ProggyCleanFont end;
	self:Draggable(Outer);
	local LogOrder = 0;
	local function AddLog(Level, Message)
		LogOrder += 1;
		local Color = LogColors[Level] or LogColors[0];
		local Label = LogLabels[Level] or "OUTPUT";
		local TimeStr = os.date("%H:%M:%S");
		local Row = self:CreateInstance("Frame", {
			Name             = "Log_" .. LogOrder;
			Parent           = LogScroll;
			Size             = UDim2.new(1, 0, 0, 14);
			AutomaticSize    = Enum.AutomaticSize.Y;
			BackgroundTransparency = 1;
			BorderSizePixel  = 0;
			LayoutOrder      = LogOrder;
		});
		local Lbl = self:CreateInstance("TextLabel", {
			Parent                 = Row;
			Size                   = UDim2.new(1, 0, 0, 14);
			AutomaticSize          = Enum.AutomaticSize.Y;
			BackgroundTransparency = 1;
			RichText               = true;
			Text                   = string.format(
				'<font color="#939393">[%s]</font> <font color="%s">[%s]</font> <font color="%s">%s</font>',
				TimeStr,
				"#" .. Color:ToHex(),
				Label,
				"#" .. Color:ToHex(),
				tostring(Message)
			);
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Top;
			TextWrapped            = true;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		task.defer(function()
			LogScroll.CanvasPosition = Vector2.new(0, math.huge);
		end);
	end;
	ClearBtnClick.MouseButton1Click:Connect(function()
		for _, C in LogScroll:GetChildren() do
			if C:IsA("Frame") then C:Destroy() end;
		end;
		LogOrder = 0;
		local ClickIn = TweenInfo.new(0.1, Enum.EasingStyle.Quad);
		TweenService:Create(ClearBtnClick, ClickIn, { TextColor3 = Library.Accent }):Play();
		task.delay(0.18, function()
			TweenService:Create(ClearBtnClick, ClickIn, { TextColor3 = Color3.fromHex("A0A0A0") }):Play();
		end);
	end);
	getgenv().log = function(Level, Message)
		AddLog(tonumber(Level) or 0, tostring(Message));
	end;
	local FadeOriginals = nil;
	local ActiveFade = nil;
	local function CaptureFade()
		local Map = {};
		local Types = {
			Frame = {"BackgroundTransparency"};
			TextLabel = {"BackgroundTransparency","TextTransparency"};
			TextButton = {"BackgroundTransparency","TextTransparency"};
			ScrollingFrame = {"BackgroundTransparency"};
			UIStroke = {"Transparency"};
			UIShadow = {"Transparency"};
		};
		local function Cap(Inst)
			local Props = Types[Inst.ClassName];
			if not Props then return end;
			local PMap = {};
			for _, P in Props do
				local Ok, V = pcall(function() return Inst[P] end);
				if Ok then PMap[P] = V end;
			end;
			Map[Inst] = PMap;
		end;
		Cap(Outer);
		for _, D in Outer:GetDescendants() do Cap(D) end;
		return Map;
	end;
	local Obj = { Gui = Gui, Outer = Outer, _Visible = true };
	function Obj:SetVisible(State)
		State = State and true or false;
		if self._Visible == State and Gui.Enabled == State and not ActiveFade then return end;
		self._Visible = State;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if Library._ReduceAnimations then
			Library:_SnapFadeGroup(FadeOriginals, State and "in" or "out");
			Gui.Enabled = State; return;
		end;
		if not State then
			FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
		elseif not FadeOriginals then
			FadeOriginals = CaptureFade();
		end;
		if State then
			Gui.Enabled = true;
			ActiveFade = Library:_FadeGroup(FadeOriginals, "in", 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
				ActiveFade = nil;
			end);
		else
			ActiveFade = Library:_FadeGroup(FadeOriginals, "out", 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, function()
				if not self._Visible then Gui.Enabled = false end;
				ActiveFade = nil;
			end);
		end;
	end;
	Library:_MakeSatelliteBindable(Obj);
	function Obj:PositionBelow(OtherObj)
		local OtherOuter = OtherObj.Outer;
		if not OtherOuter then return end;
		local function UpdatePos()
			local P = OtherOuter.AbsolutePosition;
			local S = OtherOuter.AbsoluteSize;
			Outer.AnchorPoint = Vector2.new(1, 0);
			Outer.Position = UDim2.fromOffset(P.X + S.X, P.Y + S.Y + 2 + GuiInset);
		end;
		task.defer(UpdatePos);
		OtherOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePos);
		OtherOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePos);
	end;
	function Obj:Log(Level, Message) AddLog(Level, Message) end;
	function Obj:Destroy() Gui:Destroy() end;
	Library:_AutoBindSatellite(Obj, Opts, nil);
	Library._LogWindow = Obj;
	return Obj;
end;
Library.ConfigSkipFlags = { ConfigName = true, ThemeName = true, _Configs = true, _Themes = true };
function Library:SerializeConfig()
	local Save = {};
	for K, Entry in self.Options do
		if not self.ConfigSkipFlags[K] then
			local Ok, V = pcall(Entry.Save);
			if Ok and V ~= nil then Save[K] = V end;
		end;
	end;
	return Save;
end;
function Library:ApplyConfig(Data)
    if typeof(Data)~='table' then return end
    local restored={}
    for id,value in pairs(Data) do
        local entry=self.Options[id]
        if not self.ConfigSkipFlags[id] and entry and entry.Load and
            (entry.Type=='KeyPicker' or (type(value)=='table' and value._t=='Key')) then
            pcall(entry.Load,value);restored[id]=true
        end
    end
    for id,value in pairs(Data) do
        if not restored[id] and not self.ConfigSkipFlags[id] then
            local entry=self.Options[id]
            if entry then pcall(entry.Load,value)
            elseif typeof(value)=='table' and value._t=='Color3' then self.Flags[id]=Color3.fromHex(value.v)
            else self.Flags[id]=value end
        end
    end
end
function Library:SaveConfig(Name)
    local path=nativeConfigPath(self,Name)
    if not path then return false, 'Invalid config name' end
    if type(writefile)~='function' then return false,'writefile is unavailable' end
    ensureConfigTree(self.ConfigFolder or self.Directory)
    local ok,err=pcall(function() writefile(path,HttpService:JSONEncode(self:SerializeConfig())) end)
    if not ok then return false,tostring(err) end
    return true
end
function Library:LoadConfig(Name)
    local path=nativeConfigPath(self,Name)
    if not path then return false,'Invalid config name' end
    if type(isfile)~='function' or type(readfile)~='function' then return false,'File access is unavailable' end
    local ok,found=pcall(isfile,path)
    if not ok or not found then return false,'Config not found' end
    local loaded,data=pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not loaded or type(data)~='table' then return false,'Failed to decode config' end
    self:ApplyConfig(data)
    return true
end
Library.UnloadCallbacks = {};
function Library:OnUnload(Fn)
	if typeof(Fn) ~= "function" then return end;
	table.insert(self.UnloadCallbacks, Fn);
end;
function Library:Unload()
    if self.Unloaded then return end
    if getgenv().Library==self then getgenv().Library=nil end
    Keys.shutdown()
     self:_DismissPopup(); self:Log("Unload requested");
    self.Unloaded=true; self:_FinishMotion(false); table.clear(self.AccentGradients)
	for _, Fn in ipairs(self.UnloadCallbacks or {}) do
		task.spawn(Fn);
	end;
	for _, Conn in self.Connections do
		if Conn ~= nil then
			Conn:Disconnect();
		end;
	end;
	self.Connections = {};
	local Win = self.CurrentlyOpen;
	if typeof(Win) == "table" and typeof(Win.Gui) == "Instance" and Win.Gui.Parent then
		Win.Gui:Destroy();
	end;
	self.CurrentlyOpen = nil;
	for I = #(self._SatelliteWindows or {}), 1, -1 do
		local Satellite = self._SatelliteWindows[I];
		if Satellite and Satellite.Destroy then pcall(function() Satellite:Destroy() end) end;
	end;
	self._SatelliteWindows = {};
	self._KeybindList = nil;
	self.KeybindMenu = nil;
	self.KeybindFrame = nil;
	self.KeybindContainer = nil;
	for _, G in ipairs(self._MobileRegistry or {}) do
		pcall(function() if G and G.Parent then G:Destroy() end end);
	end;
	self._MobileRegistry = {};
	if self.MobileMenuButton and self.MobileMenuButton.Gui then
		pcall(function() self.MobileMenuButton.Gui:Destroy() end);
		self.MobileMenuButton = nil;
	end;
	for _, L in ipairs(self._ActiveLoaders or {}) do
		pcall(function() L:Destroy() end);
	end;
	self._ActiveLoaders = {};
	self.Flags = {};
	self.Toggles = {};
	self.Options = {};
	self:Log("Unload complete");
end;
function Library:VisorChecker(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Title  = tostring(Opts.Title or "Visor Checker");
	local Width  = tonumber(Opts.Width) or 170;
	local Height = tonumber(Opts.Height) or 58;
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "VisorCheckerGui";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
local SatAnchor, SatPos = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0);
if IsMobilePlatform then SatAnchor, SatPos = Vector2.new(1, 0), UDim2.new(1, -8, 0, 38) end;
local Outer = self:CreateInstance("Frame", {
	Name             = "Outer";
	Parent           = Gui;
	AnchorPoint      = SatAnchor;
	Position         = SatPos;
	Size             = UDim2.fromOffset(Width, Height);
	BackgroundColor3 = Color3.fromHex("FFFFFF");
	BorderSizePixel  = 0;
});
	Library:AddGlowingV2(Outer, Library.Accent, 0.4);
	self:CreateInstance("UIGradient", {
		Parent   = Outer;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("212121"));
			NewColorSequenceKeypoint(1, Color3.fromHex("1A1A1A"));
		});
	});
	self:CreateInstance("UIStroke", {
		Parent          = Outer;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local InnerOutline = self:CreateInstance("Frame", {
		Name                   = "InnerOutline";
		Parent                 = Outer;
		Position               = UDim2.new(0, 1, 0, 1);
		Size                   = UDim2.new(1, -2, 1, -2);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIStroke", {
		Parent          = InnerOutline;
		Color           = Color3.fromHex("464646");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local TopLine = self:CreateInstance("Frame", {
		Name             = "TopLine";
		Parent           = Outer;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 10;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", {
		Parent = TopLine; Rotation = 0;
	}));
	local TitleLbl = self:CreateInstance("TextLabel", {
		Name                   = "Title";
		Parent                 = Outer;
		Position               = UDim2.new(0, 6, 0, 6);
		Size                   = UDim2.new(1, -12, 0, 12);
		BackgroundTransparency = 1;
		Text                   = Title;
		TextColor3             = Color3.fromHex("B5B5B5");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then TitleLbl.FontFace = ProggyCleanFont end;
	local Content = self:CreateInstance("Frame", {
		Name             = "Content";
		Parent           = Outer;
		Position         = UDim2.new(0, 5, 0, 21);
		Size             = UDim2.new(1, -10, 1, -26);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent   = Content;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("101010"));
		});
	});
	local function ContentEdge(Anchor, Pos, Sz, Color)
		self:CreateInstance("Frame", {
			Parent           = Content;
			AnchorPoint      = Anchor;
			Position         = Pos;
			Size             = Sz;
			BackgroundColor3 = Color3.fromHex(Color);
			BorderSizePixel  = 0;
			ZIndex           = 10;
		});
	end;
	ContentEdge(Vector2.new(0,0), UDim2.new(0,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(0,0), UDim2.new(0,1,0,1),   UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,-1,0,1),  UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,0,1,0),   UDim2.new(1,0,0,1),   "000000");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,1,1,-1),  UDim2.new(1,-2,0,1),  "464646");
	local StatusRow = self:CreateInstance("Frame", {
		Name                   = "StatusRow";
		Parent                 = Content;
		Position               = UDim2.new(0, 8, 0, 0);
		Size                   = UDim2.new(1, -12, 1, 0);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	local LabelPart = self:CreateInstance("TextLabel", {
		Name                   = "LabelPart";
		Parent                 = StatusRow;
		AnchorPoint            = Vector2.new(0, 0.5);
		Position               = UDim2.new(0, 0, 0.5, 0);
		Size                   = UDim2.new(0, 34, 1, 0);
		BackgroundTransparency = 1;
		Text                   = "Visor:";
		TextColor3             = Color3.fromHex("CCCCCC");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then LabelPart.FontFace = ProggyCleanFont end;
	local StatusPart = self:CreateInstance("TextLabel", {
		Name                   = "StatusPart";
		Parent                 = StatusRow;
		AnchorPoint            = Vector2.new(0, 0.5);
		Position               = UDim2.new(0, 34, 0.5, 0);
		Size                   = UDim2.new(1, -34, 1, 0);
		BackgroundTransparency = 1;
		Text                   = "Down";
		TextColor3             = Color3.fromRGB(164, 164, 164);
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then StatusPart.FontFace = ProggyCleanFont end;
	self:Draggable(Outer);
	local UpColor   = Color3.fromRGB(255, 255, 255);
	local DownColor = Color3.fromRGB(164, 164, 164);
	local CurrentState = nil;
	local FlashInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
	local function UpdateStatus()
		local Raw = tostring(getgenv().visorstatus or "Down");
		local Lower = string.lower(Raw);
		local IsUp = Lower == "up";
		local State = IsUp and "Up" or "Down";
		if State == CurrentState then return end;
		CurrentState = State;
		local Target = IsUp and UpColor or DownColor;
		StatusPart.Text = State;
		Library:Tween(StatusPart, FlashInfo, { TextColor3 = Target }):Play();
	end;
	UpdateStatus();
	self:Connection(RunService.Heartbeat, function()
		UpdateStatus();
	end);
	local FadeOriginals = nil;
	local ActiveFade = nil;
	local function CaptureFade()
		local Map = {};
		local Types = {
			Frame     = { "BackgroundTransparency" };
			TextLabel = { "BackgroundTransparency", "TextTransparency" };
			UIStroke  = { "Transparency" };
			UIShadow  = { "Transparency" };
		};
		local function Cap(Inst)
			local Props = Types[Inst.ClassName];
			if not Props then return end;
			local PMap = {};
			for _, P in Props do
				local Ok, V = pcall(function() return Inst[P] end);
				if Ok then PMap[P] = V end;
			end;
			Map[Inst] = PMap;
		end;
		Cap(Outer);
		for _, D in Outer:GetDescendants() do Cap(D) end;
		return Map;
	end;
	local Obj = { Gui = Gui, Outer = Outer, Label = StatusPart, _Visible = true };
	function Obj:SetVisible(State)
		State = State and true or false;
		if self._Visible == State and Gui.Enabled == State and not ActiveFade then return end;
		self._Visible = State;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if Library._ReduceAnimations then
			Library:_SnapFadeGroup(FadeOriginals, State and "in" or "out");
			Gui.Enabled = State; return;
		end;
		if not State then
			FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
		elseif not FadeOriginals then
			FadeOriginals = CaptureFade();
		end;
		if State then
			Gui.Enabled = true;
			ActiveFade = Library:_FadeGroup(FadeOriginals, "in", 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
				ActiveFade = nil;
			end);
		else
			ActiveFade = Library:_FadeGroup(FadeOriginals, "out", 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, function()
				if not self._Visible then Gui.Enabled = false end;
				ActiveFade = nil;
			end);
		end;
	end;
	function Obj:Toggle()
		self:SetVisible(not self._Visible);
	end;
	function Obj:SyncWithWindow(Window)
		local OrigSetVisible = Window.SetVisible;
		Window.SetVisible = function(Win, State)
			OrigSetVisible(Win, State);
			self:SetVisible(State);
		end;
		local OrigToggle = Window.Toggle;
		Window.Toggle = function(Win)
			OrigToggle(Win);
			self:SetVisible(Win.Visible);
		end;
	end;
	function Obj:PositionNextTo(Window)
		local WinOuter = Window.Outer;
		if not WinOuter then return end;
		local function UpdatePos()
			local WinPos  = WinOuter.AbsolutePosition;
			local WinSize = WinOuter.AbsoluteSize;
			Outer.AnchorPoint = Vector2.new(0, 0);
			Outer.Position = UDim2.fromOffset(WinPos.X + WinSize.X + 2, WinPos.Y + GuiInset);
		end;
		task.defer(UpdatePos);
		WinOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePos);
		WinOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePos);
	end;
	function Obj:PositionBelow(OtherObj)
		local OtherOuter = OtherObj.Outer;
		if not OtherOuter then return end;
		local function UpdatePos()
			local P = OtherOuter.AbsolutePosition;
			local S = OtherOuter.AbsoluteSize;
			Outer.AnchorPoint = Vector2.new(0, 0);
			Outer.Position = UDim2.fromOffset(P.X, P.Y + S.Y + 2 + GuiInset);
		end;
		task.defer(UpdatePos);
		OtherOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdatePos);
		OtherOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdatePos);
	end;
	function Obj:Destroy()
		Gui:Destroy();
	end;
	Library._VisorChecker = Obj;
	return Obj;
end;
function Library:TargetUI(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Width  = tonumber(Opts.Width)  or 280;
	local Height = tonumber(Opts.Height) or 84;
	local Players = game:GetService("Players");
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "TargetUIGui";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	local SatAnchor, SatPos = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12);
	if IsMobilePlatform then SatAnchor, SatPos = Vector2.new(1, 0), UDim2.new(1, -8, 0, 38) end;
	local Outer = self:CreateInstance("Frame", {
		Name             = "Outer";
		Parent           = Gui;
		AnchorPoint      = SatAnchor;
		Position         = SatPos;
		Size             = UDim2.fromOffset(Width, Height);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		Visible          = false;
	});
	Library:AddGlowingV2(Outer, Library.Accent, 0.4);
	self:CreateInstance("UIGradient", {
		Parent   = Outer;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("212121"));
			NewColorSequenceKeypoint(1, Color3.fromHex("1A1A1A"));
		});
	});
	self:CreateInstance("UIStroke", {
		Parent          = Outer;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local InnerOutline = self:CreateInstance("Frame", {
		Name                   = "InnerOutline";
		Parent                 = Outer;
		Position               = UDim2.new(0, 1, 0, 1);
		Size                   = UDim2.new(1, -2, 1, -2);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIStroke", {
		Parent          = InnerOutline;
		Color           = Color3.fromHex("464646");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local TopLine = self:CreateInstance("Frame", {
		Name             = "TopLine";
		Parent           = Outer;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 10;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", {
		Parent = TopLine; Rotation = 0;
	}));
	local Content = self:CreateInstance("Frame", {
		Name             = "Content";
		Parent           = Outer;
		Position         = UDim2.new(0, 5, 0, 5);
		Size             = UDim2.new(1, -10, 1, -10);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent   = Content;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("101010"));
		});
	});
	local function ContentEdge(Anchor, Pos, Sz, Color)
		self:CreateInstance("Frame", {
			Parent           = Content;
			AnchorPoint      = Anchor;
			Position         = Pos;
			Size             = Sz;
			BackgroundColor3 = Color3.fromHex(Color);
			BorderSizePixel  = 0;
			ZIndex           = 10;
		});
	end;
	ContentEdge(Vector2.new(0,0), UDim2.new(0,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(0,0), UDim2.new(0,1,0,1),   UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,-1,0,1),  UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,0,1,0),   UDim2.new(1,0,0,1),   "000000");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,1,1,-1),  UDim2.new(1,-2,0,1),  "464646");
	local AvatarSize = Height - 18;
	local AvatarBox = self:CreateInstance("Frame", {
		Name             = "AvatarBox";
		Parent           = Content;
		AnchorPoint      = Vector2.new(0, 0.5);
		Position         = UDim2.new(0, 5, 0.5, 0);
		Size             = UDim2.fromOffset(AvatarSize, AvatarSize);
		BackgroundColor3 = Color3.fromHex("000000");
		BorderSizePixel  = 0;
	});
	local AvatarGray = self:CreateInstance("Frame", {
		Parent           = AvatarBox;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("464646");
		BorderSizePixel  = 0;
	});
	local AvatarInside = self:CreateInstance("Frame", {
		Parent           = AvatarGray;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("101010");
		BorderSizePixel  = 0;
		ClipsDescendants = true;
	});
	local AvatarImage = self:CreateInstance("ImageLabel", {
		Name                   = "Avatar";
		Parent                 = AvatarInside;
		Size                   = UDim2.new(1, 0, 1, 0);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		Image                  = "";
		ScaleType              = Enum.ScaleType.Crop;
		ZIndex                 = 2;
	});
	local InfoBlock = self:CreateInstance("Frame", {
		Name                   = "InfoBlock";
		Parent                 = Content;
		AnchorPoint            = Vector2.new(0, 0.5);
		Position               = UDim2.new(0, AvatarSize + 14, 0.5, 0);
		Size                   = UDim2.new(1, -(AvatarSize + 20), 1, -6);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
local NameContainer = self:CreateInstance("Frame", {
		Name                   = "NameContainer";
		Parent                 = InfoBlock;
		Position               = UDim2.new(0, 0, 0, 0);
		Size                   = UDim2.new(0.6, 0, 0, 14);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		ClipsDescendants       = false;
	});
	local NameLbl = self:CreateInstance("TextLabel", {
		Name                   = "NameLbl";
		Parent                 = NameContainer;
		Position               = UDim2.new(0, 0, 0, 0);
		Size                   = UDim2.new(0, 0, 1, 0);
		AutomaticSize          = Enum.AutomaticSize.X;
		BackgroundTransparency = 1;
		Text                   = "Player";
		TextColor3             = Color3.fromHex("FFFFFF");
		TextSize               = 13;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then NameLbl.FontFace = ProggyCleanFont end;
	local ModBadge = self:CreateInstance("TextLabel", {
		Name                   = "ModBadge";
		Parent                 = NameContainer;
		AnchorPoint            = Vector2.new(0, 0.5);
		Position               = UDim2.new(0, 0, 0.5, 0);
		Size                   = UDim2.new(0, 0, 0, 12);
		AutomaticSize          = Enum.AutomaticSize.X;
		BackgroundTransparency = 1;
		Text                   = "[MOD]";
		TextColor3             = Library.Accent;
		TextSize               = 11;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
		Visible                = false;
	});
	if ProggyCleanFont then ModBadge.FontFace = ProggyCleanFont end;
	Library:OnAccent(function(NewAccent)
		ModBadge.TextColor3 = NewAccent;
	end);
	local VisibleLbl = self:CreateInstance("TextLabel", {
		Name                   = "VisibleLbl";
		Parent                 = InfoBlock;
		AnchorPoint            = Vector2.new(1, 0);
		Position               = UDim2.new(1, 0, 0, 0);
		Size                   = UDim2.new(0.35, 0, 0, 14);
		BackgroundTransparency = 1;
		Text                   = "Not Visible";
		TextColor3             = Color3.fromHex("B5B5B5");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Right;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then VisibleLbl.FontFace = ProggyCleanFont end;
	local KdrLbl = self:CreateInstance("TextLabel", {
		Name                   = "KdrLbl";
		Parent                 = InfoBlock;
		Position               = UDim2.new(0, 0, 0, 16);
		Size                   = UDim2.new(1, 0, 0, 13);
		BackgroundTransparency = 1;
		Text                   = "KDR: ";
		TextColor3             = Color3.fromHex("B5B5B5");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then KdrLbl.FontFace = ProggyCleanFont end;
	local PlayTimeLbl = self:CreateInstance("TextLabel", {
		Name                   = "PlayTimeLbl";
		Parent                 = InfoBlock;
		Position               = UDim2.new(0, 0, 0, 30);
		Size                   = UDim2.new(1, 0, 0, 13);
		BackgroundTransparency = 1;
		Text                   = "Play Time: ";
		TextColor3             = Color3.fromHex("B5B5B5");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then PlayTimeLbl.FontFace = ProggyCleanFont end;
	local HealthText = self:CreateInstance("TextLabel", {
		Name                   = "HealthText";
		Parent                 = InfoBlock;
		Position               = UDim2.new(0, 0, 0, 44);
		Size                   = UDim2.new(1, 0, 0, 13);
		BackgroundTransparency = 1;
		Text                   = "100 / 100";
		TextColor3             = Color3.fromHex("CCCCCC");
		TextSize               = 12;
		TextXAlignment         = Enum.TextXAlignment.Left;
		TextYAlignment         = Enum.TextYAlignment.Center;
	});
	if ProggyCleanFont then HealthText.FontFace = ProggyCleanFont end;
	local HealthTrack = self:CreateInstance("Frame", {
		Name             = "HealthTrack";
		Parent           = InfoBlock;
		AnchorPoint      = Vector2.new(0, 1);
		Position         = UDim2.new(0, 0, 1, 0);
		Size             = UDim2.new(1, 0, 0, 10);
		BackgroundColor3 = Color3.fromHex("000000");
		BorderSizePixel  = 0;
	});
	local HealthGray = self:CreateInstance("Frame", {
		Parent           = HealthTrack;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("464646");
		BorderSizePixel  = 0;
	});
	local HealthInside = self:CreateInstance("Frame", {
		Parent           = HealthGray;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromHex("111111");
		BorderSizePixel  = 0;
	});
	local HealthFill = self:CreateInstance("Frame", {
		Name             = "HealthFill";
		Parent           = HealthInside;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 1, -2);
		BackgroundColor3 = Color3.fromRGB(255, 255, 255);
		BorderSizePixel  = 0;
	});
	local VisibleColor = Color3.fromRGB(255, 255, 255);
	local HiddenColor  = Color3.fromRGB(164, 164, 164);
	local CurrentUserId = nil;
	local LastHealthPct = 1;
	local HealthCounterToken = 0;
	if not Library._AvatarThumbCache then
		Library._AvatarThumbCache = {};
	end;
	local ThumbCache = Library._AvatarThumbCache;
local function PrefetchThumbnail(UserId)
    if not UserId or UserId == 0 then return end;
    if ThumbCache[UserId] ~= nil then return end;
    ThumbCache[UserId] = false;
    task.spawn(function()
        local Ok, Content = pcall(function()
            return Players:GetUserThumbnailAsync(
                UserId,
                Enum.ThumbnailType.HeadShot,
                Enum.ThumbnailSize.Size180x180
            );
        end);
        if Ok and Content and Content ~= "" then
            ThumbCache[UserId] = Content;
        else
            ThumbCache[UserId] = nil;
        end;
    end);
end;
	if not Library._AvatarPrefetchStarted then
		Library._AvatarPrefetchStarted = true;
		for _, Plr in Players:GetPlayers() do
			PrefetchThumbnail(Plr.UserId);
		end;
		Library:Connection(Players.PlayerAdded, function(Plr)
			PrefetchThumbnail(Plr.UserId);
		end);
	end;
local function SetAvatar(UserId)
    if not UserId or UserId == 0 then
        CurrentUserId = nil;
        AvatarImage.Image = "";
        return;
    end;
    if UserId == CurrentUserId then return; end;
    CurrentUserId = UserId;
    local Cached = ThumbCache[UserId];
    if typeof(Cached) == "string" then
        AvatarImage.Image = Cached;
        return;
    end;
    if Cached == nil then
        PrefetchThumbnail(UserId);
    end;
    AvatarImage.Image = "";
    task.spawn(function()
        local Waited = 0;
        while CurrentUserId == UserId and Waited < 8 do
            local Value = ThumbCache[UserId];
            if typeof(Value) == "string" then
                if CurrentUserId == UserId then
                    AvatarImage.Image = Value;
                end;
                return;
            elseif Value == nil and Waited > 1 then
                PrefetchThumbnail(UserId);
            end;
            task.wait(0.1);
            Waited += 0.1;
        end;
    end);
end;
local function SetName(Name)
		NameLbl.Text = tostring(Name or "Player");
		if ModBadge.Visible then
			ModBadge.Position = UDim2.new(0, NameLbl.AbsoluteSize.X + 6, 0.5, 0);
		end;
	end;
	local function SetHealth(Current, Max)
		Current = tonumber(Current) or 0;
		Max = tonumber(Max) or 100;
		if Max <= 0 then Max = 1; end;
		local Pct = math.clamp(Current / Max, 0, 1);
		local Color = Library.Accent;
		local BarInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
		Library:Tween(HealthFill, BarInfo, {
			Size = UDim2.new(Pct, -2, 1, -2);
			BackgroundColor3 = Color;
		}):Play();
		HealthCounterToken = HealthCounterToken + 1;
		local Mine = HealthCounterToken;
		local StartCurrent = tonumber(string.match(HealthText.Text, "^(%-?%d+%.?%d*)")) or Current;
		local StartMax = tonumber(string.match(HealthText.Text, "/%s*(%-?%d+%.?%d*)")) or Max;
		local Duration = 0.25;
		local StartTime = os.clock();
		task.spawn(function()
			while true do
				if HealthCounterToken ~= Mine then return; end;
				local Elapsed = os.clock() - StartTime;
				local Alpha = math.clamp(Elapsed / Duration, 0, 1);
				local Eased = 1 - (1 - Alpha) ^ 3;
				local DisplayCurrent = StartCurrent + (Current - StartCurrent) * Eased;
				local DisplayMax = StartMax + (Max - StartMax) * Eased;
				HealthText.Text = string.format("%d / %d", math.floor(DisplayCurrent + 0.5), math.floor(DisplayMax + 0.5));
				if Alpha >= 1 then break; end;
				task.wait();
			end;
			if HealthCounterToken == Mine then
				HealthText.Text = string.format("%d / %d", math.floor(Current + 0.5), math.floor(Max + 0.5));
			end;
		end);
		LastHealthPct = Pct;
	end;
	local function SetKDR(Text)
		KdrLbl.Text = "KDR: " .. tostring(Text or "");
	end;
	local function SetPlayTime(Text)
		PlayTimeLbl.Text = "Play Time: " .. tostring(Text or "");
	end;
	local function SetVisible(IsVisible)
		local Target = IsVisible and VisibleColor or HiddenColor;
		VisibleLbl.Text = IsVisible and "Visible" or "Not Visible";
		Library:Tween(VisibleLbl, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			TextColor3 = Target;
		}):Play();
	end;
local function SetMod(IsMod)
		if IsMod then
			ModBadge.Position = UDim2.new(0, NameLbl.AbsoluteSize.X + 6, 0.5, 0);
			ModBadge.Visible = true;
		else
			ModBadge.Visible = false;
		end
	end;
	self:Draggable(Outer);
	Library:OnAccent(function(NewAccent)
		Library:Tween(HealthFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = NewAccent;
		}):Play();
		ModBadge.TextColor3 = NewAccent;
	end);
	local Obj = { Gui = Gui, Outer = Outer, Content = Content };
	function Obj:SetTarget(Data)
		Data = typeof(Data) == "table" and Data or {};
		if Data.UserId then SetAvatar(Data.UserId); end;
		if Data.Name then SetName(Data.Name); end;
		if Data.Health ~= nil or Data.MaxHealth ~= nil then
			SetHealth(Data.Health, Data.MaxHealth);
		end;
		if Data.KDR ~= nil then SetKDR(Data.KDR); end;
		if Data.PlayTime ~= nil then SetPlayTime(Data.PlayTime); end;
		if Data.Visible ~= nil then SetVisible(Data.Visible); end;
		if Data.ismod ~= nil then SetMod(Data.ismod); end;
	end;
	function Obj:Show()
		Outer.Visible = true;
	end;
	function Obj:Hide()
		Outer.Visible = false;
		CurrentUserId = nil;
	end;
	function Obj:Clear()
		self:Hide();
		AvatarImage.Image = "";
		NameLbl.Text = "Player";
		KdrLbl.Text = "KDR: ";
		PlayTimeLbl.Text = "Play Time: ";
		HealthCounterToken = HealthCounterToken + 1;
		HealthFill.Size = UDim2.new(1, -2, 1, -2);
		HealthFill.BackgroundColor3 = Library.Accent;
		HealthText.Text = "100 / 100";
		SetVisible(false);
		SetMod(false);
	end;
	function Obj:Destroy()
		Gui:Destroy();
	end;
	Library._TargetUI = Obj;
	return Obj;
end;
function Library:InvViewer(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	local Width     = tonumber(Opts.Width)     or 210;
	local MinHeight = tonumber(Opts.MinHeight) or 310;
	local MaxItems  = tonumber(Opts.MaxItems)  or 35;
	local Gui = self:CreateInstance("ScreenGui", {
		Name           = "InvViewerGui";
		Parent         = (gethui and gethui()) or CoreGui;
		IgnoreGuiInset = true;
		ResetOnSpawn   = false;
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
	});
	local SatPos = UDim2.new(1, -14, 0, 14);
	if IsMobilePlatform then SatPos = UDim2.new(1, -8, 0, 38) end;
	local Outer = self:CreateInstance("Frame", {
		Name             = "Outer";
		Parent           = Gui;
		AnchorPoint      = Vector2.new(1, 0);
		Position         = SatPos;
		Size             = UDim2.fromOffset(Width, MinHeight);
		AutomaticSize    = Enum.AutomaticSize.Y;
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		Visible          = false;
	});
	Library:AddGlowingV2(Outer, Library.Accent, 0.45);
	self:CreateInstance("UIGradient", {
		Parent   = Outer;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("212121"));
			NewColorSequenceKeypoint(1, Color3.fromHex("1A1A1A"));
		});
	});
	self:CreateInstance("UIStroke", {
		Parent          = Outer;
		Color           = Color3.fromHex("000000");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local InnerOutline = self:CreateInstance("Frame", {
		Name                   = "InnerOutline";
		Parent                 = Outer;
		Position               = UDim2.new(0, 1, 0, 1);
		Size                   = UDim2.new(1, -2, 1, -2);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	self:CreateInstance("UIStroke", {
		Parent          = InnerOutline;
		Color           = Color3.fromHex("464646");
		Thickness       = 1;
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
		LineJoinMode    = Enum.LineJoinMode.Miter;
	});
	local TopLine = self:CreateInstance("Frame", {
		Name             = "TopLine";
		Parent           = Outer;
		Position         = UDim2.new(0, 1, 0, 1);
		Size             = UDim2.new(1, -2, 0, 1);
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
		ZIndex           = 10;
	});
	Library:RegisterAccentGradient(self:CreateInstance("UIGradient", {
		Parent = TopLine; Rotation = 0;
	}));
	local TitleHolder = self:CreateInstance("Frame", {
		Name                   = "TitleHolder";
		Parent                 = Outer;
		Position               = UDim2.new(0, 6, 0, 8);
		Size                   = UDim2.new(1, -12, 0, 20);
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	local TitleLbl = self:CreateInstance("TextLabel", {
		Name                   = "Title";
		Parent                 = TitleHolder;
		Size                   = UDim2.new(1, 0, 1, 0);
		BackgroundTransparency = 1;
		Text                   = "Player's Inventory";
		TextColor3             = Color3.fromHex("FFFFFF");
		TextSize               = 13;
		TextXAlignment         = Enum.TextXAlignment.Center;
		TextYAlignment         = Enum.TextYAlignment.Center;
		TextTruncate           = Enum.TextTruncate.AtEnd;
	});
	if ProggyCleanFont then TitleLbl.FontFace = ProggyCleanFont end;
	local TitleUnderline = self:CreateInstance("Frame", {
		Name                   = "Underline";
		Parent                 = Outer;
		AnchorPoint            = Vector2.new(0.5, 0);
		Position               = UDim2.new(0.5, 0, 0, 29);
		Size                   = UDim2.new(0, 0, 0, 1);
		BackgroundColor3       = Color3.fromHex("FFFFFF");
		BorderSizePixel        = 0;
		BackgroundTransparency = 0.3;
	});
	local UnderlineGradient = self:CreateInstance("UIGradient", {
		Parent   = TitleUnderline;
		Rotation = 0;
		Transparency = NewNumberSequence({
			NewNumberSequenceKeypoint(0, 1);
			NewNumberSequenceKeypoint(0.5, 0);
			NewNumberSequenceKeypoint(1, 1);
		});
	});
	Library:RegisterAccentGradient(UnderlineGradient);
	local BodyHolder = self:CreateInstance("Frame", {
		Name                   = "BodyHolder";
		Parent                 = Outer;
		Position               = UDim2.new(0, 5, 0, 36);
		Size                   = UDim2.new(1, -10, 0, math.max(MinHeight - 41, 0));
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
	});
	local Content = self:CreateInstance("Frame", {
		Name             = "Content";
		Parent           = BodyHolder;
		Position         = UDim2.new(0, 0, 0, 0);
		Size             = UDim2.new(1, 0, 0, math.max(MinHeight - 41, 0));
		AutomaticSize    = Enum.AutomaticSize.Y;
		BackgroundColor3 = Color3.fromHex("FFFFFF");
		BorderSizePixel  = 0;
	});
	self:CreateInstance("UIGradient", {
		Parent   = Content;
		Rotation = 90;
		Color    = NewColorSequence({
			NewColorSequenceKeypoint(0, Color3.fromHex("161616"));
			NewColorSequenceKeypoint(1, Color3.fromHex("101010"));
		});
	});
	self:CreateInstance("UISizeConstraint", {
		Parent       = Content;
		MinSize      = Vector2.new(0, math.max(MinHeight - 41, 0));
	});
	self:CreateInstance("UIPadding", {
		Parent        = Outer;
		PaddingBottom = UDim.new(0, 5);
	});
	local function ContentEdge(Anchor, Pos, Sz, Color)
		self:CreateInstance("Frame", {
			Parent           = Content;
			AnchorPoint      = Anchor;
			Position         = Pos;
			Size             = Sz;
			BackgroundColor3 = Color3.fromHex(Color);
			BorderSizePixel  = 0;
			ZIndex           = 10;
		});
	end;
	ContentEdge(Vector2.new(0,0), UDim2.new(0,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(0,0), UDim2.new(0,1,0,1),   UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,0,0,0),   UDim2.new(0,1,1,0),   "000000");
	ContentEdge(Vector2.new(1,0), UDim2.new(1,-1,0,1),  UDim2.new(0,1,1,-2),  "464646");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,0,1,0),   UDim2.new(1,0,0,1),   "000000");
	ContentEdge(Vector2.new(0,1), UDim2.new(0,1,1,-1),  UDim2.new(1,-2,0,1),  "464646");
	local Scroller = self:CreateInstance("ScrollingFrame", {
		Name                   = "Scroller";
		Parent                 = Content;
		Position               = UDim2.new(0, 2, 0, 2);
		Size                   = UDim2.new(1, -4, 0, math.max(MinHeight - 45, 0));
		AutomaticSize          = Enum.AutomaticSize.Y;
		BackgroundTransparency = 1;
		BorderSizePixel        = 0;
		CanvasSize             = UDim2.new(0, 0, 0, 0);
		AutomaticCanvasSize    = Enum.AutomaticSize.Y;
		ScrollBarThickness     = 2;
		ScrollBarImageColor3   = Library.Accent;
		ScrollingDirection     = Enum.ScrollingDirection.Y;
		ClipsDescendants       = true;
	});
	self:CreateInstance("UISizeConstraint", {
		Parent  = Scroller;
		MinSize = Vector2.new(0, math.max(MinHeight - 45, 0));
	});
	Library:RegisterAccent(Scroller, "ScrollBarImageColor3");
	Library:_AttachScrollbar(Scroller);
	self:CreateInstance("UIListLayout", {
		Parent        = Scroller;
		FillDirection = Enum.FillDirection.Vertical;
		SortOrder     = Enum.SortOrder.LayoutOrder;
		Padding       = UDim.new(0, 7);
	});
	self:CreateInstance("UIPadding", {
		Parent        = Scroller;
		PaddingTop    = UDim.new(0, 4);
		PaddingLeft   = UDim.new(0, 2);
		PaddingRight  = UDim.new(0, 2);
		PaddingBottom = UDim.new(0, 6);
	});
	self:Draggable(Outer);
	local FlashOutInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);
	local CategoryState = {};
	local function FlashRow(Bg)
		Bg.BackgroundTransparency = 0.55;
		Library:Tween(Bg, FlashOutInfo, { BackgroundTransparency = 1 }):Play();
	end;
	local function BuildCategory(CatIdx, CatName)
		local Sec = self:CreateInstance("Frame", {
			Name                   = "Category";
			Parent                 = Scroller;
			Size                   = UDim2.new(1, 0, 0, 0);
			AutomaticSize          = Enum.AutomaticSize.Y;
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			LayoutOrder            = CatIdx;
		});
		local HeaderBox = self:CreateInstance("Frame", {
			Name             = "Header";
			Parent           = Sec;
			Size             = UDim2.new(1, 0, 0, 19);
			BackgroundColor3 = Color3.fromHex("000000");
			BorderSizePixel  = 0;
		});
		local HeaderGray = self:CreateInstance("Frame", {
			Parent           = HeaderBox;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("464646");
			BorderSizePixel  = 0;
		});
		local HeaderInside = self:CreateInstance("Frame", {
			Parent           = HeaderGray;
			Position         = UDim2.new(0, 1, 0, 1);
			Size             = UDim2.new(1, -2, 1, -2);
			BackgroundColor3 = Color3.fromHex("FFFFFF");
			BorderSizePixel  = 0;
			ClipsDescendants = true;
		});
		self:CreateInstance("UIGradient", {
			Parent   = HeaderInside;
			Rotation = 90;
			Color    = NewColorSequence({
				NewColorSequenceKeypoint(0, Color3.fromHex("303030"));
				NewColorSequenceKeypoint(1, Color3.fromHex("161616"));
			});
		});
		local HeaderAccentBar = self:CreateInstance("Frame", {
			Name             = "AccentBar";
			Parent           = HeaderInside;
			Size             = UDim2.new(0, 2, 1, 0);
			BackgroundColor3 = Library.Accent;
			BorderSizePixel  = 0;
			ZIndex           = 2;
		});
		Library:RegisterAccent(HeaderAccentBar);
		local HeaderLbl = self:CreateInstance("TextLabel", {
			Parent                 = HeaderInside;
			Position               = UDim2.new(0, 8, 0, 0);
			Size                   = UDim2.new(1, -13, 1, 0);
			BackgroundTransparency = 1;
			Text                   = CatName;
			TextColor3             = Color3.fromHex("FFFFFF");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
			ZIndex                 = 2;
		});
		if ProggyCleanFont then HeaderLbl.FontFace = ProggyCleanFont end;
		local ItemsHolder = self:CreateInstance("Frame", {
			Name                   = "Items";
			Parent                 = Sec;
			Position               = UDim2.new(0, 0, 0, 21);
			Size                   = UDim2.new(1, 0, 0, 0);
			AutomaticSize          = Enum.AutomaticSize.Y;
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		self:CreateInstance("UIListLayout", {
			Parent        = ItemsHolder;
			FillDirection = Enum.FillDirection.Vertical;
			SortOrder     = Enum.SortOrder.LayoutOrder;
			Padding       = UDim.new(0, 1);
		});
		return {
			Sec         = Sec;
			HeaderLbl   = HeaderLbl;
			ItemsHolder = ItemsHolder;
			Rows        = {};
			Name        = CatName;
			Items       = {};
			HiddenCount = 0;
		};
	end;
	local function BuildRow(Parent, ItemName, LayoutOrder)
		local Row = self:CreateInstance("Frame", {
			Name                   = "Item";
			Parent                 = Parent;
			Size                   = UDim2.new(1, 0, 0, 15);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
			LayoutOrder            = LayoutOrder;
		});
		local FlashBg = self:CreateInstance("Frame", {
			Name                   = "Flash";
			Parent                 = Row;
			Size                   = UDim2.new(1, 0, 1, 0);
			BackgroundColor3       = Library.Accent;
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		Library:RegisterAccent(FlashBg);
		local Lbl = self:CreateInstance("TextLabel", {
			Name                   = "Label";
			Parent                 = Row;
			Position               = UDim2.new(0, 8, 0, 0);
			Size                   = UDim2.new(1, -10, 1, 0);
			BackgroundTransparency = 1;
			Text                   = ItemName;
			TextColor3             = Color3.fromHex("CCCCCC");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
			TextTruncate           = Enum.TextTruncate.AtEnd;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		return { Row = Row, Lbl = Lbl, Flash = FlashBg, Text = ItemName };
	end;
	local function BuildEmptyRow(Parent)
		local Row = self:CreateInstance("Frame", {
			Name                   = "EmptyItem";
			Parent                 = Parent;
			Size                   = UDim2.new(1, 0, 0, 15);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Lbl = self:CreateInstance("TextLabel", {
			Parent                 = Row;
			Position               = UDim2.new(0, 8, 0, 0);
			Size                   = UDim2.new(1, -10, 1, 0);
			BackgroundTransparency = 1;
			Text                   = "Empty";
			TextColor3             = Color3.fromHex("777777");
			TextSize               = 12;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		return Row;
	end;
	local function BuildHiddenRow(Parent, HiddenCount, TotalCount)
		local Pct = TotalCount > 0 and math.floor((HiddenCount / TotalCount) * 100 + 0.5) or 0;
		local Row = self:CreateInstance("Frame", {
			Name                   = "HiddenItem";
			Parent                 = Parent;
			Size                   = UDim2.new(1, 0, 0, 15);
			BackgroundTransparency = 1;
			BorderSizePixel        = 0;
		});
		local Lbl = self:CreateInstance("TextLabel", {
			Parent                 = Row;
			Position               = UDim2.new(0, 8, 0, 0);
			Size                   = UDim2.new(1, -10, 1, 0);
			BackgroundTransparency = 1;
			Text                   = "Hidden other " .. Pct .. "% items";
			TextColor3             = Color3.fromHex("999999");
			TextSize               = 11;
			TextXAlignment         = Enum.TextXAlignment.Left;
			TextYAlignment         = Enum.TextYAlignment.Center;
		});
		if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
		return Row;
	end;
	local function DiffCategory(State, ItemList, MaxItems)
		local CatName = tostring(ItemList[1] or State.Name);
		if CatName ~= State.Name then
			State.Name = CatName;
			State.HeaderLbl.Text = CatName;
		end;
		local AllItems = {};
		for I = 2, #ItemList do
			local V = tostring(ItemList[I]);
			if V ~= "" then table.insert(AllItems, V) end;
		end;
		local TotalCount  = #AllItems;
		local ShownItems  = AllItems;
		local HiddenCount = 0;
		if TotalCount > MaxItems then
			ShownItems  = table.create(MaxItems);
			for I = 1, MaxItems do ShownItems[I] = AllItems[I] end;
			HiddenCount = TotalCount - MaxItems;
		end;
		local OldItems = State.Items;
		local SameCount = #OldItems == #ShownItems;
		local Identical = SameCount and (State.HiddenCount == HiddenCount);
		if Identical then
			for I = 1, #ShownItems do
				if OldItems[I] ~= ShownItems[I] then
					Identical = false;
					break;
				end;
			end;
		end;
		if Identical then return end;
		for _, RowRef in State.Rows do
			RowRef.Row:Destroy();
		end;
		table.clear(State.Rows);
		for _, C in State.ItemsHolder:GetChildren() do
			if C.Name == "EmptyItem" or C.Name == "HiddenItem" then C:Destroy() end;
		end;
		if #ShownItems == 0 then
			BuildEmptyRow(State.ItemsHolder);
		else
			for I, ItemName in ShownItems do
				local RowRef = BuildRow(State.ItemsHolder, ItemName, I);
				table.insert(State.Rows, RowRef);
				FlashRow(RowRef.Flash);
			end;
			if HiddenCount > 0 then
				local HRow = BuildHiddenRow(State.ItemsHolder, HiddenCount, TotalCount);
				HRow.LayoutOrder = #ShownItems + 1;
			end;
		end;
		State.Items       = ShownItems;
		State.HiddenCount = HiddenCount;
	end;
	local function Refresh(Name, CategorysAndItems)
		if Name ~= nil then
			local NewTitle = tostring(Name) .. "'s Inventory";
			if TitleLbl.Text ~= NewTitle then
				TitleLbl.Text = NewTitle;
			end;
		end;
		if typeof(CategorysAndItems) ~= "table" then return end;
		local SeenIdx = {};
		for CatIdx, ItemList in CategorysAndItems do
			local Idx = tonumber(CatIdx) or 1;
			if typeof(ItemList) == "table" then
				SeenIdx[Idx] = true;
				local State = CategoryState[Idx];
				if not State then
					local CatName = tostring(ItemList[1] or ("Category " .. Idx));
					State = BuildCategory(Idx, CatName);
					CategoryState[Idx] = State;
				end;
				DiffCategory(State, ItemList, MaxItems);
			end;
		end;
		for Idx, State in CategoryState do
			if not SeenIdx[Idx] then
				State.Sec:Destroy();
				CategoryState[Idx] = nil;
			end;
		end;
	end;
	local FadeOriginals = nil;
	local ActiveFade = nil;
	local function CaptureFade()
		local Map = {};
		local Types = {
			Frame          = { "BackgroundTransparency" };
			TextLabel      = { "BackgroundTransparency", "TextTransparency" };
			ScrollingFrame = { "BackgroundTransparency", "ScrollBarImageTransparency" };
			UIStroke       = { "Transparency" };
			UIShadow       = { "Transparency" };
		};
		local function Cap(Inst)
			local Props = Types[Inst.ClassName];
			if not Props then return end;
			local PMap = {};
			for _, P in Props do
				local Ok, V = pcall(function() return Inst[P] end);
				if Ok then PMap[P] = V end;
			end;
			Map[Inst] = PMap;
		end;
		Cap(Outer);
		for _, D in Outer:GetDescendants() do
			if D.Name ~= "Flash" then Cap(D) end;
		end;
		return Map;
	end;
	local Obj = { Gui = Gui, Outer = Outer, _Visible = false };
	Gui.Enabled = false;
	function Obj:SetVisible(State)
		State = State and true or false;
		if self._Visible == State and Gui.Enabled == State and not ActiveFade then return end;
		self._Visible = State;
		if ActiveFade then ActiveFade:Disconnect(); ActiveFade = nil end;
		if Library._ReduceAnimations then
			Library:_SnapFadeGroup(FadeOriginals, State and "in" or "out");
			Gui.Enabled = State; return;
		end;
		if not State then
			FadeOriginals = Library:_RefreshFadeMap(FadeOriginals, CaptureFade());
		elseif not FadeOriginals then
			FadeOriginals = CaptureFade();
		end;
		if State then
			Gui.Enabled   = true;
			Outer.Visible = true;
			ActiveFade = Library:_FadeGroup(FadeOriginals, "in", 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
				ActiveFade = nil;
			end);
		else
			ActiveFade = Library:_FadeGroup(FadeOriginals, "out", 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, function()
				if not self._Visible then
					Gui.Enabled   = false;
					Outer.Visible = false;
				end;
				ActiveFade = nil;
			end);
		end;
	end;
	function Obj:Toggle()
		self:SetVisible(not self._Visible);
	end;
	function Obj:SyncWithWindow(Window)
		local OrigSetVisible = Window.SetVisible;
		Window.SetVisible = function(Win, State)
			OrigSetVisible(Win, State);
			if not State then self:SetVisible(false) end;
		end;
		local OrigToggle = Window.Toggle;
		Window.Toggle = function(Win)
			OrigToggle(Win);
			if not Win.Visible then self:SetVisible(false) end;
		end;
	end;
	function Obj:Update(Data)
		Data = typeof(Data) == "table" and Data or {};
		Refresh(Data.Name, Data.CategorysAndItems);
	end;
	function Obj:Clear()
		for _, State in CategoryState do
			State.Sec:Destroy();
		end;
		table.clear(CategoryState);
		TitleLbl.Text = "Player's Inventory";
	end;
	function Obj:Destroy()
		Gui:Destroy();
	end;
	Library._InvViewer = Obj;
	return Obj;
end;
Library.IsMobile = IsMobilePlatform;
Library._ReduceAnimations = false;
Library.CantDragForced = false;
Library.CanDrag = true;
Library.IsDragging = false;
function Library:SetReduceAnimations(B)
    Library._ReduceAnimations = B and true or false
    if Library._ReduceAnimations then Library:_FinishMotion(true) end
    Library:_RefreshFlow()
	for _, W in ipairs(Library._Windows or {}) do
		if W.Gui and W.Gui.Parent and W.SetVisible then W:SetVisible(W.Visible == true) end;
	end;
	for _, Obj in ipairs(Library._SatelliteWindows or {}) do
		if Obj.Gui and Obj.Gui.Parent and Obj.SetVisible then Obj:SetVisible(Obj._Visible == true) end;
	end;
end;
do
	local GuiRoot = (gethui and gethui()) or CoreGui;
	Library._UIScaleValue = 1;
	Library._UIScaleAuto  = true;
	Library._UIScaleNodes = {};
	local function ApplyScale(N)
		MobileUIScaleValue = N;
        local control=Library._ScaleControl
        if control and control._SyncScale and control.Container.Parent then
            control:_SyncScale(math.clamp(math.round(N*20)*5,50,300))
        end
		for _, Node in ipairs(Library._UIScaleNodes) do
			if Node and Node.Parent then
                local f=Node.Parent
                local vp=Library:_View(f.Parent)
                Node.Scale=math.min(N, math.max(0.2,(vp.X-12)/math.max(1,f.Size.X.Offset)),math.max(0.2,(vp.Y-12)/math.max(1,f.Size.Y.Offset)))
            end
		end;
		-- 自己管缩放的窗口（主菜单）在这里跟随 UI Scale 重新适配
		for _, Fn in ipairs(Library._UIScaleHooks or {}) do pcall(Fn, N) end;
	end;
    local function ComputeAutoScale()
        if IsMobilePlatform then return 1 end
        local cam=Workspace.CurrentCamera; local vp=cam and cam.ViewportSize
        if not vp then return 1 end
        local high=math.min(vp.X/1920,vp.Y/1080)
        return math.clamp(math.round((1+math.max(0,high-1)*0.75)*20)/20,1,1.75)
    end
    Library._UIScaleValue=ComputeAutoScale()
    MobileUIScaleValue=Library._UIScaleValue
	function Library:SetUIScale(N)
		N = tonumber(N) or 1;
		Library._UIScaleAuto  = false;
		Library._UIScaleValue = math.clamp(N, 0.4, 3);
		ApplyScale(Library._UIScaleValue);
	end;
	function Library:SetDPIScale(V)
		V = tonumber(V) or 100;
		Library:SetUIScale(V / 100);
	end;
	function Library:SetAutoUIScale()
		Library._UIScaleAuto = true;
		Library._UIScaleValue = ComputeAutoScale();
		ApplyScale(Library._UIScaleValue);
	end;
    function Library:_BindKeyboardAvoidance(tb)
        local top,saved,link
        local function restore()
            if link then link:Disconnect(); link=nil end
            if saved and top and top.Parent then top.Position=Library:_BoundPosition(top,saved) end
            saved,top=nil,nil
        end
        tb.Focused:Connect(function()
            restore()
            top=tb
            while top.Parent and not top.Parent:IsA('ScreenGui') do top=top.Parent end
            if not (top.Parent and top:IsA('GuiObject')) then top=nil; return end
            saved=top.Position
            local function adjust()
                if not saved or not top.Parent or not tb:IsFocused() then return end
                local height=UserInputService.OnScreenKeyboardSize
                if typeof(height)~='Vector2' or height.Y<=0 then top.Position=saved; return end
                local vp=Library:_View(top.Parent)
                local bottom=tb.AbsolutePosition.Y+tb.AbsoluteSize.Y-top.Parent.AbsolutePosition.Y+saved.Y.Offset-top.Position.Y.Offset
                top.Position=saved-UDim2.fromOffset(0,math.max(0,bottom-vp.Y+height.Y+12))
            end
            link=UserInputService:GetPropertyChangedSignal('OnScreenKeyboardSize'):Connect(adjust)
            task.defer(adjust)
        end)
        tb.FocusLost:Connect(restore)
        tb.Destroying:Connect(restore)
    end
	local OrigCreateInstance = Library.CreateInstance;
	Library._MobileRegistry = {};
	local function AttachScale(Gui)
		-- 主菜单窗口自己用 AnimScale 做「设计尺寸 -> 视口自适应」缩放，
		-- 不再叠加第二层 UIScale（两个 UIScale 在同一节点上行为不确定）
		if Gui.Name=="XoneScriptKMini" or (Gui.Name=="PreviewGui" and not IsMobilePlatform) or Gui.Name == "MobileMenuButton" or Gui.Name == "XoneScriptKTallWindow" or Gui.Name=="XoneScriptKContextMenus" then return end;
		local Conn;
		Conn = Gui.ChildAdded:Connect(function(Child)
			if not Child:IsA("GuiObject") then return end;
			Conn:Disconnect();
			local Node = OrigCreateInstance(Library, "UIScale", {
				Parent = Child;
				Scale  = Library._UIScaleValue;
			});
			table.insert(Library._UIScaleNodes, Node);
		end);
		task.delay(3, function()
			if Conn.Connected then Conn:Disconnect() end;
		end);
	end
	Library.CreateInstance = function(Self, ClassName, Props)
		local Inst = OrigCreateInstance(Self, ClassName, Props);
		if ClassName == "ScreenGui" then
			table.insert(Library._MobileRegistry, Inst);
			AttachScale(Inst);
		elseif IsMobilePlatform and ClassName == "TextBox" then
			task.defer(function()
				if Inst.Parent then Library:_BindKeyboardAvoidance(Inst) end;
			end);
		end;
		return Inst;
	end;
    local function ClampFrameIntoViewport(frame)
        if not frame or not frame.Parent or not frame:IsA('GuiObject') then return end
        if frame.Parent.Name=='PreviewGui' and not IsMobilePlatform then return end
        if frame.Parent.Name=='XoneScriptKTallWindow' or frame.Parent.Name=='XoneScriptKMini' then return end
        if frame.AbsoluteSize.X<=0 or frame.AbsoluteSize.Y<=0 then return end
        frame.Position=Library:_BoundPosition(frame,frame.Position)
    end
	local function ClampAllWindows()
		for _, G in ipairs(Library._MobileRegistry) do
			if G and G.Parent then
				for _, C in ipairs(G:GetChildren()) do
					if C:IsA("GuiObject") then
						ClampFrameIntoViewport(C);
					end;
				end;
			end;
		end;
	end;
    local monitorLink
    local function screenChanged()
        task.defer(function()
            if Library.Unloaded then return end
            if Library._UIScaleAuto then Library._UIScaleValue=ComputeAutoScale() end
            ApplyScale(Library._UIScaleValue)
            ClampAllWindows()
            local buttons=Library.MobileMenuButton
            if buttons then buttons:Snap() end
        end)
    end
    local function changeMonitor()
        if monitorLink then monitorLink:Disconnect() end
        local cam=Workspace.CurrentCamera
        monitorLink=cam and cam:GetPropertyChangedSignal('ViewportSize'):Connect(screenChanged)
    end
    changeMonitor()
    Library:Connection(Workspace:GetPropertyChangedSignal('CurrentCamera'),function() changeMonitor(); screenChanged() end)
    Library:OnUnload(function() if monitorLink then monitorLink:Disconnect() end end)
    function Library:_SyncMobileMenuButton()
        local buttons=self.MobileMenuButton
        if not (buttons and buttons.Gui and buttons.Gui.Parent) then return end
        local active=self.CurrentlyOpen
        local ready=active~=nil and not active.Destroyed and not self.Unloaded and (self._ActiveLoadingCount or 0)==0
        -- One shared phone control pair, possibly several independent windows.
        -- Minimized covers entry; Gui.Enabled also covers the outgoing fade.
        local occupied=false
        for _,window in ipairs(self._Windows or {}) do
            local mini=window.Mini
            if not window.Destroyed and mini and mini.Gui.Parent and (window.Minimized or mini.Gui.Enabled) then
                occupied=true
                break
            end
        end
        local hasKey=self:HasMenuKeybind()
        local normal=IsMobilePlatform and self._MobileMenuButtonEnabled~=false
        local rescue=ready and not active.Visible and not hasKey
        local show=ready and not occupied and (normal or rescue)
        -- Never change the stored preference or the lock just to hide the pair.
        if not show then buttons.Gui.Enabled=false end
        buttons.Toggle.Visible=show
        buttons.Lock.Visible=show and normal
        if show then buttons.Gui.Enabled=true end
    end
	local function CreateMobileMenuButton()
		if Library.MobileMenuButton then return Library.MobileMenuButton end;
		local BtnGui = OrigCreateInstance(Library, "ScreenGui", {
			Name           = "MobileMenuButton";
			Parent         = GuiRoot;
			Enabled        = false;
			IgnoreGuiInset = true;
			ResetOnSpawn   = false;
			DisplayOrder   = 9999;
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
		});
		local Obj;
		local function CreatePill(Text, PosY)
			local Outer = OrigCreateInstance(Library, "Frame", {
				Name             = Text .. "Outer";
				Parent           = BtnGui;
				Position         = UDim2.new(0.008, 0, PosY, 0);
				Size             = UDim2.new(0, 77, 0, 30);
				BackgroundColor3 = Color3.fromHex("1C1C1C");
				BorderColor3     = Color3.new(0, 0, 0);
				ZIndex           = 200;
			});
			local Inner = OrigCreateInstance(Library, "Frame", {
				Name             = "Inner";
				Parent           = Outer;
				Size             = UDim2.new(1, 0, 1, 0);
				BackgroundColor3 = Color3.fromHex("1C1C1C");
				BorderColor3     = Library.Accent;
				BorderMode       = Enum.BorderMode.Inset;
				ZIndex           = 201;
			});
			Library:RegisterAccent(Inner, "BorderColor3");
			local Face = OrigCreateInstance(Library, "Frame", {
				Name             = "Face";
				Parent           = Inner;
				Position         = UDim2.new(0, 1, 0, 1);
				Size             = UDim2.new(1, -2, 1, -2);
				BackgroundColor3 = Color3.new(1, 1, 1);
				BorderSizePixel  = 0;
				ZIndex           = 202;
			});
			OrigCreateInstance(Library, "UIGradient", {
				Parent   = Face;
				Rotation = -90;
				Color    = NewColorSequence({
					NewColorSequenceKeypoint(0, Color3.fromHex("0E0E0E"));
					NewColorSequenceKeypoint(1, Color3.fromHex("1C1C1C"));
				});
			});
			local Btn = OrigCreateInstance(Library, "TextButton", {
				Name                   = "Button";
				Parent                 = Face;
				Position               = UDim2.new(0, 5, 0, 0);
				Size                   = UDim2.new(1, -4, 1, 0);
				BackgroundTransparency = 1;
				Text                   = Text;
				TextColor3             = Color3.fromHex("FFFFFF");
				TextSize               = 14;
				TextStrokeTransparency = 0;
				TextXAlignment         = Enum.TextXAlignment.Left;
				AutoButtonColor        = false;
				Font                   = Enum.Font.Code;
				ZIndex                 = 203;
			});
			return Outer, Btn, Face;
		end;
		local function PlayPressFlash(Face)
			if Library._ReduceAnimations then return end;
			Library:Tween(Face, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 0.45;
			}):Play();
			task.delay(0.06, function()
				if not Face.Parent then return end;
				Library:Tween(Face, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
					BackgroundTransparency = 0;
				}):Play();
			end);
		end;
		local TogglePill, ToggleBtn, ToggleFace = CreatePill("Toggle UI", 0.018);
		local LockPill,   LockBtn,   LockFace   = CreatePill("Lock UI",   0.075);
		Library:Draggable(TogglePill, ToggleBtn, true);
		Library:Draggable(LockPill, LockBtn, true);
		local function BindTapDrag(Btn, OnTap)
            local begin,pressed,blocked
            Btn.InputBegan:Connect(function(i)
                if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
                    begin,pressed,blocked=i.Position,i,false
                end
            end)
            Btn.Activated:Connect(function(i)
                if not BtnGui.Enabled or not Library:IsEffectivelyVisible(Btn) then return end
                if blocked or (i and i.UserInputType==Enum.UserInputType.Touch and i~=pressed) then return end
                if i and begin and (begin-i.Position).Magnitude>8 then return end
                begin,pressed=nil,nil
                pcall(function()
                    HapticService:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Large,0.35)
                    task.delay(0.06,function()
                        pcall(function() HapticService:SetMotor(Enum.UserInputType.Touch,Enum.VibrationMotor.Large,0) end)
                    end)
                end)
                OnTap()
            end)
            Library:BindLongPress(Btn,function() blocked=true; if Obj then Obj:Reset() end end,0.6)
        end
        BindTapDrag(ToggleBtn, function()
			PlayPressFlash(ToggleFace);
			local Win = Library.CurrentlyOpen;
			if Win then Win:Toggle() end;
		end);
		BindTapDrag(LockBtn, function()
			PlayPressFlash(LockFace);
			Library.CantDragForced = not Library.CantDragForced;
			LockBtn.Text = Library.CantDragForced and "Unlock UI" or "Lock UI";
		end);
		Obj = { Gui = BtnGui, Toggle = TogglePill, Lock = LockPill };
		function Obj:Show()
			Library._MobileMenuButtonEnabled = true;
			Library:_SyncMobileMenuButton();
		end;
		function Obj:Hide()
			Library._MobileMenuButtonEnabled = false;
			Library:_SyncMobileMenuButton();
		end;
        -- The original 0.018/0.075 anchors are <30 px apart on short landscape screens.
        local function lockHome()
            local height=Library:_View(BtnGui).Y
            return UDim2.new(0.008,0,0.075,math.max(0,math.ceil(34-0.057*height)))
        end
        local lastLock=lockHome()
        LockPill.Position=lastLock
        function Obj:Snap()
            if LockPill.Position==lastLock then
                lastLock=lockHome()
                LockPill.Position=lastLock
            end
            ClampFrameIntoViewport(TogglePill)
            ClampFrameIntoViewport(LockPill)
        end
        Library:Connection(BtnGui:GetPropertyChangedSignal('AbsoluteSize'),function() Obj:Snap() end)
		function Obj:Reset()
            lastLock=lockHome()
			Library:Tween(TogglePill, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.008, 0, 0.018, 0);
			}):Play();
			Library:Tween(LockPill, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Position = lastLock;
			}):Play();
			Library:Notify("Menu buttons position reset", 1.5);
		end;
		Library.MobileMenuButton = Obj;
		Library:_SyncMobileMenuButton();
		return Obj;
	end;
	Library.CreateMobileMenuButton = CreateMobileMenuButton;
	if IsMobilePlatform then
		Library._UIScaleValue = ComputeAutoScale();
		MobileUIScaleValue = Library._UIScaleValue;
        -- Full motion by default on touch, with the same Settings toggle as on PC.
		CreateMobileMenuButton();
		task.defer(ClampAllWindows);
		task.delay(0.5, ClampAllWindows);
	end;
end;
do
	Library.Toggles = Library.Toggles or {};
	local function FireCbs(Cbs, ...)
		for _, Fn in ipairs(Cbs) do task.spawn(Fn, ...) end;
	end;
    local function KeyFromString(value)
        local k=Keys.parse(value)
        return k
    end
	local function KeyToString(K)
		if typeof(K) == "EnumItem" then
			return (Library.KeyNames and Library.KeyNames[K]) or K.Name;
		end;
		return "None";
	end;
	Library.KeyFromString = KeyFromString;
	local RawNotify = Library.Notify;
	Library.Notify = function(self, A, B, C)
		if typeof(A) == "table" then
			return RawNotify(self, A.Description or A.Text or A.Content or "", A.Time or A.Duration or B, C);
		end;
		return RawNotify(self, A, B, C);
	end;
	local function NewColorProxy(Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Tr = math.clamp(tonumber(Opts.Transparency) or 0, 0, 1);
		local Default = typeof(Opts.Default) == "Color3" and Opts.Default or Color3.fromRGB(255, 255, 255);
		local CProxy = { Type = "ColorPicker", Value = Default, Transparency = Tr, _Cbs = {} };
		local UserCb = typeof(Opts.Callback) == "function" and Opts.Callback or nil;
		local Cb = function(C, A)
			CProxy.Value = C; CProxy.Transparency = 1 - A;
			if UserCb then UserCb(C, A) end;
			FireCbs(CProxy._Cbs, C);
		end;
		return CProxy, Tr, Default, Cb;
	end;
	local function WrapColorProxy(Idx, Entry, CProxy)
		CProxy.Save = function() return Entry.Save() end;
		CProxy.Load = function(Data) Entry.Load(Data) end;
		function CProxy:SetValue(C)
			Entry.Load({ _t = "Color", v = C:ToHex(), a = 1 - (self.Transparency or 0) });
		end;
		function CProxy:SetValueRGB(C, Tr)
			if Tr ~= nil then self.Transparency = math.clamp(tonumber(Tr) or 0, 0, 1) end;
			Entry.Load({ _t = "Color", v = C:ToHex(), a = 1 - self.Transparency });
		end;
		function CProxy:OnChanged(Fn)
			if typeof(Fn) == "function" then table.insert(self._Cbs, Fn) end;
		end;
		Library.Options[Idx] = CProxy;
		return CProxy;
	end;
	local function WrapKeyProxy(Idx, Entry, KProxy, KeyObj)
		KProxy.Save = function() return Entry.Save() end;
		KProxy.Load = function(Data) Entry.Load(Data) end;
        KProxy.MenuVisible = not KeyObj.GetMenuVisible or KeyObj.GetMenuVisible() ~= false;
        function KProxy:GetState() return KeyObj.GetState() end
        function KProxy:GetKey() return KeyObj.GetKey() end
        function KProxy:SetKey(value)
            local k,ok=Keys.parse(value)
            if not ok then return false end
            return KeyObj.SetKey(k)
        end
		function KProxy:GetMode()
			return KeyObj.GetMode and KeyObj.GetMode() or self.Mode;
		end;
        function KProxy:SetMode(M)
            if KeyObj.SetMode then KeyObj.SetMode(M) end
            local current=self:GetMode()
            self.Mode=current:sub(1,1):upper()..current:sub(2)
        end
        function KProxy:SetValue(V)
            if typeof(V)=='table' then
                local mode=V[2] or V.Mode
                if mode then self:SetMode(mode) end
                if V[1]~=nil then return self:SetKey(V[1]) end
                if V.Key~=nil then return self:SetKey(V.Key) end
            else return self:SetKey(V) end
        end
		function KProxy:SetMenuVisibility(V)
			self.MenuVisible = V == true;
			if KeyObj.SetMenuVisible then KeyObj.SetMenuVisible(self.MenuVisible) end;
		end;
		function KProxy:GetMenuVisibility()
            if KeyObj.GetMenuVisible then return KeyObj.GetMenuVisible() end;return self.MenuVisible
		end;
		function KProxy:SetText(T)
			if KeyObj.SetText then KeyObj.SetText(T) end;
			self.Text = tostring(T);
		end;
		function KProxy:OnChanged(Fn)
			if typeof(Fn) == "function" then table.insert(self._Cbs, Fn) end;
		end;
		Library.Options[Idx] = KProxy;
		return KProxy;
	end;
	local function MultiToArray(D)
		if typeof(D) ~= "table" then return D end;
		local Arr = {};
		for K, On in pairs(D) do
			if typeof(K) == "number" then table.insert(Arr, D[K]);
			elseif On then table.insert(Arr, K) end;
		end;
		return Arr;
	end;
	local MediaCache = {};
	local MediaCount = 0;
	local function ResolveMedia(Source, DefaultExtension)
		if typeof(Source) == "number" then Source = "rbxassetid://" .. tostring(Source) end;
		if typeof(Source) ~= "string" or Source == "" then return nil end;
		if string.match(Source, "^rbxassetid://") or string.match(Source, "^rbxthumb://") or string.match(Source, "^rbxgameasset://") then
			return Source;
		end;
		if MediaCache[Source] then return MediaCache[Source] end;
		local Path = Source;
		if string.match(Source, "^https?://") then
			MediaCount += 1;
			Path = Library.Directory .. "/media_" .. tostring(MediaCount) .. (DefaultExtension or ".png");
			if not (isfile and isfile(Path)) then
				local Ok, Data = pcall(function() return game:HttpGet(Source) end);
				if not Ok or typeof(Data) ~= "string" or #Data == 0 then return nil end;
				local Wrote = pcall(writefile, Path, Data);
				if not Wrote then return nil end;
			end;
		end;
		if not (isfile and isfile(Path)) then return nil end;
		local Ok, Asset = pcall(getcustomasset, Path);
		if not Ok or not Asset then return nil end;
		MediaCache[Source] = Asset;
		return Asset;
	end;
	local function EnhanceSection(Sec)
		if typeof(Sec) ~= "table" or Sec._ObsidianAPI then return Sec end;
		Sec._ObsidianAPI = true;
		Sec.AddToggle = function(self, Idx, Opts)
			Opts = typeof(Opts) == "table" and Opts or {};
			Idx = tostring(Idx or Opts.Text or Opts.Name or "Toggle");
			local Proxy = { Type = "Toggle", Value = Opts.Default == true, _Cbs = {} };
			local UserCb = typeof(Opts.Callback) == "function" and Opts.Callback or nil;
			local Obj = self:Toggle({
				Name     = Opts.Text or Opts.Name or Idx;
				Default  = Opts.Default;
				Risky    = Opts.Risky;
				Risk     = Opts.Risk;
				Tooltip  = Opts.Tooltip;
				Flag     = Idx;
				Callback = function(State)
					Proxy.Value = State;
					if UserCb then UserCb(State) end;
					FireCbs(Proxy._Cbs, State);
				end;
			});
			Proxy._Obj = Obj;
			function Proxy:SetValue(V) Obj:Set(V == true) end;
			function Proxy:OnChanged(Fn)
				if typeof(Fn) == "function" then table.insert(self._Cbs, Fn) end;
			end;
			function Proxy:AddColorPicker(CIdx, COpts)
				local CProxy, Tr, Default, Cb = NewColorProxy(COpts);
				CIdx = tostring(CIdx or (typeof(COpts) == "table" and COpts.Text) or "Color");
				Obj:AddColorpicker({ Flag = CIdx, Default = Default, Alpha = 1 - Tr, Callback = Cb });
				return WrapColorProxy(CIdx, Library.Options[CIdx], CProxy);
			end;
			function Proxy:AddKeyPicker(KIdx, KOpts)
				KOpts = typeof(KOpts) == "table" and KOpts or {};
				KIdx = tostring(KIdx or KOpts.Text or "Keybind");
				local KProxy = {
					Type  = "KeyPicker";
					Value = KeyToString(KeyFromString(KOpts.Default));
					Mode  = tostring(KOpts.Mode or "Toggle");
					_Cbs  = {};
				};
				Obj:AddKeybind({
					Default = KeyFromString(KOpts.Default);
					Mode    = KOpts.Mode;
					MenuVisible = KOpts.MenuVisible;
					NoUI = KOpts.NoUI;
					Flag    = KIdx;
                OnModeChanged=function(m) KProxy.Mode=m:sub(1,1):upper()..m:sub(2) end;
					OnChanged = function(K)
						KProxy.Value = KeyToString(K);
						FireCbs(KProxy._Cbs, KProxy.Value);
					end;
				});
				if type(KOpts.Callback)=='function' then
                    local first=true
                    Obj:OnChange(function(value)
                        if first then first=false; return end
                        KOpts.Callback(value)
                    end)
                end
                local KeyObj = Obj.KeybindObj;
				local Entry = Library.Options[KIdx];
				if not (KeyObj and Entry) then return KProxy end;
				return WrapKeyProxy(KIdx, Entry, KProxy, KeyObj);
			end;
			Library.Toggles[Idx] = Proxy;
			return Proxy;
		end;
		Sec.AddCheckbox = Sec.AddToggle;
		Library._EnhanceSection = EnhanceSection;
		Sec.AddButton = function(self, A, B)
			local Text, Fn, Confirm;
			if typeof(A) == "table" then
				Text = A.Text or A.Name or "Button"; Fn = A.Func or A.Callback; Confirm = A.Confirm or A.DoubleClick;
			else
				Text = tostring(A); Fn = B;
			end;
			local Obj = self:Button({
				Text = Text; Confirm = Confirm; Tooltip = typeof(A) == "table" and A.Tooltip or nil;
				Callback = function() if Fn then Fn() end end;
			});
			local BProxy = { _Obj = Obj };
			function BProxy:AddButton(A2, B2)
				local T2, F2;
				if typeof(A2) == "table" then T2 = A2.Text or A2.Name or "Button"; F2 = A2.Func or A2.Callback;
				else T2 = tostring(A2); F2 = B2; end;
				Obj:Button({ Text = T2, Confirm=typeof(A2)=='table' and (A2.Confirm or A2.DoubleClick), Callback = function() if F2 then F2() end end });
				return self;
			end;
			return BProxy;
		end;
		Sec.AddLabel = function(self, Text, Wrap)
			local Lbl = Library:CreateInstance("TextLabel", {
				Parent = self.Body;
				Size = UDim2.new(1, 0, 0, 14);
				BackgroundTransparency = 1; BorderSizePixel = 0;
				Text = tostring(Text); TextColor3 = Color3.fromHex("FFFFFF"); TextSize = 12;
				TextXAlignment = Enum.TextXAlignment.Left; TextYAlignment = Enum.TextYAlignment.Center;
			});
			if Wrap then Lbl.TextWrapped = true; Lbl.AutomaticSize = Enum.AutomaticSize.Y end
			if ProggyCleanFont then Lbl.FontFace = ProggyCleanFont end;
			local LProxy = { _Label = Lbl };
			function LProxy:SetText(T) Lbl.Text = tostring(T) end;
			function LProxy:SetColor(C) Lbl.TextColor3 = C end;
			return LProxy;
		end;
		Sec.AddDivider = function(self)
			local Holder = Library:CreateInstance("Frame", {
				Parent = self.Body; Size = UDim2.new(1, 0, 0, 7);
				BackgroundTransparency = 1; BorderSizePixel = 0;
			});
			Library:CreateInstance("Frame", {
				Parent = Holder; AnchorPoint = Vector2.new(0, 0.5);
				Position = UDim2.new(0, 0, 0.5, 0); Size = UDim2.new(1, 0, 0, 1);
				BackgroundColor3 = Color3.fromHex("464646"); BorderSizePixel = 0;
			});
		end;
		Sec.AddSlider = function(self, Idx, Opts)
			Opts = typeof(Opts) == "table" and Opts or {};
			Idx = tostring(Idx or Opts.Text or Opts.Name or "Slider");
			local Proxy = { Type = "Slider", Value = tonumber(Opts.Default) or tonumber(Opts.Min) or 0, _Cbs = {} };
			local UserCb = typeof(Opts.Callback) == "function" and Opts.Callback or nil;
			local Obj = self:Slider({
				Name     = Opts.Text or Opts.Name or Idx;
				Min      = Opts.Min; Max = Opts.Max; Step = Opts.Step; Suffix = Opts.Suffix;
				Decimals = Opts.Rounding or Opts.Decimals;
				Default  = Opts.Default;
				Tooltip  = Opts.Tooltip; Flag = Idx;
				Callback = function(V)
					Proxy.Value = V;
					if UserCb then UserCb(V) end;
					FireCbs(Proxy._Cbs, V);
				end;
			});
			Proxy._Obj = Obj;
			local Entry = Library.Options[Idx];
            if Obj.Get then Proxy.Value=Obj:Get() end
			Proxy.Save = function() return Entry.Save() end;
			Proxy.Load = function(Data) Entry.Load(Data) end;
			function Proxy:SetValue(V) Obj:Set(V) end;
			function Proxy:OnChanged(Fn)
				if typeof(Fn) == "function" then table.insert(self._Cbs, Fn) end;
			end;
			Library.Options[Idx] = Proxy;
			return Proxy;
		end;
		Sec.AddInput = function(self, Idx, Opts)
			Opts = typeof(Opts) == "table" and Opts or {};
			Idx = tostring(Idx or Opts.Text or Opts.Name or "Input");
			local Proxy = { Type = "Input", Value = tostring(Opts.Default or ""), _Cbs = {} };
			local UserCb = typeof(Opts.Callback) == "function" and Opts.Callback or nil;
			local Obj = self:Textbox({
				Name = Opts.Text or Opts.Name or Idx;
				Default = Opts.Default; Placeholder = Opts.Placeholder; Numeric = Opts.Numeric;
				Tooltip = Opts.Tooltip; Flag = Idx;
				Callback = function(V)
					Proxy.Value = V;
					if UserCb then UserCb(V) end;
					FireCbs(Proxy._Cbs, V);
				end;
			});
			Proxy._Obj = Obj;
			local Entry = Library.Options[Idx];
            if Obj.Get then Proxy.Value=Obj:Get() end
			Proxy.Save = function() return Entry.Save() end;
			Proxy.Load = function(Data) Entry.Load(Data) end;
			function Proxy:SetValue(V) Obj:Set(V); self.Value=Obj:Get() end;
			function Proxy:OnChanged(Fn)
				if typeof(Fn) == "function" then table.insert(self._Cbs, Fn) end;
			end;
			Library.Options[Idx] = Proxy;
			return Proxy;
		end;
		Sec.AddDropdown = function(self, Idx, Opts)
			Opts = typeof(Opts) == "table" and Opts or {};
			Idx = tostring(Idx or Opts.Text or Opts.Name or "Dropdown");
			local Values = typeof(Opts.Values) == "table" and Opts.Values
				or (typeof(Opts.Options) == "table" and Opts.Options or {});
			local Multi = Opts.Multi == true;
			local Default = Opts.Default;
			if Multi then
				Default = MultiToArray(Default);
			elseif typeof(Default) == "number" then
				Default = Values[Default];
			end;
			local Proxy = { Type = "Dropdown", Multi = Multi, _Cbs = {} };
			local UserCb = typeof(Opts.Callback) == "function" and Opts.Callback or nil;
			local Obj = self:Dropdown({
				Name = Opts.Text or Opts.Name or Idx;
				Options = Values; Default = Default; Multi = Multi; MaxVisibleItems=Opts.MaxVisibleItems or Opts.MaxVisibleDropdownItems;
				Tooltip = Opts.Tooltip; Flag = Idx;
				Callback = function(V)
					Proxy.Value = V;
					if UserCb then UserCb(V) end;
					FireCbs(Proxy._Cbs, V);
				end;
			});
			Proxy._Obj = Obj;
			Proxy.Value = Obj:Get();
			local Entry = Library.Options[Idx];
            if Obj.Get then Proxy.Value=Obj:Get() end
			Proxy.Save = function() return Entry.Save() end;
			Proxy.Load = function(Data) Entry.Load(Data) end;
			function Proxy:SetValue(V)
				if Multi then V = MultiToArray(V) end;
				Obj:Set(V);
			end;
			function Proxy:SetValues(List) Obj:SetOptions(List) end;
			function Proxy:OnChanged(Fn)
				if typeof(Fn) == "function" then table.insert(self._Cbs, Fn) end;
			end;
			Library.Options[Idx] = Proxy;
			return Proxy;
		end;
		Sec.AddKeyPicker = function(self, Idx, Opts)
			Opts = typeof(Opts) == "table" and Opts or {};
			Idx = tostring(Idx or Opts.Text or Opts.Name or "Keybind");
			local UserCb = typeof(Opts.Callback) == "function" and Opts.Callback or nil;
			local KProxy = {
				Type  = "KeyPicker";
				Value = KeyToString(KeyFromString(Opts.Default));
				Mode  = tostring(Opts.Mode or "Toggle");
				_Cbs  = {};
			};
			local Obj = self:Keybind({
				Name = Opts.Text or Opts.Name or Idx;
				Mode = Opts.Mode;
				Default = KeyFromString(Opts.Default);
				MenuVisible = Opts.MenuVisible; NoUI = Opts.NoUI;
				Tooltip = Opts.Tooltip; Flag = Idx;
				Callback = function(State) if UserCb then UserCb(State) end end;
                OnModeChanged=function(m) KProxy.Mode=m:sub(1,1):upper()..m:sub(2) end;
				OnChanged = function(K)
					KProxy.Value = KeyToString(K);
					FireCbs(KProxy._Cbs, KProxy.Value);
				end;
			});
			KProxy._Obj = Obj;
			return WrapKeyProxy(Idx, Library.Options[Idx], KProxy, {
                GetKey = function() return Obj:GetKey() end;
				GetState = function() return Obj:Get() end;
                SetKey = function(K) return Obj:SetKey(K) end;
				GetMode  = function() return Obj:GetMode() end;
				SetMode  = function(M) Obj:SetMode(M) end;
				GetMenuVisible = function() return Obj:GetMenuVisible() end;
				SetMenuVisible = function(V) Obj:SetMenuVisible(V) end;
				SetText = function(T) Obj:SetText(T) end;
			});
		end;
		Sec.AddColorPicker = function(self, Idx, Opts)
			Opts = typeof(Opts) == "table" and Opts or {};
			Idx = tostring(Idx or Opts.Text or Opts.Name or "Color");
			local CProxy, Tr, Default, Cb = NewColorProxy(Opts);
			self:Colorpicker({
				Name = Opts.Text or Opts.Name or Idx;
				Default = Default; Alpha = 1 - Tr;
				Tooltip = Opts.Tooltip; Flag = Idx;
				Callback = Cb;
			});
			return WrapColorProxy(Idx, Library.Options[Idx], CProxy);
		end;
		Sec.AddViewport = function(self, Idx, Info)
			Info = typeof(Info) == "table" and Info or {};
			Idx = tostring(Idx or "Viewport");
			assert(typeof(Info.Object) == "Instance" and (Info.Object:IsA("BasePart") or Info.Object:IsA("Model")), "Object must be a BasePart or Model.");
			local SourceObject = Info.Object;
			local ViewportObject = SourceObject;
			if Info.Clone ~= false then
				local WasArchivable = SourceObject.Archivable;
				SourceObject.Archivable = true;
				ViewportObject = SourceObject:Clone();
				SourceObject.Archivable = WasArchivable;
			end;
			local Camera = Info.Camera or Instance.new("Camera");
			assert(typeof(Camera) == "Instance" and Camera:IsA("Camera"), "Camera must be a Camera instance.");
			Camera.CameraType = Enum.CameraType.Scriptable;
			local Height = math.max(24, tonumber(Info.Height) or 200);
			local Holder = Library:CreateInstance("Frame", {
				Name = Idx; Parent = self.Body; Size = UDim2.new(1, 0, 0, Height);
				BackgroundTransparency = 1; Visible = Info.Visible ~= false;
			});
			local Box = Library:CreateInstance("Frame", {
				Parent = Holder; Size = UDim2.fromScale(1, 1); BackgroundColor3 = Color3.fromHex("151515");
				BorderSizePixel = 0; ClipsDescendants = true;
			});
			Library:CreateInstance("UIStroke", { Parent = Box; Color = Color3.fromHex("292929"); Thickness = 1; });
			Library:CreateInstance("UIPadding", {
				Parent = Box; PaddingBottom = UDim.new(0, 4); PaddingLeft = UDim.new(0, 4);
				PaddingRight = UDim.new(0, 4); PaddingTop = UDim.new(0, 4);
			});
			local ViewportFrame = Library:CreateInstance("ViewportFrame", {
				Parent = Box; Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1;
				CurrentCamera = Camera; Active = Info.Interactive == true;
			});
			local Viewport = {
				Type = "Viewport"; Object = ViewportObject; Camera = Camera;
				Interactive = Info.Interactive == true; AutoFocus = Info.AutoFocus ~= false;
				Visible = Info.Visible ~= false; Height = Height; Holder = Holder;
				ViewportFrame = ViewportFrame; Connections = {}; Destroyed = false;
			};
			local Dragging, Pinching, Hovering = false, false, false;
			local LastMousePos, LastPinchDist = nil, 0;
            local scroll, finger, from, pending
            local function UpdateScroll()
                local nextScroll=self.Body:FindFirstAncestorOfClass('ScrollingFrame')
                if scroll and scroll.Parent and scroll~=nextScroll then scroll.ScrollingEnabled=true end
                scroll=nextScroll
                if scroll then scroll.ScrollingEnabled=not (Viewport.Interactive and (Dragging or Pinching or (not IsMobilePlatform and Hovering))) end
            end
			local function Track(Signal, Fn)
				local Conn = Library:Connection(Signal, Fn);
				table.insert(Viewport.Connections, Conn);
				return Conn;
			end;
			local function GetPivotPosition()
				return Viewport.Object:GetPivot().Position;
			end;
			local function GetObjectSize()
				if Viewport.Object:IsA("BasePart") then return Viewport.Object.Size end;
				return select(2, Viewport.Object:GetBoundingBox());
			end;
			local function FocusCamera()
				if not Viewport.Object then return end;
				local Size = GetObjectSize();
				local Extent = math.max(Size.X, Size.Y, Size.Z, 0.1);
				local Position = GetPivotPosition();
				Viewport.Camera.CFrame = CFrame.lookAt(Position + Vector3.new(0, Extent * 0.35, Extent * 2.2), Position);
			end;
			local function OrbitCamera(Yaw, Pitch)
				if not Viewport.Object then return end;
				local Position = GetPivotPosition();
				local RotationY = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), Yaw);
				Viewport.Camera.CFrame = CFrame.new(Position) * RotationY * CFrame.new(-Position) * Viewport.Camera.CFrame;
				local RotationX = CFrame.fromAxisAngle(Viewport.Camera.CFrame.RightVector, Pitch);
				local Pitched = CFrame.new(Position) * RotationX * CFrame.new(-Position) * Viewport.Camera.CFrame;
				if Pitched.UpVector.Y > 0.1 then Viewport.Camera.CFrame = Pitched end;
			end;
			local function ZoomCamera(Amount)
				if not Viewport.Object then return end;
				local Position = GetPivotPosition();
				local Offset = Viewport.Camera.CFrame.Position - Position;
				local Distance = Offset.Magnitude;
				local Direction = Distance > 0 and Offset.Unit or -Viewport.Camera.CFrame.LookVector;
				local NewDistance = math.clamp(Distance - Amount, 0.05, 10000);
				Viewport.Camera.CFrame = CFrame.lookAt(Position + Direction * NewDistance, Position);
			end;
			local function IsOverFrame(Position)
				local P, S = ViewportFrame.AbsolutePosition, ViewportFrame.AbsoluteSize;
				return Position.X >= P.X and Position.X <= P.X + S.X and Position.Y >= P.Y and Position.Y <= P.Y + S.Y;
			end;
            local function endOrbit()
                Hovering=false; Dragging=false; Pinching=false; finger=nil; pending=nil; LastMousePos=nil; UpdateScroll()
            end
            Track(Holder.AncestryChanged,endOrbit)
            Track(ViewportFrame.MouseEnter,function() Hovering=not IsMobilePlatform; UpdateScroll() end)
            Track(ViewportFrame.MouseLeave,function() Hovering=false; UpdateScroll() end)
            Track(ViewportFrame.InputBegan,function(i)
                if finger or not Viewport.Interactive or Pinching then return end
                if i.UserInputType==Enum.UserInputType.MouseButton2 or i.UserInputType==Enum.UserInputType.Touch then
                    finger=i; LastMousePos=i.Position; pending=i.UserInputType==Enum.UserInputType.Touch
                    Dragging=not pending; UpdateScroll()
                end
            end)
            Track(UserInputService.InputEnded,function(i)
                if finger and (finger==i or (finger.UserInputType==Enum.UserInputType.MouseButton2 and i.UserInputType==finger.UserInputType)) then endOrbit() end
            end)
            Track(UserInputService.InputChanged,function(i)
                if not finger or Pinching then return end
                if not Viewport.Interactive or not Library:IsEffectivelyVisible(Holder) then endOrbit(); return end
                if finger.UserInputType==Enum.UserInputType.Touch then if i~=finger then return end
                elseif i.UserInputType~=Enum.UserInputType.MouseMovement then return end
                local d=i.Position-LastMousePos
                if pending then
                    if math.max(math.abs(d.X),math.abs(d.Y))<7 then return end
                    if math.abs(d.Y)>math.abs(d.X) then endOrbit(); return end
                    pending=false; Dragging=true; UpdateScroll()
                end
                LastMousePos=i.Position; OrbitCamera(-d.X*0.01,-d.Y*0.01)
            end)
            Track(ViewportFrame.InputChanged,function(i)
                if Viewport.Interactive and i.UserInputType==Enum.UserInputType.MouseWheel then ZoomCamera(i.Position.Z*2) end
            end)
            Track(UserInputService.TouchPinch,function(positions,_,_,state)
                if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then
                    if Pinching then endOrbit() end; return
                end
                if not Viewport.Interactive or #positions<2 or not Library:IsEffectivelyVisible(Holder) then return end
                local distance=(positions[1]-positions[2]).Magnitude
                if state==Enum.UserInputState.Begin and IsOverFrame(positions[1]) and IsOverFrame(positions[2]) then
                    Pinching=true; finger=nil; Dragging=false; LastPinchDist=distance; UpdateScroll()
                elseif Pinching and state==Enum.UserInputState.Change then ZoomCamera((distance-LastPinchDist)*0.1); LastPinchDist=distance end
            end)
            if UserInputService.WindowFocusReleased then Track(UserInputService.WindowFocusReleased,endOrbit) end
			ViewportObject.Parent = ViewportFrame;
			if Viewport.AutoFocus then FocusCamera() end;
			function Viewport:SetObject(Object, Clone)
				assert(typeof(Object) == "Instance" and (Object:IsA("BasePart") or Object:IsA("Model")), "Object must be a BasePart or Model.");
				if Clone then
					local Source = Object;
					local WasArchivable = Source.Archivable; Source.Archivable = true;
					Object = Source:Clone(); Source.Archivable = WasArchivable;
				end;
				if self.Object then self.Object:Destroy() end;
				self.Object = Object; Object.Parent = ViewportFrame;
				if self.AutoFocus then FocusCamera() end;
			end;
			function Viewport:SetHeight(NewHeight)
				assert(typeof(NewHeight) == "number" and NewHeight > 0, "Height must be greater than 0.");
				self.Height = NewHeight; Holder.Size = UDim2.new(1, 0, 0, NewHeight);
			end;
			function Viewport:Focus() FocusCamera() end;
			function Viewport:SetCamera(NewCamera)
				assert(typeof(NewCamera) == "Instance" and NewCamera:IsA("Camera"), "Camera must be a Camera instance.");
				self.Camera = NewCamera; NewCamera.CameraType = Enum.CameraType.Scriptable; ViewportFrame.CurrentCamera = NewCamera;
			end;
			function Viewport:SetCameraCFrame(NewCFrame)
				assert(typeof(NewCFrame) == "CFrame", "NewCFrame must be a CFrame."); self.Camera.CFrame = NewCFrame;
			end;
			function Viewport:GetCameraCFrame() return self.Camera.CFrame end;
			function Viewport:Rotate(Yaw, Pitch) OrbitCamera(math.rad(Yaw or 0), math.rad(Pitch or 0)) end;
			function Viewport:Zoom(Amount) assert(typeof(Amount) == "number", "Amount must be a number."); ZoomCamera(Amount) end;
			function Viewport:LookAt(Target)
				if not Target and not self.Object then return end;
				self.Camera.CFrame = CFrame.lookAt(self.Camera.CFrame.Position, Target or GetPivotPosition());
			end;
			function Viewport:SetDistance(Distance)
				assert(typeof(Distance) == "number" and Distance > 0, "Distance must be greater than 0.");
				if not self.Object then return end;
				local Position = GetPivotPosition();
				local Offset = self.Camera.CFrame.Position - Position;
				local Direction = Offset.Magnitude > 0 and Offset.Unit or -self.Camera.CFrame.LookVector;
				self.Camera.CFrame = CFrame.lookAt(Position + Direction * Distance, Position);
			end;
			function Viewport:GetDistance()
				return self.Object and (self.Camera.CFrame.Position - GetPivotPosition()).Magnitude or 0;
			end;
			function Viewport:SetFieldOfView(FieldOfView)
				assert(typeof(FieldOfView) == "number", "FieldOfView must be a number.");
				self.Camera.FieldOfView = math.clamp(FieldOfView, 1, 120);
			end;
			function Viewport:SetInteractive(Interactive)
				self.Interactive = Interactive == true; ViewportFrame.Active = self.Interactive;
				if not self.Interactive then
					endOrbit()
					Dragging, Pinching = false, false;
				end;
				UpdateScroll();
			end;
			function Viewport:SetVisible(Visible) endOrbit(); self.Visible = Visible == true; Holder.Visible = self.Visible end;
			function Viewport:Destroy()
				if self.Destroyed then return end;
				self.Destroyed = true;
				for _, Conn in ipairs(self.Connections) do Conn:Disconnect() end;
				endOrbit()
				Dragging, Pinching, Hovering = false, false, false; UpdateScroll();
				Holder:Destroy();
				if Library.Options[Idx] == self then Library.Options[Idx] = nil end;
			end;
			Library.Options[Idx] = Viewport;
			return Viewport;
		end;
		Sec.AddImage = function(self, Idx, Info)
			Info = typeof(Info) == "table" and Info or {};
			Idx = tostring(Idx or "Image");
			local Source = Info.Image;
			if Source == nil then Source = Info.Icon end;
			local Asset = ResolveMedia(Source, ".png");
			assert(Asset, "Image must be a valid asset, URL, or local file.");
			local Height = math.max(1, tonumber(Info.Height) or 200);
			local Holder = Library:CreateInstance("Frame", {
				Name = Idx; Parent = self.Body; Size = UDim2.new(1, 0, 0, Height);
				BackgroundTransparency = 1; Visible = Info.Visible ~= false;
			});
			local Box = Library:CreateInstance("Frame", {
				Parent = Holder; Size = UDim2.fromScale(1, 1); BackgroundColor3 = Color3.fromHex("151515");
				BackgroundTransparency = math.clamp(tonumber(Info.BackgroundTransparency) or 0, 0, 1);
				BorderSizePixel = 0; ClipsDescendants = true;
			});
			local Stroke = Library:CreateInstance("UIStroke", { Parent = Box; Color = Color3.fromHex("292929"); Thickness = 1; });
			Library:CreateInstance("UIPadding", {
				Parent = Box; PaddingBottom = UDim.new(0, 4); PaddingLeft = UDim.new(0, 4);
				PaddingRight = UDim.new(0, 4); PaddingTop = UDim.new(0, 4);
			});
			local ImageLabel = Library:CreateInstance("ImageLabel", {
				Parent = Box; Size = UDim2.fromScale(1, 1); BackgroundTransparency = 1; Image = Asset;
				ImageColor3 = typeof(Info.Color) == "Color3" and Info.Color or Color3.new(1, 1, 1);
				ImageTransparency = math.clamp(tonumber(Info.Transparency) or 0, 0, 1);
				ImageRectOffset = typeof(Info.RectOffset) == "Vector2" and Info.RectOffset or Vector2.zero;
				ImageRectSize = typeof(Info.RectSize) == "Vector2" and Info.RectSize or Vector2.zero;
				ScaleType = typeof(Info.ScaleType) == "EnumItem" and Info.ScaleType or Enum.ScaleType.Fit;
			});
			local Image = {
				Type = "Image"; Image = Source; Asset = Asset; Height = Height; Visible = Info.Visible ~= false;
				Holder = Holder; Box = Box; ImageLabel = ImageLabel; Destroyed = false;
			};
			function Image:SetHeight(NewHeight)
				assert(typeof(NewHeight) == "number" and NewHeight > 0, "Height must be greater than 0.");
				self.Height = NewHeight; Holder.Size = UDim2.new(1, 0, 0, NewHeight);
			end;
			function Image:SetImage(NewImage)
				local NewAsset = ResolveMedia(NewImage, ".png");
				assert(NewAsset, "Image must be a valid asset, URL, or local file.");
				self.Image = NewImage; self.Asset = NewAsset; ImageLabel.Image = NewAsset;
			end;
			function Image:SetColor(Color)
				assert(typeof(Color) == "Color3", "Color must be a Color3."); ImageLabel.ImageColor3 = Color;
			end;
			function Image:SetRectOffset(Offset)
				assert(typeof(Offset) == "Vector2", "RectOffset must be a Vector2."); ImageLabel.ImageRectOffset = Offset;
			end;
			function Image:SetRectSize(Size)
				assert(typeof(Size) == "Vector2", "RectSize must be a Vector2."); ImageLabel.ImageRectSize = Size;
			end;
			function Image:SetScaleType(ScaleType)
				assert(typeof(ScaleType) == "EnumItem" and ScaleType.EnumType == Enum.ScaleType, "Invalid ScaleType."); ImageLabel.ScaleType = ScaleType;
			end;
			function Image:SetTransparency(Transparency)
				assert(typeof(Transparency) == "number", "Transparency must be a number.");
				ImageLabel.ImageTransparency = math.clamp(Transparency, 0, 1);
			end;
			function Image:SetBackgroundTransparency(Transparency)
				assert(typeof(Transparency) == "number", "BackgroundTransparency must be a number.");
				Box.BackgroundTransparency = math.clamp(Transparency, 0, 1); Stroke.Enabled = Box.BackgroundTransparency < 1;
			end;
			function Image:SetVisible(Visible) self.Visible = Visible == true; Holder.Visible = self.Visible end;
			function Image:Destroy()
				if self.Destroyed then return end;
				self.Destroyed = true; Holder:Destroy();
				if Library.Options[Idx] == self then Library.Options[Idx] = nil end;
			end;
			Library.Options[Idx] = Image;
			return Image;
		end;
		Sec.AddUIPassthrough = function(self, Idx, Info)
			Info = typeof(Info) == "table" and Info or {};
			Idx = tostring(Idx or "UIPassthrough");
			assert(typeof(Info.Instance) == "Instance" and Info.Instance:IsA("GuiBase2d"), "Instance must inherit from GuiBase2d.");
			local Height = math.max(1, tonumber(Info.Height) or 24);
			local Holder = Library:CreateInstance("Frame", {
				Name = Idx; Parent = self.Body; Size = UDim2.new(1, 0, 0, Height);
				BackgroundTransparency = 1; Visible = Info.Visible ~= false;
			});
			Info.Instance.Parent = Holder;
			local Passthrough = {
				Type = "UIPassthrough"; Instance = Info.Instance; Height = Height;
				Visible = Info.Visible ~= false; Holder = Holder; Destroyed = false;
			};
			function Passthrough:SetHeight(NewHeight)
				assert(typeof(NewHeight) == "number" and NewHeight > 0, "Height must be greater than 0.");
				self.Height = NewHeight; Holder.Size = UDim2.new(1, 0, 0, NewHeight);
			end;
			function Passthrough:SetInstance(NewInstance)
				assert(typeof(NewInstance) == "Instance" and NewInstance:IsA("GuiBase2d"), "Instance must inherit from GuiBase2d.");
				if self.Instance then self.Instance.Parent = nil end;
				self.Instance = NewInstance; NewInstance.Parent = Holder;
			end;
			function Passthrough:SetVisible(Visible) self.Visible = Visible == true; Holder.Visible = self.Visible end;
			function Passthrough:Destroy()
				if self.Destroyed then return end;
				self.Destroyed = true; Holder:Destroy();
				if Library.Options[Idx] == self then Library.Options[Idx] = nil end;
			end;
			Library.Options[Idx] = Passthrough;
			return Passthrough;
		end;
		return Sec;
	end;
	local function EnhanceTab(Tab)
		if typeof(Tab) ~= "table" or Tab._ObsidianAPI then return Tab end;
		Tab._ObsidianAPI = true;
		local RawSection = Tab.Section;
		Tab.Section = function(self, SecOpts)
			return EnhanceSection(RawSection(self, SecOpts));
		end;
		-- Preserve addon options, including the requested column, without mutating the caller.
		local function Group(self, spec, side)
			local opts = {}
			if typeof(spec) == "table" then
				for k,v in pairs(spec) do opts[k] = v end
			else
				opts.Name = tostring(spec or "section")
			end
			if side then opts.Side = side end
			return EnhanceSection(RawSection(self, opts))
		end
		Tab.AddLeftGroupbox = function(self, spec) return Group(self, spec, "Left") end
		Tab.AddRightGroupbox = function(self, spec) return Group(self, spec, "Right") end
		Tab.AddGroupbox = function(self, spec) return Group(self, spec) end
		Tab.AddSection = Group
		return Tab;
	end;
	local RawWindow = Library.Window;
	Library.Window = function(self, Opts)
		local Win = RawWindow(self, Opts);
		if typeof(Win) == "table" and not Win._ObsidianAPI then
			Win._ObsidianAPI = true;
			local RawTab = Win.Tab;
			Win.Tab = function(wself, TOpts)
				return EnhanceTab(RawTab(wself, TOpts));
			end;
			Win.AddTab = function(wself, Name)
				return wself:Tab(Name);
			end;
		end;
		return Win;
	end;
	Library.CreateWindow = function(self, Opts)
		Opts = typeof(Opts) == "table" and Opts or {};
		local Width, Height = Opts.Width, Opts.Height;
		local Sz = Opts.Size;
		if typeof(Sz) == "UDim2" then
			Width  = Width or Sz.X.Offset;
			Height = Height or Sz.Y.Offset;
		elseif typeof(Sz) == "Vector2" then
			Width  = Width or Sz.X;
			Height = Height or Sz.Y;
		end;
		return self:Window({
			Name = Opts.Title or Opts.Name;
			Width = Width; Height = Height;
			MinWidth = Opts.MinWidth; MinHeight = Opts.MinHeight;
			Logo = Opts.Logo; Icon = Opts.Icon;
            MiniTitle = Opts.MiniTitle; MiniIcon = Opts.MiniIcon;
            Footer = Opts.Footer; Version = Opts.Version; ConfigFolder = Opts.ConfigFolder;
            PageStyle = Opts.PageStyle; TabStyle = Opts.TabStyle;
            MenuKeybind = Opts.MenuKeybind; MenuKeybindAlt = Opts.MenuKeybindAlt;
			DisableSearch = Opts.DisableSearch; SearchPlaceholder = Opts.SearchPlaceholder; MobileFit = Opts.MobileFit;
		});
	end;
end;
do
	Library._LogoInstances = Library._LogoInstances or {};
	Library._CustomLogo    = Library._CustomLogo or Library.DefaultLogo;
	function Library:_ResolveLogo(Source)
		if Source == nil then Source = self._CustomLogo or self.DefaultLogo end;
        if type(Source)=='number' or (type(Source)=='string' and Source:match('^%d+$')) then
            Source='rbxassetid://'..tostring(Source)
        end
		if Source == false then return nil end;
		if typeof(Source) ~= "string" then return nil end;
		if string.match(Source, "^rbxassetid://") or string.match(Source, "^rbxthumb://") or string.match(Source, "^rbxgameasset://") then
			return Source;
		end;
		if string.match(Source, "^https?://") then
			self._LogoUrlCache = self._LogoUrlCache or {};
			local Path = self._LogoUrlCache[Source];
			if not Path then
				self._LogoUrlN = (self._LogoUrlN or 0) + 1;
				Path = "XoneScriptK/customlogo" .. tostring(self._LogoUrlN) .. ".png";
				self._LogoUrlCache[Source] = Path;
			end;
			if not (isfile and isfile(Path)) then
				local Ok, Data = pcall(function() return game:HttpGet(Source) end);
				if not Ok or typeof(Data) ~= "string" or #Data == 0 then return nil end;
				pcall(writefile, Path, Data);
			end;
			local OkA, A = pcall(getcustomasset, Path);
			return (OkA and A) or nil;
		end;
		if isfile and isfile(Source) then
			local OkA, A = pcall(getcustomasset, Source);
			return (OkA and A) or nil;
		end;
		return nil;
	end;
	function Library:SetLogo(Source)
		self._CustomLogo = Source;
		local Asset = (Source ~= false) and self:_ResolveLogo(Source) or nil;
		local Alive = {};
		for _, Inst in ipairs(self._LogoInstances) do
			if Inst and Inst.Parent then
				if Source == false then
					Inst.Visible = false;
				elseif Asset then
					Inst.Image = Asset; Inst.Visible = true;
				end;
				table.insert(Alive, Inst);
			end;
		end;
		self._LogoInstances = Alive;
        self._MiniResolvedLogo=Asset
        refreshMiniBrand()
	end;
end;
function Library:CreateLoading(Opts)
	Opts = typeof(Opts) == "table" and Opts or {};
	self._ActiveLoadingCount = (self._ActiveLoadingCount or 0) + 1;
	if self._SyncMobileMenuButton then self:_SyncMobileMenuButton() end;
	local TitleText  = tostring(Opts.Title or Opts.Name or "Loading");
	local TotalSteps = math.max(1, math.floor(tonumber(Opts.TotalSteps) or 1));
	local Cam = Workspace.CurrentCamera;
	local Vp  = (Cam and Cam.ViewportSize) or Vector2.new(800, 600);
	local W   = math.min(300, math.max(Vp.X - 24, 160));
	local LogoSrc = Opts.Icon;
	if LogoSrc == nil then LogoSrc = Opts.Logo end;
	local Loader = BuildDrawingLoader(TitleText, Vector2.new(W, W), LogoSrc);
	local Max = Loader._Max;
	local Destroyed = false;
	local Loading = {};
	local function FinishLoading()
		if Destroyed then return false end;
		Destroyed = true;
		Library._ActiveLoadingCount = math.max((Library._ActiveLoadingCount or 1) - 1, 0);
		if Library._SyncMobileMenuButton then Library:_SyncMobileMenuButton() end;
		return true;
	end;
	if Opts.Message ~= nil then Loader:Set(0, Opts.Message) end;
	if Opts.Description ~= nil then Loader:Set(nil, Opts.Description) end;
	function Loading:SetMessage(T) Loader:Set(nil, T) end;
	function Loading:SetDescription(T) Loader:Set(nil, T) end;
	function Loading:SetCurrentStep(N)
		local S = math.clamp(math.floor(tonumber(N) or 0), 0, TotalSteps);
		Loader:Set((S / TotalSteps) * Max);
	end;
	function Loading:SetProgress(P)
		Loader:Set(math.clamp(tonumber(P) or 0, 0, 1) * Max);
	end;
	function Loading:Destroy()
		if not FinishLoading() then return end;
		Loader:Destroy();
	end;
	function Loading:Continue()
		if not FinishLoading() then return end;
		if typeof(Opts.Callback) == "function" then task.spawn(Opts.Callback) end;
		Loader:Destroy();
	end;
	Library._ActiveLoaders = Library._ActiveLoaders or {};
	table.insert(Library._ActiveLoaders, Loading);
	return Loading;
end;
Library:Log("Initialized XoneScriptK UI Lib")
return Library
