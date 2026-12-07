-- Ctrl-w h/j/k/l : split nvim voisin, ou panneau tmux voisin au bord de l'écran
return {
    "christoomey/vim-tmux-navigator",
    init = function()
        vim.g.tmux_navigator_no_mappings = 1 -- garde Ctrl-h/j/k/l pour vim-move
    end,
    cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight" },
    keys = {
        { "<C-w>h", "<cmd>TmuxNavigateLeft<cr>", desc = "Fenêtre ou panneau tmux à gauche" },
        { "<C-w>j", "<cmd>TmuxNavigateDown<cr>", desc = "Fenêtre ou panneau tmux en bas" },
        { "<C-w>k", "<cmd>TmuxNavigateUp<cr>", desc = "Fenêtre ou panneau tmux en haut" },
        { "<C-w>l", "<cmd>TmuxNavigateRight<cr>", desc = "Fenêtre ou panneau tmux à droite" },
    },
}
