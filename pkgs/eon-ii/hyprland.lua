-- Base config loader --
-- You might want to do changes in `custom/`
local base = "/usr/share/ii/hypr"
local home = os.getenv("HOME") .. "/.config/hypr"
package.path = table.concat({ home .. "/?.lua", home .. "/?/init.lua", base .. "/?.lua", base .. "/?/init.lua", package.path }, ";")
dofile("/usr/share/eon/hypr/eon.lua")
dofile(base .. "/hyprland.lua")
