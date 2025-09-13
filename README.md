# SpaceLayout.spoon

Hammerspoon menubar to show the layout and number of windows on the currently focused Mission Control space[^1].

Requires `hammerspoon`, `yabai`, and `jq`.

## Usage

Get the code:
```bash
git clone https://github.com/irinaene/SpaceLayout.spoon.git ~/.hammerspoon/Spoons/
```

Add the following to `~/.hammerspoon/init.lua`:
```lua
SpaceLayout = hs.loadSpoon("SpaceLayout")
SpaceLayout:start()
```

Note: The code doesn't currently handle the case where you use `yabai` to change the layout of the focused space. In order to update the menubar, you can move away from the space, then back to it or create/destroy a window on the space.

---
Inspired by [ActiveSpace.spoon](https://github.com/mogenson/ActiveSpace.spoon) developed by [Michael Mogenson](https://github.com/mogenson).

[^1]: Uses `yabai` under the hood to query for the needed information.
