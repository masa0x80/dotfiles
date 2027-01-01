-- プレビューを 1 行スクロールする（標準の preview_scroll_down / preview_scroll_up は半ページ分）
---@param key string
local function preview_line(key)
	return function(picker)
		local win = picker.preview.win
		if win:valid() then
			vim.api.nvim_win_call(win.win, function()
				vim.cmd("normal! " .. vim.keycode(key))
			end)
		end
	end
end

-- snacks.pickerのオプション
return {
	enabled = true,
	preview = function(ctx)
		local path = Snacks.picker.util.path(ctx.item)
		local ext = path and path:match("%.age%.(%w+)$")
		if ext then
			ctx.preview:set_title(vim.fn.fnamemodify(path, ":t"))
			local ft = vim.filetype.match({ filename = "x." .. ext }) or ext
			-- NOTE: ftを渡すとtermモードを使わないので `[Process exited 0]` が出ない
			return Snacks.picker.preview.cmd({ "_de", path }, ctx, {
				ft = ft,
				on_lines = function()
					ctx.preview:highlight({ ft = ft })
				end,
			})
		end
		return Snacks.picker.preview.file(ctx)
	end,
	win = {
		list = {
			keys = {
				-- NOTE: Rex が ctrl+cmd+j/k/d/u を ctrl+alt+j/k/d/u に変換して送る
				["<C-M-j>"] = { "preview_line_down" },
				["<C-M-k>"] = { "preview_line_up" },
				["<C-M-d>"] = { "preview_scroll_down" },
				["<C-M-u>"] = { "preview_scroll_up" },
				["<C-j>"] = { "noop" },
				["<C-k>"] = { "noop" },
				["<C-y>"] = { "list_up" },
				["<C-e>"] = { "list_down" },
				["<C-f>"] = { "list_page_down" },
				["<C-b>"] = { "list_page_up" },
				["gi"] = { "toggle_focus" },
				["/"] = false,
			},
		},
		input = {
			keys = {
				["<C-M-j>"] = { "preview_line_down", mode = { "n", "i" } },
				["<C-M-k>"] = { "preview_line_up", mode = { "n", "i" } },
				["<C-M-d>"] = { "preview_scroll_down", mode = { "n", "i" } },
				["<C-M-u>"] = { "preview_scroll_up", mode = { "n", "i" } },
				["<C-j>"] = { "noop", mode = { "n", "i" } },
				["<C-k>"] = { "noop", mode = { "n", "i" } },
				["<C-a>"] = { "ctr_a", mode = { "i" } },
				["<C-f>"] = { "ctr_f", mode = { "i" } },
				["<C-b>"] = { "ctr_b", mode = { "i" } },
				-- NOTE: 別モードであっても同じKeyに対しての設定は後勝ちになってしまうので、Keyを明示する
				--       snacks.win が spec[1] を lhs として扱ってくれる
				list_page_down_n = { "<C-f>", "list_page_down", mode = { "n" } },
				list_page_up_n = { "<C-b>", "list_page_up", mode = { "n" } },
				["<C-z>"] = { "select_all", mode = { "n", "i" } },
				["<C-y>"] = { "yank", mode = { "n", "i" } },
				["<C-l>"] = { "show_full_path", mode = { "n", "i" } },
				["<C-o>"] = { "change_cwd", mode = { "n", "i" } },
			},
		},
	},
	actions = {
		-- 既定の割り当て（一覧の移動）を無効にする。false にすると Neovim 標準の動作（改行の入力など）になってしまう
		noop = function() end,
		preview_line_down = preview_line("<C-e>"),
		preview_line_up = preview_line("<C-y>"),
		ctr_a = function()
			vim.cmd("normal I")
		end,
		ctr_f = function()
			vim.cmd("normal l")
		end,
		ctr_b = function()
			vim.cmd("normal h")
		end,
		-- 標準の list_scroll_down / list_scroll_up は半ページ分なので、1 ページ分スクロールする
		list_page_down = function(picker)
			picker.list:scroll(picker.list:height())
		end,
		list_page_up = function(picker)
			picker.list:scroll(-picker.list:height())
		end,
		show_full_path = function(picker)
			local item = picker:current()
			if item and item.file then
				vim.notify(item.file, vim.log.levels.INFO)
			end
		end,
		change_cwd = function(picker)
			require("plugins.conf.snacks").dir_prompt(picker:cwd(), function(dir)
				picker:set_cwd(dir)
				picker:find({ refresh = true })
			end)
		end,
	},
	formatters = { file = { truncate = 128 } },
}
