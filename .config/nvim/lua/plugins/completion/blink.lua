local M = {}

M.plugins = {
    {
        src = 'https://github.com/saghen/blink.cmp',
        version = vim.version.range '1.*',
    },
}

function M.setup()
    require('blink.cmp').setup {
        completion = {
            menu = {
                border = 'single',
                draw = {
                    columns = {
                        { 'kind_icon', 'label', gap = 1 },
                        { 'label_description', gap = 2, 'kind' },
                    },
                },
            },
            documentation = {
                auto_show = true,
                auto_show_delay_ms = 200,
            },
            ghost_text = {
                enabled = true,
            },
            list = {
                selection = {
                    preselect = false,
                },
            },
        },

        -- No LSP in this config: complete from paths and open buffers only
        sources = {
            default = { 'path', 'buffer' },
        },

        keymap = {
            preset = 'default',
        },
    }
end

return M
