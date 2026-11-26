require("lsp-format").setup {}

cmp_caps = require("cmp_nvim_lsp").default_capabilities()
vim.lsp.config('*', {
    on_attach = on_attach,
    capabilities = cmp_caps,
})

vim.lsp.set_log_level("warn")

-- Brings the editor to the state of a fresh start after the files changed under it, e.g. after a branch switch.
-- Stops every LSP client first and drops the diagnostics it published: Neovim clears a stopped client's diagnostics
-- only in the buffers it was attached to, so its diagnostics for files that are not open would linger as stale errors.
-- Closes buffers whose file is gone, unsaved changes included; the current window falls back to netrw at the cwd.
-- Re-reads buffers changed on disk (plain :checktime skips buffers without a window), then starts the clients again
-- for every loaded file buffer, so the servers also re-read the files that are not open.
nmap("<leader>R", function()
    local old_clients = vim.lsp.get_clients()
    -- Clients that vim.lsp.enable does not manage (rustaceanvim's) are started again from their own config.
    local unmanaged = {}
    for _, client in ipairs(old_clients) do
        if not vim.lsp.is_enabled(client.name) then
            table.insert(unmanaged, { config = client.config, bufs = vim.tbl_keys(client.attached_buffers) })
        end
        client:stop()
    end
    local function all_exited()
        return vim.iter(old_clients):all(function(c) return vim.lsp.get_client_by_id(c.id) == nil end)
    end
    if not vim.wait(3000, all_exited, 20) then
        for _, client in ipairs(old_clients) do client:stop(true) end
        if not vim.wait(2000, all_exited, 20) then
            vim.notify("<leader>R: some LSP clients did not exit", vim.log.levels.WARN)
        end
    end

    for ns, meta in pairs(vim.diagnostic.get_namespaces()) do
        if vim.startswith(meta.name, "nvim.lsp.") then
            vim.diagnostic.reset(ns)
        end
    end

    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local name = vim.api.nvim_buf_get_name(buf)
        local loaded = vim.api.nvim_buf_is_loaded(buf)
        if vim.bo[buf].buftype == "" and name ~= "" and (loaded or vim.bo[buf].buflisted) then
            if vim.uv.fs_stat(name) == nil then
                if buf == vim.api.nvim_get_current_buf() then
                    vim.cmd("Explore " .. vim.fn.fnameescape(vim.fn.getcwd()))
                end
                vim.api.nvim_buf_delete(buf, { force = true })
            elseif loaded then
                vim.cmd("checktime " .. buf)
            end
        end
    end

    -- The autocmd vim.lsp.enable starts clients with when a file is opened.
    if pcall(vim.api.nvim_get_autocmds, { group = "nvim.lsp.enable" }) then
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf) then
                vim.api.nvim_exec_autocmds("FileType", { group = "nvim.lsp.enable", buffer = buf, modeline = false })
            end
        end
    end
    for _, client in ipairs(unmanaged) do
        for _, buf in ipairs(client.bufs) do
            if vim.api.nvim_buf_is_loaded(buf) then
                vim.lsp.start(client.config, { bufnr = buf })
            end
        end
    end
end)
