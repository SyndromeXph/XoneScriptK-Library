local Repository = "https://raw.githubusercontent.com/SyndromeXph/XoneScriptK-Library/refs/heads/main/"
local Library = loadstring(game:HttpGet(Repository .. "lib.luau"))()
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
General:AddToggle("ESPMaster", { Text = "ESP", Default = true })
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
    Multi = true, Default = { ESP = true, Boxes = true },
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

local Preview
if Library.IsMobile then
    Preview = Visuals:AddRightGroupbox("Preview"):Preview({ Height = 275 })
else
    Preview = Library:PreviewWindow({
        Title = "Preview", Width = 240, Height = 277, Window = Window, BindTab = Visuals,
    })
    Preview:PositionNextTo(Window)
    Preview:SyncWithWindow(Window)
end

local function SetPreview(property)
    return function(value, alpha) Preview:Set(property, value, alpha) end
end
local ESP = Visuals:AddLeftGroupbox("ESP")
ESP:AddToggle("ESPEnabled", { Text = "Enabled", Callback = SetPreview("Enabled") })
local Box = ESP:AddToggle("ESPBox", { Text = "Box", Callback = SetPreview("Box") })
Box:AddColorPicker("ESPBoxColorHigh", { Callback = SetPreview("BoxColorHigh") })
Box:AddColorPicker("ESPBoxColorLow", { Callback = SetPreview("BoxColorLow") })
local Fill = ESP:AddToggle("ESPFill", { Text = "Box Fill", Callback = SetPreview("Fill") })
Fill:AddColorPicker("ESPFillColorHigh", { Callback = SetPreview("FillColorHigh") })
Fill:AddColorPicker("ESPFillColorLow", { Callback = SetPreview("FillColorLow") })
ESP:AddToggle("ESPGlow", { Text = "Box Glow", Callback = SetPreview("Glow") })
    :AddColorPicker("ESPGlowColor", { Callback = SetPreview("GlowColorHigh") })
ESP:AddToggle("ESPHealth", { Text = "Healthbar", Callback = SetPreview("Healthbar") })
ESP:AddToggle("ESPHealthText", { Text = "Healthbar Text", Callback = SetPreview("HealthbarText") })
ESP:AddToggle("ESPNames", { Text = "Names", Callback = SetPreview("Name") })
    :AddColorPicker("ESPNameColor", { Callback = SetPreview("NameColor") })
ESP:AddToggle("ESPDistance", { Text = "Distance", Callback = SetPreview("Distance") })
ESP:AddToggle("ESPWeapon", { Text = "Weapon", Callback = SetPreview("Weapon") })
ESP:AddToggle("ESPFlags", { Text = "Flags", Callback = SetPreview("Flags") })
ESP:AddSlider("BoxRotation", {
    Text = "Box Rotation", Min = -180, Max = 180, Default = 90, Suffix = "°", Callback = SetPreview("BoxRotation"),
})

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
SaveManager:LoadAutoloadConfig()
