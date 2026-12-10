-- Java via nvim-jdtls (not vim.lsp.enable): jdtls needs a workspace dir per project,
-- lombok and the debug/test bundles, which plain lspconfig doesn't set up.
-- Mason installs jdtls, java-debug-adapter and java-test (mason.lua).
local mason = require("renmons.util").mason_path()

-- A field from <jdk>/release, e.g. JAVA_VERSION="21.0.1" or MODULES="java.base ...".
local function jdk_release(path, key)
	local file = io.open(path .. "/release", "r")
	if not file then
		return nil
	end
	local content = file:read("*a")
	file:close()
	return content:match(key .. '="([^"]*)"')
end

local function jdk_major(path)
	local major = (jdk_release(path, "JAVA_VERSION") or ""):match("^(%d+)")
	return major and tonumber(major)
end

-- With a major: JAVA_HOME if it is that version, then the usual Homebrew / Linux
-- locations. Without: the newest of JAVA_HOME and Homebrew's openjdk, since JAVA_HOME
-- usually points at the older JDK projects build with.
local function jdk_home(major)
	local candidates = {}
	if vim.env.JAVA_HOME then
		table.insert(candidates, vim.env.JAVA_HOME)
	end
	if major then
		table.insert(candidates, "/opt/homebrew/opt/openjdk@" .. major .. "/libexec/openjdk.jdk/Contents/Home")
		table.insert(candidates, "/usr/lib/jvm/java-" .. major .. "-openjdk")
	else
		table.insert(candidates, "/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home")
	end
	local newest, newest_major
	for _, path in ipairs(candidates) do
		local found = vim.uv.fs_stat(path) and jdk_major(path)
		if found and found == major then
			return path
		elseif found and not major and (not newest_major or found > newest_major) then
			newest, newest_major = path, found
		end
	end
	return newest
end

-- jdtls needs a recent JDK (25+ since late 2026), so it runs on the latest one;
-- projects build against 21 unless their pom/gradle says otherwise.
local jdk_latest = jdk_home(nil)
local jdk21 = jdk_home(21)

-- JVM warnings jdtls prints on stderr, which :LspLog lists as errors. The launcher adds
-- --add-modules=ALL-SYSTEM, which pulls in the incubator modules ("Using incubator
-- modules"), so limit the JVM to every module of the JDK except those. Guice in jdtls
-- calls sun.misc.Unsafe, which warns since JDK 24; the flag only exists since 23.
local function quiet_jvm_args(jdk)
	local args = {}
	if not jdk then
		return args
	end
	local modules = vim.split(jdk_release(jdk, "MODULES") or "", " ", { trimempty = true })
	local kept = vim.tbl_filter(function(name)
		return not vim.startswith(name, "jdk.incubator.")
	end, modules)
	if #kept > 0 and #kept < #modules then
		table.insert(args, "--jvm-arg=--limit-modules=" .. table.concat(kept, ","))
	end
	if (jdk_major(jdk) or 0) >= 23 then
		table.insert(args, "--jvm-arg=--sun-misc-unsafe-memory-access=allow")
	end
	return args
end

-- jdtls ships some of the same bundles as the java-test extension (org.objectweb.asm).
-- Loading a bundle with the same name and version twice makes jdtls drop the whole
-- extension bundle list ("A bundle is already installed with the name ...").
local function jdtls_plugin_names()
	local names = {}
	for _, jar in ipairs(vim.fn.glob(mason .. "/packages/jdtls/plugins/*.jar", true, true)) do
		names[vim.fn.fnamemodify(jar, ":t")] = true
	end
	return names
end

local function bundles()
	local jars = vim.fn.glob(
		mason .. "/packages/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
		true,
		true
	)
	local provided = jdtls_plugin_names()
	for _, jar in ipairs(vim.fn.glob(mason .. "/packages/java-test/extension/server/*.jar", true, true)) do
		local name = vim.fn.fnamemodify(jar, ":t")
		-- these two are not OSGi bundles, jdtls refuses to load them
		if
			name ~= "com.microsoft.java.test.runner-jar-with-dependencies.jar"
			and name ~= "jacocoagent.jar"
			and not provided[name]
		then
			table.insert(jars, jar)
		end
	end
	return jars
end

local function on_attach(_, buf)
	local jdtls = require("jdtls")
	local map = require("renmons.util").mapper("Java", { buffer = buf })

	map("n", "<leader>jo", jdtls.organize_imports, "Organize imports")
	map({ "n", "v" }, "<leader>jv", function()
		jdtls.extract_variable(vim.fn.mode() ~= "n")
	end, "Extract variable")
	map({ "n", "v" }, "<leader>jc", function()
		jdtls.extract_constant(vim.fn.mode() ~= "n")
	end, "Extract constant")
	map("v", "<leader>jm", function()
		jdtls.extract_method(true)
	end, "Extract method")
	map("n", "<leader>jt", jdtls.test_nearest_method, "Test nearest method")
	map("n", "<leader>jT", jdtls.test_class, "Test class")
	map("n", "<leader>ju", "<cmd>JdtUpdateConfig<cr>", "Reload pom.xml / build.gradle")
end

local function start()
	if vim.fn.executable(mason .. "/bin/jdtls") == 0 then
		-- first start on a new machine: mason-tool-installer is still downloading it
		vim.notify_once("jdtls not installed yet (see :Mason), reopen the file when it's done", vim.log.levels.WARN)
		return
	end
	local jdtls = require("jdtls")
	local root = vim.fs.root(0, { "mvnw", "gradlew", "pom.xml", "build.gradle", "build.gradle.kts", ".git" })
		or vim.fn.getcwd()
	-- one workspace per project; jdtls stores its index there
	local workspace = vim.fn.stdpath("cache")
		.. "/jdtls/"
		.. vim.fn.fnamemodify(root, ":t")
		.. "-"
		.. vim.fn.sha256(root):sub(1, 8)

	local runtimes = {}
	if jdk21 then
		table.insert(runtimes, { name = "JavaSE-21", path = jdk21, default = true })
	end
	local latest_major = jdk_latest and jdk_major(jdk_latest)
	if jdk_latest and latest_major and jdk_latest ~= jdk21 then
		table.insert(runtimes, { name = "JavaSE-" .. latest_major, path = jdk_latest })
	end

	local extended = vim.deepcopy(jdtls.extendedClientCapabilities)
	extended.resolveAdditionalTextEditsSupport = true

	-- Commands jdtls sends to the client (VS Code extension territory) and that Neovim
	-- does not implement. Acknowledging them avoids "Command ... not supported on
	-- client" errors in :LspLog; neither changes anything here: the debug/test bundles
	-- are already passed in init_options, and setContext only toggles VS Code UI state.
	-- nvim-jdtls answers workspace/executeClientCommand with the return value, and
	-- Neovim 0.12 rejects a nil result. jdtls expects the list of bundles to reload
	-- (empty: nothing changed); setContext has no result, so JSON null.
	vim.lsp.commands.setContext = function()
		return vim.NIL
	end
	vim.lsp.commands["_java.reloadBundles.command"] = function()
		return {}
	end

	local cmd = {
		mason .. "/bin/jdtls",
		"--jvm-arg=-javaagent:" .. mason .. "/packages/jdtls/lombok.jar",
		-- GC tuning from vscode-java: less time in garbage collection while indexing big projects
		"--jvm-arg=-XX:+UseParallelGC",
		"--jvm-arg=-XX:GCTimeRatio=4",
		"--jvm-arg=-XX:AdaptiveSizePolicyWeight=90",
		"--jvm-arg=-Dsun.zip.disableMemoryMapping=true",
		"--jvm-arg=-Xmx4G",
		-- .project, .classpath, .settings/ and .factorypath go into the workspace (-data below),
		-- not into the project where they would show up in git (a system property, like vscode-java)
		"--jvm-arg=-Djava.import.generatesMetadataFilesAtProjectRoot=false",
	}
	vim.list_extend(cmd, quiet_jvm_args(jdk_latest))
	vim.list_extend(cmd, { "-data", workspace })

	jdtls.start_or_attach({
		cmd = cmd,
		cmd_env = jdk_latest and { JAVA_HOME = jdk_latest } or nil,
		root_dir = root,
		-- start_or_attach skips vim.lsp.config("*"); it holds the file rename support (lsp.lua)
		capabilities = vim.lsp.config["*"].capabilities,
		init_options = { bundles = bundles(), extendedClientCapabilities = extended },
		settings = {
			java = {
				configuration = { runtimes = runtimes, updateBuildConfiguration = "interactive" },
				contentProvider = { preferred = "fernflower" }, -- decompile library classes on gd
				signatureHelp = { enabled = true },
				inlayHints = { parameterNames = { enabled = "literals" } },
				completion = {
					favoriteStaticMembers = {
						"org.junit.jupiter.api.Assertions.*",
						"org.mockito.Mockito.*",
						"org.mockito.ArgumentMatchers.*",
						"org.hamcrest.Matchers.*",
						"java.util.Objects.requireNonNull",
					},
				},
				sources = { organizeImports = { starThreshold = 9999, staticStarThreshold = 9999 } },
			},
		},
		on_attach = on_attach,
	})

	-- test runner and debugging go through nvim-dap
	if #bundles() > 0 then
		jdtls.setup_dap({ hotcodereplace = "auto" })
		-- for apps started outside nvim with -agentlib:jdwp on port 5005 (see KEYS.md)
		require("dap").configurations.java = {
			{ type = "java", request = "attach", name = "Attach to localhost:5005", hostName = "127.0.0.1", port = 5005 },
		}
	end
end

return {
	"mfussenegger/nvim-jdtls",
	ft = "java",
	dependencies = {
		"mfussenegger/nvim-dap", -- <leader>jt / jT run tests through it
	},
	config = function()
		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("UserJdtls", { clear = true }),
			pattern = "java",
			callback = function(args)
				-- Java convention is 4 spaces (options.lua defaults to 2)
				vim.bo[args.buf].shiftwidth = 4
				vim.bo[args.buf].tabstop = 4
				vim.bo[args.buf].softtabstop = 4
				start()
			end,
		})
	end,
}
