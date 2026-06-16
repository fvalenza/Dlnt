local M = {}

--- Default configuration values.
M.defaults = {
  --- Directory that contains the daily-note files.
  notes_dir = "~/notes/daily",
}

--- Active configuration (populated by setup()).
M.options = {}

--- Merge user-supplied options with defaults and store them.
---@param opts table|nil
M.setup = function(opts)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
end

return M
