local M = {}
--
-- Table des accents commune
local accent_map = {
    ["à"] = "a",
    ["á"] = "a",
    ["â"] = "a",
    ["ã"] = "a",
    ["ä"] = "a",
    ["å"] = "a",
    ["è"] = "e",
    ["é"] = "e",
    ["ê"] = "e",
    ["ë"] = "e",
    ["ì"] = "i",
    ["í"] = "i",
    ["î"] = "i",
    ["ï"] = "i",
    ["ò"] = "o",
    ["ó"] = "o",
    ["ô"] = "o",
    ["õ"] = "o",
    ["ö"] = "o",
    ["ù"] = "u",
    ["ú"] = "u",
    ["û"] = "u",
    ["ü"] = "u",
    ["ý"] = "y",
    ["ÿ"] = "y",
    ["ñ"] = "n",
    ["ç"] = "c",
    -- Majuscules
    ["À"] = "A",
    ["Á"] = "A",
    ["Â"] = "A",
    ["Ã"] = "A",
    ["Ä"] = "A",
    ["Å"] = "A",
    ["È"] = "E",
    ["É"] = "E",
    ["Ê"] = "E",
    ["Ë"] = "E",
    ["Ì"] = "I",
    ["Í"] = "I",
    ["Î"] = "I",
    ["Ï"] = "I",
    ["Ò"] = "O",
    ["Ó"] = "O",
    ["Ô"] = "O",
    ["Õ"] = "O",
    ["Ö"] = "O",
    ["Ù"] = "U",
    ["Ú"] = "U",
    ["Û"] = "U",
    ["Ü"] = "U",
    ["Ý"] = "Y",
    ["Ÿ"] = "Y",
    ["Ñ"] = "N",
    ["Ç"] = "C",
}

-- Fonction privée pour la logique commune
local function process_text(text)
    -- Remplacer les caractères accentués
    for accented, plain in pairs(accent_map) do
        text = text:gsub(accented, plain)
    end

    -- Convertir en minuscules
    text = text:lower()

    -- Remplacer tout ce qui n'est pas alphanumérique par des tirets
    text = text:gsub("[^%w]", "-")

    -- Remplacer les tirets multiples par un seul
    text = text:gsub("-+", "-")

    -- Supprimer les tirets au début et à la fin
    text = text:gsub("^-+", ""):gsub("-+$", "")

    return text
end

function M.sanitize_label(args, snip)
    local text = args[1][1] or ""
    return process_text(text)
end

-- Transforme un texte libre en nom de fichier : accents retirés, casse conservée,
-- séparateurs remplacés par "_" ("Calcul sur un incrément" → "Calcul_sur_un_increment").
-- Format unique de tous les fichiers créés ou inclus par les snippets (sections,
-- équations, TikZ, schémas, tableaux) et de \tikzsetnextfilename, qui accepte les "_".
function M.filename_from_text(text)
    text = text or ""
    for accented, plain in pairs(accent_map) do
        text = text:gsub(accented, plain)
    end
    text = text:gsub("[^%w]", "_"):gsub("_+", "_"):gsub("^_+", ""):gsub("_+$", "")
    return text
end

function M.sanitize_filename(args, snip)
    return M.filename_from_text(args[1][1])
end

-- Préfixes des dossiers de premier niveau du manuscrit (chapitres, annexes)
local SECTION_DIR_PATTERNS = { "^CHAPITRE", "^ANNEXE" }
local TIKZ_DIR = "Tikz"

local function is_section_dir(name)
    for _, pattern in ipairs(SECTION_DIR_PATTERNS) do
        if name:match(pattern) then
            return true
        end
    end
    return false
end

-- Remonte depuis le fichier courant jusqu'au dossier de chapitre/annexe
-- (CHAPITRE-*, ANNEXE-*). Si aucun n'est trouvé, utilise le dossier du fichier courant.
-- Renvoie : chemin absolu du chapitre, nom du dossier
function M.find_chapter_dir()
    local file_dir = vim.fn.expand("%:p:h")
    for dir in vim.fs.parents(vim.fn.expand("%:p")) do
        local name = vim.fs.basename(dir)
        if is_section_dir(name) then
            return dir, name
        end
    end
    return file_dir, vim.fs.basename(file_dir)
end

-- Fichiers principaux possibles, par ordre de priorité
local MANUSCRIPT_ROOT_FILES = { "Manuscrit.tex", "main.tex" }

-- Racine du manuscrit : parent du dossier CHAPITRE-*/ANNEXE-*,
-- sinon dossier contenant Manuscrit.tex (ou main.tex), sinon dossier de travail.
function M.find_manuscript_root()
    for dir in vim.fs.parents(vim.fn.expand("%:p")) do
        if is_section_dir(vim.fs.basename(dir)) then
            return vim.fs.dirname(dir)
        end
    end
    return vim.fs.root(0, MANUSCRIPT_ROOT_FILES) or vim.fn.getcwd()
end

-- Chemin de `dir` relatif à la racine du manuscrit, avec "/" final ("" si racine)
local function dir_from_root(dir)
    local rel = vim.fs.relpath(M.find_manuscript_root(), dir)
    if rel == nil or rel == "." or rel == "" then
        return ""
    end
    return rel .. "/"
end

-- Dossier du fichier courant depuis la racine
-- (ex : "ANNEXE-Implementation_LDC_MFront/Exemple_retour_radial/")
function M.current_dir_from_root()
    return dir_from_root(vim.fn.expand("%:p:h"))
end

-- En-tête des fichiers inclus créés pour les figures TikZ et les équations :
-- désactive LTeX (correcteur) et tex-fmt (formateur) sur ces fichiers.
local INCLUDED_FILE_HEADER = { "% LTeX: enabled=false", "% tex-fmt: off", "%" }

-- Écrit un nouveau fichier (et ses dossiers). Ne remplace jamais un fichier existant.
local function write_new_file(path, content)
    if vim.uv.fs_stat(path) then
        vim.notify("Fichier déjà existant : " .. path, vim.log.levels.INFO)
        return
    end

    local dir = vim.fs.dirname(path)
    if vim.fn.mkdir(dir, "p") == 0 then
        vim.notify("Impossible de créer le dossier : " .. dir, vim.log.levels.ERROR)
        return
    end

    if vim.fn.writefile(content, path) ~= 0 then
        vim.notify("Impossible d'écrire : " .. path, vim.log.levels.ERROR)
        return
    end

    vim.notify("Fichier créé : " .. path, vim.log.levels.INFO)
end

-- Crée <dossier courant>/<Nom_du_fichier>.tex (vide)
function M.create_sibling_file(raw_name)
    local name = M.filename_from_text(raw_name)
    if name == "" then
        return
    end
    write_new_file(vim.fs.joinpath(vim.fn.expand("%:p:h"), name .. ".tex"), {})
end

-- Fichier d'entrée d'un chapitre ou d'une section (créé par inputsectionpm)
local SECTION_ENTRY_FILE = "Premiere_page.tex"

-- ─── Préfixe de label par chapitre (« prelab ») ───────────────────────────
--
-- Convention : la première page du chapitre (CHAPITRE-X/Premiere_page.tex)
-- peut contenir une ligne commentée
--     % prelab: chap:ONF-
-- Ce qui suit « prelab: » est inséré dans les labels, juste après le type :
--     \label{sub:chap:ONF-calcul-sur-un-increment}
-- Sans cette ligne, les labels restent inchangés (\label{sub:calcul-sur-un-increment}).
--
-- Utilisé par :
--   - title.lua    : section, subsection, subsubsection (pas chapter)
--   - command.lua  : inputsection, inputsectionpm (via create_section_file)
--   - maths.lua    : chapinputequ, chapinputequl
--   - table.lua    : chapinputtab
--   - tikz.lua     : chapfiguretikz[folder], chapsubfiguretikz[folder] (via tikz_float_snippet)
--   - schema.lua   : chapschema-tikz, chapschema-tikz-folder (via tikz_float_snippet)
-- Pas utilisé par les snippets sans chapitre (figure, figuretikz, schema-tikz,
-- table, tableinput, equ…) ni par les captions : ils gardent sanitize_label.
--
-- Le préfixe est relu à chaque expansion : modifier la ligne prelab suffit,
-- sans recharger la config.

-- Capture le premier mot non blanc après « % prelab: »
local PRELAB_PATTERN = "^%%%s*prelab:%s*(%S+)"

-- Lignes de <chapitre>/Premiere_page.tex : le buffer s'il est ouvert (modifs non
-- enregistrées comprises), sinon le fichier sur disque
local function chapter_entry_lines()
    local path = vim.fs.joinpath(M.find_chapter_dir(), SECTION_ENTRY_FILE)
    local buf = vim.fn.bufnr(path)
    if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
        return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    end
    if vim.uv.fs_stat(path) then
        return vim.fn.readfile(path)
    end
    return {}
end

-- Préfixe déclaré par « % prelab: <préfixe> » dans la première page du chapitre ("" sinon)
function M.label_prefix()
    for _, line in ipairs(chapter_entry_lines()) do
        local prefix = line:match(PRELAB_PATTERN)
        if prefix then
            return prefix
        end
    end
    return ""
end

-- Label préfixé (sections, équations) : <prelab><titre-normalise>
-- Le type (sec:, sub:, equ:…) est ajouté par l'appelant, devant.
-- Ex : "Calcul sur un incrément" → "chap:ONF-calcul-sur-un-increment"
function M.prelab_label_text(title)
    return M.label_prefix() .. process_text(title or "")
end

-- Variante pour function_node LuaSnip : f(helpers.prelab_label, { <n° du nœud titre> })
function M.prelab_label(args, snip)
    return M.prelab_label_text(args[1][1])
end

-- Niveau de titre selon la profondeur du dossier sous CHAPITRE-*/ANNEXE-*
-- (mêmes préfixes de label que snippets/tex/title.lua)
local SECTION_LEVELS = {
    { command = "section", label = "sec" },
    { command = "subsection", label = "sub" },
    { command = "subsubsection", label = "ssub" },
}

-- Profondeur de `dir` sous le dossier du chapitre
-- (0 = dossier du chapitre lui-même, 1 = section directe, 2 = sous-section…)
local function depth_below_chapter(dir)
    local rel = vim.fs.relpath(M.find_chapter_dir(), dir) or ""
    local depth = 0
    -- relpath renvoie "." pour le dossier du chapitre : ignoré, sinon compté comme un niveau.
    -- shortcut: un dossier dont le nom commence par "." n'est pas compté non plus.
    for _ in rel:gmatch("[^/.][^/]*") do
        depth = depth + 1
    end
    return depth
end

-- Choisit section/subsection/subsubsection pour un dossier de section
function M.section_level(section_dir)
    local depth = depth_below_chapter(section_dir)
    return SECTION_LEVELS[math.min(math.max(depth, 1), #SECTION_LEVELS)]
end

-- Crée <dossier courant>/<Nom_de_section>/Premiere_page.tex
-- contenant le titre au bon niveau et son label
function M.create_section_file(raw_title)
    local name = M.filename_from_text(raw_title)
    if name == "" then
        return
    end

    local section_dir = vim.fs.joinpath(vim.fn.expand("%:p:h"), name)
    local level = M.section_level(section_dir)
    write_new_file(vim.fs.joinpath(section_dir, SECTION_ENTRY_FILE), {
        "\\" .. level.command .. "{" .. raw_title .. "}",
        "\\label{" .. level.label .. ":" .. M.prelab_label_text(raw_title) .. "}",
        "",
    })
end

function M.chapter_name()
    local _, name = M.find_chapter_dir()
    return name
end

local FOLDER_FIGURE_FILE = "figure.tex"

-- Crée un tikzpicture vide (précédé de INCLUDED_FILE_HEADER) dans le dossier du chapitre :
--   in_folder = false : <chapitre>/Tikz/<Nom>.tex
--   in_folder = true  : <chapitre>/Tikz/<Nom>/figure.tex
-- Ne remplace jamais un fichier existant.
function M.create_tikz_file(raw_name, in_folder)
    local name = M.filename_from_text(raw_name)
    if name == "" then
        return
    end

    local tikz_dir = vim.fs.joinpath(M.find_chapter_dir(), TIKZ_DIR)
    local path = in_folder and vim.fs.joinpath(tikz_dir, name, FOLDER_FIGURE_FILE)
        or vim.fs.joinpath(tikz_dir, name .. ".tex")

    write_new_file(
        path,
        vim.list_extend(vim.deepcopy(INCLUDED_FILE_HEADER), { "\\begin{tikzpicture}", "    ", "\\end{tikzpicture}" })
    )
end

-- ─── Snippet \input relatif au dossier courant ─────────────────────────────

-- % <Titre>
-- \input{<prefix_fn()><Nom>.<suffix>}  + appel de create_fn(titre) en quittant le titre
local function input_snippet(trigger, placeholder, prefix_fn, suffix, create_fn)
    local ls = require("luasnip")
    local events = require("luasnip.util.events")
    local t, i, f = ls.text_node, ls.insert_node, ls.function_node
    return ls.snippet(trigger, {
        t("% "),
        i(1, placeholder),
        t({ "", "\\input{" }),
        f(prefix_fn),
        f(M.sanitize_filename, { 1 }),
        t(suffix .. "}"),
        t({ "", "" }),
        i(0),
    }, {
        callbacks = {
            [1] = {
                [events.leave] = function(node)
                    create_fn(node:get_text()[1])
                end,
            },
        },
    })
end

-- \input{<dossier courant>/<Nom_du_fichier>.tex} + création du fichier
function M.input_here_snippet(trigger)
    return input_snippet(trigger, "Titre du fichier", M.current_dir_from_root, ".tex", M.create_sibling_file)
end

-- \input{<dossier courant>/<Nom_de_section>/Premiere_page.tex}
-- + création du dossier et du fichier avec \section/\subsection/\subsubsection + label
function M.input_section_snippet(trigger)
    return input_snippet(
        trigger,
        "Titre de la section",
        M.current_dir_from_root,
        "/" .. SECTION_ENTRY_FILE,
        M.create_section_file
    )
end

-- ─── Titre de section écrit directement dans la page (snippet inputsection) ──

-- Niveau d'un titre écrit dans le fichier courant : un cran sous son dossier
--   CHAPITRE-X/*.tex          → section        (label sec:)
--   CHAPITRE-X/Sec/*.tex      → subsection     (label sub:)
--   CHAPITRE-X/Sec/Sub/*.tex  → subsubsection  (label ssub:), plafonné au-delà
-- Cohérent avec inputsectionpm : Sec/Premiere_page.tex porte le \section,
-- donc les titres écrits ensuite dans ce dossier sont des \subsection.
-- Hors d'un CHAPITRE-*/ANNEXE-* : toujours \section.
function M.current_section_level()
    local depth = depth_below_chapter(vim.fn.expand("%:p:h")) + 1
    return SECTION_LEVELS[math.min(depth, #SECTION_LEVELS)]
end

-- Snippet « inputsection » (command.lua). Insère dans la page courante,
-- sans créer de dossier ni de Premiere_page.tex (≠ inputsectionpm) :
--     \subsection{Calcul sur un incrément}
--     \label{sub:<prelab>calcul-sur-un-increment}
-- Le niveau est calculé à l'expansion (current_section_level), le label suit le titre tapé.
function M.section_here_snippet(trigger)
    local ls = require("luasnip")
    local t, i, f = ls.text_node, ls.insert_node, ls.function_node
    return ls.snippet(trigger, {
        t("\\"),
        f(function()
            return M.current_section_level().command
        end),
        t("{"),
        i(1, "Titre de la section"),
        t({ "}", "\\label{" }),
        f(function()
            return M.current_section_level().label
        end),
        t(":"),
        f(M.prelab_label, { 1 }),
        t({ "}", "" }),
        i(0),
    })
end

-- ─── Constructeurs de snippets TikZ liés au chapitre ───────────────────────

-- Options LuaSnip : crée le fichier TikZ en quittant le nœud de nom (1)
local function tikz_file_opts(in_folder)
    local events = require("luasnip.util.events")
    return {
        callbacks = {
            [1] = {
                [events.leave] = function(node)
                    M.create_tikz_file(node:get_text()[1], in_folder)
                end,
            },
        },
    }
end

-- Nœuds \tikzsetnextfilename + \input{<CHAPITRE>/Tikz/<Nom>...}
local function tikz_input_nodes(indent, in_folder)
    local ls = require("luasnip")
    local t, f = ls.text_node, ls.function_node
    local suffix = in_folder and ("/" .. FOLDER_FIGURE_FILE) or ".tex"
    return {
        t({ "", indent .. "\\tikzsetnextfilename{" }),
        f(M.sanitize_filename, { 1 }),
        t({ "}", indent .. "\\input{" }),
        f(M.chapter_name),
        t("/" .. TIKZ_DIR .. "/"),
        f(M.sanitize_filename, { 1 }),
        t(suffix .. "}"),
    }
end

-- Snippet simple : commentaire + inclusion du fichier TikZ
function M.tikz_input_snippet(trigger, in_folder)
    local ls = require("luasnip")
    local t, i = ls.text_node, ls.insert_node
    local nodes = { t("% "), i(1, "TikZ name") }
    vim.list_extend(nodes, tikz_input_nodes("", in_folder))
    vim.list_extend(nodes, { t({ "", "" }), i(0) })
    return ls.snippet(trigger, nodes, tikz_file_opts(in_folder))
end

-- Snippet d'environnement flottant (figure, schema…) incluant le fichier TikZ,
-- label <label_prefix>:<prelab><nom> (snippets chapfiguretikz*, chapsubfiguretikz*,
-- chapschema-tikz*). env_args : options après \begin{env} (défaut "[h!]")
function M.tikz_float_snippet(trigger, env, label_prefix, in_folder, env_args)
    local ls = require("luasnip")
    local t, i, f = ls.text_node, ls.insert_node, ls.function_node
    local rep = require("luasnip.extras").rep
    local nodes = { t("\\begin{" .. env .. "}" .. (env_args or "[h!]") .. " % "), i(1) }
    vim.list_extend(nodes, tikz_input_nodes("    ", in_folder))
    vim.list_extend(nodes, {
        t({ "", "    \\centering" }),
        t({ "", "    \\caption{", "        \\label{" .. label_prefix .. ":" }),
        f(M.prelab_label, { 1 }),
        t({ "}", "        " }),
        rep(1),
        t({ "", "    }" }),
        t({ "", "\\end{" .. env .. "}" }),
    })
    return ls.snippet(trigger, nodes, tikz_file_opts(in_folder))
end

-- ─── Fichiers inclus depuis <chapitre>/<Dossier>/ (snippets chap*) ─────────
--
-- Convention de nommage : tout snippet qui crée un fichier dans un dossier du
-- chapitre (Tikz/, Equations/, Tables/) a un déclencheur qui commence par « chap »
-- (chapinputtikz, chapfiguretikz, chapschema-tikz, chapinputequ[l], chapinputtab…).
-- L'environnement reste dans la page, le contenu est dans un fichier séparé.

-- Dossiers sous CHAPITRE-X/ (créés au besoin par write_new_file)
local EQUATIONS_DIR = "Equations"
local TABLES_DIR = "Tables"

-- Crée <chapitre>/<subdir>/<Nom>.tex avec `content`. Ne remplace jamais un fichier existant.
-- Nom de fichier : filename_from_text ("Calcul sur un incrément" → "Calcul_sur_un_increment").
local function create_chapter_file(subdir, raw_name, content)
    local name = M.filename_from_text(raw_name)
    if name == "" then
        return
    end
    write_new_file(vim.fs.joinpath(M.find_chapter_dir(), subdir, name .. ".tex"), content)
end

-- Options LuaSnip : appelle create_fn(titre) en quittant le nœud de nom (1),
-- une fois le titre définitif
local function create_on_name_leave(create_fn)
    local events = require("luasnip.util.events")
    return {
        callbacks = {
            [1] = {
                [events.leave] = function(node)
                    create_fn(node:get_text()[1])
                end,
            },
        },
    }
end

-- Nœuds \input{<CHAPITRE>/<subdir>/<Nom>.tex} (sans retour à la ligne)
local function chapter_input_nodes(subdir)
    local ls = require("luasnip")
    local t, f = ls.text_node, ls.function_node
    return {
        t("\\input{"),
        f(M.chapter_name),
        t("/" .. subdir .. "/"),
        f(M.sanitize_filename, { 1 }),
        t(".tex}"),
    }
end

-- ─── Équations (chapinputequ, chapinputequl) ──────────────────────────────

-- Crée <chapitre>/Equations/<Nom>.tex (en-tête LTeX/tex-fmt seul)
function M.create_equation_file(raw_name)
    create_chapter_file(EQUATIONS_DIR, raw_name, INCLUDED_FILE_HEADER)
end

-- \begin{equation} % <Nom>
--     \input{<CHAPITRE>/Equations/<Nom>.tex}
--     \label{equ:<prelab><nom>}
-- \end{equation}
-- [\myequations{<Nom>}]  + création du fichier en quittant le nom
--
-- Snippets « chapinputequ » (with_myequations = false) et « chapinputequl »
-- (true, ajoute \myequations comme le snippet equl) enregistrés dans maths.lua.
-- Le label reprend le prelab du chapitre (voir prelab_label).
-- Le chemin de l'\input part du dossier du chapitre : suppose une compilation
-- depuis la racine du manuscrit (même hypothèse que chapfiguretikz).
function M.equation_input_snippet(trigger, with_myequations)
    local ls = require("luasnip")
    local t, i, f = ls.text_node, ls.insert_node, ls.function_node
    local rep = require("luasnip.extras").rep
    local nodes = { t("\\begin{equation} % "), i(1, "Nom de l'équation"), t({ "", "    " }) }
    vim.list_extend(nodes, chapter_input_nodes(EQUATIONS_DIR))
    vim.list_extend(nodes, {
        t({ "", "    \\label{equ:" }),
        f(M.prelab_label, { 1 }),
        t({ "}", "\\end{equation}" }),
    })
    if with_myequations then
        vim.list_extend(nodes, { t({ "", "\\myequations{" }), rep(1), t("}") })
    end
    vim.list_extend(nodes, { t({ "", "" }), i(0) })
    return ls.snippet(trigger, nodes, create_on_name_leave(M.create_equation_file))
end

-- ─── Tableaux (chapinputtab) ──────────────────────────────────────────────

-- Crée <chapitre>/Tables/<Nom>.tex (vide : pas d'en-tête LTeX/tex-fmt, le texte
-- des tableaux reste vérifié par LTeX)
function M.create_table_file(raw_name)
    create_chapter_file(TABLES_DIR, raw_name, {})
end

-- \begin{table}[h!] % <Nom>
--     \input{<CHAPITRE>/Tables/<Nom>.tex}
--     \centering
--     \caption{
--         \label{tab:<prelab><nom>}
--         <Nom>
--     }
-- \end{table}
-- Même mise en page que tableinput (table.lua), label préfixé par le prelab.
function M.table_input_snippet(trigger)
    local ls = require("luasnip")
    local t, i, f = ls.text_node, ls.insert_node, ls.function_node
    local rep = require("luasnip.extras").rep
    local nodes = { t("\\begin{table}[h!] % "), i(1, "Nom du tableau"), t({ "", "    " }) }
    vim.list_extend(nodes, chapter_input_nodes(TABLES_DIR))
    vim.list_extend(nodes, {
        t({ "", "    \\centering", "    \\caption{", "        \\label{tab:" }),
        f(M.prelab_label, { 1 }),
        t({ "}", "        " }),
        rep(1),
        t({ "", "    }", "\\end{table}", "" }),
        i(0),
    })
    return ls.snippet(trigger, nodes, create_on_name_leave(M.create_table_file))
end

return M
