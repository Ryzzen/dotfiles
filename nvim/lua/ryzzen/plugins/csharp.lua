-- C# : le serveur Roslyn, celui du C# Dev Kit, piloté par roslyn.nvim.
--
-- Pourquoi lui plutôt qu'omnisharp : il comprend le .sln, il reste rapide sur
-- une solution de plusieurs projets, et ses diagnostics viennent des mêmes
-- analyseurs que la compilation. Les règles d'un Directory.Build.props et d'un
-- .editorconfig remontent donc dans l'éditeur, au lieu d'apparaître seulement
-- au `dotnet build`.
--
-- Le serveur s'installe par Mason sous le nom que porte le registre,
-- `roslyn-language-server` et non `roslyn` : `:MasonInstall
-- roslyn-language-server`. C'est un paquet nuget, donc la CLI dotnet doit être
-- sur le PATH de neovim pour l'installer comme pour le faire tourner. Elle y
-- est mise par nix-config, home-manager/baseline.nix, extraPackages.
-- Il n'est lancé que sur un buffer C#.

return {
	"seblyng/roslyn.nvim",
	ft = "cs",
	-- Le plugin exige Neovim 0.12. En deca, c'est omnisharp qui prend le relais,
	-- declare dans lsp/lspconfig.lua. Les deux ne tournent jamais ensemble.
	cond = vim.fn.has("nvim-0.12") == 1,
	opts = {
		-- Cherche la solution au-delà du dossier courant, pour ne pas avoir à
		-- choisir quand il n'y en a qu'une.
		broad_search = true,

		config = {
			settings = {
				["csharp|inlay_hints"] = {
					csharp_enable_inlay_hints_for_implicit_object_creation = true,
					csharp_enable_inlay_hints_for_implicit_variable_types = true,
					csharp_enable_inlay_hints_for_lambda_parameter_types = true,
					dotnet_enable_inlay_hints_for_parameters = true,
				},
				["csharp|code_lens"] = {
					dotnet_enable_references_code_lens = true,
				},
				["csharp|background_analysis"] = {
					-- Toute la solution, pas seulement les fichiers ouverts :
					-- une erreur introduite dans un projet se voit sans avoir à
					-- ouvrir celui qui l'utilise.
					dotnet_analyzer_diagnostics_scope = "fullSolution",
					dotnet_compiler_diagnostics_scope = "fullSolution",
				},
			},
		},
	},
}
