local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local VU = game:GetService("VirtualUser")
local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

getgenv().AutoBuyEgg = false
getgenv().AutoBuyGear = false
getgenv().AutoBuyRun = (getgenv().AutoBuyRun or 0) + 1
getgenv().AutoSuperBerry = false
getgenv().AutoSuperBerryRun = (getgenv().AutoSuperBerryRun or 0) + 1

if getgenv().DignoGui then pcall(function() getgenv().DignoGui:Destroy() end) end
if getgenv().DignoStopAll then pcall(function() getgenv().DignoStopAll() end) end

-- ===== WARNA & ASET =====
local BG       = Color3.fromRGB(9, 13, 26)
local TOP      = Color3.fromRGB(12, 18, 38)
local SIDE     = Color3.fromRGB(11, 16, 33)
local CARD     = Color3.fromRGB(14, 21, 44)
local LINE     = Color3.fromRGB(30, 45, 90)
local ACCENT   = Color3.fromRGB(40, 120, 255)
local NOTEBLUE = Color3.fromRGB(80, 165, 255)
local OFFC     = Color3.fromRGB(45, 52, 78)
local TXT      = Color3.fromRGB(225, 232, 245)
local WHITE    = Color3.fromRGB(255, 255, 255)
local SUB      = Color3.fromRGB(130, 150, 195)
local SELBG    = Color3.fromRGB(30, 50, 105)

local function loadAsset(file)
	local path = "Digno/" .. file
	local okF, has = pcall(isfile, path)
	if okF and has then
		local f = getcustomasset or getsynasset
		if f then
			local ok2, id = pcall(f, path)
			if ok2 then return id end
		end
	end
end
local dAsset = loadAsset("d_logo.png")
local textAsset = loadAsset("digno_text.png")
local eggAsset = loadAsset("egg.png")

-- ===== HELPER =====
local function mk(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return mk("UICorner", o, {CornerRadius = UDim.new(0, r)}) end
local function stroke(o, c, t)
	return mk("UIStroke", o, {Color = c, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
end
local function label(parent, text, size, color, font)
	return mk("TextLabel", parent, {
		BackgroundTransparency = 1, Text = text, TextSize = size or 13,
		TextColor3 = color or TXT, Font = font or Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end
local function tween(o, props)
	TS:Create(o, TweenInfo.new(0.15, Enum.EasingStyle.Quad), props):Play()
end
local function gradient(o)
	mk("UIGradient", o, {Color = ColorSequence.new(Color3.fromRGB(18, 28, 60), BG), Rotation = 90})
end

local function makeDraggable(handle, target, onClick)
	local dragging, moved, startPt, startPos = false, false, nil, nil
	handle.Active = true
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, moved = true, false
			startPt, startPos = i.Position, target.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onClick then onClick() end
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startPt
			if d.Magnitude > 6 then moved = true end
			if moved then
				target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
end

-- ===== AUTO SAVE & AUTO LOAD CONFIG =====
local CONFIG_PATH = "Digno/config_" .. tostring(LP.UserId) .. ".json"
local isApplyingConfig = false
local configState = {
	BoostFPS = false, AntiAFK = false, AutoRejoin = false, StrongAntiDeteksi = false,
	AutoBuyEgg = false, AutoBuyGear = false, AutoClaimMoney = false, Fishing = false, AutoSuperBerry = false,
}

local function saveConfig()
	if isApplyingConfig or typeof(writefile) ~= "function" then return end
	if typeof(isfolder) == "function" and typeof(makefolder) == "function" then
		local okF, exists = pcall(isfolder, "Digno")
		if okF and not exists then pcall(makefolder, "Digno") end
	end
	pcall(function()
		writefile(CONFIG_PATH, HttpService:JSONEncode(configState))
	end)
end

local function loadConfigData()
	if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return nil end
	local okF, exists = pcall(isfile, CONFIG_PATH)
	if not okF or not exists then return nil end
	local okR, raw = pcall(readfile, CONFIG_PATH)
	if not okR or type(raw) ~= "string" or raw == "" then return nil end
	local okD, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	return (okD and type(decoded) == "table") and decoded or nil
end

-- ===== IKON =====
local function baseZ(parent)
	local okZ, z = pcall(function() return parent.ZIndex end)
	return (okZ and type(z) == "number" and z > 0) and (z + 1) or 2
end

local function drawGear(parent, s, color, holeColor)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2), BackgroundTransparency = 1, ZIndex = z})
	for _, rot in ipairs({0, 45, 90, 135}) do
		local t = mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, s * 0.24, 0, s), BackgroundColor3 = color, BorderSizePixel = 0, Rotation = rot, ZIndex = z})
		corner(t, 2)
	end
	local body = mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, s * 0.68, 0, s * 0.68), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 1})
	corner(body, s)
	local hole = mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, s * 0.28, 0, s * 0.28), BackgroundColor3 = holeColor, BorderSizePixel = 0, ZIndex = z + 2})
	corner(hole, s)
	return hole
end

local function drawCart(parent, s, color)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2), BackgroundTransparency = 1, ZIndex = z})
	local function bar(x, y, w, h, r)
		local f = mk("Frame", g, {Position = UDim2.new(0, x * s, 0, y * s), Size = UDim2.new(0, w * s, 0, h * s), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z})
		corner(f, r or 1)
	end
	bar(0.00, 0.10, 0.26, 0.09); bar(0.20, 0.10, 0.09, 0.50); bar(0.26, 0.22, 0.70, 0.34, 3)
	bar(0.26, 0.60, 0.62, 0.08); bar(0.30, 0.76, 0.17, 0.17, s); bar(0.68, 0.76, 0.17, 0.17, s)
end

local function drawWallet(parent, s, color, bgColor)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2), BackgroundTransparency = 1, ZIndex = z})
	corner(mk("Frame", g, {Position = UDim2.new(0, s * 0.12, 0, s * 0.14), Size = UDim2.new(0, s * 0.68, 0, s * 0.22), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z}), 3)
	local body = mk("Frame", g, {Position = UDim2.new(0, s * 0.08, 0, s * 0.26), Size = UDim2.new(0, s * 0.84, 0, s * 0.58), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 1})
	corner(body, 4)
	local pocket = mk("Frame", body, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -s * 0.04, 0.5, 0), Size = UDim2.new(0, s * 0.34, 0, s * 0.32), BackgroundColor3 = bgColor or SIDE, BorderSizePixel = 0, ZIndex = z + 2})
	corner(pocket, 3)
	corner(mk("Frame", pocket, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, s * 0.11, 0, s * 0.11), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 3}), s)
	return pocket
end

local function drawProfile(parent, s, color)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z})
	corner(mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Size = UDim2.new(0, s * 0.38, 0, s * 0.38), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z}), s)
	corner(mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.54, 0), Size = UDim2.new(0, s * 0.76, 0, s * 0.52), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z}), s * 0.45)
end

local function drawEgg(parent)
	local z = baseZ(parent)
	local W = mk("Frame", parent, {Size = UDim2.new(0, 64, 0, 86), Position = UDim2.new(0.5, -32, 0.5, -43), BackgroundTransparency = 1, ZIndex = z})
	local cream = Color3.fromRGB(245, 232, 205)
	corner(mk("Frame", W, {Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(0, 64, 0, 62), BackgroundColor3 = cream, BorderSizePixel = 0, ZIndex = z}), 32)
	corner(mk("Frame", W, {Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(0, 48, 0, 56), BackgroundColor3 = cream, BorderSizePixel = 0, ZIndex = z}), 24)
	for _, sp in ipairs({{14, 44, 10}, {38, 56, 8}, {28, 30, 7}, {20, 66, 6}}) do
		corner(mk("Frame", W, {Position = UDim2.new(0, sp[1], 0, sp[2]), Size = UDim2.new(0, sp[3], 0, sp[3]), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = z + 1}), sp[3])
	end
	corner(mk("Frame", W, {Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(0, 9, 0, 16), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, BorderSizePixel = 0, Rotation = 20, ZIndex = z + 2}), 5)
end

-- ===== FITUR UTILITAS (BOOST FPS, ANTI AFK, AUTO REJOIN, ANTI DETEKSI) =====
local EFFECTS = {"ParticleEmitter", "Trail", "Beam", "Fire", "Smoke", "Sparkles", "Highlight", "PointLight", "SpotLight", "SurfaceLight", "Explosion", "ForceField"}
local function isEffect(v)
	for _, c in ipairs(EFFECTS) do if v:IsA(c) then return true end end
	return false
end
local function clean(v)
	if isEffect(v) then v:Destroy()
	elseif v:IsA("BasePart") then
		v.Material = Enum.Material.SmoothPlastic; v.Reflectance = 0; v.CastShadow = false
		if v:IsA("MeshPart") then v.TextureID = "" end
	elseif v:IsA("Decal") or v:IsA("Texture") then v.Transparency = 1
	elseif v:IsA("SurfaceAppearance") then v:Destroy()
	elseif v:IsA("SpecialMesh") then v.TextureId = "" end
end

local boostRun, boostConn = 0, nil
local origShadows = Lighting.GlobalShadows
local origQuality = nil
pcall(function() origQuality = settings().Rendering.QualityLevel end)

local function disableBoost()
	boostRun += 1
	if boostConn then boostConn:Disconnect() boostConn = nil end
	pcall(function() Lighting.GlobalShadows = origShadows end)
	if origQuality then pcall(function() settings().Rendering.QualityLevel = origQuality end) end
end

local function enableBoost()
	boostRun += 1
	local my = boostRun
	task.spawn(function()
		local n = 0
		for _, v in ipairs(workspace:GetDescendants()) do
			if boostRun ~= my then return end
			pcall(clean, v); n += 1
			if n % 300 == 0 then task.wait() end
		end
	end)
	boostConn = workspace.DescendantAdded:Connect(function(v) task.defer(pcall, clean, v) end)
	task.spawn(function()
		while boostRun == my do
			task.wait(5)
			if boostRun ~= my then break end
			for _, v in ipairs(workspace:GetDescendants()) do
				if isEffect(v) then pcall(v.Destroy, v) end
			end
		end
	end)
	Lighting.GlobalShadows = false
	for _, v in ipairs(Lighting:GetChildren()) do
		if v:IsA("PostEffect") or v:IsA("Atmosphere") then pcall(v.Destroy, v) end
	end
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
end

local afkRun, afkConn = 0, nil
local function disableAfk()
	afkRun += 1
	if afkConn then afkConn:Disconnect() afkConn = nil end
end
local function pulseActivity()
	pcall(function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end)
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam then
			local oldCf = cam.CFrame
			cam.CFrame = oldCf * CFrame.Angles(0, math.rad(0.5), 0)
			task.wait(0.05)
			cam.CFrame = oldCf
		end
	end)
end
local function enableAfk()
	disableAfk()
	afkRun += 1
	local my = afkRun
	afkConn = LP.Idled:Connect(function()
		if afkRun == my then pulseActivity() end
	end)
	task.spawn(function()
		while afkRun == my do
			task.wait(900) -- setiap 15 menit kirim sinyal aktivitas ringan
			if afkRun ~= my then break end
			pulseActivity()
		end
	end)
end

local rejoinRun, rejoinConns, rejoining = 0, {}, false
local function triggerRejoin(my)
	if rejoining or rejoinRun ~= my then return end
	rejoining = true
	task.spawn(function()
		for _ = 1, 5 do
			if rejoinRun ~= my then return end
			pcall(function()
				if #Players:GetPlayers() <= 1 then TeleportService:Teleport(game.PlaceId, LP)
				else TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end
			end)
			task.wait(8)
		end
		rejoining = false
	end)
end
local function disableRejoin()
	rejoinRun += 1
	for _, c in ipairs(rejoinConns) do pcall(function() c:Disconnect() end) end
	rejoinConns = {}; rejoining = false
end
local function enableRejoin()
	disableRejoin()
	local my = rejoinRun
	table.insert(rejoinConns, GuiService.ErrorMessageChanged:Connect(function(msg)
		if msg and msg ~= "" then task.delay(2, function() triggerRejoin(my) end) end
	end))
	task.spawn(function()
		local okC, cg = pcall(function() return game:GetService("CoreGui") end)
		if not okC then return end
		local pg = cg:WaitForChild("RobloxPromptGui", 10)
		local ov = pg and pg:WaitForChild("promptOverlay", 10)
		if ov and rejoinRun == my then
			table.insert(rejoinConns, ov.ChildAdded:Connect(function(c)
				if c.Name == "ErrorPrompt" then triggerRejoin(my) end
			end))
		end
	end)
end

local antiDetectActive, antiDetectConns = false, {}
local STRICT_AC_PATTERNS = {"anticheat", "anti_cheat", "antidetect", "anti_detect", "exploit", "executor", "detection"}
local function scanAndSoftenScripts(container)
	if not container then return end
	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("LocalScript") or desc:IsA("Script") then
			local lower = string.lower(desc.Name)
			for _, pat in ipairs(STRICT_AC_PATTERNS) do
				if string.find(lower, pat, 1, true) then
					pcall(function() desc.Disabled = true end)
					break
				end
			end
		end
	end
end
local function disableAntiDetect()
	antiDetectActive = false
	for _, c in ipairs(antiDetectConns) do pcall(function() c:Disconnect() end) end
	antiDetectConns = {}
end
local function enableAntiDetect()
	disableAntiDetect()
	antiDetectActive = true
	pcall(function() scanAndSoftenScripts(LP.Character) end)
	pcall(function() scanAndSoftenScripts(LP:FindFirstChild("PlayerScripts")) end)
	table.insert(antiDetectConns, LP.CharacterAdded:Connect(function(char)
		if antiDetectActive then task.defer(function() scanAndSoftenScripts(char) end) end
	end))
end

-- ===== AUTO BUY EGG & GEAR =====
local PRIORITY, SKIP = {}, {}
local buyRun, buyConns = 0, {}
local setBuyStatus = function(_) end
local setBuyLast = function(_) end

local function has(list, v) for i, x in ipairs(list) do if x == v then return i end end end
local function parseStock(t)
	local n = t:match("([%d,]+)%s*Remaining")
	return n and tonumber((n:gsub(",", ""))) or nil
end
local function disableBuy()
	buyRun += 1
	for _, c in ipairs(buyConns) do pcall(function() c:Disconnect() end) end
	buyConns = {}
end
local function enableBuy()
	disableBuy()
	local my = buyRun
	local function alive() return buyRun == my end
	local entries, busy, nextTry = {}, {}, {}
	local remote, shop, check

	local function getInst(name)
		local f = RS:FindFirstChild("Eggs")
		return (f and f:FindFirstChild(name)) or (shop and shop:FindFirstChild(name))
	end
	local function register(egg)
		local name = egg.Name
		if entries[name] ~= nil or has(SKIP, name) then return end
		entries[name] = false
		task.spawn(function()
			local pt = egg:WaitForChild("PriceTag", 5)
			local st = pt and pt:WaitForChild("Stock", 5)
			if st and st:IsA("TextLabel") and alive() then
				entries[name] = st
				table.insert(buyConns, st:GetPropertyChangedSignal("Text"):Connect(function() task.defer(check) end))
			else
				entries[name] = nil
			end
		end)
	end
	local function buy(name, stock)
		local o = getInst(name)
		if not o then return end
		busy[name] = os.clock()
		task.spawn(function()
			local t0, amt, success = os.clock(), stock, false
			for _ = 1, 6 do
				if not alive() then break end
				local okc, res = pcall(function() return remote:InvokeServer(o, amt) end)
				if okc and res then
					local msg = string.format("%s x%d (%.2fs)", name, amt, os.clock() - t0)
					setBuyLast("Terakhir: " .. msg); success = true; break
				end
				amt = math.floor(amt / 2)
				if amt < 1 then break end
			end
			nextTry[name] = os.clock() + (success and 0.4 or 1)
			busy[name] = nil
		end)
	end
	check = function()
		if not alive() or not remote then return end
		local now, names = os.clock(), {}
		for name, lb in pairs(entries) do if lb then names[#names + 1] = name end end
		table.sort(names, function(a, b)
			local ia, ib = has(PRIORITY, a) or 999, has(PRIORITY, b) or 999
			return ia ~= ib and ia < ib or a < b
		end)
		for _, name in ipairs(names) do
			local lb = entries[name]
			if lb.Parent then
				local b = busy[name]
				if (not b or now - b > 5) and now >= (nextTry[name] or 0) then
					local s = parseStock(lb.Text)
					if s and s > 0 then buy(name, s) end
				end
			end
		end
	end
	task.spawn(function()
		setBuyStatus("Status: memuat toko...")
		local rem = RS:WaitForChild("Remotes", 10)
		remote = rem and rem:WaitForChild("BuyEgg", 10)
		local es = workspace:WaitForChild("EggShop", 15)
		shop = es and es:WaitForChild("Eggs", 15)
		if not alive() then return end
		if not remote or not shop then setBuyStatus("Status: toko tidak ditemukan"); return end
		local function scanShop() for _, egg in ipairs(shop:GetChildren()) do register(egg) end end
		scanShop()
		local startT, lastScan, reported = os.clock(), os.clock(), false
		while alive() do
			check()
			if os.clock() - lastScan > 3 then scanShop(); lastScan = os.clock() end
			if not reported and os.clock() - startT > 3 then
				reported = true
				local n = 0
				for _, lb in pairs(entries) do if lb then n += 1 end end
				setBuyStatus("Status: aktif, " .. n .. " stand terbaca")
			end
			task.wait(0.2)
		end
	end)
end

local GEAR_ORDER = {"UpgradeComponent", "StrengthBerry", "LuckSoftware", "LuckSoftwarePlus", "SpeedSoftware", "BasicBox", "LuckSoftwarePro", "SpeedSoftwarePlus", "LuckSoftwareMax", "SuperBerry", "PetPerfume", "HypersonicSoftware", "Overclocker", "PetCollar"}
local GEAR_MAX_ATTEMPT = {UpgradeComponent = 28, StrengthBerry = 20, LuckSoftware = 11, LuckSoftwarePlus = 11, SpeedSoftware = 20, BasicBox = 5, LuckSoftwarePro = 11, SpeedSoftwarePlus = 11, LuckSoftwareMax = 5, SuperBerry = 11, PetPerfume = 5, HypersonicSoftware = 5, Overclocker = 5, PetCollar = 5}
local gearRun, gearHistory = 0, {}
for _, name in ipairs(GEAR_ORDER) do gearHistory[name] = 0 end
local setGearHistoryUI = function(_) end

local function resetGearHistory()
	for _, name in ipairs(GEAR_ORDER) do gearHistory[name] = 0 end
	pcall(setGearHistoryUI, gearHistory)
end
local function disableGearBuy() gearRun += 1; getgenv().AutoBuyGear = false end
local function enableGearBuy()
	disableGearBuy()
	getgenv().AutoBuyGear = true
	resetGearHistory()
	local my = gearRun
	task.spawn(function()
		local itemsFolder = RS:WaitForChild("Items", 10)
		local remFolder = RS:WaitForChild("Remotes", 10)
		local buyRemote = remFolder and remFolder:WaitForChild("BuyItem", 10)
		if not itemsFolder or not buyRemote then getgenv().AutoBuyGear = false; return end
		local sweptSlots = {}
		while gearRun == my and getgenv().AutoBuyGear do
			local slotId = math.floor(os.time() / 300)
			if not sweptSlots[slotId] then
				sweptSlots[slotId] = true
				for _, itemName in ipairs(GEAR_ORDER) do
					if gearRun ~= my or not getgenv().AutoBuyGear then break end
					local itemInst = itemsFolder:FindFirstChild(itemName)
					if itemInst then
						local bought = 0
						for _ = 1, (GEAR_MAX_ATTEMPT[itemName] or 0) do
							if gearRun ~= my or not getgenv().AutoBuyGear then break end
							local okc, res = pcall(function() return buyRemote:InvokeServer(itemInst, 1) end)
							local got = (okc and type(res) == "number") and math.max(0, math.floor(res)) or ((okc and res == true) and 1 or 0)
							if got > 0 then bought += got else break end
						end
						if bought > 0 then
							gearHistory[itemName] = (gearHistory[itemName] or 0) + bought
							pcall(setGearHistoryUI, gearHistory)
						end
					end
				end
			end
			task.wait(2)
		end
	end)
end

-- ===== PLOT, AUTO CLAIM, FISHING, AUTO SUPER BERRY =====
local function parseMoneyText(text)
	if not text then return 0 end
	return tonumber((string.gsub(tostring(text), "%D", ""))) or 0
end
local function findPlayerPlot()
	local plotsFolder = workspace:FindFirstChild("Plots")
	if not plotsFolder then return nil end
	for _, target in ipairs({string.upper(LP.Name), "ALDI"}) do
		for _, plot in ipairs(plotsFolder:GetChildren()) do
			local ownerAttr = plot:GetAttribute("Owner") or plot:GetAttribute("OwnerName")
			if ownerAttr and string.upper(tostring(ownerAttr)) == target then return plot end
			for _, desc in ipairs(plot:GetDescendants()) do
				if desc:IsA("TextLabel") and string.find(string.upper(desc.Text), target, 1, true) then return plot end
				if (desc:IsA("StringValue") or desc:IsA("ObjectValue")) and string.upper(tostring(desc.Value)) == target then return plot end
			end
		end
	end
	return plotsFolder:FindFirstChild("Plot")
end
local function getBoardMoneyValue()
	local plot = findPlayerPlot()
	local lbl = plot and plot:FindFirstChild("CollectMoney") and plot.CollectMoney:FindFirstChild("MoneyScreen") and plot.CollectMoney.MoneyScreen:FindFirstChild("Money")
	return (lbl and lbl:IsA("TextLabel")) and parseMoneyText(lbl.Text) or 0
end

local claimRun, isClaiming, lastClaimTime = 0, false, 0
local setClaimStatus = function(_) end
local setClaimLast = function(_) end
local function disableClaim() claimRun += 1; isClaiming = false; setClaimStatus("Status: nonaktif") end
local function enableClaim()
	disableClaim()
	local my = claimRun
	setClaimStatus("Status: memantau (batas <= 70B)")
	task.spawn(function()
		local armed, wasAbove = false, true
		local ls = LP:FindFirstChild("leaderstats")
		local initM = ls and ls:FindFirstChild("Money")
		if initM then wasAbove = initM.Value > 70000000000; armed = initM.Value <= 70000000000 end
		while claimRun == my do
			task.wait(0.5)
			if isClaiming then continue end
			local mObj = LP:FindFirstChild("leaderstats") and LP.leaderstats:FindFirstChild("Money")
			if not mObj then continue end
			local bal = mObj.Value
			if bal > 70000000000 then wasAbove = true; armed = false; setClaimStatus("Status: standby (saldo > 70B)"); continue end
			if bal <= 70000000000 and wasAbove then wasAbove = false; armed = true end
			if armed and (os.clock() - lastClaimTime) >= 3.0 then
				local plot = findPlayerPlot()
				local cm = plot and plot:FindFirstChild("CollectMoney")
				local trig = cm and cm:FindFirstChild("CollectTrigger")
				local mLbl = cm and cm:FindFirstChild("MoneyScreen") and cm.MoneyScreen:FindFirstChild("Money")
				if not trig or parseMoneyText(mLbl and mLbl.Text) < 1000000000 then continue end
				isClaiming = true; lastClaimTime = os.clock()
				local beforeBal, root = bal, LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
				setClaimStatus("Status: mengklaim...")
				if root and typeof(firetouchinterest) == "function" then
					pcall(function() firetouchinterest(root, trig, 0); task.wait(0.05); firetouchinterest(root, trig, 1) end)
					for _ = 1, 14 do task.wait(0.25); if mObj.Value ~= beforeBal then break end end
				end
				local gained = math.max(0, mObj.Value - beforeBal)
				setClaimLast(gained > 0 and ("Terakhir: +" .. tostring(gained)) or "Terakhir: terpicu")
				setClaimStatus("Status: selesai (berhenti sampai <= 70B lagi)")
				armed = false; if mObj.Value > 70000000000 then wasAbove = true end
				task.wait(0.5); isClaiming = false
			end
		end
	end)
end

local fishRun, fishCharConn = 0, nil
local setFishStatus = function(_) end
local function applyFishingTeleport(char)
	local targetChar = char or LP.Character
	local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	local plotsFolder = workspace:FindFirstChild("Plots")
	if not hrp or not plotsFolder then return false end
	local chosen, bestDist = nil, math.huge
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		for _, desc in ipairs(plot:GetDescendants()) do
			if desc:IsA("BasePart") and (desc.Name == "FishStandPart" or desc.Name == "FishArea") then
				local d = (desc.Position - hrp.Position).Magnitude
				if d < bestDist then bestDist = d; chosen = desc end
			end
		end
	end
	if not chosen then return false end
	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	pcall(function()
		if hum and hum.Sit then hum.Sit = false end
		hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(chosen.Position.X, chosen.Position.Y + (chosen.Size.Y * 0.5) + 2.5, chosen.Position.Z)
	end)
	return true
end
local function disableFish()
	fishRun += 1
	if fishCharConn then fishCharConn:Disconnect() fishCharConn = nil end
	setFishStatus("Status: nonaktif")
end
local function enableFish()
	disableFish(); fishRun += 1
	local my = fishRun
	setFishStatus("Status: mencari kotak mancing...")
	task.spawn(function()
		local c = LP.Character or LP.CharacterAdded:Wait()
		c:WaitForChild("HumanoidRootPart", 15)
		if fishRun == my then task.wait(0.25); setFishStatus(applyFishingTeleport(c) and "Status: aktif di kotak mancing" or "Status: kotak mancing tidak ditemukan") end
	end)
	fishCharConn = LP.CharacterAdded:Connect(function(nc)
		task.spawn(function()
			nc:WaitForChild("HumanoidRootPart", 15)
			if fishRun == my then task.wait(0.6); if applyFishingTeleport(nc) then setFishStatus("Status: aktif di kotak mancing") end end
		end)
	end)
end

local berryRun = 0
local setBerryStatus = function(_) end
local setBerryLast = function(_) end
local setBerrySwitchUI = function(_, _) end
local berryEnv = (typeof(getgenv) == "function" and getgenv()) or _G
if berryEnv.LastBerryUserId ~= LP.UserId then berryEnv.LastBerryUserId = LP.UserId; berryEnv.SuperBerryExpireAt = 0; berryEnv.SuperBerryVerified = false end
berryEnv.SuperBerryExpireAt = tonumber(berryEnv.SuperBerryExpireAt) or 0

local function isBoardMaxCapReached() return getBoardMoneyValue() >= 1000000000000 end
local function readRemainingBerryFromGame()
	local okL, lbl = pcall(function()
		return PlayerGui:WaitForChild("Main", 5):WaitForChild("EventFrame", 5):WaitForChild("Events", 5):WaitForChild("SuperBerry", 5):WaitForChild("Frame", 5):WaitForChild("Timer", 5)
	end)
	if okL and lbl and lbl:IsA("TextLabel") and lbl.Visible then
		local cleanT = string.gsub(tostring(lbl.Text or ""), "%s+", "")
		local h, m, s = string.match(cleanT, "^(%d+):(%d%d):(%d%d)$")
		if h and m and s then return (tonumber(h) or 0) * 3600 + (tonumber(m) or 0) * 60 + (tonumber(s) or 0) end
		local mm, ss = string.match(cleanT, "^(%d+):(%d%d)$")
		if mm and ss then return (tonumber(mm) or 0) * 60 + (tonumber(ss) or 0) end
	end
	return 0
end
local function getRemainingBerrySeconds()
	local now = os.time()
	local fromGen = math.max(0, (tonumber(berryEnv.SuperBerryExpireAt) or 0) - now)
	local fromGame = readRemainingBerryFromGame()
	if fromGame > 0 then
		if fromGen <= 0 or math.abs(fromGame - fromGen) > 3 then berryEnv.SuperBerryExpireAt = now + fromGame end
		return fromGame
	end
	return (fromGen > 0 and fromGen <= 900 and berryEnv.SuperBerryVerified) and fromGen or 0
end
local function useSuperBerryRemoteDistance()
	if isBoardMaxCapReached() then return false, nil, 0 end
	local remotes = RS:FindFirstChild("Remotes")
	local rem = remotes and remotes:FindFirstChild("UseItem") or RS:FindFirstChild("UseItem", true)
	if not rem then return false, nil, 0 end
	local beforeRem = readRemainingBerryFromGame()
	local targets = {"SuperBerry", "Super Berry"}
	local argsList = {}
	for _, tName in ipairs(targets) do
		table.insert(argsList, {tName, 1}); table.insert(argsList, {tName}); table.insert(argsList, {{ItemName = tName, Amount = 1}})
	end
	for _, args in ipairs(argsList) do
		if isBoardMaxCapReached() then return false, nil, 0 end
		local okCall, res = pcall(function()
			return rem:IsA("RemoteFunction") and rem:InvokeServer(table.unpack(args)) or (rem:FireServer(table.unpack(args)) or true)
		end)
		if okCall and res ~= false and res ~= nil then
			for _ = 1, 6 do
				task.wait(0.25)
				local curGameRem = readRemainingBerryFromGame()
				if curGameRem > beforeRem + 1 or (beforeRem == 0 and curGameRem >= 60) then
					return true, args[1], curGameRem
				end
			end
		end
	end
	return false, nil, 0
end
local function disableSuperBerry()
	berryRun += 1; berryEnv.AutoSuperBerry = false; berryEnv.AutoSuperBerryRun = berryRun
	pcall(setBerrySwitchUI, false, false); setBerryStatus("Status: nonaktif")
end
local function enableSuperBerry()
	disableSuperBerry()
	berryRun += 1; local my = berryRun
	berryEnv.AutoSuperBerry = true; berryEnv.AutoSuperBerryRun = my
	pcall(setBerrySwitchUI, true, false)
	setBerryStatus("Status: memantau durasi & max cap 1T...")
	task.spawn(function()
		while berryRun == my and berryEnv.AutoSuperBerry do
			if isBoardMaxCapReached() then
				setBerryLast("Terakhir: jeda (papan >= 1,000,000,000,000)")
				setBerryStatus("Status: jeda max cap 1T (menunggu di-claim...)")
				while berryRun == my and berryEnv.AutoSuperBerry and isBoardMaxCapReached() do
					task.wait(1)
				end
				if berryRun ~= my or not berryEnv.AutoSuperBerry then break end
				setBerryStatus("Status: papan < 1T, melanjutkan...")
			end

			local c = LP.Character or LP.CharacterAdded:Wait()
			c:WaitForChild("HumanoidRootPart", 15)
			if berryRun ~= my or not berryEnv.AutoSuperBerry then break end

			if isBoardMaxCapReached() then continue end

			if getRemainingBerrySeconds() > 0 then
				berryEnv.SuperBerryVerified = true
				while berryRun == my and berryEnv.AutoSuperBerry and getRemainingBerrySeconds() > 0 do
					if isBoardMaxCapReached() then break end
					local cur = getRemainingBerrySeconds()
					setBerryStatus(string.format("Status: aktif (sisa %02d:%02d)", math.floor(cur / 60), cur % 60))
					task.wait(1)
				end
			end

			if berryRun ~= my or not berryEnv.AutoSuperBerry then break end
			if isBoardMaxCapReached() then continue end

			berryEnv.SuperBerryVerified = false; berryEnv.SuperBerryExpireAt = 0
			setBerryStatus("Status: memakai 1 Super Berry jarak jauh...")
			local okUse, usedName, confirmedSec = useSuperBerryRemoteDistance()
			if berryRun ~= my or not berryEnv.AutoSuperBerry then break end
			if isBoardMaxCapReached() then continue end

			if okUse and confirmedSec > 0 then
				berryEnv.SuperBerryVerified = true; berryEnv.SuperBerryExpireAt = os.time() + confirmedSec
				setBerryLast("Terakhir: 1x " .. tostring(usedName or "SuperBerry") .. " (terkonfirmasi)")
				setBerryStatus(string.format("Status: aktif (sisa %02d:%02d)", math.floor(confirmedSec / 60), confirmedSec % 60))
				task.wait(2)
			else
				setBerryLast("Terakhir: gagal aktif (cek stok/remote)")
				setBerryStatus("Status: buff belum masuk, coba lagi 5s...")
				task.wait(5)
			end
		end
	end)
end

getgenv().DignoStopAll = function()
	disableBoost(); disableAfk(); disableRejoin(); disableAntiDetect(); disableBuy(); disableGearBuy(); disableClaim(); disableFish(); disableSuperBerry()
end

-- ===== GUI & SWITCH =====
local gui = Instance.new("ScreenGui")
gui.Name = "DignoMenu"; gui.ResetOnSpawn = false; gui.DisplayOrder = 999
local okH, hui = pcall(function() return gethui() end)
gui.Parent = (okH and hui) or PlayerGui
getgenv().DignoGui = gui

local main = mk("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0.6, 0, 0.78, 0), BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false,
})
corner(main, 14); stroke(main, LINE, 1.5); gradient(main)

local mainClip = mk("Frame", main, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1})
corner(mainClip, 14)

local top = mk("Frame", mainClip, {Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = TOP, BorderSizePixel = 0, ZIndex = 3})
mk("Frame", top, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 3})

if textAsset then
	mk("ImageLabel", top, {BackgroundTransparency = 1, Image = textAsset, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, 96, 0, 32), Position = UDim2.new(0, 10, 0, 7), ZIndex = 4})
else
	local t = label(top, "DIGNO", 20, TXT, Enum.Font.GothamBlack); t.Size = UDim2.new(0, 96, 1, 0); t.Position = UDim2.new(0, 12, 0, 0); t.ZIndex = 4
end

local crumb = label(top, "/ Egg Tycoon", 12, SUB); crumb.Size = UDim2.new(0, 100, 1, 0); crumb.Position = UDim2.new(0, 114, 0, 0); crumb.ZIndex = 4
local ver = mk("TextLabel", top, {Size = UDim2.new(0, 44, 0, 20), Position = UDim2.new(0, 214, 0.5, -10), BackgroundColor3 = CARD, Text = "v1.0", TextSize = 11, TextColor3 = SUB, Font = Enum.Font.GothamSemibold, ZIndex = 4})
corner(ver, 10); stroke(ver, LINE)

local function topBtn(text, x, color)
	local b = mk("TextButton", top, {Size = UDim2.new(0, 28, 0, 26), Position = UDim2.new(1, x, 0.5, -13), BackgroundColor3 = color, Text = text, TextColor3 = TXT, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 4})
	corner(b, 8); return b
end
local closeBtn = topBtn("X", -38, Color3.fromRGB(190, 50, 60))
local miniBtn = topBtn("-", -72, OFFC)
makeDraggable(top, main)

local side = mk("Frame", mainClip, {Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(0, 54, 1, -46), BackgroundColor3 = SIDE, BorderSizePixel = 0, ZIndex = 2})
mk("Frame", side, {Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 2})

local gearBtn = mk("TextButton", side, {Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 10), BackgroundColor3 = SELBG, Text = "", AutoButtonColor = false, ZIndex = 4})
corner(gearBtn, 10); local gearHole = drawGear(gearBtn, 22, TXT, SELBG)

local cartBtn = mk("TextButton", side, {Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 54), BackgroundColor3 = SIDE, Text = "", AutoButtonColor = false, ZIndex = 4})
corner(cartBtn, 10); drawCart(cartBtn, 22, TXT)

local walletBtn = mk("TextButton", side, {Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 98), BackgroundColor3 = SIDE, Text = "", AutoButtonColor = false, ZIndex = 4})
corner(walletBtn, 10); local walletPocket = drawWallet(walletBtn, 22, TXT, SIDE)

local profileBtn = mk("TextButton", side, {Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 142), BackgroundColor3 = SIDE, Text = "", AutoButtonColor = false, ZIndex = 4})
corner(profileBtn, 10); drawProfile(profileBtn, 22, TXT)

local content = mk("Frame", mainClip, {Position = UDim2.new(0, 64, 0, 54), Size = UDim2.new(1, -74, 1, -62), BackgroundTransparency = 1, ZIndex = 2})
local toggleSetters = {}

local function makeSwitch(parent, pos, onChange, configKey)
	local on = false
	local track = mk("TextButton", parent, {Text = "", AutoButtonColor = false, Size = UDim2.new(0, 46, 0, 24), Position = pos, BackgroundColor3 = OFFC})
	corner(track, 12)
	local knob = mk("Frame", track, {Size = UDim2.new(0, 20, 0, 20), BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.new(0, 2, 0.5, -10)})
	corner(knob, 10)

	local function applyState(state, runCallback)
		on = state and true or false
		tween(track, {BackgroundColor3 = on and ACCENT or OFFC})
		tween(knob, {Position = on and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)})
		if configKey then configState[configKey] = on; saveConfig() end
		if runCallback and onChange then onChange(on) end
	end

	track.MouseButton1Click:Connect(function() applyState(not on, true) end)
	return applyState
end

-- Halaman 1: Fitur
local pageFeat = mk("Frame", content, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = true})
local t1 = label(pageFeat, "Fitur", 18, TXT, Enum.Font.GothamBold); t1.Size = UDim2.new(0.6, 0, 0, 28)
local card1 = mk("Frame", pageFeat, {Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundColor3 = CARD, BorderSizePixel = 0})
corner(card1, 12); stroke(card1, LINE)
local h1 = label(card1, "FITUR", 12, ACCENT, Enum.Font.GothamBold); h1.Position = UDim2.new(0, 14, 0, 0); h1.Size = UDim2.new(1, -28, 0, 32)
local body = mk("ScrollingFrame", card1, {Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 1, -38), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()})
mk("UIListLayout", body, {SortOrder = Enum.SortOrder.LayoutOrder})

local function addToggleRow(text, sub, onChange, configKey)
	local row = mk("Frame", body, {Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1})
	row.LayoutOrder = #body:GetChildren()
	mk("Frame", row, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
	local l = label(row, text, 14, TXT); l.Size = UDim2.new(0.7, 0, 0, 24); l.Position = UDim2.new(0, 6, 0, 6)
	local s = label(row, sub, 11, SUB); s.Size = UDim2.new(0.7, 0, 0, 16); s.Position = UDim2.new(0, 6, 0, 28)
	local applyFn = makeSwitch(row, UDim2.new(1, -54, 0.5, -12), function(on)
		s.Text = sub .. (on and " [aktif]" or ""); onChange(on)
	end, configKey)
	if configKey then
		toggleSetters[configKey] = function(state) s.Text = sub .. (state and " [aktif]" or ""); applyFn(state, true) end
	end
end

addToggleRow("Boost FPS", "Hapus efek, texture, bayangan", function(on) if on then enableBoost() else disableBoost() end end, "BoostFPS")
addToggleRow("Anti AFK", "Cegah kick karena diam 20 menit", function(on) if on then enableAfk() else disableAfk() end end, "AntiAFK")
addToggleRow("Auto Rejoin", "Masuk ulang saat disconnect", function(on) if on then enableRejoin() else disableRejoin() end end, "AutoRejoin")
addToggleRow("Strong Anti Deteksi", "Nonaktifkan script deteksi spesifik (aman)", function(on) if on then enableAntiDetect() else disableAntiDetect() end end, "StrongAntiDeteksi")

-- Halaman 2: Auto Buy Egg & Gear
local pageBuy = mk("ScrollingFrame", content, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0)})
mk("UIListLayout", pageBuy, {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder})
local t2 = label(pageBuy, "Auto Buy Egg", 18, WHITE, Enum.Font.GothamBold); t2.Size = UDim2.new(1, 0, 0, 28); t2.LayoutOrder = 1

local card2 = mk("Frame", pageBuy, {Size = UDim2.new(1, 0, 0, 184), LayoutOrder = 2, BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true})
corner(card2, 12); stroke(card2, LINE)
local disc = mk("Frame", card2, {Position = UDim2.new(0, 14, 0.5, -55), Size = UDim2.new(0, 110, 0, 110), BackgroundColor3 = Color3.fromRGB(18, 28, 62), BorderSizePixel = 0})
corner(disc, 55); stroke(disc, ACCENT, 1.5)
if eggAsset then mk("ImageLabel", disc, {BackgroundTransparency = 1, Image = eggAsset, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -20, 1, -20), Position = UDim2.new(0, 10, 0, 10)}) else drawEgg(disc) end

local rp = mk("Frame", card2, {Position = UDim2.new(0, 140, 0, 0), Size = UDim2.new(1, -154, 1, 0), BackgroundTransparency = 1})
local desc = label(rp, "Beli otomatis semua telur yang restock, sebanyak stok yang tersedia.", 12, SUB); desc.Position = UDim2.new(0, 0, 0, 12); desc.Size = UDim2.new(1, 0, 0, 52); desc.TextWrapped = true; desc.TextYAlignment = Enum.TextYAlignment.Top
local buyRow = mk("Frame", rp, {Position = UDim2.new(0, 0, 0, 70), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1})
mk("Frame", buyRow, {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local rowLbl = label(buyRow, "Auto Buy Egg", 14, TXT); rowLbl.Size = UDim2.new(0.6, 0, 1, 0)
local statusLb = label(rp, "Status: nonaktif", 12, TXT); statusLb.Position = UDim2.new(0, 0, 0, 118); statusLb.Size = UDim2.new(1, 0, 0, 20)
local lastLb = label(rp, "Terakhir: -", 12, SUB); lastLb.Position = UDim2.new(0, 0, 0, 140); lastLb.Size = UDim2.new(1, 0, 0, 36); lastLb.TextWrapped = true; lastLb.TextYAlignment = Enum.TextYAlignment.Top
setBuyStatus = function(t) statusLb.Text = t end; setBuyLast = function(t) lastLb.Text = t end

local applyBuySwitch = makeSwitch(buyRow, UDim2.new(1, -46, 0.5, -12), function(on)
	getgenv().AutoBuyEgg = on
	if on then setBuyLast("Terakhir: -"); enableBuy() else disableBuy(); setBuyStatus("Status: nonaktif") end
end, "AutoBuyEgg")
toggleSetters.AutoBuyEgg = function(state) applyBuySwitch(state, true) end

local gearHistBoxHeight = (#GEAR_ORDER + 1) * 16 + 10
local gearCard = mk("Frame", pageBuy, {Size = UDim2.new(1, 0, 0, 47 + gearHistBoxHeight), LayoutOrder = 3, BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true})
corner(gearCard, 12); stroke(gearCard, LINE)
local gearRow = mk("Frame", gearCard, {Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -28, 0, 46), BackgroundTransparency = 1})
local gearCartIcon = mk("Frame", gearRow, {Position = UDim2.new(0, 0, 0.5, -11), Size = UDim2.new(0, 22, 0, 22), BackgroundTransparency = 1}); drawCart(gearCartIcon, 20, WHITE)
local gearRowTitle = label(gearRow, "Auto Buy Gear", 14, WHITE, Enum.Font.GothamBold); gearRowTitle.Position = UDim2.new(0, 28, 0, 0); gearRowTitle.Size = UDim2.new(1, -82, 1, 0)
local applyGearSwitch = makeSwitch(gearRow, UDim2.new(1, -46, 0.5, -12), function(on) if on then enableGearBuy() else disableGearBuy() end end, "AutoBuyGear")
toggleSetters.AutoBuyGear = function(state) applyGearSwitch(state, true) end
mk("Frame", gearCard, {Position = UDim2.new(0, 14, 0, 46), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.65, BorderSizePixel = 0})
local gearHistLabel = label(gearCard, "", 11, WHITE, Enum.Font.GothamBold); gearHistLabel.Position = UDim2.new(0, 14, 0, 51); gearHistLabel.Size = UDim2.new(1, -28, 0, gearHistBoxHeight - 4); gearHistLabel.TextYAlignment = Enum.TextYAlignment.Top
setGearHistoryUI = function(histTbl)
	local lines, total = {}, 0
	for _, itemName in ipairs(GEAR_ORDER) do local v = (histTbl and histTbl[itemName]) or 0; total += v; table.insert(lines, string.format("%s: %d", itemName, v)) end
	table.insert(lines, string.format("Total: %d", total))
	gearHistLabel.Text = table.concat(lines, "\n")
end
setGearHistoryUI(gearHistory)

-- Halaman 3: Auto Claim Money
local pageClaim = mk("Frame", content, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false})
local t3 = label(pageClaim, "Auto Claim Money", 18, TXT, Enum.Font.GothamBold); t3.Size = UDim2.new(0.7, 0, 0, 28)
local card3 = mk("Frame", pageClaim, {Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true})
corner(card3, 12); stroke(card3, LINE)
local claimDesc = label(card3, "Klaim otomatis uang dari base saat saldo tas menyentuh <= 70B, lalu berhenti sampai turun ke 70B lagi.", 12, SUB); claimDesc.Position = UDim2.new(0, 16, 0, 14); claimDesc.Size = UDim2.new(1, -32, 0, 44); claimDesc.TextWrapped = true; claimDesc.TextYAlignment = Enum.TextYAlignment.Top
local claimRow = mk("Frame", card3, {Position = UDim2.new(0, 16, 0, 66), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1})
mk("Frame", claimRow, {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local claimRowLbl = label(claimRow, "Auto Claim Money", 14, TXT); claimRowLbl.Size = UDim2.new(0.65, 0, 1, 0)
local claimStatusLb = label(card3, "Status: nonaktif", 12, TXT); claimStatusLb.Position = UDim2.new(0, 16, 0, 118); claimStatusLb.Size = UDim2.new(1, -32, 0, 20)
local claimLastLb = label(card3, "Terakhir: -", 12, SUB); claimLastLb.Position = UDim2.new(0, 16, 0, 140); claimLastLb.Size = UDim2.new(1, -32, 0, 36); claimLastLb.TextWrapped = true; claimLastLb.TextYAlignment = Enum.TextYAlignment.Top
setClaimStatus = function(t) claimStatusLb.Text = t end; setClaimLast = function(t) claimLastLb.Text = t end
local applyClaimSwitch = makeSwitch(claimRow, UDim2.new(1, -46, 0.5, -12), function(on) if on then setClaimLast("Terakhir: -"); enableClaim() else disableClaim() end end, "AutoClaimMoney")
toggleSetters.AutoClaimMoney = function(state) applyClaimSwitch(state, true) end

-- Halaman 4: Auto Mation (Fishing & Auto Super Berry)
local pageAuto = mk("ScrollingFrame", content, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0)})
mk("UIListLayout", pageAuto, {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder})
local t4 = label(pageAuto, "AUTO MATION", 18, TXT, Enum.Font.GothamBold); t4.Size = UDim2.new(0.8, 0, 0, 28); t4.LayoutOrder = 1

local card4 = mk("Frame", pageAuto, {Size = UDim2.new(1, 0, 0, 118), LayoutOrder = 2, BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true})
corner(card4, 12); stroke(card4, LINE)
local fishRow = mk("Frame", card4, {Position = UDim2.new(0, 16, 0, 14), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1})
mk("Frame", fishRow, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local fishRowLbl = label(fishRow, "Fishing", 14, TXT, Enum.Font.GothamSemibold); fishRowLbl.Size = UDim2.new(0.65, 0, 1, 0)
local fishNote = label(card4, "must be in Beach zone", 10, NOTEBLUE, Enum.Font.Gotham); fishNote.Position = UDim2.new(0, 16, 0, 62); fishNote.Size = UDim2.new(1, -32, 0, 16)
local fishStatusLb = label(card4, "Status: nonaktif", 12, SUB); fishStatusLb.Position = UDim2.new(0, 16, 0, 84); fishStatusLb.Size = UDim2.new(1, -32, 0, 20)
setFishStatus = function(t) fishStatusLb.Text = t end
local applyFishSwitch = makeSwitch(fishRow, UDim2.new(1, -46, 0.5, -12), function(on) if on then enableFish() else disableFish() end end, "Fishing")
toggleSetters.Fishing = function(state) applyFishSwitch(state, true) end

local berryCard = mk("Frame", pageAuto, {Size = UDim2.new(1, 0, 0, 148), LayoutOrder = 3, BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true})
corner(berryCard, 12); stroke(berryCard, LINE)
local berryRow = mk("Frame", berryCard, {Position = UDim2.new(0, 16, 0, 14), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1})
mk("Frame", berryRow, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local berryRowLbl = label(berryRow, "Auto Super Berry", 14, TXT, Enum.Font.GothamSemibold); berryRowLbl.Size = UDim2.new(0.65, 0, 1, 0)
local berryNote = label(berryCard, "15m/buah • jeda otomatis jika papan >= 1,000,000,000,000 (1T)", 10, NOTEBLUE, Enum.Font.Gotham); berryNote.Position = UDim2.new(0, 16, 0, 62); berryNote.Size = UDim2.new(1, -32, 0, 16); berryNote.TextWrapped = true
local berryStatusLb = label(berryCard, "Status: nonaktif", 12, TXT); berryStatusLb.Position = UDim2.new(0, 16, 0, 84); berryStatusLb.Size = UDim2.new(1, -32, 0, 20)
local berryLastLb = label(berryCard, "Terakhir: -", 12, SUB); berryLastLb.Position = UDim2.new(0, 16, 0, 108); berryLastLb.Size = UDim2.new(1, -32, 0, 24); berryLastLb.TextWrapped = true
setBerryStatus = function(t) berryStatusLb.Text = t end; setBerryLast = function(t) berryLastLb.Text = t end

local applyBerrySwitch
applyBerrySwitch = makeSwitch(berryRow, UDim2.new(1, -46, 0.5, -12), function(on)
	if on then setBerryLast("Terakhir: -"); enableSuperBerry() else disableSuperBerry() end
end, "AutoSuperBerry")
setBerrySwitchUI = function(state, runCallback) applyBerrySwitch(state, runCallback or false) end
toggleSetters.AutoSuperBerry = function(state) applyBerrySwitch(state, true) end

-- Navigasi Halaman
local pages = {pageFeat, pageBuy, pageClaim, pageAuto}
local function selectPage(i)
	for j, p in ipairs(pages) do p.Visible = (j == i) end
	gearBtn.BackgroundColor3 = (i == 1) and SELBG or SIDE; gearHole.BackgroundColor3 = (i == 1) and SELBG or SIDE
	cartBtn.BackgroundColor3 = (i == 2) and SELBG or SIDE
	walletBtn.BackgroundColor3 = (i == 3) and SELBG or SIDE; walletPocket.BackgroundColor3 = (i == 3) and SELBG or SIDE
	profileBtn.BackgroundColor3 = (i == 4) and SELBG or SIDE
end
gearBtn.MouseButton1Click:Connect(function() selectPage(1) end)
cartBtn.MouseButton1Click:Connect(function() selectPage(2) end)
walletBtn.MouseButton1Click:Connect(function() selectPage(3) end)
profileBtn.MouseButton1Click:Connect(function() selectPage(4) end)
selectPage(1)

-- ===== SEARCH BAR & DROPDOWN =====
local searchPopupRef = nil
local function setupSearch()
	local search = mk("TextBox", top, {
		Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -214, 0.5, -13),
		BackgroundColor3 = CARD, Text = "", PlaceholderText = "Search", PlaceholderColor3 = SUB,
		TextColor3 = TXT, Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 5,
	})
	corner(search, 8); stroke(search, LINE)

	local popup = mk("ScrollingFrame", main, {
		Position = UDim2.new(1, -244, 0, 44), Size = UDim2.new(0, 232, 0, 176),
		BackgroundColor3 = TOP, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = ACCENT, AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0), Visible = false, ZIndex = 20,
	})
	corner(popup, 10); stroke(popup, ACCENT, 1.2)
	mk("UIListLayout", popup, {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
	mk("UIPadding", popup, {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)})
	searchPopupRef = popup

	local pageMeta = {
		{page = pageFeat, name = "Fitur", icon = "gear"},
		{page = pageBuy,  name = "Shop",  icon = "cart"},
		{page = pageClaim,name = "Wallet",icon = "wallet"},
		{page = pageAuto, name = "AUTO MATION", icon = "profile"},
	}

	local function clearPopup()
		for _, ch in ipairs(popup:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
	end

	local function refresh()
		local q = string.lower((search.Text or ""):match("^%s*(.-)%s*$") or "")
		clearPopup()
		if q == "" or not main.Visible then popup.Visible = false; return end

		local matches, seen = {}, {}
		for idx, meta in ipairs(pageMeta) do
			for _, desc in ipairs(meta.page:GetDescendants()) do
				if desc:IsA("Frame") or desc:IsA("TextButton") then
					local blob, title = {}, nil
					for _, child in ipairs(desc:GetDescendants()) do
						if child:IsA("TextLabel") or child:IsA("TextButton") then
							local tr = (tostring(child.Text or "")):match("^%s*(.-)%s*$") or ""
							local lowerTr = string.lower(tr)
							if tr ~= "" and string.sub(lowerTr, 1, 7) ~= "status:" and string.sub(lowerTr, 1, 9) ~= "terakhir:" then
								table.insert(blob, lowerTr)
								if not title and #tr >= 2 and #tr <= 36 and not string.find(tr, "\n", 1, true) then title = tr end
							end
						end
					end
					local fullBlob = string.lower(meta.name .. " " .. table.concat(blob, " "))
					if title and string.find(fullBlob, q, 1, true) then
						local key = tostring(idx) .. ":" .. string.lower(title)
						if not seen[key] then
							seen[key] = true
							table.insert(matches, {title = title, sub = meta.name, icon = meta.icon, pageIdx = idx, target = desc})
						end
					end
				end
			end
		end

		if #matches == 0 then
			local empty = label(popup, "Tidak ditemukan: " .. search.Text, 11, SUB)
			empty.Size = UDim2.new(1, -8, 0, 30); empty.ZIndex = 21
			popup.Size = UDim2.new(0, 232, 0, 42); popup.Visible = true
			return
		end

		for i, item in ipairs(matches) do
			local btn = mk("TextButton", popup, {
				Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = CARD, Text = "",
				AutoButtonColor = false, LayoutOrder = i, ZIndex = 21,
			})
			corner(btn, 8); stroke(btn, LINE, 1)
			local ic = mk("Frame", btn, {Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0, 6, 0.5, -13), BackgroundColor3 = SELBG, BorderSizePixel = 0, ZIndex = 22})
			corner(ic, 7)
			if item.icon == "profile" then drawProfile(ic, 16, WHITE)
			elseif item.icon == "cart" then drawCart(ic, 16, WHITE)
			elseif item.icon == "wallet" then drawWallet(ic, 16, WHITE, SELBG)
			else drawGear(ic, 16, WHITE, SELBG) end

			local tl = label(btn, item.title, 12, WHITE, Enum.Font.GothamBold)
			tl.Position = UDim2.new(0, 38, 0, 4); tl.Size = UDim2.new(1, -44, 0, 15); tl.ZIndex = 22
			local sl = label(btn, item.sub, 10, SUB)
			sl.Position = UDim2.new(0, 38, 0, 20); sl.Size = UDim2.new(1, -44, 0, 14); sl.ZIndex = 22

			btn.MouseButton1Click:Connect(function()
				selectPage(item.pageIdx)
				local pObj = pageMeta[item.pageIdx].page
				task.defer(function()
					if pObj:IsA("ScrollingFrame") and item.target:IsA("GuiObject") then
						local y = math.max(0, item.target.AbsolutePosition.Y - pObj.AbsolutePosition.Y + pObj.CanvasPosition.Y - 8)
						pObj.CanvasPosition = Vector2.new(0, math.min(y, math.max(0, pObj.AbsoluteCanvasSize.Y - pObj.AbsoluteSize.Y)))
					end
				end)
				search.Text = ""; popup.Visible = false; clearPopup()
			end)
		end
		popup.Size = UDim2.new(0, 232, 0, math.min(184, (#matches * 42) + 12))
		popup.Visible = true
	end

	search:GetPropertyChangedSignal("Text"):Connect(refresh)
	search.Focused:Connect(refresh)
end
setupSearch()

-- Tombol Logo D & Tombol Atas
local bar = mk("Frame", gui, {Size = UDim2.new(0, 54, 0, 54), Position = UDim2.new(0, 12, 0.4, 0), BackgroundColor3 = Color3.fromRGB(8, 10, 20), BorderSizePixel = 0})
corner(bar, 15); stroke(bar, ACCENT, 1.5)
if dAsset then
	mk("ImageLabel", bar, {BackgroundTransparency = 1, Image = dAsset, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5)})
else
	local t = label(bar, "D", 26, TXT, Enum.Font.GothamBlack); t.Size = UDim2.new(1, 0, 1, 0); t.TextXAlignment = Enum.TextXAlignment.Center
end
makeDraggable(bar, bar, function()
	main.Visible = not main.Visible
	if not main.Visible and searchPopupRef then searchPopupRef.Visible = false end
end)
miniBtn.MouseButton1Click:Connect(function()
	main.Visible = false
	if searchPopupRef then searchPopupRef.Visible = false end
end)
closeBtn.MouseButton1Click:Connect(function() getgenv().DignoStopAll(); gui:Destroy() end)

-- ===== AUTO LOAD CONFIG =====
local saved = loadConfigData()
if saved then
	isApplyingConfig = true
	for key, val in pairs(saved) do
		if type(val) == "boolean" and configState[key] ~= nil then configState[key] = val end
	end
	task.spawn(function()
		task.wait(0.35)
		for key, fn in pairs(toggleSetters) do
			if configState[key] == true then pcall(fn, true); task.wait(0.1) end
		end
		isApplyingConfig = false
		saveConfig()
	end)
end

print("DIGNO aktif. Klik logo D untuk membuka.")
