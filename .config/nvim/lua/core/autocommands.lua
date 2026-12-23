local function augroup(name)
    return vim.api.nvim_create_augroup('wchavarria_nvim_' .. name, { clear = true })
end

local _boot_time = vim.uv.hrtime()
vim.api.nvim_create_autocmd('VimEnter', {
    desc = 'Capture startup time',
    group = augroup 'startup_time',
    once = true,
    callback = function()
        vim.g._startup_ms = math.floor((vim.uv.hrtime() - _boot_time) / 1e6)
    end,
})

-- Don't auto commenting new lines
vim.cmd [[au BufEnter * set fo-=c fo-=r fo-=o]]

vim.api.nvim_create_autocmd({ 'FocusGained', 'TermClose', 'TermLeave' }, {
    group = augroup 'checktime',
    callback = function()
        if vim.o.buftype ~= 'nofile' then
            vim.cmd 'checktime'
        end
    end,
})

-- Highlight on yank
vim.api.nvim_create_autocmd('TextYankPost', {
    desc = 'Highlight when yanking (copying) text',
    group = augroup 'highlight_yank',
    callback = function()
        vim.hl.on_yank()
    end,
})

-- resize splits if window got resized
vim.api.nvim_create_autocmd({ 'VimResized' }, {
    group = augroup 'resize_splits',
    callback = function()
        local current_tab = vim.fn.tabpagenr()
        vim.cmd 'tabdo wincmd ='
        vim.cmd('tabnext ' .. current_tab)
    end,
})

-- Text file settings: wrapping, spell, indentation, conceallevel
vim.api.nvim_create_autocmd('FileType', {
    group = augroup 'edit_text',
    pattern = { 'gitcommit', 'markdown', 'md', 'txt', 'text', 'plaintex', 'typst' },
    desc = 'Enable spell checking, text wrapping and indentation for text filetypes',
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.spell = true
        vim.opt_local.conceallevel = 2
        vim.opt_local.linebreak = true
        vim.opt_local.breakindent = true
        vim.opt_local.showbreak = '↪ '
        vim.opt_local.tabstop = 2
        vim.opt_local.softtabstop = 2
        vim.opt_local.shiftwidth = 2
        vim.opt_local.expandtab = true
    end,
})

-- Fix conceallevel for json files
vim.api.nvim_create_autocmd({ 'FileType' }, {
    group = augroup 'json_conceal',
    pattern = { 'json', 'jsonc', 'json5' },
    callback = function()
        vim.opt_local.conceallevel = 0
    end,
})

-- close filetypes with <q>
vim.api.nvim_create_autocmd('FileType', {
    group = augroup 'close_with_q',
    pattern = {
        'checkhealth',
        'dbout',
        'git',
        'gitsigns-blame',
        'grug-far',
        'help',
        'lspinfo',
        'man',
        'notify',
        'qf',
        'scratch',
        'spectre_panel',
        'startuptime',
    },
    callback = function(event)
        vim.bo[event.buf].buflisted = false
        vim.schedule(function()
            vim.keymap.set('n', 'q', function()
                vim.cmd 'close'
                pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
            end, {
                buffer = event.buf,
                silent = true,
                desc = 'Quit buffer',
            })
        end)
    end,
})

local pack_changed_hooks = {
    ['blink.cmp'] = function(data)
        if not data.active then
            pcall(vim.cmd.packadd, 'blink.lib')
            pcall(vim.cmd.packadd, 'blink.cmp')
        end
        vim.fn.jobstart({ 'cargo', 'build', '--release' }, {
            cwd = data.path,
            on_exit = function(_, code)
                if code ~= 0 then
                    vim.schedule(function()
                        vim.notify('blink.cmp: cargo build failed (exit ' .. code .. ')', vim.log.levels.WARN)
                    end)
                end
            end,
        })
    end,
    ['nvim-treesitter'] = function()
        vim.notify('Updating treesitter parsers...', vim.log.levels.INFO)
        vim.cmd 'TSUpdate'
    end,
}

vim.api.nvim_create_autocmd('PackChanged', {
    desc = 'Run plugin post-install steps',
    group = augroup 'pack_changed',
    callback = function(ev)
        local data = ev.data or {}
        if data.kind ~= 'install' and data.kind ~= 'update' then
            return
        end

        local spec = data.spec or {}
        local hook = pack_changed_hooks[spec.name]
        if hook == nil then
            return
        end

        local ok, err = pcall(hook, data)
        if not ok then
            vim.schedule(function()
                vim.notify(spec.name .. ' post-install step failed:\n' .. tostring(err), vim.log.levels.WARN)
            end)
        end
    end,
})
