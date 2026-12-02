require("nvim-autopairs").setup({ check_ts = true })

require("blink.cmp").setup({
  -- Enter accepts, Tab/Shift-Tab jump between snippet placeholders.
  keymap = { preset = "enter" },
  completion = {
    documentation = { auto_show = true, auto_show_delay_ms = 200 },
    -- Add parentheses after accepting a function and place the cursor inside.
    accept = { auto_brackets = { enabled = true } },
    menu = { border = "rounded" },
  },
  signature = { enabled = true, window = { border = "rounded" } },
  sources = { default = { "lsp", "path", "snippets", "buffer" } },
  -- The Lua matcher avoids downloading a prebuilt binary outside Nix.
  fuzzy = { implementation = "lua" },
})
