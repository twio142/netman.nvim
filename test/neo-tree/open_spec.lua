-- Opening file nodes from the tree
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h') .. '/helpers.lua')

describe('neo-tree remote source opening files', function()
    local opened, read, open_file

    h.setup(false)
    vim.cmd('Neotree remote')
    h.wait()
    h.build_tree()
    -- build_tree's nodes carry no handlers: give A the one real file nodes get
    h.source.internal.node_map[h.A].navigate = h.source.internal.navigate_map[h.source.constants.TYPES.NETMAN_FILE]

    before_each(function()
        opened = {}
        local api = require('netman.api')
        local utils = require('neo-tree.utils')
        local FILE = require('netman.tools.options').api.READ_TYPE.FILE
        read, open_file = api.read, utils.open_file
        -- Like the real read: the first read of a file calls back once it is downloaded.
        -- After that it is in netman's file cache, and read returns the result directly
        -- without calling back
        local cached = {}
        api.read = function(uri, _, callback)
            local result = { success = true, type = FILE, data = { local_path = '/dev/null', remote_path = uri } }
            if cached[uri] then return result end
            cached[uri] = true
            callback(result, true)
            return { async = true }
        end
        utils.open_file = function(_, uri, cmd)
            table.insert(opened, { uri, cmd })
        end
    end)

    after_each(function()
        require('netman.api').read = read
        require('neo-tree.utils').open_file = open_file
    end)

    it('opens a file that was already opened again, in any way', function()
        -- The tree is closed and reopened between opens, which rebuilds its nodes from
        -- netman's node map, the way it is when the tree closes on file_opened
        for _, cmd in ipairs({ 'edit', 'edit', 'split', 'vsplit', 'edit' }) do
            h.close_tree()
            vim.cmd('Neotree remote')
            h.wait()
            local state = h.state()
            h.source.internal.navigate_node(state, state.tree:get_node(h.A), cmd)
            h.wait(50)
        end
        assert.are.same({
            { h.A, 'edit' }, { h.A, 'edit' }, { h.A, 'split' }, { h.A, 'vsplit' }, { h.A, 'edit' },
        }, opened)
        assert.is_falsy(h.source.internal.node_map[h.A].extra.nui_node._is_expanded)
    end)
end)
