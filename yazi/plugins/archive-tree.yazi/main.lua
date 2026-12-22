local M = {}

local MAX_ENTRIES = 2000

local function format_bytes(n)
	if not n or n < 0 then
		return ""
	end
	if n < 1024 then
		return string.format("%d B", n)
	end
	local units = { "KiB", "MiB", "GiB", "TiB" }
	local v = n / 1024
	for i = 1, #units do
		if v < 1024 or i == #units then
			if v >= 100 then
				return string.format("%.0f %s", v, units[i])
			elseif v >= 10 then
				return string.format("%.1f %s", v, units[i])
			else
				return string.format("%.2f %s", v, units[i])
			end
		end
		v = v / 1024
	end
	return ""
end

local function natural_key(s)
	return s:lower():gsub("%d+", function(d)
		return string.format("%012d", tonumber(d) or 0)
	end)
end

local function insert_entry(root, raw_path, is_dir, size, encrypted)
	if not raw_path or raw_path == "" then
		return
	end
	-- Normalize Windows separators and strip leading ./ or /
	local norm = raw_path:gsub("\\", "/"):gsub("^%./", ""):gsub("^/+", "")
	if norm == "" or norm == "." then
		return
	end
	if norm:sub(-1) == "/" then
		is_dir = true
		norm = norm:gsub("/+$", "")
	end
	if norm == "" then
		return
	end

	local parts = {}
	for part in norm:gmatch("[^/]+") do
		table.insert(parts, part)
	end
	if #parts == 0 then
		return
	end

	local node = root
	for i, part in ipairs(parts) do
		local leaf = (i == #parts)
		local child = node.children[part]
		if not child then
			child = {
				name = part,
				is_dir = (not leaf) or is_dir,
				size = leaf and size or nil,
				encrypted = leaf and encrypted or false,
				children = {},
			}
			node.children[part] = child
		else
			if (not leaf) or is_dir then
				child.is_dir = true
			end
			if leaf then
				if size and size > 0 then
					child.size = size
				end
				if encrypted then
					child.encrypted = true
				end
			end
		end
		node = child
	end
end

local function flatten_tree(node, prefix, out, counts)
	local items = {}
	for _, child in pairs(node.children) do
		table.insert(items, child)
	end
	table.sort(items, function(a, b)
		if a.is_dir ~= b.is_dir then
			return a.is_dir
		end
		local ka, kb = natural_key(a.name), natural_key(b.name)
		if ka ~= kb then
			return ka < kb
		end
		return a.name < b.name
	end)

	for i, item in ipairs(items) do
		local last = (i == #items)
		local branch = last and "└── " or "├── "
		local next_prefix = prefix .. (last and "    " or "│   ")
		if item.is_dir then
			counts.dirs = counts.dirs + 1
			table.insert(out, {
				prefix = prefix .. branch,
				name = item.name .. "/",
				is_dir = true,
				encrypted = item.encrypted,
				size = nil,
			})
			flatten_tree(item, next_prefix, out, counts)
		else
			counts.files = counts.files + 1
			if item.size then
				counts.bytes = counts.bytes + item.size
			end
			if item.encrypted then
				counts.encrypted = true
			end
			table.insert(out, {
				prefix = prefix .. branch,
				name = item.name,
				is_dir = false,
				encrypted = item.encrypted,
				size = item.size,
			})
		end
	end
end

local function parse_zip(path)
	local out, err = Command("/usr/bin/unzip")
		:arg({ "-Z", "-l", "--", path })
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	local root = { children = {} }
	local parsed = 0
	local encrypted = false
	local truncated = false

	if out and out.stdout and out.stdout ~= "" then
		for line in out.stdout:gmatch("[^\r\n]+") do
			-- Example:
			-- -rw-r--r--  3.0 unx        6 TX       18 stor 26-Dec-22 21:34 dirA/file1.txt
			local perms, size_s, flag, name =
				line:match("^([dlrwxstST%-][rwxstST%-%.%+]+)%s+%S+%s+%S+%s+(%d+)%s+(%S+)%s+%d+%s+%S+%s+%S+%s+%S+%s+(.+)$")
			if perms and name then
				local is_dir = (perms:sub(1, 1) == "d") or (name:sub(-1) == "/")
				local entry_enc = flag:match("^[TB]") ~= nil
				if entry_enc then
					encrypted = true
				end
				if parsed < MAX_ENTRIES then
					insert_entry(root, name, is_dir, tonumber(size_s), entry_enc)
					parsed = parsed + 1
				else
					truncated = true
				end
			end
		end
	end

	-- Fallback to bare listing if zipinfo format didn't match anything
	if parsed == 0 then
		local out2 = Command("/usr/bin/unzip")
			:arg({ "-Z1", "--", path })
			:stdout(Command.PIPED)
			:stderr(Command.PIPED)
			:output()
		if out2 and out2.stdout and out2.stdout ~= "" then
			for line in out2.stdout:gmatch("[^\r\n]+") do
				if line ~= "" then
					if parsed < MAX_ENTRIES then
						insert_entry(root, line, line:sub(-1) == "/", nil, false)
						parsed = parsed + 1
					else
						truncated = true
					end
				end
			end
		end
	end

	if parsed == 0 then
		local detail = ""
		if out and out.stderr and out.stderr ~= "" then
			detail = out.stderr
		elseif err then
			detail = tostring(err)
		end
		if detail:lower():find("password") or detail:lower():find("encrypt") then
			return {
				kind = "ZIP",
				encrypted = true,
				headers_encrypted = true,
				root = root,
				parsed = 0,
				truncated = false,
			}
		end
		return {
			kind = "ZIP",
			err = detail ~= "" and detail or "Empty or unreadable ZIP archive",
		}
	end

	return {
		kind = "ZIP",
		encrypted = encrypted,
		headers_encrypted = false,
		root = root,
		parsed = parsed,
		truncated = truncated,
	}
end

local function parse_rar(path)
	local out, err = Command("/usr/bin/unrar")
		:arg({ "lt", "-p-", "-c-", "--", path })
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	if not out then
		return { kind = "RAR", err = err and tostring(err) or "Failed to run unrar" }
	end

	local stdout = out.stdout or ""
	local stderr = out.stderr or ""
	local combined_low = (stdout .. "\n" .. stderr):lower()

	local root = { children = {} }
	local parsed = 0
	local encrypted = false
	local truncated = false
	local cur = nil

	local function commit_entry()
		if not cur or not cur.name or cur.name == "" then
			cur = nil
			return
		end
		if cur.encrypted then
			encrypted = true
		end
		if parsed < MAX_ENTRIES then
			insert_entry(root, cur.name, cur.is_dir, cur.size, cur.encrypted)
			parsed = parsed + 1
		else
			truncated = true
		end
		cur = nil
	end

	for line in stdout:gmatch("[^\r\n]+") do
		local name = line:match("^%s*Name:%s+(.+)$")
		if name then
			commit_entry()
			cur = { name = name, is_dir = false, size = nil, encrypted = false }
		elseif cur then
			local typ = line:match("^%s*Type:%s+(.+)$")
			if typ then
				cur.is_dir = typ:lower():find("directory") ~= nil
			end
			local sz = line:match("^%s*Size:%s+(%d+)")
			if sz then
				cur.size = tonumber(sz)
			end
			local flags = line:match("^%s*Flags:%s+(.+)$")
			if flags and flags:lower():find("encrypted") then
				cur.encrypted = true
			end
		end
	end
	commit_entry()

	if parsed == 0 then
		if
			combined_low:find("password")
			or combined_low:find("encrypted")
			or (out.status and out.status.code == 11)
		then
			return {
				kind = "RAR",
				encrypted = true,
				headers_encrypted = true,
				root = root,
				parsed = 0,
				truncated = false,
			}
		end
		-- Fallback to bare listing
		local out2 = Command("/usr/bin/unrar")
			:arg({ "lb", "-p-", "-c-", "--", path })
			:stdout(Command.PIPED)
			:stderr(Command.PIPED)
			:output()
		if out2 and out2.stdout and out2.stdout ~= "" then
			for line in out2.stdout:gmatch("[^\r\n]+") do
				if line ~= "" then
					if parsed < MAX_ENTRIES then
						insert_entry(root, line, false, nil, false)
						parsed = parsed + 1
					else
						truncated = true
					end
				end
			end
		end
	end

	if parsed == 0 then
		if
			combined_low:find("password")
			or combined_low:find("encrypted")
			or (out.status and out.status.code == 11)
		then
			return {
				kind = "RAR",
				encrypted = true,
				headers_encrypted = true,
				root = root,
				parsed = 0,
				truncated = false,
			}
		end
		local detail = stderr ~= "" and stderr or "Empty or unreadable RAR archive"
		return { kind = "RAR", err = detail }
	end

	return {
		kind = "RAR",
		encrypted = encrypted,
		headers_encrypted = false,
		root = root,
		parsed = parsed,
		truncated = truncated,
	}
end

local function is_rar(path, mime)
	local m = (mime or ""):lower()
	if m:find("rar") then
		return true
	end
	return path:lower():match("%.rar$") ~= nil
end

function M:peek(job)
	local path = tostring(job.file.url)
	local res = is_rar(path, job.mime) and parse_rar(path) or parse_zip(path)

	local lines = {}
	local area_h = job.area.h
	local area_w = job.area.w

	if res.err then
		table.insert(lines, ui.Line(ui.Span(res.kind .. " archive error"):style(ui.Style():fg("#A73838"):bold())))
		table.insert(lines, ui.Line(""))
		for s in res.err:gmatch("[^\r\n]+") do
			table.insert(lines, ui.Line(s))
		end
		ya.preview_widget(job, ui.Text(lines):area(job.area):wrap(ui.Wrap.YES))
		return
	end

	if res.headers_encrypted then
		table.insert(
			lines,
			ui.Line(ui.Span("🔒 " .. res.kind .. " · Password-protected"):style(ui.Style():fg("#A87400"):bold()))
		)
		table.insert(lines, ui.Line(""))
		table.insert(lines, ui.Line("File list is hidden because headers are encrypted."))
		table.insert(lines, ui.Line("Press Enter (or e) to enter password and extract."))
		ya.preview_widget(job, ui.Text(lines):area(job.area):wrap(ui.Wrap.YES))
		return
	end

	local flat = {}
	local counts = { files = 0, dirs = 0, bytes = 0, encrypted = res.encrypted }
	flatten_tree(res.root, "", flat, counts)

	local summary = string.format(
		"%s · %d %s, %d %s",
		res.kind,
		counts.files,
		counts.files == 1 and "file" or "files",
		counts.dirs,
		counts.dirs == 1 and "folder" or "folders"
	)
	if counts.bytes > 0 then
		summary = summary .. " · " .. format_bytes(counts.bytes)
	end
	if res.truncated then
		summary = summary .. " (first " .. MAX_ENTRIES .. ")"
	end

	local header = {}
	table.insert(header, ui.Line(ui.Span(summary):style(ui.Style():fg("#6F6E4F"):bold())))
	if counts.encrypted then
		table.insert(
			header,
			ui.Line(ui.Span("🔒 Password-protected · Enter to unlock & extract"):style(ui.Style():fg("#A87400"):bold()))
		)
	else
		table.insert(header, ui.Line(ui.Span("Enter to choose destination & extract"):style(ui.Style():fg("#7A6A58"))))
	end
	table.insert(header, ui.Line(ui.Span(string.rep("─", math.max(10, area_w - 1))):style(ui.Style():fg("#7A6A58"))))

	local body_slots = math.max(1, area_h - #header)
	local skip = math.max(0, math.min(job.skip, math.max(0, #flat - body_slots)))

	for _, hline in ipairs(header) do
		table.insert(lines, hline)
	end

	for i = skip + 1, math.min(#flat, skip + body_slots) do
		local entry = flat[i]
		local spans = {
			ui.Span(entry.prefix):style(ui.Style():fg("#7A6A58")),
		}
		if entry.is_dir then
			table.insert(spans, ui.Span(entry.name):style(ui.Style():fg("#6F6E4F"):bold()))
		else
			table.insert(spans, ui.Span(entry.name))
			if entry.encrypted then
				table.insert(spans, ui.Span(" [pw]"):style(ui.Style():fg("#A87400")))
			end
			if entry.size and entry.size > 0 then
				local sz = "  " .. format_bytes(entry.size)
				if (#entry.prefix + #entry.name + #sz + (entry.encrypted and 5 or 0)) <= area_w then
					table.insert(spans, ui.Span(sz):style(ui.Style():fg("#7A6A58")))
				end
			end
		end
		table.insert(lines, ui.Line(spans))
	end

	ya.preview_widget(job, ui.Text(lines):area(job.area))
end

function M:seek(job)
	local h = cx.active.current.hovered
	if not h or h.url ~= job.file.url then
		return
	end
	ya.emit("peek", {
		math.max(0, cx.active.preview.skip + job.units),
		only_if = job.file.url,
	})
end

return M
