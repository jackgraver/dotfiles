-- Installs what's missing on first start: language servers and formatters through Mason, syntax
-- parsers through treesitter. Both stay in ~/.local/share/nvim.
local packages = {
    "gopls",
    "vtsls",
    "vue-language-server",
    "rust-analyzer",
    "lua-language-server",
    "bash-language-server",
    "yaml-language-server",
    "json-lsp",
    "css-lsp",
    "clangd",
    "clang-format",
    "glsl_analyzer",
    "neocmakelsp",
    "stylua",
}
local parsers = {
    "bash", "c", "cmake", "cpp", "css", "diff", "glsl", "go", "gomod", "gosum", "html", "javascript", "jsdoc", "json",
    "lua", "markdown", "markdown_inline", "python", "qmljs", "rust", "scss", "sql", "toml",
    "tsx", "typescript", "vim", "vimdoc", "vue", "yaml",
}

require("mason").setup()
local registry = require("mason-registry")
registry.refresh(function()
    for _, name in ipairs(packages) do
        local ok, pkg = pcall(registry.get_package, name)
        if ok and not pkg:is_installed() and not pkg:is_installing() then pkg:install() end
    end
end)

require("nvim-treesitter").install(parsers)
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(ev)
        if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then vim.cmd("TSUpdate") end
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})
