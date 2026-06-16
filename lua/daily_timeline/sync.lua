--- Sync: attaches to the timeline buffer and writes edits back to source files.
---
--- Write-back formula (all line numbers are 0-indexed):
---
---   content_start = header_line + 2          (skip "# date" + blank spacer)
---
---   For non-last segments:
---     content_end = next_header_line - 4      (skip blank + --- + blank before next header)
---
---   For the last segment:
---     content_end = buf_line_count - 1
---
---   If content_start > content_end the note has no content; write an empty file.

local M = {}
local renderer = require("daily_timeline.renderer")

--- uv handle, compatible with both Neovim 0.9 (vim.uv) and older (vim.loop).
local uv = vim.uv or vim.loop

--- Per-segment debounce timers keyed by header_extmark id.
local timers = {}

--- Return the current 0-indexed line of a segment's header extmark.
---@param bufnr   number
---@param segment table
---@return number|nil
local function header_line_of(bufnr, segment)
  local pos = vim.api.nvim_buf_get_extmark_by_id(
    bufnr, renderer.NAMESPACE, segment.header_extmark, {}
  )
  if not pos or #pos == 0 then
    return nil
  end
  return pos[1]   -- row (0-indexed)
end

--- Find which segment owns the given buffer line.
---
--- Returns the segment whose header extmark is the closest one at or above
--- `line`, plus its 1-based index inside `all_segments`.
---
---@param line        number   0-indexed buffer line that was edited.
---@param all_segs    table[]  The plugin's current segments list.
---@param bufnr       number
---@return table|nil  segment
---@return number|nil index    1-based index in all_segs
M.find_segment_at_line = function(line, all_segs, bufnr)
  local best_seg = nil
  local best_idx = nil
  local best_hline = -1

  for i, seg in ipairs(all_segs) do
    local hline = header_line_of(bufnr, seg)
    if hline and hline <= line and hline > best_hline then
      best_hline = hline
      best_seg = seg
      best_idx = i
    end
  end

  return best_seg, best_idx
end

--- Write the content of one segment back to its source file.
---
---@param bufnr    number
---@param segment  table    Single segment (date, path, header_extmark).
---@param all_segs table[]  All segments in the timeline (needed for boundary calc).
---@param seg_idx  number   1-based index of `segment` inside `all_segs`.
M.write_segment = function(bufnr, segment, all_segs, seg_idx)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end

  local hline = header_line_of(bufnr, segment)
  if hline == nil then
    vim.notify(
      "DailyTimeline: extmark lost for " .. segment.date .. ", skipping write",
      vim.log.levels.WARN
    )
    return
  end

  local content_start = hline + 2   -- skip "# date" and blank spacer

  local content_end
  if seg_idx < #all_segs then
    local next_hline = header_line_of(bufnr, all_segs[seg_idx + 1])
    if next_hline == nil then
      vim.notify(
        "DailyTimeline: extmark lost for next segment, skipping write",
        vim.log.levels.WARN
      )
      return
    end
    -- Before next header: blank + --- + blank  (3 lines)
    content_end = next_hline - 4
  else
    content_end = vim.api.nvim_buf_line_count(bufnr) - 1
  end

  local lines
  if content_start > content_end then
    lines = {}   -- empty note
  else
    lines = vim.api.nvim_buf_get_lines(bufnr, content_start, content_end + 1, false)
  end

  local ok, err = pcall(vim.fn.writefile, lines, segment.path)
  if not ok then
    vim.notify(
      "DailyTimeline: failed to write " .. segment.path .. ": " .. tostring(err),
      vim.log.levels.ERROR
    )
  end
end

--- Cancel any pending debounce timer for a segment.
---@param key number  header_extmark id used as timer key.
local function cancel_timer(key)
  local t = timers[key]
  if t then
    t:stop()
    t:close()
    timers[key] = nil
  end
end

--- Attach an on_lines handler to `bufnr` that syncs edits to source files.
---
--- The handler uses a 500 ms debounce to coalesce rapid edits before writing.
---
---@param bufnr  number
---@param state  table  { segments = table[] }  (shared reference; segments may be
---                     replaced on refresh, so always read state.segments live)
M.attach = function(bufnr, state)
  vim.api.nvim_buf_attach(bufnr, false, {
    on_lines = function(_, buf, _, firstline, _lastline_old, _lastline_new)
      local seg, idx = M.find_segment_at_line(firstline, state.segments, buf)
      if not seg then
        return
      end

      local key = seg.header_extmark
      cancel_timer(key)

      local timer = uv.new_timer()
      timers[key] = timer
      timer:start(500, 0, vim.schedule_wrap(function()
        cancel_timer(key)
        if vim.api.nvim_buf_is_valid(buf) then
          M.write_segment(buf, seg, state.segments, idx)
        end
      end))
    end,

    on_detach = function()
      -- Clean up all pending timers when the buffer is detached / deleted.
      for key, _ in pairs(timers) do
        cancel_timer(key)
      end
    end,
  })
end

return M
