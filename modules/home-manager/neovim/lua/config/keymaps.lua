vim.keymap.set("n", "<leader>e", "<Cmd>Neotree toggle<CR>", { desc = "Toggle file tree" })
vim.keymap.set("n", "<leader>E", "<Cmd>Neotree reveal<CR>", { desc = "Reveal current file" })
vim.keymap.set("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  vim.keymap.set("n", "<C-" .. key .. ">", "<C-w>" .. key, { desc = "Focus pane " .. direction })
end

-- Move the shared border in the requested direction. Right/bottom panes use
-- their left/top border, so moving left/up grows them rather than shrinking.
local function resize_border(horizontal, offset)
  if vim.api.nvim_win_get_config(0).relative ~= "" then return end
  local current = vim.fn.winnr()
  local next_window = vim.fn.winnr(horizontal and "l" or "j")
  local border = next_window ~= current and current or vim.fn.winnr(horizontal and "h" or "k")
  if next_window == current and border == current then return end
  if horizontal then
    vim.fn.win_move_separator(border, offset)
  else
    vim.fn.win_move_statusline(border, offset)
  end
end

-- Ctrl+arrows can also be held down to move the border continuously.
for _, resize in ipairs({
  { key = "h", arrow = "Left",  horizontal = true,  offset = -5 },
  { key = "j", arrow = "Down",  horizontal = false, offset = 2 },
  { key = "k", arrow = "Up",    horizontal = false, offset = -2 },
  { key = "l", arrow = "Right", horizontal = true,  offset = 5 },
}) do
  for _, key in ipairs({ "<leader>w" .. resize.key, "<C-" .. resize.arrow .. ">" }) do
    vim.keymap.set("n", key, function() resize_border(resize.horizontal, resize.offset) end,
      { desc = "Move pane border " .. resize.arrow:lower() })
  end
end
vim.keymap.set("n", "<leader>w=", "<C-w>=", { desc = "Equalize pane sizes" })
