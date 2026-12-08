local M = {}

local api = vim.api

-- a real markdown file on disk (not a scratch, help or plugin buffer)
local function is_md_file(buf)
  return vim.bo[buf].filetype == "markdown" and vim.bo[buf].buftype == "" and api.nvim_buf_get_name(buf) ~= ""
end

function M.close()
  pcall(vim.cmd, "Markview splitClose")
end

-- <leader>ee: open the preview split for the current buffer, or close it if open
function M.toggle()
  if not is_md_file(api.nvim_get_current_buf()) then
    return
  end
  pcall(vim.cmd, "Markview splitToggle")
end

-- `q` dismisses the preview, but only while it is open, so macro recording
-- keeps working in markdown buffers the rest of the time
local function map_q(buf)
  if api.nvim_buf_is_valid(buf) then
    vim.keymap.set("n", "q", M.close, { buffer = buf, silent = true, nowait = true, desc = "Close markview split" })
  end
end

local function unmap_q(buf)
  if api.nvim_buf_is_valid(buf) then
    pcall(vim.keymap.del, "n", "q", { buffer = buf })
  end
end

-- called from the markview plugin spec, so none of this loads until the first
-- markdown file is opened
function M.setup()
  local group = api.nvim_create_augroup("MarkviewSplit", { clear = true })

  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "MarkviewSplitviewOpen",
    callback = function(args)
      map_q(args.data.source)
      map_q(args.data.preview_buffer)
    end,
  })

  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "MarkviewSplitviewClose",
    callback = function(args)
      unmap_q(args.data.source)
      unmap_q(args.data.preview_buffer)
    end,
  })

  -- :q / :wq → close the preview first so Neovim doesn't linger with only the preview
  api.nvim_create_autocmd("QuitPre", {
    group = group,
    callback = function(args)
      if is_md_file(args.buf) then
        M.close()
      end
    end,
  })

  -- :bd or switching to another buffer → close the preview
  api.nvim_create_autocmd("BufWinLeave", {
    group = group,
    callback = function(args)
      if is_md_file(args.buf) then
        vim.schedule(M.close)
      end
    end,
  })
end

return M
