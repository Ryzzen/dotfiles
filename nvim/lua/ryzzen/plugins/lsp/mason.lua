return {
	"williamboman/mason.nvim",
	dependencies = {
		"williamboman/mason-lspconfig.nvim",
		"WhoIsSethDaniel/mason-tool-installer.nvim",
	},
	config = function()
		-- import mason
		local mason = require("mason")

		-- import mason-lspconfig
		local mason_lspconfig = require("mason-lspconfig")

		local mason_tool_installer = require("mason-tool-installer")

		-- enable mason and configure icons
		mason.setup({
			ui = {
				icons = {
					package_installed = "✓",
					package_pending = "➜",
					package_uninstalled = "✗",
				},
			},
		})

		-- C# : qui tient le serveur dépend de la version de Neovim. À partir de
		-- 0.12 c'est roslyn.nvim (plugins/csharp.lua) ; en deçà, omnisharp, déclaré
		-- dans lsp/lspconfig.lua sous la même condition. Les deux listes ci-dessous
		-- suivent ce partage, pour qu'un seul des deux serveurs soit installé.
		local roslyn_era = vim.fn.has("nvim-0.12") == 1

		-- list of servers for mason to install
		local lsp_servers = {
			-- "tsserver",
			"html",
			"cssls",
			"tailwindcss",
			"svelte",
			"lua_ls",
			"graphql",
			"emmet_ls",
			"prismals",
			"pyright",
			"clangd",
			"rnix",
			"jdtls",
			"docker_compose_language_service",
			"dockerls",
			"phpactor",
		}

		if not roslyn_era then
			table.insert(lsp_servers, "omnisharp")
		end

		mason_lspconfig.setup({
			ensure_installed = lsp_servers,

			-- mason-lspconfig 2.x active d'office tout paquet installé qui porte un
			-- nom lspconfig : automatic_enable, vrai par défaut. Le registre associe
			-- roslyn-language-server à `roslyn_ls`, dont le cmd par défaut est
			-- `Microsoft.CodeAnalysis.LanguageServer`, un binaire que Mason n'écrit
			-- pas. Sans cette exclusion, chaque buffer C# démarre un second client
			-- en plus de celui de roslyn.nvim, et échoue à le lancer.
			automatic_enable = { exclude = { "roslyn_ls" } },
		})

		local tools = {
			"prettier",
			"stylua",
			"isort",
			"black",
			"pylint",
			"eslint_d",
			"nixpkgs-fmt",
			"clang-format",
			"cpplint",
			-- Débogueur .NET, voir plugins/dap-dotnet.lua. Binaire de release
			-- GitHub : il s'installe sans rien exiger d'autre.
			"netcoredbg",
		}

		if roslyn_era then
			-- Serveur Roslyn, piloté par plugins/csharp.lua. Le registre Mason le
			-- nomme `roslyn-language-server` et non `roslyn` : un nom inconnu est
			-- ignoré sans message au démarrage. C'est un paquet nuget, donc son
			-- installation passe par la CLI dotnet, voir nix-config baseline.nix.
			table.insert(tools, "roslyn-language-server")
		end

		mason_tool_installer.setup({
			ensure_installed = tools,
		})
	end,
}
