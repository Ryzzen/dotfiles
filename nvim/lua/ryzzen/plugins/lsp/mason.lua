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
		-- 0.12 c'est roslyn.nvim (plugins/csharp.lua), dont le binaire vient de
		-- nix et non de Mason ; en deçà, omnisharp, déclaré dans lsp/lspconfig.lua
		-- sous la même condition et installé par Mason. Les listes ci-dessous
		-- suivent ce partage, pour qu'un seul des deux serveurs soit installé.
		local roslyn_era = vim.fn.has("nvim-0.12") == 1

		-- list of servers for mason to install
		--
		-- Pas de `html` : vscode-html-language-server vient de nix
		-- (vscode-langservers-extracted, voir baseline.nix), comme marksman et
		-- harper-ls. Il est configure dans lsp/lspconfig.lua, et roslyn.nvim en
		-- depend pour le balisage des .razor — trop central pour dependre d'un
		-- paquet Mason qu'un :MasonUninstall ferait disparaitre.
		local lsp_servers = {
			-- "tsserver",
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
			-- roslyn-language-server à `roslyn_ls`. Ce paquet n'est plus demandé
			-- ci-dessous, mais mason-lspconfig part de ce qui est *installé*, et il
			-- peut rester posé d'avant. Sans cette exclusion, chaque buffer C#
			-- démarrerait un second client à côté de celui de roslyn.nvim.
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

		-- Pas de `roslyn-language-server` ici : le paquet Mason vise net10.0, et
		-- aucun runtime 10 utilisable sur ce poste ne le satisfait. Le serveur
		-- Roslyn vient de nix (pkgs.roslyn-ls), voir plugins/csharp.lua et
		-- nix-config home-manager/baseline.nix.

		mason_tool_installer.setup({
			ensure_installed = tools,
		})
	end,
}
