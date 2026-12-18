return {
	"neovim/nvim-lspconfig",
	event = { "BufReadPre", "BufNewFile" },
	dependencies = {
		"hrsh7th/cmp-nvim-lsp",
		{ "antosha417/nvim-lsp-file-operations", config = true },
		{ "folke/neodev.nvim", opts = {} },
	},
	config = function()
		local cmp_nvim_lsp = require("cmp_nvim_lsp")

		local keymap = vim.keymap

		vim.api.nvim_create_autocmd("LspAttach", {
			group = vim.api.nvim_create_augroup("UserLspConfig", {}),
			callback = function(ev)
				-- Buffer local mappings.
				-- See `:help vim.lsp.*` for documentation on any of the below functions
				local opts = { buffer = ev.buf, silent = true }

				-- set keybinds
				opts.desc = "Go to declaration"
				keymap.set("n", "gD", vim.lsp.buf.declaration, opts) -- go to declaration

				opts.desc = "See available code actions"
				keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts) -- see available code actions, in visual mode will apply to selection

				opts.desc = "Smart rename"
				keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts) -- smart rename

				opts.desc = "Show line diagnostics"
				-- <leader>cd, not a bare <leader>d: the debugger (nvim-dap) owns the
				-- <leader>d prefix, and a bare <leader>d would stall for 'timeoutlen'
				-- on every press while nvim waits to see if a debug key follows.
				keymap.set("n", "<leader>cd", vim.diagnostic.open_float, opts) -- show diagnostics for line

				opts.desc = "Show documentation for what is under cursor"
				keymap.set("n", "K", vim.lsp.buf.hover, opts) -- show documentation for what is under cursor

				opts.desc = "Restart LSP"
				keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts) -- mapping to restart lsp if necessary
			end,
		})

		-- used to enable autocompletion (assign to every lsp server config)
		local capabilities = cmp_nvim_lsp.default_capabilities()
		-- Setup required for ufo
		capabilities.textDocument.foldingRange = {
			dynamicRegistration = false,
			lineFoldingOnly = true,
		}

		-- Change the Diagnostic symbols in the sign column (gutter)
		-- (not in youtube nvim video)
		local signs = { Error = " ", Warn = " ", Hint = "󰠠 ", Info = " " }
		vim.diagnostic.config({
			signs = {
				text = {
					[vim.diagnostic.severity.ERROR] = signs.Error,
					[vim.diagnostic.severity.WARN] = signs.Warn,
					[vim.diagnostic.severity.HINT] = signs.Hint,
					[vim.diagnostic.severity.INFO] = signs.Info,
				},
			},
		})

		vim.lsp.config["svelte"] = {
			capabilities = capabilities,
			on_attach = function(client, bufnr)
				vim.api.nvim_create_autocmd("BufWritePost", {
					pattern = { "*.js", "*.ts" },
					callback = function(ctx)
						-- Here use ctx.match instead of ctx.file
						client.notify("$/onDidChangeTsOrJsFile", { uri = ctx.match })
					end,
				})
			end,
		}
		vim.lsp.enable("svelte")

		vim.lsp.config["clangd"] = {
			capabilities = capabilities,
			cmd = {
				"clangd",
				"--all-scopes-completion",
				"--pretty",
				"--background-index",
				"--clang-tidy",
				"--compile_args_from=filesystem", -- lsp-> does not come from compie_commands.json
				"--completion-parse=always",
				"--completion-style=bundled",
				"--cross-file-rename",
				"--debug-origin",
				"--enable-config", -- clangd 11+ supports reading from .clangd configuration file
				"--fallback-style=Qt",
				"--folding-ranges",
				"--function-arg-placeholders",
				"--header-insertion=iwyu",
				"--pch-storage=memory", -- could also be disk
				"--suggest-missing-includes",
				"-j=4", -- number of workers
				"--log=error",
				"--query-driver=**",
			},
			filetypes = { "c", "cc", "cpp", "c++", "objc", "objcpp" },
			root_markers = {
				".clangd",
				".clang-tidy",
				".clang-format",
				"compile_commands.json",
				"compile_flags.txt",
				"build.sh", -- buildProject
				"configure.ac", -- AutoTools
				"run",
				"compile",
				".git",
			},
			single_file_support = true,
		}
		vim.lsp.enable("clangd")

		vim.lsp.config["graphql"] = {
			capabilities = capabilities,
			filetypes = { "graphql", "gql", "svelte", "typescriptreact", "javascriptreact" },
		}
		vim.lsp.enable("graphql")

		vim.lsp.config["emmet_ls"] = {
			capabilities = capabilities,
			filetypes = {
				"html",
				"typescriptreact",
				"javascriptreact",
				"css",
				"sass",
				"scss",
				"less",
				"svelte",
			},
		}
		vim.lsp.enable("emmet_ls")

		-- html : vscode-html-language-server, de nix (baseline.nix,
		-- extraPackages, pkgs.vscode-langservers-extracted) et non de Mason,
		-- comme marksman. Il sert les .html, et surtout le volet balisage des
		-- .razor : roslyn-ls renvoie le HTML d'un razor dans un buffer virtuel
		-- `<fichier>__virtual.html`, et roslyn.nvim y transfère hover,
		-- completion et consorts à un client cherché sous le nom exact "html"
		-- (roslyn.nvim, lua/roslyn/razor/types.lua, html_lsp_name). Sans ce
		-- client-là, le .razor s'ouvre mais toute requête sur le balisage rend
		-- vide. Voir plugins/csharp.lua.
		--
		-- snippetSupport : le serveur ne rend aucune completion sans lui, c'est
		-- documenté dans le lsp/html.lua de nvim-lspconfig.
		--
		-- single_file_support : le buffer virtuel porte le nom d'un fichier qui
		-- n'existe pas sur le disque ; sans cela, pas de root, pas de client.
		local html_capabilities = vim.deepcopy(capabilities)
		html_capabilities.textDocument.completion.completionItem.snippetSupport = true
		vim.lsp.config["html"] = {
			capabilities = html_capabilities,
			cmd = { "vscode-html-language-server", "--stdio" },
			filetypes = { "html", "templ" },
			root_markers = { "package.json", ".git" },
			single_file_support = true,
		}
		vim.lsp.enable("html")

		-- tailwindcss revendique `razor` et `aspnetcorerazor` dans les filetypes
		-- par defaut de nvim-lspconfig, et son root_dir retombe sur `.git` : il
		-- s'attache donc a tout .razor d'un depot git, Tailwind ou pas. Sur
		-- gemtrack-programmer (ni tailwind.config.*, ni package.json) il etait le
		-- SEUL client du buffer, et il repond nil a `hover` et n'annonce pas
		-- `definition` — d'ou « No information available » et « not supported by
		-- any server activated for this buffer ». Le balisage d'un razor revient
		-- a roslyn + html ; tailwindcss garde tous ses autres filetypes.
		-- Filtre plutot que liste recopiee : la liste amont fait cinquante
		-- entrees et bouge.
		local tailwind_filetypes = vim.tbl_filter(function(ft)
			return ft ~= "razor" and ft ~= "aspnetcorerazor"
		end, vim.lsp.config.tailwindcss.filetypes or {})
		vim.lsp.config["tailwindcss"] = {
			capabilities = capabilities,
			filetypes = tailwind_filetypes,
		}

		vim.lsp.config["luals"] = {
			cmd = { "lua-language-server" },
			filetypes = { "lua" },
			capabilities = capabilities,
			root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
			settings = {
				Lua = {
					-- make the language server recognize "vim" global
					diagnostics = {
						globals = { "vim" },
					},
					completion = {
						callSnippet = "Replace",
					},
				},
			},
		}
		vim.lsp.enable("luals")

		vim.lsp.config["pyright"] = {
			capabilities = capabilities,
			cmd = { "pyright-langserver", "--stdio" },
			filetypes = { "python" },
			settings = {
				python = {
					analysis = {
						autoSearchPaths = true,
						diagnosticMode = "openFilesOnly",
						useLibraryCodeForTypes = true,
					},
				},
			},
			single_file_support = true,
		}
		vim.lsp.enable("pyright")

		vim.lsp.config["rnix"] = {
			capabilities = capabilities,
			filetypes = { "nix" },
		}
		vim.lsp.enable("rnix")

		vim.lsp.config["docker_compose_language_service"] = {
			capabilities = capabilities,
			cmd = { "docker-compose-langserver", "--stdio" },
			filetypes = { "yaml.docker-compose" },
			root_markers = {
				"docker-compose.yaml",
				"docker-compose.yml",
				"compose.yaml",
				"compose.yml",
			},
			single_file_support = true,
		}
		vim.lsp.enable("docker_compose_language_service")

		vim.lsp.config["dockerls"] = {
			capabilities = capabilities,
			cmd = { "docker-langserver", "--stdio" },
			filetypes = { "dockerfile" },
			root_markers = { "Dockerfile" },
			single_file_support = true,
		}
		vim.lsp.enable("dockerls")

		-- Markdown. Both binaries come from nix (programs.neovim.extraPackages in
		-- nix-config's baseline.nix), not Mason, like nil/ccls.
		--
		-- marksman: links and headings. gd follows [x](file.md#heading), gr on a
		-- heading lists what links to it, completion of paths/#anchors, broken
		-- link diagnostics, headings as document symbols (<leader>fs).
		vim.lsp.config["marksman"] = {
			capabilities = capabilities,
			cmd = { "marksman", "server" },
			filetypes = { "markdown" },
			root_markers = { ".marksman.toml", ".git" },
			single_file_support = true,
		}
		vim.lsp.enable("marksman")

		-- harper: offline grammar checker. Its default filetypes include source
		-- code comments; keep it to prose. Spelling is left to vim's 'spell'
		-- (after/ftplugin/markdown.lua) so typos aren't flagged twice.
		-- Fixes are code actions: <leader>ca.
		vim.lsp.config["harper_ls"] = {
			capabilities = capabilities,
			cmd = { "harper-ls", "--stdio" },
			filetypes = { "markdown", "gitcommit", "text" },
			root_markers = { ".git" },
			settings = {
				["harper-ls"] = {
					dialect = "American",
					linters = {
						SpellCheck = false,
						SentenceCapitalization = false, -- trips on `code`-led list items
						UseTitleCase = false, -- docs use sentence-case headings
					},
				},
			},
		}
		vim.lsp.enable("harper_ls")

		vim.lsp.config["jdtls"] = {}
		vim.lsp.enable("jdtls")

		vim.lsp.config["phpactor"] = {
			cmd = { "phpactor", "language-server" },
			filetypes = { "php" },
			root_markers = { ".git", "composer.json", ".phpactor.json", ".phpactor.yml" },
			workspace_required = true,
		}
		vim.lsp.enable("phpactor")

		-- C# : roslyn.nvim prend la main des Neovim 0.12 (voir plugins/csharp.lua).
		-- En 0.11, omnisharp assure le minimum : completion, diagnostics,
		-- navigation. Il est plus lent et ne rend pas les analyseurs du build.
		if vim.fn.has("nvim-0.12") == 0 then
			vim.lsp.config["omnisharp"] = {
				capabilities = capabilities,
				cmd = { "omnisharp", "-z", "--hostPID", tostring(vim.fn.getpid()),
					"DotNet:enablePackageRestore=false", "--encoding", "utf-8",
					"--languageserver" },
				filetypes = { "cs", "vb" },
				root_markers = { "*.sln", "*.slnx", "*.csproj", ".git" },
				settings = {
					FormattingOptions = { EnableEditorConfigSupport = true },
					RoslynExtensionsOptions = {
						EnableAnalyzersSupport = true,
						EnableImportCompletion = true,
						AnalyzeOpenDocumentsOnly = false,
					},
				},
			}
			vim.lsp.enable("omnisharp")
		end
	end,
}
