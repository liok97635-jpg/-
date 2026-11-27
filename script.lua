local P, RS, L, RSt, UIS, TS, SG =
	game:GetService("Players"),
	game:GetService("RunService"),
	game:GetService("Lighting"),
	game:GetService("ReplicatedStorage"),
	game:GetService("UserInputService"),
	game:GetService("TweenService"),
	game:GetService("StarterGui")

local lp = P.LocalPlayer
local playerGui = lp:WaitForChild("PlayerGui")

-- สถานะเริ่มต้นของฟีเจอร์ต่างๆ
local godOn, ohOn, statOn, brightOn, espOn, boostOn, vis = false, false, true, false, false, false, true
local range, dmgVal, lastAtk, lastStat, lastEsp, lastLight = 35, 9e8, 0, 0, 0, 0
local remotes, bbs, savedL = {}, {}, nil

local kwStat = {"stamina","stam","energy","sp","sanity","hp","health","regen"}
local kwDmg = {"damage","dmg","attack","atk","power","strength","str","chop","cut","mine","mining","dig","gather","harvest","axe","pickaxe"}
local kwRng = {"range","reach","distance","attackrange","hitrange","radius","maxdist"}
local kwRem = {"attack","hit","damage","dmg","slash","swing","punch","melee","combat","chop","cut","mine","dig","gather","harvest","break","resource","node","tree","ore"}
local kwRes = {"tree","wood","log","trunk","stump","bush","ore","iron","rock","stone","metal","coal","gold","copper","silver","crystal","node","vein","ต้นไม้","ไม้","เหล็ก","แร่","หิน"}
local kwEx = {"ladder","stair","stairs","step","steps","ramp","bridge","platform","บันได","ทางขึ้น","ทางลง","rabbit","wolf","deer","bear","boar","fox","bird","fish","animal","creature","monster","mob","enemy","npc","boss","กระต่าย","หมาป่า","กวาง","หมี","หมูป่า","มอน"}

local function hasKw(s, t)
	s = string.lower(s or "")
	for _, k in ipairs(t) do
		if string.find(s, k, 1, true) then
			return true
		end
	end
	return false
end

local function parts()
	local c = lp.Character
	if not c or not c.Parent then return end
	return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

local function notify(t, x)
	pcall(function()
		SG:SetCore("SendNotification", {
			Title = tostring(t),
			Text = tostring(x),
			Duration = 2.2
		})
	end)
end

local function scanRem()
	remotes = {}
	local seen = {}
	for _, d in ipairs({RSt, lp.Character}) do
		if d then
			for _, r in ipairs(d:GetDescendants()) do
				if r:IsA("RemoteEvent") and not seen[r] and hasKw(r.Name, kwRem) then
					seen[r] = true
					table.insert(remotes, r)
				end
			end
		end
	end
end

local function boostGear()
	local c = lp.Character
	local bp = lp:FindFirstChildOfClass("Backpack")
	for _, ct in ipairs({c, bp}) do
		if ct then
			for _, v in ipairs(ct:GetDescendants()) do
				if v:IsA("NumberValue") or v:IsA("IntValue") then
					if hasKw(v.Name, kwDmg) and not string.find(string.lower(v.Name), "take", 1, true) and v.Value < dmgVal then
						pcall(function() v.Value = dmgVal end)
					elseif hasKw(v.Name, kwRng) and v.Value < range then
						pcall(function() v.Value = range end)
					end
				end
			end
			for k, val in pairs(ct:GetAttributes()) do
				if typeof(val) == "number" then
					if hasKw(k, kwDmg) and val < dmgVal then
						pcall(function() ct:SetAttribute(k, dmgVal) end)
					elseif hasKw(k, kwRng) and val < range then
						pcall(function() ct:SetAttribute(k, range) end)
					end
				end
			end
		end
	end
end

local function hitNow()
	if not ohOn or os.clock() - lastAtk < 0.16 then return end
	lastAtk = os.clock()
	local c, r = parts()
	if not c or not r then return end
	if #remotes == 0 then scanRem() end

	local p = OverlapParams.new()
	p.FilterDescendantsInstances = {c}
	p.FilterType = Enum.RaycastFilterType.Exclude

	local rad = math.max(range, 10)
	local seen = {}
	local origins = {r.Position, r.Position + r.CFrame.LookVector * (range * 0.45)}
	local tool = c:FindFirstChildWhichIsA("Tool")
	local hdl = tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true))
	if hdl and hdl:IsA("BasePart") then
		table.insert(origins, hdl.Position)
	end

	for _, cen in ipairs(origins) do
		for _, pt in ipairs(workspace:GetPartBoundsInRadius(cen, rad, p)) do
			local m = pt:FindFirstAncestorOfClass("Model")
			if m and m ~= workspace and not seen[m] and not P:GetPlayerFromCharacter(m) then
				seen[m] = true
				local hp = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or pt
				if hp and (hp.Position - r.Position).Magnitude <= rad then
					local hum = m:FindFirstChildOfClass("Humanoid")
					local isTarget = hum or hasKw(m.Name, kwRes) or (m.Parent and hasKw(m.Parent.Name, kwRes)) or m:GetAttribute("HP") or m:GetAttribute("Health")
					if isTarget and not hasKw(m.Name, kwEx) then
						pcall(function()
							if hum then hum.Health = 0 end
							m:SetAttribute("HP", 0)
							m:SetAttribute("Health", 0)
							m:SetAttribute("Durability", 0)
						end)
						for _, rem in ipairs(remotes) do
							pcall(function()
								rem:FireServer(m, hp)
							end)
						end
					end
				end
			end
		end
	end
end

local function keepStats()
	if not statOn or os.clock() - lastStat < 0.2 then return end
	lastStat = os.clock()
	local _, _, hum = parts()
	if not hum then return end
	pcall(function()
		if godOn then
			hum.Health = hum.MaxHealth
		end
		for _, v in ipairs(lp:GetDescendants()) do
			if (v:IsA("NumberValue") or v:IsA("IntValue")) and hasKw(v.Name, kwStat) then
				if v.Parent and string.find(string.lower(v.Parent.Name), "max") then
					continue
				end
				if v.Value < 100 then
					v.Value = 100
				end
			end
		end
	end)
end

local function updateBright()
	if not brightOn or os.clock() - lastLight < 0.5 then return end
	lastLight = os.clock()
	pcall(function()
		if not savedL then
			savedL = {
				Brightness = L.Brightness,
				ClockTime = L.ClockTime,
				GlobalShadows = L.GlobalShadows
			}
		end
		L.Brightness = 2
		L.ClockTime = 14
		L.GlobalShadows = false
	end)
end

local function restoreBright()
	if savedL then
		pcall(function()
			L.Brightness = savedL.Brightness
			L.ClockTime = savedL.ClockTime
			L.GlobalShadows = savedL.GlobalShadows
		end)
		savedL = nil
	end
end

local function clearEsp()
	for _, bb in pairs(bbs) do
		pcall(function()
			if bb and bb.Parent then
				bb:Destroy()
			end
		end)
	end
	table.clear(bbs)
end

local function updateEsp()
	if not espOn or os.clock() - lastEsp < 1 then return end
	lastEsp = os.clock()
	local _, r = parts()
	if not r then return end

	for obj, bb in pairs(bbs) do
		if not obj or not obj.Parent or not bb or not bb.Parent then
			pcall(function() if bb then bb:Destroy() end end)
			bbs[obj] = nil
		end
	end

	for _, m in ipairs(workspace:GetDescendants()) do
		if m:IsA("Model") and m ~= lp.Character and not P:GetPlayerFromCharacter(m) and not bbs[m] then
			if hasKw(m.Name, kwRes) and not hasKw(m.Name, kwEx) then
				local anchor = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
				if anchor and (anchor.Position - r.Position).Magnitude <= 180 then
					local bb = Instance.new("BillboardGui")
					bb.Name = "TheseusEspTag"
					bb.Size = UDim2.fromOffset(110, 22)
					bb.StudsOffset = Vector3.new(0, 2.5, 0)
					bb.AlwaysOnTop = true
					bb.Parent = anchor

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 0.35
					lbl.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
					lbl.TextColor3 = Color3.fromRGB(120, 255, 160)
					lbl.TextSize = 11
					lbl.Font = Enum.Font.GothamBold
					lbl.Text = m.Name
					lbl.Parent = bb

					bbs[m] = bb
				end
			end
		end
	end
end

-- ล้าง UI เก่าก่อนสร้างใหม่ กันปุ่มซ้อน
for _, old in ipairs(playerGui:GetChildren()) do
	if old.Name == "TheseusHubFullUI" or old.Name == "DeltaSurvivalQuickUI" then
		old:Destroy()
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "TheseusHubFullUI"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local toggleHubBtn = Instance.new("TextButton")
toggleHubBtn.Size = UDim2.fromOffset(128, 36)
toggleHubBtn.Position = UDim2.new(0.02, 0, 0.16, 0)
toggleHubBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
toggleHubBtn.TextColor3 = Color3.fromRGB(255, 215, 90)
toggleHubBtn.TextSize = 12
toggleHubBtn.Font = Enum.Font.GothamBold
toggleHubBtn.Text = "THESEUS [เปิด/พับ]"
toggleHubBtn.Parent = gui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(186, 232)
panel.Position = UDim2.new(0.02, 0, 0.24, 0)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
panel.BorderSizePixel = 0
panel.Visible = vis
panel.Parent = gui

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Parent = panel

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 8)
pad.Parent = panel

local function makeBtn(textInit, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(168, 30)
	b.BackgroundColor3 = Color3.fromRGB(34, 34, 42)
	b.TextColor3 = Color3.fromRGB(245, 245, 250)
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.Text = textInit
	b.Parent = panel
	b.MouseButton1Click:Connect(function()
		onClick(b)
	end)
	return b
end

toggleHubBtn.MouseButton1Click:Connect(function()
	vis = not vis
	panel.Visible = vis
end)

makeBtn("AutoHit: OFF", function(b)
	ohOn = not ohOn
	if ohOn then
		scanRem()
		if boostOn then boostGear() end
	end
	b.Text = ohOn and "AutoHit: ON" or "AutoHit: OFF"
	b.BackgroundColor3 = ohOn and Color3.fromRGB(38, 110, 62) or Color3.fromRGB(34, 34, 42)
	notify("Theseus", b.Text)
end)

makeBtn("God Mode: OFF", function(b)
	godOn = not godOn
	b.Text = godOn and "God Mode: ON" or "God Mode: OFF"
	b.BackgroundColor3 = godOn and Color3.fromRGB(38, 90, 130) or Color3.fromRGB(34, 34, 42)
	notify("Theseus", b.Text)
end)

makeBtn("Stat Lock: ON", function(b)
	statOn = not statOn
	b.Text = statOn and "Stat Lock: ON" or "Stat Lock: OFF"
	b.BackgroundColor3 = statOn and Color3.fromRGB(38, 90, 130) or Color3.fromRGB(55, 35, 35)
	notify("Theseus", b.Text)
end)

makeBtn("Boost Gear: OFF", function(b)
	boostOn = not boostOn
	if boostOn then
		boostGear()
		scanRem()
	end
	b.Text = boostOn and "Boost Gear: ON" or "Boost Gear: OFF"
	b.BackgroundColor3 = boostOn and Color3.fromRGB(120, 85, 30) or Color3.fromRGB(34, 34, 42)
	notify("Theseus", b.Text)
end)

makeBtn("ESP / Bright: OFF", function(b)
	espOn = not espOn
	brightOn = espOn
	if not espOn then
		clearEsp()
		restoreBright()
	end
	b.Text = espOn and "ESP / Bright: ON" or "ESP / Bright: OFF"
	b.BackgroundColor3 = espOn and Color3.fromRGB(90, 55, 130) or Color3.fromRGB(34, 34, 42)
	notify("Theseus", b.Text)
end)

RS.RenderStepped:Connect(function()
	keepStats()
	hitNow()
	updateBright()
	updateEsp()
end)

notify("Theseus Hub", "Full script ready")
