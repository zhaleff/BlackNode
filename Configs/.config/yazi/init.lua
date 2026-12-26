local ok_git, git = pcall(require, "git")
if ok_git then
	git:setup()
end

th.git = th.git or {
	modified = ui.Style():fg("#89b4fa"):bold(),
	added = ui.Style():fg("#a6e3a1"),
	deleted = ui.Style():fg("#f38ba8"):bold(),
	renamed = ui.Style():fg("#f9e2af"),
	untracked = ui.Style():fg("#cba6f7"),
	ignored = ui.Style():fg("#6c7086"),

	modified_sign = "",
	added_sign = "",
	deleted_sign = "",
	renamed_sign = "➜",
	untracked_sign = "?",
	ignored_sign = "!",

	changes = {
		add = ui.Style():fg("#a6e3a1"),
		delete = ui.Style():fg("#f38ba8"),
		change = ui.Style():fg("#89b4fa"),
	},
}
