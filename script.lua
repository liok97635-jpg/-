local P, RS, L, RSt, UIS, TS, SG = game:GetService("Players"), game:GetService("RunService"), game:GetService("Lighting"), game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("TweenService"), game:GetService("StarterGui")
local lp = P.LocalPlayer
local godOn, ohOn, statOn, brightOn, espOn, boostOn, vis = false, false, true, false, false, false, true
local range, dmgVal, lastAtk, lastStat, lastEsp, lastLight = 35, 9e8, 0, 0, 0, 0
local remotes, bbs, savedL = {}, {}, nil
local cGod, cHp, cOh, cInp, cStat, cLight, cBoost, cEsp, tEsp

local kwStat = {"stamina","stam","energy","sp","sanity","hp","health","regen"}
local kwDmg = {"damage","dmg","attack","atk","power","strength","str","chop","cut","mine","mining","dig","gather","harvest","axe","pickaxe"}
local kwRng = {"range","reach","distance","attackrange","hitrange","radius","maxdist"}
local kwRem = {"attack","hit","damage","dmg","slash","swing","punch","melee","combat","chop","cut","mine","dig","gather","harvest","break","resource","node","tree","ore"}
local kwRes = {"tree","wood","log","trunk","stump","bush","ore","iron","rock","stone","metal","coal","gold","copper","silver","crystal","node","vein","ต้นไม้","ไม้","เหล็ก","แร่","หิน"}
local kwEx = {"ladder","stair","stairs","step","steps","ramp","bridge","platform","บันได","ทางขึ้น","ทางลง","rabbit","wolf","deer","bear","boar","fox","bird","fish","animal","creature","monster","mob","enemy","npc","boss","กระต่าย","หมาป่า","กวาง","หมี","หมูป่า","มอน"}

local function hasKw(s, t) s = string.lower(s or "") for _, k in ipairs(t) do if string.find(s, k, 1, true) then return true end end return false end
local function parts() local c = lp.Character if not c or not c.Parent then return end return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid") end
local function notify(t, x) pcall(function() SG:SetCore("SendNotification", {Title = tostring(t), Text = tostring(x), Duration = 2.2}) end) end

local function scanRem()
	remotes = {}
	local seen = {}
	for _, d in ipairs({RSt, lp.Character}) do
		if d then for _, r in ipairs(d:GetDescendants()) do if r:IsA("RemoteEvent") and not seen[r] and hasKw(r.Name, kwRem) then seen[r] = true table.insert(remotes, r) end end end
	end
end

local function boostGear()
	local c = lp.Character
	local bp = lp:FindFirstChildOfClass("Backpack")
	for _, ct in ipairs({c, bp}) do
		if ct then
			for _, v in ipairs(ct:GetDescendants()) do
				if v:IsA("NumberValue") or v:IsA("IntValue") then
					if hasKw(v.Name, kwDmg) and not string.find(string.lower(v.Name), "take", 1, true) and v.Value < dmgVal then pcall(function() v.Value = dmgVal end)
					elseif hasKw(v.Name, kwRng) and v.Value < range then pcall(function() v.Value = range end) end
				end
			end
			for k, val in pairs(ct:GetAttributes()) do
				if typeof(val) == "number" then
					if hasKw(k, kwDmg) and val < dmgVal then pcall(function() ct:SetAttribute(k, dmgVal) end)
					elseif hasKw(k, kwRng) and val < range then pcall(function() ct:SetAttribute(k, range) end) end
				end
			end
		end
	end
end

local function hitNow()
	if not ohOn or os.clock() - lastAtk < 0.16 then return end
	lastAtk = os.clock()
	local c, r = parts() if not c or not r then return end
	if #remotes == 0 then scanRem() end
	local p = OverlapParams.new() p.FilterDescendantsInstances = {c} p.FilterType = Enum.RaycastFilterType.Exclude
	local rad = math.max(range, 10)
	local seen = {}
	local origins = {r.Position, r.Position + r.CFrame.LookVector * (range * 0.45)}
	local tool = c:FindFirstChildWhichIsA("Tool")
	local hdl = tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart", true))
	if hdl and hdl:IsA("BasePart") then table.insert(origins, hdl.Position) end
	for _, cen in ipairs(origins) do
		for _, pt in ipairs(workspace:GetPartBoundsInRadius(cen, rad, p)) do
			local m = pt:FindFirstAncestorOfClass("Model")
			if m and m ~= workspace and not seen[m] and not P:GetPlayerFromCharacter(m) then
				seen[m] = true
				local hp = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or pt
				if hp and (hp.Position - r.Position).Magnitude <= rad then
					local hum = m:FindFirstChildOfClass("Humanoid")
					if hum or hasKw(m.Name, kwRes) or (m.Parent and hasKw(m.Parent.Name, kwRes)) or m:GetAttribute("HP") or m:GetAttribute("Health") then
						pcall(function() if hum then hum.Health = 0 end m:SetAttribute("HP", 0) m:SetAttribute("Health", 0) m:SetAttribute("Durability", 0) end)
						for 
