-- `:Neotree remote [reveal]` with follow_current_file disabled
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h') .. '/helpers.lua')

describe('neo-tree remote source', function()
    local readme

    h.setup(false)
    readme = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h:h') .. '/README.md'

    after_each(function()
        h.close_tree()
    end)

    it('opens from a local buffer', function()
        vim.cmd('edit ' .. vim.fn.fnameescape(readme))
        for _, cmd in ipairs({ 'Neotree remote', 'Neotree remote reveal', 'Neotree remote show reveal' }) do
            h.close_tree()
            assert.has_no.errors(function() vim.cmd(cmd) end, cmd)
            h.wait()
            assert.is_true(h.tree_open(), cmd)
        end
        h.build_tree()
    end)

    it('reveal focuses the remote file in the active buffer', function()
        -- Open A then B from the tree (each closes it), then go back to A
        vim.cmd('Neotree remote')
        h.wait()
        h.open_from_tree(h.A)
        assert.is_false(h.tree_open())
        vim.cmd('Neotree remote')
        h.wait()
        h.open_from_tree(h.B)
        h.edit(h.A)
        h.prompts, h.api_calls = {}, {}

        vim.cmd('Neotree remote reveal')
        h.wait()

        assert.are.equal(h.A, h.cursor())
        assert.are.same({}, h.prompts)
        assert.are.same({}, h.api_calls)
    end)

    it('reveal expands collapsed ancestors', function()
        h.set_expanded(h.DIR, false)
        h.set_expanded(h.HOST, false)
        h.close_tree()
        h.edit(h.B)

        vim.cmd('Neotree remote reveal')
        h.wait()

        assert.are.equal(h.B, h.cursor())
        assert.is_true(h.state().tree:get_node(h.HOST):is_expanded())
        assert.is_true(h.state().tree:get_node(h.DIR):is_expanded())
    end)

    it('reveal keeps focus in the editor with show', function()
        h.edit(h.A)
        local win = vim.api.nvim_get_current_win()

        vim.cmd('Neotree remote show reveal')
        h.wait()

        assert.are.equal(h.A, h.cursor())
        assert.are.equal(win, vim.api.nvim_get_current_win())
    end)

    it('does not reveal a remote file that is not in the tree, and does not reach the host', function()
        vim.cmd('Neotree remote reveal')
        h.wait()
        local before = h.cursor()
        h.close_tree()
        h.edit(h.UNLOADED)
        h.prompts, h.api_calls = {}, {}

        vim.cmd('Neotree remote reveal')
        h.wait()

        assert.is_true(h.tree_open())
        assert.are.equal(before, h.cursor())
        assert.is_nil(h.state().tree:get_node(h.UNLOADED))
        assert.are.same({}, h.prompts)
        assert.are.same({}, h.api_calls)
    end)

    it('does not follow buffer changes when follow_current_file is disabled', function()
        h.edit(h.A)
        vim.cmd('Neotree remote show reveal')
        h.wait()
        assert.are.equal(h.A, h.cursor())

        h.edit(h.B)

        assert.are.equal(h.A, h.cursor())
    end)
end)
