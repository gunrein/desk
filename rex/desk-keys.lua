-- Let Command chords reach desk when it is the program in the
-- focused pane, and keep Rex's own meaning for them everywhere else.
--
-- Load it from ~/.config/rex/init.lua with:
--
--   dofile("/path/to/desk/rex/desk-keys.lua")
--
-- and run `rex config reload`.
--
-- How it works. Each key below is bound to a custom action. The action
-- looks at the pane the key is going to:
--
--   * in a pane running desk, it types the same chord with Control into
--     the terminal, as the bytes a terminal sends for it;
--   * in any other pane, it asks the app to perform the action Rex
--     binds to the key by default, with rex.client.queue.
--
-- Two earlier versions did not work, with Rex 1.0.2:
--
--   * Binding each key to a Lua function that called
--     rex.client.perform. Outside desk the default action was not
--     performed and the raw key reached the terminal, so Command+V
--     stopped pasting.
--   * Sending the chord to desk with the app's pane.send_key action, or
--     with the terminal's "input" method. The first did not reach desk,
--     and this version of Rex has no "input" method.
--
-- The defaults are from the "Default shortcut" column of Rex's action
-- reference (Rex 1.0.2). If Rex changes a default, or you have changed
-- one in the app, change it here too.
--
-- Not included:
--   * Command+V: Rex's paste already reaches desk as a paste.
--   * Command with S, Z, Shift+Z, X: Rex does not bind them, so they
--     reach desk as they are.
--   * Command with a digit, which switches Rex tabs. In desk, Control
--     with 1, 2 or 3 switches views.
--   * Command with left and right: Rex's default sends a key to the
--     terminal, and its reference does not say which.

local terminal = "com.superlogical.terminal"

-- Whether the pane the key is going to is running desk. This asks for
-- the program in the foreground, not the pane's title: a shell in a
-- directory named desk can have that title too.
local function in_desk(ctx)
  local ok, res = pcall(rex.block.call, terminal, "process", { block_id = ctx.block_id })
  if not ok or type(res) ~= "table" then return false end
  return type(res.foreground) == "table" and res.foreground.name == "desk"
end

-- key, a name for its action, Rex's default action for the key, and
-- the bytes of the same chord with Control.
local keys = {
  { "cmd+f",           "find",         "client.find.open",       "\6" },
  { "cmd+g",           "find_next",    "client.find.next",       "\7" },
  { "cmd+a",           "select_all",   "pane.select_all",        "\1" },
  { "cmd+c",           "copy",         "pane.copy",              "\3" },
  { "cmd+w",           "close",        "client.close",           "\23" },
  { "shift+cmd+w",     "close_window", "client.window.close",    "\27[119;6u" },
  { "cmd+p",           "go_to",        "pane.go_to",             "\16" },
  { "cmd+up",          "prompt_up",    "client.prompt.previous", "\27[1;5A" },
  { "cmd+down",        "prompt_down",  "client.prompt.next",     "\27[1;5B" },
  { "shift+cmd+left",  "split_left",   "pane.split.left",        "\27[1;6D" },
  { "shift+cmd+right", "split_right",  "pane.split.right",       "\27[1;6C" },
  { "shift+cmd+up",    "split_up",     "pane.split.up",          "\27[1;6A" },
  { "shift+cmd+down",  "split_down",   "pane.split.down",        "\27[1;6B" },
}

-- DESK_KEYS_ONLY limits the keys that are bound, for trying a few first:
-- a table of key names set before this file is loaded.
local only = rawget(_G, "DESK_KEYS_ONLY")

local function wanted(key)
  if only == nil then return true end
  for _, k in ipairs(only) do
    if k == key then return true end
  end
  return false
end

for _, entry in ipairs(keys) do
  local key, name, default, bytes = entry[1], "desk_or_" .. entry[2], entry[3], entry[4]
  if wanted(key) then
    rex.action{
      name  = name,
      title = "Desk or " .. default,
      run   = function(ctx, args)
        if in_desk(ctx) then
          rex.block.call(terminal, "write", { block_id = ctx.block_id, data = bytes })
        else
          rex.client.queue(default)
        end
      end,
    }
    rex.bind(key, name)
  end
end
