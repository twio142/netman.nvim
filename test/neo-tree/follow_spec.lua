-- remote.follow_current_file enabled
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h') .. '/helpers.lua')

describe('neo-tree remote source with follow_current_file', function()
    local readme

    h.setup(true)
    readme = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h:h') .. '/README.md'
    vim.cmd('edit ' .. vim.fn.fnameescape(readme))
    h.build_tree()
    -- Load A and B into buffers the way opening them from the tree does
    h.open_from_tree(h.A)
    vim.cmd('Neotree remote')
    h.wait()
    h.open_from_tree(h.B)
    vim.cmd('Neotree remote show')
    h.wait()

    before_each(function()
        h.prompts, h.api_calls = {}, {}
    end)

    it('follows the remote file in the active buffer, keeping focus in the editor', function()
        h.edit(h.A)
        local win = vim.api.nvim_get_current_win()
        assert.are.equal(h.A, h.cursor())
        assert.are.equal(win, vim.api.nvim_get_current_win())

        h.edit(h.B)
        assert.are.equal(h.B, h.cursor())
        assert.are.equal(win, vim.api.nvim_get_current_win())
        assert.are.same({}, h.prompts)
        assert.are.same({}, h.api_calls)
    end)

    it('expands collapsed ancestors to follow', function()
        h.set_expanded(h.DIR, false)
        h.set_expanded(h.HOST, false)
        h.renderer.redraw(h.state())

        h.edit(h.A)

        assert.are.equal(h.A, h.cursor())
        assert.is_true(h.state().tree:get_node(h.HOST):is_expanded())
        assert.is_true(h.state().tree:get_node(h.DIR):is_expanded())
    end)

    it('ignores remote files that are not in the tree, without reaching the host', function()
        h.edit(h.B)
        assert.are.equal(h.B, h.cursor())

        h.edit(h.UNLOADED)

        assert.are.equal(h.B, h.cursor())
        assert.is_nil(h.state().tree:get_node(h.UNLOADED))
        assert.are.same({}, h.prompts)
        assert.are.same({}, h.api_calls)
    end)

    it('ignores local files', function()
        h.edit(h.A)
        assert.are.equal(h.A, h.cursor())

        h.edit(readme)

        assert.are.equal(h.A, h.cursor())
        assert.are.same({}, h.prompts)
    end)

    it('reveals the active remote file when the tree opens', function()
        h.edit(h.B)
        h.close_tree()
        h.edit(h.A)

        vim.cmd('Neotree remote')
        h.wait()

        assert.are.equal(h.A, h.cursor())
    end)
end)
