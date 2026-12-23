local M = {}

M.plugins = {
    {
        src = 'https://github.com/nvim-treesitter/nvim-treesitter',
        checkout = 'main',
    },
}

function M.setup()
    vim.cmd.packadd 'nvim-treesitter'

    -- Parsers nvim needs plus the languages Walter reads (markdown, go, python).
    -- Nothing is installed at launch (no network): run :TSInstallParsers once on a new machine.
    local parsers = {
        'bash',
        'go',
        'gomod',
        'gosum',
        'gowork',
        'json',
        'lua',
        'markdown',
        'markdown_inline',
        'python',
        'query',
        'toml',
        'vim',
        'vimdoc',
        'yaml',
    }

    vim.api.nvim_create_user_command('TSInstallParsers', function()
        require('nvim-treesitter').install(parsers)
    end, { desc = 'Install the configured treesitter parsers' })

    vim.api.nvim_create_autocmd('FileType', {
        pattern = '*',
        callback = function()
            pcall(vim.treesitter.start)
        end,
    })

    vim.keymap.set('n', '<C-space>', function()
        vim.cmd 'normal! v'
        require('nvim-treesitter.incremental_selection').node_incremental()
    end, { desc = 'Init treesitter selection' })

    vim.keymap.set('v', '<C-space>', function()
        require('nvim-treesitter.incremental_selection').node_incremental()
    end, { desc = 'Increment treesitter selection' })

    vim.keymap.set('v', '<bs>', function()
        require('nvim-treesitter.incremental_selection').node_decremental()
    end, { desc = 'Decrement treesitter selection' })
end

return M
