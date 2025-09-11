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

    local query = SpaceLayout.yabai_path .. " -m query --spaces | jq '.[] | select(.id == %d) | .index'"
    local fmt_query = string.format(query, focused_space)

    return run_yabai_cmd(fmt_query)
end

local function get_space_layout(space_index)
    local query = SpaceLayout.yabai_path .. " -m query --spaces --space %d | jq '.type' | tr -d '\"'"
    local fmt_query = string.format(query, space_index)

    return run_yabai_cmd(fmt_query)
end

local function get_space_win_count(space_index)
    local query = SpaceLayout.yabai_path .. " -m query --windows --space %d | jq '.[].id' | wc -l | tr -d ' '"
    local fmt_query = string.format(query, space_index)

    return run_yabai_cmd(fmt_query)
end

local function get_space_stack_count(space_index)
    local query = SpaceLayout.yabai_path .. " -m query --windows --space %d | jq '.[] | select(.\"stack-index\" > 0) | .id' | wc -l | tr -d ' '"
    local fmt_query = string.format(query, space_index)

    return run_yabai_cmd(fmt_query)
end

local function build_title()
    -- build the title that will be shown in the menubar

    local title = {} -- hold the final strings for display

    -- get space index and query for needed info using yabai
    local space_index = tostring(get_space_index())
    -- command to get space layout: bsp / float / stack
    local layout_cmd_pre = SpaceLayout.yabai_path .. " -m query --spaces --space "
    local layout_cmd_suf = " | jq '.type' | tr -d '\"'"
    local layout_cmd = layout_cmd_pre .. space_index .. layout_cmd_suf
    -- command to get number of windows on space
    local count_cmd_pre = SpaceLayout.yabai_path .. " -m query --windows --space "
    local count_cmd_suf = " | jq '.[].id' | wc -l | tr -d ' '"
    local count_cmd = count_cmd_pre .. space_index .. count_cmd_suf
    -- run the query commands
    local layout = hs.execute(layout_cmd, false)
    local win_count = hs.execute(count_cmd, false)

    -- previous results have newline at end, need to get rid of it
    local label_layout = string.gsub(layout, "\n", "")
    local label_wct = string.gsub(win_count, "\n", "")
    -- add everything to table
    table.insert(title, " ")
    table.insert(title, space_index)
    table.insert(title, " ")
    table.insert(title, "[" .. label_wct .. "]")

    -- final result
    return table.concat(title), label_layout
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

function SpaceLayout:start()
    self.menu = hs.menubar.new()
    -- set title
    local title, layout  = build_title()
    self.menu:setTitle(title)
    -- set icon
    local icon = get_icon(layout)
    self.menu:setIcon(icon)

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
