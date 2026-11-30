-- ocamllsp comes from the project's dev shell (direnv), so it matches the project's compiler.
-- nvim-lspconfig's ocamllsp config brings its own on_attach (:LspOcamllspSwitchImplIntf), which replaces the
-- global one from vim.lsp.config('*'); both run here.
local lspconfig_on_attach = vim.lsp.config.ocamllsp.on_attach

vim.lsp.config('ocamllsp', {
    on_attach = function(client, bufnr)
        if lspconfig_on_attach then lspconfig_on_attach(client, bufnr) end
        on_attach(client, bufnr)
        -- Format on save only where ocamlformat is configured: without a .ocamlformat ocamllsp refuses to format.
        if vim.fs.root(bufnr, '.ocamlformat') then
            require("lsp-format").on_attach(client, bufnr)
        end
        -- Jump between foo.ml and foo.mli.
        vim.keymap.set('n', '<leader>o', '<cmd>LspOcamllspSwitchImplIntf<CR>',
            { buffer = bufnr, silent = true, desc = 'OCaml: switch .ml/.mli' })
    end,
})

vim.lsp.enable('ocamllsp', true)
