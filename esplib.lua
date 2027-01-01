-- XoneScriptK | ESP
if not LPH_OBFUSCATED then
	LPH_JIT = LPH_JIT or function(...) return ... end
	LPH_JIT_MAX = LPH_JIT_MAX or function(...) return ... end
	LPH_NO_VIRTUALIZE = LPH_NO_VIRTUALIZE or function(...) return ... end
	LPH_NO_UPVALUES = LPH_NO_UPVALUES or function(f) return function(...) return f(...) end end
	LPH_ENCSTR = LPH_ENCSTR or function(...) return ... end
	LPH_ENCNUM = LPH_ENCNUM or function(...) return ... end
	LPH_ENCFUNC = LPH_ENCFUNC or function(func, key1, key2)
		if key1 ~= key2 then return print("LPH_ENCFUNC mismatch") end
		return func
	end
	LPH_CRASH = LPH_CRASH or function() return print(debug.traceback()) end
end

local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local Players          = game:GetService("Players")
local CoreGui          = game:GetService("CoreGui")
local Workspace        = game:GetService("Workspace")
local HttpService      = game:GetService("HttpService")
local LocalPlayer      = Players.LocalPlayer
local Camera           = Workspace.CurrentCamera
local UIContainer      = gethui and gethui() or CoreGui
local LPHNoVirtualize  = LPH_NO_VIRTUALIZE
local XoneScriptKESP = { Brand = "XoneScriptK", Name = "XoneScriptKESP", Version = "1.9" }
local ChamsContainer, ScreenGui
local PlayerRemovingConnection, InputBeganConnection, directoryAdded, directoryRemoved, ownedLoop
print("[XoneScriptK] ESP v" .. XoneScriptKESP.Version)

if getgenv().XoneScriptKESP_Unload then pcall(getgenv().XoneScriptKESP_Unload) end

local oldChams = UIContainer:FindFirstChild("XoneScriptKESP_Chams")
if oldChams then pcall(function() oldChams:Destroy() end) end

-- ─── Root instance setup ─────────────────────────────────────────────────────
local function EnsureRootInstances()
	if not ChamsContainer or not ChamsContainer.Parent then
		ChamsContainer = Instance.new("Folder")
		ChamsContainer.Name = "XoneScriptKESP_Chams"
		ChamsContainer.Parent = UIContainer
	end
	if not ScreenGui or not ScreenGui.Parent then
		ScreenGui = Instance.new("ScreenGui")
		ScreenGui.Name = "XoneScriptKESP"
		ScreenGui.ResetOnSpawn = false
		ScreenGui.Enabled = false
		ScreenGui.IgnoreGuiInset = true
		ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
		getgenv().XoneScriptKESP_UI = ScreenGui
		local ok = pcall(function() ScreenGui.Parent = CoreGui end)
		if not ok then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
	end
end

local labelStrokeMap = setmetatable({}, { __mode = "k" })

-- ─── ESPConfig ───────────────────────────────────────────────────────────────
local ESPConfig = {
	Enabled = false,
	Keybind = { Enabled = false, Key = Enum.KeyCode.B },
	Players = true, LocalPlayer = false,
	LimitFPS = 0, -- native display cadence, not an FPS unlocker
	BuildPerFrame = 3, -- stagger cold UI creation without dropping existing targets
	DynamicBoxes = false, DynamicBoxesCheap = false, DynamicBoxesIncludeAll = false,

	Boxes = false, BoxType = "Normal",
	BoxColor = Color3.fromRGB(255,255,255), BoxThickness = 1,
	Glow = false, GlowColor = Color3.fromRGB(255,255,255), GlowTransparency = 0.72, GlowGradient = false,
	Outlines = { Style = "None", Color = Color3.fromRGB(0,0,0), Thickness = 1 },

	BoxFill = {
		Opacity = 1, -- multiplier for the existing gradient / solid opacity
		Enabled = false, Color = Color3.fromRGB(255,255,255), Transparency = 0.9,
		Gradient = {
			Enabled = false,
			Color1 = Color3.fromRGB(255,255,255), Color2 = Color3.fromRGB(128,128,128), Color3 = Color3.fromRGB(0,0,0),
			Rotation = 90, Animated = false, Speed = 125, Direction = "Right",
			-- Mode: None / Flow / Rotate / Both. nil keeps the legacy Animated + Speed controls.
			Mode = nil, AnimSpeed = 1,
			Alpha1 = 0.1, Alpha2 = 0.3, Alpha3 = 0.5,
		},
	},

	HealthBar = {
		Enabled = false, Position = "Left", SideGap = 2, Width = 1,
		ShowText = false, TextFollowBar = false, HideWhenFullHP = false, FollowGradientColorText = true,
		Font = "Smallest Pixel-7", TextSize = 9,
		Outline = { Style = "Full", Color = Color3.fromRGB(0,0,0) },
		Gradient = {
			Enabled = true,
			Color1 = Color3.fromRGB(255,255,255), Color2 = Color3.fromRGB(128,128,128), Color3 = Color3.fromRGB(0,0,0),
		},
	},

	Names = false, TextSize = 12, TextColor = Color3.fromRGB(255,255,255),
	TextOutline = true, TextOutlineStyle = "Outline", TextGap = 3, Font = "Proggy Clean",
	-- TextOutlineColor defaults to Outlines.Color (black). None / Outline / Blur; Full remains valid.
	-- First stops: TextColor and Distance.Color. Modes: None / Flow / Rotate / Both.
	TextGradientSpeed = 1,
	NameGradient = { Enabled = false, Mode = "Both", Color2 = Color3.fromRGB(128,128,128) },

	TeamIndicator = {
		Enabled = false, Position = "Right", UseTeamColor = false,
		Color = Color3.fromRGB(255,255,255), Compact = false, TextSize = 10,
	},
	FriendlyIndicator = {
		Enabled = false, Position = "Right", CheckTeam = false, CheckFriends = false,
		Text = "[F]", Color = Color3.fromRGB(0,255,0),
	},
	Weapon = {
		Enabled = false, Gap = 1, OutlineStyle = "Full", Font = "Proggy Clean", TextSize = 12,
		Color = Color3.fromRGB(255,255,255),
		InventoryPath = "ReplicatedStorage.Players.%NAME%.Inventory", UseToolFallback = false,
	},

	Flags = {
		Enabled = false, Position = "Right", Gap = 2, SideGap = 4, TextGap = 2,
		OutlineStyle = "Full", Font = "Smallest Pixel-7", TextSize = 9,
		Options = { Idle = false, Moving = true, Jumping = false, Swimming = false },
		Colors = {
			Idle    = Color3.fromRGB(255,255,255), Moving  = Color3.fromRGB(255,255,255),
			Jumping = Color3.fromRGB(255,255,255), Swimming = Color3.fromRGB(65,65,255),
		},
	},

	Skeleton = {
		Thickness = 1, Enabled = false, Color = Color3.fromRGB(255,255,255),
		Outline = false, OutlineColor = Color3.fromRGB(0,0,0),
		Gradient = { Enabled = false, Color1 = Color3.fromRGB(255,255,255), Color2 = Color3.fromRGB(100,200,255) },
	},

	OffScreenArrows = {
		Enabled = false, Size = 14, Color = Color3.fromRGB(255,255,255),
		OrbitRadius = 100, ArrowMode = "Camera", Outline = false, OutlineColor = Color3.fromRGB(0,0,0),
		Names    = { Enabled=false, Font="Smallest Pixel-7", TextSize=9, Color=Color3.fromRGB(255,255,255), Outline=true, OutlineColor=Color3.fromRGB(0,0,0), Side="Bottom", Gap=4 },
		Distance = { Enabled=false, Font="Smallest Pixel-7", TextSize=9, Color=Color3.fromRGB(255,255,255), Outline=false, OutlineColor=Color3.fromRGB(0,0,0), Side="Bottom", Gap=2 },
	},

	Distance = {
		Enabled = false, Unit = "Meters", StudsPerMeter = 3, Ending = "m",
		Gap = 3, OutlineStyle = "Inherit", Font = "Proggy Clean", TextSize = 12,
		Gradient = { Enabled = false, Mode = "Flow", Color2 = Color3.fromRGB(128,128,128) },
		Color = Color3.fromRGB(255,255,255),
	},

	Chams = {
		Enabled = false, Type = "Shader", -- Shader / MeshChams / Highlight / Adornment
		Shader = {
			Theme="Mono", VisibleCheck=false, Speed=1, Scale=1, Opacity=0.92, Brightness=1,
			Outline=false, ThroughWalls=false, TeamCheck=false, MaxDistance=math.huge,
			SelfChams=false, SelfMode="Shader", UseShader=false,
		},
		Highlight   = { FillColor=Color3.fromRGB(255,255,255), FillTransparency=1, OutlineColor=Color3.fromRGB(255,255,255), OutlineTransparency=0, VisibleCheck=false },
		Adornment   = { Color=Color3.fromRGB(59,144,204), VisibleColor=Color3.fromRGB(59,204,90), Transparency=0.7, AlwaysOnTop=false, VisibleCheck=false },
		MeshChams   = { FillColor=Color3.fromRGB(59,144,204), FillTransparency=0.6, OutlineColor=Color3.fromRGB(255,255,255), OutlineTransparency=0, VisibleCheck=false },
	},

	Directories = {}, -- opt-in only
}

-- ─── Utility: deep copy / merge ──────────────────────────────────────────────
local function DeepCopy(tbl)
	if type(tbl) ~= "table" then return tbl end
	local copy = {}
	for k,v in pairs(tbl) do copy[k] = DeepCopy(v) end
	return copy
end

local function DeepMerge(base, override)
	if type(override) ~= "table" then return base end
	for k,v in pairs(override) do
		if type(v) == "table" and type(base[k]) == "table" then DeepMerge(base[k], v)
		else base[k] = v end
	end
	return base
end

local DefaultESPConfig = DeepCopy(ESPConfig)

-- ─── Helpers ─────────────────────────────────────────────────────────────────
local function CompactTeamName(teamName)
	if type(teamName) ~= "string" or teamName == "" then return "" end
	local parts = {}
	for part in teamName:gmatch("[^%s%-_]+") do
		if part ~= "" then table.insert(parts, part) end
	end
	if #parts == 0 then return teamName end
	if #parts == 1 then
		local s = parts[1]
		return (#s <= 4) and s:upper() or s:sub(1,1):upper()
	end
	local compact = {}
	for _, part in ipairs(parts) do table.insert(compact, part:sub(1,1):upper()) end
	return table.concat(compact)
end

local function ColorToHex(color)
	local r = math.clamp(math.floor(color.R*255+0.5),0,255)
	local g = math.clamp(math.floor(color.G*255+0.5),0,255)
	local b = math.clamp(math.floor(color.B*255+0.5),0,255)
	return string.format("#%02X%02X%02X",r,g,b)
end

-- ─── Fonts ───────────────────────────────────────────────────────────────────
local _fontMap = {
	["Proggy Clean"]      = Enum.Font.SourceSans,
	["Smallest Pixel-7"]  = Enum.Font.SourceSans,
	["Tahoma"]            = Enum.Font.SourceSans,
	["Minecraftia"]       = Enum.Font.SourceSans,
	["Tahoma Modern Bold"]= Enum.Font.SourceSansBold,
}
local FontsToDownload = {
	["Tahoma"]            = { TTF = "https://github.com/ExtroDevGit/Coincide-UI/raw/refs/heads/main/zekton_rg.ttf" },
	["Minecraftia"]       = { TTF = "https://github.com/ExtroDevGit/Coincide-UI/raw/refs/heads/main/Minecraftia.ttf" },
	["Smallest Pixel-7"]  = { TTF = "https://github.com/ExtroDevGit/Coincide-UI/raw/refs/heads/main/smallest_pixel-7.ttf" },
	["Proggy Clean"]      = { TTF = "https://github.com/ExtroDevGit/Coincide-UI/raw/refs/heads/main/ProggyClean.ttf" },
	["Tahoma Modern Bold"]= { TTF = "https://github.com/ExtroDevGit/Coincide-UI/raw/refs/heads/main/Tahoma-Modern-Bold.ttf" },
}
local ESPFonts = { Loaded = {} }

-- ─── Font loading ────────────────────────────────────────────────────────────
local FontLoadingCapable = writefile and isfile and getcustomasset

local function LoadCustomFont(Name, Link)
	if not FontLoadingCapable then return end
	local fn = "XoneScriptKESP_" .. Name:gsub("%s+","")
    if not isfile(fn..".ttf") then
        local ok,data=pcall(function() return game:HttpGet(Link) end)
        if not ok or type(data)~="string" or #data<100 then return end
        if not pcall(writefile,fn..".ttf",data) then return end
    end
	local okConfig = pcall(function()
		local cfg = { name = fn, faces = {{ name="Regular", weight=400, style="normal", assetId=getcustomasset(fn..".ttf") }} }
		writefile(fn..".ttf.json", HttpService:JSONEncode(cfg))
	end)
	if not okConfig then return end
	local okLoad, font = pcall(Font.new, getcustomasset(fn..".ttf.json"), Enum.FontWeight.Regular)
	if okLoad and font then ESPFonts.Loaded[Name] = font end
end

-- Fonts are requested only by visible text. HTTP, JSON and file writes never run in RenderStepped.
local fontRevision=0
local fontPending={}
local function requestFont(name)
    local face=ESPFonts.Loaded[name]
    if face or not FontLoadingCapable or not FontsToDownload[name] or fontPending[name] then return face end
    fontPending[name]=true
    task.defer(function()
        local ok=pcall(LoadCustomFont,name,FontsToDownload[name].TTF)
        if ok and ESPFonts.Loaded[name] then fontRevision+=1 end
    end)
    return nil
end
local function setFont(label,name)
    local face=requestFont(name)
    if face then label.FontFace=face else label.Font=_fontMap[name] or Enum.Font.Code end
end
local _configVersion=0
local _currentConfigOverride
local _splitCache={}
local _defaultCfgCache={}
local _overrideCfgCaches=setmetatable({}, {__mode='k'})
local _cfgCache=_defaultCfgCache
local function BeginConfigCacheFrame()
    _cfgCache=_defaultCfgCache
    _currentConfigOverride=nil
end
local function InvalidateConfigCache()
    _configVersion+=1
    table.clear(_defaultCfgCache);table.clear(_overrideCfgCaches)
    BeginConfigCacheFrame()
end
local function selectConfig(override)
    if override==_currentConfigOverride then return end
    if not override then BeginConfigCacheFrame();return end
    _currentConfigOverride=override
    local cache=_overrideCfgCaches[override]
    if not cache then cache={};_overrideCfgCaches[override]=cache end
    _cfgCache=cache
end
local function GetCfg(path)
    local v=_cfgCache[path]
    if v~=nil then return v end
    local keys=_splitCache[path]
    if not keys then keys=path:split('.');_splitCache[path]=keys end
    local current=_currentConfigOverride
    if current then
        for _,k in ipairs(keys) do
            if type(current)~='table' then current=nil;break end
            current=current[k]
            if current==nil then break end
        end
        if current~=nil then _cfgCache[path]=current;return current end
    end
    local def=ESPConfig
    for _,k in ipairs(keys) do def=def[k] end
    _cfgCache[path]=def
    return def
end
local _friends=setmetatable({}, {__mode='k'})
local function isFriend(p,now)
    local state=_friends[p]
    if not state then state={nextTry=0,yes=false};_friends[p]=state end
    if not state.pending and now>=state.nextTry then
        state.pending=true;state.nextTry=now+30
        task.defer(function()
            local ok,yes=pcall(function()return LocalPlayer:IsFriendsWith(p.UserId) end)
            if ok then state.yes=yes==true end
            state.pending=false
        end)
    end
    return state.yes
end

-- ─── Team tag cache (invalidate on team change, not every frame) ──────────────
local _teamTagCache    = setmetatable({}, {__mode="k"})

local function GetTeamTag(player, compact, useTeamColor, fallbackColor)
	if not player.Team then return nil end
	local team   = player.Team
	local color  = useTeamColor and team.TeamColor.Color or fallbackColor
	local name   = team.Name
	local cached = _teamTagCache[player]
	if cached and cached.teamName == name and cached.color == color and cached.compact == compact then
		return cached.tag
	end
	local displayName = compact and CompactTeamName(name) or name
	local tag = string.format('<font color="%s">[%s]</font>', ColorToHex(color), displayName)
	_teamTagCache[player] = { teamName=name, color=color, compact=compact, tag=tag }
	return tag
end

-- ─── Variables ───────────────────────────────────────────────────────────────
local TrackedInstances = {}

-- ─── Instance path resolver ───────────────────────────────────────────────────
local function GetInstanceFromPath(path)
	local parts   = string.split(path,".")
	local current = game
	for _, partName in ipairs(parts) do
		if current == game and (partName == "Workspace" or partName == "workspace") then
			current = Workspace
		elseif current == game and partName == "Players" then
			current = Players
		else
			local found = current:FindFirstChild(partName)
			if found then current = found else return nil end
		end
	end
	return current ~= game and current or nil
end

-- The same pixel geometry is used by the player HUD and both menu previews.
-- Paint every black backing strip BEFORE the white line layer. An outline is
-- never a child of a white line, so it cannot paint over that line at corners.
local BoxRenderer={}
do
    local function pair(parent,kind,i)
        local back=Instance.new("Frame")
        back.Name=kind.."Edge"..i;back.Visible=false;back.BorderSizePixel=0
        back.BackgroundColor3=Color3.fromRGB(0,0,0);back.ZIndex=1;back.Parent=parent
        local line=Instance.new("Frame")
        line.Name=kind.."Line"..i;line.Visible=false;line.BorderSizePixel=0
        line.BackgroundColor3=Color3.fromRGB(255,255,255);line.ZIndex=2;line.Parent=parent
        return line,back
    end
    function BoxRenderer.init(obj,parent)
        for i=1,4 do obj.Lines[i],obj.Outlines[i]=pair(parent,"Full",i) end
        for i=1,8 do obj.CornerLines[i],obj.CornerOutlines[i]=pair(parent,"Corner",i) end
    end
    local function off(lines,edges)
        for i,l in ipairs(lines) do l.Visible=false;edges[i].Visible=false end
    end
    function BoxRenderer.hide(obj)
        if obj.ActiveLines then off(obj.ActiveLines,obj.ActiveEdges) end
        obj.ActiveLines=nil; obj.ActiveEdges=nil
    end
    local function strip(obj,i,x,y,w,h)
        local line,back=obj.ActiveLines[i],obj.ActiveEdges[i]
        local o=obj.EdgeSize
        local first=not line.Visible
        local resize=obj.StripsResize or first
        line.Position=UDim2.fromOffset(x,y)
        if resize then line.Size=UDim2.fromOffset(w,h) end
        if obj.StripsStyle or first then line.BackgroundColor3=obj.Ink end
        if first then line.Visible=true end
        if obj.StripsStyle or first then back.Visible=o>0 end
        if o>0 then
            back.Position=UDim2.fromOffset(x-o,y-o)
            if resize then back.Size=UDim2.fromOffset(w+2*o,h+2*o) end
            if obj.StripsStyle or first then back.BackgroundColor3=obj.EdgeColor end
        end
    end
    function BoxRenderer.draw(obj,x,y,w,h,t,ink)
        if not GetCfg("Boxes") or w<1 or h<1 then BoxRenderer.hide(obj);return end
        local corner=GetCfg("BoxType")=="Corner"
        local lines=corner and obj.CornerLines or obj.Lines
        if not lines[1] then
            local edges=corner and obj.CornerOutlines or obj.Outlines
            for i=1,(corner and 8 or 4) do
                lines[i],edges[i]=pair(obj.Container,corner and "Corner" or "Full",i)
            end
        end
        if obj.ActiveLines and obj.ActiveLines~=lines then BoxRenderer.hide(obj) end
        local o=GetCfg("Outlines.Style")~="None" and GetCfg("Outlines.Enabled")~=false and GetCfg("Outlines.Thickness") or 0
        local border=GetCfg("Outlines.Color")
        if obj.ActiveLines==lines and obj.BX==x and obj.BY==y and obj.BW==w and obj.BH==h and obj.BT==t
            and obj.Ink==ink and obj.EdgeSize==o and obj.EdgeColor==border then return end
        obj.StripsResize=obj.ActiveLines~=lines or obj.BW~=w or obj.BH~=h or obj.BT~=t or obj.EdgeSize~=o
        obj.StripsStyle=obj.Ink~=ink or obj.EdgeSize~=o or obj.EdgeColor~=border or obj.ActiveLines~=lines
        obj.BX,obj.BY,obj.BW,obj.BH,obj.BT=x,y,w,h,t
        obj.ActiveLines=lines;obj.ActiveEdges=corner and obj.CornerOutlines or obj.Outlines
        obj.Ink,obj.EdgeSize,obj.EdgeColor=ink,o,border
        if corner then
            -- Quarter-length arms and the original attachment's end coordinates.
            local cw=math.min(w+t,math.max(math.floor(w*.25),t*3))
            local ch=math.min(h+t,math.max(math.floor(h*.25),t*3))
            strip(obj,1,x,y,cw,t);strip(obj,2,x,y,t,ch)
            strip(obj,3,x+w-cw+t,y,cw,t);strip(obj,4,x+w,y,t,ch)
            strip(obj,5,x,y+h,cw,t);strip(obj,6,x,y+h-ch+t,t,ch)
            strip(obj,7,x+w-cw+t,y+h,cw,t);strip(obj,8,x+w,y+h-ch+t,t,ch)
        else
            strip(obj,1,x,y,w,t);strip(obj,2,x,y+h,w+t,t)
            strip(obj,3,x,y,t,h);strip(obj,4,x+w,y,t,h+t)
        end
    end
    function BoxRenderer.bind(p)
        local native={}
        for _,c in ipairs(p.Root:GetChildren()) do
            if c:IsA("UIStroke") then
                native[#native+1]={c,"Enabled"}
            elseif c:IsA("Frame") and c.ZIndex==3 and c:FindFirstChildOfClass("UIStroke") then
                native[#native+1]={c,"Visible"}
            end
        end
        local layer=Instance.new("Frame")
        layer.Name="XoneScriptK_Box";layer.BackgroundTransparency=1;layer.BorderSizePixel=0
        layer.Size=UDim2.new(1,0,1,0);layer.ZIndex=1;layer.Parent=p.Root
        local glow=p.Root:FindFirstChild("Glow")
        if glow then p.PreviewGlow=glow;p.GlowZ=glow.ZIndex;glow.ZIndex=0 end
        local obj={Layer=layer,Native=native,Lines={},Outlines={},CornerLines={},CornerOutlines={}}
        BoxRenderer.init(obj,layer);p.BoxObject=obj
    end
    function BoxRenderer.preview(p,scale,force)
        local obj=p.BoxObject
        if not obj then return end
        if force or obj.Mode~=p.View.Settings.BoxType or obj.Enabled~=p.View.Settings.Box then
            -- SyncFromESP updates the stock outlines. Suppress only those strokes.
            for _,entry in ipairs(obj.Native) do
                if entry[1].Parent then entry[1][entry[2]]=false end
            end
            obj.Mode=p.View.Settings.BoxType;obj.Enabled=p.View.Settings.Box
        end
        local size=p.Root.Size
        local w=size.X.Scale==0 and size.X.Offset or math.floor(p.Root.AbsoluteSize.X/scale+.5)
        local h=size.Y.Scale==0 and size.Y.Offset or math.floor(p.Root.AbsoluteSize.Y/scale+.5)
        BoxRenderer.draw(obj,0,0,w,h,GetCfg("BoxThickness"),GetCfg("BoxColor"))
    end
end

local XoneScriptKChams = (function()
-- XoneScriptK Chams · the shader backend is optional, never enabled on import.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local lp = Players.LocalPlayer
local rgb = Color3.fromRGB
local white = Color3.new(1,1,1)
local KEY_COLOR = rgb(255,0,255)
local PATTERNS = { Flow=0, Galaxy=1, Plasma=2, Aurora=3, Lava=4, Matrix=5, Grid=6, Vapor=7, Mono=8 }

local VERTEX = [[
struct VSOut { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };
VSOut main(uint id : SV_VertexID)
{
    VSOut o;
    o.uv = float2((id << 1) & 2, id & 2);
    o.pos = float4(o.uv * float2(2, -2) + float2(-1, 1), 0, 1);
    return o;
}]]
local PIXEL = [[
Texture2D Scene : register(t0);
SamplerState Linear : register(s0);
cbuffer Params : register(b0) { float time; float2 resolution; float2 mouse; };
cbuffer User : register(b1) {
    float3 colorA; float themeId; float3 colorB; float speed;
    float3 colorC; float scale; float3 keyColor; float tolerance;
    float fillAlpha; float intensity; float4 uiRect;
    float4 body1, body2, body3, body4, body5, body6, body7, body8, body9, body10, body11, body12;
};
float hash21(float2 p) { p = frac(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return frac(p.x * p.y); }
float vnoise(float2 p) {
    float2 i = floor(p); float2 f = frac(p); f = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(hash21(i), hash21(i + float2(1, 0)), f.x), lerp(hash21(i + float2(0, 1)), hash21(i + float2(1, 1)), f.x), f.y);
}
float fbm(float2 p) {
    float v = 0.0; float a = 0.5;
    [unroll] for (int i = 0; i < 4; i++) { v += a * vnoise(p); p = p * 2.03 + float2(1.7, 9.2); a *= 0.5; }
    return v;
}
float3 flowFx(float2 p, float t) {
    float2 q = float2(fbm(p + t * 0.3), fbm(p + float2(5.2, 1.3) - t * 0.2));
    float v = fbm(p + q * 3.0);
    return lerp(lerp(colorA, colorB, smoothstep(0.2, 0.8, v)), colorC, smoothstep(0.55, 0.9, q.x) * 0.5);
}
float3 galaxyFx(float2 p, float t) {
    float neb = fbm(p * 1.5 + t * 0.1);
    float3 col = lerp(colorA * 0.25, colorB, smoothstep(0.35, 0.8, neb));
    float2 g = p * 14.0 + float2(t * 0.4, 0);
    float h = hash21(floor(g));
    float star = step(0.93, h) * (1.0 - smoothstep(0.0, 0.35, length(frac(g) - 0.5)));
    return col + colorC * star * (0.6 + 0.4 * sin(t * 4.0 + h * 40.0));
}
float3 plasmaFx(float2 p, float t) {
    float v = sin(p.x * 3.0 + t) + sin(p.y * 3.0 - t * 1.3) + sin((p.x + p.y) * 2.0 + t * 0.7);
    return lerp(colorA, colorB, smoothstep(0.1, 0.9, v * 0.25 + 0.5));
}
float3 auroraFx(float2 p, float t) {
    float w = fbm(float2(p.x * 1.5 + t * 0.2, t * 0.15));
    float band = pow(abs(sin(p.y * 2.0 + w * 6.0 - t * 0.5)), 3.0);
    float3 col = lerp(colorA, colorB, saturate(fbm(p + t * 0.1) * 1.6 - 0.3));
    return col * (0.35 + 0.9 * band) + colorC * pow(band, 6.0) * 0.3;
}
float3 lavaFx(float2 p, float t) {
    float v = fbm(p * 2.0 + float2(0, t * 0.6) + fbm(p * 3.0 - t * 0.2));
    float3 col = lerp(colorA * 0.3, colorA, smoothstep(0.25, 0.55, v));
    col = lerp(col, colorB, smoothstep(0.55, 0.75, v));
    return lerp(col, colorC, smoothstep(0.8, 0.95, v));
}
float3 matrixFx(float2 p, float t) {
    float2 g = p * float2(14.0, 10.0);
    float column = floor(g.x);
    float fall = frac(g.y / 18.0 - t * (0.3 + hash21(float2(column, 1.0)) * 0.5) + hash21(float2(column, 7.0)));
    float glyph = step(0.45, hash21(floor(g) + floor(t * 6.0)));
    float trail = pow(fall, 3.0);
    return colorA * 0.25 + colorB * trail * (0.4 + glyph) + colorC * step(0.96, fall) * glyph;
}
float3 gridFx(float2 p, float t) {
    float2 g = abs(frac(p * 4.0 + float2(0, t * 0.5)) - 0.5);
    float edge = smoothstep(0.42, 0.5, max(g.x, g.y));
    float sweep = pow(saturate(sin(p.y * 2.0 - t * 2.0)), 8.0);
    return lerp(colorA * 0.3, colorB, edge) + colorC * sweep * 0.6;
}
float3 vaporFx(float2 p, float t) {
    float v = 0.5 + 0.5 * sin(p.y * 1.8 + p.x * 0.6 + t * 0.8);
    float3 col = lerp(colorA, colorB, v);
    float scan = 0.8 + 0.2 * step(0.5, frac(p.y * 12.0 - t));
    return col * scan + colorC * pow(saturate(sin(p.x * 2.0 + p.y * 2.0 - t * 1.5)), 12.0) * 0.5;
}
// The closest projected body axis wins if two masks overlap.
void monoBounds(float2 fp, float4 rect, inout float best, inout float level) {
    if (rect.z < 1.0 || rect.w < 1.0) return;
    float2 p=(fp-rect.xy)/rect.zw;
    if (min(p.x,p.y)<-0.03 || max(p.x,p.y)>1.03) return;
    float score=abs(p.x-0.5)+0.2*abs(p.y-0.5);
    if (score<best) {best=score;level=saturate(p.y);}
}
float3 monoFx(float2 fp) {
    float best=2.0,level=saturate(fp.y/max(1.0,resolution.y));
    monoBounds(fp,body1,best,level);
    monoBounds(fp,body2,best,level);
    monoBounds(fp,body3,best,level);
    monoBounds(fp,body4,best,level);
    monoBounds(fp,body5,best,level);
    monoBounds(fp,body6,best,level);
    monoBounds(fp,body7,best,level);
    monoBounds(fp,body8,best,level);
    monoBounds(fp,body9,best,level);
    monoBounds(fp,body10,best,level);
    monoBounds(fp,body11,best,level);
    monoBounds(fp,body12,best,level);
    return lerp(colorA,colorB,level);
}
float4 main(float4 pos : SV_POSITION, float2 uv : TEXCOORD0) : SV_TARGET {
    float3 scene = Scene.SampleLevel(Linear, uv, 0).rgb;
    float2 fp = uv * resolution;
    float inUI = step(uiRect.x, fp.x) * step(fp.x, uiRect.x + uiRect.z) * step(uiRect.y, fp.y) * step(fp.y, uiRect.y + uiRect.w);
    float m = (1.0 - smoothstep(tolerance * 0.5, tolerance, distance(scene, keyColor))) * (1.0 - inUI);
    if (m > 0.001) {
        float t = time * speed;
        float2 p = fp / (120.0 * max(0.01, scale));
        int id = (int)(themeId + 0.5);
        float3 fill;
        if (id == 0) fill = flowFx(p, t);
        else if (id == 1) fill = galaxyFx(p, t);
        else if (id == 2) fill = plasmaFx(p, t);
        else if (id == 3) fill = auroraFx(p, t);
        else if (id == 4) fill = lavaFx(p, t);
        else if (id == 5) fill = matrixFx(p, t);
        else if (id == 6) fill = gridFx(p, t);
        else if (id == 7) fill = vaporFx(p, t);
        else fill = monoFx(fp);
        float3 behind = scene * (1.0 - m) + float3(0.04, 0.04, 0.06) * m;
        scene = lerp(behind, fill * intensity, m * fillAlpha);
    }
    return float4(saturate(scene), 1.0);
}]]

local Chams = { Brand="XoneScriptK", Name="XoneScriptKChams", Version="1.9" }
Chams.__index = Chams
local function theme(pattern,a,b,c) return { Pattern=pattern, A=a, B=b, C=c } end
Chams.Themes = {
    Mono=theme("Mono",white,rgb(0,0,0),white),
    Flow=theme("Flow",rgb(40,90,255),rgb(150,220,255),white),
    Galaxy=theme("Galaxy",rgb(80,40,190),rgb(220,90,230),white),
    Plasma=theme("Plasma",rgb(120,180,255),rgb(200,230,255),white),
    Aurora=theme("Aurora",rgb(40,255,170),rgb(120,90,255),white),
    Lava=theme("Lava",rgb(200,30,0),rgb(255,140,20),rgb(255,235,150)),
    Matrix=theme("Matrix",rgb(0,70,25),rgb(40,255,90),rgb(200,255,210)),
    Grid=theme("Grid",rgb(60,80,160),rgb(90,230,255),white),
    Vapor=theme("Vapor",rgb(255,110,200),rgb(80,230,255),white),
}
Chams.ThemeNames = {"Flow","Galaxy","Plasma","Aurora","Lava","Matrix","Grid","Vapor","Mono"}
-- VisibleCheck uses the renderer's scene depth. No screen-space geometry or part probes.
Chams.NativeVisibility=true
local DEFAULTS = {Theme="Mono",VisibleCheck=false,Outline=true,ThroughWalls=true,TeamCheck=false,
    MaxDistance=math.huge,SelfChams=false,SelfMode="Shader",UseShader=true}
local function resolve(value)
    local t = value
    if type(t)=="string" then t=Chams.Themes[t] end
    assert(type(t)=="table" and typeof(t.A)=="Color3", "XoneScriptK: invalid Chams theme: "..tostring(value))
    assert(PATTERNS[t.Pattern or "Plasma"]~=nil, "unknown Chams pattern")
    assert(typeof(t.B or t.A)=="Color3" and typeof(t.C or white)=="Color3", "theme.B / theme.C must be Color3")
    return t
end
function Chams.AddTheme(name, definition)
    assert(type(name)=="string" and name~="" and type(definition)=="table", "invalid theme definition")
    resolve(definition)
    if not Chams.Themes[name] then table.insert(Chams.ThemeNames,name) end
    Chams.Themes[name]=definition
end
local function limit(n,base,lo,hi)
    n=tonumber(n) or base
    if n~=n then n=base end
    return math.clamp(n,lo,hi)
end
local function settings(self)
    local o=self.Options
    local t=resolve(o.Theme or "Mono")
    self._theme=t
    self._a,self._b,self._c=t.A,t.B or t.A,t.C or white
    self._speed=limit(o.Speed or t.Speed,1,-10,10)
    self._scale=limit(o.Scale or t.Scale,1,0.05,20)
    self._opacity=limit(o.Opacity or t.Opacity,0.92,0,1)
    self._brightness=limit(o.Brightness or t.Brightness,1,0,5)
end
function Chams.new(options)
    local o=table.clone(DEFAULTS)
    for k,v in pairs(options or {}) do o[k]=v end
    local self=setmetatable({Options=o,_enabled=false,_highlights={},_edits={},_actors={},_targets={},
        _clock=0,_elapsed=0,_shaderReady=false,_mask={0,0,0,0},_uniforms={},_status="Off"},Chams)
    settings(self)
    return self
end
function Chams:IsShaderActive() return self._shaderReady end
function Chams:GetStatus() return self._status end
function Chams:_removeShader()
    local shader=self._shader
    self._shader=nil; self._rects=nil; self._shaderReady=false; self._uniforms={}
    if shader and not pcall(function() shader:Remove() end) then pcall(function() shader:Destroy() end) end
end
function Chams:_fallback(why)
    self:_removeShader()
    self._status="Fallback"
    if why then warn("[XoneScriptK] Chams: "..tostring(why).."; using animated Highlight") end
end
function Chams:_uniform(k,v)
    if self._uniforms[k]==v then return end
    if self._shader:Set(k,v)==false then error("Shader:Set failed: "..k) end
    self._uniforms[k]=v
end
local function writeUniforms(self)
    self:_uniform("themeId",PATTERNS[self._theme.Pattern or "Plasma"])
    self:_uniform("colorA",self._a); self:_uniform("colorB",self._b); self:_uniform("colorC",self._c)
    self:_uniform("speed",self._speed); self:_uniform("scale",self._scale)
    self:_uniform("fillAlpha",self._opacity); self:_uniform("intensity",self._brightness)
    self:_uniform("keyColor",KEY_COLOR); self:_uniform("tolerance",0.2); self:_uniform("uiRect",self._mask)
end
function Chams:_push()
    if not self._shaderReady then return end
    local ok,why=pcall(writeUniforms,self)
    if not ok then self:_fallback(why) end
end
local function needsShader(o)
    return o.UseShader~=false and (o.Others~=false or (o.SelfChams and o.SelfMode=="Shader"))
end
function Chams:_createShader()
    if not needsShader(self.Options) then self._status="Fallback"; return end
    local ok,shader=pcall(function() return Drawing.new("Shader") end)
    if not ok or not shader then self:_fallback("Drawing.Shader unavailable");return end
    self._shader=shader;self._status="Loading"
    task.spawn(function()
        if self._shader~=shader or not self._enabled then return end
        local made,err=pcall(function()
            shader.Vertex=VERTEX; shader.Pixel=PIXEL
            task.wait(0.3)
            if self._shader~=shader or not self._enabled then return end
            if shader:Create()==false then error("Shader:Create returned false") end
        end)
        if self._shader~=shader or not self._enabled then return end
        if made then
            self._shaderReady=true; self._status="Shader"; self:_push()
        else self:_fallback(err) end
        self:Refresh()
    end)
end
function Chams:SetMask(x,y,w,h)
    x,y,w,h=x or 0,y or 0,w or 0,h or 0
    local m=self._mask
    if m[1]==x and m[2]==y and m[3]==w and m[4]==h then return self end
    self._mask={x,y,w,h}
    if self._shaderReady then
        local ok,why=pcall(self._uniform,self,"uiRect",self._mask)
        if not ok then self:_fallback(why); self:Refresh() end
    end
    return self
end
-- Screen-space coordinates for the optional Mono shader only.
local Surface = {}
do
    local function bounds(model,cam)
        if not cam or not model.PrimaryPart and not model:FindFirstChildWhichIsA("BasePart") then return end
        local view=cam.ViewportSize
        if not view or view.X<=0 or view.Y<=0 then return end
        local cf,size=model:GetBoundingBox()
        local hx,hy,hz=size.X*.5,size.Y*.5,size.Z*.5
        local left,top,right,bottom=math.huge,math.huge,-math.huge,-math.huge
        for i=0,7 do
            local v=cf*Vector3.new(i%2==0 and -hx or hx,math.floor(i/2)%2==0 and -hy or hy,i<4 and -hz or hz)
            local p=cam:WorldToViewportPoint(v)
            if p.Z<=0.05 then return end
            left=math.min(left,p.X);top=math.min(top,p.Y)
            right=math.max(right,p.X);bottom=math.max(bottom,p.Y)
        end
        if right<=0 or bottom<=0 or left>=view.X or top>=view.Y or right-left<1 or bottom-top<1 then return end
        return left,top,right,bottom
    end
    Surface.bounds=bounds
    function Surface.fraction(model,part)
        local head=model:FindFirstChild("Head")
        local foot=model:FindFirstChild("LeftFoot") or model:FindFirstChild("Left Leg") or model:FindFirstChild("LeftLeg")
        if not head or not foot then return .5 end
        local high,low=head.Position.Y,foot.Position.Y
        if high<=low then return .5 end
        return math.clamp((high-part.Position.Y)/(high-low),0,1)
    end
    function Surface.ramp(val,brightness)
        local lum=math.clamp((1-val)*brightness,0,1)
        return Color3.new(lum,lum,lum)
    end
end

-- Reusable native silhouette handles, also used for the monochrome fallback.
local Native={}
local body={Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
    ["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true,
    LeftArm=true,RightArm=true,LeftLeg=true,RightLeg=true,
    LeftUpperArm=true,LeftLowerArm=true,LeftHand=true,RightUpperArm=true,RightLowerArm=true,RightHand=true,
    LeftUpperLeg=true,LeftLowerLeg=true,LeftFoot=true,RightUpperLeg=true,RightLowerLeg=true,RightFoot=true}
local function dim(part)
    return (part.Transparency or 0)>=0.99 or (part.LocalTransparencyModifier or 0)>=0.99
end
local function eligible(part)
    return part:IsA("BasePart") and body[part.Name]==true
end
local function detach(s)
    if s.added then s.added:Disconnect();s.added=nil end
    if s.removed then s.removed:Disconnect();s.removed=nil end
end
function Native.drop(self,player)
    local s=self._actors[player]
    if not s then return end
    detach(s)
    for _,slot in ipairs(s.pool) do slot.h:Destroy() end
    self._actors[player]=nil
end
local function rebuild(s)
    local parts=s.parts
    table.clear(parts);s.dirty=false
    for _,p in ipairs(s.char:GetChildren()) do
        if eligible(p) and #parts<16 then parts[#parts+1]=p end
    end
    s.root=s.char:FindFirstChild("HumanoidRootPart") or s.char:FindFirstChild("UpperTorso") or s.char:FindFirstChild("Torso") or parts[1]
    s.head=s.char:FindFirstChild("Head")
    s.foot=s.char:FindFirstChild("LeftFoot") or s.char:FindFirstChild("Left Leg") or s.char:FindFirstChild("LeftLeg")
end
function Native.state(self,player,char)
    local s=self._actors[player]
    if s and s.char~=char then Native.drop(self,player);s=nil end
    if not s then
        s={char=char,player=player,parts={},pool={},used=0,dirty=true}
        local function dirty()s.dirty=true end
        s.added=char.ChildAdded:Connect(dirty);s.removed=char.ChildRemoved:Connect(dirty)
        self._actors[player]=s
    end
    if s.dirty then rebuild(s) end
    return s
end
function Native.onScreen(s,cam)
    if not (s.root and s.root.Parent and cam) then return false end
    local v=cam.ViewportSize
    if not v or v.X<1 or v.Y<1 then return false end
    local p=cam:WorldToViewportPoint(s.root.Position)
    if p.Z<=0.05 then return false end
    local margin=math.clamp(4*v.Y/p.Z,6,v.Y)
    return p.X>=-margin and p.Y>=-margin and p.X<=v.X+margin and p.Y<=v.Y+margin
end
function Native.finish(s,count)
    for i=count+1,s.used do
        local h=s.pool[i].h
        h.Enabled=false;h.Adornee=nil
        -- Disabled Highlights still occupy renderer slots. Unparent idle instances.
        h.Parent=nil
    end
    s.used=count
end
local function draw(self,s,i,part,depth,color,alpha,edge,edgeAlpha)
    local entry=s.pool[i]
    if not entry then
        local h=Instance.new("Highlight")
        h.Name="XoneScriptKChams_Highlight";h.Enabled=false
        entry={h=h};s.pool[i]=entry
    end
    local h=entry.h
    if h.Adornee~=part then h.Adornee=part end
    if entry.depth~=depth then h.DepthMode=depth;entry.depth=depth end
    if entry.color~=color then h.FillColor=color;entry.color=color end
    if entry.alpha~=alpha then h.FillTransparency=alpha;entry.alpha=alpha end
    if entry.edge~=edge then h.OutlineColor=edge;entry.edge=edge end
    if entry.fade~=edgeAlpha then h.OutlineTransparency=edgeAlpha;entry.fade=edgeAlpha end
    if not h.Parent then h.Parent=self._folder end
    if not h.Enabled then h.Enabled=true end
    return h
end
local function shade(self,s,part)
    local a,b=s.head,s.foot
    if not a or not b then return self._gray[16] end
    local span=a.Position.Y-b.Position.Y
    if span<.01 then return self._gray[16] end
    local t=math.clamp((a.Position.Y-part.Position.Y)/span,0,1)
    return self._gray[math.floor(t*32+.5)]
end
function Native.palette(self)
    if self._gray and self._lastLight==self._brightness then return end
    self._lastLight=self._brightness
    local g={}
    for i=0,32 do g[i]=Surface.ramp(i/32,self._brightness) end
    self._gray=g
end
function Native.render(self,s,depth,flat)
    local player=s.player
    local mono=self._theme.Pattern=="Mono"
    local shaded=self._shaderReady and self._opacity>0 and (not mono or s.hasRect)
    local alpha=shaded and 0 or 1-self._opacity*(mono and 1 or 0.75)
    local color=shaded and KEY_COLOR or flat
    local edge=self.Options.Outline and 0.3 or 1
    self._highlights[player]=nil
    if shaded or not mono or self._opacity<=0 or #s.parts==0 then
        self._highlights[player]=draw(self,s,1,s.char,depth,color,alpha,self._c,edge)
        Native.finish(s,1);return
    end
    -- The non-shader monochrome fallback uses real part silhouettes. No internal
    -- outlines on neighbouring parts; those would look like a tile grid.
    local n=0
    for i,p in ipairs(s.parts) do
        if p.Parent==s.char and not dim(p) then
            n+=1
            local tint=mono and not shaded and shade(self,s,p) or color
            draw(self,s,n,p,depth,tint,alpha,self._c,1)
        end
    end
    Native.finish(s,n)
end
function Native.forget(self,player)
    self._highlights[player]=nil
    Native.drop(self,player)
end


local materials = {ForceField=Enum.Material.ForceField,Neon=Enum.Material.Neon,
    Glass=Enum.Material.Glass,SmoothPlastic=Enum.Material.SmoothPlastic}
Chams.Materials={"Shader","ForceField","Neon","Glass","SmoothPlastic"}
local function revert(part,old)
    pcall(function()
        if part.Material==old.appliedMaterial then part.Material=old.material end
        if part.Color==old.appliedColor then part.Color=old.color end
    end)
end
local function clearMat(self,player)
    local state=self._edits[player]
    if not state then return end
    if state.added then state.added:Disconnect();state.removed:Disconnect() end
    for part,old in pairs(state.parts) do revert(part,old) end
    self._edits[player]=nil
end
function Chams:_remove(player)
    if player==lp then clearMat(self,lp) end
    Native.forget(self,player)
end
local function applicable(p)
    return p:IsA("BasePart") and p.Name~="HumanoidRootPart" and not p:GetAttribute("XoneScriptKESP_MeshCham")
end
local function updateSelf(self,model,material)
    if not lp or lp.Character~=model then return end
    local player=lp
    local state=self._edits[player]
    if state and state.model~=model then clearMat(self,player);state=nil end
    if not state then
        state={parts={},model=model,dirty=true};self._edits[player]=state
        local function changed() state.dirty=true end
        state.added=model.DescendantAdded:Connect(changed)
        state.removed=model.DescendantRemoving:Connect(changed)
    end
    if state.dirty or not state.nextScan or self._clock>=state.nextScan then
        state.list=model:GetDescendants();state.dirty=false;state.nextScan=self._clock+0.5
    end
    for part,old in pairs(state.parts) do
        if not part:IsDescendantOf(model) then revert(part,old);state.parts[part]=nil end
    end
    for _,part in ipairs(state.list) do
        if applicable(part) and part:IsDescendantOf(model) then
            local old=state.parts[part]
            if not old then
                old={material=part.Material,color=part.Color};state.parts[part]=old
            else
                if part.Material~=old.appliedMaterial then old.material=part.Material end
                if part.Color~=old.appliedColor then old.color=part.Color end
            end
            local color=self._theme.Pattern=="Mono" and Surface.ramp(Surface.fraction(model,part),self._brightness) or self._a
            if part.Material~=material then part.Material=material end
            if part.Color~=color then part.Color=color end
            old.appliedColor=part.Color;old.appliedMaterial=part.Material
        end
    end
end
local function pushRects(self,targets)
    if self._theme.Pattern~="Mono" or not self._shaderReady then return end
    local cam=Workspace.CurrentCamera
    local n=0
    for _,p in ipairs(targets) do
        p.hasRect=false
        if n<12 and cam then
            local l,t,r,b=Surface.bounds(p.char,cam)
            if l then
                n+=1
                local name="body"..n
                local prev=self._uniforms[name]
                local x,y,w,h=math.floor(l),math.floor(t),math.ceil(r-l),math.ceil(b-t)
                if not prev or x~=prev[1] or y~=prev[2] or w~=prev[3] or h~=prev[4] then
                    self:_uniform(name,{x,y,w,h})
                end
                p.hasRect=true
            end
        end
    end
    for i=n+1,(self._rects or 12) do self:_uniform("body"..i,{0,0,0,0}) end
    self._rects=n
end
function Chams:_shouldShow(player,char)
    local o=self.Options
    if player==lp then return o.SelfChams end
    return Chams.AllowsOther(o,player,char)
end
function Chams.AllowsOther(o,player,char)
    if o.Others==false then return false end
    if o.TeamCheck and player.Team~=nil and player.Team==lp.Team then return false end
    if o.Filter then
        local ok,visible=pcall(o.Filter,player)
        if not ok or not visible then return false end
    end
    local distance=tonumber(o.MaxDistance) or math.huge
    if distance<math.huge then
        local root,cam=char:FindFirstChild("HumanoidRootPart"),Workspace.CurrentCamera
        if not (root and cam) or (root.Position-cam.CFrame.Position).Magnitude>distance then return false end
    end
    return true
end
local function pulse(a,b,t,speed,brightness)
    local color=a:Lerp(b,(math.sin(t*speed*2)+1)*0.5)
    if brightness==1 then return color end
    return Color3.new(math.min(color.R*brightness,1),math.min(color.G*brightness,1),math.min(color.B*brightness,1))
end
function Chams.PreviewColor(o,clock,model,part)
    local t=resolve(o.Theme or "Mono")
    if t.Pattern=="Mono" then
        return Surface.ramp(model and part and Surface.fraction(model,part) or 0.5,limit(o.Brightness or t.Brightness,1,0,5))
    end
    return pulse(t.A,t.B or t.A,clock,limit(o.Speed or t.Speed,1,-10,10),limit(o.Brightness or t.Brightness,1,0,5))
end
function Chams:Refresh()
    if not self._enabled then return self end
    local o=self.Options
    local cam=Workspace.CurrentCamera
    local flat=pulse(self._a,self._b,self._clock,self._speed,self._brightness)
    local normalDepth=o.ThroughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    local otherDepth=o.VisibleCheck and Enum.HighlightDepthMode.Occluded or normalDepth
    local targets=self._targets
    table.clear(targets)
    local selfMaterial=o.SelfChams and materials[o.SelfMode] or nil
    if not selfMaterial then clearMat(self,lp) end
    if self._theme.Pattern=="Mono" then Native.palette(self) end
    local roster=Players:GetPlayers()
    for _,player in ipairs(roster) do
        local char=player.Character
        local cached=self._actors[player]
        local hum=cached and not cached.dirty and cached.char==char and cached.hum
        if not hum and char then hum=char:FindFirstChildOfClass("Humanoid") end
        if not (char and char.Parent and (not hum or hum.Health>0) and self:_shouldShow(player,char)) then
            self:_remove(player)
        elseif player==lp and selfMaterial then
            Native.forget(self,player)
            updateSelf(self,char,selfMaterial)
        else
            local s=Native.state(self,player,char)
            s.hum=hum
            if player~=lp and not Native.onScreen(s,cam) then
                Native.finish(s,0);self._highlights[player]=nil
            else
                targets[#targets+1]=s
            end
        end
    end
    if self._shaderReady and self._theme.Pattern=="Mono" then
        local ok,err=pcall(pushRects,self,targets)
        if not ok then self:_fallback(err) end
    end
    for _,s in ipairs(targets) do
        Native.render(self,s,s.player==lp and normalDepth or otherDepth,flat)
    end
    return self
end
function Chams:Enable()
    if self._enabled then return self end
    self._enabled=true
    local folder=Instance.new("Folder")
    folder.Name="XoneScriptKChams"; folder.Parent=self.Options.Parent or Workspace
    self._folder=folder
    self._heartbeat=RunService.Heartbeat:Connect(function(dt)
        self._clock+=dt; self._elapsed+=dt
        local step=1/30
        if self._elapsed>=step then self._elapsed=self._elapsed%step; self:Refresh() end
    end)
    self._removing=Players.PlayerRemoving:Connect(function(player) self:_remove(player) end)
    self:_createShader()
    return self:Refresh()
end
function Chams:Disable()
    if not self._enabled then return self end
    self._enabled=false
    self._heartbeat:Disconnect(); self._removing:Disconnect()
    self._heartbeat=nil; self._removing=nil
    for player in pairs(self._actors) do Native.drop(self,player) end
    table.clear(self._highlights);clearMat(self,lp)
    table.clear(self._targets)
    self:_removeShader()
    self._folder:Destroy(); self._folder=nil; self._status="Off"
    return self
end
function Chams:Toggle()
    if self._enabled then return self:Disable() end
    return self:Enable()
end
function Chams:Configure(options)
    local o=table.clone(DEFAULTS)
    for k,v in pairs(options) do o[k]=v end
    resolve(o.Theme)
    local restart=self._enabled and needsShader(self.Options)~=needsShader(o)
    self.Options=o;settings(self)
    if self._enabled then
        if restart then self:_removeShader(); self:_createShader() end
        if self._folder.Parent~=(o.Parent or Workspace) then self._folder.Parent=o.Parent or Workspace end
        self:_push();self:Refresh()
    end
    return self
end
function Chams:Set(key,value)
    local options=table.clone(self.Options); options[key]=value
    return self:Configure(options)
end
function Chams:SetTheme(value) return self:Set("Theme",value) end
Chams.Destroy=Chams.Disable
return Chams
end)()

-- One shader pass for the whole scene, never one shader per character.
XoneScriptKESP.Chams = XoneScriptKChams
local ShaderBridge = {}
do
    local instance,window,library,mask
    ShaderBridge.active=false
    local lastOptions,lastUseOthers,lastVersion,lastType,lastVisible
    local function differs(opts,old)
        for k,v in pairs(opts) do if old[k]~=v then return true end end
        for k in pairs(old) do if opts[k]==nil then return true end end
        return false
    end
    local function updateMask(initial)
        if not instance or (not initial and not instance:IsShaderActive()) then return end
        if mask then
            instance:SetMask(mask[1],mask[2],mask[3],mask[4])
            return
        end
        local outer=window and window.Outer
        if outer and outer.Parent and outer.Visible and (not library or library:IsEffectivelyVisible(outer)) then
            local p,s=outer.AbsolutePosition,outer.AbsoluteSize
            instance:SetMask(math.floor(p.X),math.floor(p.Y),math.ceil(s.X),math.ceil(s.Y))
        else
            instance:SetMask(0,0,0,0)
        end
    end
    function ShaderBridge.stop()
        ShaderBridge.active=false
        if instance then instance:Disable();instance=nil end
        lastOptions,lastUseOthers,lastVersion=nil,nil,nil
    end
    function ShaderBridge.reset()
        ShaderBridge.stop();window,library,mask=nil,nil,nil
    end
    function ShaderBridge.sync()
        local c=ESPConfig.Chams
        local o=c and c.Shader
        local useOthers=ESPConfig.Players~=false
        if not (ScreenGui and ESPConfig.Enabled and c and c.Enabled and o and c.Type=="Shader" and (useOthers or o.SelfChams)) then
            if instance then ShaderBridge.stop() end
            return
        end
        if not instance or o~=lastOptions or useOthers~=lastUseOthers or lastVersion~=_configVersion or lastType~=c.Type or lastVisible~=o.VisibleCheck then
            local opts=table.clone(o);opts.Others=useOthers
            lastType,lastVisible=c.Type,o.VisibleCheck
            if instance then
                -- Fill, text and bone sliders also call InvalidateCache. Don't re-run
                -- an expensive Chams refresh unless the Chams settings changed.
                if differs(opts,instance.Options) or type(opts.Theme)=="table" then instance:Configure(opts) end
            else
                instance=XoneScriptKChams.new(opts)
                ShaderBridge.active=true
                updateMask(true)
                instance:Enable()
            end
            lastVersion,lastOptions,lastUseOthers=_configVersion,o,useOthers
        end
        updateMask()
    end
    function XoneScriptKESP:BindChamsWindow(host,ui)
        window,library=host,ui
        updateMask()
        return self
    end
    function XoneScriptKESP:SetMask(x,y,width,height)
        mask=x~=nil and {x,y,width,height} or nil
        updateMask()
        return self
    end
    function XoneScriptKESP:IsShaderActive()
        return instance~=nil and instance:IsShaderActive()
    end
    function XoneScriptKESP:GetChamsStatus()
        local c=ESPConfig.Chams
        if not ScreenGui or not ESPConfig.Enabled or not c.Enabled then return "Off" end
        if c.Type~="Shader" then return c.Type end
        return instance and instance:GetStatus() or "Off"
    end
    function XoneScriptKESP:SetChamsTheme(value)
        if type(value)=="string" then assert(XoneScriptKChams.Themes[value],"Unknown Chams theme") end
        XoneScriptKChams.PreviewColor({Theme=value},0)
        ESPConfig.Chams.Shader.Theme=value
        self:InvalidateCache()
        return self
    end
end

-- Menu preview: use only the cloned ViewportFrame model. Never paint a solid square
-- over the viewport or run an extra full-screen shader just for the menu.
local PreviewChams = {}
do
    function PreviewChams.restore(p)
        if not p.ChamParts then return end
        for part,old in pairs(p.ChamParts) do
            if part.Parent then part.Color=old[1];part.Material=old[2] end
        end
        p.ChamParts=nil;p.ChamModel=nil;p.ChamLast=nil;p.StaticTint=nil
    end
    function PreviewChams.step(p,v,now,force)
        local c=ESPConfig.Chams
        local active=c and c.Enabled and c.Shader
        if not active then PreviewChams.restore(p);return end
        if p.OldPanel then p.OldPanel.Visible=false end
        if not force and p.ChamLast and now-p.ChamLast<1/18 then return end
        local model=v:FindFirstChildOfClass("Model")
        if p.ChamModel~=model then PreviewChams.restore(p) end
        if not model or model.Parent~=v then return end
        p.ChamLast=now
        if not p.ChamParts then
            p.ChamModel=model;p.ChamParts={}
            for _,part in ipairs(model:GetDescendants()) do
                if part:IsA("BasePart") and part.Name~="HumanoidRootPart" then
                    p.ChamParts[part]={part.Color,part.Material}
                end
            end
        end
        local o=c.Shader
        local other=c.Type~="Shader" and c[c.Type]
        if not force and (other or o.Theme=="Mono") and p.StaticTint then return end
        p.StaticTint=other or o.Theme=="Mono"
        local mat=Enum.Material.SmoothPlastic
        local alpha=math.clamp(tonumber(o.Opacity) or 0.92,0,1)
        if other then
            alpha=1-(other.FillTransparency or other.Transparency or 0)
            if alpha<=0 then PreviewChams.restore(p);return end
        end
        for part,original in pairs(p.ChamParts) do
            if part.Parent and original[1] then
                local tint=other and (other.FillColor or other.Color) or XoneScriptKChams.PreviewColor(o,now,model,part)
                part.Color=original[1]:Lerp(tint,alpha)
                part.Material=alpha>0 and mat or original[2]
            end
        end
    end
end

-- XoneScriptK · BoxFill motion. The sweep alone is clipped; labels and bones are not.
local FillFX = {}
do
	local white, zero = Color3.fromRGB(255,255,255), Vector2.new(0,0)
	local function makeBand(obj)
		local clip = Instance.new("Frame")
		clip.Name = "XoneScriptK_SweepClip"
		clip.BackgroundTransparency, clip.BorderSizePixel = 1, 0
		clip.ClipsDescendants, clip.ZIndex = true, 0
		clip.Size = UDim2.new(1,0,1,0)
		clip.Parent = obj.BoxFill
		local band = Instance.new("Frame")
		band.Name = "Sweep"
		band.Size = UDim2.new(0.38,0,1,0)
		band.BorderSizePixel, band.BackgroundColor3, band.ZIndex = 0, white, 0
		local feather = Instance.new("UIGradient")
		feather.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(0.5,0.72),
			NumberSequenceKeypoint.new(1,1),
		})
		feather.Parent, band.Parent = band, clip
		obj.Clip, obj.Sweep = clip, band
		return band
	end

	function FillFX.hide(obj)
		if obj.Clip then obj.Clip.Visible=false end
		if obj.BoxFillGradient then obj.BoxFillGradient.Offset=zero end
		if obj.PreviewFill then obj.BoxFill.BackgroundTransparency=1
		else obj.BoxFill.Visible=false end
	end

	local function stops(obj, gradient, force)
		local a,b,c = GetCfg("BoxFill.Gradient.Color1"), GetCfg("BoxFill.Gradient.Color2"), GetCfg("BoxFill.Gradient.Color3")
		if a ~= obj.FillA or b ~= obj.FillB or c ~= obj.FillC then
			obj.FillA,obj.FillB,obj.FillC=a,b,c
			obj.FillColors=ColorSequence.new({ColorSequenceKeypoint.new(0,a),
				ColorSequenceKeypoint.new(0.5,b),ColorSequenceKeypoint.new(1,c)})
			gradient.Color=obj.FillColors
		elseif force then gradient.Color=obj.FillColors end
		local hi,mid,lo=GetCfg("BoxFill.Gradient.Alpha1") or 0.1,GetCfg("BoxFill.Gradient.Alpha2") or 0.3,GetCfg("BoxFill.Gradient.Alpha3") or 0.5
		if hi~=obj.Hi or mid~=obj.Mid or lo~=obj.Lo then
			obj.Hi,obj.Mid,obj.Lo=hi,mid,lo
			obj.FillStops=NumberSequence.new({NumberSequenceKeypoint.new(0,hi),
				NumberSequenceKeypoint.new(0.5,mid),NumberSequenceKeypoint.new(1,lo)})
			gradient.Transparency=obj.FillStops
		elseif force then gradient.Transparency=obj.FillStops end
	end

	function FillFX.render(obj,now,width,height,force)
		local fill,grad = obj.BoxFill,obj.BoxFillGradient
		if not (GetCfg("Boxes") and GetCfg("BoxFill.Enabled")) then
			if obj.Filling or (obj.PreviewFill and force) then FillFX.hide(obj) end
			obj.Filling=false
			return
		end
		local refresh=force or not obj.Filling or obj.FillVersion~=_configVersion or obj.FillCfg~=_currentConfigOverride
        obj.FillVersion=_configVersion;obj.FillCfg=_currentConfigOverride;obj.Filling=true
        if refresh and not obj.PreviewFill then fill.Visible=true end
		local mode=GetCfg("BoxFill.Gradient.Mode")
		local dir=GetCfg("BoxFill.Gradient.Direction")=="Left" and -1 or 1
		local speed=math.clamp(tonumber(GetCfg("BoxFill.Gradient.AnimSpeed")) or 1,0.2,3)
		local opacity=math.clamp(tonumber(GetCfg("BoxFill.Opacity")) or 1,0,1)
		local t=now*speed
		local sweep=mode=="Flow" or mode=="Both"
		if GetCfg("BoxFill.Gradient.Enabled") then
            if refresh then
                fill.BackgroundTransparency=1-opacity;fill.BackgroundColor3=white;grad.Enabled=true
                stops(obj,grad,force)
            end
			local angle=GetCfg("BoxFill.Gradient.Rotation") or 90
			if mode=="Rotate" or mode=="Both" then
				angle=(angle+t*70*dir)%360
			elseif mode==nil and GetCfg("BoxFill.Gradient.Animated") then
				-- Pre-1.3 Speed is degrees / second, not a multiplier.
				angle=(angle+now*(GetCfg("BoxFill.Gradient.Speed") or 125)*dir)%360
			end
            if refresh or grad.Rotation~=angle then grad.Rotation=angle end
            if sweep then grad.Offset=Vector2.new(math.sin(t*1.6)*0.35*dir,0) elseif refresh then grad.Offset=zero end
		else
            if refresh then
                grad.Enabled=false;grad.Offset=zero;grad.Rotation=0
                fill.BackgroundColor3=GetCfg("BoxFill.Color")
            end
            local fade=math.clamp(1-math.min(width,height)/60,0,.45)
            if refresh or obj.StaticFade~=fade then
                obj.StaticFade=fade
                fill.BackgroundTransparency=1-(1-math.max(0,GetCfg("BoxFill.Transparency")-fade))*opacity
            end
		end
		if sweep and opacity>0 then
			local band=obj.Sweep or makeBand(obj)
			local phase=(t*0.55)%1
			if dir<0 then phase=1-phase end
			band.Position=UDim2.new(-0.38+phase*1.38,0,0,0)
			if refresh then band.BackgroundTransparency=1-opacity;obj.Clip.Visible=true end
        elseif obj.Clip and obj.Clip.Visible then obj.Clip.Visible=false end
	end
end

-- XoneScriptK · R15 and R6 line renderer. Each joint is evaluated once per draw.
local Bones = {}
do
	-- Node: part name, local height as a fraction of the half-height, parent node.
	local r15={
		{"UpperTorso",0}, {"Head",0,1}, {"LowerTorso",0,1},
		{"LeftUpperArm",0,1}, {"LeftLowerArm",0,4}, {"LeftHand",0,5},
		{"RightUpperArm",0,1}, {"RightLowerArm",0,7}, {"RightHand",0,8},
		{"LeftUpperLeg",0,3}, {"LeftLowerLeg",0,10}, {"LeftFoot",0,11},
		{"RightUpperLeg",0,3}, {"RightLowerLeg",0,13}, {"RightFoot",0,14},
	}
	local r6={
		{"Torso",1}, {"Head",0,1}, {"Torso",-1,1}, {"Torso",0.5},
		{"Left Arm",0.5,4,"LeftArm"}, {"Left Arm",-1,5,"LeftArm"},
		{"Right Arm",0.5,4,"RightArm"}, {"Right Arm",-1,7,"RightArm"},
		{"Left Leg",1,3,"LeftLeg"}, {"Left Leg",-1,9,"LeftLeg"},
		{"Right Leg",1,3,"RightLeg"}, {"Right Leg",-1,11,"RightLeg"},
	}
	local center=Vector2.new(0.5,0.5)
	local function stroke(parent,index,border)
		local f=Instance.new("Frame")
		f.Name=(border and "BoneEdge_" or "Bone_")..index
		f.AnchorPoint=center; f.BorderSizePixel=0; f.Visible=false
		f.ZIndex=border and 3 or 4
		f.Parent=parent
		return f
	end
	local function trim(obj,n)
		for i=n+1,(obj.ActiveBones or 0) do
			obj.Bones[i].Visible=false
			if obj.BoneOutlines[i] then obj.BoneOutlines[i].Visible=false end
		end
		obj.ActiveBones=n
	end
	function Bones.hide(obj) if obj.ActiveBones and obj.ActiveBones>0 then trim(obj,0) end end
	function Bones.destroy(obj)
		if not obj.Bones then return end
		for _,f in pairs(obj.Bones) do f:Destroy() end
		for _,f in pairs(obj.BoneOutlines) do f:Destroy() end
		obj.Bones=nil; obj.BoneOutlines=nil; obj.ActiveBones=0;obj.Drawn=nil;obj.RigModel=nil;obj.Parts=nil;obj.Rig=nil
	end
	-- Clip partial lines at the viewport instead of stretching them across its edges.
	local function clipAxis(p,d,maxCoord,u,v)
		if math.abs(d)<1e-6 then
			if p<0 or p>maxCoord then return 1,0 end
			return u,v
		end
		local a,b=-p/d,(maxCoord-p)/d
		return math.max(u,math.min(a,b)), math.min(v,math.max(a,b))
	end
	local function segment(obj,index,a,b,w,h,originX,originY,thickness,color,outline,edge)
		local dx,dy=b.X-a.X,b.Y-a.Y
		local u,v=clipAxis(a.X,dx,w,0,1)
		if u>=v then return false end
		u,v=clipAxis(a.Y,dy,h,u,v)
		if u>=v then return false end
		local len=math.sqrt(dx*dx+dy*dy)*(v-u)
		if not (len>=0.5 and len<math.huge) then return false end
		local t=(u+v)*0.5
        local mx,my=originX+a.X+t*dx,originY+a.Y+t*dy
        local slot=obj.Drawn[index]
        if not slot then slot={};obj.Drawn[index]=slot end
        local old=slot.length
        local moved=not old or math.abs(slot.x-mx)>=.125 or math.abs(slot.y-my)>=.125
        local sized=not old or math.abs(old-len)>=.125 or slot.thickness~=thickness
        local turned=not old or math.abs(slot.dx-dx)>.035 or math.abs(slot.dy-dy)>.035
        local show=index>(obj.ActiveBones or 0)
        if not (moved or sized or turned or show or slot.ink~=color or slot.outline~=outline or slot.edge~=edge) then return true end
        local line=obj.Bones[index] or stroke(obj.Container,index,false);obj.Bones[index]=line
        if moved then slot.x,slot.y=mx,my;line.Position=UDim2.fromOffset(mx,my) end
        if sized then slot.length=len;slot.thickness=thickness;line.Size=UDim2.fromOffset(len+thickness,thickness) end
        if turned then
            slot.dx,slot.dy=dx,dy
            local angle=math.deg(math.atan2(dy,dx))
            turned=not slot.angle or math.abs(slot.angle-angle)>=.02
            if turned then line.Rotation=angle;slot.angle=angle end
        end
        if slot.ink~=color then line.BackgroundColor3=color;slot.ink=color end
        if show then line.Visible=true end
        local border=obj.BoneOutlines[index]
        if outline then
            local init=not slot.outline
            border=border or stroke(obj.Container,index,true);obj.BoneOutlines[index]=border
            if moved or init then border.Position=line.Position end
            if sized or init then border.Size=UDim2.fromOffset(slot.length+thickness+2,thickness+2) end
            if turned or init then border.Rotation=line.Rotation end
            if slot.edge~=edge or init then border.BackgroundColor3=edge end
            if init or show then border.Visible=true end
        elseif slot.outline and border then border.Visible=false end
        slot.edge,slot.outline=edge,outline
		return true
	end

	function Bones.render(obj,model,camera,viewport,scale)
		if not (GetCfg("Skeleton.Enabled") and model and camera and model:IsA("Model")) then
			Bones.hide(obj); return
		end
		local rig=obj.Rig
        if obj.RigModel~=model or obj.DirtyRig or not rig then
            rig=model:FindFirstChild("UpperTorso") and r15 or (model:FindFirstChild("Torso") and r6)
            obj.RigModel=model;obj.Rig=rig;obj.DirtyRig=false
            obj.Parts=obj.Parts or {};table.clear(obj.Parts)
            if rig then
                for i,node in ipairs(rig) do
                    local p=model:FindFirstChild(node[1])
                    if not p and node[4] then p=model:FindFirstChild(node[4]) end
                    if p and p:IsA("BasePart") then obj.Parts[i]=p end
                end
            end
        end
		if not rig then Bones.hide(obj);return end
		local w,h,ox,oy,focal
		if viewport then
			local v=viewport.AbsoluteSize
			w,h=v.X/scale,v.Y/scale
			local offset=viewport.AbsolutePosition-obj.Container.AbsolutePosition
			ox,oy=offset.X/scale,offset.Y/scale
			focal=0.5*h/math.tan(math.rad(camera.FieldOfView)*0.5)
		else
			local v=camera.ViewportSize
			w,h,ox,oy=v.X,v.Y,0,0
		end
		if w<1 or h<1 then Bones.hide(obj);return end
		if not obj.Bones then obj.Bones={};obj.BoneOutlines={};obj.Joints={};obj.Drawn={} end
		local joints=obj.Joints
		local color,edge=GetCfg("Skeleton.Color"),GetCfg("Skeleton.OutlineColor")
		local outline=GetCfg("Skeleton.Outline")==true
		local thick=math.clamp(tonumber(GetCfg("Skeleton.Thickness")) or 1,1,5)
		local count=0
		for i,node in ipairs(rig) do
			local p=obj.Parts[i]
            if not p or p.Parent~=model then obj.DirtyRig=true;p=nil end
            local point
            if p then
				local world=p.Position
				if node[2]~=0 then world=p.CFrame*Vector3.new(0,node[2]*p.Size.Y*0.5,0) end
				if viewport then
					-- ViewportFrame cameras are not Workspace.CurrentCamera. Use the actual UI rectangle.
					local localPos=camera.CFrame:PointToObjectSpace(world)
					if localPos.Z < -0.05 then
						local k=focal/-localPos.Z
						point=Vector2.new(w*0.5+localPos.X*k,h*0.5-localPos.Y*k)
					end
				else
					local screen=camera:WorldToViewportPoint(world)
					if screen.Z>0.05 then point=Vector2.new(screen.X,screen.Y) end
				end
			end
			joints[i]=point
			local prev=node[3] and joints[node[3]]
			if prev and point and segment(obj,count+1,prev,point,w,h,ox,oy,thick,color,outline,edge) then
				count=count+1
			end
		end
		trim(obj,count)
	end
end

-- XoneScriptK Text FX. Color 1 uses TextColor / Distance.Color, even for old configs.
-- Only the gradient moves; the label, its RichText and the stroke remain stationary.
local TextFX = {}
do
	local white = Color3.fromRGB(255,255,255)
	local zero = Vector2.new(0,0)
	local preview

	local function attach(label, stroke)
		local state = { Label=label, Stroke=stroke }
		local grad = Instance.new("UIGradient")
		grad.Name = "XoneScriptKTextFX"
		grad.Enabled = false
		grad.Parent = label
		state.Gradient = grad
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		return state
	end

	local function edge(state, style, color)
		if style == state.Style and color == state.Edge then return end
		local stroke = state.Stroke
		local hidden, soft = style == "None", style == "Blur"
		stroke.Color = color
		stroke.Thickness = soft and 2.5 or 1
		stroke.Transparency = hidden and 1 or (soft and 0.55 or (style == "Full" and 0 or 0.15))
		stroke.Enabled = not hidden
		state.Style, state.Edge = style, color
	end

	local function paint(state, first, second, use, mode, phase)
		local label, grad = state.Label, state.Gradient
		local base = use and white or first
		if label.TextColor3 ~= base then label.TextColor3 = base end
		if use and (first ~= state.A or second ~= state.B) then
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, first), ColorSequenceKeypoint.new(1, second),
			})
			state.A, state.B = first, second
		end
		if grad.Enabled ~= use then grad.Enabled = use end
		local flow = use and (mode == "Flow" or mode == "Both")
		local spin = use and (mode == "Rotate" or mode == "Both")
		if flow then
			grad.Offset = Vector2.new(math.sin(phase * 2.2) * 0.42, 0)
		elseif state.Flow ~= false then grad.Offset = zero end
		if spin then
			grad.Rotation = (phase * 80) % 360
		elseif state.Spin ~= false then grad.Rotation = 0 end
		state.Flow, state.Spin = flow, spin
	end

	function TextFX.draw(pair, now, nameOn, distOn, style, color)
		if not (nameOn or distOn or pair.NameFX or pair.DistFX) then return end
		local phase = now * math.clamp(tonumber(GetCfg("TextGradientSpeed")) or 1, 0.2, 3)
		if nameOn then
			local fx = pair.NameFX or attach(pair.Text, labelStrokeMap[pair.Text])
			pair.NameFX = fx
			edge(fx, style, color)
			local first = GetCfg("TextColor")
			paint(fx, first, GetCfg("NameGradient.Color2") or first,
				GetCfg("NameGradient.Enabled") == true, GetCfg("NameGradient.Mode"), phase)
		elseif pair.NameFX then
			paint(pair.NameFX, GetCfg("TextColor"), nil, false, nil, 0)
		end
		if distOn then
			local fx = pair.DistFX or attach(pair.DistanceText, labelStrokeMap[pair.DistanceText])
			pair.DistFX = fx
			local distStyle = GetCfg("Distance.OutlineStyle")
			if not distStyle or distStyle == "Inherit" then distStyle = style end
			edge(fx, distStyle, color)
			local first = GetCfg("Distance.Color")
			paint(fx, first, GetCfg("Distance.Gradient.Color2") or first,
				GetCfg("Distance.Gradient.Enabled") == true, GetCfg("Distance.Gradient.Mode"), phase)
		elseif pair.DistFX then
			paint(pair.DistFX, GetCfg("Distance.Color"), nil, false, nil, 0)
		end
	end

	-- Optional adapter for the stock XoneScriptK PC/PE preview. No extra frame connections.
	local function previewState(label, stroke)
		local old = {ApplyStrokeMode=stroke.ApplyStrokeMode, LineJoinMode=stroke.LineJoinMode,
			Enabled=stroke.Enabled, Color=stroke.Color, Thickness=stroke.Thickness, Transparency=stroke.Transparency}
		local fx = attach(label, stroke)
		fx.SavedStroke, fx.Size, fx.TextColor = old, label.TextSize, label.TextColor3
		return fx
	end
	local function restore(fx)
		if fx.Gradient.Parent then fx.Gradient:Destroy() end
		if fx.Stroke.Parent then
			for k,v in pairs(fx.SavedStroke) do fx.Stroke[k]=v end
		end
		if fx.Label.Parent then fx.Label.TextSize=fx.Size; fx.Label.TextColor3=fx.TextColor end
	end
	function TextFX.unbind()
        TextFX.hasView=false
		if not preview then return end
		PreviewChams.restore(preview)
		restore(preview.NameFX); restore(preview.DistFX)
		if preview.BoxObject and preview.BoxObject.Layer.Parent then preview.BoxObject.Layer:Destroy() end
		if preview.PreviewGlow and preview.PreviewGlow.Parent then preview.PreviewGlow.ZIndex=preview.GlowZ end
		Bones.destroy(preview)
		if preview.Clip then preview.Clip:Destroy() end
		if preview.Root.Parent and preview.BoxFillGradient and preview.BoxFillGradient.Parent then
			preview.Root.BackgroundColor3=preview.OriginalColor
			preview.BoxFillGradient.Enabled=true
			preview.BoxFillGradient.Offset=Vector2.new(0,0)
			if preview.View.Update and not preview.View.Destroyed then preview.View:Update() end
		end
		preview = nil
	end
	function TextFX.previewStep(now, force)
		local p = preview
		if not p then return end
		if not (p.Root.Parent and p.Text.Parent and p.DistanceText.Parent) then TextFX.unbind(); return end
		if not force and (not p.View.Settings.Enabled or not p.Root.Visible or (p.UI and not p.UI:IsEffectivelyVisible(p.Root))) then return end
		local style = GetCfg("TextOutline") ~= false and GetCfg("TextOutlineStyle") or "None"
		local color = GetCfg("TextOutlineColor") or GetCfg("Outlines.Color")
		if force then
            p.Text.TextSize=GetCfg("TextSize")
            p.DistanceText.TextSize=GetCfg("Distance.TextSize")
        end
		TextFX.draw(p, now, GetCfg("Names"), GetCfg("Distance.Enabled"), style, color)
		local v=p.View.Viewport
		if not v or not v.Parent then Bones.hide(p);PreviewChams.restore(p);return end
		PreviewChams.step(p,v,now,force)
		local scale=p.UI and p.UI:_GetUIScaleOf(v) or 1
		if not scale or scale<=0 then scale=1 end
		local size=p.Root.AbsoluteSize
		if p.BoxFillGradient then FillFX.render(p,now,size.X/scale,size.Y/scale,force) end
		BoxRenderer.preview(p,scale,force)
		if GetCfg("Skeleton.Enabled") then
			local model=v:FindFirstChildOfClass("Model")
			Bones.render(p,model,v.CurrentCamera,v,scale)
		else Bones.hide(p) end
	end
	function XoneScriptKESP:BindTextPreview(view, library)
		TextFX.unbind()
		if not view then return true end
		local area = view.Viewport and view.Viewport.Parent
		local root = area and area:FindFirstChild("Esp")
		local name = root and root:FindFirstChild("Name")
		local bottom = root and root:FindFirstChild("Bottom")
		local dist = bottom and bottom:FindFirstChild("Distance")
		local ns = name and name:FindFirstChildOfClass("UIStroke")
		local ds = dist and dist:FindFirstChildOfClass("UIStroke")
		if not (ns and ds) then return false, "Unsupported preview layout" end
		preview = {Root=root, UI=library, View=view, Text=name, DistanceText=dist,
			Container=root, OldPanel=area:FindFirstChild("ChamsFrame"), PreviewFill=true, OriginalColor=root.BackgroundColor3,
			BoxFill=root, BoxFillGradient=root:FindFirstChildOfClass("UIGradient"),
			NameFX=previewState(name,ns), DistFX=previewState(dist,ds)}
		BoxRenderer.bind(preview)
        TextFX.hasView=true
		BeginConfigCacheFrame()
		TextFX.previewStep(os.clock(),true)
		return true
	end
end
-- Both names bind the same view. Existing 1.2 scripts do not need to be rewritten.
XoneScriptKESP.BindVisualPreview = XoneScriptKESP.BindTextPreview

-- ─── CreateESPObj ────────────────────────────────────────────────────────────
-- Legacy renderer: no welded shells, no modifications to the character hierarchy.
local Legacy={}
do
    function Legacy.clear(obj)
        local h=obj.Highlight or obj.MeshHighlight
        if h then h:Destroy() end
        obj.Highlight=nil;obj.MeshHighlight=nil;obj.LegacyKind=nil;obj.LegacyVersion=nil
        if obj.Adornments then
            for _,a in ipairs(obj.Adornments) do a:Destroy() end
            table.clear(obj.Adornments)
        end
        obj.ChamParts=nil;obj.ChamModel=nil;obj.ChamRefresh=nil;obj.ChamConfig=nil
    end
    function Legacy.render(obj,model,owner,dead,now)
        local kind=GetCfg("Chams.Type")
        local c=ESPConfig.Chams
        local visible=owner and owner~=LocalPlayer and c.Enabled and c.Shader.VisibleCheck
        if not GetCfg("Chams.Enabled") or dead or kind=="Shader" or
            (visible and not XoneScriptKChams.AllowsOther(c.Shader,owner,model)) then
            if obj.LegacyKind then Legacy.clear(obj) end
            return
        end
        local normalCheck=visible==true
        if obj.LastVisibleCheck~=normalCheck then
            obj.LastVisibleCheck=normalCheck;obj.LegacyVersion=nil
        end
        if kind~=obj.LegacyKind or model~=obj.ChamModel then
            Legacy.clear(obj);obj.LegacyKind=kind;obj.ChamModel=model
        end
        if kind=="Highlight" or kind=="MeshChams" then
            if kind=="MeshChams" and not owner then Legacy.clear(obj);return end
            local h=obj.Highlight or obj.MeshHighlight
            if h and h.Parent and obj.LegacyVersion==_configVersion and obj.ChamConfig==_currentConfigOverride then return end
            if not h or not h.Parent then
                if h then h:Destroy() end
                h=Instance.new("Highlight");h.Name="XoneScriptK_"..kind
                h.Enabled=false;h.Adornee=model;h.Parent=ChamsContainer
                if kind=="MeshChams" then obj.MeshHighlight=h else obj.Highlight=h end
            end
            local path="Chams."..kind.."."
            h.FillColor=GetCfg(path.."FillColor");h.FillTransparency=GetCfg(path.."FillTransparency")
            h.OutlineColor=GetCfg(path.."OutlineColor");h.OutlineTransparency=GetCfg(path.."OutlineTransparency")
            h.DepthMode=(visible or GetCfg(path.."VisibleCheck")) and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
            h.Enabled=true;obj.LegacyVersion=_configVersion;obj.ChamConfig=_currentConfigOverride
        elseif kind=="Adornment" then
            if obj.ChamRefresh and now<obj.ChamRefresh and obj.LegacyVersion==_configVersion and obj.ChamConfig==_currentConfigOverride then return end
            obj.ChamRefresh=now+.12;obj.LegacyVersion=_configVersion;obj.ChamConfig=_currentConfigOverride
            local test=visible or GetCfg("Chams.Adornment.VisibleCheck")
            local color=GetCfg("Chams.Adornment.Color")
            local trans=GetCfg("Chams.Adornment.Transparency")
            local top=not test and GetCfg("Chams.Adornment.AlwaysOnTop")
            local n=0
            for _,part in ipairs(model:IsA("Model") and model:GetChildren() or {model}) do
                if part:IsA("BasePart") and part.Name~="HumanoidRootPart" then
                    n+=1
                    local a=obj.Adornments[n]
                    if not a then
                        a=Instance.new("BoxHandleAdornment");a.Name="XoneScriptKESP_Cham";a.ZIndex=10;a.Parent=ChamsContainer;obj.Adornments[n]=a
                    end
                    if a.Adornee~=part then a.Adornee=part end
                    if a.Size~=part.Size then a.Size=part.Size end
                    if a.Color3~=color then a.Color3=color end
                    if a.Transparency~=trans then a.Transparency=trans end
                    if a.AlwaysOnTop~=top then a.AlwaysOnTop=top end
                    a.Visible=true
                end
            end
            for i=n+1,#obj.Adornments do obj.Adornments[i].Visible=false;obj.Adornments[i].Adornee=nil end
        end
    end
end

-- Runtime objects start with a hidden container. Allocate a feature only if used.
local Widgets={}
do
local function SetupLabel(label,container)
		label.BackgroundTransparency = 1
		label.Size        = UDim2.new(0,100,0,ESPConfig.TextSize)
		label.Font        = _fontMap[ESPConfig.Font] or Enum.Font.Code
		if ESPFonts.Loaded[ESPConfig.Font] then label.FontFace = ESPFonts.Loaded[ESPConfig.Font] end
		label.TextSize    = ESPConfig.TextSize
		label.TextColor3  = ESPConfig.TextColor
		label.TextStrokeTransparency = 1
		label.ZIndex      = 3
		label.Parent      = container
		local stroke = Instance.new("UIStroke")
		stroke.Thickness    = 1
		stroke.Color        = ESPConfig.TextOutlineColor or ESPConfig.Outlines.Color
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Enabled      = ESPConfig.TextOutline
		stroke.Parent       = label
		labelStrokeMap[label] = stroke
end
local function label(container,align)
    local l=Instance.new("TextLabel")
    l.Visible=false; l.TextYAlignment=align
    SetupLabel(l,container)
    return l
end
function Widgets.fill(espObj)
    if espObj.BoxFill then return end
    local container=espObj.Container
	local boxFill = Instance.new("Frame")
	boxFill.BorderSizePixel = 0; boxFill.ZIndex = 0; boxFill.Visible = false
	boxFill.Parent = container
	espObj.BoxFill = boxFill

	local fillGradient = Instance.new("UIGradient")
	fillGradient.Parent = boxFill
	espObj.BoxFillGradient = fillGradient

end
function Widgets.glow(espObj)
    if espObj.Glow then return end
    local container=espObj.Container
	local glow = Instance.new("ImageLabel")
	glow.Name="Glow"; glow.Position=UDim2.new(0,-23,0,-23); glow.Size=UDim2.new(1,46,1,46)
	glow.BackgroundTransparency=1; glow.BorderSizePixel=0
	glow.Image="rbxassetid://18245826428"; glow.ImageColor3=Color3.fromRGB(255,255,255)
	glow.ImageTransparency=0.8; glow.ScaleType=Enum.ScaleType.Slice
	glow.SliceCenter=Rect.new(Vector2.new(21,21),Vector2.new(80,80))
	glow.Visible=false; glow.ZIndex=0; glow.Parent=container
	local glowGradient = Instance.new("UIGradient"); glowGradient.Rotation=90; glowGradient.Parent=glow
	espObj.Glow=glow; espObj.GlowGradient=glowGradient

end
function Widgets.health(espObj)
    if espObj.HealthBar then return end
    local container=espObj.Container
	local healthBarOutline = Instance.new("Frame")
	healthBarOutline.BackgroundColor3=ESPConfig.Outlines.Color; healthBarOutline.BorderSizePixel=0
	healthBarOutline.Visible=false; healthBarOutline.ZIndex=1; healthBarOutline.Parent=container
	espObj.HealthBarOutline=healthBarOutline

	local healthBarContainer = Instance.new("Frame")
	healthBarContainer.BackgroundTransparency=1; healthBarContainer.ClipsDescendants=true
	healthBarContainer.BorderSizePixel=0; healthBarContainer.ZIndex=2; healthBarContainer.Parent=healthBarOutline
	espObj.HealthBarContainer=healthBarContainer

	local healthBar = Instance.new("Frame")
	healthBar.BackgroundColor3=Color3.fromRGB(255,255,255); healthBar.BorderSizePixel=0
	healthBar.ZIndex=2; healthBar.Parent=healthBarContainer
	espObj.HealthBar=healthBar

	local healthGradient = Instance.new("UIGradient")
	healthGradient.Enabled = ESPConfig.HealthBar.Gradient.Enabled
	healthGradient.Color   = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   ESPConfig.HealthBar.Gradient.Color1),
		ColorSequenceKeypoint.new(0.5, ESPConfig.HealthBar.Gradient.Color2),
		ColorSequenceKeypoint.new(1,   ESPConfig.HealthBar.Gradient.Color3),
	})
	healthGradient.Parent = healthBar
	espObj.HealthGradient = healthGradient

end
function Widgets.arrows(espObj)
    if espObj.ArrowInner then return end
	local arrowInner = Instance.new("TextLabel")
	arrowInner.BackgroundTransparency=1; arrowInner.Text="▲"
	arrowInner.TextColor3=ESPConfig.OffScreenArrows.Color; arrowInner.TextSize=ESPConfig.OffScreenArrows.Size
	arrowInner.Font=Enum.Font.SourceSans
	arrowInner.Size=UDim2.new(0,ESPConfig.OffScreenArrows.Size*2,0,ESPConfig.OffScreenArrows.Size*2)
	arrowInner.ZIndex=100; arrowInner.Visible=false; arrowInner.Parent=ScreenGui
	espObj.ArrowInner=arrowInner

	local arrowOutline = Instance.new("TextLabel")
	arrowOutline.BackgroundTransparency=1; arrowOutline.Text="▲"
	arrowOutline.TextColor3=ESPConfig.OffScreenArrows.OutlineColor
	arrowOutline.TextSize=ESPConfig.OffScreenArrows.Size+2; arrowOutline.Font=Enum.Font.SourceSans
	arrowOutline.Size=UDim2.new(0,(ESPConfig.OffScreenArrows.Size+2)*2,0,(ESPConfig.OffScreenArrows.Size+2)*2)
	arrowOutline.ZIndex=99; arrowOutline.Visible=false; arrowOutline.Parent=ScreenGui
	espObj.ArrowOutline=arrowOutline

	local function makeArrowLabel()
		local l=Instance.new("TextLabel")
		l.BackgroundTransparency=1; l.Size=UDim2.new(0,150,0,12)
		l.TextStrokeTransparency=1; l.ZIndex=110; l.TextColor3=Color3.fromRGB(255,255,255)
		l.Visible=false; l.Parent=ScreenGui
		local stroke=Instance.new("UIStroke"); stroke.Parent=l; labelStrokeMap[l]=stroke
		return l
	end
	espObj.ArrowName=makeArrowLabel(); espObj.ArrowDist=makeArrowLabel()
end
function Widgets.label(obj,key,alignment)
    if not obj[key] then obj[key]=label(obj.Container,alignment) end
    return obj[key]
end
function Widgets.flag(obj)
    if not obj.FlagLabels[1] then obj.FlagLabels[1]=label(obj.Container,Enum.TextYAlignment.Center) end
    return obj.FlagLabels[1]
end
function Widgets.hide(l)
    if l and l.Visible then l.Visible=false end
end
function Widgets.noArrows(obj)
    if not obj.ArrowInner then return end
    Widgets.hide(obj.ArrowInner);Widgets.hide(obj.ArrowOutline)
    Widgets.hide(obj.ArrowName);Widgets.hide(obj.ArrowDist)
end
function Widgets.hideHUD(obj)
    if obj.Showing then
        obj.Showing=false;obj.Container.Visible=false
        Bones.hide(obj)
        if obj.Filling then FillFX.hide(obj);obj.Filling=false end
        obj.Dirty=true
    end
end
function Widgets.hideAll(obj)
    Widgets.hideHUD(obj);Widgets.noArrows(obj)
    if obj.LegacyKind then Legacy.clear(obj) end
end
local function destroy(espObj)
    if espObj.Dead then return end
    espObj.Dead=true;espObj.Container:Destroy();Legacy.clear(espObj)
    if espObj.ArrowInner then
        espObj.ArrowInner:Destroy();espObj.ArrowOutline:Destroy()
        espObj.ArrowName:Destroy();espObj.ArrowDist:Destroy()
    end
end
function Widgets.create(name)
    local container=Instance.new("Frame")
    container.Name="XoneScriptKESP_Obj";container.BackgroundTransparency=1;container.Visible=false
    container.Parent=ScreenGui
    return {Container=container,Lines={},Outlines={},CornerLines={},CornerOutlines={},
        Adornments={},FlagLabels={},Destroy=destroy,Dirty=true,DirtyRig=true,Showing=false}
end
end
local CreateESPObj=Widgets.create

	local function ApplyTextOutline(label, style, color)
		local stroke = labelStrokeMap[label] or label:FindFirstChildOfClass("UIStroke")
		if not stroke then return end
		if style == "None" then stroke.Enabled=false
		else stroke.Enabled=true; stroke.Thickness=1; stroke.Color=color or Color3.fromRGB(0,0,0) end
	end

-- Keep the heavy and infrequently changing label properties out of the position pass.
local HUD={}
do
    local top,bottom,center=Enum.TextYAlignment.Top,Enum.TextYAlignment.Bottom,Enum.TextYAlignment.Center
    HUD.white=Color3.new(1,1,1)
    local function label(obj,key,align,font,sz)
        local l=Widgets.label(obj,key,align)
        setFont(l,font);l.TextSize=sz;l.Size=UDim2.fromOffset(100,sz)
        return l
    end
    function HUD.prepare(obj,cheap)
        obj.Stamp=_configVersion;obj.Override=_currentConfigOverride;obj.FontRev=fontRevision;obj.Cheap=cheap
        obj.TextSz=GetCfg('TextSize');obj.Col=GetCfg('TextColor');obj.Font=GetCfg('Font')
        obj.Style=GetCfg('TextOutline') and GetCfg('TextOutlineStyle') or 'None'
        obj.Edge=GetCfg('TextOutlineColor') or GetCfg('Outlines.Color')
        obj.Names=GetCfg('Names');obj.Dist=not cheap and GetCfg('Distance.Enabled')
        obj.Weapon=not cheap and GetCfg('Weapon.Enabled')
        obj.HP=not cheap and GetCfg('HealthBar.Enabled');obj.Flags=not cheap and GetCfg('Flags.Enabled')
        obj.Boxes=not cheap and GetCfg('Boxes');obj.Fill=obj.Boxes and GetCfg('BoxFill.Enabled')
        obj.BonesOn=not cheap and GetCfg('Skeleton.Enabled')
        obj.GlowOn=obj.Boxes and GetCfg('Glow');obj.BoxThickness=GetCfg('BoxThickness');obj.BoxColor=GetCfg('BoxColor')
        obj.Arm=GetCfg('Outlines.Thickness');obj.DistSize=GetCfg('Distance.TextSize') or obj.TextSz
        obj.TagChecks=obj.Names and (GetCfg('TeamIndicator.Enabled') or GetCfg('FriendlyIndicator.Enabled'))
        obj.DistFactor=GetCfg('Distance.Unit')=='Meters' and math.max(.001,GetCfg('Distance.StudsPerMeter')) or 1
        obj.DistEnd=GetCfg('Distance.Ending');obj.Gap=GetCfg('Distance.Gap') or 0
        obj.WepGap=GetCfg('Weapon.Gap') or 0; obj.NameGap=GetCfg('TextGap') or 0
        obj.NextName=0;obj.NextWeapon=0;obj.NextFlag=0;obj.LastDist=nil;obj.LastHP=nil
        if obj.Names then
            local l=label(obj,'Text',bottom,obj.Font,obj.TextSz);l.RichText=true;l.Visible=true
        else Widgets.hide(obj.Text) end
        if obj.Dist then label(obj,'DistanceText',top,GetCfg('Distance.Font'),obj.DistSize).Visible=true
        else Widgets.hide(obj.DistanceText) end
        if obj.Weapon then
            local l=label(obj,'WeaponText',top,GetCfg('Weapon.Font'),GetCfg('Weapon.TextSize') or obj.TextSz)
            l.TextColor3=GetCfg('Weapon.Color');ApplyTextOutline(l,GetCfg('Weapon.OutlineStyle') or obj.Style,obj.Edge)
        else Widgets.hide(obj.WeaponText) end
        if obj.HP then
            Widgets.health(obj)
            local g=obj.HealthGradient
            local a,b,c=GetCfg('HealthBar.Gradient.Color1'),GetCfg('HealthBar.Gradient.Color2'),GetCfg('HealthBar.Gradient.Color3')
            if obj.HPA~=a or obj.HPB~=b or obj.HPC~=c then
                g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(.5,b),ColorSequenceKeypoint.new(1,c)})
                obj.HPA,obj.HPB,obj.HPC=a,b,c
            end
            if GetCfg('HealthBar.ShowText') then Widgets.label(obj,'HealthText',center).ZIndex=3 end
        else Widgets.hide(obj.HealthBarOutline);Widgets.hide(obj.HealthText) end
        if not obj.BonesOn then Bones.hide(obj) end
        if not obj.Boxes then BoxRenderer.hide(obj) end
        if obj.Fill then Widgets.fill(obj) elseif obj.Filling then FillFX.hide(obj);obj.Filling=false end
        if obj.GlowOn then Widgets.glow(obj) else Widgets.hide(obj.Glow) end
        if obj.Flags then
            local l=Widgets.flag(obj);l.TextSize=GetCfg('Flags.TextSize');setFont(l,GetCfg('Flags.Font'))
            l.TextXAlignment=GetCfg('Flags.Position')=='Right' and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
            ApplyTextOutline(l,GetCfg('Flags.OutlineStyle') or obj.Style,obj.Edge)
        else Widgets.hide(obj.FlagLabels[1]) end
    end
    local function taggedName(owner,name,now)
        if not owner then return name end
        local left,right='',''
        if GetCfg('TeamIndicator.Enabled') and owner.Team then
            local tag=GetTeamTag(owner,GetCfg('TeamIndicator.Compact'),GetCfg('TeamIndicator.UseTeamColor'),GetCfg('TeamIndicator.Color'))
            if tag then
                if GetCfg('TeamIndicator.Position')=='Left' then left=tag..' ' else right=' '..tag end
            end
        end
        if GetCfg('FriendlyIndicator.Enabled') then
            local friendly=GetCfg('FriendlyIndicator.CheckTeam') and LocalPlayer.Team and owner.Team==LocalPlayer.Team
            if friendly or (GetCfg('FriendlyIndicator.CheckFriends') and isFriend(owner,now)) then
                local tag=string.format('<font color="%s">%s</font>',ColorToHex(GetCfg('FriendlyIndicator.Color')),GetCfg('FriendlyIndicator.Text'))
                if GetCfg('FriendlyIndicator.Position')=='Left' then left=left..tag..' ' else right=right..' '..tag end
            end
        end
        return left..name..right
    end
    function HUD.info(obj,model,owner,name,dist,now,moved,px,py,y,sy,above,below)
        if obj.Names then
            if obj.Cheap then
                local value=math.floor(dist/obj.DistFactor)
                if value~=obj.LastDist or obj.LastName~=name then
                    obj.Text.Text=name..' '..value..obj.DistEnd;obj.LastName=name;obj.LastDist=value
                end
                if moved then obj.Text.Position=UDim2.fromOffset(px-50,py-obj.TextSz*.5) end
                return
            end
            if obj.LastName~=name or obj.LastOwner~=owner or now>=obj.NextName then
                obj.LastName,obj.LastOwner=name,owner;obj.NextName=obj.TagChecks and now+.25 or math.huge
                local text=obj.TagChecks and taggedName(owner,name,now) or name
                if obj.Text.Text~=text then obj.Text.Text=text end
            end
            if moved then obj.Text.Position=UDim2.fromOffset(px-50,y-obj.TextSz-obj.NameGap-above) end
        end
        local dy=y+sy+obj.Gap+below
        if obj.Dist then
            local value=math.floor(dist/obj.DistFactor)
            if value~=obj.LastDist then obj.DistanceText.Text=value..obj.DistEnd;obj.LastDist=value end
            if moved then obj.DistanceText.Position=UDim2.fromOffset(px-50,dy) end
            dy+=obj.DistSize+obj.WepGap
        end
        if obj.Weapon then
            local l=obj.WeaponText
            if now>=obj.NextWeapon then
                obj.NextWeapon=now+.10
                local holding=model:FindFirstChild('Holding')
                local text
                if holding then
                    if holding:IsA('ValueBase') then if holding.Value then text=tostring(holding.Value) end
                    else text=holding.Name end
                end
                if (not text or text=='' or text=='nil') and GetCfg('Weapon.UseToolFallback') then
                    local tool=model:FindFirstChildWhichIsA('Tool');text=tool and tool.Name
                end
                if text and text~='' and text~='nil' then
                    if l.Text~=text then l.Text=text end
                    if not l.Visible then l.Visible=true end
                else Widgets.hide(l) end
            end
            if moved then l.Position=UDim2.fromOffset(px-50,dy) end
        end
    end
    function HUD.flag(obj,hum,now,moved,x,y,sx,left,right)
        local l=obj.FlagLabels[1]
        if not hum then Widgets.hide(l);return end
        if now>=obj.NextFlag then
            obj.NextFlag=now+.08
            local state=hum:GetState()
            local walk=hum.MoveDirection.Magnitude>0 and GetCfg('Flags.Options.Moving')
            local jump=(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.FallingDown or state==Enum.HumanoidStateType.Freefall) and GetCfg('Flags.Options.Jumping')
            local swim=state==Enum.HumanoidStateType.Swimming and GetCfg('Flags.Options.Swimming')
            local key=jump and 'Jumping' or walk and 'Moving' or swim and 'Swimming' or GetCfg('Flags.Options.Idle') and 'Idle'
            if key then
                local t=jump and walk and 'Moving & Jumping' or key
                if t~=l.Text then l.Text=t end
                local color=GetCfg('Flags.Colors.'..key)
                if l.TextColor3~=color then l.TextColor3=color end
                if not l.Visible then l.Visible=true end
            else Widgets.hide(l) end
        end
        if moved then
            local gap=GetCfg('Flags.SideGap');local rx=GetCfg('Flags.Position')=='Right'
            l.Position=UDim2.fromOffset(rx and x+sx+gap+right or x-100-gap-left,y-(GetCfg('Flags.Gap') or 2)-(GetCfg('Flags.Font')=='Smallest Pixel-7' and 3 or 0))
        end
    end
end

-- ─── UpdateESPObj ────────────────────────────────────────────────────────────
local UpdateESPObj = LPHNoVirtualize(function(espObj,position,size,name,distanceStuds,instance,humanoid,
    isCheap,nonHuman,noStatus,configOverride,onScreen,owner,knownRoot,projected,frameTime)
    selectConfig(configOverride)
    local _now=frameTime or os.clock()
    local legacy=GetCfg('Chams.Enabled') and GetCfg('Chams.Type')~='Shader'
    local playerOwner=owner
    if not playerOwner and not nonHuman and (legacy or GetCfg('Names')) and instance:IsA('Model') then
        playerOwner=Players:GetPlayerFromCharacter(instance)
    end
    if legacy or espObj.LegacyKind then Legacy.render(espObj,instance,playerOwner,humanoid and humanoid.Health<=0,_now) end
	-- ── Off-screen arrows ──────────────────────────────────────────────────
	if not onScreen and GetCfg("OffScreenArrows.Enabled") and instance:IsA("Model") then
		local rp = knownRoot or instance.PrimaryPart or instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChildWhichIsA("BasePart")
		if rp then
			local sp  = projected or Camera:WorldToViewportPoint(rp.Position)
			local vp  = Camera.ViewportSize
			local cx,cy = vp.X/2, vp.Y/2
			local onVp = sp.Z>0 and sp.X>=0 and sp.X<=vp.X and sp.Y>=0 and sp.Y<=vp.Y
			if not onVp then
                Widgets.arrows(espObj)
				local orbit = GetCfg("OffScreenArrows.OrbitRadius")
				local nx,ny,rot
				if GetCfg("OffScreenArrows.ArrowMode") == "Compass" then
					local playerRoot = LocalPlayer.Character and (
						LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or
						LocalPlayer.Character:FindFirstChild("Torso") or
						LocalPlayer.Character:FindFirstChildWhichIsA("BasePart"))
					local fromPos  = playerRoot and playerRoot.Position or Camera.CFrame.Position
					local toTarget = (Vector3.new(rp.Position.X,0,rp.Position.Z) - Vector3.new(fromPos.X,0,fromPos.Z)).Unit
					local rel      = playerRoot and playerRoot.CFrame:VectorToObjectSpace(toTarget) or toTarget
					nx,ny = rel.X, rel.Z; rot = math.deg(math.atan2(rel.Z,rel.X))+90
				else
					local dir     = (rp.Position - Camera.CFrame.Position).Unit
					local viewDir = Camera.CFrame:VectorToObjectSpace(dir)
					nx,ny = viewDir.X,-viewDir.Y; rot = math.deg(math.atan2(-viewDir.Y,viewDir.X))+90
				end
				local d = math.sqrt(nx*nx+ny*ny)
				if d > 0.001 then nx,ny = nx/d,ny/d else nx,ny = 0,-1 end
				local ax,ay = cx+nx*orbit, cy+ny*orbit
				local sz    = GetCfg("OffScreenArrows.Size")
				local col   = GetCfg("OffScreenArrows.Color")

				if GetCfg("OffScreenArrows.Outline") then
					espObj.ArrowOutline.TextSize   = sz+2
					espObj.ArrowOutline.TextColor3 = GetCfg("OffScreenArrows.OutlineColor")
					espObj.ArrowOutline.Position   = UDim2.new(0,ax-sz-2,0,ay-sz-2)
					espObj.ArrowOutline.Rotation   = rot; espObj.ArrowOutline.Visible=true
				else espObj.ArrowOutline.Visible=false end

				espObj.ArrowInner.Text="▲"; espObj.ArrowInner.Font=Enum.Font.SourceSans
				espObj.ArrowInner.TextSize=sz; espObj.ArrowInner.TextColor3=col
				espObj.ArrowInner.Position=UDim2.new(0,ax-sz,0,ay-sz)
				espObj.ArrowInner.Size=UDim2.new(0,sz*2,0,sz*2)
				espObj.ArrowInner.Rotation=rot; espObj.ArrowInner.Visible=true

				local textY = ay+sz+4

				if GetCfg("OffScreenArrows.Names.Enabled") and name and name ~= "" then
					local nFont=GetCfg("OffScreenArrows.Names.Font"); local nTxtSz=GetCfg("OffScreenArrows.Names.TextSize")
					local nFontObj=_fontMap[nFont] or Enum.Font.Code; local nFontLoaded=ESPFonts.Loaded[nFont]
					local nSide=GetCfg("OffScreenArrows.Names.Side"); local nGap=GetCfg("OffScreenArrows.Names.Gap") or 4
					local nCol=GetCfg("OffScreenArrows.Names.Color"); local nOut=GetCfg("OffScreenArrows.Names.Outline")
					local nOutCol=GetCfg("OffScreenArrows.Names.OutlineColor")
					espObj.ArrowName.Font=nFontObj; if nFontLoaded then espObj.ArrowName.FontFace=nFontLoaded end
					espObj.ArrowName.TextSize=nTxtSz; espObj.ArrowName.TextColor3=nCol; espObj.ArrowName.Text=name
					if nSide=="Top" then espObj.ArrowName.Position=UDim2.new(0,ax-75,0,ay-sz-nGap-nTxtSz)
					elseif nSide=="Left" then espObj.ArrowName.Position=UDim2.new(0,ax-sz-nGap-150,0,ay-6)
					elseif nSide=="Right" then espObj.ArrowName.Position=UDim2.new(0,ax+sz+nGap,0,ay-6)
					else espObj.ArrowName.Position=UDim2.new(0,ax-75,0,textY); textY=textY+nTxtSz+1 end
					ApplyTextOutline(espObj.ArrowName, nOut and "Full" or "None", nOutCol or Color3.fromRGB(0,0,0))
					espObj.ArrowName.Visible=true
				else espObj.ArrowName.Visible=false end

				if GetCfg("OffScreenArrows.Distance.Enabled") then
					local dFont=GetCfg("OffScreenArrows.Distance.Font"); local dTxtSz=GetCfg("OffScreenArrows.Distance.TextSize")
					local dFontObj=_fontMap[dFont] or Enum.Font.Code; local dFontLoaded=ESPFonts.Loaded[dFont]
					local dSide=GetCfg("OffScreenArrows.Distance.Side"); local dGap=GetCfg("OffScreenArrows.Distance.Gap") or 2
					local dCol=GetCfg("OffScreenArrows.Distance.Color"); local dOut=GetCfg("OffScreenArrows.Distance.Outline")
					local dOutCol=GetCfg("OffScreenArrows.Distance.OutlineColor")
					local dUnit=GetCfg("Distance.Unit")
					local dVal = (dUnit=="Meters") and math.floor(distanceStuds/GetCfg("Distance.StudsPerMeter")) or math.floor(distanceStuds)
					espObj.ArrowDist.Font=dFontObj; if dFontLoaded then espObj.ArrowDist.FontFace=dFontLoaded end
					espObj.ArrowDist.TextSize=dTxtSz; espObj.ArrowDist.TextColor3=dCol
					espObj.ArrowDist.Text=dVal..GetCfg("Distance.Ending")
					if dSide=="Top" then espObj.ArrowDist.Position=UDim2.new(0,ax-75,0,ay-sz-dGap-dTxtSz)
					elseif dSide=="Left" then espObj.ArrowDist.Position=UDim2.new(0,ax-sz-dGap-150,0,ay-6)
					elseif dSide=="Right" then espObj.ArrowDist.Position=UDim2.new(0,ax+sz+dGap,0,ay-6)
					else espObj.ArrowDist.Position=UDim2.new(0,ax-75,0,textY) end
					ApplyTextOutline(espObj.ArrowDist, dOut and "Full" or "None", dOutCol or Color3.fromRGB(0,0,0))
					espObj.ArrowDist.Visible=true
				else espObj.ArrowDist.Visible=false end
			else Widgets.noArrows(espObj) end
		else Widgets.noArrows(espObj) end
	else Widgets.noArrows(espObj) end

    if not onScreen or not position or not size then Widgets.hideHUD(espObj);return end
    local dirty=espObj.Dirty or espObj.Stamp~=_configVersion or espObj.Override~=configOverride
        or espObj.Cheap~=isCheap or espObj.FontRev~=fontRevision or espObj.Subject~=instance
    if dirty then
        HUD.prepare(espObj,isCheap)
        espObj.Container.ZIndex=nonHuman and 1 or 10
        espObj.Subject=instance;espObj.Dirty=false
    end
    if not espObj.Showing then espObj.Container.Visible=true;espObj.Showing=true end
    local px,py=math.floor(position.X),math.floor(position.Y)
    local sx,sy=math.floor(size.X),math.floor(size.Y)
    local x,y=math.floor(px-sx/2),math.floor(py-sy/2)
    local resized=dirty or espObj.SX~=sx or espObj.SY~=sy
    local moved=resized or espObj.PX~=px or espObj.PY~=py
    espObj.PX,espObj.PY,espObj.SX,espObj.SY=px,py,sx,sy
    if moved and espObj.Boxes then
        BoxRenderer.draw(espObj,x,y,sx,sy,espObj.BoxThickness,espObj.BoxColor)
    end
    if espObj.GlowOn then
        local g=espObj.Glow
        if math.min(sx,sy)>=20 then
            if moved then g.Position=UDim2.fromOffset(x-23,y-23) end
            if resized then g.Size=UDim2.fromOffset(sx+46,sy+46) end
            if dirty then g.ImageColor3=GetCfg('GlowColor') end
            if not g.Visible then g.Visible=true end
            g.ImageTransparency=math.clamp((GetCfg('GlowTransparency') or .5)+math.sin(_now*3)*.08,0,.95)
        else Widgets.hide(g) end
    end
    if espObj.Fill then
        if moved then espObj.BoxFill.Position=UDim2.fromOffset(x,y) end
        if resized then espObj.BoxFill.Size=UDim2.fromOffset(sx,sy) end
        FillFX.render(espObj,_now,sx,sy,dirty)
    end
    if dirty or espObj.Names or espObj.Dist then
        TextFX.draw(espObj,_now,espObj.Names,espObj.Dist,espObj.Style,espObj.Edge)
    end
    local hpOn=espObj.HP and humanoid~=nil
    local health,maxHealth,healthPercent=100,100,1
    if hpOn then
        health=humanoid.Health;maxHealth=math.max(humanoid.MaxHealth,.0001)
        healthPercent=math.clamp(health/maxHealth,0,1)
    end
    local healthDirty=dirty or espObj.LastHP~=health or espObj.LastMax~=maxHealth or espObj.HPOn~=hpOn
    espObj.LastHP,espObj.LastMax,espObj.HPOn=health,maxHealth,hpOn
	local topOffset,bottomOffset,leftOffset,rightOffset = 0,0,0,0
	if hpOn and (espObj.Names or espObj.Dist or espObj.Flags or espObj.Weapon) then
		local hpPos     = GetCfg("HealthBar.Position")
		local thickness = GetCfg("HealthBar.Width")+2+GetCfg("HealthBar.SideGap")
		local textExtra = (GetCfg("HealthBar.ShowText") and health < maxHealth) and 20 or 0
		if     hpPos=="Top"    then topOffset    = thickness
		elseif hpPos=="Bottom" then bottomOffset = thickness
		elseif hpPos=="Left"   then leftOffset   = thickness+textExtra
		elseif hpPos=="Right"  then rightOffset  = thickness+textExtra end
	end


    if espObj.Names or espObj.Dist or espObj.Weapon then
        HUD.info(espObj,instance,playerOwner,name,distanceStuds,_now,moved or healthDirty,px,py,y,sy,topOffset,bottomOffset)
    end
    if (moved or healthDirty) and espObj.HealthBarOutline then
        local o=espObj.Arm
        local textOutlineColor=espObj.Edge
	-- HealthBar
	if hpOn then
		local hpPos=GetCfg("HealthBar.Position"); local isHorizontal=(hpPos=="Top" or hpPos=="Bottom")
		local hpWidth=GetCfg("HealthBar.Width"); local hpSideGap=GetCfg("HealthBar.SideGap")
		local hpTextFollowBar=GetCfg("HealthBar.TextFollowBar")
		local hpOutlineStyle=GetCfg("HealthBar.Outline.Style")
		if GetCfg("HealthBar.Outline.Enabled")==false then hpOutlineStyle="None" end
		espObj.HealthBarOutline.Visible=true
		espObj.HealthBarOutline.BackgroundTransparency=hpOutlineStyle=="None" and 1 or 0
		espObj.HealthBarOutline.BackgroundColor3=GetCfg("HealthBar.Outline.Color")
		local barWidth
		if isHorizontal then
			barWidth=math.floor((sx+1)*healthPercent)
			espObj.HealthBarOutline.Size=UDim2.new(0,sx+3,0,hpWidth+2)
			if hpPos=="Top" then espObj.HealthBarOutline.Position=UDim2.new(0,x-1,0,y-o-hpSideGap-hpWidth-1)
			else espObj.HealthBarOutline.Position=UDim2.new(0,x-1,0,y+sy+o+hpSideGap) end
			espObj.HealthBarContainer.Size=UDim2.new(0,barWidth,0,hpWidth); espObj.HealthBarContainer.Position=UDim2.new(0,1,0,1)
			espObj.HealthBar.Size=UDim2.new(0,sx+1,0,hpWidth); espObj.HealthBar.Position=UDim2.new(0,0,0,0)
		else
			local barHeight=math.floor((sy+1)*healthPercent)
			espObj.HealthBarOutline.Size=UDim2.new(0,hpWidth+2,0,sy+3)
			if hpPos=="Left" then espObj.HealthBarOutline.Position=UDim2.new(0,x-o-hpSideGap-hpWidth-1,0,y-1)
			else espObj.HealthBarOutline.Position=UDim2.new(0,x+sx+o+hpSideGap,0,y-1) end
			espObj.HealthBarContainer.Size=UDim2.new(0,hpWidth,0,barHeight)
			espObj.HealthBarContainer.Position=UDim2.new(0,1,0,(sy+1)-barHeight+1)
			espObj.HealthBar.Size=UDim2.new(0,hpWidth,0,sy+1); espObj.HealthBar.Position=UDim2.new(0,0,0,-(sy+1-barHeight))
		end

		local gradientEnabled=GetCfg("HealthBar.Gradient.Enabled")
		local showText=GetCfg("HealthBar.ShowText")
		if GetCfg("HealthBar.HideWhenFullHP") and health>=maxHealth then showText=false end
		local followColorText=showText and GetCfg("HealthBar.FollowGradientColorText")
		local healthColor

		espObj.HealthGradient.Enabled = gradientEnabled
		if gradientEnabled then
			espObj.HealthGradient.Rotation = isHorizontal and 0 or 90
			espObj.HealthBar.BackgroundColor3 = Color3.fromRGB(255,255,255)
			if followColorText then
				if healthPercent>0.5 then
					local ratio=(1-healthPercent)*2
					healthColor=GetCfg("HealthBar.Gradient.Color1"):Lerp(GetCfg("HealthBar.Gradient.Color2"),ratio)
				else
					local ratio=(0.5-healthPercent)*2
					healthColor=GetCfg("HealthBar.Gradient.Color2"):Lerp(GetCfg("HealthBar.Gradient.Color3"),ratio)
				end
			end
		else healthColor=Color3.fromHSV(healthPercent*0.3,1,1);espObj.HealthBar.BackgroundColor3=healthColor end

		if showText then
			espObj.HealthText.Visible=true; espObj.HealthText.Text=tostring(math.floor(health))
			espObj.HealthText.TextSize=GetCfg("HealthBar.TextSize")
			if dirty then setFont(espObj.HealthText,GetCfg("HealthBar.Font")) end
			espObj.HealthText.TextColor3=followColorText and healthColor or GetCfg("TextColor")
			ApplyTextOutline(espObj.HealthText, hpOutlineStyle, textOutlineColor)

			if isHorizontal then
				barWidth=math.floor((sx+1)*healthPercent)
				local barLeftX=x+barWidth-1; local textY=espObj.HealthBarOutline.Position.Y.Offset
				espObj.HealthText.TextXAlignment=Enum.TextXAlignment.Center; espObj.HealthText.Size=UDim2.new(0,0,0,0)
				if hpTextFollowBar then espObj.HealthText.Position=UDim2.new(0,barLeftX,0,textY+(hpWidth/2)+1)
				else espObj.HealthText.Position=UDim2.new(0,x+sx,0,textY+(hpWidth/2)+1) end
			else
				local barHeight=math.floor((sy+1)*healthPercent)
				local barOutlineX=espObj.HealthBarOutline.Position.X.Offset; local barTopY=y+(sy+1)-barHeight
				espObj.HealthText.TextXAlignment=hpPos=="Left" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
				espObj.HealthText.Size=UDim2.new(0,0,0,0)
				local textX=hpPos=="Left" and (barOutlineX-2) or (barOutlineX+hpWidth+4)
				local textY=hpTextFollowBar and barTopY or y
				espObj.HealthText.Position=UDim2.new(0,textX,0,textY)
			end
		else Widgets.hide(espObj.HealthText) end
	else Widgets.hide(espObj.HealthBarOutline);Widgets.hide(espObj.HealthText) end


    end
    if espObj.Flags then HUD.flag(espObj,not noStatus and humanoid or nil,_now,moved or healthDirty,x,y,sx,leftOffset,rightOffset) end
    if espObj.BonesOn and not espObj.WaitForBones then Bones.render(espObj,instance,Camera) end
end)

-- ─── Bounding box ────────────────────────────────────────────────────────────
local _fallbackCorners = table.create(8)

local function FillCorners(corners, cf, size)
	local hx,hy,hz = size.X/2, size.Y/2, size.Z/2
	corners[1]=cf*Vector3.new( hx, hy, hz); corners[2]=cf*Vector3.new(-hx, hy, hz)
	corners[3]=cf*Vector3.new( hx,-hy, hz); corners[4]=cf*Vector3.new(-hx,-hy, hz)
	corners[5]=cf*Vector3.new( hx, hy,-hz); corners[6]=cf*Vector3.new(-hx, hy,-hz)
	corners[7]=cf*Vector3.new( hx,-hy,-hz); corners[8]=cf*Vector3.new(-hx,-hy,-hz)
end

local Get2DBoundingBox = LPHNoVirtualize(function(instance, trackedData)
	local rootPart
	if instance:IsA("Model") then
		rootPart = instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChild("Torso")
			or instance.PrimaryPart or instance:FindFirstChildWhichIsA("BasePart")
	elseif instance:IsA("BasePart") then rootPart=instance end
	if not rootPart then return false,nil,nil end
	local position,onScreen = Camera:WorldToViewportPoint(rootPart.Position)
	if not onScreen then return false,nil,nil end

	if not ESPConfig.DynamicBoxes then
		local humanoid = instance:IsA("Model") and instance:FindFirstChild("Humanoid")
		if humanoid then
			local isR6=humanoid.RigType==Enum.HumanoidRigType.R6
			local topOff=isR6 and 2.8 or 3.0; local botOff=isR6 and 3.0 or 3.5
			local top2D=Camera:WorldToViewportPoint(rootPart.Position+Vector3.new(0,topOff,0))
			local bot2D=Camera:WorldToViewportPoint(rootPart.Position-Vector3.new(0,botOff,0))
			local height=math.abs(top2D.Y-bot2D.Y)
			return true,Vector2.new(position.X,(top2D.Y+bot2D.Y)/2),Vector2.new(height*0.65,height)
		end
		local cf,size
		if instance:IsA("Model") then cf,size=instance:GetBoundingBox()
		else cf,size=instance.CFrame,instance.Size end
		local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
		local corners=trackedData and trackedData.Corners or _fallbackCorners
		FillCorners(corners,cf,size)
		for i=1,8 do
			local sp=Camera:WorldToViewportPoint(corners[i])
			if sp.X<minX then minX=sp.X end; if sp.X>maxX then maxX=sp.X end
			if sp.Y<minY then minY=sp.Y end; if sp.Y>maxY then maxY=sp.Y end
		end
		return true,Vector2.new((minX+maxX)/2,(minY+maxY)/2),Vector2.new(maxX-minX,maxY-minY)
	else
		local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
		local parts
		if instance:IsA("Model") then
			if trackedData and (trackedData.PartsListDirty or not trackedData.PartsList) then
				local includeAll=ESPConfig.DynamicBoxesIncludeAll; local built={}
				for _, v in ipairs(instance:GetChildren()) do
					if v:IsA("BasePart") and (includeAll or (v.Name~="HumanoidRootPart" and v.Transparency~=1)) then
						built[#built+1]=v
					end
				end
				trackedData.PartsList=built; trackedData.PartsListDirty=false
			end
			parts=(trackedData and trackedData.PartsList) or {}
		else parts={instance} end
		if #parts==0 then return false,nil,nil end

		if ESPConfig.DynamicBoxesCheap then
			for _, part in ipairs(parts) do
				local cf,size=part.CFrame,part.Size; local hs=size/2
				local p1=cf*Vector3.new(hs.X,hs.Y,hs.Z); local p2=cf*Vector3.new(-hs.X,-hs.Y,-hs.Z)
				local s1=Camera:WorldToViewportPoint(p1); local s2=Camera:WorldToViewportPoint(p2)
				if s1.X<minX then minX=s1.X end; if s1.X>maxX then maxX=s1.X end
				if s1.Y<minY then minY=s1.Y end; if s1.Y>maxY then maxY=s1.Y end
				if s2.X<minX then minX=s2.X end; if s2.X>maxX then maxX=s2.X end
				if s2.Y<minY then minY=s2.Y end; if s2.Y>maxY then maxY=s2.Y end
			end
		else
			local corners=trackedData and trackedData.Corners or _fallbackCorners
			for _, part in ipairs(parts) do
				FillCorners(corners,part.CFrame,part.Size)
				for i=1,8 do
					local sp=Camera:WorldToViewportPoint(corners[i])
					if sp.X<minX then minX=sp.X end; if sp.X>maxX then maxX=sp.X end
					if sp.Y<minY then minY=sp.Y end; if sp.Y>maxY then maxY=sp.Y end
				end
			end
		end
		return true,Vector2.new((minX+maxX)/2,(minY+maxY)/2),Vector2.new(maxX-minX,maxY-minY)
	end
end)

-- ─── Name/contains/blockname checks ──────────────────────────────────────────
local function CheckContains(instance, containsList)
	if type(containsList)~="table" or #containsList==0 then return true end
	if #containsList==1 and containsList[1]=="" then return true end
	for _, containName in ipairs(containsList) do
		local found=false
		for _, child in ipairs(instance:GetChildren()) do if child.Name==containName then found=true; break end end
		if not found then return false end
	end
	return true
end

local function CheckNames(instance, namesList)
	if type(namesList)~="table" or #namesList==0 then return true end
	if #namesList==1 and namesList[1]=="" then return true end
	for _, name in ipairs(namesList) do if instance.Name==name then return true end end
	return false
end

local function CheckBlockNames(inst, blockList)
	if not blockList or #blockList==0 then return false end
	local current=inst
	while current and current ~= game do
		for _, name in ipairs(blockList) do if name~="" and current.Name:find(name) then return true end end
		current=current.Parent
	end
	return false
end

-- ─── Directory dirty flag (avoids rescanning every 1s unconditionally) ───────
local _directoryDirty=true
local function MarkDirectoryDirty()
    if ESPConfig.Enabled then _directoryDirty=true end
end
-- Connections follow :Load() / :Unload() below.

-- ─── ScanDirectories (fixed — no self-recursion, no stray `now` ref) ─────────
local ScanDirectories = LPHNoVirtualize(function()
	local newTracked = {}

	if ESPConfig.Players then
		for _, player in ipairs(Players:GetPlayers()) do
			if not ESPConfig.LocalPlayer and player==LocalPlayer then continue end
			if player.Character then
				local humanoid=player.Character:FindFirstChild("Humanoid")
				if humanoid and humanoid.Health>0 then
					newTracked[player.Character]={name=player.Name,Cheap=false,Owner=player}
				end
			end
		end
	end

	for key, config in pairs(ESPConfig.Directories) do
		if type(config)=="table" and config.Enabled==false then continue end
		local displayName=nil
		if type(config)=="table" and config.DisplayName and config.DisplayName~="" then displayName=config.DisplayName
		elseif type(key)=="string" then displayName=key end

		if type(config)=="string" then
			local inst=GetInstanceFromPath(config)
			if inst then newTracked[inst]={name=displayName or inst.Name,Cheap=false} end
		elseif type(config)=="table" then
			local path=config.Path; if not path then continue end
			local inst=GetInstanceFromPath(path); if not inst then continue end
			local isCheap=config.Cheap or false; local nonHuman=config.NonHuman or false
			local noStatus=config.NoStatus or false; local customConfig=config.Config or {}
			local isRecursive=config.Recursive or false

			if config.Multiple then
				local children=isRecursive and inst:GetDescendants() or inst:GetChildren()
				for _, child in ipairs(children) do
					if child:IsA("Model") or child:IsA("BasePart") then
						local hasTrackedAncestor=false
						local p=child.Parent
						while p and p~=inst and p~=game do
							if newTracked[p] then hasTrackedAncestor=true; break end
							p=p.Parent
						end
						if not hasTrackedAncestor
							and CheckNames(child,config.Names)
							and CheckContains(child,config.Contains)
							and not CheckBlockNames(child,config.BlockNames)
						then
							local humanoid=child:FindFirstChild("Humanoid")
							if nonHuman or (not humanoid or humanoid.Health>0) then
								local actualName=(displayName and displayName~="") and displayName or child.Name
								newTracked[child]={name=actualName,Cheap=isCheap,NonHuman=nonHuman,NoStatus=noStatus,Config=customConfig}
							end
						end
					end
				end
			else
				if CheckNames(inst,config.Names) and CheckContains(inst,config.Contains) and not CheckBlockNames(inst,config.BlockNames) then
					local humanoid=inst:FindFirstChild("Humanoid")
					if nonHuman or (not humanoid or humanoid.Health>0) then
						local actualName=(displayName and displayName~="") and displayName or inst.Name
						newTracked[inst]={name=actualName,Cheap=isCheap,NonHuman=nonHuman,NoStatus=noStatus,Config=customConfig}
					end
				end
			end
		end
	end

	for inst, data in pairs(newTracked) do
		if not TrackedInstances[inst] then
			local entry={
				espObj=nil, Owner=data.Owner, IsModel=inst:IsA("Model"), Dirty=true, name=data.name, Cheap=data.Cheap,
				NonHuman=data.NonHuman, NoStatus=data.NoStatus, Config=data.Config,
				PartsList=nil, PartsListDirty=true, Corners=table.create(8), ChildConnections={},
			}
			if inst:IsA("Model") then
				entry.ChildConnections[1]=inst.ChildAdded:Connect(function()
					local t=TrackedInstances[inst]; if t then t.PartsListDirty=true;t.Dirty=true;if t.espObj then t.espObj.DirtyRig=true end end
				end)
				entry.ChildConnections[2]=inst.ChildRemoved:Connect(function()
					local t=TrackedInstances[inst]; if t then t.PartsListDirty=true;t.Dirty=true;if t.espObj then t.espObj.DirtyRig=true end end
				end)
			end
			TrackedInstances[inst]=entry
		else
			local existing=TrackedInstances[inst]
            existing.Owner=data.Owner
            if existing.NonHuman~=data.NonHuman then existing.Dirty=true end
            existing.name=data.name;existing.Cheap=data.Cheap
			TrackedInstances[inst].NonHuman=data.NonHuman; TrackedInstances[inst].NoStatus=data.NoStatus
			TrackedInstances[inst].Config=data.Config
		end
	end

	for inst, data in pairs(TrackedInstances) do
		if not newTracked[inst] or not inst.Parent then
			if data.ChildConnections then for _,conn in ipairs(data.ChildConnections) do conn:Disconnect() end end
			if data.espObj then data.espObj:Destroy() end;TrackedInstances[inst]=nil
		end
	end
end)

-- Display-synchronous positions. Cosmetics use elapsed time, never frame count.
-- Scene scanning, object construction and rendering have separate schedules.
local sleeping=true
local lastScan,scanDue,carry,lastCap=0,0,0,0
local frameStats={Draws=0,Visible=0,Tracked=0,Pending=0,TimeMs=0}
local function desired(c)
    return c.Boxes or c.Names or c.Distance.Enabled or c.Weapon.Enabled or c.HealthBar.Enabled
        or c.Flags.Enabled or c.Skeleton.Enabled or c.OffScreenArrows.Enabled
        or (c.Chams.Enabled and c.Chams.Type~='Shader') or next(c.Directories)~=nil
end
local function quiet()
    if sleeping then return end
    sleeping=true;carry=0
    if ScreenGui then ScreenGui.Enabled=false end
    for _,data in pairs(TrackedInstances) do
        if data.espObj then Widgets.hideAll(data.espObj) end
    end
    frameStats.Visible=0;frameStats.Tracked=0;frameStats.Pending=0;frameStats.TimeMs=0
end
local function drop(inst,data)
    if data.ChildConnections then for _,conn in ipairs(data.ChildConnections) do conn:Disconnect() end end
    if data.espObj then data.espObj:Destroy() end
    TrackedInstances[inst]=nil
end
local function resolveRig(inst,data)
    if data.Dirty or not data.Root or not data.Root.Parent or (data.Hum and not data.Hum.Parent) then
        data.Dirty=false
        if data.IsModel then
            data.Hum=not data.NonHuman and inst:FindFirstChild('Humanoid') or nil
            data.Root=inst:FindFirstChild('HumanoidRootPart') or inst:FindFirstChild('Torso') or inst.PrimaryPart or inst:FindFirstChildWhichIsA('BasePart')
        else data.Root=inst end
    end
end
local function updateTarget(inst,data,cam,origin,now,canCreate)
    if not inst.Parent then drop(inst,data);return false,false end
    resolveRig(inst,data)
    local hum,root=data.Hum,data.Root
    if hum and hum.Health<=0 then drop(inst,data);return false,false end
    local obj=data.espObj
    if not root then if obj then Widgets.hideAll(obj) end;return false,false end
    local screen,on=cam:WorldToViewportPoint(root.Position)
    local side=data.Config
    local legacy=(ESPConfig.Chams.Enabled and ESPConfig.Chams.Type~='Shader') or (side and side.Chams and side.Chams.Enabled)
    local arrow=ESPConfig.OffScreenArrows.Enabled or (side and side.OffScreenArrows and side.OffScreenArrows.Enabled)
    if not on and not arrow and not legacy and not (obj and obj.LegacyKind) then
        if obj and obj.Showing then Widgets.hideHUD(obj) end
        if obj and obj.ArrowInner then Widgets.noArrows(obj) end
        return false,false
    end
    if not obj then
        if not canCreate then return false,true end
        obj=CreateESPObj(data.name);data.espObj=obj
    end
    local pos,size
    if on then
        if not side and data.IsModel and hum and not ESPConfig.DynamicBoxes then
            -- Reuse the original two world offsets, width and centre math. All validation
            -- comes from the same camera sample as the initial viewport test.
            local rig=hum.RigType==Enum.HumanoidRigType.R6
            local p=root.Position
            local a=cam:WorldToViewportPoint(p+Vector3.new(0,rig and 2.8 or 3,0))
            local z=cam:WorldToViewportPoint(p-Vector3.new(0,rig and 3 or 3.5,0))
            local height=math.abs(a.Y-z.Y)
            pos=Vector2.new(screen.X,(a.Y+z.Y)*.5);size=Vector2.new(height*.65,height)
        else
            on,pos,size=Get2DBoundingBox(inst,data)
        end
    end
    local distance=0
    if side or data.Cheap or ESPConfig.Distance.Enabled or arrow then distance=(origin-root.Position).Magnitude end
    -- If skeleton is switched on after the HUD already exists, spread its cold
    -- allocation over several frames without pausing the rest of that HUD.
    local cold=on and not side and not data.Cheap and data.IsModel and ESPConfig.Skeleton.Enabled
        and (not obj.Bones or (ESPConfig.Skeleton.Outline and not obj.BoneOutlines[1]))
    obj.WaitForBones=cold and not canCreate
    UpdateESPObj(obj,pos,size,data.name,distance,inst,hum,data.Cheap,data.NonHuman,data.NoStatus,side,on,data.Owner,root,screen,now)
    return on,obj.WaitForBones==true,cold and canCreate and obj.ActiveBones and obj.ActiveBones>0
end
local function RuntimeStep(dt)
    if not ScreenGui then return end
    local now=os.clock()
    if ESPConfig.Chams.Enabled or ShaderBridge.active then ShaderBridge.sync() end
    if TextFX.hasView then
        BeginConfigCacheFrame()
        TextFX.previewStep(now)
    end
    if not ESPConfig.Enabled or not desired(ESPConfig) then quiet();return end
    local cap=tonumber(ESPConfig.LimitFPS) or 0
    if not sleeping and cap>0 and cap==lastCap and dt and dt>0 then
        local period=1/cap
        carry+=dt
        if carry+1e-7<period then return end
        -- Keep fractional time left over at 120/144 Hz. Do not drop to 60 for a 90 cap.
        carry=math.max(0,carry-math.floor((carry+1e-7)/period)*period)
    else carry=0 end
    lastCap=cap
    Camera=Workspace.CurrentCamera
    if not Camera then quiet();return end
    if sleeping then sleeping=false;ScreenGui.Enabled=true;scanDue=0 end
    if now>=scanDue or (_directoryDirty and now-lastScan>=.12) then
        ScanDirectories();lastScan=now;scanDue=now+2;_directoryDirty=false
    end
    local origin=Camera.CFrame.Position
    local shown,tracked,pending,built=0,0,0,0
    local maxNew=math.clamp(tonumber(ESPConfig.BuildPerFrame) or 3,1,64)
    for inst,data in pairs(TrackedInstances) do
        tracked+=1
        local had=data.espObj~=nil
        local visible,queue,bonesBuilt=updateTarget(inst,data,Camera,origin,now,built<maxNew)
        if visible then shown+=1 end
        if queue then pending+=1 end
        if bonesBuilt or (not had and data.espObj) then built+=1 end
    end
    BeginConfigCacheFrame()
    frameStats.Draws+=1;frameStats.Tracked=tracked;frameStats.Visible=shown;frameStats.Pending=pending
    frameStats.TimeMs=(os.clock()-now)*1000
end
function XoneScriptKESP:GetRenderStats()
    return table.clone(frameStats)
end

-- ─── XoneScriptKESP API ─────────────────────────────────────────────────────────────────
function XoneScriptKESP:Unload()
	ShaderBridge.reset()
    table.clear(_teamTagCache);table.clear(_friends)
	TextFX.unbind()
	if directoryAdded then directoryAdded:Disconnect();directoryAdded=nil end
	if directoryRemoved then directoryRemoved:Disconnect();directoryRemoved=nil end
	for inst, data in pairs(TrackedInstances) do
		if data.ChildConnections then for _,conn in ipairs(data.ChildConnections) do conn:Disconnect() end end
		if data.espObj then data.espObj:Destroy() end
		TrackedInstances[inst]=nil
	end
	if PlayerRemovingConnection then PlayerRemovingConnection:Disconnect(); PlayerRemovingConnection=nil end
	if InputBeganConnection     then InputBeganConnection:Disconnect();     InputBeganConnection=nil end
	if ownedLoop then
		ownedLoop:Disconnect()
		if getgenv().XoneScriptKESP_Loop==ownedLoop then getgenv().XoneScriptKESP_Loop=nil end
		ownedLoop=nil
	end
	if not ScreenGui then return end
	if getgenv().XoneScriptKESP_UI==ScreenGui then getgenv().XoneScriptKESP_UI=nil end
	if ScreenGui      then ScreenGui:Destroy();      ScreenGui=nil end
	if ChamsContainer then ChamsContainer:Destroy(); ChamsContainer=nil end
end

function XoneScriptKESP:Load(config)
	self:Unload()
	ESPConfig=DeepMerge(DeepCopy(DefaultESPConfig), config or {})
	InvalidateConfigCache()   -- flush cache on full reload
	EnsureRootInstances()
	lastScan=0;scanDue=0;carry=0;lastCap=0;_directoryDirty=true;sleeping=true
    frameStats={Draws=0,Visible=0,Tracked=0,Pending=0,TimeMs=0}

	PlayerRemovingConnection=Players.PlayerRemoving:Connect(function(player)
        _teamTagCache[player]=nil;_friends[player]=nil
        for inst,data in pairs(TrackedInstances) do
            if data.Owner==player or inst==player.Character then drop(inst,data) end
        end
    end)

	InputBeganConnection=UserInputService.InputBegan:Connect(function(input,gpe)
		if not gpe and ESPConfig.Keybind.Enabled and input.KeyCode==ESPConfig.Keybind.Key then
			ESPConfig.Enabled=not ESPConfig.Enabled
		end
	end)

	directoryAdded=Workspace.ChildAdded:Connect(MarkDirectoryDirty)
	directoryRemoved=Workspace.ChildRemoved:Connect(MarkDirectoryDirty)
	ownedLoop=RunService.RenderStepped:Connect(RuntimeStep)
	getgenv().XoneScriptKESP_Loop=ownedLoop
	ShaderBridge.sync()
	return self
end

function XoneScriptKESP:GetConfig() return ESPConfig end
function XoneScriptKESP:InvalidateCache()
    if not ScreenGui then return end
    if not ESPConfig.Enabled or not desired(ESPConfig) then quiet() end
    if ESPConfig.Enabled and (ESPConfig.DynamicBoxes or next(ESPConfig.Directories)~=nil) then
        for _,data in pairs(TrackedInstances) do data.PartsListDirty=true end
    end
    _directoryDirty=true
    InvalidateConfigCache()
	ShaderBridge.sync()
	BeginConfigCacheFrame()
	TextFX.previewStep(os.clock(), true)
end

getgenv().XoneScriptKESP_Unload = function() XoneScriptKESP:Unload() end
XoneScriptKESP:Load()
return XoneScriptKESP
