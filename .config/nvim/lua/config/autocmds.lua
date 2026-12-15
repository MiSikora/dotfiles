vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  group = vim.api.nvim_create_augroup("mehow/highlight_yank", { clear = true }),
  desc = "Highlight text when yanking or putting",
  callback = function()
    vim.hl.hl_op()
  end,
})
