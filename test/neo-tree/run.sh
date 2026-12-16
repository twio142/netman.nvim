#!/usr/bin/env sh
# Runs the neo-tree source specs in headless Neovim with plenary.
# Needs plenary.nvim, nui.nvim and neo-tree.nvim in $NETMAN_TEST_DEPS
# (default: lazy.nvim's plugin dir, `stdpath('data')/lazy`)
cd "$(dirname "$0")/../.." || exit 1
exec nvim --headless --noplugin -u test/neo-tree/minimal_init.lua \
    -c "lua require('plenary.test_harness').test_directory('test/neo-tree', { minimal_init = 'test/neo-tree/minimal_init.lua', sequential = true })"
