local kotodama_dir = "/home/rixx/dev/personal/kotodama"
local kotodama_python = kotodama_dir .. "/.venv/bin/python"

local function kotodama(script, args)
	return kotodama_python .. " " .. kotodama_dir .. "/" .. script .. " " .. (args or "")
end

hl.unbind("SUPER + CTRL + ALT + C")
o.rebind("SUPER + H", "Kotodama dictation (paste if T3 focused, else pick chat)", kotodama("dictate.py", "toggle --route active"))
o.bind("SUPER + SHIFT + H", "Kotodama dictation to new T3 chat", kotodama("dictate.py", "toggle --route new"))
o.bind("SHIFT + PRINT", "Kotodama screenshot to active T3 chat", kotodama("agent_capture.py", "active"))
o.bind("CTRL + SHIFT + PRINT", "Kotodama screenshot to new T3 chat", kotodama("agent_capture.py", "new"))
o.bind("SUPER + R", "Kotodama session record and screenshot", kotodama("session.py", "toggle"))
o.bind("SUPER + SHIFT + R", "Kotodama session screenshot", kotodama("session.py", "screenshot"))
o.bind("SUPER + ALT + SHIFT + R", "Kotodama split transcript segment", kotodama("session.py", "split"))
o.bind("SUPER + ALT + O", "Kotodama browse sessions", kotodama("session_browser.py"))
o.rebind("SUPER + SHIFT + K", "Choose T3 project/chat", kotodama("t3_bridge.py", "select-project"))
o.bind("SUPER + CTRL + SHIFT + K", "Route next capture to a new T3 chat", kotodama("t3_bridge.py", "open new"))
