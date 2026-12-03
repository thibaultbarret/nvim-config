return {
    dir = "~/Documents/Programmation/Plugins_neovim/Path_completion",
    -- Doit être le nom du dossier (casse comprise) : sur un require("path_completion")
    -- (ex. <C-f> en insertion, noice.lua), lazy retrouve le plugin par ce nom ; sinon le
    -- module est chargé sans lazy et `config` (fd_opts, sources) n'est jamais appliqué.
    name = "Path_completion",
    dependencies = {
        "ibhagwan/fzf-lua",
        "nvim-tree/nvim-web-devicons", -- ou "echasnovski/mini.icons"
    },
    keys = {
        {
            "<leader>ppf",
            function()
                require("path_completion").project({
                    kind = "file",
                })
            end,
            mode = { "n" },
            desc = "Chemin projet",
        },
        {
            "<leader>ppd",
            function()
                require("path_completion").project({ kind = "dir" })
            end,
            mode = { "n" },
            desc = "Chemin projet",
        },
        ---
        {
            "<leader>pbf",
            function()
                require("path_completion").buffer()
            end,
            mode = { "n" },
            desc = "Chemin fichier",
        },
        {
            "<leader>pfd",
            function()
                require("path_completion").system()
            end,
            mode = { "n" },
            desc = "Chemin système",
        },
    },
    config = function()
        -- Dossiers/fichiers jamais proposés (<C-f> en insertion, <leader>pp*…).
        -- --hidden montre les fichiers cachés, d'où l'exclusion explicite des dossiers techniques ;
        -- fd respecte déjà .gitignore dans un dépôt, cette liste couvre aussi les dossiers hors dépôt.
        local EXCLUDED = {
            ".git",
            ".env",
            ".venv",
            "venv",
            ".snakemake",
            "__pycache__",
            ".mypy_cache",
            ".pytest_cache",
            ".ruff_cache",
            "node_modules",
            ".DS_Store",
        }
        local excludes = vim.tbl_map(function(name)
            return "--exclude " .. name
        end, EXCLUDED)
        require("path_completion").setup({
            -- icons = true par défaut ; mets false si tu ne veux pas de devicons
            fd_opts = "--color=never --hidden " .. table.concat(excludes, " "),
            -- Recherche dans tout le projet (racine git, sinon cwd), mais chemin inséré
            -- relatif au dossier du fichier courant, pas au dossier de lancement de Neovim
            sources = { project = { format = "relative_file" } },
        })
    end,
    -- chargement paresseux sur les commandes (optionnel) :
    cmd = { "PathCompleteProject", "PathCompleteBuffer", "PathCompleteSystem" },
}
