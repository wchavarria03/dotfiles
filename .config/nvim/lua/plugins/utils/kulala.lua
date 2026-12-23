local M = {}

M.plugins = {
    'https://github.com/mistweaverco/kulala.nvim',
}

function M.setup()
    require('kulala').setup {
        ui = {
            display_mode = 'split',
        },
        global_keymaps = true, -- the prefix defaults (<leader>ks send, kr replay, kc copy, ke env, kn/kp jump, kf find, kj cookies)
        global_keymaps_prefix = '<leader>k',
    }

    vim.filetype.add {
        extension = {
            ['http'] = 'http',
        },
    }
end

return M
