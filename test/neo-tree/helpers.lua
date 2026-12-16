-- Shared fixture for the neo-tree source specs.
-- Builds a `remote` tree out of fake nodes (scheme `fake://`, which no provider handles),
-- so opening a file from the tree creates an empty buffer instead of reaching a host
local M = {}

M.A = 'fake://h///dir/a.txt'
M.B = 'fake://h///dir/b.txt'
M.DIR = 'fake://h///dir/'
M.HOST = 'fake://h///'
M.PROVIDER = 'fakeprov'
-- A remote file whose node was never loaded into the tree
M.UNLOADED = 'fake://h///other/c.txt'

--- Calls made to netman's api after setup, by function name
M.api_calls = {}
--- Prompts neo-tree raised (eg "File not in cwd. Change cwd to ...?")
M.prompts = {}

local function wait(ms) vim.wait(ms or 300) end
M.wait = wait

--- Sets up neo-tree with the remote source, closing the tree whenever a file is opened from it
--- @param follow boolean
---     Whether `remote.follow_current_file` is enabled
function M.setup(follow)
    require('neo-tree').setup({
        sources = { 'filesystem', 'netman.ui.neo-tree' },
        remote = { follow_current_file = { enabled = follow } },
        event_handlers = {
            {
                event = 'file_opened',
                handler = function() require('neo-tree.command').execute({ action = 'close' }) end,
            },
        },
    })
    -- Record (and pass through) every call into netman's api, so specs can assert
    -- that revealing never reaches out to a host
    local api = require('netman.api')
    for name, fn in pairs(api) do
        if type(fn) == 'function' then
            api[name] = function(...)
                table.insert(M.api_calls, name)
                return fn(...)
            end
        end
    end
    local inputs = require('neo-tree.ui.inputs')
    inputs.confirm = function(message, _, callback)
        table.insert(M.prompts, message)
        if callback then callback(false) end
    end
    M.source = require('netman.ui.neo-tree')
    M.manager = require('neo-tree.sources.manager')
    M.renderer = require('neo-tree.ui.renderer')
    M.utils = require('neo-tree.utils')
end

function M.state()
    return M.manager.get_state('remote')
end

--- Opens the tree and loads the fake provider > host > dir > {a.txt, b.txt} into it, all expanded
function M.build_tree()
    vim.cmd('Neotree remote')
    wait()
    local state = M.state()
    local source = M.source
    local root, T, node_map = source.constants.ROOT_IDS.NETMAN_PROVIDERS, source.constants.TYPES, source.internal.node_map
    local function create(id, name, type, parent_id)
        node_map[id] = {
            id = id, name = name, type = type, parent_id = parent_id, children = {},
            extra = { nui_node = { id = id, name = name, type = type, path = '', extra = { parent = parent_id, uri = id } } },
        }
        node_map[parent_id].children = node_map[parent_id].children or {}
        table.insert(node_map[parent_id].children, id)
    end
    create(M.PROVIDER, M.PROVIDER, T.NETMAN_PROVIDER, root)
    create(M.HOST, 'h', T.NETMAN_HOST, M.PROVIDER)
    create(M.DIR, 'dir', T.NETMAN_EXPLORE, M.HOST)
    create(M.A, 'a.txt', T.NETMAN_FILE, M.DIR)
    create(M.B, 'b.txt', T.NETMAN_FILE, M.DIR)
    node_map[root].extra.nui_node._is_expanded = true
    local function to_nui(id)
        local node = node_map[id]
        if #node.children > 0 then node.extra.nui_node.children = vim.tbl_map(to_nui, node.children) end
        return node.extra.nui_node
    end
    state.tree:get_node(root):expand()
    M.renderer.show_nodes({ to_nui(M.PROVIDER) }, state, root)
    wait(100)
    for _, id in ipairs({ M.PROVIDER, M.HOST, M.DIR }) do M.set_expanded(id, true) end
    M.renderer.redraw(state)
end

function M.set_expanded(id, expanded)
    local node = M.state().tree:get_node(id)
    if expanded then node:expand() else node:collapse() end
    M.source.internal.node_map[id].extra.nui_node._is_expanded = expanded
end

function M.tree_open()
    return M.renderer.window_exists(M.state())
end

--- The id of the node under the tree's cursor, or nil if the tree isn't showing
function M.cursor()
    local state = M.state()
    if not state.tree or not M.tree_open() then return nil end
    local node = state.tree:get_node()
    return node and node:get_id()
end

--- Opens a file node from the tree, the way selecting it does
function M.open_from_tree(id)
    local state = M.state()
    vim.api.nvim_set_current_win(state.winid)
    M.renderer.focus_node(state, id)
    M.renderer.redraw(state)
    M.utils.open_file(state, id)
    wait()
end

--- Switches the current (editor) window to the buffer named `name`, creating it if needed
function M.edit(name)
    if M.tree_open() and vim.api.nvim_get_current_win() == M.state().winid then
        vim.cmd('wincmd p')
    end
    vim.api.nvim_set_current_buf(vim.fn.bufadd(name))
    wait()
end

function M.close_tree()
    vim.cmd('Neotree close')
    wait(100)
end

return M
