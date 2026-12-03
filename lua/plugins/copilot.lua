return {
    {
        "github/copilot.vim",
        -- Chargé au premier buffer hors LaTeX : son serveur Node pèse ~900 Mo et démarrait
        -- au VimEnter, même pour `nvim Manuscrit.tex` (g:copilot_filetypes ne l'empêche pas).
        lazy = true,
        -- `init` s'exécute AVANT le chargement : copilot.vim ne crée alors pas son <Tab>
        init = function()
            vim.g.copilot_no_tab_map = true -- <Tab> est géré par nvim-cmp/LuaSnip
            vim.g.copilot_assume_mapped = true -- l'acceptation est mappée ailleurs (<M-l>, core/keymaps.lua)
            -- Serveur embarqué dans le plugin (mis à jour avec copilot.vim via lazy) au lieu
            -- de `npx @github/copilot-language-server`, qui retéléchargeait à chaque démarrage.
            vim.g.copilot_version = false
            -- Pas de suggestions en LaTeX, même si le serveur tourne déjà pour un autre buffer
            vim.g.copilot_filetypes = { tex = false, plaintex = false, bib = false }

            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("CopilotLazyLoad", { clear = true }),
                callback = function(args)
                    if vim.bo[args.buf].buftype ~= "" or vim.g.copilot_filetypes[args.match] == false then
                        return
                    end
                    require("lazy").load({ plugins = { "copilot.vim" } })
                    vim.fn["copilot#Init"]() -- le VimEnter du plugin est déjà passé
                    return true -- chargé une fois pour toutes : supprime l'autocmd
                end,
            })
        end,
    },
    {
        "CopilotC-Nvim/CopilotChat.nvim",
        dependencies = {
            { "nvim-lua/plenary.nvim", branch = "master" },
        },
        build = "make tiktoken",
        opts = {
            -- See Configuration section for options
        },
    },
}
