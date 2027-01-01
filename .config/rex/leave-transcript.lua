---@diagnostic disable: undefined-global

-- Escやyなどでコピーモードを抜けたら、Claude Codeのトランスクリプト表示も抜ける（init.luaのcopy_modeから起動する）
-- コピーモード中はRex標準のキーが優先され、終了を知らせるイベントもないので、定期的に問い合わせる
-- NOTE: クライアントのアクションは、block_idを渡しても選択中のペインに対して動く。別のペインに入力しないように、
--       Escはpane.send_keyではなく、元のペインに直接書き込む

local args = rex.args

---@return boolean|nil コピーモード中か。クライアントに問い合わせられなければnil
local function in_copy_mode()
	-- pane.send_keyは、コピーモード中は何もせずに失敗する。成功しても何も入力されないように、CapsLockを送る
	-- （pane.copy_mode.*で問い合わせると、12jなどの入力途中の回数が消えてしまう）
	local _, err = rex.call("client.perform", {
		client_id = args.client_id,
		action = "pane.send_key",
		args = { key = "[CapsLock]" },
	})
	if err == nil then
		return false
	end
	if tostring(err):find("isn't available", 1, true) then
		return true
	end
	return nil
end

---@param expected boolean
---@param limit integer|nil 問い合わせる回数の上限
local function wait_for(expected, limit)
	local n = 0
	while limit == nil or n < limit do
		local state = in_copy_mode()
		if state == nil then
			return false
		end
		if state == expected then
			return true
		end
		n = n + 1
		rex.sleep(0.2)
	end
	return false
end

local function check(result, err)
	if err ~= nil then
		error(err, 0)
	end
	return result
end

local function call(method, method_args)
	return check(rex.call("block.method", {
		session_id = args.session_id,
		block_id = args.block_id,
		method = method,
		args = method_args or {},
	}))
end

-- Rexのサーバーから起動されるとセッションに接続していないので、ペインを操作する前に接続する
check(rex.call("session.attach", { session_id = args.session_id }))

-- コピーモードに入るのは、起動元のアクションが終わった後
if not wait_for(true, 10) or not wait_for(false) then
	return
end

-- 代替スクリーンに戻っていれば、すでにトランスクリプト表示を抜けている。入力欄にEscを送らないようにやめる
for _, m in ipairs(call("modes").modes) do
	if m.number == 1049 and not m.set then
		call("write", { data = "\27" }) -- Esc
	end
end
