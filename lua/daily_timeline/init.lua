--- daily_timeline — Neovim plugin entry point.
---
--- Minimal setup:
---
---   require("daily_timeline").setup({
---     notes_dir = "~/notes/daily",
---   })
---
--- After setup the following commands are available:
---
---   :DailyTimeline [start_date [end_date]]
---   :DailyTimelineOpenNote
---   :DailyTimelineRefresh

local M = {}

--- Configure the plugin and register commands.
---
---@param opts table|nil
---   notes_dir  string  Path to the directory that holds YYYY-MM-DD.md files.
---                      Supports "~" expansion. Default: "~/notes/daily".
M.setup = function(opts)
  require("daily_timeline.config").setup(opts)
  require("daily_timeline.commands").setup()
end

return M
