-- Notes repo helpers (Desktop\git\notes).
local M = {}

M.dir = vim.fs.normalize "~/Desktop/git/notes"

-- Commit everything in the notes repo and push to its upstream.
function M.sync()
  pcall(vim.cmd.wall)
  local function git(args, next)
    vim.system(vim.list_extend({ "git", "-C", M.dir }, args), { text = true }, function(out)
      vim.schedule(function()
        next(out)
      end)
    end)
  end
  git({ "add", "-A" }, function()
    git({ "commit", "-m", "notes: " .. os.date "%Y-%m-%d %H:%M" }, function()
      vim.notify "Pushing notes..."
      git({ "push" }, function(out)
        if out.code == 0 then
          vim.notify "Notes pushed"
        else
          vim.notify("Notes push failed:\n" .. (out.stderr or ""), vim.log.levels.ERROR)
        end
      end)
    end)
  end)
end

return M
