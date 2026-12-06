-- run inside an nvim by the close popup (close.sh), in two calls:
--   "check": looks for files changed on disk since nvim read them. checktime from a script
--            only runs once the call returns, so the answer is collected by the second call
--   "save":  saves every modified file buffer, returns what stayed unsaved, one "file (reason)" per line
-- a file also changed on disk, by an agent for example, stays unsaved, a write would overwrite that change.
-- the FileChangedShell handler stops nvim's own y/n prompt for those.
return function(phase)
  local st = _G.__quit_save or {}
  _G.__quit_save = st
  if phase == "check" then
    st.ondisk = {}
    st.au = vim.api.nvim_create_autocmd("FileChangedShell", {
      callback = function(a)
        st.ondisk[a.buf] = true
        vim.v.fcs_choice = "" -- leave the buffer as it is
      end,
    })
    -- plain checktime skips buffers not shown in a window, so each one by number
    for _, b in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
      if b.name ~= "" and vim.bo[b.bufnr].buftype == "" then pcall(vim.cmd, "checktime " .. b.bufnr) end
    end
    return ""
  end

  if st.au then pcall(vim.api.nvim_del_autocmd, st.au) end
  local ondisk = st.ondisk or {}
  local left = {}
  for _, b in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
    if vim.bo[b.bufnr].buftype == "" then -- panels like the tree don't count
      local name = b.name == "" and "[no name]" or vim.fn.fnamemodify(b.name, ":~:.")
      if b.name == "" then
        left[#left + 1] = name .. " (no file name)"
      elseif ondisk[b.bufnr] then
        left[#left + 1] = name .. " (changed on disk too)"
      else
        local ok, err = pcall(vim.api.nvim_buf_call, b.bufnr, function()
          vim.cmd("silent write")
        end)
        if not ok then
          left[#left + 1] = name .. " (" .. (tostring(err):gsub("\n", " ")) .. ")"
        end
      end
    end
  end
  _G.__quit_save = nil
  return table.concat(left, "\n")
end
