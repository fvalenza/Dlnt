--- Timeline: orchestrates scanning, rendering, extmark management, and navigation.

local M = {}
local scanner = require("daily_timeline.scanner")
local renderer = require("daily_timeline.renderer")
local sync = require("daily_timeline.sync")

--- Single shared state for the active timeline.
--- Using a plain table so that sync.lua (and refresh) always read current data.
local state = {
  bufnr = nil,
  segments = {},
  opts = {},
}

--- Find an already-existing timeline buffer by name, or nil.
local function find_existing_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf)
      and vim.api.nvim_buf_get_name(buf):match("DailyTimeline$")
    then
      return buf
    end
  end
  return nil
end

--- (Re-)populate `bufnr` with rendered content and set up extmarks.
--- Does NOT open/switch to the buffer.
---@param bufnr  number
---@param notes  table[]
local function populate(bufnr, notes)
  -- Remove stale extmarks before writing new content.
  vim.api.nvim_buf_clear_namespace(bufnr, renderer.NAMESPACE, 0, -1)

  local lines, segment_meta = renderer.render(notes)

  -- Allow modifications while we write.
  vim.bo[bufnr].modifiable = true
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)

  local segments = renderer.set_extmarks(bufnr, segment_meta)
  state.segments = segments
end

--- Open (or re-use) the timeline buffer.
---
---@param opts table|nil
---   start_date  string  "YYYY-MM-DD"  lower date bound (inclusive)
---   end_date    string  "YYYY-MM-DD"  upper date bound (inclusive)
M.open = function(opts)
  opts = opts or {}
  state.opts = opts

  local notes = scanner.find_notes({
    start_date = opts.start_date,
    end_date = opts.end_date,
  })

  if #notes == 0 then
    vim.notify("DailyTimeline: no notes found", vim.log.levels.WARN)
    return
  end

  -- Reuse an existing timeline buffer when available.
  local bufnr = find_existing_buf()
  local is_new = bufnr == nil

  if is_new then
    bufnr = vim.api.nvim_create_buf(false, true)
    vim.bo[bufnr].buftype = "nofile"
    vim.bo[bufnr].bufhidden = "hide"
    vim.bo[bufnr].swapfile = false
    vim.bo[bufnr].filetype = "markdown"
    vim.api.nvim_buf_set_name(bufnr, "DailyTimeline")
  end

  state.bufnr = bufnr

  populate(bufnr, notes)

  -- Attach the sync handler only once (when the buffer is first created).
  if is_new then
    sync.attach(bufnr, state)
  end

  vim.api.nvim_set_current_buf(bufnr)
end

--- Rebuild the timeline from disk without opening a new buffer.
M.refresh = function()
  if not state.bufnr or not vim.api.nvim_buf_is_valid(state.bufnr) then
    vim.notify("DailyTimeline: no active timeline to refresh", vim.log.levels.WARN)
    return
  end

  local notes = scanner.find_notes({
    start_date = state.opts.start_date,
    end_date = state.opts.end_date,
  })

  if #notes == 0 then
    vim.api.nvim_buf_set_lines(state.bufnr, 0, -1, false, { "No notes found." })
    state.segments = {}
    vim.notify("DailyTimeline: no notes found", vim.log.levels.WARN)
    return
  end

  populate(state.bufnr, notes)
  vim.notify("DailyTimeline: refreshed (" .. #notes .. " notes)", vim.log.levels.INFO)
end

--- Return the segment that contains the current cursor position, or nil.
---@return table|nil  { date, path, header_extmark }
M.segment_at_cursor = function()
  if not state.bufnr or not vim.api.nvim_buf_is_valid(state.bufnr) then
    return nil
  end
  -- nvim_win_get_cursor returns {row (1-based), col}.
  local cursor_line = vim.api.nvim_win_get_cursor(0)[1] - 1   -- convert to 0-indexed

  local seg, _ = require("daily_timeline.sync").find_segment_at_line(
    cursor_line, state.segments, state.bufnr
  )
  return seg
end

--- Open the source file that corresponds to the note under the cursor.
M.open_note = function()
  local seg = M.segment_at_cursor()
  if not seg then
    vim.notify("DailyTimeline: no note at cursor", vim.log.levels.WARN)
    return
  end
  vim.cmd("edit " .. vim.fn.fnameescape(seg.path))
end

return M
