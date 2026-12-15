-- Débogage .NET, séparé de dap.lua qui ne traite qu'OpenOCD et Cortex-M.
--
-- Rien de commun entre les deux : ici l'adaptateur lance un processus local,
-- là-bas il s'attache à un serveur gdb distant. Mélanger les deux dans le même
-- fichier rendrait l'un et l'autre ambigus.
--
-- Comme pour le Cortex-M, le projet se décrit lui-même. Fichier attendu à sa
-- racine, chemins relatifs à celle-ci :
--
--   .nvim/nvim-dap-dotnet.json
--   {
--     "configurations": [
--       { "name": "Core (tests)", "program": "tests/Foo.Tests/bin/Debug/net8.0/Foo.Tests.dll" },
--       { "name": "Outil",        "program": "src/Outil/bin/Debug/net8.0/outil.dll",
--         "args": ["--verbose"], "cwd": "src/Outil" }
--     ]
--   }
--
-- Sans ce fichier, une entrée unique demande le chemin de la dll au lancement.
-- L'adaptateur est netcoredbg : `:MasonInstall netcoredbg`.

return {
	"mfussenegger/nvim-dap",
	optional = true,
	opts = function()
		local dap = require("dap")

		local function netcoredbg()
			local mason = vim.fn.stdpath("data") .. "/mason/bin/netcoredbg"
			return vim.fn.executable(mason) == 1 and mason or "netcoredbg"
		end

		dap.adapters.coreclr = {
			type = "executable",
			command = netcoredbg(),
			args = { "--interpreter=vscode" },
		}

		-- Racine du projet : le dossier qui porte la solution, à défaut le dépôt.
		local function root()
			local sln = vim.fs.find(function(name)
				return name:match("%.sln$") or name:match("%.slnx$")
			end, { upward = true, path = vim.fn.expand("%:p:h") })[1]
			if sln then
				return vim.fs.dirname(sln)
			end
			return vim.fs.root(0, { ".git" }) or vim.fn.getcwd()
		end

		local function from_project()
			local dir = root()
			local file = dir .. "/.nvim/nvim-dap-dotnet.json"
			if vim.fn.filereadable(file) ~= 1 then
				return nil
			end
			local ok, decoded = pcall(vim.json.decode, table.concat(vim.fn.readfile(file), "\n"))
			if not ok or type(decoded) ~= "table" or type(decoded.configurations) ~= "table" then
				vim.notify("nvim-dap-dotnet.json illisible : " .. file, vim.log.levels.ERROR)
				return nil
			end
			local out = {}
			for _, c in ipairs(decoded.configurations) do
				table.insert(out, {
					type = "coreclr",
					request = "launch",
					name = c.name or "sans nom",
					program = dir .. "/" .. c.program,
					args = c.args,
					cwd = c.cwd and (dir .. "/" .. c.cwd) or dir,
					stopAtEntry = c.stopAtEntry or false,
				})
			end
			return out
		end

		-- Les configurations sont relues à chaque lancement : éditer le fichier
		-- du projet ne demande pas de redémarrer Neovim.
		dap.listeners.before["event_initialized"]["dotnet"] = function() end
		dap.providers.configs["dotnet"] = function(bufnr)
			if vim.bo[bufnr].filetype ~= "cs" then
				return {}
			end
			return from_project()
				or {
					{
						type = "coreclr",
						request = "launch",
						name = "Lancer une dll…",
						program = function()
							return vim.fn.input("dll : ", root() .. "/", "file")
						end,
						cwd = root(),
					},
				}
		end
	end,
}
