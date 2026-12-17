local f = io.open("/proc/modules")
local modules = f and f:read("a") or ""
if f then f:close() end

-- VMware/VirtualBox fix
if ("\n" .. modules):find("\nvmwgfx ") then
    hl.env("LIBGL_ALWAYS_SOFTWARE", "1")
end

hl.window_rule({match = {title = "^(Install eonOS)$" }, float = true})
