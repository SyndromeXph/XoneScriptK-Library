# XoneScriptK Library · Changelog

## January 1, 2027

### Page and Tab Navigation

- Added `Window:AddPage()` and `Page:AddTab()` to organize tabs by page. Existing `Window:AddTab()` calls still work.
- Each page remembers its last selected tab. Pages with a single tab hide the redundant tab bar.
- Added sliding selection indicators, subtle gradients, and hover feedback. Pages and tabs now use distinct highlights in both top and sidebar layouts.
- Updated search to open the matching page, tab, and group. Press `Ctrl+F` to search, `Enter` to open the first result, or `Esc` to clear the search.

### Performance and Animations

- Reduced stutter when switching pages and tabs by skipping unnecessary layout updates for hidden content.
- Combined desktop Preview and main-window layout updates to avoid recalculating the same layout twice.
- Made content visible from the first frame of a tab transition. The default slide now takes 0.16 seconds, down from 0.22 seconds.
- Restored animated highlights, window fades, group transitions, and smooth slider movement. Full animations are enabled by default on desktop and mobile.
- Fixed an issue that made moving highlights invisible when the accent color was white.

### Desktop and Mobile Layouts

- Added a responsive layout that moves page navigation to the top and stacks control groups in a single column when space is limited.
- Restored bottom-right window resizing for mouse and touch input. Mobile layouts remember separate portrait and landscape sizes for the current session.
- Added automatic scaling for high-resolution desktop displays. Manual **UI Scale** settings take priority.
- Restored the classic standalone **Preview** window on desktop. It follows the main window and switches sides when space is limited. Mobile keeps the preview inside the **Visuals** tab.

### Mini Window

- The top-right minimize button now collapses the menu into a draggable mini window that shows the current page and tab.
- The mini window uses the Watermark icon and follows its color and transparency. It also follows **UI Scale** from 50% to 300%, shrinking only when necessary to fit the screen.
- On mobile, **Toggle UI** and **Lock UI** hide while the mini window is visible and return when it closes or the main window is restored.
- Use the expand button to restore the menu or **×** to hide the mini window without unloading the library.
- Added `Window:Minimize()`, `Window:Restore()`, `Window:HideMini()`, and `Window:IsMinimized()`.

### Theme and Controls

- Switched the default theme to black and white. Restored the original fs Tahoma 8px font, square corners, and dual mobile buttons.
- Added direct numeric input for sliders. Values respect the configured range and step size.
- Improved touch targets and gesture handling to reduce accidental changes while scrolling.
- Fixed shortcut conflicts while typing, searching, or rebinding keys. Dropdowns and color pickers now stay within the visible screen area.

### Example

- Simplified [`Example.lua`](./Example.lua) to demonstrate the public API without embedding library code or compatibility patches.
- Added examples for page navigation, control callbacks, desktop and mobile previews, and configuration snapshots.

## October 31, 2026

### Add-ons and Settings

- Added `SaveManager` and `ThemeManager`.
- Restored the classic configuration panel in `SaveManager` and removed duplicate Settings sections while keeping the new theme editor.

### Keybinds Menu

- Added **Toggle**, **Hold**, and **Always** modes, clickable toggle rows, and per-entry visibility settings.
- Made the Keybinds panel draggable and collapsible. Added public `KeyPicker` methods for controlling entries from scripts.

### Media Controls

- Added `AddViewport`, `AddImage`, `AddVideo`, and `AddUIPassthrough`.
- Added camera focus, rotation, zoom, and touch controls for viewports.

### Bug Fixes

- Fixed a brief flash during the loading animation.
- Fixed Preview and Player List windows disappearing when reduced animations were enabled.
- Fixed clipped group box titles and a bug that prevented the Keybinds panel from reappearing after reopening the menu.

### Animation Performance

- Smoothed window glow transitions and improved visibility synchronization between the main window and its companion panels.
- Reduced unnecessary updates to Keybinds rows.

### Branding

- Renamed the library to **XoneScriptK**, set the default logo to `rbxassetid://136469174415866`, and changed the default accent color to gray.

### Example

- Added a full English example covering media controls, keybinds, and add-on loading.
