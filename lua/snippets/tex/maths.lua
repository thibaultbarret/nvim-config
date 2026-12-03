local helpers = require("snippets.tex.helpers")
local ls = require("luasnip")
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node
local c = ls.choice_node
local f = ls.function_node
local rep = require("luasnip.extras").rep

return {
    -- Equation
    s("equ", {
        t("\\begin{equation} % "),
        i(1),
        t({ "", "    " }),
        i(0),
        t({ "", "    \\label{equ:" }),
        f(helpers.sanitize_label, { 1 }),
        t("}"),
        t({ "", "\\end{equation}" }),
    }),
    -- Equation with label
    s("equl", {
        t("\\begin{equation} % "),
        i(1),
        t({ "", "    " }),
        i(0),
        t({ "", "    \\label{equ:" }),
        f(helpers.sanitize_label, { 1 }),
        t("}"),
        t({ "", "\\end{equation}" }),
        t({ "", "\\myequations{" }),
        rep(1),
        t("}"),
    }),
    -- inputequation : environnement equation dans la page, contenu dans
    -- CHAPITRE-X/Equations/<Nom>.tex (créé vide en quittant le nom, jamais écrasé),
    -- label equ:<prelab><nom>. Même principe que figuretikzchap.
    -- Voir helpers.equation_input_snippet / create_equation_file.
    helpers.equation_input_snippet("inputequation", false),
    -- inputequationl : idem + \myequations{<Nom>} (comme equl par rapport à equ)
    helpers.equation_input_snippet("inputequationl", true),
    -- dfrac
    s("dfrac", {
        t("\\dfrac{"),
        i(1),
        t("}{"),
        i(2),
        t("} "),
        i(0),
    }),
    -- frac
    s("frac", {
        t("\\frac{"),
        i(1),
        t("}{"),
        i(2),
        t("} "),
        i(0),
    }),
    -- Parentheses
    s("pare", {
        t("\\left( "),
        i(0),
        t(" \\right)"),
    }),
    -- Bracket
    s("cro", {
        t("\\left\\[ "),
        i(0),
        t(" \\right\\]"),
    }),
    -- Power 2
    s("p2", {
        t("^{2} "),
    }),
    -- Power
    s("pow", {
        i(1),
        t("^{"),
        i(0),
        t("} "),
    }),
    -- Subscript
    s("ind", {
        i(1),
        t("_{"),
        i(0),
        t("} "),
    }),
    -- Mathrm
    s("mrm", {
        t("\\mathrm{"),
        i(0),
        t("} "),
    }),
    -- Mathsf
    s("msf", {
        t("\\mathsf{"),
        i(0),
        t("} "),
    }),
}
