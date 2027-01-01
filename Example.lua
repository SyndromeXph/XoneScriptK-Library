local Repository = "https://raw.githubusercontent.com/SyndromeXph/XoneScriptK-Library/refs/heads/main/"
local Library = loadstring(game:HttpGet(Repository .. "lib.luau"))()
local ESP = loadstring(game:HttpGet(Repository .. "esplib.lua"))()
if not ESP.GetRenderStats then
    ESP:Unload()
    Library:Unload()
    error("Please update esplib.lua to 1.9 or run Try_Performance.lua.")
end
Library:SetESP(ESP)
Library:OnUnload(function() ESP:Unload() end)
local SaveManager = loadstring(game:HttpGet(Repository .. "addons/SaveManager.lua"))()
local ThemeManager = loadstring(game:HttpGet(Repository .. "addons/ThemeManager.lua"))()

SaveManager:SetLibrary(Library)
ThemeManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()

local Toggles, Options = Library.Toggles, Library.Options
local Window = Library:CreateWindow({
    Title = "XoneScriptK",
    Logo = false,
    Footer = "XoneScriptK Library",
    Version = "v1.0.0",
    ConfigFolder = "XoneScriptK",
    PageStyle = "Auto", -- Auto / Sidebar / Native
    TabStyle = "Native", -- Sidebar / Native
})
local Watermark = Library:Watermark({
    Title = "XoneScriptK", -- First field, before FPS and ping
    Draggable = true,
})
Library:KeybindList({ Title = "Keybinds", VisibilityControl = true, Visible = not Library.IsMobile })

local Home = Window:AddPage("Home", "home")
local Display = Window:AddPage("Display", "eye")
local Extras = Window:AddPage("Extras", "layers")
local Settings = Window:AddPage("Settings", "settings"):AddTab("Settings")

local Legit = Home:AddTab("Legit")
local Rage = Home:AddTab("Rage")
local Players = Display:AddTab("Players")
local Visuals = Display:AddTab("Visuals")
local Misc = Extras:AddTab("Misc")
local Media = Extras:AddTab("Media")

local General = Legit:AddLeftGroupbox("General")
General:AddToggle("MyToggle", {
    Text = "Toggle", Default = false,
    Callback = function(value) print("Toggle:", value) end,
})
General:AddToggle("ToggleKey", { Text = "Toggle2", Default = true })
    :AddKeyPicker("ToggleKeyPicker", { Default = "F", Mode = "Toggle" })
General:AddToggle("HoldAim", { Text = "Hold Aim" })
    :AddKeyPicker("HoldAimKey", { Default = "LeftShift", Mode = "Hold" })
General:AddToggle("ESPMaster", { Text = "ESP", Default = false })
    :AddColorPicker("ESPMainColor", { Default = Color3.fromRGB(255, 255, 255) })
General:AddToggle("RiskyOption", { Text = "Risky Option", Default = true, Risky = true })

local Keys = Legit:AddLeftGroupbox("Shortcuts")
Keys:AddKeyPicker("AimKey", { Text = "Aim Key", Default = "LeftShift", Mode = "Hold" })
Keys:AddKeyPicker("MenuKey", {
    Text = "Menu Key", Default = "Insert", Mode = "Toggle",
    Callback = function()
        local primary = Library.MenuKeybind
        local name = primary and (Library.KeyNames[primary] or primary.Name)
        if Options.MenuKey:GetMode() == "toggle" and Options.MenuKey.Value ~= name then
            Window:Toggle()
        end
    end,
})
Keys:AddColorPicker("MyColor", { Text = "Color", Default = Color3.fromRGB(164, 164, 164) })

local Params = Legit:AddRightGroupbox("Parameters")
Params:AddSlider("MySlider", { Text = "Test Slider", Min = 0, Max = 100, Default = 50 })
Params:AddSlider("FloatSlider", {
    Text = "Float Slider", Min = 0, Max = 1, Default = 0.5, Step = 0.05, Rounding = 2,
})
Params:AddDropdown("MyDropdown", {
    Text = "Dropdown", Values = { "Value 1", "Value 2", "Value 3" }, Default = 1,
})
Params:AddDropdown("MyMultiDropdown", {
    Text = "Multi Dropdown", Values = { "ESP", "Tracers", "Boxes", "Names" },
    Multi = true, Default = {},
})
Params:AddInput("MyTextbox", { Text = "Textbox", Placeholder = "type here..." })

local Actions = Legit:AddRightGroupbox("Actions")
local Status = Actions:AddLabel("Slider: " .. Options.MySlider.Value)
Options.MySlider:OnChanged(function(value) Status:SetText("Slider: " .. value) end)
Actions:AddButton("Reset", function()
    Toggles.MyToggle:SetValue(false)
    Options.MySlider:SetValue(50)
end)
local snapshot
local Save = Actions:AddButton("Save", function()
    local json, ok, err = SaveManager:SaveJSON("Quick")
    if ok then snapshot = json end
    Library:Notify(ok and "Snapshot saved" or tostring(err), 2)
end)
Save:AddButton("Load", function()
    if not snapshot then return Library:Notify("Save a snapshot first", 2) end
    local ok, err = SaveManager:LoadJSON(snapshot)
    Library:Notify(ok and "Snapshot restored" or tostring(err), 2)
end)
Actions:AddButton({ Text = "Delete", Confirm = true, Func = function() snapshot = nil end })

local Layout = Rage:AddLeftGroupbox("Workspace")
Layout:AddButton("Open Visuals", function() Visuals:Select() end)
Layout:AddButton("Search", function() Window:FocusSearch() end)
Layout:AddButton("Reset layout", function() Window:ResetLayout(); Library:SetAutoUIScale() end)

local Directory = Players:AddRightGroupbox("Directory")
local function CreateList()
    return Library:Playerlist({ Parent = Directory.Body, Title = "Players", Height = 290, BindTab = false })
end
local List = CreateList()
local ListActions = Players:AddLeftGroupbox("Controls")
ListActions:AddButton("Refresh List", function()
    if List.Destroyed then List = CreateList() else List:Refresh() end
end)
ListActions:AddButton({ Text = "Destroy List", Confirm = true, Func = function() List:Destroy() end })

-- 预览只在主动勾选后启用；与游戏内总开关互不影响。
local Preview, previewSection
local previewOn, previewBound = false, false
local inactive = {} -- no real tab matches this when the desktop preview is off
if Library.IsMobile then
    previewSection = Visuals:AddRightGroupbox("Preview")
    previewSection.Frame.Visible = false
    Preview = previewSection:Preview({ Height = 275 })
else
    Preview = Library:PreviewWindow({ Title = "Preview", Width = 240, Height = 277, Window = Window, Visible = false })
    Preview:PositionNextTo(Window)
end
Preview.Container.Visible = false
ESP:BindChamsWindow(Window, Library)
local cfg = ESP:GetConfig()
cfg.BoxFill.Opacity, cfg.BoxFill.Gradient.Mode = 0.5, "Both"
local function refresh()
    if previewOn then
        local demo = table.clone(cfg)
        demo.Enabled, demo.Chams = true, { Enabled = false }
        Preview.Settings.Glow = cfg.Boxes and cfg.Glow
        Preview.Settings.GlowColorHigh.Color, Preview.Settings.GlowColorLow.Color = cfg.GlowColor, cfg.GlowColor
        Preview:SyncFromESP(demo)
        if not previewBound then
            assert(ESP:BindVisualPreview(Preview, Library))
            previewBound = true
        end
    elseif previewBound then
        ESP:BindVisualPreview(nil)
        previewBound = false
        Preview:Set("Enabled", false)
    end
    ESP:InvalidateCache()
end
local function bind(group, key)
    return function(value) group[key] = value; refresh() end
end
local Main = Visuals:AddLeftGroupbox("ESP")
Main:AddToggle("ESPEnabled", { Text = "Enabled", Default = false, Callback = bind(cfg, "Enabled") })
Main:AddToggle("ESPPreview", { Text = "Preview", Default = false, Callback = function(on)
    previewOn = on
    Preview.Container.Visible = on
    if previewSection then previewSection.Frame.Visible = on
    else Preview:SyncWithTab(Window, on and Visuals or inactive) end
    refresh()
end })
local Box = Main:AddToggle("ESPBox", { Text = "Box", Default = cfg.Boxes, Callback = bind(cfg, "Boxes") })
Box:AddColorPicker("ESPBoxColorHigh", { Default = cfg.BoxColor, Callback = bind(cfg, "BoxColor") })
Main:AddDropdown("ESPBoxType", { Text = "Box Style", Values = { "Normal", "Corner" },
    Default = cfg.BoxType, Callback = bind(cfg, "BoxType") })
Main:AddToggle("ESPBoxOutline", { Text = "Box Outline", Default = cfg.Outlines.Style ~= "None",
    Callback = function(on) cfg.Outlines.Style = on and "Full" or "None"; refresh() end })
Main:AddToggle("ESPGlow", { Text = "Box Glow", Default = cfg.Glow, Callback = bind(cfg, "Glow") })
    :AddColorPicker("ESPGlowColor", { Default = cfg.GlowColor, Callback = bind(cfg, "GlowColor") })
Main:AddToggle("ESPHealth", { Text = "Healthbar", Default = cfg.HealthBar.Enabled, Callback = bind(cfg.HealthBar, "Enabled") })
-- 新版 Chams 与其他模式共用一个开关。菜单中的模型只预览主题颜色。
local Chams = Visuals:AddLeftGroupbox("Chams")
local c, fx = cfg.Chams, cfg.Chams.Shader
Chams:AddToggle("ESPChams", { Text = "Chams", Default = c.Enabled, Callback = bind(c, "Enabled") })
Chams:AddDropdown("ESPChamsType", { Text = "Type", Values = { "Shader", "Highlight", "Adornment", "MeshChams" },
    Default = c.Type, Callback = bind(c, "Type") })
Chams:AddDropdown("ESPChamsTheme", { Text = "Theme", Values = ESP.Chams.ThemeNames,
    Default = fx.Theme, Callback = bind(fx, "Theme") })
Chams:AddToggle("ESPUseShader", { Text = "Use Shader", Default = fx.UseShader, Callback = bind(fx, "UseShader") })
local backend = Chams:AddLabel("Renderer: Off")
local function updateStatus()
    if not Library.Unloaded and not Window.Destroyed then backend:SetText("Renderer: " .. ESP:GetChamsStatus()) end
end
for _, id in ipairs({"ESPChams", "ESPEnabled", "ESPUseShader", "ESPChamsType"}) do
    local control = Library.Toggles[id] or Library.Options[id]
    control:OnChanged(function()
        updateStatus()
        if ESP:GetChamsStatus() == "Loading" then task.delay(0.6, updateStatus) end
    end)
end
local function number(key, low, high, step, digits)
    Chams:AddSlider("ESPChams" .. key, { Text = key, Min = low, Max = high, Step = step, Rounding = digits,
        Default = fx[key], Callback = bind(fx, key) })
end
number("Speed", 0, 5, 0.1, 1)
number("Scale", 0.1, 5, 0.1, 1)
number("Opacity", 0, 1, 0.01, 2)
number("Brightness", 0, 3, 0.1, 1)
local function option(key, text)
    Chams:AddToggle("ESPChams" .. key, { Text = text, Default = fx[key], Callback = bind(fx, key) })
end
option("Outline", "Outline")
option("ThroughWalls", "Through Walls")
option("VisibleCheck", "Visible Check")
option("TeamCheck", "Team Check")
Chams:AddSlider("ESPChamsMaxDistance", { Text = "Max Studs (0 = All)", Min = 0, Max = 3000, Step = 10, Default = 0,
    Callback = function(n) fx.MaxDistance = n == 0 and math.huge or n; refresh() end })
option("SelfChams", "Self Chams")
Chams:AddDropdown("ESPChamsSelfMode", { Text = "Self Mode", Values = ESP.Chams.Materials,
    Default = fx.SelfMode, Callback = bind(fx, "SelfMode") })

-- 填充跟随方框，骨骼可以独立开启。速度以倍数计，1x 为参考速度。
local Fill = Visuals:AddLeftGroupbox("Box Fill")
local bf, g = cfg.BoxFill, cfg.BoxFill.Gradient
Fill:AddToggle("ESPFill", { Text = "Box Fill", Default = bf.Enabled, Callback = bind(bf, "Enabled") })
Fill:AddToggle("ESPFillGradient", { Text = "Gradient", Default = g.Enabled, Callback = bind(g, "Enabled") })
Fill:AddDropdown("ESPFillMode", { Text = "Anim Mode", Values = { "None", "Flow", "Rotate", "Both" },
    Default = g.Mode, Callback = bind(g, "Mode") })
Fill:AddSlider("ESPFillSpeed", { Text = "Fill Speed", Min = 0.2, Max = 3, Step = 0.1, Rounding = 1,
    Suffix = "x", Default = g.AnimSpeed, Callback = bind(g, "AnimSpeed") })
Fill:AddSlider("ESPFillAngle", { Text = "Gradient Angle", Min = 0, Max = 360, Step = 5, Suffix = "°",
    Default = g.Rotation, Callback = bind(g, "Rotation") })
Fill:AddSlider("ESPFillOpacity", { Text = "Opacity", Min = 0, Max = 100, Suffix = "%", Default = bf.Opacity * 100,
    Callback = function(v) bf.Opacity = v / 100; refresh() end })
Fill:AddDropdown("ESPFillDirection", { Text = "Direction", Values = { "Right", "Left" },
    Default = g.Direction, Callback = bind(g, "Direction") })
for i, stop in ipairs({ "High", "Mid", "Low" }) do
    local key = "Color" .. i
    Fill:AddColorPicker("ESPFillColor" .. stop, { Text = "Gradient " .. i, Default = g[key], Callback = bind(g, key) })
end

local Skeleton = Visuals:AddRightGroupbox("Skeleton")
local sk = cfg.Skeleton
Skeleton:AddToggle("ESPSkeleton", { Text = "Skeleton", Default = sk.Enabled, Callback = bind(sk, "Enabled") })
    :AddColorPicker("ESPBoneColor", { Default = sk.Color, Callback = bind(sk, "Color") })
Skeleton:AddToggle("ESPBoneOutline", { Text = "Outline", Default = sk.Outline, Callback = bind(sk, "Outline") })
    :AddColorPicker("ESPBoneEdge", { Default = sk.OutlineColor, Callback = bind(sk, "OutlineColor") })
Skeleton:AddSlider("ESPBoneThickness", { Text = "Thickness", Min = 1, Max = 5, Step = 1, Suffix = "px",
    Default = sk.Thickness, Callback = bind(sk, "Thickness") })

local Text = Visuals:AddLeftGroupbox("Text Effects")
Text:AddDropdown("ESPTextEffect", { Text = "Text Effect", Values = { "None", "Outline", "Blur" },
    Default = cfg.TextOutlineStyle, Callback = bind(cfg, "TextOutlineStyle") })
Text:AddColorPicker("ESPTextEdge", { Text = "Edge Color", Default = cfg.TextOutlineColor or cfg.Outlines.Color,
    Callback = bind(cfg, "TextOutlineColor") })
Text:AddSlider("ESPTextSpeed", { Text = "Gradient Speed", Min = 0.2, Max = 3, Step = 0.1, Rounding = 1,
    Suffix = "x", Default = cfg.TextGradientSpeed, Callback = bind(cfg, "TextGradientSpeed") })

-- 名字和距离的两种颜色、大小、渐变开关与模式均可分别调整。
local function addLabel(title, toggleID, group, enabledKey, colorKey, gradient)
    local box = Visuals:AddRightGroupbox(title)
    local id = "ESP" .. title
    local on = box:AddToggle(toggleID, { Text = title, Default = group[enabledKey], Callback = bind(group, enabledKey) })
    on:AddColorPicker(id .. "Color", { Default = group[colorKey], Callback = bind(group, colorKey) })
    box:AddSlider(id .. "Size", { Text = "Size", Min = 5, Max = 22, Default = group.TextSize, Callback = bind(group, "TextSize") })
    local grad = box:AddToggle(id .. "Gradient", { Text = "Gradient", Default = gradient.Enabled, Callback = bind(gradient, "Enabled") })
    grad:AddColorPicker(id .. "Color2", { Default = gradient.Color2, Callback = bind(gradient, "Color2") })
    box:AddDropdown(id .. "Mode", { Text = "Anim Mode", Values = { "None", "Flow", "Rotate", "Both" },
        Default = gradient.Mode, Callback = bind(gradient, "Mode") })
end
addLabel("Name", "ESPNames", cfg, "Names", "TextColor", cfg.NameGradient)
addLabel("Distance", "ESPDistance", cfg.Distance, "Enabled", "Color", cfg.Distance.Gradient)
Main:AddToggle("ESPHealthText", { Text = "Healthbar Text", Default = cfg.HealthBar.ShowText, Callback = bind(cfg.HealthBar, "ShowText") })
Main:AddToggle("ESPWeapon", { Text = "Weapon", Default = cfg.Weapon.Enabled, Callback = bind(cfg.Weapon, "Enabled") })
Main:AddToggle("ESPFlags", { Text = "Flags", Default = cfg.Flags.Enabled, Callback = bind(cfg.Flags, "Enabled") })
Text:AddDropdown("ESPDistanceOutline", { Text = "Distance Outline", Values = { "Inherit", "None", "Outline", "Blur" },
    Default = cfg.Distance.OutlineStyle, Callback = bind(cfg.Distance, "OutlineStyle") })
Toggles.ESPMaster:OnChanged(function(v) if Toggles.ESPEnabled.Value ~= v then Toggles.ESPEnabled:SetValue(v) end end)
Toggles.ESPEnabled:OnChanged(function(v) if Toggles.ESPMaster.Value ~= v then Toggles.ESPMaster:SetValue(v) end end)
Options.ESPMainColor:OnChanged(function(v)
    Options.ESPBoxColorHigh:SetValueRGB(v)
end)
-- One-shot client frame timing. RenderStepped measures the entire client, not only ESP.
local meter
Library:OnUnload(function() if meter then meter:Disconnect(); meter = nil end end)
Main:AddButton("Test FPS (10s)", function()
    if meter then return end
    local samples, elapsed, slow = {}, 0, 0
    Library:Notify("Sampling 10s after a 2s warm-up. You can hide the menu.", 2)
    local warm = 2
    meter = game:GetService("RunService").RenderStepped:Connect(function(dt)
        if not dt or dt <= 0 then return end
        if warm > 0 then warm -= dt; return end
        samples[#samples+1] = dt
        elapsed += dt
        if dt > 1/90 + 0.000001 then slow += 1 end
        if elapsed < 10 then return end
        meter:Disconnect(); meter = nil
        task.defer(function()
            if Library.Unloaded then return end
            table.sort(samples)
            local n = #samples
            local p95 = samples[math.ceil(n * .95)] * 1000
            local result = string.format("%.1f FPS | P95 %.2f ms | >11.11ms: %d/%d", n / elapsed, p95, slow, n)
            print("[XoneScriptK] " .. result)
            Library:Notify(result, 8)
        end)
    end)
end)
Main:AddButton("Unload", function() Library:Unload() end)
Preview:SetText("Name", "XoneScriptK")
refresh()

local Demo = Misc:AddLeftGroupbox("Demo")
local Tabbox = Demo:AddTabbox()
local First = Tabbox:AddTab("Main")
local Second = Tabbox:AddTab("Other")
First:AddToggle("TabboxToggle", { Text = "Tabbox Toggle" })
Second:AddSlider("TabboxSlider", { Text = "Tabbox Slider", Min = 0, Max = 100, Default = 30 })
Demo:AddDivider()
Demo:AddLabel("Switch between Main and Other.")

local MediaBox = Media:AddLeftGroupbox("Media")
local Ball = Instance.new("Part")
Ball.Shape = Enum.PartType.Ball
Ball.Size = Vector3.new(2, 2, 2)
Ball.Material = Enum.Material.Neon
MediaBox:AddViewport("DemoViewport", { Object = Ball, Height = 180, Interactive = true, Clone = true, AutoFocus = true })
MediaBox:AddImage("DemoImage", { Image = "rbxassetid://136469174415866", Height = 100 })
Library:OnUnload(function() Ball:Destroy() end)

local Custom = Media:AddRightGroupbox("Custom GUI")
local Label = Instance.new("TextLabel")
Label.Size = UDim2.fromScale(1, 1)
Label.Active = true
Label.BackgroundTransparency = 1
Label.TextColor3 = Color3.fromRGB(255, 255, 255)
Label.Text = "Right-click or hold for actions"
Custom:AddUIPassthrough("CustomLabel", { Instance = Label, Height = 42 })
local Menu = Library:AddContextMenu(Label, UDim2.fromOffset(190, 0))
Menu:AddButton("Change text", function() Label.Text = "Hello!" end)
Menu:AddButton("Reset text", function() Label.Text = "Right-click or hold for actions" end)
Menu:Bind()

Settings:ApplySettings()
ThemeManager:ApplyToTab(Settings)
SaveManager:ApplyToTab(Settings)
-- Startup only: ignore saved ESP switches. Keep colours, styles and non-ESP settings.
-- Explicitly loading a saved profile later still restores the user's selections.
local oldIgnore = SaveManager.Ignore
SaveManager.Ignore = table.clone(oldIgnore)
for id in pairs(Toggles) do
    if id:sub(1, 3) == "ESP" then SaveManager.Ignore[id] = true end
end
SaveManager.Ignore.MyMultiDropdown = true
local ok, reason = pcall(SaveManager.LoadAutoloadConfig, SaveManager)
SaveManager.Ignore = oldIgnore
if not ok then warn("[XoneScriptK] Autoload: " .. tostring(reason)) end
return Library, ESP, Preview
