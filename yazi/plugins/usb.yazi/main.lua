local HELPER = os.getenv("HOME") .. "/.config/yazi/bin/yazi-usb"

local get_cwd = ya.sync(function()
	return tostring(cx.active.current.cwd)
end)

local function notify(title, content, level)
	ya.notify({
		title = title,
		content = content,
		level = level or "info",
		timeout = 3.5,
	})
end

local function trim(s)
	return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function is_inside(cwd, mp)
	if not mp or mp == "" then
		return false
	end
	mp = mp:gsub("/+$", "")
	cwd = cwd:gsub("/+$", "")
	return cwd == mp or cwd:sub(1, #mp + 1) == mp .. "/"
end

local function leave_mount_if_needed(target_mp)
	local cwd = get_cwd()
	if is_inside(cwd, target_mp) then
		ya.emit("cd", { os.getenv("HOME") or "/" })
		ya.sleep(0.08)
	end
end

local function run_helper(args)
	local out, err = Command(HELPER)
		:arg(args)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()
	if not out then
		return false, err and tostring(err) or "Failed to run yazi-usb"
	end
	local msg = trim(out.stdout)
	if msg == "" then
		msg = trim(out.stderr)
	end
	return (out.status and out.status.success) == true, msg
end

local function handle_open(dev, mp, fstype)
	if mp ~= "" then
		ya.emit("cd", { mp })
		return
	end
	if fstype == "crypto_LUKS" then
		notify("USB (encrypted)", dev .. " is LUKS-encrypted — unlock it first with: udisksctl unlock -b " .. dev, "warn")
		return
	end
	local ok, res = run_helper({ "mount", dev })
	if ok and res ~= "" then
		ya.emit("cd", { res })
		notify("USB Mounted", dev .. " → " .. res, "info")
	else
		notify("USB Mount Failed", res ~= "" and res or dev, "error")
	end
end

local function handle_unmount(dev, mp)
	if mp == "" then
		notify("USB", dev .. " is not mounted", "info")
		return
	end
	leave_mount_if_needed(mp)
	local ok, res = run_helper({ "unmount", dev })
	notify(ok and "USB Unmounted" or "USB Unmount Failed", res, ok and "info" or "error")
end

local function handle_eject(dev, disk, mp)
	-- Leave any mounted partition on this disk before powering off
	local ok_list, tsv = run_helper({ "list-tsv" })
	if ok_list and tsv ~= "" then
		for line in tsv:gmatch("[^\r\n]+") do
			local _, row_disk, _, _, _, row_mp = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
			if row_disk == disk and row_mp and row_mp ~= "" then
				leave_mount_if_needed(row_mp)
			end
		end
	else
		leave_mount_if_needed(mp)
	end
	local ok, res = run_helper({ "eject", disk ~= "" and disk or dev })
	notify(ok and "USB Safely Ejected" or "USB Eject Failed", res, ok and "info" or "error")
end

local function open_menu()
	local permit = ui.hide()
	local out, err = Command(HELPER)
		:arg({ "pick" })
		:stdin(Command.INHERIT)
		:stdout(Command.PIPED)
		:stderr(Command.INHERIT)
		:output()
	permit:drop()

	if not out then
		notify("USB", err and tostring(err) or "Failed to launch USB picker", "error")
		return
	end

	local line = trim(out.stdout)
	if line == "" or line:match("^CANCEL") then
		return
	end
	if line:match("^EMPTY") then
		notify("USB", "No USB devices detected", "info")
		return
	end

	local action, dev, disk, mp, fstype = line:match("^([^\t]+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
	if not action or dev == "" then
		return
	end

	if action == "OPEN" then
		handle_open(dev, mp, fstype)
	elseif action == "UNMOUNT" then
		handle_unmount(dev, mp)
	elseif action == "EJECT" then
		handle_eject(dev, disk, mp)
	end
end

local function quick_jump()
	local ok, tsv = run_helper({ "list-tsv" })
	if not ok or tsv == "" then
		notify("USB", "No USB devices detected", "info")
		return
	end

	local mounted = {}
	for line in tsv:gmatch("[^\r\n]+") do
		local _, _, _, _, _, mp = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
		if mp and mp ~= "" then
			table.insert(mounted, mp)
		end
	end

	if #mounted == 1 then
		ya.emit("cd", { mounted[1] })
	else
		open_menu()
	end
end

return {
	entry = function(_, job)
		local mode = (job and job.args and job.args[1]) or "menu"
		if mode == "jump" then
			quick_jump()
		else
			open_menu()
		end
	end,
}
