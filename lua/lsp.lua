local cmp = require("cmp")
local luasnip = require("luasnip")

vim.diagnostic.config {
    severity_sort = true,
    virtual_text = { prefix = "●" },
    jump = {
        on_jump = function(_, bufnr)
            vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor", focus = false }
        end,
    },
}

cmp.setup {
    snippet = {
        expand = function(args)
            luasnip.lsp_expand(args.body)
        end,
    },
    mapping = cmp.mapping.preset.insert {
        ["<C-Up>"] = cmp.mapping.scroll_docs(-4),
        ["<C-Down>"] = cmp.mapping.scroll_docs(4),
        ["<C-Space>"] = cmp.mapping.complete(),
        ["<C-e>"] = cmp.mapping.abort(),
        ["<CR>"] = cmp.mapping.confirm { select = true },
        ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
                cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
                luasnip.expand_or_jump()
            else
                fallback()
            end
        end, { "i", "s" }),
        ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
                cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
                luasnip.jump(-1)
            else
                fallback()
            end
        end, { "i", "s" }),
    },
    sources = cmp.config.sources({
        { name = "nvim_lsp" },
        { name = "luasnip" },
    }, {
        { name = "buffer" },
    }),
}

require("lazydev").setup {
    library = { "nvim-dap-ui" },
}

vim.lsp.inlay_hint.enable(true)

require("mason").setup {
    ui = {
        icons = {
            package_installed = "",
            package_pending = "",
            package_uninstalled = "",
        },
    },
}

local mason_lspconfig = require("mason-lspconfig")
mason_lspconfig.setup {
    ensure_installed = {
        "clangd",
        "lua_ls",
        "ruff",
        "pyright",
        "rust_analyzer",
        "jsonls",
    },
}

vim.lsp.config("*", {
    capabilities = require("cmp_nvim_lsp").default_capabilities(),
    before_init = function(_, config)
        require("codesettings").with_local_settings(config.name, config)
    end,
})
vim.lsp.config.ruff = {
    init_options = {
        settings = {
            configurationPreference = "filesystemFirst",
        },
    },
}
vim.lsp.config.rust_analyzer = {
    settings = {
        ["rust-analyzer"] = {
            check = {
                extraArgs = { "--target-dir", "target/rust-analyzer" },
                features = "all",
            },
            rustc = {
                source = "discover",
            },
        },
    },
}
vim.lsp.config.clangd = {
    cmd = {
        "clangd",
        "--background-index",
        "-j=5",
        "--clang-tidy",
        "--rename-file-limit=0",
    },
    filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
}
vim.lsp.config.pyright = {
    settings = {
        pyright = {
            -- Using Ruff's import organizer
            disableOrganizeImports = true,
        },
        python = {
            -- Ignore all files for analysis to exclusively use Ruff for linting
            analysis = {
                ignore = { "*" },
            },
        },
    },
}
vim.lsp.config.lua_ls = {
    settings = {
        Lua = {
            runtime = {
                version = "Lua 5.4",
            },
        },
    },
}
