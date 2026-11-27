local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local lp = Players.LocalPlayer
local godOn, statOn, brightOn, espOn, boostOn, vis = false, false, false, false, false, true
local lastStat, lastEsp = 0, 0
local bbs, savedL = {}, nil
local cGod, cHp, cStat, cBright, cBoost, cEsp

local kwStat = {"sanity","san","mind","stress","fear","stamina","stam","energy","hunger","food","thirst","water","warm","temp","regen"}
local kwEx = {"ladder","stair","stairs","step","steps","ramp","bridge","platform","บันได","ทางขึ้น","ทางลง","merchant","shop","trader","villager","npc","quest","ร้านค้า","พ่อค้า","sky","cloud","baseplate","spawn","lobby"}

local function hasKw(s, t)
	s = string.lower(s or "")
	for _, k in ipairs(t) do
		if string.find(s, k, 1, true) then return true end
	end
	return false
end

local function charParts()
	local c = lp.Character
	if not c or not c.Parent then return end
	return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

local function notify(t, x)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title = tostring(t), Text = tostring(x), Duration = 2.2})
	end)
end

local function setGod(s)
	godOn = s
	if cGod then cGod:Disconnect() cGod = nil end
	if cHp then cHp:Disconnect() cHp = nil end
	local _, _, h = charParts()
	if s and h then
		pcall(function() h.MaxHealth = 1e6 h.Health = 1e6 end)
		cHp = h.HealthChanged:Connect(function()
			if godOn and h.Parent and h.Health < h.MaxHealth then
				pcall(function() h.Health = h.MaxHealth end)
			end
		end)
		cGod = RunService.Heartbeat:Connect(function()
			local _, _, ch = charParts()
			if godOn and ch and ch.Health < ch.MaxHealth then
				pcall(function() ch.MaxHealth = 1e6 ch.Health = 1e6 end)
			end
		end)
	elseif h and h.MaxHealth >= 1e6 then
		pcall(function() h.MaxHealth = 100 h.Health = 100 end)
	end
end

local function refill(ct)
	if not ct then return end
	for _, v in ipairs(ct:GetDescendants()) do
		if v:IsA("NumberValue") or v:IsA("IntValue") then
			local n = string.lower(v.Name)
			if hasKw(n, kwStat) and not string.find(n, "max", 1, true) then
				local targetVal = 100
				local maxObj = v.Parent and (v.Parent:FindFirstChild("Max"..v.Name) or v.Parent:FindFirstChild(v.Name.."Max") or v.Parent:FindFirstChild("MaxSanity"))
				if maxObj and (maxObj:IsA("NumberValue") or maxObj:IsA("IntValue")) and maxObj.Value > 0 then
					targetVal = maxObj.Value
				end
				if v.Value < targetVal then
					pcall(function() v.Value = targetVal end)
				end
			end
		end
	end
	for k, val in pairs(ct:GetAttributes()) do
		local kl = string.lower(k)
		if typeof(val) == "number" and hasKw(kl, kwStat) and not string.find(kl, "max", 1, true) then
			local maxAttr = ct:GetAttribute("Max"..k) or ct:GetAttribute(k.."Max") or ct:GetAttribute("MaxSanity")
			local targetVal = (typeof(maxAttr) == "number" and maxAttr > 0) and maxAttr or 100
			if val < targetVal then
				pcall(function() ct:SetAttribute(k, targetVal) end)
			end
		end
	end
end

local function setStats(s)
	statOn = s
	if cStat then cStat:Disconnect() cStat = nil end
	if s then
		local c = charParts()
		refill(lp)
		refill(c)
		cStat = RunService.Heartbeat:Connect(function()
			if statOn and os.clock() - lastStat >= 0.25 then
				lastStat = os.clock()
				local ch = charParts()
				refill(lp)
				refill(ch)
			end
		end)
	end
end

local function setBright(s)
	brightOn = s
	if cBright then cBright:Disconnect() cBright = nil end
	if s then
		if not savedL then
			savedL = {Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient}
		end
		pcall(function()
			Lighting.Brightness = 2.4
			Lighting.ClockTime = 14
			Lighting.FogEnd = 1e5
			Lighting.GlobalShadows = false
			Lighting.Ambient = Color3.fromRGB(185,185,185)
			Lighting.OutdoorAmbient = Color3.fromRGB(185,185,185)
		end)
		cBright = Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
			if brightOn and math.abs(Lighting.ClockTime - 14) > 0.2 then
				pcall(function() Lighting.ClockTime = 14 Lighting.Brightness = 2.4 Lighting.FogEnd = 1e5 end)
			end
		end)
	elseif savedL then
		pcall(function()
			Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = unpack(savedL)
		end)
		savedL = nil
	end
end

local function isEx(o)
	local cur = o
	while cur and cur ~= workspace do
		if hasKw(cur.Name, kwEx) then return true end
		cur = cur.Parent
	end
	return false
end

local function clearEsp()
	for _, e in ipairs(bbs) do
		if e.g and e.g.Parent then pcall(function() e.g:Destroy() end) end
	end
	bbs = {}
end

local function buildEsp()
	clearEsp()
	if not espOn then return end
	local c, r = charParts()
	if not r then return end
	local placed = {}
	for _, o in ipairs(workspace:GetDescendants()) do
		if (o:IsA("ProximityPrompt") or o:IsA("ClickDetector")) and not (c and o:IsDescendantOf(c)) and not isEx(o) then
			if o:IsA("ProximityPrompt") and (not o.Enabled or hasKw(o.ActionText.." "..o.ObjectText, kwEx)) then continue end
			local par = o.Parent
			local ad = par and (par:IsA("BasePart") and par or (par:IsA("Attachment") and par.Parent and par.Parent:IsA("BasePart") and par.Parent) or (par:IsA("Model") and (par.PrimaryPart or par:FindFirstChildWhichIsA("BasePart", true))))
			if ad and (ad.Position - r.Position).Magnitude <= 800 then
				local dup = false
				for _, op in ipairs(placed) do
					if (op - ad.Position).Magnitude <= 4 then dup = true break end
				end
				if not dup then
					table.insert(placed, ad.Position)
					local title = (o:IsA("ProximityPrompt") and (o.ObjectText ~= "" and o.ObjectText or o.ActionText) ~= "" and (o.ObjectText ~= "" and o.ObjectText or o.ActionText)) or ((ad.Parent and ad.Parent:IsA("Model") and ad.Parent.Name) or ad.Name)
					local bb = Instance.new("BillboardGui", ad)
					bb.Size = UDim2.new(0,175,0,38)
					bb.StudsOffset = Vector3.new(0,2.5,0)
					bb.AlwaysOnTop = true
					bb.MaxDistance = 800
					local tl = Instance.new("TextLabel", bb)
					tl.Size = UDim2.new(1,0,1,0)
					tl.BackgroundColor3 = Color3.fromRGB(18,22,30)
					tl.BackgroundTransparency = 0.25
					tl.TextColor3 = Color3.fromRGB(95,245,165)
					tl.TextStrokeTransparency = 0.25
					tl.Font = Enum.Font.GothamBold
					tl.TextSize = 11
					tl.TextWrapped = true
					tl.Text = title.."\n["..math.floor((ad.Position-r.Position).Magnitude).." ม.]"
					Instance.new("UICorner", tl).CornerRadius = UDim.new(0,7)
					local st = Instance.new("UIStroke", tl)
					st.Color = Color3.fromRGB(70,210,140)
					st.Thickness = 1
					table.insert(bbs, {g = bb, l = tl, a = ad, t = title})
				end
			end
		end
	end
end

local function setEsp(s)
	espOn = s
	if cEsp then cEsp:Disconnect() cEsp = nil end
	clearEsp()
	if s then
		buildEsp()
		cEsp = RunService.Heartbeat:Connect(function()
			if not espOn or os.clock() - lastEsp < 0.3 then return end
			lastEsp = os.clock()
			local _, r = charParts()
			if not r then return end
			for i = #bbs, 1, -1 do
				local it = bbs[i]
				if it.a and it.a.Parent and it.g and it.g.Parent then
					it.l.Text = it.t.."\n["..math.floor((it.a.Position-r.Position).Magnitude).." ม.]"
				else
					if it.g then it.g:Destroy() end
					table.remove(bbs, i)
				end
			end
		end)
	end
end

local function setBoost(s)
	boostOn = s
	if cBoost then cBoost:Disconnect() cBoost = nil end
	local _, _, h = charParts()
	if s then
		cBoost = RunService.Heartbeat:Connect(function()
			if not boostOn then return end
			local _, _, ch = charParts()
			if ch then
				if ch.WalkSpeed < 28 then pcall(function() ch.WalkSpeed = 30 end) end
				pcall(function() ch.UseJumpPower = true ch.JumpPower = 65 end)
			end
		end)
	elseif h then
		pcall(function() h.WalkSpeed = 16 h.JumpPower = 50 end)
	end
end

lp.CharacterAdded:Connect(function()
	task.wait(0.5)
	if godOn then setGod(true) end
	if statOn then setStats(true) end
	if brightOn then setBright(true) end
	if boostOn then setBoost(true) end
	if espOn then buildEsp() end
end)

local function buildUI()
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if pg:FindFirstChild("FluentSurvivalHubGui") then pg.FluentSurvivalHubGui:Destroy() end

	local gui = Instance.new("ScreenGui", pg)
	gui.Name = "FluentSurvivalHubGui"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local pill = Instance.new("TextButton", gui)
	pill.Size = UDim2.new(0,118,0,32)
	pill.Position = UDim2.new(0.5,-59,0.08,0)
	pill.BackgroundColor3 = Color3.fromRGB(22,24,30)
	pill.BackgroundTransparency = 0.15
	pill.TextColor3 = Color3.fromRGB(240,245,255)
	pill.Font = Enum.Font.GothamBold
	pill.TextSize = 11
	pill.Text = "● ซ่อนหน้าต่าง"
	pill.Active = true
	pill.Draggable = true
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1,0)
	local pSt = Instance.new("UIStroke", pill)
	pSt.Color = Color3.fromRGB(80,220,145)
	pSt.Thickness = 1.2

	local win = Instance.new("Frame", gui)
	win.Size = UDim2.new(0,330,0,320)
	win.Position = UDim2.new(0.5,-165,0.14,0)
	win.BackgroundColor3 = Color3.fromRGB(18,20,26)
	win.BackgroundTransparency = 0.16
	win.BorderSizePixel = 0
	win.Active = true
	win.Draggable = true
	Instance.new("UICorner", win).CornerRadius = UDim.new(0,14)
	local wSt = Instance.new("UIStroke", win)
	wSt.Color = Color3.fromRGB(95,105,125)
	wSt.Transparency = 0.45
	wSt.Thickness = 1.2

	local hdr = Instance.new("Frame", win)
	hdr.Size = UDim2.new(1,0,0,42)
	hdr.BackgroundColor3 = Color3.fromRGB(28,31,40)
	hdr.BackgroundTransparency = 0.35
	hdr.BorderSizePixel = 0
	Instance.new("UICorner", hdr).CornerRadius = UDim.new(0,14)

	local ttl = Instance.new("TextLabel", hdr)
	ttl.Size = UDim2.new(1,-80,1,0)
	ttl.Position = UDim2.new(0,14,0,0)
	ttl.BackgroundTransparency = 1
	ttl.TextXAlignment = Enum.TextXAlignment.Left
	ttl.TextColor3 = Color3.fromRGB(245,248,255)
	ttl.Font = Enum.Font.GothamBold
	ttl.TextSize = 13
	ttl.Text = "✦ ชุดเอาชีวิตรอด • มือถือโปร"

	local minB = Instance.new("TextButton", hdr)
	minB.Size = UDim2.new(0,28,0,26)
	minB.Position = UDim2.new(1,-36,0.5,-13)
	minB.BackgroundColor3 = Color3.fromRGB(45,49,62)
	minB.BackgroundTransparency = 0.2
	minB.TextColor3 = Color3.fromRGB(230,235,245)
	minB.Font = Enum.Font.GothamBold
	minB.TextSize = 13
	minB.Text = "—"
	Instance.new("UICorner", minB).CornerRadius = UDim.new(0,7)

	local sc = Instance.new("ScrollingFrame", win)
	sc.Size = UDim2.new(1,-16,1,-52)
	sc.Position = UDim2.new(0,8,0,46)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 3
	sc.ScrollBarImageColor3 = Color3.fromRGB(90,220,145)
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new(0,0,0,0)

	local lay = Instance.new("UIListLayout", sc)
	lay.Padding = UDim.new(0,8)
	lay.SortOrder = Enum.SortOrder.LayoutOrder

	local pad = Instance.new("UIPadding", sc)
	pad.PaddingBottom = UDim.new(0,10)
	pad.PaddingLeft = UDim.new(0,4)
	pad.PaddingRight = UDim.new(0,6)

	local ord = 0
	local function mkCard(h)
		ord += 1
		local c = Instance.new("Frame", sc)
		c.Size = UDim2.new(1,0,0,h)
		c.BackgroundColor3 = Color3.fromRGB(32,35,44)
		c.BackgroundTransparency = 0.25
		c.BorderSizePixel = 0
		c.LayoutOrder = ord
		Instance.new("UICorner", c).CornerRadius = UDim.new(0,10)
		local s = Instance.new("UIStroke", c)
		s.Color = Color3.fromRGB(85,92,110)
		s.Transparency = 0.55
		s.Thickness = 1
		return c
	end

	local function addSec(t)
		ord += 1
		local l = Instance.new("TextLabel", sc)
		l.Size = UDim2.new(1,0,0,24)
		l.BackgroundTransparency = 1
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = Color3.fromRGB(235,240,250)
		l.Font = Enum.Font.GothamBold
		l.TextSize = 13
		l.Text = t
		l.LayoutOrder = ord
	end

	local function addLbls(c, t, d, wOff)
		local tl = Instance.new("TextLabel", c)
		tl.Size = UDim2.new(1,wOff,0,20)
		tl.Position = UDim2.new(0,12,0,8)
		tl.BackgroundTransparency = 1
		tl.TextXAlignment = Enum.TextXAlignment.Left
		tl.TextColor3 = Color3.fromRGB(245,248,255)
		tl.Font = Enum.Font.GothamBold
		tl.TextSize = 12
		tl.Text = t

		local dl = Instance.new("TextLabel", c)
		dl.Size = UDim2.new(1,wOff,0,24)
		dl.Position = UDim2.new(0,12,0,28)
		dl.BackgroundTransparency = 1
		dl.TextXAlignment = Enum.TextXAlignment.Left
		dl.TextYAlignment = Enum.TextYAlignment.Top
		dl.TextWrapped = true
		dl.TextColor3 = Color3.fromRGB(165,175,195)
		dl.Font = Enum.Font.Gotham
		dl.TextSize = 10
		dl.Text = d
	end

	local function addTog(t, d, def, cb)
		local c = mkCard(56)
		addLbls(c, t, d, -76)
		local bg = Instance.new("TextButton", c)
		bg.Size = UDim2.new(0,46,0,24)
		bg.Position = UDim2.new(1,-58,0.5,-12)
		bg.BackgroundColor3 = def and Color3.fromRGB(65,215,125) or Color3.fromRGB(58,62,74)
		bg.Text = ""
		bg.AutoButtonColor = false
		Instance.new("UICorner", bg).CornerRadius = UDim.new(1,0)

		local kn = Instance.new("Frame", bg)
		kn.Size = UDim2.new(0,18,0,18)
		kn.Position = def and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)
		kn.BackgroundColor3 = Color3.new(1,1,1)
		kn.BorderSizePixel = 0
		Instance.new("UICorner", kn).CornerRadius = UDim.new(1,0)

		local st = def
		bg.MouseButton1Click:Connect(function()
			st = not st
			TweenService:Create(bg, TweenInfo.new(0.16), {BackgroundColor3 = st and Color3.fromRGB(65,215,125) or Color3.fromRGB(58,62,74)}):Play()
			TweenService:Create(kn, TweenInfo.new(0.16), {Position = st and UDim2.new(1,-21,0.5,-9) or UDim2.new(0,3,0.5,-9)}):Play()
			cb(st)
		end)
	end

	local function addAct(t, d, bt, cb)
		local c = mkCard(56)
		addLbls(c, t, d, -96)
		local b = Instance.new("TextButton", c)
		b.Size = UDim2.new(0,74,0,28)
		b.Position = UDim2.new(1,-84,0.5,-14)
		b.BackgroundColor3 = Color3.fromRGB(48,125,210)
		b.TextColor3 = Color3.new(1,1,1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.Text = bt
		Instance.new("UICorner", b).CornerRadius = UDim.new(0,7)
		b.MouseButton1Click:Connect(cb)
	end

	addSec("1. ระบบเอาชีวิตรอด")
	addTog("โหมดกันตายอัตโนมัติ", "ฟื้นฟูพลังชีวิตเต็มทันทีเมื่อได้รับความเสียหาย", false, function(v)
		setGod(v)
		notify("โหมดกันตาย", v and "เปิดโหมดกันตายแล้ว" or "ปิดโหมดกันตายแล้ว")
	end)
	addTog("ล็อกค่าสถานะทั้งหมด", "เติมค่าสติ/พลังกาย/ความหิวตามเพดานหรือ 100", false, function(v)
		setStats(v)
		notify("ล็อกค่าสถานะ", v and "เปิดล็อกค่าทั้งหมดแล้ว" or "ปิดการล็อกค่าแล้ว")
	end)

	addSec("2. ระบบมองทะลุ & สภาพแวดล้อม")
	addTog("มองชื่อ + ระยะห่างสิ่งของ", "แสดงป้ายชื่อและระยะจุดโต้ตอบ (ตัดบันไดและ NPC ออก)", false, function(v)
		setEsp(v)
		notify("มองชื่อสิ่งของ", v and "เปิดแสดงป้ายชื่อสิ่งของแล้ว" or "ปิดป้ายชื่อแล้ว")
	end)
	addTog("เพิ่มแสงสว่างเต็มที่", "ปรับแมพให้สว่างนิ่งไม่กระพริบทั้งตอนกลางคืนและในถ้ำ", false, function(v)
		setBright(v)
		notify("เพิ่มแสงสว่าง", v and "เปิดแสงสว่างนิ่งแล้ว" or "คืนค่าแสงปกติแล้ว")
	end)

	addSec("3. ระบบเคลื่อนที่ & เซิร์ฟเวอร์")
	addTog("วิ่งไว + กระโดดสูง", "เพิ่มความเร็วเคลื่อนที่แบบเบาเครื่องไม่ลอยขึ้นฟ้า", false, function(v)
		setBoost(v)
		notify("วิ่งไว + กระโดดสูง", v and "เปิดวิ่งไว + กระโดดสูงแล้ว" or "คืนค่าความเร็วปกติแล้ว")
	end)
	addAct("คัดลอกรหัสห้องเซิร์ฟเวอร์ (JobID)", "กดเพื่อคัดลอกรหัสห้องปัจจุบันลงคลิปบอร์ดทันที", "คัดลอก", function()
		local j = tostring(game.JobId ~= "" and game.JobId or game.PlaceId)
		if typeof(setclipboard) == "function" then
			pcall(function() setclipboard(j) end)
			notify("คัดลอกรหัสห้อง", "คัดลอกแล้ว: "..j)
		else
			notify("รหัสห้อง", j)
		end
	end)

	minB.MouseButton1Click:Connect(function()
		vis = false
		win.Visible = false
		pill.Text = "● เปิดเมนู"
		pSt.Color = Color3.fromRGB(120,130,150)
	end)

	pill.MouseButton1Click:Connect(function()
		vis = not vis
		win.Visible = vis
		pill.Text = vis and "● ซ่อนหน้าต่าง" or "● เปิดเมนู"
		pSt.Color = vis and Color3.fromRGB(80,220,145) or Color3.fromRGB(120,130,150)
	end)
end

buildUI()
notify("พร้อมใช้งาน", "อัปเดตตัวล็อกค่าสติและสถานะเรียบร้อยแล้ว")
