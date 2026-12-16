-- Minimal init for the neo-tree source specs. Puts netman and its test dependencies
-- (plenary, nui, neo-tree) on the runtimepath.
-- Dependencies are looked up in $NETMAN_TEST_DEPS, defaulting to lazy.nvim's plugin dir
local repo = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h:h')
local deps = vim.env.NETMAN_TEST_DEPS or (vim.fn.stdpath('data') .. '/lazy')

vim.opt.rtp:prepend(repo)
for _, dep in ipairs({ 'plenary.nvim', 'nui.nvim', 'nvim-web-devicons', 'neo-tree.nvim' }) do
    local path = deps .. '/' .. dep
    if vim.fn.isdirectory(path) == 1 then
        vim.opt.rtp:append(path)
    elseif dep ~= 'nvim-web-devicons' then
        error(string.format('Missing test dependency %s (looked in %s, set $NETMAN_TEST_DEPS)', dep, deps))
    end
end
vim.opt.swapfile = false
vim.cmd('runtime plugin/plenary.vim')
vim.cmd('runtime! plugin/neo-tree.lua')
