local map = vim.keymap.set

-- Enter accepts, Tab and Shift+Tab move through the list
require("blink.cmp").setup({
    keymap = {
        preset = "enter",
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
    },
    completion = {
        list = { selection = { preselect = false } },
        documentation = { auto_show = true, auto_show_delay_ms = 300 },
    },
    signature = { enabled = true },
})

local fzf = require("fzf-lua")
fzf.setup({ winopts = { height = 0.8, width = 0.85, backdrop = 100 }, fzf_colors = true })
fzf.register_ui_select()
map("n", "<leader><space>", fzf.files, { desc = "Find file" })
map("n", "<leader>/", fzf.live_grep, { desc = "Search in project" })
map("n", "<leader>b", fzf.buffers, { desc = "Open buffers" })
map("n", "<leader>o", fzf.oldfiles, { desc = "Recent files" })
map("n", "<leader>x", fzf.diagnostics_workspace, { desc = "All problems" })
map("n", "<leader>h", fzf.helptags, { desc = "Search help" })

-- Edit a folder like text: rename, add or delete lines, then :w
require("oil").setup({ view_options = { show_hidden = true } })
map("n", "-", "<cmd>Oil<cr>", { desc = "Open parent folder" })

local gitsigns = require("gitsigns")
gitsigns.setup({
    on_attach = function(buf)
        map("n", "]c", function() gitsigns.nav_hunk("next") end, { buffer = buf, desc = "Next change" })
        map("n", "[c", function() gitsigns.nav_hunk("prev") end, { buffer = buf, desc = "Previous change" })
        map("n", "<leader>gp", gitsigns.preview_hunk, { buffer = buf, desc = "Preview change" })
        map("n", "<leader>gr", gitsigns.reset_hunk, { buffer = buf, desc = "Undo change" })
        map("n", "<leader>gs", gitsigns.stage_hunk, { buffer = buf, desc = "Stage change" })
        map("n", "<leader>gb", gitsigns.blame_line, { buffer = buf, desc = "Blame line" })
    end,
})

-- Format on save: Go and Rust always, the rest only where the project configures it.
-- C++ only with <leader>f, on the selection or the whole file.
local conform = require("conform")
local web = { "prettier" }
conform.setup({
    formatters = {
        prettier = { require_cwd = true },
        stylua = { require_cwd = true },
        ["clang-format"] = { cwd = require("conform.util").root_file({ ".clang-format" }), require_cwd = true },
    },
    formatters_by_ft = {
        go = { lsp_format = "prefer" },
        rust = { lsp_format = "prefer" },
        lua = { "stylua" },
        c = { "clang-format" },
        cpp = { "clang-format" },
        javascript = web, javascriptreact = web, typescript = web, typescriptreact = web,
        vue = web, css = web, scss = web, html = web, json = web, yaml = web, markdown = web,
    },
    default_format_opts = { lsp_format = "never" },
    format_on_save = function(buf)
        if not vim.tbl_contains({ "c", "cpp" }, vim.bo[buf].filetype) then return { timeout_ms = 2000 } end
    end,
    notify_no_formatters = false,
})
map({ "n", "v" }, "<leader>f", function() conform.format({ lsp_format = "fallback" }) end, { desc = "Format" })

local wk = require("which-key")
wk.setup({ preset = "helix", icons = { mappings = false } })
wk.add({ { "<leader>g", group = "Git" } })

-- Build the CMake project nvim was opened in and list the errors; ]q and [q go through them
local function build(on_success)
    vim.cmd("silent! wall")
    vim.notify("Building...")
    vim.system({ "cmake", "--build", "build" }, { text = true }, vim.schedule_wrap(function(result)
        local lines = vim.split(result.stdout .. result.stderr, "\n", { trimempty = true })
        vim.fn.setqflist({}, " ", { title = "Build", lines = lines, efm = vim.go.errorformat })
        if result.code ~= 0 then
            vim.cmd("botright copen")
            vim.notify("Build failed", vim.log.levels.ERROR)
            return
        end
        vim.cmd.cclose()
        vim.notify("Build finished")
        if on_success then on_success() end
    end))
end

-- The project's ./run script in a split below, replacing the previous run
local run_buf
local function run()
    if vim.fn.executable("./run") == 0 then
        vim.notify("No ./run script in " .. vim.fn.getcwd(), vim.log.levels.WARN)
        return
    end
    if run_buf and vim.api.nvim_buf_is_valid(run_buf) then vim.api.nvim_buf_delete(run_buf, { force = true }) end
    local code_win = vim.api.nvim_get_current_win()
    vim.cmd("botright 8new")
    run_buf = vim.api.nvim_get_current_buf()
    vim.fn.jobstart({ "./run" }, { term = true })
    vim.cmd("normal! G")
    vim.api.nvim_set_current_win(code_win)
end

map("n", "<leader>m", function() build() end, { desc = "Build" })
map("n", "<leader><cr>", function() build(run) end, { desc = "Build and run" })
