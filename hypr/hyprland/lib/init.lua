HOME = os.getenv("HOME")

function is_file_exists(name)
   local f = io.open(name, "r")
   if f ~= nil then
      io.close(f)
      return true
   else
      return false
   end
end

function create_if_not_exists(path)
   if not is_file_exists(path) then
      os.execute("mkdir -p \"$(dirname \"" .. path .. "\")\"")
      os.execute("echo '-- This file will not be overwritten across dots-hyprland updates.\n-- The file name is for the sake of organization and does not matter\n-- See the corresponding files in ~/.config/hypr/hyprland for examples' > \"" .. path .. "\"")
      return true
   end
   return false
end

function workspace_in_group(i)
    local curr = hl.get_active_workspace().id
    local newVal = math.floor((curr - 1) / workspaceGroupSize) * workspaceGroupSize + i
    -- hl.notification.create({ text = "curr " .. curr .. " floor " .. math.floor(curr / 10) .. " new " .. newVal, duration = 5000 })
    return newVal
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Cheatsheet-integrated bind DSL.
--
-- The Quickshell cheatsheet buckets binds by their "Category: Name" description
-- prefix. Repeating the category on every bind is noisy, so this DSL lets a
-- Lua file open a section once, then declare binds against the current section.
--
-- Example:
--   hl.cheat.section("Shell", "terminal")   -- name, optional Material icon
--   hl.cheat.bind("Toggle search", "ALT + Space", hl.dsp.global("quickshell:searchToggle"))
--   hl.cheat.bind("Copy an emoji",  "SUPER + Period", hl.dsp.exec_cmd("..."), { transparent = true })
--
-- Section icons are written to ~/.config/hypr/cheat_categories.json so the
-- QML cheatsheet can render them without a Lua↔QML runtime bridge.
-- ─────────────────────────────────────────────────────────────────────────────
hl.cheat = {}
hl.cheat._current = nil
hl.cheat._sections = {}            -- ordered list of {name, icon, column_break}
hl.cheat._pending_column_break = false
hl.cheat._dirty = false            -- manifest has pending writes
hl.cheat._manifest_path = HOME .. "/.config/hypr/cheat_categories.json"

-- Keybind overrides written by the shell (services/KeybindOverrides.qml) when
-- a bind is edited from the cheatsheet. A plain Lua table keyed by the bind's
-- "Category: Name" description, so reading it needs no JSON parser:
--     return { ["Session: Lock"] = "SUPER + SHIFT + L" }
--
-- Applied at declaration time by hl.cheat.bind, which means Hyprland simply
-- sees the bind declared with a different chord. No unbind/rebind, and no
-- dependence on the Lua registry ref id (which is not stable across reloads).
--
-- pcall is load-bearing: a truncated or hand-mangled override file must never
-- take the whole config down with it. On any failure the defaults apply.
hl.cheat._overrides = {}
hl.cheat._overrides_path = HOME .. "/.config/hypr/hyprland/shellOverrides/keybinds.lua"
if is_file_exists(hl.cheat._overrides_path) then
    local ok, tbl = pcall(dofile, hl.cheat._overrides_path)
    if ok and type(tbl) == "table" then
        hl.cheat._overrides = tbl
    end
end

local function _json_escape(s)
    return (s:gsub("\\", "\\\\"):gsub("\"", "\\\""):gsub("\n", "\\n"))
end

-- Serialize the ordered section list to JSON and atomically flush it to the
-- manifest file. The QML side (`services/HyprlandKeybinds.qml`) watches the
-- file via `FileView { watchChanges: true }` and would otherwise catch a
-- mid-write partial file - hence the `.tmp` + `os.rename` dance.
--
-- Called via hl.cheat.flush() from the tail of each Lua file that declared
-- sections. `hl.cheat.section()` and `hl.cheat.column_break()` only mark the
-- manifest dirty; they don't write on their own. This drops the number of
-- writes during config load from `N sections` down to 1-per-file.
function hl.cheat._flush_manifest()
    local parts = {}
    for _, s in ipairs(hl.cheat._sections) do
        local kv = { string.format("\"name\": \"%s\"", _json_escape(s.name)) }
        if s.icon and s.icon ~= "" then
            kv[#kv + 1] = string.format("\"icon\": \"%s\"", _json_escape(s.icon))
        end
        if s.column_break then
            kv[#kv + 1] = "\"column_break\": true"
        end
        if s.pseudo_binds and #s.pseudo_binds > 0 then
            local pb_parts = {}
            for _, p in ipairs(s.pseudo_binds) do
                pb_parts[#pb_parts + 1] = string.format(
                    "{ \"mods\": \"%s\", \"key\": \"%s\", \"description\": \"%s\" }",
                    _json_escape(p.mods or ""),
                    _json_escape(p.key or ""),
                    _json_escape(p.description or "")
                )
            end
            kv[#kv + 1] = "\"pseudo_binds\": [" .. table.concat(pb_parts, ", ") .. "]"
        end
        parts[#parts + 1] = "    { " .. table.concat(kv, ", ") .. " }"
    end
    local body = "{\n  \"sections\": [\n" .. table.concat(parts, ",\n") .. "\n  ]\n}\n"
    local tmp = hl.cheat._manifest_path .. ".tmp"
    local f = io.open(tmp, "w")
    if f then
        f:write(body)
        f:close()
        os.rename(tmp, hl.cheat._manifest_path)
    end
    hl.cheat._dirty = false
end

-- Flush any pending manifest changes. Idempotent; safe to call multiple times.
-- Call this at the bottom of every file that declared sections (main keybinds,
-- custom keybinds). A safety net also runs on config.reloaded / hyprland.start
-- in case a user Lua file forgets.
function hl.cheat.flush()
    if hl.cheat._dirty then
        hl.cheat._flush_manifest()
    end
end

-- Force the NEXT hl.cheat.section() call to start a new cheatsheet column.
-- Mirrors the `# !` marker from the old keybinds.conf format.
function hl.cheat.column_break()
    hl.cheat._pending_column_break = true
end

-- Open a section. Subsequent hl.cheat.bind() calls are tagged with this category.
-- The optional icon is a Material Symbol name (e.g. "terminal", "dashboard").
-- Marks the manifest dirty; flushed by hl.cheat.flush() at end of file.
function hl.cheat.section(name, icon)
    hl.cheat._current = name
    local entry = { name = name }
    if icon and icon ~= "" then entry.icon = icon end
    if hl.cheat._pending_column_break then
        entry.column_break = true
        hl.cheat._pending_column_break = false
    end
    hl.cheat._sections[#hl.cheat._sections + 1] = entry
    hl.cheat._dirty = true
end

-- Safety net: flush any un-flushed changes after config finishes loading,
-- regardless of whether user Lua files called hl.cheat.flush() explicitly.
-- `hyprland.start` fires once on first launch; `config.reloaded` fires after
-- every subsequent `hyprctl reload`. Together they cover both cases.
hl.on("hyprland.start", function() hl.cheat.flush() end)
hl.on("config.reloaded", function() hl.cheat.flush() end)

-- Cheatsheet DSL - three-verb API, keychord-first for readability:
--
--   hl.cheat.bind(keychord, action, name [, opts])   -- visible row + real bind
--   hl.cheat.hide(keychord, action [, opts])         -- real bind, hidden from cheatsheet
--   hl.cheat.show(mods, key, name)                   -- display-only pseudo row
--
-- Example:
--   hl.cheat.section("Media", "music_note")
--   hl.cheat.show("",             "⏮/⏭",   "Previous/Next track")
--   hl.cheat.hide("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
--   hl.cheat.hide("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
--   hl.cheat.bind("SUPER + ALT + M", hl.dsp.exec_cmd("wpctl …"), "Toggle mic", { locked = true })

-- Visible: registers a real Hyprland bind AND a cheatsheet row.
-- Description is auto-composed as "<Category>: <name>" so the cheatsheet groups it.
--
-- Also accepts the legacy (name, keychord, action, opts) call form for
-- backward-compat with custom/keybinds.lua overrides - detected by arg 2's
-- type (string = legacy keychord, userdata/function = new action).
function hl.cheat.bind(keychord, action, name, opts)
    if type(action) == "string" then
        keychord, action, name, opts = action, name, keychord, opts
    end
    opts = opts or {}
    if hl.cheat._current then
        opts.description = string.format("%s: %s", hl.cheat._current, name)
    else
        opts.description = name
    end
    -- An override replaces the declared chord for this description. Only
    -- hl.cheat.bind is hooked: hl.cheat.hide has no description, so it has no
    -- identity to key an override on and no cheatsheet row to edit from.
    -- Type guard: a hand-edited non-string value must not abort keybinds.lua.
    local override = hl.cheat._overrides[opts.description]
    if type(override) == "string" then
        keychord = override
    end
    hl.bind(keychord, action, opts)
end

-- Hidden: registers a real Hyprland bind but no cheatsheet row (companion /
-- fallback binds). Kept in the DSL so a section's non-visible binds sit next
-- to their visible counterparts.
function hl.cheat.hide(keychord, action, opts)
    hl.bind(keychord, action, opts)
end

-- Pseudo: display-only cheatsheet row with no real Hyprland bind. Summarizes
-- a group of hl.cheat.hide binds (e.g. Prev/Next track, Vol +/-). Mirrors the
-- old keybinds.conf `# /# bind = MODS, KEY, , # description` convention.
--
--   hl.cheat.show("",       "⏮/⏭",     "Previous/Next track")
--   hl.cheat.show("SUPER",  "+/-",      "Zoom in/out")
--   hl.cheat.show("ALT",    "H/J/K/L",  "Focus in direction")
--
-- `mods` is a "+"-joined string ("ALT + CTRL") or "" for no mods. Non-real
-- mods like "Volume" / "Brightness" are allowed - they render as chips.
function hl.cheat.show(mods, key, name)
    if not hl.cheat._current then return end
    local section = hl.cheat._sections[#hl.cheat._sections]
    if not section then return end
    section.pseudo_binds = section.pseudo_binds or {}
    section.pseudo_binds[#section.pseudo_binds + 1] = {
        mods = mods or "",
        key = key or "",
        description = name or "",
    }
    hl.cheat._dirty = true
end

-- Legacy aliases - the pre-rename verbs. Kept as thin shims so existing
-- custom/keybinds.lua files (and copy-pasted snippets) keep working. New
-- code should use hl.cheat.hide / hl.cheat.show instead.
hl.cheat.silent = hl.cheat.hide
function hl.cheat.pseudo(description, mods, key) hl.cheat.show(mods, key, description) end
