-- Minimal USB mount badge in the status bar (takes 0 space when none are mounted).
local usb_cache = { ts = -1, count = 0 }

local function mounted_usb_count()
	local now = os.time()
	if now - usb_cache.ts < 2 then
		return usb_cache.count
	end
	usb_cache.ts = now
	local count = 0
	local f = io.open("/proc/mounts", "r")
	if f then
		for line in f:lines() do
			if line:find(" /run/media/", 1, true) then
				count = count + 1
			end
		end
		f:close()
	end
	usb_cache.count = count
	return count
end

Status:children_add(function()
	local n = mounted_usb_count()
	if n == 0 then
		return ""
	end
	return ui.Line({
		ui.Span(" USB:" .. n .. " "):style(ui.Style():fg("#F1E3D1"):bg("#6F6E4F"):bold()),
		ui.Span(" "),
	})
end, 1500, Status.RIGHT)
