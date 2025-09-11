local SpaceLayout    = {}
SpaceLayout.__index  = SpaceLayout

-- metadata
SpaceLayout.name     = "SpaceLayout"
SpaceLayout.version  = "0.1"
SpaceLayout.author   = "Irina Ene"
SpaceLayout.homepage = "https://github.com/irinaene/SpaceLayout.spoon"
SpaceLayout.license  = "MIT - https://opensource.org/licenses/MIT"

-- assumes yabai installed via homebrew
SpaceLayout.yabai_path = "$(brew --prefix)/bin/yabai"

--  helper functions
local function run_yabai_cmd(cmd)
    local output = hs.execute(cmd, false)
    local label = string.gsub(output, "\n", "")

    return label
end

local function get_space_index()
    -- ID of currently focused space
    local focused_space = hs.spaces.focusedSpace()

    -- only query for needed fields: https://github.com/koekeishiya/yabai/issues/2655#issuecomment-3131563035
    local query = SpaceLayout.yabai_path .. " -m query --spaces id,index | jq '.[] | select(.id == %d) | .index' "
    local fmt_query = string.format(query, focused_space)

    return run_yabai_cmd(fmt_query)
end

local function get_space_layout(space_index)
    -- jq -r : get raw strings
    local query = SpaceLayout.yabai_path .. " -m query --spaces type --space %d | jq -r '.type' "
    local fmt_query = string.format(query, space_index)

    return run_yabai_cmd(fmt_query)
end

local function get_space_win_count(space_index)
    local query = SpaceLayout.yabai_path .. " -m query --windows id --space %d | jq -s '.[] | length' "
    local fmt_query = string.format(query, space_index)

    return run_yabai_cmd(fmt_query)
end

local function get_space_stack_count(space_index)
    local query = SpaceLayout.yabai_path .. " -m query --windows stack-index --space %d | jq 'map(select(.\"stack-index\" > 0)) | length' "
    local fmt_query = string.format(query, space_index)

    return run_yabai_cmd(fmt_query)
end

local function build_title()
    -- build the title that will be shown in the menubar

    local title = {} -- hold the final strings for display

    -- get space index
    local space_index = get_space_index()
    -- get space layout: bsp / float / stack
    local label_layout = get_space_layout(space_index)
    -- get number of windows on space
    local label_wct = get_space_win_count(space_index)
    -- get the number of windows in stack mode
    local label_stack = get_space_stack_count(space_index)

    -- add everything to table
    table.insert(title, " ")
    table.insert(title, space_index)
    -- add a little + indicator if there are stacked windows on space
    local stack_indicator = "-"
    if (label_stack ~= "0") then
        stack_indicator = "+"
    end
    table.insert(title, string.format("[%s|%s]", label_wct, stack_indicator))

    -- final result
    local title = table.concat(title), label_layout
    return hs.styledtext.new(title, {font={name="Menlo-Regular"}}), label_layout
end

local function get_icon(layout)
    -- get the correct icon path depending on layout type
    local iconPath = hs.configdir .. "/Spoons/" .. SpaceLayout.name .. ".spoon/assets/"
    if layout == "bsp" then
        iconPath = iconPath .. "icon-bsp.png"
    elseif layout == "float" then
        iconPath = iconPath .. "icon-float.png"
    elseif layout == "stack" then
        iconPath = iconPath .. "icon-stack.png"
    end

    return iconPath
end

local function set_layout(layout, menu)
    -- construct yabai command to change layout
    local cmd = string.format("yabai -m space --layout %s", layout)
    hs.execute(cmd, false)
    -- osd message to acknowledge layout change
    local msg = string.format("Layout: %s", layout)
    hs.alert.show(msg)

    -- change menubar icon
    local icon = get_icon(layout)
    menu:setIcon(icon)
end

function SpaceLayout:start()
    self.menu = hs.menubar.new()
    -- set title
    local title, layout  = build_title()
    self.menu:setTitle(title)
    -- set icon
    local icon = get_icon(layout)
    self.menu:setIcon(icon)
    -- set dropdown menu
    local menuTable = { { title = "Set layout to bsp", fn = function() set_layout("bsp", self.menu) end },
    { title = "Set layout to stack", fn = function() set_layout("stack", self.menu) end },
    { title = "Set layout to float", fn = function() set_layout("float", self.menu) end }, }
    self.menu:setMenu(menuTable)

    -- watch for changes in currently focused space
    self.space_watcher = hs.spaces.watcher.new(function()
        -- update title
        local title, layout  = build_title()
        self.menu:setTitle(title)
        -- update icon
        local icon = get_icon(layout)
        self.menu:setIcon(icon)
    end):start()

    -- watch for changes in currently focused display
    self.screen_watcher = hs.screen.watcher.newWithActiveScreen(function()
        -- update title
        local title, layout  = build_title()
        self.menu:setTitle(title)
        -- update icon
        local icon = get_icon(layout)
        self.menu:setIcon(icon)
    end):start()

    -- watch for changes in window events: window created, window destroyed
    local wf = hs.window.filter
    self.window_watcher = wf.new(nil):subscribe(wf.windowCreated, function()
        -- update title
        local title, layout  = build_title()
        self.menu:setTitle(title)
        -- update icon
        local icon = get_icon(layout)
        self.menu:setIcon(icon)
    end):subscribe(wf.windowDestroyed, function()
        -- update title
        local title, layout  = build_title()
        self.menu:setTitle(title)
        -- update icon
        local icon = get_icon(layout)
        self.menu:setIcon(icon)
    end)
end

function SpaceLayout:stop()
    if self.space_watcher then
        self.space_watcher:stop()
        self.space_watcher = nil
    end

    if self.screen_watcher then
        self.screen_watcher:stop()
        self.screen_watcher = nil
    end

    if self.window_watcher then
        self.window_watcher:unsubscribeAll()
        self.window_watcher = nil
    end

    if self.menu then
        self.menu:delete()
        self.menu = nil
    end
end

return SpaceLayout
