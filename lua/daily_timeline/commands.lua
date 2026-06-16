--- Commands: registers all user-facing Vim commands.

local M = {}

M.setup = function()
  local timeline = require("daily_timeline.timeline")

  --- :DailyTimeline [start_date [end_date]]
  --- Opens the timeline, optionally filtered to a date range.
  vim.api.nvim_create_user_command("DailyTimeline", function(args)
    local fargs = args.fargs
    timeline.open({
      start_date = fargs[1],   -- nil when not supplied
      end_date = fargs[2],
    })
  end, {
    nargs = "*",
    desc = "Open daily notes timeline (optionally filtered: start_date end_date)",
  })

  --- :DailyTimelineOpenNote
  --- Open the source file for the note under the cursor.
  vim.api.nvim_create_user_command("DailyTimelineOpenNote", function()
    timeline.open_note()
  end, {
    nargs = 0,
    desc = "Open the source file for the daily note under the cursor",
  })

  --- :DailyTimelineRefresh
  --- Rebuild the timeline buffer from disk.
  vim.api.nvim_create_user_command("DailyTimelineRefresh", function()
    timeline.refresh()
  end, {
    nargs = 0,
    desc = "Rebuild the daily timeline from source files",
  })
end

return M
