--- Renderer: converts a list of note descriptors into buffer content.
---
--- Buffer layout for a note with k content lines (0-indexed):
---
---   H   : # YYYY-MM-DD   ← header  (extmark anchored here)
---   H+1 : (blank)         ← display spacer; always present
---   H+2 : content[0]      ← content_start  (= H + 2)
---   ...
---   H+1+k : content[k-1]  ← content_end    (= H + 1 + k)
---   H+2+k : (blank)        ← separator
---   H+3+k : ---
---   H+4+k : (blank)        ← separator end
---   H+5+k : # YYYY-MM-DD  ← next note's header
---
--- For an empty note (k = 0), content_start (H+2) > content_end (H+1),
--- which is handled correctly as "no content" when writing back to disk.
---
--- The last note in the timeline has no trailing separator.

local M = {}
local loader = require("daily_timeline.loader")
local segment_mod = require("daily_timeline.segment")

--- Extmark namespace shared across all timeline buffers.
M.NAMESPACE = vim.api.nvim_create_namespace("daily_timeline")

--- Build buffer lines and per-note metadata from a list of notes.
---
---@param notes table[]  Each entry: { date = "YYYY-MM-DD", path = "..." }
---@return string[]       lines          Flat list of strings ready for nvim_buf_set_lines.
---@return table[]        segment_meta   Per-note: { note, header_line (0-idx) }
M.render = function(notes)
  local lines = {}
  local segment_meta = {}

  for i, note in ipairs(notes) do
    -- Record where this note's header starts (0-indexed = #lines before insert).
    local header_line = #lines

    -- Header line: "# YYYY-MM-DD"
    table.insert(lines, "# " .. note.date)
    -- Blank spacer that always follows the header.
    table.insert(lines, "")

    -- Content lines from the source file.
    local result = loader.load(note.path)
    for _, line in ipairs(result.lines) do
      table.insert(lines, line)
    end

    table.insert(segment_meta, {
      note = note,
      header_line = header_line,
    })

    -- Separator between consecutive notes (not after the last one).
    if i < #notes then
      table.insert(lines, "")    -- blank before ---
      table.insert(lines, "---")
      table.insert(lines, "")    -- blank after ---
    end
  end

  return lines, segment_meta
end

--- Place extmarks at every note header and return the assembled segment list.
---
--- Each returned segment is a table produced by segment.new() with:
---   date, path, header_extmark
---
---@param bufnr   number
---@param segment_meta table[]  Output of render().
---@return table[]  segments
M.set_extmarks = function(bufnr, segment_meta)
  local segments = {}

  for _, sm in ipairs(segment_meta) do
    local extmark_id = vim.api.nvim_buf_set_extmark(
      bufnr,
      M.NAMESPACE,
      sm.header_line,   -- row  (0-indexed)
      0,                -- col
      {}
    )

    table.insert(segments, segment_mod.new({
      date = sm.note.date,
      path = sm.note.path,
      header_extmark = extmark_id,
    }))
  end

  return segments
end

return M
