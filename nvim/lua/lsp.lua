-- vtsls runs TypeScript for .vue files too, through Vue's plugin
vim.lsp.config("vtsls", {
    filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
    settings = {
        vtsls = {
            tsserver = {
                globalPlugins = { {
                    name = "@vue/typescript-plugin",
                    location = vim.fn.stdpath("data")
                        .. "/mason/packages/vue-language-server/node_modules/@vue/language-server",
                    languages = { "vue" },
                    configNamespace = "typescript",
                } },
            },
        },
    },
})

vim.lsp.config("lua_ls", {
    settings = {
        Lua = {
            runtime = { version = "LuaJIT" },
            workspace = {
                checkThirdParty = false,
                -- vim.* for this config, hl.* for Hyprland's
                library = { vim.env.VIMRUNTIME, "/usr/share/hypr/stubs" },
            },
        },
    },
})

vim.lsp.enable({
    "gopls", "vtsls", "vue_ls", "rust_analyzer", "lua_ls", "bashls", "yamlls", "jsonls", "cssls",
    "clangd", "glsl_analyzer", "neocmake",
})

vim.diagnostic.config({
    virtual_text = { prefix = "●", spacing = 2 },
    severity_sort = true,
})

-- Neovim already maps K (docs), grn (rename), gra (code action), grr (references),
-- gri (implementation) and ]d / [d (next / previous problem).
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(ev)
        local function map(keys, fn, desc) vim.keymap.set("n", keys, fn, { buffer = ev.buf, desc = desc }) end
        map("gd", function() require("fzf-lua").lsp_definitions({ jump1 = true }) end, "Go to definition")
        map("<leader>r", vim.lsp.buf.rename, "Rename")
        map("<leader>a", vim.lsp.buf.code_action, "Code action")
        map("<leader>d", vim.diagnostic.open_float, "Show problem")
        map("<leader>s", function() require("fzf-lua").lsp_document_symbols() end, "Symbols in file")
        if vim.lsp.get_client_by_id(ev.data.client_id).name == "clangd" then
            map("<leader>c", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch .cpp / .h")
        end
    end,
})
