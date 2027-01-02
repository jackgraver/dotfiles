local close_hint = function() end

local function show_hint(text)
    close_hint()
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { " " .. text .. " " })
    local win = vim.api.nvim_open_win(buf, false, {
        relative = "cursor",
        row = 1,
        col = 2,
        width = math.min(vim.fn.strdisplaywidth(text) + 2, vim.o.columns - 4),
        height = 1,
        style = "minimal",
        focusable = false,
        noautocmd = true,
    })
    vim.wo[win].winhighlight = "NormalFloat:WarningMsg,FloatBorder:WarningMsg"
    close_hint = function()
        if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
    end
    vim.defer_fn(close_hint, 3000)
end

require("hardtime").setup({
    disable_mouse = false,
    -- Arrow keys are blocked; repeating h/j/k/l only shows a hint
    restriction_mode = "hint",
    callback = function(text)
        if text:find("key is disabled") then text = "Arrow keys are off. Space ? shows what to use instead" end
        vim.schedule(function() show_hint(text) end)
    end,
    -- hardtime skips oil (the folder view) by default
    disabled_filetypes = { oil = false },
})

local function cheatsheet()
    local lines = vim.fn.readfile(vim.fn.stdpath("config") .. "/cheatsheet.txt")
    local width = 0
    for _, line in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(line)) end
    width = math.min(width + 2, vim.o.columns - 2)
    local height = math.min(#lines, vim.o.lines - 4)

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].modifiable = false
    for i, line in ipairs(lines) do
        if line:find("^%S") then
            vim.api.nvim_buf_set_extmark(buf, vim.api.nvim_create_namespace("cheatsheet"), i - 1, 0,
                { end_col = #line, hl_group = "Title" })
        end
    end

    vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = math.floor((vim.o.lines - height) / 2) - 1,
        col = math.floor((vim.o.columns - width) / 2),
        style = "minimal",
        title = " Cheatsheet ",
        title_pos = "center",
    })
    for _, key in ipairs({ "q", "<Esc>", "<leader>?" }) do
        vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf, nowait = true })
    end
end
vim.keymap.set("n", "<leader>?", cheatsheet, { desc = "Cheatsheet" })
