-- Migrated from ~/.tmux.conf (prefix ctrl+a) and iTerm2 profile "Shell".

-- tmux
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>r", "client.config.reload")
rex.bind("ctrl+a>]", "client.tab.next")
rex.bind("ctrl+a>[", "client.tab.previous")
-- tmux defaults that were never in .tmux.conf
rex.bind("ctrl+a>z", "pane.zoom")              -- zoom / unzoom pane
rex.bind("ctrl+a>c", "client.tab.new")         -- new tab (plain shell)
rex.bind("ctrl+a>x", "pane.close")
rex.bind("ctrl+a>;", "pane.focus_previous")    -- last pane

-- iTerm2 profile "Shell": ctrl+digit keys that send a single control byte
rex.bind("ctrl+2", "pane.send_key", { key = "ctrl+shift+2" })
rex.bind("ctrl+3", "pane.send_key", { key = "esc" })
rex.bind("ctrl+4", "pane.send_key", { key = "ctrl+\\" })
rex.bind("ctrl+5", "pane.send_key", { key = "ctrl+]" })
rex.bind("ctrl+6", "pane.send_key", { key = "ctrl+shift+6" })
rex.bind("ctrl+7", "pane.send_key", { key = "ctrl+shift+-" })
rex.bind("ctrl+8", "pane.send_key", { key = "backspace" })
rex.bind("ctrl+-", "pane.send_key", { key = "ctrl+shift+-" })

-- vim-tmux-navigator: ctrl+h/j/k/l move between panes, unless vim is in the
-- focused pane, in which case the key goes to vim (from ~/.tmux.conf:20-25).
local function is_vim_name(s)
  if type(s) ~= "string" then return false end
  local n = s:match("[^/]+$") or s
  n = n:gsub("diff$", "")
  for _, c in ipairs({ n, (n:gsub("^g", "")) }) do
    if c == "view" or c:match("^l?n?vim?x?$") then return true end
  end
  return false
end

rex.action{
  name = "vim_aware_focus",
  title = "Focus Pane (Vim Aware)",
  args = { direction = "string", key = "string" },
  run = function(ctx, args)
    local p = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
    local fg = p and p.foreground
    if fg and (is_vim_name(fg.argv0) or is_vim_name(fg.path)) then
      rex.client.queue("pane.send_key", { key = args.key })
    else
      rex.client.queue("pane.focus", { direction = args.direction })
    end
  end,
}

rex.bind("ctrl+h", "vim_aware_focus", { direction = "left", key = "ctrl+h" })
rex.bind("ctrl+j", "vim_aware_focus", { direction = "down", key = "ctrl+j" })
rex.bind("ctrl+k", "vim_aware_focus", { direction = "up", key = "ctrl+k" })
rex.bind("ctrl+l", "vim_aware_focus", { direction = "right", key = "ctrl+l" })

-- Machine-specific settings live in ~/.config/rex/local.lua (not in dotfiles).
-- It may return { session_homes = { Label = "~/dir" } } to add or override homes.
local ok_local, local_config = pcall(require, "local")
if not ok_local or type(local_config) ~= "table" then local_config = {} end

-- Each Rex session (sidebar group) can have a home folder, keyed by its label.
local session_homes = { Personal = "~/dotfiles" }
for label, dir in pairs(local_config.session_homes or {}) do session_homes[label] = dir end

local HOME = os.getenv("HOME") or ""
local function expand(dir)
  if dir and dir:sub(1, 1) == "~" then return HOME .. dir:sub(2) end
  return dir
end

-- The focused pane's directory, unless it's missing or just ~.
local function focused_cwd(block_id)
  if not block_id then return nil end
  local ok, p = pcall(rex.block.call, "com.superlogical.terminal", "process", { block_id = block_id })
  local cwd = ok and p and p.foreground and p.foreground.cwd or nil
  if cwd == HOME then return nil end
  return cwd
end

local function session_home(session_id)
  local ok, view = pcall(rex.call, "session.view", { session_id = session_id })
  local label = ok and view and view.label
  return expand(label and session_homes[label])
end

-- cmd+t opens a new tab running `c` (claude) in the focused pane's directory,
-- or the session's home folder when there's no better directory.
-- Claude gets the left 60% (~95 columns on a laptop; prose wraps to pane width)
-- and a shell in the same directory sits on the right, like the old tmux layout.
-- When claude exits, its pane drops to a normal shell instead of closing.
local CLAUDE_TAB_RATIO = 0.6
rex.action{
  name = "claude_tab",
  title = "New Claude Tab",
  run = function(ctx)
    local cwd = focused_cwd(ctx.block_id) or session_home(ctx.session_id)
    return rex.call("session.new_window", {
      session_id = ctx.session_id,
      layout = { split = {
        direction = "horizontal",
        ratio = CLAUDE_TAB_RATIO,
        before = { block = {  -- listed first, so it gets focus
          flavor = "com.superlogical.terminal.shell",
          options = { shell = "none", cwd = cwd, command = { "/bin/zsh", "-ilc", "c; exec zsh -l" } },
        } },
        after = { block = {
          flavor = "com.superlogical.terminal.shell",
          options = { cwd = cwd },
        } },
      } },
    })
  end,
}
rex.bind("cmd+t", "claude_tab")
