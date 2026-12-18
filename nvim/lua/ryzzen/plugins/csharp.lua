-- C# : le serveur Roslyn, celui du C# Dev Kit, piloté par roslyn.nvim.
--
-- Pourquoi lui plutôt qu'omnisharp : il comprend le .sln, il reste rapide sur
-- une solution de plusieurs projets, et ses diagnostics viennent des mêmes
-- analyseurs que la compilation. Les règles d'un Directory.Build.props et d'un
-- .editorconfig remontent donc dans l'éditeur, au lieu d'apparaître seulement
-- au `dotnet build`.
--
-- Le binaire ne vient PAS de Mason mais de nix, comme marksman : nix-config,
-- home-manager/baseline.nix, extraPackages, pkgs.roslyn-ls — et depuis l'input
-- de flake roslyn_nixpkgs, pas de nixpkgs 25.05, qui n'en a que la 5.0 quand
-- roslyn.nvim exige 5.12.0-1.26453.19 au minimum. Le binaire de nix s'appelle
-- `Microsoft.CodeAnalysis.LanguageServer` et est sur le PATH de neovim.
--
-- Il est lancé sur un buffer C# ET sur un buffer razor : lsp/roslyn.lua du
-- greffon déclare bien filetypes = { "cs", "razor" }, mais c'est le `ft` lazy
-- ci-dessous qui décide si le greffon est chargé du tout. Tant qu'il valait
-- "cs", ouvrir un .razor ne chargeait rien, donc le vim.lsp.enable("roslyn")
-- de son plugin/ ne tournait jamais et le seul client attaché était
-- tailwindcss — qui revendique `razor` dans ses filetypes par défaut et ne
-- répond rien d'utile. Voir lsp/lspconfig.lua, où razor lui est retiré.

local roslyn_era = vim.fn.has("nvim-0.12") == 1

return {
	"seblyng/roslyn.nvim",
	ft = { "cs", "razor" },
	-- Le plugin exige Neovim 0.12. En deca, c'est omnisharp qui prend le relais,
	-- declare dans lsp/lspconfig.lua. Les deux ne tournent jamais ensemble.
	cond = roslyn_era,
	opts = {
		-- Cherche la solution au-delà du dossier courant, pour ne pas avoir à
		-- choisir quand il n'y en a qu'une.
		broad_search = true,
	},
	-- Tout le reste passe par vim.lsp.config et non par opts : cette version du
	-- plugin ne connaît dans son setup que filewatching, choose_target,
	-- ignore_target, broad_search, lock_target et debug. Un `config` posé dans
	-- opts y serait avalé sans effet.
	--
	-- Et c'est `init`, pas `config` : lazy.nvim source le plugin/ du greffon —
	-- donc son vim.lsp.enable("roslyn") — avant d'appeler config. Enregistrer
	-- le cmd là serait trop tard.
	init = function()
		if not roslyn_era then
			return
		end

		vim.lsp.config("roslyn", {
			-- Le cmd par défaut du greffon vise le client mince nuget
			-- `roslyn-language-server`, pas le binaire nix, et lui passe
			-- --daemon-mode, que le serveur ne connaît pas (il s'appelle
			-- --daemon, et c'est le client mince qui le passe). D'où ce cmd
			-- complet ; il remplace celui de lsp/roslyn.lua, les listes n'étant
			-- pas fusionnées élément par élément par vim.lsp.config.
			-- Relevé sur `Microsoft.CodeAnalysis.LanguageServer --help` en
			-- 5.13.0-1.26519.8 et en 5.14.0-1.26561.8 : --stdio, --logLevel et
			-- --extensionLogDirectory sont toujours là, --daemon-mode toujours
			-- pas.
			cmd = {
				"Microsoft.CodeAnalysis.LanguageServer",
				"--stdio",
				"--logLevel",
				"Information",
				"--extensionLogDirectory",
				vim.fs.joinpath(vim.fn.stdpath("log"), "roslyn"),
			},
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
		})
	end,
}
