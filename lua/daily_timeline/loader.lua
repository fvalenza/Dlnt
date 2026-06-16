local M = {}

--- Load the lines of a daily-note file.
---
---@param path string  Absolute path to the Markdown file.
---@return { lines: string[] }
M.load = function(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return { lines = {} }
  end
  return { lines = lines }
end

return M
