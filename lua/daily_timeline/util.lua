local M = {}

--- Expand a path, resolving ~ and environment variables.
---@param path string
---@return string
M.expand = function(path)
  return vim.fn.expand(path)
end

--- Check whether a file exists and is readable.
---@param path string
---@return boolean
M.file_exists = function(path)
  return vim.fn.filereadable(path) == 1
end

--- Read all lines from a file.
---@param path string
---@return string[]
M.read_file = function(path)
  return vim.fn.readfile(path)
end

--- Write lines to a file, creating it if necessary.
---@param path string
---@param lines string[]
---@return boolean ok
M.write_file = function(path, lines)
  return vim.fn.writefile(lines, path) == 0
end

--- Return true if `s` matches the YYYY-MM-DD date pattern.
---@param s string
---@return boolean
M.is_date = function(s)
  return s:match("^%d%d%d%d%-%d%d%-%d%d$") ~= nil
end

return M
