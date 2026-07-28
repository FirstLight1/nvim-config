-- Get lspconfig and cmp_nvim_lsp first
local lspconfig = require('lspconfig')
local lsp_capabilities = require('cmp_nvim_lsp').default_capabilities()

local basedpyright_type_checking_mode = "standard"

vim.lsp.config("basedpyright", {
    settings = {
        basedpyright = {
            analysis = {
                typeCheckingMode = basedpyright_type_checking_mode,
            },
        },
    },
})

vim.api.nvim_create_user_command("BasedPyrightToggleTypeChecking", function()
    basedpyright_type_checking_mode = basedpyright_type_checking_mode == "standard" and "off" or "standard"

    for _, client in ipairs(vim.lsp.get_clients({ name = "basedpyright" })) do
        client.settings = vim.tbl_deep_extend("force", client.settings or {}, {
            basedpyright = {
                analysis = {
                    typeCheckingMode = basedpyright_type_checking_mode,
                },
            },
        })
        client:notify("workspace/didChangeConfiguration", { settings = client.settings })
    end

    vim.notify("basedpyright type checking: " .. basedpyright_type_checking_mode)
end, { desc = "Toggle basedpyright type checking between standard and off" })

vim.keymap.set("n", "<leader>dui", "<cmd>BasedPyrightToggleTypeChecking<cr>", {
    desc = "Toggle basedpyright type checking",
})

-- LSP keybindings on attach
local on_attach = function(client, bufnr)
    local opts = { buffer = bufnr, remap = false }
    
    -- gd: LSP definition with built-in gd fallback + multi-location picker.
    -- Fixes two LSP quirks: silent no-op on zero results (falls back to Vim's
    -- same-file keyword search), and force-jumping to the first of several
    -- locations (opens a Telescope picker over all candidates instead).
    vim.keymap.set("n", "gd", function()
        local clients = vim.lsp.get_clients({ bufnr = bufnr })
        local has_def = false
        for _, c in ipairs(clients) do
            if c.server_capabilities.definitionProvider then
                has_def = true
                break
            end
        end
        -- No definition-capable LSP on this buffer: keep Vim's native gd.
        if not has_def then
            vim.cmd.normal({ "gd", bang = true })
            return
        end

        local params = vim.lsp.util.make_position_params(0, "utf-8")
        local word = vim.fn.expand("<cword>")

        -- Manual request so we can branch on the result count ourselves.
        vim.lsp.buf_request_all(bufnr, "textDocument/definition", params, function(responses)
            local locations = {}
            for client_id, resp in pairs(responses) do
                local result = resp.result
                if result then
                    local client = vim.lsp.get_client_by_id(client_id)
                    local enc = client and client.offset_encoding or "utf-16"
                    local function add(loc)
                        if loc.uri or loc.targetUri then
                            locations[#locations + 1] = { loc = loc, enc = enc }
                        end
                    end
                    if result.uri or result.targetUri then
                        add(result)
                    elseif type(result) == "table" then
                        for _, loc in ipairs(result) do add(loc) end
                    end
                end
            end

            if #locations == 0 then
                -- LSP had nothing. Try Vim's built-in same-file keyword jump;
                -- notify only if that also found nothing.
                local before = vim.api.nvim_win_get_cursor(0)
                vim.cmd.normal({ "gd", bang = true })
                vim.schedule(function()
                    local after = vim.api.nvim_win_get_cursor(0)
                    if before[1] == after[1] and before[2] == after[2] then
                        vim.notify("No definition found for " .. word, vim.log.levels.WARN)
                    end
                end)
                return
            end

            if #locations == 1 then
                local entry = locations[1]
                local loc = entry.loc
                if loc.targetUri then
                    -- LocationLink: jump to the selection range.
                    loc = { uri = loc.targetUri, range = loc.targetSelectionRange or loc.targetRange }
                end
                vim.lsp.util.jump_to_location(loc, entry.enc, false)
                return
            end

            -- Multiple definitions: Telescope picker over the already-fetched
            -- locations (no redundant re-request at a possibly-moved cursor).
            local items = {}
            for _, entry in ipairs(locations) do
                local l = entry.loc
                local uri = l.uri or l.targetUri
                local range = l.range or l.targetSelectionRange or l.targetRange
                if uri and range then
                    items[#items + 1] = {
                        filename = vim.uri_to_fname(uri),
                        lnum = range.start.line + 1,
                        col = range.start.character + 1,
                        text = "definition",
                    }
                end
            end
            vim.fn.setqflist({}, " ", { title = "Definitions", items = items })
            require("telescope.builtin").quickfix({ prompt_title = "Definitions" })
        end)
    end, opts)

    -- gD: go to declaration (distinct from definition in TS/Go/etc.).
    vim.keymap.set("n", "gD", function() vim.lsp.buf.declaration() end, opts)
    -- gr: list references via Telescope.
    vim.keymap.set("n", "gr", function() require("telescope.builtin").lsp_references() end, opts)

    vim.keymap.set("n", "K", function() vim.lsp.buf.hover() end, opts)
    vim.keymap.set("n", "<leader>vws", function() vim.lsp.buf.workspace_symbol() end, opts)
    vim.keymap.set("n", "<leader>vd", function() vim.diagnostic.open_float() end, opts)
    vim.keymap.set("n", "[d", function() vim.diagnostic.goto_next() end, opts)
    vim.keymap.set("n", "]d", function() vim.diagnostic.goto_prev() end, opts)
    vim.keymap.set("n", "<leader>vca", function() vim.lsp.buf.code_action() end, opts)
    vim.keymap.set("n", "<leader>vrr", function() vim.lsp.buf.references() end, opts)
    vim.keymap.set("n", "<leader>vrn", function() vim.lsp.buf.rename() end, opts)
    vim.keymap.set("i", "<c-h>", function() vim.lsp.buf.signature_help() end, opts)
end

-- Setup Mason first
require("mason").setup()

-- Setup mason-lspconfig with handlers
require("mason-lspconfig").setup({
    ensure_installed = {},
    handlers = {
        function(server_name)
            lspconfig[server_name].setup({
                on_attach = on_attach,
                capabilities = lsp_capabilities,
            })
        end,
    },
})
local cmp = require('cmp')
local cmp_select = { behavior = cmp.SelectBehavior.Select }

cmp.setup({
    sources = {
        { name = 'supermaven' },
        { name = 'nvim_lsp' },
        { name = 'luasnip' },
        { name = 'buffer' },
        { name = 'path' },
    },
    mapping = cmp.mapping.preset.insert({
        ['<C-p>'] = cmp.mapping.select_prev_item(cmp_select),
        ['<C-n>'] = cmp.mapping.select_next_item(cmp_select),
        ['<C-y>'] = cmp.mapping.confirm({ select = true }),
        ['<C-Space>'] = cmp.mapping.complete(),
    }),
    snippet = {
        expand = function(args)
            require('luasnip').lsp_expand(args.body)
        end,
    },
})

