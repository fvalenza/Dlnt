local M = {}

--- Create a new segment table.
---
--- A segment represents one daily note inside the timeline buffer.
---
--- Fields:
---   date            string  "YYYY-MM-DD"
---   path            string  Absolute path to the source file.
---   header_extmark  number  Extmark id anchored to the "# date" header line.
---
---@param opts table
---@return table
M.new = function(opts)
  return {
    date = opts.date,
    path = opts.path,
    header_extmark = opts.header_extmark,
  }
end

return M
