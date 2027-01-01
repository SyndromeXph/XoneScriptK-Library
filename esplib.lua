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
local BootstrapPlayers = Players
local LPHNoVirtualize  = LPH_NO_VIRTUALIZE
local XoneScriptKESP = { Brand = "XoneScriptK", Name = "XoneScriptKESP", Version = "1.6" }
local ChamsContainer, MeshChamsFolder, ScreenGui
local PlayerRemovingConnection, InputBeganConnection, directoryAdded, directoryRemoved, ownedLoop
local CurrentRunId = HttpService:GenerateGUID(false)
print("[XoneScriptK] ESP v" .. XoneScriptKESP.Version)

if getgenv().XoneScriptKESP_Unload then pcall(getgenv().XoneScriptKESP_Unload) end

local oldChams = UIContainer:FindFirstChild("XoneScriptKESP_Chams")
if oldChams then pcall(function() oldChams:Destroy() end) end

local oldMeshFolder = Workspace:FindFirstChild("XoneScriptKESP_MeshChams")
if oldMeshFolder then pcall(function() oldMeshFolder:Destroy() end) end

-- ─── Mesh-cham artifact detection ────────────────────────────────────────────
local function IsMeshChamArtifact(obj)
	if not obj then return false end
	if obj:GetAttribute("XoneScriptKESP_MeshCham") == true then return true end
	if obj:IsA("Model")    and obj.Name == "XoneScriptKESP_ChamShells"         then return true end
	if obj:IsA("BasePart") and obj.Name:match("^XoneScriptKESP_ChamShell_")    then return true end
	if obj:IsA("Highlight") and obj.Name == "XoneScriptKESP_ChamShellHighlight" then return true end
	return false
end

local function CleanupMeshChams(root)
	if not root then return end
	for _, obj in ipairs(root:GetDescendants()) do
		if IsMeshChamArtifact(obj) then pcall(function() obj:Destroy() end) end
	end
end

local function CleanupCharacterMeshChams(character)
	if not character then return end
	for _, child in ipairs(character:GetChildren()) do
		if IsMeshChamArtifact(child) then pcall(function() child:Destroy() end) end
	end
end

CleanupMeshChams(Workspace)
for _, player in ipairs(BootstrapPlayers:GetPlayers()) do
	CleanupCharacterMeshChams(player.Character)
end

-- ─── Root instance setup ─────────────────────────────────────────────────────
local function EnsureRootInstances()
	if not ChamsContainer or not ChamsContainer.Parent then
		ChamsContainer = Instance.new("Folder")
		ChamsContainer.Name = "XoneScriptKESP_Chams"
		ChamsContainer.Parent = UIContainer
	end
	if not MeshChamsFolder or not MeshChamsFolder.Parent then
		MeshChamsFolder = Instance.new("Folder")
		MeshChamsFolder.Name = "XoneScriptKESP_MeshChams"
		MeshChamsFolder.Parent = Workspace
	end
	if not ScreenGui or not ScreenGui.Parent then
		ScreenGui = Instance.new("ScreenGui")
		ScreenGui.Name = "XoneScriptKESP"
		ScreenGui.ResetOnSpawn = false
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
	LimitFPS = 42,
	DynamicBoxes = false, DynamicBoxesCheap = false, DynamicBoxesIncludeAll = false,
	VisibilityCheckRate = 0.3,

	Boxes = false, BoxType = "Corner", -- preserve the original module default; examples use the UI baseline
	BoxRotation = 90, -- BoxColorLow is optional and defaults to BoxColor
	BoxColor = Color3.fromRGB(255,255,255), BoxThickness = 1,
	Glow = false, GlowColor = Color3.fromRGB(255,255,255), GlowTransparency = 0.72, GlowGradient = false,
	Outlines = { Style = "None", Color = Color3.fromRGB(0,0,0), Thickness = 1 },

	BoxFill = {
		Opacity = 1, -- multiplier for the existing gradient / solid opacity
		Enabled = false, Color = Color3.fromRGB(255,255,255), Transparency = 0.9,
		Gradient = {
			Enabled = true,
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
	NameGradient = { Enabled = true, Mode = "Both", Color2 = Color3.fromRGB(128,128,128) },

	TeamIndicator = {
		Enabled = true, Position = "Right", UseTeamColor = false,
		Color = Color3.fromRGB(255,255,255), Compact = false, TextSize = 10,
	},
	FriendlyIndicator = {
		Enabled = true, Position = "Right", CheckTeam = false, CheckFriends = false,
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
		Outline = true, OutlineColor = Color3.fromRGB(0,0,0),
		Gradient = { Enabled = true, Color1 = Color3.fromRGB(255,255,255), Color2 = Color3.fromRGB(100,200,255) },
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
		Gradient = { Enabled = true, Mode = "Flow", Color2 = Color3.fromRGB(128,128,128) },
		Color = Color3.fromRGB(255,255,255),
	},

	Chams = {
		Enabled = false, Type = "Shader", -- Shader / MeshChams / Highlight / Adornment
		Shader = {
			Theme="Mono", OthersMode="Shader", VisibleCheck=false, VisibilityMode="HiddenOnly", Speed=1, Scale=1, Opacity=0.92, Brightness=1,
			Outline=true, ThroughWalls=true, TeamCheck=false, MaxDistance=math.huge,
			SelfChams=false, SelfMode="Shader", UseShader=true,
		},
		Highlight   = { FillColor=Color3.fromRGB(255,255,255), FillTransparency=1, OutlineColor=Color3.fromRGB(255,255,255), OutlineTransparency=0, VisibleCheck=false },
		Adornment   = { Color=Color3.fromRGB(59,144,204), VisibleColor=Color3.fromRGB(59,204,90), Transparency=0.7, AlwaysOnTop=false, VisibleCheck=false },
		MeshChams   = { FillColor=Color3.fromRGB(59,144,204), FillTransparency=0.6, OutlineColor=Color3.fromRGB(255,255,255), OutlineTransparency=0, VisibleCheck=false },
	},

	Directories = {
		{
			DisplayName = "UAZ", Path = "workspace", Multiple = true,
			Cheap = false, NonHuman = true, NoStatus = true, Contains = {}, Names = { "UAZ" },
			Config = {
				Boxes = true, BoxColor = Color3.fromRGB(255,150,0), BoxThickness = 1.5,
				BoxFill = {
					Enabled = true, Color = Color3.fromRGB(255,150,0), Transparency = 0.8,
					Gradient = { Enabled=true, Color1=Color3.fromRGB(255,255,255), Color2=Color3.fromRGB(128,128,128), Color3=Color3.fromRGB(0,0,0), Rotation=0, Animated=true, Speed=90, Direction="Left" },
				},
				TextColor = Color3.fromRGB(255,200,50), TextSize = 12, TextOutline = true, TextGap = 4, Font = "Proggy Clean",
				Distance  = { Enabled=true, Unit="Meters", Ending="m", Gap=5, Color=Color3.fromRGB(255,200,50) },
				Chams = {
					Enabled = true, Type = "Highlight",
					Highlight = { FillColor=Color3.fromRGB(255,150,0), FillTransparency=0.7, OutlineColor=Color3.fromRGB(255,255,255), OutlineTransparency=1, VisibleCheck=false },
					Adornment = { Color=Color3.fromRGB(255,150,0), VisibleColor=Color3.fromRGB(0,255,0), Transparency=0.5, AlwaysOnTop=true, VisibleCheck=true },
				},
				Flags = {
					Enabled=true, Position="Left", SideGap=4, TextGap=2, Font="Smallest Pixel-7", TextSize=9,
					Options = { Idle=true, Moving=true },
					Colors  = { Idle=Color3.fromRGB(255,255,255), Moving=Color3.fromRGB(255,150,0) },
				},
				HealthBar = {
					Enabled=true, Position="Bottom", SideGap=2, Width=2, ShowText=true,
					TextFollowBar=true, HideWhenFullHP=false, FollowGradientColorText=true,
					Outline   = { Style="Full", Color=Color3.fromRGB(0,0,0) },
					Gradient  = { Enabled=true, Color1=Color3.fromRGB(255,255,255), Color2=Color3.fromRGB(128,128,128), Color3=Color3.fromRGB(0,0,0) },
				},
				Skeleton = { Enabled=false, Color=Color3.fromRGB(255,255,255), Outline=true, OutlineColor=Color3.fromRGB(0,0,0) },
			},
		},
	},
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
local FontsStillLoading = true

-- ─── Font loading ────────────────────────────────────────────────────────────
local FontLoadingCapable = writefile and isfile and getcustomasset

local function LoadCustomFont(Name, Link)
	if not FontLoadingCapable then return end
	local fn = "XoneScriptKESP_" .. Name:gsub("%s+","")
	local okDL, data = pcall(function() return game:HttpGet(Link) end)
	if not okDL or not data or data == "" then return end
	local okWrite = pcall(writefile, fn..".ttf", data)
	if not okWrite then return end
	local okConfig = pcall(function()
		local cfg = { name = fn, faces = {{ name="Regular", weight=400, style="normal", assetId=getcustomasset(fn..".ttf") }} }
		writefile(fn..".ttf.json", HttpService:JSONEncode(cfg))
	end)
	if not okConfig then return end
	local okLoad, font = pcall(Font.new, getcustomasset(fn..".ttf.json"), Enum.FontWeight.Regular)
	if okLoad and font then ESPFonts.Loaded[Name] = font end
end

local function AttemptLoadFonts()
	if not FontLoadingCapable then FontsStillLoading = false; return end
	for Name, Table in pairs(FontsToDownload) do
		if not ESPFonts.Loaded[Name] then LoadCustomFont(Name, Table.TTF) end
	end
	FontsStillLoading = false
	for Name in pairs(FontsToDownload) do
		if not ESPFonts.Loaded[Name] then FontsStillLoading = true; break end
	end
end

task.spawn(function() task.wait(1); AttemptLoadFonts() end)

-- ─── Config cache (version-based, no per-frame wipe) ─────────────────────────
local _defaultCfgCache    = {}
local _overrideCfgCaches  = setmetatable({}, { __mode = "k" })
local _cfgCache           = _defaultCfgCache
local _currentConfigOverride = nil

local _configVersion      = 0
local _defaultCfgVersion  = -1
local _overrideCfgVersions = setmetatable({}, { __mode = "k" })
local _splitCache         = {}   -- path → pre-split key array, never cleared

-- Call this whenever ESPConfig is mutated from outside
local function InvalidateConfigCache()
	_configVersion = _configVersion + 1
end

-- Called once per RuntimeStep — just resets the active-cache pointer, no wipe
local function BeginConfigCacheFrame()
	_cfgCache = _defaultCfgCache
	_currentConfigOverride = nil
end

local function GetCfg(path)
	local version = _configVersion
	if _currentConfigOverride then
		local ovc = _overrideCfgVersions[_currentConfigOverride]
		if ovc ~= version then
			_overrideCfgCaches[_currentConfigOverride] = {}
			_overrideCfgVersions[_currentConfigOverride] = version
		end
		_cfgCache = _overrideCfgCaches[_currentConfigOverride]
	else
		if _defaultCfgVersion ~= version then
			table.clear(_defaultCfgCache)
			_defaultCfgVersion = version
		end
		_cfgCache = _defaultCfgCache
	end

	local cached = _cfgCache[path]
	if cached ~= nil then return cached end

	local keys = _splitCache[path]
	if not keys then
		keys = path:split(".")
		_splitCache[path] = keys
	end

	-- Try override walk
	local current    = _currentConfigOverride
	local foundOver  = current ~= nil
	if foundOver then
		for _, key in ipairs(keys) do
			if type(current) == "table" and current[key] ~= nil then
				current = current[key]
			else
				foundOver = false
				break
			end
		end
	end
	if foundOver then
		_cfgCache[path] = current
		return current
	end

	-- Default walk
	local def = ESPConfig
	for _, key in ipairs(keys) do def = def[key] end
	_cfgCache[path] = def
	return def
end

-- ─── Module-level reused tables (no per-frame alloc) ─────────────────────────
local _leftTags       = {}
local _rightTags      = {}


-- ─── Team tag cache (invalidate on team change, not every frame) ──────────────
local _teamTagCache    = {}
local _teamTagConns    = {}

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
	if not _teamTagConns[player] then
		_teamTagConns[player] = player.AncestryChanged:Connect(function()
			_teamTagCache[player]  = nil
			if _teamTagConns[player] then
				_teamTagConns[player]:Disconnect()
				_teamTagConns[player] = nil
			end
		end)
	end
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

-- ─── CreateLine ──────────────────────────────────────────────────────────────
local function CreateLine(parent)
	local line = Instance.new("Frame")
	line.BorderSizePixel  = 0
	line.BackgroundColor3 = ESPConfig.BoxColor
	line.Parent           = parent
	local outline = Instance.new("Frame")
	outline.BorderSizePixel  = 0
	outline.BackgroundColor3 = ESPConfig.Outlines.Color
	outline.ZIndex           = 0
	outline.Parent           = line
	return line, outline
end

-- Independent of BoxFill: colour projection on the existing four edges.
-- Flat colour takes the original rendering path. Corner geometry is untouched.
local function boxStops(obj,enabled,base,x,y,w,h)
    local low=GetCfg("BoxColorLow") or base
    local angle=GetCfg("BoxRotation") or 90
    if not enabled or low==base then
        if obj.BoxEdges then for _,g in ipairs(obj.BoxEdges) do g.Enabled=false end end
        obj.BoxKey=nil
        return
    end
    local edges=obj.BoxEdges
    if not edges then
        edges={};obj.BoxEdges=edges
        for i,line in ipairs(obj.Lines) do
            local g=Instance.new("UIGradient");g.Name="XoneScriptK_Edge";g.Parent=line;edges[i]=g
        end
    end
    for _,line in ipairs(obj.Lines) do line.BackgroundColor3=Color3.fromRGB(255,255,255) end
    local key=obj.BoxKey
    if key and key[1]==base and key[2]==low and key[3]==angle and key[4]==w and key[5]==h then return end
    obj.BoxKey={base,low,angle,w,h}
    local dx,dy=math.cos(math.rad(angle))*w,math.sin(math.rad(angle))*h
    local span=math.max(.001,math.abs(dx)+math.abs(dy))
    local function at(a,b)
        return base:Lerp(low,math.clamp(0.5+((a-.5)*dx+(b-.5)*dy)/span,0,1))
    end
    local tl,tr,bl,br=at(0,0),at(1,0),at(0,1),at(1,1)
    local function set(i,a,b)
        local grad=edges[i]
        grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(1,b)})
        grad.Rotation=i<=2 and 0 or 90
        grad.Enabled=true
    end
    set(1,tl,tr);set(2,bl,br);set(3,tl,bl);set(4,tr,br)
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

local Chams = { Brand="XoneScriptK", Name="XoneScriptKChams", Version="1.6" }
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
-- A missing mode means the 1.5 behaviour. The dropdown affects other players only.
Chams.VisibilityModes={"Hidden Only","Visible Only"}
function Chams.IsVisibleOnly(o)
    return o and o.VisibleCheck==true and (o.VisibilityMode=="VisibleOnly" or o.VisibilityMode=="Visible Only")
end
local function hiddenOnly(o) return o.VisibleCheck==true and not Chams.IsVisibleOnly(o) end
local DEFAULTS = { Theme="Mono", OthersMode="Shader", VisibleCheck=false, VisibilityMode="HiddenOnly", Outline=true, ThroughWalls=true, TeamCheck=false,
    MaxDistance=math.huge, SelfChams=false, SelfMode="Shader", UseShader=true }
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
    local self=setmetatable({Options=o,_enabled=false,_highlights={},_edits={},_mono={},_slices={},_targets={},_ignore={},
        _clock=0,_elapsed=0,_shaderReady=false,_mask={0,0,0,0},_uniforms={},_status="Off"},Chams)
    settings(self)
    return self
end
function Chams:IsShaderActive() return self._shaderReady end
function Chams:GetStatus()
    if self._enabled and self.Options.VisibleCheck and self.Options.Others~=false then
        if Chams.IsVisibleOnly(self.Options) then return "Visible only" end
        if self._wallError then return "Mask unavailable" end
        return "Hidden areas"
    end
    if self._enabled and self.Options.OthersMode~="Shader" and not self._shaderReady then return self.Options.OthersMode end
    return self._status
end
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
    if o.UseShader==false then return false end
    if o.SelfChams and o.SelfMode=="Shader" then return true end
    if o.Others==false or o.OthersMode~="Shader" then return false end
    local theme=resolve(o.Theme)
    return not hiddenOnly(o) or theme.Pattern~="Mono"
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
-- Per-character bounds and depth-tested coverage. Never apply a whole-character
-- Highlight or edit the target's materials when only hidden fragments are requested.
local Surface = {}
do
    local function bounds(model,cam)
        if not cam or not model.PrimaryPart and not model:FindFirstChildWhichIsA("BasePart") then return end
        local view=cam.ViewportSize
        if not view or view.X<=0 or view.Y<=0 then return end
        local cf,size=model:GetBoundingBox()
        local hx,hy,hz=size.X*.5,size.Y*.5,size.Z*.5
        local left,top,right,bottom,far=math.huge,math.huge,-math.huge,-math.huge,0
        for i=0,7 do
            local v=cf*Vector3.new(i%2==0 and -hx or hx,math.floor(i/2)%2==0 and -hy or hy,i<4 and -hz or hz)
            local p=cam:WorldToViewportPoint(v)
            if p.Z<=0.05 then return end
            left=math.min(left,p.X);top=math.min(top,p.Y)
            right=math.max(right,p.X);bottom=math.max(bottom,p.Y)
            far=math.max(far,(v-cam.CFrame.Position).Magnitude)
        end
        if right<=0 or bottom<=0 or left>=view.X or top>=view.Y or right-left<1 or bottom-top<1 then return end
        return left,top,right,bottom,far+1
    end
    Surface.bounds=bounds
    function Surface.clear(self,player)
        local state=self._slices[player]
        if state then
            for _,f in ipairs(state.pool) do f:Destroy() end
            self._slices[player]=nil
        end
    end
    function Surface.close(self)
        for player in pairs(self._slices) do Surface.clear(self,player) end
        if self._wallGui then self._wallGui:Destroy();self._wallGui=nil end
    end
    local function hide(s,n)
        for i=n+1,s.used do s.pool[i].Visible=false end
        s.used=n
    end
    local function layer(self)
        if self._wallGui and self._wallGui.Parent then return self._wallGui end
        local parent=lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
        if not parent then return end
        local gui=Instance.new("ScreenGui")
        gui.Name="XoneScriptK_WallMask";gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
        gui.DisplayOrder=-2;gui.ZIndexBehavior=Enum.ZIndexBehavior.Global;gui.Parent=parent
        self._wallGui=gui
        return gui
    end
    local function row(s,n,x,y,w,h,color,alpha)
        if w<=0 or h<=0 then return n end
        n+=1
        local f=s.pool[n]
        if not f then
            f=Instance.new("Frame");f.Name="Covered";f.BorderSizePixel=0
            f.Parent=s.gui;s.pool[n]=f
        end
        f.Size=UDim2.fromOffset(w,h);f.Position=UDim2.fromOffset(x,y)
        f.BackgroundColor3=color;f.BackgroundTransparency=1-alpha;f.Visible=true
        return n
    end
    local function stateFor(self,player,model)
        local old=self._slices[player]
        if old and old.model==model and old.gui.Parent then return old end
        if old then Surface.clear(self,player) end
        local gui=layer(self);if not gui then return end
        local target,blocker=RaycastParams.new(),RaycastParams.new()
        target.FilterType=Enum.RaycastFilterType.Include
        blocker.FilterType=Enum.RaycastFilterType.Exclude
        target.IgnoreWater=true;blocker.IgnoreWater=true
        local s={model=model,gui=gui,target=target,blocker=blocker,used=0,pool={},body={},a={},b={}}
        self._slices[player]=s
        return s
    end
    local function covered(s,cam,x,y,far)
        -- First surface of the avatar on this camera ray, not the centre of the limb.
        local ray=cam:ViewportPointToRay(x,y,0)
        local o,u=ray.Origin,ray.Direction
        local front=Workspace:Raycast(o,u*far,s.target)
        if not front or front.Distance<=0.06 then return false end
        local dist=front.Distance-0.035
        local hit=Workspace:Raycast(o,u*dist,s.blocker)
        if not hit then return false end
        -- Fail closed on transparent helpers, non-solid panes and other characters.
        local wall=hit.Instance
        if wall:IsA("Terrain") then return true end
        if not wall:IsA("BasePart") or wall.Transparency>0.05 or wall.LocalTransparencyModifier>0.05 then return false end
        return hit.Distance<dist
    end
    local function matches(part)
        return part:IsA("BasePart") and part.Name~="HumanoidRootPart" and part.Transparency<0.99
            and part.LocalTransparencyModifier<0.99 and not part:GetAttribute("XoneScriptKESP_MeshCham")
    end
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
    local function render(self,s,model,cam,l,t,r,b,far,mode,base,allowKey,ignore,limitRows)
        table.clear(s.body)
        for _,part in ipairs(model:GetDescendants()) do
            if matches(part) and part.CanQuery~=false then table.insert(s.body,part) end
        end
        if #s.body==0 then hide(s,0);return end
        s.target.FilterDescendantsInstances=s.body
        s.blocker.FilterDescendantsInstances=ignore
        local width,height=r-l,b-t
        local x0,x1=math.max(0,math.floor(l)),math.min(cam.ViewportSize.X,math.ceil(r))
        local y0,y1=math.max(0,math.floor(t)),math.min(cam.ViewportSize.Y,math.ceil(b))
        local ny=math.clamp(math.floor((y1-y0)/2),1,limitRows)
        local nx=math.clamp(math.floor(ny*(x1-x0)/math.max(1,y1-y0)+.5),1,limitRows)
        nx=math.min(nx,math.max(1,math.floor((x1-x0)/2)))
        local dx,dy=(x1-x0)/nx,(y1-y0)/ny
        local upper,lower=s.a,s.b
        local n=0
        local mono=self._theme.Pattern=="Mono"
        local key=allowKey and not mono and mode=="Shader" and self._shaderReady
        local alpha=key and 1 or self._opacity
        if self._opacity<=0 then hide(s,0);return end
        -- Top and bottom corners shared across neighbouring cells, plus a centre test.
        for j=0,ny do
            local y=math.floor(y0+j*dy+.5)
            for i=0,nx do
                local x=math.floor(x0+i*dx+.5)
                lower[i]=covered(s,cam,x,y,far)
            end
            if j>0 then
                local yPrev=math.floor(y0+(j-1)*dy+.5)
                local cy=(y+yPrev)*.5
                local color=mono and Surface.ramp((cy-t)/height,self._brightness) or (key and KEY_COLOR or base)
                local start
                for i=0,nx do
                    local x=math.floor(x0+i*dx+.5)
                    local solid=i<nx and upper[i] and upper[i+1] and lower[i] and lower[i+1]
                        and covered(s,cam,(x+math.floor(x0+(i+1)*dx+.5))*.5,cy,far)
                    if solid and not start then start=x end
                    if start and not solid then
                        n=row(s,n,start,yPrev,x-start,y-yPrev,color,alpha)
                        start=nil
                    end
                end
            end
            upper,lower=lower,upper
        end
        hide(s,n)
    end
    function Surface.draw(self,player,model,mode,flat,ignore,rows)
        local cam=Workspace.CurrentCamera
        local l,t,r,b,far=bounds(model,cam)
        if not l then Surface.clear(self,player);return end
        local s=stateFor(self,player,model)
        if not s then return end
        render(self,s,model,cam,l,t,r,b,far,mode,flat,true,ignore,rows)
    end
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
    for part,old in pairs(state.parts) do revert(part,old) end
    self._edits[player]=nil
end
local function clearMono(self,player)
    local gradients=self._mono[player]
    if gradients then
        for _,h in pairs(gradients) do h:Destroy() end
        self._mono[player]=nil
    end
end
local function clearHighlight(self,player)
    local h=self._highlights[player]
    if h then h:Destroy();self._highlights[player]=nil end
end
function Chams:_remove(player)
    clearHighlight(self,player);clearMat(self,player);clearMono(self,player);Surface.clear(self,player)
end
local function applicable(p)
    return p:IsA("BasePart") and p.Name~="HumanoidRootPart" and not p:GetAttribute("XoneScriptKESP_MeshCham")
end
local function updateMat(self,player,model,material)
    local state=self._edits[player]
    if state and state.model~=model then clearMat(self,player);state=nil end
    if not state then state={parts={},model=model};self._edits[player]=state end
    for part,old in pairs(state.parts) do
        if not part:IsDescendantOf(model) then revert(part,old);state.parts[part]=nil end
    end
    for _,part in ipairs(model:GetDescendants()) do
        if applicable(part) then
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
-- A non-shader client cannot place a UIGradient on a Highlight. Use one grey level
-- per body part instead of flashing the whole avatar from white to black.
local function monoParts(self,player,model,depth)
    local group=self._mono[player]
    if not group then group={};self._mono[player]=group end
    for part,h in pairs(group) do
        if not part:IsDescendantOf(model) then h:Destroy();group[part]=nil end
    end
    for _,part in ipairs(model:GetChildren()) do
        if applicable(part) then
            local h=group[part]
            if not h or not h.Parent then
                h=Instance.new("Highlight");h.Name="XoneScriptK_Gray";h.Adornee=part
                h.Parent=self._folder;group[part]=h
            end
            h.DepthMode=depth;h.FillColor=Surface.ramp(Surface.fraction(model,part),self._brightness)
            h.FillTransparency=1-self._opacity
            h.OutlineColor=self._c;h.OutlineTransparency=self.Options.Outline and .45 or 1
        end
    end
end
local function pushRects(self,targets)
    if self._theme.Pattern~="Mono" or not self._shaderReady then return end
    local cam=Workspace.CurrentCamera
    local n=0
    for _,p in ipairs(targets) do
        if p.active and p.mode=="Shader" and not p.wall and cam then
            local l,t,r,b=Surface.bounds(p.char,cam)
            if l then
                n+=1
                local name="body"..n
                local prev=self._uniforms[name]
                local x,y,w,h=math.floor(l),math.floor(t),math.ceil(r-l),math.ceil(b-t)
                if not prev or x~=prev[1] or y~=prev[2] or w~=prev[3] or h~=prev[4] then
                    self:_uniform(name,{x,y,w,h})
                end
                if n==12 then break end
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
    local flat=pulse(self._a,self._b,self._clock,self._speed,self._brightness)
    local normalDepth=o.ThroughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    local visibleOnly=Chams.IsVisibleOnly(o)
    local wallOnly=hiddenOnly(o)
    local targets,ignore=self._targets,self._ignore
    table.clear(ignore)
    local total,hidden=0,0
    for _,player in ipairs(Players:GetPlayers()) do
        local char=player.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if char then ignore[#ignore+1]=char end
        if char and char.Parent and (not hum or hum.Health>0) and self:_shouldShow(player,char) then
            total+=1
            local entry=targets[total] or {}
            targets[total]=entry
            entry.player,entry.char,entry.active=player,char,true
            entry.mode=player==lp and o.SelfMode or o.OthersMode
            entry.wall=player~=lp and wallOnly
            if entry.wall then hidden+=1 end
        else self:_remove(player) end
    end
    for j=#targets,total+1,-1 do targets[j]=nil end
    if self._shaderReady and self._theme.Pattern=="Mono" then
        local ok,err=pcall(pushRects,self,targets)
        if not ok then self:_fallback(err) end
    end
    local rows=math.clamp(math.floor(math.sqrt(1800/math.max(1,hidden))),7,36)
    for _,entry in ipairs(targets) do
        local player,char=entry.player,entry.char
        if entry.wall then
            -- Never mix the full silhouette into a partial result, even if ray queries fail.
            clearHighlight(self,player);clearMat(self,player);clearMono(self,player)
            if self._opacity==0 then Surface.clear(self,player)
            else
                local ok,err=pcall(Surface.draw,self,player,char,entry.mode,flat,ignore,rows)
                if not ok then
                    Surface.clear(self,player)
                    if not self._wallError then warn("[XoneScriptK] Wall mask unavailable: "..tostring(err)) end
                    self._wallError=true
                end
            end
        else
            Surface.clear(self,player)
            -- Occluded clips highlights (fill AND outline) against the depth buffer, not the root point.
            -- Native material overrides already obey the renderer's normal depth test.
            local depth=(visibleOnly and player~=lp) and Enum.HighlightDepthMode.Occluded or normalDepth
            local mat=materials[entry.mode]
            if mat then
                clearHighlight(self,player);clearMono(self,player)
                updateMat(self,player,char,mat)
            elseif not self._shaderReady and self._theme.Pattern=="Mono" then
                clearHighlight(self,player);clearMat(self,player)
                monoParts(self,player,char,depth)
            else
                clearMono(self,player);clearMat(self,player)
                local h=self._highlights[player]
                if not h or not h.Parent then
                    if h then h:Destroy() end
                    h=Instance.new("Highlight");h.Name="XoneScriptKChams_Highlight"
                    h.Parent=self._folder;self._highlights[player]=h
                end
                local shaded=self._shaderReady and self._opacity>0
                h.Adornee=char;h.DepthMode=depth
                h.FillColor=shaded and KEY_COLOR or flat
                h.FillTransparency=shaded and 0 or 1-self._opacity*0.75
                h.OutlineColor=self._c;h.OutlineTransparency=o.Outline and 0.3 or 1
            end
        end
    end
    if hidden==0 and self._wallGui then Surface.close(self) end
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
        local step=hiddenOnly(self.Options) and 1/24 or 1/30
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
    for player in pairs(self._highlights) do self:_remove(player) end
    for player in pairs(self._edits) do clearMat(self,player) end
    for player in pairs(self._mono) do clearMono(self,player) end
    Surface.close(self)
    table.clear(self._targets);table.clear(self._ignore)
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
    self.Options=o; self._wallError=nil; settings(self)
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
    local lastOptions,lastUseOthers,lastVersion,lastType,lastWall,lastMode
    local function updateMask()
        if not instance then return end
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
        local useWall=o and o.VisibleCheck and not XoneScriptKChams.IsVisibleOnly(o)
        if not (ScreenGui and ESPConfig.Enabled and c and c.Enabled and o and (c.Type=="Shader" or useWall) and (useOthers or o.SelfChams)) then
            if instance then ShaderBridge.stop() end
            return
        end
        if not instance or o~=lastOptions or useOthers~=lastUseOthers or lastVersion~=_configVersion or lastType~=c.Type or lastWall~=o.VisibleCheck or lastMode~=o.VisibilityMode then
            local opts=table.clone(o);opts.Others=useOthers
            lastType,lastWall,lastMode=c.Type,o.VisibleCheck,o.VisibilityMode
            if c.Type~="Shader" then
                opts.UseShader=false;opts.SelfChams=false
                local legacy=c[c.Type]
                local color=legacy and (legacy.FillColor or legacy.Color) or Color3.fromRGB(255,255,255)
                opts.Theme={Pattern="Flow",A=color,B=color,C=color}
                opts.Opacity=1-((legacy and (legacy.FillTransparency or legacy.Transparency)) or 0.25)
                if opts.Opacity<=0 then opts.Opacity=0.75 end
            end
            if instance then
                instance:Configure(opts)
            else
                instance=XoneScriptKChams.new(opts)
                updateMask()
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
        if c.Type~="Shader" and not c.Shader.VisibleCheck then return c.Type end
        if c.Type~="Shader" and XoneScriptKChams.IsVisibleOnly(c.Shader) then return "Visible only" end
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
        p.ChamParts=nil;p.ChamModel=nil;p.ChamLast=nil
    end
    function PreviewChams.step(p,v,now,force)
        local c=ESPConfig.Chams
        local active=c and c.Enabled and c.Type=="Shader" and c.Shader
        if not active then PreviewChams.restore(p);return end
        if p.OldPanel then p.OldPanel.Visible=false end
        local model=v:FindFirstChildOfClass("Model")
        if p.ChamModel~=model then PreviewChams.restore(p) end
        if not model then return end
        if not force and p.ChamLast and now-p.ChamLast<1/24 then return end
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
        local mat=Enum.Material[o.OthersMode=="Shader" and "SmoothPlastic" or (o.OthersMode or "SmoothPlastic")]
        local alpha=math.clamp(tonumber(o.Opacity) or 0.92,0,1)
        for part,original in pairs(p.ChamParts) do
            if part.Parent and original[1] then
                part.Color=original[1]:Lerp(XoneScriptKChams.PreviewColor(o,now,model,part),alpha)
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
			if obj.Filling or obj.PreviewFill then FillFX.hide(obj) end
			obj.Filling=false
			return
		end
		obj.Filling=true
		if not obj.PreviewFill then fill.Visible=true end
		local mode=GetCfg("BoxFill.Gradient.Mode")
		local dir=GetCfg("BoxFill.Gradient.Direction")=="Left" and -1 or 1
		local speed=math.clamp(tonumber(GetCfg("BoxFill.Gradient.AnimSpeed")) or 1,0.2,3)
		local opacity=math.clamp(tonumber(GetCfg("BoxFill.Opacity")) or 1,0,1)
		local t=now*speed
		local sweep=mode=="Flow" or mode=="Both"
		if GetCfg("BoxFill.Gradient.Enabled") then
			fill.BackgroundTransparency=1-opacity
			fill.BackgroundColor3=white
			grad.Enabled=true
			stops(obj,grad,force)
			local angle=GetCfg("BoxFill.Gradient.Rotation") or 90
			if mode=="Rotate" or mode=="Both" then
				angle=(angle+t*70*dir)%360
			elseif mode==nil and GetCfg("BoxFill.Gradient.Animated") then
				-- Pre-1.3 Speed is degrees / second, not a multiplier.
				angle=(angle+now*(GetCfg("BoxFill.Gradient.Speed") or 125)*dir)%360
			end
			grad.Rotation=angle
			grad.Offset=sweep and Vector2.new(math.sin(t*1.6)*0.35*dir,0) or zero
		else
			grad.Enabled=false; grad.Offset=zero; grad.Rotation=0
			fill.BackgroundColor3=GetCfg("BoxFill.Color")
			local fade=math.clamp(1-(math.min(width,height)/60),0,0.45)
			fill.BackgroundTransparency=1-(1-math.max(0,GetCfg("BoxFill.Transparency")-fade))*opacity
		end
		if sweep and opacity>0 then
			local band=obj.Sweep or makeBand(obj)
			local phase=(t*0.55)%1
			if dir<0 then phase=1-phase end
			band.Position=UDim2.new(-0.38+phase*1.38,0,0,0)
			band.BackgroundTransparency=1-opacity
			obj.Clip.Visible=true
		elseif obj.Clip then obj.Clip.Visible=false end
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
		obj.Bones=nil; obj.BoneOutlines=nil; obj.ActiveBones=0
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
		local midpoint=UDim2.new(0,originX+a.X+t*dx,0,originY+a.Y+t*dy)
		local angle=math.deg(math.atan2(dy,dx))
		local line=obj.Bones[index] or stroke(obj.Container,index,false)
		obj.Bones[index]=line
		line.Size=UDim2.new(0,len+thickness,0,thickness)
		line.Position=midpoint; line.Rotation=angle; line.BackgroundColor3=color; line.Visible=true
		local border=obj.BoneOutlines[index]
		if outline then
			border=border or stroke(obj.Container,index,true)
			obj.BoneOutlines[index]=border
			border.Size=UDim2.new(0,len+thickness+2,0,thickness+2)
			border.Position=midpoint; border.Rotation=angle; border.BackgroundColor3=edge; border.Visible=true
		elseif border then border.Visible=false end
		return true
	end

	function Bones.render(obj,model,camera,viewport,scale)
		if not (GetCfg("Skeleton.Enabled") and model and camera and model:IsA("Model")) then
			Bones.hide(obj); return
		end
		local rig = model:FindFirstChild("UpperTorso") and r15 or (model:FindFirstChild("Torso") and r6)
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
		if not obj.Bones then obj.Bones={};obj.BoneOutlines={};obj.Joints={} end
		local joints=obj.Joints
		local color,edge=GetCfg("Skeleton.Color"),GetCfg("Skeleton.OutlineColor")
		local outline=GetCfg("Skeleton.Outline")==true
		local thick=math.clamp(tonumber(GetCfg("Skeleton.Thickness")) or 1,1,5)
		local count=0
		for i,node in ipairs(rig) do
			local p=model:FindFirstChild(node[1])
			if not p and node[4] then p=model:FindFirstChild(node[4]) end
			local point
			if p and p:IsA("BasePart") then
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
		if not preview then return end
		PreviewChams.restore(preview)
		restore(preview.NameFX); restore(preview.DistFX)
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
		if not force and (not p.Root.Visible or (p.UI and not p.UI:IsEffectivelyVisible(p.Root))) then return end
		local style = GetCfg("TextOutline") ~= false and GetCfg("TextOutlineStyle") or "None"
		local color = GetCfg("TextOutlineColor") or GetCfg("Outlines.Color")
		p.Text.TextSize = GetCfg("TextSize")
		p.DistanceText.TextSize = GetCfg("Distance.TextSize")
		TextFX.draw(p, now, GetCfg("Names"), GetCfg("Distance.Enabled"), style, color)
		local v=p.View.Viewport
		if not v or not v.Parent then Bones.hide(p);PreviewChams.restore(p);return end
		PreviewChams.step(p,v,now,force)
		local scale=p.UI and p.UI:_GetUIScaleOf(v) or 1
		if not scale or scale<=0 then scale=1 end
		local size=p.Root.AbsoluteSize
		if p.BoxFillGradient then FillFX.render(p,now,size.X/scale,size.Y/scale,force) end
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
		BeginConfigCacheFrame()
		TextFX.previewStep(os.clock(),true)
		return true
	end
end
-- Both names bind the same view. Existing 1.2 scripts do not need to be rewritten.
XoneScriptKESP.BindVisualPreview = XoneScriptKESP.BindTextPreview

-- ─── CreateESPObj ────────────────────────────────────────────────────────────
local CreateESPObj = LPHNoVirtualize(function(name)
	local espObj = {
		Visible = false, Lines = {}, Outlines = {},
		CornerLines = {}, CornerOutlines = {}, FlagLabels = {},
		LastVisCheck = 0, CachedModelVisible = true,
	}

	local container = Instance.new("Frame")
	container.BackgroundTransparency = 1
	container.Name   = "XoneScriptKESP_Obj"
	container.Parent = ScreenGui
	espObj.Container = container

	local boxFill = Instance.new("Frame")
	boxFill.BorderSizePixel = 0; boxFill.ZIndex = 0; boxFill.Visible = false
	boxFill.Parent = container
	espObj.BoxFill = boxFill

	local fillGradient = Instance.new("UIGradient")
	fillGradient.Parent = boxFill
	espObj.BoxFillGradient = fillGradient

	local glow = Instance.new("ImageLabel")
	glow.Name="Glow"; glow.Position=UDim2.new(0,-23,0,-23); glow.Size=UDim2.new(1,46,1,46)
	glow.BackgroundTransparency=1; glow.BorderSizePixel=0
	glow.Image="rbxassetid://18245826428"; glow.ImageColor3=Color3.fromRGB(255,255,255)
	glow.ImageTransparency=0.8; glow.ScaleType=Enum.ScaleType.Slice
	glow.SliceCenter=Rect.new(Vector2.new(21,21),Vector2.new(80,80))
	glow.Visible=false; glow.ZIndex=1; glow.Parent=container
	local glowGradient = Instance.new("UIGradient"); glowGradient.Rotation=90; glowGradient.Parent=glow
	espObj.Glow=glow; espObj.GlowGradient=glowGradient

	for i=1,4 do
		local l,o = CreateLine(container)
		espObj.Lines[i]=l; espObj.Outlines[i]=o
	end
	for i=1,8 do
		local l,o = CreateLine(container)
		l.Visible=false; o.Visible=false
		espObj.CornerLines[i]=l; espObj.CornerOutlines[i]=o
	end

	local function SetupLabel(label)
		label.BackgroundTransparency = 1
		label.Size        = UDim2.new(0,100,0,ESPConfig.TextSize)
		label.Font        = _fontMap[ESPConfig.Font] or Enum.Font.Code
		if ESPFonts.Loaded[ESPConfig.Font] then label.FontFace = ESPFonts.Loaded[ESPConfig.Font] end
		label.TextSize    = ESPConfig.TextSize
		label.TextColor3  = ESPConfig.TextColor
		label.TextStrokeTransparency = 1
		label.ZIndex      = 2
		label.Parent      = container
		local stroke = Instance.new("UIStroke")
		stroke.Thickness    = 1
		stroke.Color        = ESPConfig.TextOutlineColor or ESPConfig.Outlines.Color
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Enabled      = ESPConfig.TextOutline
		stroke.Parent       = label
		labelStrokeMap[label] = stroke
	end

	local nameText = Instance.new("TextLabel"); SetupLabel(nameText)
	nameText.TextYAlignment=Enum.TextYAlignment.Bottom; nameText.RichText=true
	nameText.Text=name; nameText.Visible=ESPConfig.Names
	espObj.Text=nameText
	espObj.TeamText=nil; espObj.TeamTextStroke=nil; espObj.FriendlyText=nil; espObj.FriendlyTextStroke=nil

	local distText = Instance.new("TextLabel"); SetupLabel(distText)
	distText.TextYAlignment=Enum.TextYAlignment.Top; distText.Visible=false
	espObj.DistanceText=distText

	local weaponText = Instance.new("TextLabel"); SetupLabel(weaponText)
	weaponText.TextYAlignment=Enum.TextYAlignment.Top; weaponText.Visible=false
	espObj.WeaponText=weaponText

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

	local healthText = Instance.new("TextLabel"); SetupLabel(healthText)
	healthText.TextYAlignment=Enum.TextYAlignment.Center; healthText.ZIndex=3; healthText.Visible=false
	espObj.HealthText=healthText

	for i=1,5 do
		local flag = Instance.new("TextLabel"); SetupLabel(flag)
		flag.TextSize = ESPConfig.Flags.TextSize
		flag.Font     = _fontMap[ESPConfig.Flags.Font] or Enum.Font.Code
		if ESPFonts.Loaded[ESPConfig.Flags.Font] then flag.FontFace = ESPFonts.Loaded[ESPConfig.Flags.Font] end
		flag.Visible  = false
		espObj.FlagLabels[i] = flag
	end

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
	espObj.Adornments={}; espObj.Highlight=nil

	espObj.Destroy = function()
		container:Destroy()
		if espObj.Highlight  then espObj.Highlight:Destroy() end
		if espObj.MeshShell  then espObj.MeshShell:Destroy() end
		for _, a in pairs(espObj.Adornments) do a:Destroy() end
		if espObj.ArrowInner  then espObj.ArrowInner:Destroy() end
		if espObj.ArrowOutline then espObj.ArrowOutline:Destroy() end
		if espObj.ArrowName   then espObj.ArrowName:Destroy() end
		if espObj.ArrowDist   then espObj.ArrowDist:Destroy() end
	end
	return espObj
end)

-- ─── UpdateESPObj ────────────────────────────────────────────────────────────
local UpdateESPObj = LPHNoVirtualize(function(
	espObj, position, size, name, distanceStuds,
	instance, resolvedHumanoid,        -- humanoid pre-resolved by caller
	isCheap, nonHuman, noStatus, configOverride, onScreen
)
	-- Set active config
	_currentConfigOverride = configOverride
	if configOverride then
		local ovc = _overrideCfgVersions[configOverride]
		if ovc ~= _configVersion then
			_overrideCfgCaches[configOverride] = {}
			_overrideCfgVersions[configOverride] = _configVersion
		end
		_cfgCache = _overrideCfgCaches[configOverride]
		if not _cfgCache then _cfgCache = {}; _overrideCfgCaches[configOverride] = _cfgCache end
	else
		if _defaultCfgVersion ~= _configVersion then
			table.clear(_defaultCfgCache); _defaultCfgVersion = _configVersion
		end
		_cfgCache = _defaultCfgCache
	end

	local _now    = tick()
	local humanoid = resolvedHumanoid   -- use pre-resolved value

	-- Resolve playerOwner once
	local playerOwner = (not nonHuman and instance:IsA("Model"))
		and Players:GetPlayerFromCharacter(instance) or nil

	-- ── Chams ──────────────────────────────────────────────────────────────
	local isDead       = (humanoid and humanoid.Health <= 0)
	local chamsEnabled = GetCfg("Chams.Enabled")
	-- Shader owns its own Highlights. Release the old type before displaying it.
    local check=playerOwner and playerOwner~=LocalPlayer and ESPConfig.Chams.Enabled and ESPConfig.Chams.Shader
    local visibleOnly=check and XoneScriptKChams.IsVisibleOnly(check)
    if chamsEnabled and not isDead and GetCfg("Chams.Type")~="Shader"
        and (not check or not check.VisibleCheck or (visibleOnly and XoneScriptKChams.AllowsOther(check,playerOwner,instance))) then
		local chamType = GetCfg("Chams.Type")

		if chamType == "Highlight" and (instance:IsA("Model") or instance:IsA("BasePart")) then
			if espObj.MeshShell then espObj.MeshShell:Destroy(); espObj.MeshShell=nil; espObj.MeshHighlight=nil end
			if not espObj.Highlight then espObj.Highlight = Instance.new("Highlight") end
			local h = espObj.Highlight
			h.Parent             = ChamsContainer
			h.Adornee            = instance
			h.FillColor          = GetCfg("Chams.Highlight.FillColor")
			h.FillTransparency   = GetCfg("Chams.Highlight.FillTransparency")
			h.OutlineColor       = GetCfg("Chams.Highlight.OutlineColor")
			h.OutlineTransparency= GetCfg("Chams.Highlight.OutlineTransparency")
			h.DepthMode          = (visibleOnly or GetCfg("Chams.Highlight.VisibleCheck")) and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
			h.Enabled            = true
			if espObj.Adornments then for _, a in pairs(espObj.Adornments) do a.Visible=false end end

		elseif chamType == "Adornment" then
			if espObj.Highlight then espObj.Highlight:Destroy(); espObj.Highlight=nil end
			if espObj.MeshShell then espObj.MeshShell:Destroy(); espObj.MeshShell=nil; espObj.MeshHighlight=nil end

			local parts    = instance:IsA("Model") and instance:GetChildren() or {instance}
			local idx      = 0
			local visCheck = GetCfg("Chams.Adornment.VisibleCheck")
			local visRate  = GetCfg("VisibilityCheckRate") or 0.1
			local shouldUpdate = (_now - (espObj.LastVisCheck or 0)) > visRate

			if visCheck and shouldUpdate then
				espObj.LastVisCheck = _now
				local ignore = {UIContainer}
				if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
				if instance:IsA("Model") then
					for _, v in ipairs(instance:GetDescendants()) do table.insert(ignore,v) end
				else table.insert(ignore, instance) end
				local root = instance:IsA("Model")
					and (instance.PrimaryPart or instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChildWhichIsA("BasePart"))
					or instance
				if root and root:IsA("BasePart") then
					espObj.CachedModelVisible = (#Camera:GetPartsObscuringTarget({root.Position}, ignore) == 0)
				end
			end

			local finalColor = (visCheck and espObj.CachedModelVisible)
				and GetCfg("Chams.Adornment.VisibleColor") or GetCfg("Chams.Adornment.Color")
			for _, p in ipairs(parts) do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
					idx = idx + 1
					local a = espObj.Adornments[idx]
					if not a then
						a = Instance.new("BoxHandleAdornment"); a.Name="XoneScriptKESP_Cham"; a.Parent=ChamsContainer
						espObj.Adornments[idx] = a
					end
					a.Adornee    = p; a.Size = p.Size; a.Color3 = finalColor
					a.Transparency = GetCfg("Chams.Adornment.Transparency")
					a.AlwaysOnTop  = not visibleOnly and GetCfg("Chams.Adornment.AlwaysOnTop")
					a.ZIndex=10; a.Visible=true
				end
			end
			for i=idx+1,#espObj.Adornments do espObj.Adornments[i].Visible=false end

		elseif chamType == "MeshChams" then
			if not playerOwner then
				if espObj.MeshShell then espObj.MeshShell:Destroy(); espObj.MeshShell=nil; espObj.MeshHighlight=nil end
			else
				if espObj.Highlight then espObj.Highlight:Destroy(); espObj.Highlight=nil end
				if espObj.Adornments then for _, a in pairs(espObj.Adornments) do a.Visible=false end end

				if not espObj.MeshShell or not espObj.MeshShell.Parent then
					if espObj.MeshShell then espObj.MeshShell:Destroy(); espObj.MeshShell=nil; espObj.MeshHighlight=nil end
					CleanupCharacterMeshChams(instance)

					local r6Parts  = {"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
					local r15Parts = {"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
					local hInst    = instance:FindFirstChild("Humanoid")
					local bodyParts = (hInst and hInst.RigType == Enum.HumanoidRigType.R15) and r15Parts or r6Parts

					local shellModel = Instance.new("Model")
					shellModel.Name = "XoneScriptKESP_ChamShells"
					shellModel:SetAttribute("XoneScriptKESP_MeshCham", true)
					shellModel:SetAttribute("XoneScriptKESP_RunId",    CurrentRunId)
					shellModel.Parent = instance

					for _, partName in ipairs(bodyParts) do
						local realPart = instance:FindFirstChild(partName)
						if realPart and realPart:IsA("BasePart") then
							local shell = Instance.new("Part")
							shell.Name = "XoneScriptKESP_ChamShell_"..partName
							shell:SetAttribute("XoneScriptKESP_MeshCham", true)
							shell:SetAttribute("XoneScriptKESP_RunId",    CurrentRunId)
							shell.Size=realPart.Size*1.015; shell.Transparency=0.9999999
							shell.CastShadow=false; shell.CanCollide=false; shell.CanQuery=false
							shell.CanTouch=false; shell.Anchored=false; shell.Massless=true
							shell.CFrame=realPart.CFrame; shell.Parent=shellModel
							local weld=Instance.new("Weld"); weld.Part0=shell; weld.Part1=realPart
							weld.C0=CFrame.new(); weld.C1=CFrame.new(); weld.Parent=shell
						end
					end

					local hl = Instance.new("Highlight")
					hl.Name="XoneScriptKESP_ChamShellHighlight"
					hl:SetAttribute("XoneScriptKESP_MeshCham",true)
					hl:SetAttribute("XoneScriptKESP_RunId",   CurrentRunId)
					hl.Adornee=shellModel; hl.Parent=shellModel
					espObj.MeshShell=shellModel; espObj.MeshHighlight=hl
				end

				if espObj.MeshHighlight then
					local hl = espObj.MeshHighlight
					hl.FillColor          = GetCfg("Chams.MeshChams.FillColor")
					hl.FillTransparency   = GetCfg("Chams.MeshChams.FillTransparency")
					hl.OutlineColor       = GetCfg("Chams.MeshChams.OutlineColor")
					hl.OutlineTransparency= GetCfg("Chams.MeshChams.OutlineTransparency")
					hl.DepthMode          = (visibleOnly or GetCfg("Chams.MeshChams.VisibleCheck")) and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
					hl.Enabled            = true
				end
			end
		end
	else
		if espObj.Highlight then espObj.Highlight:Destroy(); espObj.Highlight=nil end
		if espObj.Adornments then for _, a in pairs(espObj.Adornments) do a.Visible=false end end
		if espObj.MeshShell  then espObj.MeshShell:Destroy(); espObj.MeshShell=nil; espObj.MeshHighlight=nil end
	end

	-- ── ApplyTextOutline (local helper) ────────────────────────────────────
	local function ApplyTextOutline(label, style, color)
		local stroke = labelStrokeMap[label] or label:FindFirstChildOfClass("UIStroke")
		if not stroke then return end
		if style == "None" then stroke.Enabled=false
		else stroke.Enabled=true; stroke.Thickness=1; stroke.Color=color or Color3.fromRGB(0,0,0) end
	end

	-- ── Off-screen arrows ──────────────────────────────────────────────────
	if espObj.ArrowInner and GetCfg("OffScreenArrows.Enabled") and instance:IsA("Model") then
		local rp = instance.PrimaryPart or instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChildWhichIsA("BasePart")
		if rp then
			local sp  = Camera:WorldToViewportPoint(rp.Position)
			local vp  = Camera.ViewportSize
			local cx,cy = vp.X/2, vp.Y/2
			local onVp = sp.Z>0 and sp.X>=0 and sp.X<=vp.X and sp.Y>=0 and sp.Y<=vp.Y
			if not onVp then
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
			else
				espObj.ArrowInner.Visible=false; espObj.ArrowOutline.Visible=false
				espObj.ArrowName.Visible=false;  espObj.ArrowDist.Visible=false
			end
		else
			espObj.ArrowInner.Visible=false; espObj.ArrowOutline.Visible=false
			espObj.ArrowName.Visible=false;  espObj.ArrowDist.Visible=false
		end
	else
		if espObj.ArrowInner then
			espObj.ArrowInner.Visible=false; espObj.ArrowOutline.Visible=false
			espObj.ArrowName.Visible=false;  espObj.ArrowDist.Visible=false
		end
	end

	if not onScreen or not position or not size then
		Bones.hide(espObj)
		if espObj.Filling then FillFX.hide(espObj);espObj.Filling=false end
		espObj.Container.Visible = false
		return
	end

	espObj.Container.Visible = true
	espObj.Container.ZIndex  = nonHuman and 1 or 10
	if GetCfg("Names") then espObj.Text.Text = name end

	local textOutlineStyle = GetCfg("TextOutlineStyle")
	if GetCfg("TextOutline") == false then textOutlineStyle = "None" end
	local textOutlineColor = GetCfg("TextOutlineColor") or GetCfg("Outlines.Color")

	local t        = GetCfg("BoxThickness")
	local o        = GetCfg("Outlines.Thickness")
	local textSize = GetCfg("TextSize")
	local fontName = GetCfg("Font")
	local fontObj  = _fontMap[fontName] or Enum.Font.Code
	local fontLoaded = ESPFonts.Loaded[fontName]
	local boxColor = GetCfg("BoxColor")

	espObj.Text.TextSize=textSize; espObj.Text.Font=fontObj
	if espObj.NameSize ~= textSize then
		espObj.NameSize=textSize; espObj.Text.Size=UDim2.new(0,100,0,textSize)
	end
	if fontLoaded then espObj.Text.FontFace=fontLoaded end
	TextFX.draw(espObj, os.clock(), GetCfg("Names"), not isCheap and GetCfg("Distance.Enabled"), textOutlineStyle, textOutlineColor)

	do
		local distFont=GetCfg("Distance.Font"); local distFontObj=_fontMap[distFont] or Enum.Font.Code
		local distSize=GetCfg("Distance.TextSize") or textSize
		if espObj.DistSize ~= distSize then
			espObj.DistSize=distSize; espObj.DistanceText.Size=UDim2.new(0,100,0,distSize)
		end
		espObj.DistanceText.TextSize=distSize; espObj.DistanceText.Font=distFontObj
		if ESPFonts.Loaded[distFont] then espObj.DistanceText.FontFace=ESPFonts.Loaded[distFont] end
	end
	do
		local wepFont=GetCfg("Weapon.Font"); local wepFontObj=_fontMap[wepFont] or Enum.Font.Code
		espObj.WeaponText.TextSize=GetCfg("Weapon.TextSize") or textSize
		espObj.WeaponText.TextColor3=GetCfg("Weapon.Color"); espObj.WeaponText.Font=wepFontObj
		if ESPFonts.Loaded[wepFont] then espObj.WeaponText.FontFace=ESPFonts.Loaded[wepFont] end
		ApplyTextOutline(espObj.WeaponText, GetCfg("Weapon.OutlineStyle") or textOutlineStyle, textOutlineColor)
	end

	local px,py = math.floor(position.X), math.floor(position.Y)
	local sx,sy = math.floor(size.X),     math.floor(size.Y)
	local x,y   = math.floor(px-sx/2),    math.floor(py-sy/2)

	local health,maxHealth,healthPercent = 100,100,1
	if humanoid then
		health=humanoid.Health; maxHealth=humanoid.MaxHealth
		healthPercent=math.clamp(health/maxHealth,0,1)
	end

	local topOffset,bottomOffset,leftOffset,rightOffset = 0,0,0,0
	if GetCfg("HealthBar.Enabled") and instance:IsA("Model") and humanoid then
		local hpPos     = GetCfg("HealthBar.Position")
		local thickness = GetCfg("HealthBar.Width")+2+GetCfg("HealthBar.SideGap")
		local textExtra = (GetCfg("HealthBar.ShowText") and health < maxHealth) and 20 or 0
		if     hpPos=="Top"    then topOffset    = thickness
		elseif hpPos=="Bottom" then bottomOffset = thickness
		elseif hpPos=="Left"   then leftOffset   = thickness+textExtra
		elseif hpPos=="Right"  then rightOffset  = thickness+textExtra end
	end

	if isCheap then
		Bones.hide(espObj); FillFX.hide(espObj)
		for i=1,8 do espObj.CornerLines[i].Visible=false; espObj.CornerOutlines[i].Visible=false end
		for i=1,4 do espObj.Lines[i].Visible=false; espObj.Outlines[i].Visible=false end
		espObj.HealthBarOutline.Visible=false; espObj.HealthText.Visible=false; espObj.WeaponText.Visible=false
		for _, l in ipairs(espObj.FlagLabels) do l.Visible=false end
		local distUnit=GetCfg("Distance.Unit")
		local distVal=(distUnit=="Meters") and math.floor(distanceStuds/GetCfg("Distance.StudsPerMeter")) or math.floor(distanceStuds)
		espObj.Text.Text=name.." "..distVal..GetCfg("Distance.Ending")
		espObj.Text.Position=UDim2.new(0,px-50,0,py-(textSize/2))
		espObj.Text.Visible=GetCfg("Names"); espObj.DistanceText.Visible=false
		return
	end

	-- Normal lines
	espObj.Lines[1].Position=UDim2.new(0,x,0,y);          espObj.Lines[1].Size=UDim2.new(0,sx,0,t)
	espObj.Lines[2].Position=UDim2.new(0,x,0,y+sy);       espObj.Lines[2].Size=UDim2.new(0,sx+t,0,t)
	espObj.Lines[3].Position=UDim2.new(0,x,0,y);          espObj.Lines[3].Size=UDim2.new(0,t,0,sy)
	espObj.Lines[4].Position=UDim2.new(0,x+sx,0,y);       espObj.Lines[4].Size=UDim2.new(0,t,0,sy+t)

	local boxesEnabled   = GetCfg("Boxes")
	local boxType        = GetCfg("BoxType") or "Normal"
	local useCornerBoxes = boxType == "Corner"
	local outlineStyle   = GetCfg("Outlines.Style")
	if GetCfg("Outlines.Enabled") == false then outlineStyle="None" end
	local outlineColor      = GetCfg("Outlines.Color")
	local outlineThickness  = GetCfg("Outlines.Thickness")
	local hasOutline        = outlineStyle ~= "None"

	local _glowMinDim = math.min(sx,sy)
	if ESPConfig.Glow and boxesEnabled and _glowMinDim >= 20 then
		local glowPad=23; local pulse=math.sin(_now*3)*0.2
		espObj.Glow.Position=UDim2.new(0,x-glowPad,0,y-glowPad)
		espObj.Glow.Size=UDim2.new(0,sx+glowPad*2,0,sy+glowPad*2)
		espObj.Glow.ImageColor3=ESPConfig.GlowColor; espObj.Glow.Visible=true
		espObj.Glow.ImageTransparency=math.clamp((ESPConfig.GlowTransparency or 0.5)+pulse,0,0.95)
	else espObj.Glow.Visible=false end

	if useCornerBoxes then
		local cw=math.max(math.floor(sx*0.25),t*3); local ch=math.max(math.floor(sy*0.25),t*3)
		local cd={{x,y,cw,t},{x,y,t,ch},{x+sx-cw+t,y,cw,t},{x+sx,y,t,ch},{x,y+sy,cw,t},{x,y+sy-ch+t,t,ch},{x+sx-cw+t,y+sy,cw,t},{x+sx,y+sy-ch+t,t,ch}}
		for i=1,8 do
			espObj.CornerLines[i].Position=UDim2.new(0,cd[i][1],0,cd[i][2])
			espObj.CornerLines[i].Size=UDim2.new(0,cd[i][3],0,cd[i][4])
		end
	end

	for i=1,4 do
		espObj.Lines[i].Visible=boxesEnabled and not useCornerBoxes
		espObj.Outlines[i].Visible=boxesEnabled and hasOutline and not useCornerBoxes
		espObj.Outlines[i].Position=UDim2.new(0,-outlineThickness,0,-outlineThickness)
		espObj.Outlines[i].Size=UDim2.new(1,outlineThickness*2,1,outlineThickness*2)
		espObj.Outlines[i].BackgroundTransparency=0
		espObj.Lines[i].BackgroundColor3=boxColor; espObj.Outlines[i].BackgroundColor3=outlineColor
	end
	for i=1,8 do
		espObj.CornerLines[i].Visible=boxesEnabled and useCornerBoxes
		espObj.CornerOutlines[i].Visible=boxesEnabled and hasOutline and useCornerBoxes
		espObj.CornerOutlines[i].Position=UDim2.new(0,-outlineThickness,0,-outlineThickness)
		espObj.CornerOutlines[i].Size=UDim2.new(1,outlineThickness*2,1,outlineThickness*2)
		espObj.CornerOutlines[i].BackgroundTransparency=0
		espObj.CornerLines[i].BackgroundColor3=boxColor; espObj.CornerOutlines[i].BackgroundColor3=outlineColor
	end

	boxStops(espObj,boxesEnabled and not useCornerBoxes,boxColor,x,y,sx,sy)

	-- Animated fill, independent of the outline style.
	if boxesEnabled and GetCfg("BoxFill.Enabled") then
		espObj.BoxFill.Position=UDim2.new(0,x,0,y)
		espObj.BoxFill.Size=UDim2.new(0,sx,0,sy)
	end
	FillFX.render(espObj,os.clock(),sx,sy,false)

	-- Name tags (reuse module-level tables)
	local nameY    = y - textSize - (GetCfg("TextGap") or 0) - topOffset
	local teamOwner = instance:IsA("Model") and playerOwner or nil
	table.clear(_leftTags); table.clear(_rightTags)

	if GetCfg("TeamIndicator.Enabled") and teamOwner and teamOwner.Team then
		local teamTag = GetTeamTag(
			teamOwner,
			GetCfg("TeamIndicator.Compact"),
			GetCfg("TeamIndicator.UseTeamColor"),
			GetCfg("TeamIndicator.Color")
		)
		if teamTag then
			if GetCfg("TeamIndicator.Position")=="Left" then table.insert(_leftTags,teamTag)
			else table.insert(_rightTags,teamTag) end
		end
	end

	local isFriendly = false
	if teamOwner and GetCfg("FriendlyIndicator.Enabled") then
		if GetCfg("FriendlyIndicator.CheckTeam") and LocalPlayer.Team ~= nil and teamOwner.Team == LocalPlayer.Team then
			isFriendly = true
		end
		if not isFriendly and GetCfg("FriendlyIndicator.CheckFriends") then
			local ok, result = pcall(function() return LocalPlayer:IsFriendsWith(teamOwner.UserId) end)
			if ok and result then isFriendly=true end
		end
	end

	if isFriendly then
		local friendlyTag=string.format('<font color="%s">%s</font>',ColorToHex(GetCfg("FriendlyIndicator.Color")),GetCfg("FriendlyIndicator.Text"))
		if GetCfg("FriendlyIndicator.Position")=="Left" then table.insert(_leftTags,friendlyTag)
		else table.insert(_rightTags,friendlyTag) end
	end

	local finalNameText = name
	if #_leftTags > 0  then finalNameText = table.concat(_leftTags," ").." "..finalNameText end
	if #_rightTags > 0 then finalNameText = finalNameText.." "..table.concat(_rightTags," ") end

	if GetCfg("Names") then
		espObj.Text.Text=finalNameText; espObj.Text.Position=UDim2.new(0,px-50,0,nameY); espObj.Text.Visible=true
	else espObj.Text.Visible=false end

	local distGap=GetCfg("Distance.Gap") or 0
	local currentBottomY=y+sy+distGap+bottomOffset
	if GetCfg("Distance.Enabled") then
		espObj.DistanceText.Visible=true; espObj.DistanceText.Position=UDim2.new(0,px-50,0,currentBottomY)
		local distUnit=GetCfg("Distance.Unit")
		local distVal=(distUnit=="Meters") and math.floor(distanceStuds/GetCfg("Distance.StudsPerMeter")) or math.floor(distanceStuds)
		espObj.DistanceText.Text=distVal..GetCfg("Distance.Ending")
		currentBottomY=currentBottomY+(GetCfg("Distance.TextSize") or textSize)+(GetCfg("Weapon.Gap") or 0)
	else espObj.DistanceText.Visible=false end

	-- Weapon
	if GetCfg("Weapon.Enabled") then
		local weaponName=nil
		local holding=instance:FindFirstChild("Holding")
		if holding then
			if holding:IsA("ValueBase") then if holding.Value then weaponName=tostring(holding.Value) end
			else weaponName=holding.Name end
		end
		if (not weaponName or weaponName=="" or weaponName=="nil") and GetCfg("Weapon.UseToolFallback") then
			local tool=instance:FindFirstChildWhichIsA("Tool"); if tool then weaponName=tool.Name end
		end
		if weaponName and weaponName ~= "" and weaponName ~= "nil" then
			espObj.WeaponText.Visible=true; espObj.WeaponText.Text=weaponName
			espObj.WeaponText.Position=UDim2.new(0,px-50,0,currentBottomY)
		else espObj.WeaponText.Visible=false end
	else espObj.WeaponText.Visible=false end

	-- HealthBar
	if GetCfg("HealthBar.Enabled") and instance:IsA("Model") and humanoid then
		local hpPos=GetCfg("HealthBar.Position"); local isHorizontal=(hpPos=="Top" or hpPos=="Bottom")
		local hpWidth=GetCfg("HealthBar.Width"); local hpSideGap=GetCfg("HealthBar.SideGap")
		local hpTextFollowBar=GetCfg("HealthBar.TextFollowBar")
		local hpOutlineStyle=GetCfg("HealthBar.Outline.Style")
		if GetCfg("HealthBar.Outline.Enabled")==false then hpOutlineStyle="None" end
		espObj.HealthBarOutline.Visible=hpOutlineStyle ~= "None"
		espObj.HealthBarOutline.BackgroundTransparency=0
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
		local healthColor=Color3.fromHSV(healthPercent*0.3,1,1)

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
		else espObj.HealthBar.BackgroundColor3=healthColor end

		if showText then
			espObj.HealthText.Visible=true; espObj.HealthText.Text=math.floor(health)
			espObj.HealthText.TextSize=GetCfg("HealthBar.TextSize")
			local hpFont=GetCfg("HealthBar.Font"); local hpFontObj=_fontMap[hpFont] or Enum.Font.Code
			espObj.HealthText.Font=hpFontObj
			if ESPFonts.Loaded[hpFont] then espObj.HealthText.FontFace=ESPFonts.Loaded[hpFont] end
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
		else espObj.HealthText.Visible=false end
	else espObj.HealthBarOutline.Visible=false; espObj.HealthText.Visible=false end

	-- Flags
	for _, label in ipairs(espObj.FlagLabels) do label.Visible=false end
	if GetCfg("Flags.Enabled") and instance:IsA("Model") and not noStatus and humanoid then
		local state=humanoid:GetState()
		local isMoving=humanoid.MoveDirection.Magnitude>0
		local isJumping=(state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.FallingDown or state==Enum.HumanoidStateType.Freefall)
		local isSwimming=state==Enum.HumanoidStateType.Swimming
		local fOptMoving=GetCfg("Flags.Options.Moving"); local fOptJumping=GetCfg("Flags.Options.Jumping")
		local fOptSwimming=GetCfg("Flags.Options.Swimming"); local fOptIdle=GetCfg("Flags.Options.Idle")
		local fColMoving=GetCfg("Flags.Colors.Moving"); local fColJumping=GetCfg("Flags.Colors.Jumping")
		local fColSwimming=GetCfg("Flags.Colors.Swimming"); local fColIdle=GetCfg("Flags.Colors.Idle")
		local flagFont=GetCfg("Flags.Font"); local flagTextSize=GetCfg("Flags.TextSize")
		local flagTextGap=GetCfg("Flags.TextGap"); local flagGap=GetCfg("Flags.Gap") or 2
		local flagSideGap=GetCfg("Flags.SideGap"); local flagPosition=GetCfg("Flags.Position")
		-- reuse a local flags table each call (small, so ok)
		local flags={}
		if isMoving and isJumping and fOptMoving and fOptJumping then table.insert(flags,{text="Moving & Jumping",color=fColMoving})
		elseif isJumping and fOptJumping then table.insert(flags,{text="Jumping",color=fColJumping})
		elseif isMoving and fOptMoving   then table.insert(flags,{text="Moving", color=fColMoving})
		elseif isSwimming and fOptSwimming then table.insert(flags,{text="Swimming",color=fColSwimming})
		elseif fOptIdle then table.insert(flags,{text="Idle",color=fColIdle}) end

		local isRight=flagPosition=="Right"
		local fx=isRight and (x+sx+flagSideGap+rightOffset) or (x-100-flagSideGap-leftOffset)
		local fy=y-flagGap
		if flagFont=="Smallest Pixel-7" then fy=fy-3 end
		local flagsFontObj=_fontMap[flagFont] or Enum.Font.Code; local flagsFontLoaded=ESPFonts.Loaded[flagFont]
		local flagOutlineStyle=GetCfg("Flags.OutlineStyle") or textOutlineStyle
		for i, data in ipairs(flags) do
			local label=espObj.FlagLabels[i]
			if label then
				label.Visible=true; label.Text=data.text; label.TextColor3=data.color
				label.Font=flagsFontObj; if flagsFontLoaded then label.FontFace=flagsFontLoaded end
				label.TextSize=flagTextSize
				label.TextXAlignment=isRight and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
				label.Position=UDim2.new(0,fx,0,fy+(i-1)*(flagTextSize+flagTextGap))
				ApplyTextOutline(label,flagOutlineStyle,textOutlineColor)
			end
		end
	end

	Bones.render(espObj,instance,Camera)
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
local _directoryDirty = true
local function MarkDirectoryDirty() _directoryDirty=true end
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
					newTracked[player.Character]={name=player.Name,Cheap=false}
				end
			end
		end
	end

	for key, config in pairs(ESPConfig.Directories) do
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
				espObj=CreateESPObj(data.name), name=data.name, Cheap=data.Cheap,
				NonHuman=data.NonHuman, NoStatus=data.NoStatus, Config=data.Config,
				PartsList=nil, PartsListDirty=true, Corners=table.create(8), ChildConnections={},
			}
			if inst:IsA("Model") then
				entry.ChildConnections[1]=inst.ChildAdded:Connect(function()
					local t=TrackedInstances[inst]; if t then t.PartsListDirty=true end
				end)
				entry.ChildConnections[2]=inst.ChildRemoved:Connect(function()
					local t=TrackedInstances[inst]; if t then t.PartsListDirty=true end
				end)
			end
			TrackedInstances[inst]=entry
		else
			TrackedInstances[inst].name=data.name; TrackedInstances[inst].Cheap=data.Cheap
			TrackedInstances[inst].NonHuman=data.NonHuman; TrackedInstances[inst].NoStatus=data.NoStatus
			TrackedInstances[inst].Config=data.Config
		end
	end

	for inst, data in pairs(TrackedInstances) do
		if not newTracked[inst] or not inst.Parent then
			if data.ChildConnections then for _,conn in ipairs(data.ChildConnections) do conn:Disconnect() end end
			data.espObj:Destroy(); TrackedInstances[inst]=nil
		end
	end
end)

-- ─── Runtime loop ────────────────────────────────────────────────────────────
local lastScan      = 0
local lastRender    = 0
local lastFontRetry = 0
local _espDebugDone = true
local _disabledChamsConfig = { Chams = { Enabled = false } }

local SCAN_INTERVAL_CLEAN = 3
local SCAN_INTERVAL_DIRTY = 0.2

local function RuntimeStep()
	ShaderBridge.sync()
	BeginConfigCacheFrame()
	TextFX.previewStep(os.clock())

	if not ESPConfig.Enabled then
		for inst, data in pairs(TrackedInstances) do
			if data.espObj then
				UpdateESPObj(data.espObj,nil,nil,"",0,inst,nil,data.Cheap,data.NonHuman,data.NoStatus,_disabledChamsConfig,false)
			end
		end
		return
	end

	Camera=Workspace.CurrentCamera
	if not Camera then
		for _,data in pairs(TrackedInstances) do data.espObj.Container.Visible=false end
		return
	end
	local now = tick()

	if FontsStillLoading and now-lastFontRetry > 5 then
		lastFontRetry=now; AttemptLoadFonts()
	end

	if ESPConfig.LimitFPS and ESPConfig.LimitFPS > 0 then
		if now-lastRender < (1/ESPConfig.LimitFPS) then return end
		lastRender=now
	end

	-- Dirty-flag-driven scan (3s passive, 0.2s when workspace changes)
	local scanInterval = _directoryDirty and SCAN_INTERVAL_DIRTY or SCAN_INTERVAL_CLEAN
	if now-lastScan > scanInterval then
		lastScan=now; _directoryDirty=false
		ScanDirectories()
	end

	for inst, data in pairs(TrackedInstances) do
		if not inst or not inst.Parent then
			data.espObj:Destroy(); TrackedInstances[inst]=nil; continue
		end

		-- Resolve humanoid once here, pass it down — no double FindFirstChild
		local humanoid = not data.NonHuman and inst:FindFirstChild("Humanoid") or nil
		if humanoid and humanoid.Health<=0 then
			data.espObj:Destroy(); TrackedInstances[inst]=nil; continue
		end

		local rootPart = inst:IsA("Model")
			and (inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChildWhichIsA("BasePart"))
			or (inst:IsA("BasePart") and inst)

		if rootPart then
			local onscreen,pos2d,size2d = Get2DBoundingBox(inst,data)
			local distanceStuds = (Camera.CFrame.Position-rootPart.Position).Magnitude
			UpdateESPObj(
				data.espObj, pos2d, size2d, data.name, distanceStuds,
				inst, humanoid,    -- pass resolved humanoid
				data.Cheap, data.NonHuman, data.NoStatus, data.Config, onscreen
			)
		else
			UpdateESPObj(
				data.espObj, nil, nil, data.name, 0,
				inst, humanoid,
				data.Cheap, data.NonHuman, data.NoStatus, data.Config, false
			)
		end
	end
end

-- ─── XoneScriptKESP API ─────────────────────────────────────────────────────────────────
function XoneScriptKESP:Unload()
	ShaderBridge.reset()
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
	if MeshChamsFolder then MeshChamsFolder:Destroy(); MeshChamsFolder=nil end
	CleanupMeshChams(Workspace)
	for _,player in ipairs(BootstrapPlayers:GetPlayers()) do CleanupCharacterMeshChams(player.Character) end
end

function XoneScriptKESP:Load(config)
	self:Unload()
	ESPConfig=DeepMerge(DeepCopy(DefaultESPConfig), config or {})
	InvalidateConfigCache()   -- flush cache on full reload
	EnsureRootInstances()
	CurrentRunId=HttpService:GenerateGUID(false)
	lastScan=0; lastRender=0; _directoryDirty=true

	PlayerRemovingConnection=Players.PlayerRemoving:Connect(function(player)
		for inst, data in pairs(TrackedInstances) do
			if Players:GetPlayerFromCharacter(inst)==player then
				data.espObj:Destroy(); TrackedInstances[inst]=nil
			end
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
	ScanDirectories()
	ShaderBridge.sync()
	return self
end

function XoneScriptKESP:GetConfig() return ESPConfig end
function XoneScriptKESP:InvalidateCache()
	InvalidateConfigCache()
	ShaderBridge.sync()
	BeginConfigCacheFrame()
	TextFX.previewStep(os.clock(), true)
end

getgenv().XoneScriptKESP_Unload = function() XoneScriptKESP:Unload() end
XoneScriptKESP:Load()
return XoneScriptKESP
