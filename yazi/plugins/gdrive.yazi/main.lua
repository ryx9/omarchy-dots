local HELPER = os.getenv("HOME") .. "/.config/yazi/bin/yazi-gdrive"

local selected_or_hovered = ya.sync(function()
	local paths = {}
	local active = cx.active
	for _, u in pairs(active.selected) do
		paths[#paths + 1] = tostring(u)
	end
	if #paths == 0 and active.current.hovered then
		paths[#paths + 1] = tostring(active.current.hovered.url)
	end
	return paths
end)

local function notify(title, content, level)
	ya.notify({
		title = title,
		content = content,
		level = level or "info",
		timeout = 4.5,
	})
end

local function trim(s)
	return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function run_helper(args)
	local out, err = Command(HELPER)
		:arg(args)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()
	if not out then
		return false, err and tostring(err) or "Failed to run yazi-gdrive"
	end
	local msg = trim(out.stdout)
	if msg == "" then
		msg = trim(out.stderr)
	end
	return (out.status and out.status.success) == true, msg
end

return {
	entry = function(_, job)
		local action = job and job.args and job.args[1] or "browse"

		if action == "sync" then
			notify("Google Drive", "Syncing ~/Media/sync → Drive...", "info")
			local ok, msg = run_helper({ "sync" })
			notify("Google Drive", msg ~= "" and msg or (ok and "Sync complete" or "Sync failed"), ok and "info" or "error")
			return
		end

		if action == "offload" then
			local paths = selected_or_hovered()
			if #paths == 0 then
				notify("Google Drive", "No file or folder selected", "warn")
				return
			end
			local label = #paths == 1 and paths[1] or (#paths .. " items")
			local ok_confirm = ya.confirm({
				title = ui.Line("Offload to Drive & remove locally?"),
				body = ui.Text("Uploads first (replacing older version on Drive), then deletes locally:\n" .. label),
				pos = { "center", w = 64, h = 8 },
			})
			if not ok_confirm then
				return
			end
			notify("Google Drive", "Uploading before local delete...", "info")
			local args = { "offload" }
			for _, p in ipairs(paths) do
				args[#args + 1] = p
			end
			local ok, msg = run_helper(args)
			notify("Google Drive", msg ~= "" and msg or (ok and "Offloaded" or "Offload failed"), ok and "info" or "error")
			return
		end

		if action == "browse" then
			ya.emit("shell", {
				ya.quote(HELPER) .. " browse",
				block = true,
				confirm = true,
			})
			return
		end

		notify("Google Drive", "Unknown action: " .. tostring(action), "warn")
	end,
}
