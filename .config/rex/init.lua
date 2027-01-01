---@diagnostic disable: undefined-global

local P = "ctrl+s"

---@param keys string|string[] prefix の後に続くキー
---@param action string
---@param args table|nil
local function pbind(keys, action, args)
	if type(keys) == "string" then
		keys = { keys }
	end
	for _, k in ipairs(keys) do
		rex.bind(P .. ">" .. k, action, args)
	end
end

------------------------------------------------------------------------------
-- Ghostty から持ってきたもの
------------------------------------------------------------------------------

-- Ghostty: keybind = ctrl+i=text:\x09
rex.bind("ctrl+i", "pane.send_key", { key = "tab" })

-- Ghostty: macos-option-as-alt = false のまま alt+N を ESC N として送る
-- 要確認: Settings > Terminal > Keyboard > Option key を left_sends_alt 等にするなら不要
for i = 1, 9 do
	rex.bind("alt+[Digit" .. i .. "]", "pane.send_key", { key = "alt+" .. i })
end

-- ctrl+cmd+j/k で 1 行、ctrl+cmd+d/u で半ページ、プレビューをスクロールする（snacks.nvim と fzf）
-- fzf は cmd を含むキーを扱えないので、ctrl+alt に変換して送る（ctrl+alt+j/k/u そのものは Pitta が使っている）
for _, key in ipairs({ "j", "k", "d", "u" }) do
	rex.bind("ctrl+cmd+" .. key, "pane.send_key", { key = "ctrl+alt+" .. key })
end

-- Railgun: zsh で ctrl+m と shift+space を Enter や space と区別できるようにする（アプリに入っている設定を読み込む）
pcall(dofile, "/Applications/Railgun.app/Contents/Resources/railgun.lua")

------------------------------------------------------------------------------
-- ペイン
------------------------------------------------------------------------------

-- split_vertical / split_horizontal
-- 要確認: 記号キーは物理キー指定 [Code] で書いている
pbind({ "[Backslash]", "v", "[Semicolon]" }, "pane.split", { direction = "right" })
pbind({ "[Minus]", "h" }, "pane.split", { direction = "down" })

-- focus_pane_*
pbind("ctrl+h", "pane.focus", { direction = "left" })
pbind("ctrl+j", "pane.focus", { direction = "down" })
pbind("ctrl+k", "pane.focus", { direction = "up" })
pbind("ctrl+l", "pane.focus", { direction = "right" })

-- cycle_pane_next / cycle_pane_previous
-- Rex はフォーカス移動でズームを解除するので、ズーム中なら移動先のペインをズームし直す
---@param method string rex.session のフォーカス移動メソッド名
local function focus_keeping_zoom(method)
	return function(_, _)
		local view, err = rex.session.view({})
		if err ~= nil then
			error(err, 0)
		end
		local zoomed = false
		for _, w in ipairs(view.windows or {}) do
			if w.window_id == view.active_window_id then
				zoomed = w.tiled_zoomed_block_id ~= nil
			end
		end

		local _, ferr = rex.session[method]({ wrap = true })
		if ferr ~= nil then
			error(ferr, 0)
		end
		if zoomed then
			local _, zerr = rex.session.zoom_block({ zoom = true })
			if zerr ~= nil then
				error(zerr, 0)
			end
		end
	end
end

rex.action({
	name = "focus_next_keep_zoom",
	title = "Focus Next Pane (Keep Zoom)",
	run = focus_keeping_zoom("focus_next_pane"),
})
rex.action({
	name = "focus_previous_keep_zoom",
	title = "Focus Previous Pane (Keep Zoom)",
	run = focus_keeping_zoom("focus_previous_pane"),
})

-- Rex は ctrl+i と tab を区別するので両方に割り当てる
pbind({ "ctrl+i", "tab" }, "focus_next_keep_zoom")
pbind("ctrl+o", "focus_previous_keep_zoom")

pbind("ctrl+[Semicolon]", "client.navigate.back")

-- swap_pane_*（Rex ではペインの移動）
pbind("shift+h", "pane.move", { direction = "left" })
pbind("shift+j", "pane.move", { direction = "down" })
pbind("shift+k", "pane.move", { direction = "up" })
pbind("shift+l", "pane.move", { direction = "right" })

pbind("ctrl+r", "pane.rename") -- rename_pane
pbind("shift+q", "pane.close") -- close_pane
pbind({ "z", "ctrl+z" }, "pane.zoom") -- zoom

-- resize_mode: prefix+shift+r で入り、hjkl でリサイズ、Esc/Enter で抜ける
rex.mode("resize", { exclusive = true })
pbind("shift+r", "client.mode.enter", { name = "resize" })
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	rex.bind("resize/" .. key, "pane.resize", { direction = dir })
	rex.bind("resize/shift+" .. key, "pane.resize", { direction = dir, amount = 15 })
end
rex.bind("resize/[Equal]", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")

local function check(result, err)
	if err ~= nil then
		error(err, 0)
	end
	return result
end

-- copy_mode
-- フルスクリーン表示のClaude Codeは会話をスクロールバックに残さないので、コピーモードに入る前に
-- トランスクリプト表示（ctrl+o）から会話全体をスクロールバックに書き出す（[）
-- コピーモードを抜けると、leave-transcript.luaがトランスクリプト表示も抜ける
---@return boolean 書き出したトランスクリプト表示になっているか
local function dump_claude_transcript(ctx)
	local function call(method, args)
		return check(rex.call("block.method", {
			session_id = ctx.session_id,
			block_id = ctx.block_id,
			method = method,
			args = args or {},
		}))
	end
	---@param number integer DECのプライベートモードの番号
	local function mode_set(number)
		for _, m in ipairs(call("modes").modes or {}) do
			if m.number == number then
				return m.set
			end
		end
		return false
	end
	local ALT_SCREEN = 1049
	-- Claude Codeは、入力欄が使える間だけカーソルを表示する
	-- （トランスクリプト表示や確認ダイアログでは隠れる）
	local CURSOR_VISIBLE = 25
	-- Claude Codeから開いたNeovimなどのエディターは有効にするが、Claude Code自身は使わない
	-- （エディターを開いている間も、フォアグラウンドのプロセスはclaudeのまま）
	local APP_CURSOR_KEYS = 1

	---@return boolean 2秒以内にモードがオフになったか
	local function wait_until_off(number)
		for _ = 1, 40 do
			if not mode_set(number) then
				return true
			end
			rex.exec({ "/bin/sleep", "0.05" })
		end
		return false
	end

	local proc = call("process").foreground
	if proc == nil or proc.name ~= "claude" then
		return false
	end
	-- 代替スクリーンを使っていなければ、会話はすでにスクロールバックにある
	-- （カーソルが隠れていれば書き出し済みのトランスクリプト表示、そうでなければ従来表示）
	if not mode_set(ALT_SCREEN) then
		return not mode_set(CURSOR_VISIBLE)
	end
	if mode_set(APP_CURSOR_KEYS) or not mode_set(CURSOR_VISIBLE) then
		return false
	end
	call("write", { data = "\15" }) -- ctrl+o
	-- 切り替わらなかったときは、入力欄に[を入力してしまわないようにやめる
	if not wait_until_off(CURSOR_VISIBLE) then
		return false
	end
	call("write", { data = "[" })
	local dumped = wait_until_off(ALT_SCREEN)
	rex.exec({ "/bin/sleep", "0.2" }) -- 書き出しが終わるのを待つ
	return dumped
end

rex.action({
	name = "copy_mode",
	title = "Enter Copy Mode (Dump Claude Code Transcript)",
	run = function(ctx, _)
		local ok, dumped = pcall(dump_claude_transcript, ctx) -- 書き出しに失敗しても、コピーモードには入る
		if ok and dumped and ctx.client_id ~= nil then
			-- アクションは30秒で打ち切られるので、コピーモードを抜けるのを待つ処理は別のプロセスに任せる
			rex.exec.start({
				"/opt/homebrew/bin/rex", -- サーバーのPATHにはHomebrewが含まれない
				"do",
				os.getenv("HOME") .. "/.config/rex/leave-transcript.lua",
				"client_id=" .. ctx.client_id,
				"session_id=" .. ctx.session_id,
				"block_id=" .. ctx.block_id,
			}, { detach = true })
		end
		rex.client.queue("pane.copy_mode.enter")
	end,
})
pbind("ctrl+f", "copy_mode")

------------------------------------------------------------------------------
-- タブ
------------------------------------------------------------------------------

pbind("r", "client.tab.rename") -- rename_tab
pbind("ctrl+n", "client.tab.next") -- next_tab
pbind("ctrl+p", "client.tab.previous") -- previous_tab

-- move-tab-next / move-tab-prev
pbind("shift+n", "client.tab.move", { direction = "forward" })
pbind("shift+p", "client.tab.move", { direction = "backward" })

-- tab-1..7
for i = 1, 7 do
	pbind(tostring(i), "client.tab.goto", { index = i })
end

-- tab-right-3..1（8/9/0 は右端から数える）
-- client.tab.goto の負の index は -1（最後のタブ）しか効かないので、タブ数から位置を計算する
rex.action({
	name = "tab_goto_from_right",
	title = "Go to Tab from Right",
	args = { n = "integer" },
	run = function(_, args)
		local view, err = rex.session.view({})
		if err ~= nil then
			error(err, 0)
		end
		local count = #(view.windows or {})
		if count == 0 then
			return
		end
		-- タブの表示はクライアントが持っているので、切り替えはクライアント自身のアクションに任せる
		rex.client.queue("client.tab.goto", { index = math.max(count + 1 - args.n, 1) })
	end,
})

for key, n in pairs({ ["8"] = 3, ["9"] = 2, ["0"] = 1 }) do
	pbind(key, "tab_goto_from_right", { n = n })
end

-- break-pane: 現在のペインを、今いるタブのすぐ右の新しいタブとして独立させる (prefix+!)
-- pane.move_to_new_tab は末尾にタブを作るので、仮のペインでタブを作って位置を決めてから入れ替える
rex.action({
	name = "break_pane_right",
	title = "Move Pane to New Tab (Right of Current)",
	run = function(_, _)
		local view = check(rex.session.view({}))
		local windows = view.windows or {}
		local cur
		for i, w in ipairs(windows) do
			if w.window_id == view.active_window_id then
				cur = i
			end
		end
		if cur == nil then
			return
		end
		local count = 0
		for _, layer in ipairs(windows[cur].layers or {}) do
			count = count + #(layer.blocks or {})
		end
		if count < 2 then
			return
		end
		local block_id = windows[cur].focused_block_id

		local nw = check(rex.session.new_window({
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = { command = { "sleep", "60" } },
			}),
			focus = false,
		}))
		local placeholder = nw.block_ids[1]
		local ok, err = pcall(function()
			local args = { window_id = nw.window_id }
			if windows[cur + 1] then
				args.before_window_id = windows[cur + 1].window_id
			end
			check(rex.session.move_window(args))
			check(rex.session.move_block({ block_id = block_id, anchor_block_id = placeholder }))
		end)
		-- 成功時は仮のペインだけ、失敗時は作ったタブごと閉じる
		rex.call("block.close", { session_id = view.session_id, block_id = placeholder })
		if not ok then
			error(err, 0)
		end
	end,
})

pbind("shift+1", "break_pane_right")

-- new_tab (workspace-tools.new-tab): 今いるタブの右（prefix+c） / 左（prefix+shift+c）に新しいタブを作る
-- 新しいシェルは現在のペインの作業ディレクトリーで開く
-- @param side "right"|"left"
local function new_tab_beside(side)
	return function(_, _)
		local view = check(rex.session.view({}))
		local windows = view.windows or {}
		local cur
		for i, w in ipairs(windows) do
			if w.window_id == view.active_window_id then
				cur = i
			end
		end
		if cur == nil then
			rex.client.queue("client.tab.new", {})
			return
		end

		local options = {}
		local proc = rex.call("block.method", {
			session_id = view.session_id,
			block_id = windows[cur].focused_block_id,
			method = "process",
		})
		local cwd = proc and proc.foreground and proc.foreground.cwd
		if cwd ~= nil and cwd ~= "" then
			options.cwd = cwd
		end

		-- 表示はクライアントが持っているので、サーバー側のアクティブも元のタブのままにしておく
		local nw = check(rex.session.new_window({
			layout = rex.layout.block({ flavor = "com.superlogical.terminal.shell", options = options }),
			focus = false,
		}))
		local index = side == "right" and cur + 1 or cur
		local args = { window_id = nw.window_id }
		if windows[index] then
			args.before_window_id = windows[index].window_id
		end
		check(rex.session.move_window(args))
	end
end

rex.action({ name = "new_tab_right", title = "New Tab (Right of Current)", run = new_tab_beside("right") })
rex.action({ name = "new_tab_left", title = "New Tab (Left of Current)", run = new_tab_beside("left") })

pbind("c", "new_tab_right")
pbind("shift+c", "new_tab_left")

-- join-tab-prev / join-tab-next (prefix+< / prefix+>)
-- 現在のペインを隣のタブ（端では反対端）の選択中ペインの右に移す。フォーカスも移る
---@param step integer 1 なら次のタブ、-1 なら前のタブ
local function join_tab(step)
	return function(_, _)
		local view, err = rex.session.view({})
		if err ~= nil then
			error(err, 0)
		end
		local windows = view.windows or {}
		local n = #windows
		if n < 2 then
			return
		end
		local cur
		for i, w in ipairs(windows) do
			if w.window_id == view.active_window_id then
				cur = i
			end
		end
		if cur == nil then
			return
		end
		local target = windows[(cur - 1 + step) % n + 1]
		local _, merr = rex.session.move_block({
			block_id = windows[cur].focused_block_id,
			anchor_block_id = target.focused_block_id,
			direction = "horizontal",
			side = "after",
		})
		if merr ~= nil then
			error(merr, 0)
		end
	end
end

rex.action({ name = "join_tab_next", title = "Join Pane to Next Tab", run = join_tab(1) })
rex.action({ name = "join_tab_previous", title = "Join Pane to Previous Tab", run = join_tab(-1) })

pbind({ "shift+[Comma]", "ctrl+shift+[Comma]" }, "join_tab_previous")
pbind({ "shift+[Period]", "ctrl+shift+[Period]" }, "join_tab_next")

-- last_pane (prefix+ctrl+s): 直前に選択していたペインに戻る。押すたびに直前の 2 つを往復する
-- 別のタブや別のセッションのペインなら、タブやセッションごと切り替える
-- 履歴は常駐している .bin/rex-tab-history が新しい順に「セッション ID 空白 ペイン ID」で記録する
local PANE_HISTORY = os.getenv("HOME") .. "/.local/state/rex-tab-history/history"

---@return table|nil ペインを含むタブ
local function find_window(view, block_id)
	for _, w in ipairs(view and view.windows or {}) do
		for _, layer in ipairs(w.layers or {}) do
			for _, b in ipairs(layer.blocks or {}) do
				if b.block_id == block_id then
					return w
				end
			end
		end
	end
end

rex.action({
	name = "last_pane",
	title = "Go to Last Pane (Any Tab or Session)",
	run = function(_, _)
		local cur = check(rex.session.view({}))
		local cur_block
		for _, w in ipairs(cur.windows or {}) do
			if w.window_id == cur.active_window_id then
				cur_block = w.focused_block_id
			end
		end

		local file = io.open(PANE_HISTORY, "r")
		if file == nil then
			error(
				"ペインの履歴がありません（rex-tab-history が動いていない可能性があります）",
				0
			)
		end
		local entries = {}
		for line in file:lines() do
			local session_id, block_id = line:match("^(%S+) (%S+)$")
			if session_id ~= nil then
				entries[#entries + 1] = { session_id = session_id, block_id = block_id }
			end
		end
		file:close()

		for _, e in ipairs(entries) do
			-- 閉じられたペインやセッションは飛ばす
			local w = e.block_id ~= cur_block
				and find_window(rex.call("session.view", { session_id = e.session_id }), e.block_id)
			if w then
				-- タブごとの選択中のペインとズームは Rex が覚えているので、同じペインならタブの切り替えだけでよい
				-- Rex はフォーカス移動でズームを解除するので、ズーム中なら移動先のペインをズームし直す
				if w.focused_block_id ~= e.block_id then
					check(rex.call("session.focus_block", e))
					if w.tiled_zoomed_block_id ~= nil then
						check(rex.call("session.zoom_block", {
							session_id = e.session_id,
							block_id = e.block_id,
							zoom = true,
						}))
					end
				end
				if w.window_id ~= cur.active_window_id then
					-- 表示の切り替えはクライアント自身のアクションに任せる
					rex.client.queue("session.select", { session_id = e.session_id, window_id = w.window_id })
				end
				return
			end
		end
	end,
})
pbind("ctrl+s", "last_pane")

------------------------------------------------------------------------------
-- エージェント・UI・その他
------------------------------------------------------------------------------

-- jump-blocked → エージェントの状態一覧
pbind("ctrl+a", "pane.view_activity")
pbind("ctrl+[Period]", "client.sidebar.activity.toggle") -- toggle_sidebar
pbind("shift+e", "client.config.reload") -- reload_config
