local ok, err = pcall(function()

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

-- matikan script auto buy lama yang berdiri sendiri (kalau masih jalan)
getgenv().AutoBuyEgg = false
getgenv().AutoBuyGear = false
getgenv().AutoBuyRun = (getgenv().AutoBuyRun or 0) + 1
getgenv().AutoSuperBerry = false
getgenv().AutoSuperBerryRun = (getgenv().AutoSuperBerryRun or 0) + 1

if getgenv().DignoGui then pcall(function() getgenv().DignoGui:Destroy() end) end
if getgenv().DignoStopAll then pcall(function() getgenv().DignoStopAll() end) end

-- ===== WARNA =====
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

-- ===== MUAT GAMBAR =====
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
	BoostFPS = false,
	AntiAFK = false,
	AutoRejoin = false,
	StrongAntiDeteksi = false,
	AutoBuyEgg = false,
	AutoBuyGear = false,
	AutoClaimMoney = false,
	Fishing = false,
	AutoSuperBerry = false,
}

local function ensureDignoFolder()
	if typeof(isfolder) == "function" and typeof(makefolder) == "function" then
		local okF, exists = pcall(isfolder, "Digno")
		if okF and not exists then
			pcall(makefolder, "Digno")
		end
	end
end

local function saveConfig()
	if isApplyingConfig then return end
	if typeof(writefile) ~= "function" then return end
	ensureDignoFolder()
	pcall(function()
		local encoded = HttpService:JSONEncode(configState)
		writefile(CONFIG_PATH, encoded)
	end)
end

local function loadConfigData()
	if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then
		return nil
	end
	local okF, exists = pcall(isfile, CONFIG_PATH)
	if not okF or not exists then return nil end

	local okR, raw = pcall(readfile, CONFIG_PATH)
	if not okR or type(raw) ~= "string" or raw == "" then return nil end

	local okD, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if okD and type(decoded) == "table" then
		return decoded
	end
	return nil
end

-- ===== IKON =====
local function baseZ(parent)
	local okZ, z = pcall(function() return parent.ZIndex end)
	return (okZ and type(z) == "number" and z > 0) and (z + 1) or 2
end

local function drawGear(parent, s, color, holeColor)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {
		Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2),
		BackgroundTransparency = 1, ZIndex = z,
	})
	for _, rot in ipairs({0, 45, 90, 135}) do
		local t = mk("Frame", g, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, s * 0.24, 0, s), BackgroundColor3 = color,
			BorderSizePixel = 0, Rotation = rot, ZIndex = z,
		})
		corner(t, 2)
	end
	local body = mk("Frame", g, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, s * 0.68, 0, s * 0.68), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 1,
	})
	corner(body, s)
	local hole = mk("Frame", g, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, s * 0.28, 0, s * 0.28), BackgroundColor3 = holeColor, BorderSizePixel = 0, ZIndex = z + 2,
	})
	corner(hole, s)
	return hole
end

local function drawCart(parent, s, color)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {
		Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2),
		BackgroundTransparency = 1, ZIndex = z,
	})
	local function bar(x, y, w, h, r)
		local f = mk("Frame", g, {
			Position = UDim2.new(0, x * s, 0, y * s), Size = UDim2.new(0, w * s, 0, h * s),
			BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
		})
		corner(f, r or 1)
		return f
	end
	bar(0.00, 0.10, 0.26, 0.09)
	bar(0.20, 0.10, 0.09, 0.50)
	bar(0.26, 0.22, 0.70, 0.34, 3)
	bar(0.26, 0.60, 0.62, 0.08)
	bar(0.30, 0.76, 0.17, 0.17, s)
	bar(0.68, 0.76, 0.17, 0.17, s)
end

local function drawWallet(parent, s, color, bgColor)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {
		Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2),
		BackgroundTransparency = 1, ZIndex = z,
	})
	local topFlap = mk("Frame", g, {
		Position = UDim2.new(0, s * 0.12, 0, s * 0.14),
		Size = UDim2.new(0, s * 0.68, 0, s * 0.22),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
	})
	corner(topFlap, 3)
	local body = mk("Frame", g, {
		Position = UDim2.new(0, s * 0.08, 0, s * 0.26),
		Size = UDim2.new(0, s * 0.84, 0, s * 0.58),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 1,
	})
	corner(body, 4)
	local pocket = mk("Frame", body, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -s * 0.04, 0.5, 0),
		Size = UDim2.new(0, s * 0.34, 0, s * 0.32),
		BackgroundColor3 = bgColor or SIDE, BorderSizePixel = 0, ZIndex = z + 2,
	})
	corner(pocket, 3)
	local clasp = mk("Frame", pocket, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, s * 0.11, 0, s * 0.11),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 3,
	})
	corner(clasp, s)
	return pocket
end

local function drawProfile(parent, s, color)
	local z = baseZ(parent)
	local g = mk("Frame", parent, {
		Size = UDim2.new(0, s, 0, s), Position = UDim2.new(0.5, -s / 2, 0.5, -s / 2),
		BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z,
	})
	local head = mk("Frame", g, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.12, 0),
		Size = UDim2.new(0, s * 0.38, 0, s * 0.38),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
	})
	corner(head, s)
	local shoulders = mk("Frame", g, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.54, 0),
		Size = UDim2.new(0, s * 0.76, 0, s * 0.52),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
	})
	corner(shoulders, s * 0.45)
end

local function drawEgg(parent)
	local z = baseZ(parent)
	local W = mk("Frame", parent, {
		Size = UDim2.new(0, 64, 0, 86), Position = UDim2.new(0.5, -32, 0.5, -43),
		BackgroundTransparency = 1, ZIndex = z,
	})
	local cream = Color3.fromRGB(245, 232, 205)
	local lower = mk("Frame", W, {Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(0, 64, 0, 62), BackgroundColor3 = cream, BorderSizePixel = 0, ZIndex = z})
	corner(lower, 32)
	local upper = mk("Frame", W, {Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(0, 48, 0, 56), BackgroundColor3 = cream, BorderSizePixel = 0, ZIndex = z})
	corner(upper, 24)
	for _, sp in ipairs({{14, 44, 10}, {38, 56, 8}, {28, 30, 7}, {20, 66, 6}}) do
		local d = mk("Frame", W, {
			Position = UDim2.new(0, sp[1], 0, sp[2]), Size = UDim2.new(0, sp[3], 0, sp[3]),
			BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = z + 1,
		})
		corner(d, sp[3])
	end
	local hl = mk("Frame", W, {
		Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(0, 9, 0, 16),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45,
		BorderSizePixel = 0, Rotation = 20, ZIndex = z + 2,
	})
	corner(hl, 5)
end

-- ===== FITUR 1: BOOST FPS =====
local EFFECTS = {
	"ParticleEmitter", "Trail", "Beam", "Fire", "Smoke",
	"Sparkles", "Highlight", "PointLight", "SpotLight",
	"SurfaceLight", "Explosion", "ForceField"
}
local function isEffect(v)
	for _, c in ipairs(EFFECTS) do
		if v:IsA(c) then return true end
	end
	return false
end
local function clean(v)
	if isEffect(v) then
		v:Destroy()
	elseif v:IsA("BasePart") then
		v.Material = Enum.Material.SmoothPlastic
		v.Reflectance = 0
		v.CastShadow = false
		if v:IsA("MeshPart") then v.TextureID = "" end
	elseif v:IsA("Decal") or v:IsA("Texture") then
		v.Transparency = 1
	elseif v:IsA("SurfaceAppearance") then
		v:Destroy()
	elseif v:IsA("SpecialMesh") then
		v.TextureId = ""
	end
end

local boostRun, boostConn = 0, nil
local origShadows = Lighting.GlobalShadows
local origQuality = nil
pcall(function() origQuality = settings().Rendering.QualityLevel end)

local function disableBoost()
	boostRun += 1
	if boostConn then boostConn:Disconnect() boostConn = nil end
	pcall(function() Lighting.GlobalShadows = origShadows end)
	if origQuality then
		pcall(function() settings().Rendering.QualityLevel = origQuality end)
	end
end

local function enableBoost()
	boostRun += 1
	local my = boostRun
	task.spawn(function()
		local n = 0
		for _, v in ipairs(workspace:GetDescendants()) do
			if boostRun ~= my then return end
			pcall(clean, v)
			n += 1
			if n % 300 == 0 then task.wait() end
		end
	end)
	boostConn = workspace.DescendantAdded:Connect(function(v)
		task.defer(pcall, clean, v)
	end)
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
		if v:IsA("PostEffect") or v:IsA("Atmosphere") then
			pcall(v.Destroy, v)
		end
	end
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
end

-- ===== FITUR 2: ANTI AFK =====
local afkConn = nil
local function disableAfk()
	if afkConn then afkConn:Disconnect() afkConn = nil end
end
local function enableAfk()
	disableAfk()
	afkConn = LP.Idled:Connect(function()
		pcall(function()
			VU:CaptureController()
			VU:ClickButton2(Vector2.new())
		end)
	end)
end

-- ===== FITUR 3: AUTO REJOIN =====
local rejoinRun, rejoinConns, rejoining = 0, {}, false
local function triggerRejoin(my)
	if rejoining or rejoinRun ~= my then return end
	rejoining = true
	task.spawn(function()
		for _ = 1, 5 do
			if rejoinRun ~= my then return end
			pcall(function()
				if #Players:GetPlayers() <= 1 then
					TeleportService:Teleport(game.PlaceId, LP)
				else
					TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
				end
			end)
			task.wait(8)
		end
		rejoining = false
	end)
end
local function disableRejoin()
	rejoinRun += 1
	for _, c in ipairs(rejoinConns) do pcall(function() c:Disconnect() end) end
	rejoinConns = {}
	rejoining = false
end
local function enableRejoin()
	disableRejoin()
	local my = rejoinRun
	table.insert(rejoinConns, GuiService.ErrorMessageChanged:Connect(function(msg)
		if msg and msg ~= "" then
			task.delay(2, function() triggerRejoin(my) end)
		end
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

-- ===== FITUR 3B: STRONG ANTI DETEKSI (AMAN UNTUK KONTROL & GUI) =====
local antiDetectActive = false
local antiDetectConns = {}

local STRICT_AC_PATTERNS = {
	"anticheat", "anti_cheat", "antidetect", "anti_detect",
	"exploit", "executor", "detection"
}

local function isStrictAntiCheatScript(inst)
	if not (inst:IsA("LocalScript") or inst:IsA("Script")) then
		return false
	end
	local lower = string.lower(inst.Name)
	for _, pat in ipairs(STRICT_AC_PATTERNS) do
		if string.find(lower, pat, 1, true) then
			return true
		end
	end
	return false
end

local function scanAndSoftenScripts(container)
	if not container then return end
	for _, desc in ipairs(container:GetDescendants()) do
		if isStrictAntiCheatScript(desc) then
			pcall(function() desc.Disabled = true end)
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
		if not antiDetectActive then return end
		task.defer(function()
			scanAndSoftenScripts(char)
		end)
	end))
end

-- ===== FITUR 4: AUTO BUY EGG =====
local PRIORITY = {}
local SKIP = {}
local BUY_DELAY, BUY_TIMEOUT, BUY_RETRY = 0.2, 5, 1

local buyRun, buyConns = 0, {}
local setBuyStatus = function(_) end
local setBuyLast = function(_) end

local function has(list, v)
	for i, x in ipairs(list) do if x == v then return i end end
end

local function parseStock(t)
	local n = t:match("([%d,]+)%s*Remaining")
	if n then return tonumber((n:gsub(",", ""))) end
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
	local remote, shop
	local check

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
				table.insert(buyConns, st:GetPropertyChangedSignal("Text"):Connect(function()
					task.defer(check)
				end))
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
			local t0 = os.clock()
			local success = false
			local amt = stock
			for _ = 1, 6 do
				if not alive() then break end
				local okc, res = pcall(function()
					return remote:InvokeServer(o, amt)
				end)
				if okc and res then
					local msg = string.format("%s x%d (%.2fs)", name, amt, os.clock() - t0)
					print("[AutoBuy] OK: " .. msg)
					setBuyLast("Terakhir: " .. msg)
					success = true
					break
				end
				amt = math.floor(amt / 2)
				if amt < 1 then break end
			end
			nextTry[name] = os.clock() + (success and 0.4 or BUY_RETRY)
			busy[name] = nil
		end)
	end

	check = function()
		if not alive() or not remote then return end
		local now = os.clock()
		local names = {}
		for name, lb in pairs(entries) do
			if lb then names[#names + 1] = name end
		end
		table.sort(names, function(a, b)
			local ia, ib = has(PRIORITY, a) or 999, has(PRIORITY, b) or 999
			if ia ~= ib then return ia < ib end
			return a < b
		end)
		for _, name in ipairs(names) do
			local lb = entries[name]
			if lb.Parent then
				local b = busy[name]
				if (not b or now - b > BUY_TIMEOUT) and now >= (nextTry[name] or 0) then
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
		if not remote or not shop then
			setBuyStatus("Status: toko tidak ditemukan")
			warn("[AutoBuy] Remote BuyEgg atau Workspace.EggShop.Eggs tidak ditemukan")
			return
		end

		local function scanShop()
			for _, egg in ipairs(shop:GetChildren()) do register(egg) end
		end
		scanShop()

		local startT, lastScan, reported = os.clock(), os.clock(), false
		while alive() do
			check()
			if os.clock() - lastScan > 3 then
				scanShop()
				lastScan = os.clock()
			end
			if not reported and os.clock() - startT > 3 then
				reported = true
				local n = 0
				for _, lb in pairs(entries) do if lb then n += 1 end end
				setBuyStatus("Status: aktif, " .. n .. " stand terbaca")
				print("[AutoBuy] stand terbaca: " .. n)
			end
			task.wait(BUY_DELAY)
		end
	end)
end

-- ===== FITUR 4B: AUTO BUY GEAR (SINKRON RESTOCK + AKUMULASI VALID) =====
local GEAR_ORDER = {
	"UpgradeComponent",
	"StrengthBerry",
	"LuckSoftware",
	"LuckSoftwarePlus",
	"SpeedSoftware",
	"BasicBox",
	"LuckSoftwarePro",
	"SpeedSoftwarePlus",
	"LuckSoftwareMax",
	"SuperBerry",
	"PetPerfume",
	"HypersonicSoftware",
	"Overclocker",
	"PetCollar",
}

local GEAR_MAX_ATTEMPT = {
	["UpgradeComponent"]   = 28,
	["StrengthBerry"]      = 20,
	["LuckSoftware"]       = 11,
	["LuckSoftwarePlus"]   = 11,
	["SpeedSoftware"]      = 20,
	["BasicBox"]           = 5,
	["LuckSoftwarePro"]    = 11,
	["SpeedSoftwarePlus"]  = 11,
	["LuckSoftwareMax"]    = 5,
	["SuperBerry"]         = 11,
	["PetPerfume"]         = 5,
	["HypersonicSoftware"] = 5,
	["Overclocker"]        = 5,
	["PetCollar"]          = 5,
}

local RESTOCK_PERIOD_SEC = 300
local POLL_INTERVAL_SEC  = 2

local gearRun = 0
local gearHistory = {}
for _, name in ipairs(GEAR_ORDER) do
	gearHistory[name] = 0
end
local setGearHistoryUI = function(_) end

local function resetGearHistory()
	for _, name in ipairs(GEAR_ORDER) do
		gearHistory[name] = 0
	end
	pcall(setGearHistoryUI, gearHistory)
end

local function addGearHistory(itemName, qty)
	if type(qty) ~= "number" or qty <= 0 then return end
	gearHistory[itemName] = (gearHistory[itemName] or 0) + qty
	pcall(setGearHistoryUI, gearHistory)
end

local function invokeGearPurchase(buyRemote, itemInst, qty)
	local okc, res = pcall(function()
		return buyRemote:InvokeServer(itemInst, qty)
	end)
	if not okc or res == nil or res == false then
		return 0
	end
	if type(res) == "number" then
		return math.max(0, math.floor(res))
	end
	if res == true then
		return qty
	end
	return 0
end

local function getRestockSlotId()
	local nowSec = os.time()
	return math.floor(nowSec / RESTOCK_PERIOD_SEC)
end

local function runGearSweepForSlot(slotId, myRun, itemsFolder, buyRemote, sweptSlots)
	if sweptSlots[slotId] then return end
	sweptSlots[slotId] = true

	for _, itemName in ipairs(GEAR_ORDER) do
		if gearRun ~= myRun or not getgenv().AutoBuyGear then break end
		local maxTry = GEAR_MAX_ATTEMPT[itemName] or 0
		if maxTry > 0 then
			local itemInst = itemsFolder:FindFirstChild(itemName)
			if itemInst then
				local boughtThisItem = 0
				local failStreak = 0
				for _ = 1, maxTry do
					if gearRun ~= myRun or not getgenv().AutoBuyGear then break end
					local got = invokeGearPurchase(buyRemote, itemInst, 1)
					if got > 0 then
						boughtThisItem += got
						failStreak = 0
					else
						failStreak += 1
						if failStreak >= 1 then
							break
						end
					end
				end
				if boughtThisItem > 0 and gearRun == myRun and getgenv().AutoBuyGear then
					addGearHistory(itemName, boughtThisItem)
				end
			end
		end
	end
end

local function disableGearBuy()
	gearRun += 1
	getgenv().AutoBuyGear = false
end

local function enableGearBuy()
	disableGearBuy()
	getgenv().AutoBuyGear = true
	resetGearHistory()
	local my = gearRun
	local function alive() return gearRun == my and getgenv().AutoBuyGear end

	task.spawn(function()
		local itemsFolder = RS:WaitForChild("Items", 10)
		local remFolder = RS:WaitForChild("Remotes", 10)
		local buyRemote = remFolder and remFolder:WaitForChild("BuyItem", 10)

		if not itemsFolder or not buyRemote then
			warn("[AutoBuyGear] Folder Items atau RemoteFunction BuyItem tidak ditemukan")
			getgenv().AutoBuyGear = false
			return
		end

		local sweptSlots = {}
		while alive() do
			local currentSlot = getRestockSlotId()
			if not sweptSlots[currentSlot] then
				runGearSweepForSlot(currentSlot, my, itemsFolder, buyRemote, sweptSlots)
			end
			task.wait(POLL_INTERVAL_SEC)
		end
	end)
end

-- ===== HELPER PLOT & PAPAN UANG TERKUMPUL =====
local function parseMoneyText(text)
	if not text then return 0 end
	local digitsOnly = string.gsub(tostring(text), "%D", "")
	return tonumber(digitsOnly) or 0
end

local function findPlayerPlot()
	local plotsFolder = workspace:FindFirstChild("Plots")
	if not plotsFolder then return nil end

	local targets = {string.upper(LP.Name), "ALDI"}
	for _, target in ipairs(targets) do
		for _, plot in ipairs(plotsFolder:GetChildren()) do
			local ownerAttr = plot:GetAttribute("Owner") or plot:GetAttribute("OwnerName")
			if ownerAttr and string.upper(tostring(ownerAttr)) == target then
				return plot
			end
			for _, desc in ipairs(plot:GetDescendants()) do
				if desc:IsA("TextLabel") and string.find(string.upper(desc.Text), target, 1, true) then
					return plot
				end
				if (desc:IsA("StringValue") or desc:IsA("ObjectValue")) and string.upper(tostring(desc.Value)) == target then
					return plot
				end
			end
		end
	end

	return plotsFolder:FindFirstChild("Plot")
end

local function getBoardMoneyValue()
	local plot = findPlayerPlot()
	if not plot then return 0 end
	local collectMoney = plot:FindFirstChild("CollectMoney")
	local moneyScreen = collectMoney and collectMoney:FindFirstChild("MoneyScreen")
	local moneyLabel = moneyScreen and moneyScreen:FindFirstChild("Money")
	if moneyLabel and moneyLabel:IsA("TextLabel") then
		return parseMoneyText(moneyLabel.Text)
	end
	return 0
end

-- ===== FITUR 5: AUTO CLAIM MONEY (<= 70B) =====
local CLAIM_THRESHOLD = 70000000000
local CLAIM_MIN_UNCLAIMED = 1000000000
local CLAIM_COOLDOWN = 3.0
local claimRun, isClaiming, lastClaimTime = 0, false, 0
local setClaimStatus = function(_) end
local setClaimLast = function(_) end

local function getLeaderstatsMoney()
	local leaderstats = LP:FindFirstChild("leaderstats")
	local money = leaderstats and leaderstats:FindFirstChild("Money")
	if money and (money:IsA("NumberValue") or money:IsA("IntValue")) then
		return money
	end
	return nil
end

local function getCollectComponents(plot)
	if not plot then return nil, nil end
	local collectMoney = plot:FindFirstChild("CollectMoney")
	if not collectMoney then return nil, nil end

	local trigger = collectMoney:FindFirstChild("CollectTrigger")
	local moneyScreen = collectMoney:FindFirstChild("MoneyScreen")
	local moneyLabel = moneyScreen and moneyScreen:FindFirstChild("Money")

	if trigger and trigger:IsA("BasePart") then
		return trigger, moneyLabel
	end
	return nil, nil
end

local function triggerCollect(triggerPart)
	local character = LP.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not triggerPart then return false end

	if typeof(firetouchinterest) == "function" then
		pcall(function()
			firetouchinterest(root, triggerPart, 0)
			task.wait(0.05)
			firetouchinterest(root, triggerPart, 1)
		end)
		return true
	end
	return false
end

local function disableClaim()
	claimRun += 1
	isClaiming = false
	setClaimStatus("Status: nonaktif")
end

local function enableClaim()
	disableClaim()
	local my = claimRun
	local function alive() return claimRun == my end
	setClaimStatus("Status: memantau (batas <= 70B)")

	task.spawn(function()
		local armed = false
		local wasAbove = true
		local initMoney = getLeaderstatsMoney()
		if initMoney then
			wasAbove = initMoney.Value > CLAIM_THRESHOLD
			if initMoney.Value <= CLAIM_THRESHOLD then
				armed = true
			end
		end

		while alive() do
			task.wait(0.5)
			if not alive() or isClaiming then continue end

			local moneyObj = getLeaderstatsMoney()
			if not moneyObj then continue end

			local balance = moneyObj.Value

			if balance > CLAIM_THRESHOLD then
				wasAbove = true
				armed = false
				if alive() then
					setClaimStatus("Status: standby (saldo > 70B)")
				end
				continue
			end

			if balance <= CLAIM_THRESHOLD and wasAbove then
				wasAbove = false
				armed = true
			end

			local now = os.clock()
			if armed and balance <= CLAIM_THRESHOLD and (now - lastClaimTime) >= CLAIM_COOLDOWN then
				local plot = findPlayerPlot()
				local trigger, moneyLabel = getCollectComponents(plot)
				if not trigger then continue end
				local unclaimed = moneyLabel and parseMoneyText(moneyLabel.Text) or 0
				if unclaimed < CLAIM_MIN_UNCLAIMED then
					if alive() then
						setClaimStatus("Status: saldo <= 70B (menunggu unclaimed)")
					end
					continue
				end

				isClaiming = true
				lastClaimTime = now
				local beforeBalance = balance
				if alive() then
					setClaimStatus("Status: mengklaim...")
				end
				if triggerCollect(trigger) then
					local elapsed = 0
					while elapsed < 3.5 and alive() do
						task.wait(0.25)
						elapsed += 0.25
						if moneyObj.Value ~= beforeBalance then break end
					end
				end
				local gained = math.max(0, moneyObj.Value - beforeBalance)
				if alive() then
					if gained > 0 then
						setClaimLast("Terakhir: +" .. tostring(gained))
					else
						setClaimLast("Terakhir: terpicu")
					end
					setClaimStatus("Status: selesai (berhenti sampai <= 70B lagi)")
				end
				armed = false
				if moneyObj.Value > CLAIM_THRESHOLD then
					wasAbove = true
				end
				task.wait(0.5)
				isClaiming = false
			end
		end
	end)
end

-- ===== FITUR 6: AUTO MATION - FISHING (TELEPORT KE KOTAK MANCING) =====
local fishRun, fishCharConn = 0, nil
local setFishStatus = function(_) end

local function findFishingPart(char)
	local plotsFolder = workspace:FindFirstChild("Plots")
	if not plotsFolder then return nil end

	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local chosen = nil
	local bestDist = math.huge
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		for _, desc in ipairs(plot:GetDescendants()) do
			if desc:IsA("BasePart") and (desc.Name == "FishStandPart" or desc.Name == "FishArea") then
				if hrp then
					local d = (desc.Position - hrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						chosen = desc
					end
				elseif desc.Name == "FishStandPart" then
					return desc
				elseif not chosen then
					chosen = desc
				end
			end
		end
	end
	return chosen
end

local function applyFishingTeleport(char)
	local targetChar = char or LP.Character
	local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	local part = findFishingPart(targetChar)
	if not part then return false end
	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	local destPos = Vector3.new(part.Position.X, part.Position.Y + (part.Size.Y * 0.5) + 2.5, part.Position.Z)
	pcall(function()
		if hum and hum.Sit then
			hum.Sit = false
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(destPos)
	end)
	return true
end

local function disableFish()
	fishRun += 1
	if fishCharConn then fishCharConn:Disconnect() fishCharConn = nil end
	setFishStatus("Status: nonaktif")
end

local function enableFish()
	disableFish()
	fishRun += 1
	local my = fishRun
	setFishStatus("Status: mencari kotak mancing...")

	task.spawn(function()
		local char = LP.Character or LP.CharacterAdded:Wait()
		char:WaitForChild("HumanoidRootPart", 15)
		if fishRun ~= my then return end
		task.wait(0.25)
		if applyFishingTeleport(char) and fishRun == my then
			setFishStatus("Status: aktif di kotak mancing")
		elseif fishRun == my then
			setFishStatus("Status: kotak mancing tidak ditemukan")
		end
	end)
	fishCharConn = LP.CharacterAdded:Connect(function(newChar)
		task.spawn(function()
			newChar:WaitForChild("HumanoidRootPart", 15)
			if fishRun ~= my then return end
			task.wait(0.6)
			if applyFishingTeleport(newChar) and fishRun == my then
				setFishStatus("Status: aktif di kotak mancing")
			end
		end)
	end)
end

-- ===== FITUR 7: AUTO SUPER BERRY (JARAK JAUH + VALIDASI BUFF + STOP DI MAX CAP 1T) =====
local BERRY_DURATION_SEC = 900
local BERRY_CHECK_STEP_SEC = 1
local BERRY_MAX_BOARD_CAP = 1000000000000
local berryRun = 0
local setBerryStatus = function(_) end
local setBerryLast = function(_) end
local setBerrySwitchUI = function(_, _) end

local berryEnv = (typeof(getgenv) == "function" and getgenv()) or _G
if berryEnv.LastBerryUserId ~= LP.UserId then
	berryEnv.LastBerryUserId = LP.UserId
	berryEnv.SuperBerryExpireAt = 0
	berryEnv.SuperBerryVerified = false
end
berryEnv.SuperBerryExpireAt = tonumber(berryEnv.SuperBerryExpireAt) or 0

local function isBoardMaxCapReached()
	return getBoardMoneyValue() >= BERRY_MAX_BOARD_CAP
end

local function getSuperBerryTimerLabel()
	local okL, lbl = pcall(function()
		return PlayerGui:WaitForChild("Main", 5)
			:WaitForChild("EventFrame", 5)
			:WaitForChild("Events", 5)
			:WaitForChild("SuperBerry", 5)
			:WaitForChild("Frame", 5)
			:WaitForChild("Timer", 5)
	end)
	if okL and lbl and lbl:IsA("TextLabel") then
		return lbl
	end
	return nil
end

local function parseBerryTimerText(txt)
	if type(txt) ~= "string" then return 0 end
	local clean = string.gsub(txt, "%s+", "")
	local h, m, s = string.match(clean, "^(%d+):(%d%d):(%d%d)$")
	if h and m and s then
		return (tonumber(h) or 0) * 3600 + (tonumber(m) or 0) * 60 + (tonumber(s) or 0)
	end
	local mm, ss = string.match(clean, "^(%d+):(%d%d)$")
	if mm and ss then
		return (tonumber(mm) or 0) * 60 + (tonumber(ss) or 0)
	end
	return 0
end

local function readRemainingBerryFromGame()
	local lbl = getSuperBerryTimerLabel()
	if lbl and lbl.Visible then
		local sec = parseBerryTimerText(lbl.Text)
		if sec > 0 then
			return sec
		end
	end
	return 0
end

local function getRemainingBerrySeconds()
	local now = os.time()
	local fromGen = math.max(0, (tonumber(berryEnv.SuperBerryExpireAt) or 0) - now)
	local fromGame = readRemainingBerryFromGame()

	if fromGame > 0 then
		if fromGen <= 0 or math.abs(fromGame - fromGen) > 3 then
			berryEnv.SuperBerryExpireAt = now + fromGame
		end
		return fromGame
	end

	if fromGen > 0 and fromGen <= BERRY_DURATION_SEC and berryEnv.SuperBerryVerified then
		return fromGen
	end

	return 0
end

local function getUseItemRemote()
	local okR, rem = pcall(function()
		local remotes = RS:FindFirstChild("Remotes")
		if remotes and remotes:FindFirstChild("UseItem") then
			return remotes.UseItem
		end
		return RS:FindFirstChild("UseItem", true)
	end)
	return okR and rem or nil
end

local function findBerryInstance()
	local names = {"SuperBerry", "Super Berry"}
	local folders = {
		LP:FindFirstChild("Backpack"),
		RS:FindFirstChild("Items"),
	}
	for _, folder in ipairs(folders) do
		if folder then
			for _, n in ipairs(names) do
				local found = folder:FindFirstChild(n)
				if found then return found end
			end
			for _, it in ipairs(folder:GetChildren()) do
				if string.find(string.lower(it.Name), "berry", 1, true) then
					return it
				end
			end
		end
	end
	return nil
end

local function useSuperBerryRemoteDistance()
	if isBoardMaxCapReached() then
		return false, nil, 0
	end

	local rem = getUseItemRemote()
	if not rem then
		warn("[AutoSuperBerry] Remote UseItem tidak ditemukan.")
		return false, nil, 0
	end

	local beforeRem = readRemainingBerryFromGame()
	local berryInst = findBerryInstance()

	local targets = {"SuperBerry", "Super Berry"}
	if berryInst and not table.find(targets, berryInst.Name) then
		table.insert(targets, 1, berryInst.Name)
	end

	local argBuilders = {}
	for _, tName in ipairs(targets) do
		table.insert(argBuilders, function() return {tName, 1} end)
		table.insert(argBuilders, function() return {tName} end)
		table.insert(argBuilders, function() return {{ItemName = tName, Amount = 1}} end)
		table.insert(argBuilders, function() return {{Name = tName, Quantity = 1}} end)
	end
	if berryInst then
		table.insert(argBuilders, function() return {berryInst, 1} end)
		table.insert(argBuilders, function() return {berryInst} end)
	end

	for _, buildArgs in ipairs(argBuilders) do
		if isBoardMaxCapReached() then
			return false, nil, 0
		end

		local args = buildArgs()
		local okCall, res = pcall(function()
			if rem:IsA("RemoteFunction") then
				return rem:InvokeServer(table.unpack(args))
			elseif rem:IsA("RemoteEvent") then
				rem:FireServer(table.unpack(args))
				return true
			end
			return false
		end)

		if okCall and res ~= false and res ~= nil then
			local confirmedSec = 0
			for _ = 1, 6 do
				task.wait(0.25)
				local curGameRem = readRemainingBerryFromGame()
				if curGameRem > beforeRem + 1 or (beforeRem == 0 and curGameRem >= 60) then
					confirmedSec = curGameRem
					break
				end
			end

			if confirmedSec > 0 then
				local usedLabel = (typeof(args[1]) == "Instance" and args[1].Name)
					or (type(args[1]) == "string" and args[1])
					or "SuperBerry"
				return true, usedLabel, confirmedSec
			end
		end
	end

	return false, nil, 0
end

local function disableSuperBerry()
	berryRun += 1
	berryEnv.AutoSuperBerry = false
	berryEnv.AutoSuperBerryRun = berryRun
	pcall(setBerrySwitchUI, false, false)
	setBerryStatus("Status: nonaktif")
end

local function stopSuperBerryAtMaxCap()
	berryRun += 1
	berryEnv.AutoSuperBerry = false
	berryEnv.AutoSuperBerryRun = berryRun
	pcall(setBerrySwitchUI, false, false)
	setBerryLast("Terakhir: dihentikan (papan >= 1,000,000,000,000)")
	setBerryStatus("Status: stop total (max cap 1T tercapai)")
end

local function enableSuperBerry()
	disableSuperBerry()

	if isBoardMaxCapReached() then
		stopSuperBerryAtMaxCap()
		return
	end

	berryRun += 1
	local my = berryRun
	berryEnv.AutoSuperBerry = true
	berryEnv.AutoSuperBerryRun = my
	pcall(setBerrySwitchUI, true, false)
	local function alive() return berryRun == my and berryEnv.AutoSuperBerry end

	setBerryStatus("Status: memantau durasi & max cap 1T...")

	task.spawn(function()
		while alive() do
			if isBoardMaxCapReached() then
				stopSuperBerryAtMaxCap()
				break
			end

			local char = LP.Character or LP.CharacterAdded:Wait()
			char:WaitForChild("HumanoidRootPart", 15)
			if not alive() then break end

			if isBoardMaxCapReached() then
				stopSuperBerryAtMaxCap()
				break
			end

			local remSec = getRemainingBerrySeconds()
			if remSec > 0 then
				berryEnv.SuperBerryVerified = true
				while alive() and getRemainingBerrySeconds() > 0 do
					if isBoardMaxCapReached() then
						stopSuperBerryAtMaxCap()
						return
					end
					local cur = getRemainingBerrySeconds()
					setBerryStatus(string.format("Status: aktif (sisa %02d:%02d)", math.floor(cur / 60), cur % 60))
					task.wait(BERRY_CHECK_STEP_SEC)
				end
			end

			if not alive() then break end

			if isBoardMaxCapReached() then
				stopSuperBerryAtMaxCap()
				break
			end

			berryEnv.SuperBerryVerified = false
			berryEnv.SuperBerryExpireAt = 0
			setBerryStatus("Status: memakai 1 Super Berry jarak jauh...")

			local okUse, usedName, confirmedSec = useSuperBerryRemoteDistance()
			if not alive() then break end

			if isBoardMaxCapReached() then
				stopSuperBerryAtMaxCap()
				break
			end

			if okUse and confirmedSec > 0 then
				berryEnv.SuperBerryVerified = true
				berryEnv.SuperBerryExpireAt = os.time() + confirmedSec
				setBerryLast("Terakhir: 1x " .. tostring(usedName or "SuperBerry") .. " (terkonfirmasi)")
				setBerryStatus(string.format("Status: aktif (sisa %02d:%02d)", math.floor(confirmedSec / 60), confirmedSec % 60))
				task.wait(2)
			else
				berryEnv.SuperBerryVerified = false
				berryEnv.SuperBerryExpireAt = 0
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

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "DignoMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local okH, hui = pcall(function() return gethui() end)
gui.Parent = (okH and hui) or PlayerGui
getgenv().DignoGui = gui

local main = mk("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0.6, 0, 0.78, 0), BackgroundColor3 = BG,
	BorderSizePixel = 0, ClipsDescendants = false, Visible = false,
})
corner(main, 14); stroke(main, LINE, 1.5); gradient(main)

local mainClip = mk("Frame", main, {
	Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
	BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1,
})
corner(mainClip, 14)

-- Bar atas
local top = mk("Frame", mainClip, {
	Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = TOP,
	BorderSizePixel = 0, ZIndex = 3,
})
mk("Frame", top, {
	Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 3,
})

if textAsset then
	mk("ImageLabel", top, {
		BackgroundTransparency = 1, Image = textAsset, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.new(0, 96, 0, 32), Position = UDim2.new(0, 10, 0, 7), ZIndex = 4,
	})
else
	local t = label(top, "DIGNO", 20, TXT, Enum.Font.GothamBlack)
	t.Size = UDim2.new(0, 96, 1, 0); t.Position = UDim2.new(0, 12, 0, 0); t.ZIndex = 4
end

local crumb = label(top, "/ Egg Tycoon", 12, SUB)
crumb.Size = UDim2.new(0, 100, 1, 0); crumb.Position = UDim2.new(0, 114, 0, 0); crumb.ZIndex = 4

local ver = mk("TextLabel", top, {
	Size = UDim2.new(0, 44, 0, 20), Position = UDim2.new(0, 214, 0.5, -10),
	BackgroundColor3 = CARD, Text = "v1.0", TextSize = 11, TextColor3 = SUB,
	Font = Enum.Font.GothamSemibold, ZIndex = 4,
})
corner(ver, 10); stroke(ver, LINE)

local function topBtn(text, x, color)
	local b = mk("TextButton", top, {
		Size = UDim2.new(0, 28, 0, 26), Position = UDim2.new(1, x, 0.5, -13),
		BackgroundColor3 = color, Text = text, TextColor3 = TXT,
		Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 4,
	})
	corner(b, 8)
	return b
end
local closeBtn = topBtn("X", -38, Color3.fromRGB(190, 50, 60))
local miniBtn = topBtn("-", -72, OFFC)

local search = mk("TextBox", top, {
	Size = UDim2.new(0, 130, 0, 26), Position = UDim2.new(1, -214, 0.5, -13),
	BackgroundColor3 = CARD, Text = "", PlaceholderText = "Search", PlaceholderColor3 = SUB,
	TextColor3 = TXT, Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false,
	ZIndex = 5,
})
corner(search, 8); stroke(search, LINE)

makeDraggable(top, main)

-- Sidebar
local side = mk("Frame", mainClip, {
	Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(0, 54, 1, -46),
	BackgroundColor3 = SIDE, BorderSizePixel = 0, ZIndex = 2,
})
mk("Frame", side, {
	Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
	BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 2,
})

local gearBtn = mk("TextButton", side, {
	Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 10),
	BackgroundColor3 = SELBG, Text = "", AutoButtonColor = false, ZIndex = 4,
})
corner(gearBtn, 10)
local gearHole = drawGear(gearBtn, 22, TXT, SELBG)

local cartBtn = mk("TextButton", side, {
	Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 54),
	BackgroundColor3 = SIDE, Text = "", AutoButtonColor = false, ZIndex = 4,
})
corner(cartBtn, 10)
drawCart(cartBtn, 22, TXT)

local walletBtn = mk("TextButton", side, {
	Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 98),
	BackgroundColor3 = SIDE, Text = "", AutoButtonColor = false, ZIndex = 4,
})
corner(walletBtn, 10)
local walletPocket = drawWallet(walletBtn, 22, TXT, SIDE)

local profileBtn = mk("TextButton", side, {
	Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0.5, -19, 0, 142),
	BackgroundColor3 = SIDE, Text = "", AutoButtonColor = false, ZIndex = 4,
})
corner(profileBtn, 10)
drawProfile(profileBtn, 22, TXT)

-- Area isi
local content = mk("Frame", mainClip, {
	Position = UDim2.new(0, 64, 0, 54), Size = UDim2.new(1, -74, 1, -62),
	BackgroundTransparency = 1, ZIndex = 2,
})

local toggleSetters = {}

local function makeSwitch(parent, pos, onChange, configKey)
	local on = false
	local track = mk("TextButton", parent, {
		Text = "", AutoButtonColor = false, Size = UDim2.new(0, 46, 0, 24),
		Position = pos, BackgroundColor3 = OFFC,
	})
	corner(track, 12)
	local knob = mk("Frame", track, {
		Size = UDim2.new(0, 20, 0, 20), BackgroundColor3 = Color3.new(1, 1, 1),
		Position = UDim2.new(0, 2, 0.5, -10),
	})
	corner(knob, 10)

	local function setVisual(state)
		on = state and true or false
		tween(track, {BackgroundColor3 = on and ACCENT or OFFC})
		tween(knob, {Position = on and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)})
	end

	local function applyState(state, runCallback)
		local target = state and true or false
		setVisual(target)
		if configKey then
			configState[configKey] = target
			saveConfig()
		end
		if runCallback and onChange then
			onChange(target)
		end
	end

	track.MouseButton1Click:Connect(function()
		applyState(not on, true)
	end)

	return applyState
end

-- ===== HALAMAN 1: FITUR (gear) =====
local pageFeat = mk("Frame", content, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = true})
local title1 = label(pageFeat, "Fitur", 18, TXT, Enum.Font.GothamBold)
title1.Size = UDim2.new(0.6, 0, 0, 28)

local card1 = mk("Frame", pageFeat, {
	Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 1, -34),
	BackgroundColor3 = CARD, BorderSizePixel = 0,
})
corner(card1, 12); stroke(card1, LINE)

local head1 = label(card1, "FITUR", 12, ACCENT, Enum.Font.GothamBold)
head1.Position = UDim2.new(0, 14, 0, 0); head1.Size = UDim2.new(1, -28, 0, 32)

local body = mk("ScrollingFrame", card1, {
	Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 1, -38),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	ScrollBarImageColor3 = ACCENT, AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
})
mk("UIListLayout", body, {SortOrder = Enum.SortOrder.LayoutOrder})

local function addToggleRow(text, sub, onChange, configKey)
	local row = mk("Frame", body, {Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1})
	row.LayoutOrder = #body:GetChildren()
	mk("Frame", row, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})

	local l = label(row, text, 14, TXT) l.Size = UDim2.new(0.7, 0, 0, 24); l.Position = UDim2.new(0, 6, 0, 6)
	local s = label(row, sub, 11, SUB) s.Size = UDim2.new(0.7, 0, 0, 16); s.Position = UDim2.new(0, 6, 0, 28)

	local applyFn = makeSwitch(row, UDim2.new(1, -54, 0.5, -12), function(on)
		s.Text = sub .. (on and " [aktif]" or "")
		onChange(on)
	end, configKey)

	if configKey then
		toggleSetters[configKey] = function(state)
			s.Text = sub .. (state and " [aktif]" or "")
			applyFn(state, true)
		end
	end
end

addToggleRow("Boost FPS", "Hapus efek, texture, bayangan", function(on)
	if on then enableBoost() else disableBoost() end
end, "BoostFPS")
addToggleRow("Anti AFK", "Cegah kick karena diam 20 menit", function(on)
	if on then enableAfk() else disableAfk() end
end, "AntiAFK")
addToggleRow("Auto Rejoin", "Masuk ulang saat disconnect", function(on)
	if on then enableRejoin() else disableRejoin() end
end, "AutoRejoin")
addToggleRow("Strong Anti Deteksi", "Nonaktifkan script deteksi spesifik (aman)", function(on)
	if on then enableAntiDetect() else disableAntiDetect() end
end, "StrongAntiDeteksi")

-- ===== HALAMAN 2: AUTO BUY EGG + AUTO BUY GEAR DI BAWAHNYA =====
local pageBuy = mk("ScrollingFrame", content, {
	Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false,
	BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
})
mk("UIListLayout", pageBuy, {
	Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
})

local title2 = label(pageBuy, "Auto Buy Egg", 18, WHITE, Enum.Font.GothamBold)
title2.Size = UDim2.new(1, 0, 0, 28)
title2.LayoutOrder = 1

-- Kartu Auto Buy Egg
local card2 = mk("Frame", pageBuy, {
	Size = UDim2.new(1, 0, 0, 184), LayoutOrder = 2,
	BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true,
})
corner(card2, 12); stroke(card2, LINE)

local disc = mk("Frame", card2, {
	Position = UDim2.new(0, 14, 0.5, -55), Size = UDim2.new(0, 110, 0, 110),
	BackgroundColor3 = Color3.fromRGB(18, 28, 62), BorderSizePixel = 0,
})
corner(disc, 55); stroke(disc, ACCENT, 1.5)
if eggAsset then
	mk("ImageLabel", disc, {
		BackgroundTransparency = 1, Image = eggAsset, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.new(1, -20, 1, -20), Position = UDim2.new(0, 10, 0, 10),
	})
else
	drawEgg(disc)
end

local rp = mk("Frame", card2, {
	Position = UDim2.new(0, 140, 0, 0), Size = UDim2.new(1, -154, 1, 0), BackgroundTransparency = 1,
})

local desc = label(rp, "Beli otomatis semua telur yang restock, sebanyak stok yang tersedia.", 12, SUB)
desc.Position = UDim2.new(0, 0, 0, 12); desc.Size = UDim2.new(1, 0, 0, 52)
desc.TextWrapped = true; desc.TextYAlignment = Enum.TextYAlignment.Top

local buyRow = mk("Frame", rp, {Position = UDim2.new(0, 0, 0, 70), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1})
mk("Frame", buyRow, {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local rowLbl = label(buyRow, "Auto Buy Egg", 14, TXT)
rowLbl.Size = UDim2.new(0.6, 0, 1, 0)

local statusLb = label(rp, "Status: nonaktif", 12, TXT)
statusLb.Position = UDim2.new(0, 0, 0, 118); statusLb.Size = UDim2.new(1, 0, 0, 20)

local lastLb = label(rp, "Terakhir: -", 12, SUB)
lastLb.Position = UDim2.new(0, 0, 0, 140); lastLb.Size = UDim2.new(1, 0, 0, 36)
lastLb.TextWrapped = true; lastLb.TextYAlignment = Enum.TextYAlignment.Top

setBuyStatus = function(t) statusLb.Text = t end
setBuyLast = function(t) lastLb.Text = t end

local applyBuySwitch = makeSwitch(buyRow, UDim2.new(1, -46, 0.5, -12), function(on)
	getgenv().AutoBuyEgg = on
	if on then
		setBuyLast("Terakhir: -")
		enableBuy()
	else
		disableBuy()
		setBuyStatus("Status: nonaktif")
	end
end, "AutoBuyEgg")

toggleSetters.AutoBuyEgg = function(state)
	applyBuySwitch(state, true)
end

-- Kartu Auto Buy Gear di bawah Auto Buy Egg
local gearLineCount = #GEAR_ORDER + 1
local gearHistBoxHeight = gearLineCount * 16 + 10
local gearCardHeight = 46 + 1 + gearHistBoxHeight

local gearCard = mk("Frame", pageBuy, {
	Name = "AutoBuyGearCard",
	Size = UDim2.new(1, 0, 0, gearCardHeight),
	LayoutOrder = 3,
	BackgroundColor3 = CARD,
	BorderSizePixel = 0,
	ClipsDescendants = true,
})
corner(gearCard, 12); stroke(gearCard, LINE)

local gearRow = mk("Frame", gearCard, {
	Name = "GearRow",
	Position = UDim2.new(0, 14, 0, 0),
	Size = UDim2.new(1, -28, 0, 46),
	BackgroundTransparency = 1,
})

local gearCartIcon = mk("Frame", gearRow, {
	Position = UDim2.new(0, 0, 0.5, -11),
	Size = UDim2.new(0, 22, 0, 22),
	BackgroundTransparency = 1,
})
drawCart(gearCartIcon, 20, WHITE)

local gearRowTitle = label(gearRow, "Auto Buy Gear", 14, WHITE, Enum.Font.GothamBold)
gearRowTitle.Position = UDim2.new(0, 28, 0, 0)
gearRowTitle.Size = UDim2.new(1, -82, 1, 0)

local applyGearSwitch = makeSwitch(gearRow, UDim2.new(1, -46, 0.5, -12), function(on)
	if on then
		enableGearBuy()
	else
		disableGearBuy()
	end
end, "AutoBuyGear")

toggleSetters.AutoBuyGear = function(state)
	applyGearSwitch(state, true)
end

mk("Frame", gearCard, {
	Name = "GearDivider",
	Position = UDim2.new(0, 14, 0, 46),
	Size = UDim2.new(1, -28, 0, 1),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.65,
	BorderSizePixel = 0,
})

local gearHistLabel = label(gearCard, "", 11, WHITE, Enum.Font.GothamBold)
gearHistLabel.Name = "GearHistoryLabel"
gearHistLabel.Position = UDim2.new(0, 14, 0, 51)
gearHistLabel.Size = UDim2.new(1, -28, 0, gearHistBoxHeight - 4)
gearHistLabel.TextYAlignment = Enum.TextYAlignment.Top

setGearHistoryUI = function(histTbl)
	local lines = {}
	local total = 0
	for _, itemName in ipairs(GEAR_ORDER) do
		local val = (histTbl and histTbl[itemName]) or 0
		total += val
		table.insert(lines, string.format("%s: %d", itemName, val))
	end
	table.insert(lines, string.format("Total: %d", total))
	gearHistLabel.Text = table.concat(lines, "\n")
end
setGearHistoryUI(gearHistory)

-- ===== HALAMAN 3: AUTO CLAIM MONEY (dompet) =====
local pageClaim = mk("Frame", content, {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false})
local title3 = label(pageClaim, "Auto Claim Money", 18, TXT, Enum.Font.GothamBold)
title3.Size = UDim2.new(0.7, 0, 0, 28)

local card3 = mk("Frame", pageClaim, {
	Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 1, -34),
	BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true,
})
corner(card3, 12); stroke(card3, LINE)

local claimDesc = label(card3, "Klaim otomatis uang dari base saat saldo tas menyentuh <= 70B, lalu berhenti sampai turun ke 70B lagi.", 12, SUB)
claimDesc.Position = UDim2.new(0, 16, 0, 14); claimDesc.Size = UDim2.new(1, -32, 0, 44)
claimDesc.TextWrapped = true; claimDesc.TextYAlignment = Enum.TextYAlignment.Top

local claimRow = mk("Frame", card3, {Position = UDim2.new(0, 16, 0, 66), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1})
mk("Frame", claimRow, {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local claimRowLbl = label(claimRow, "Auto Claim Money", 14, TXT)
claimRowLbl.Size = UDim2.new(0.65, 0, 1, 0)

local claimStatusLb = label(card3, "Status: nonaktif", 12, TXT)
claimStatusLb.Position = UDim2.new(0, 16, 0, 118); claimStatusLb.Size = UDim2.new(1, -32, 0, 20)

local claimLastLb = label(card3, "Terakhir: -", 12, SUB)
claimLastLb.Position = UDim2.new(0, 16, 0, 140); claimLastLb.Size = UDim2.new(1, -32, 0, 36)
claimLastLb.TextWrapped = true; claimLastLb.TextYAlignment = Enum.TextYAlignment.Top

setClaimStatus = function(t) claimStatusLb.Text = t end
setClaimLast = function(t) claimLastLb.Text = t end

local applyClaimSwitch = makeSwitch(claimRow, UDim2.new(1, -46, 0.5, -12), function(on)
	if on then
		setClaimLast("Terakhir: -")
		enableClaim()
	else
		disableClaim()
	end
end, "AutoClaimMoney")

toggleSetters.AutoClaimMoney = function(state)
	applyClaimSwitch(state, true)
end

-- ===== HALAMAN 4: AUTO MATION (profil manusia) =====
local pageAuto = mk("ScrollingFrame", content, {
	Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false,
	BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
})
mk("UIListLayout", pageAuto, {
	Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
})

local title4 = label(pageAuto, "AUTO MATION", 18, TXT, Enum.Font.GothamBold)
title4.Size = UDim2.new(0.8, 0, 0, 28)
title4.LayoutOrder = 1

-- Kartu Fishing
local card4 = mk("Frame", pageAuto, {
	Size = UDim2.new(1, 0, 0, 118), LayoutOrder = 2,
	BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true,
})
corner(card4, 12); stroke(card4, LINE)

local fishRow = mk("Frame", card4, {Position = UDim2.new(0, 16, 0, 14), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1})
mk("Frame", fishRow, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0})
local fishRowLbl = label(fishRow, "Fishing", 14, TXT, Enum.Font.GothamSemibold)
fishRowLbl.Size = UDim2.new(0.65, 0, 1, 0)

local fishNote = label(card4, "must be in Beach zone", 10, NOTEBLUE, Enum.Font.Gotham)
fishNote.Position = UDim2.new(0, 16, 0, 62); fishNote.Size = UDim2.new(1, -32, 0, 16)
fishNote.TextWrapped = true; fishNote.TextYAlignment = Enum.TextYAlignment.Center

local fishStatusLb = label(card4, "Status: nonaktif", 12, SUB)
fishStatusLb.Position = UDim2.new(0, 16, 0, 84); fishStatusLb.Size = UDim2.new(1, -32, 0, 20)

setFishStatus = function(t) fishStatusLb.Text = t end

local applyFishSwitch = makeSwitch(fishRow, UDim2.new(1, -46, 0.5, -12), function(on)
	if on then
		enableFish()
	else
		disableFish()
	end
end, "Fishing")

toggleSetters.Fishing = function(state)
	applyFishSwitch(state, true)
end

-- Kartu Auto Super Berry di bagian AUTO MATION (ikon profil)
local berryCard = mk("Frame", pageAuto, {
	Name = "AutoSuperBerryCard",
	Size = UDim2.new(1, 0, 0, 148), LayoutOrder = 3,
	BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true,
})
corner(berryCard, 12); stroke(berryCard, LINE)

local berryRow = mk("Frame", berryCard, {
	Name = "BerryRow",
	Position = UDim2.new(0, 16, 0, 14), Size = UDim2.new(1, -32, 0, 42), BackgroundTransparency = 1,
})
mk("Frame", berryRow, {
	Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = LINE, BackgroundTransparency = 0.5, BorderSizePixel = 0,
})
local berryRowLbl = label(berryRow, "Auto Super Berry", 14, TXT, Enum.Font.GothamSemibold)
berryRowLbl.Size = UDim2.new(0.65, 0, 1, 0)

local berryNote = label(berryCard, "15m/buah • stop total jika papan >= 1,000,000,000,000 (1T)", 10, NOTEBLUE, Enum.Font.Gotham)
berryNote.Position = UDim2.new(0, 16, 0, 62); berryNote.Size = UDim2.new(1, -32, 0, 16)
berryNote.TextWrapped = true; berryNote.TextYAlignment = Enum.TextYAlignment.Center

local berryStatusLb = label(berryCard, "Status: nonaktif", 12, TXT)
berryStatusLb.Position = UDim2.new(0, 16, 0, 84); berryStatusLb.Size = UDim2.new(1, -32, 0, 20)

local berryLastLb = label(berryCard, "Terakhir: -", 12, SUB)
berryLastLb.Position = UDim2.new(0, 16, 0, 108); berryLastLb.Size = UDim2.new(1, -32, 0, 24)
berryLastLb.TextWrapped = true; berryLastLb.TextYAlignment = Enum.TextYAlignment.Top

setBerryStatus = function(t) berryStatusLb.Text = t end
setBerryLast = function(t) berryLastLb.Text = t end

local applyBerrySwitch = makeSwitch(berryRow, UDim2.new(1, -46, 0.5, -12), function(on)
	if on then
		setBerryLast("Terakhir: -")
		enableSuperBerry()
	else
		disableSuperBerry()
	end
end, "AutoSuperBerry")

setBerrySwitchUI = function(state, runCallback)
	applyBerrySwitch(state, runCallback or false)
end

toggleSetters.AutoSuperBerry = function(state)
	applyBerrySwitch(state, true)
end

-- ===== PINDAH HALAMAN =====
local pages = {pageFeat, pageBuy, pageClaim, pageAuto}
local function selectPage(i)
	for j, p in ipairs(pages) do p.Visible = (j == i) end
	local c1 = (i == 1) and SELBG or SIDE
	local c2 = (i == 2) and SELBG or SIDE
	local c3 = (i == 3) and SELBG or SIDE
	local c4 = (i == 4) and SELBG or SIDE
	gearBtn.BackgroundColor3 = c1
	gearHole.BackgroundColor3 = c1
	cartBtn.BackgroundColor3 = c2
	walletBtn.BackgroundColor3 = c3
	walletPocket.BackgroundColor3 = c3
	profileBtn.BackgroundColor3 = c4
end
gearBtn.MouseButton1Click:Connect(function() selectPage(1) end)
cartBtn.MouseButton1Click:Connect(function() selectPage(2) end)
walletBtn.MouseButton1Click:Connect(function() selectPage(3) end)
profileBtn.MouseButton1Click:Connect(function() selectPage(4) end)
selectPage(1)

-- ===== SEARCH BAR DROPDOWN (AUTO-DETECT FITUR BARU TANPA UPDATE MANUAL) =====
local searchPopup = mk("ScrollingFrame", main, {
	Name = "SearchPopup",
	Position = UDim2.new(1, -244, 0, 44),
	Size = UDim2.new(0, 232, 0, 176),
	BackgroundColor3 = TOP,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	Visible = false,
	ZIndex = 20,
})
corner(searchPopup, 10); stroke(searchPopup, ACCENT, 1.2)
mk("UIListLayout", searchPopup, {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
})
mk("UIPadding", searchPopup, {
	PaddingTop = UDim.new(0, 6),
	PaddingBottom = UDim.new(0, 6),
	PaddingLeft = UDim.new(0, 6),
	PaddingRight = UDim.new(0, 6),
})

local pageMeta = {
	[1] = {page = pageFeat, name = "Fitur", iconType = "gear"},
	[2] = {page = pageBuy,  name = "Shop",  iconType = "cart"},
	[3] = {page = pageClaim,name = "Wallet",iconType = "wallet"},
	[4] = {page = pageAuto, name = "AUTO MATION", iconType = "profile"},
}

local function clearSearchPopup()
	for _, ch in ipairs(searchPopup:GetChildren()) do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
end

local function createSearchIcon(parent, iconType)
	local holder = mk("Frame", parent, {
		Size = UDim2.new(0, 26, 0, 26),
		Position = UDim2.new(0, 6, 0.5, -13),
		BackgroundColor3 = SELBG,
		BorderSizePixel = 0,
		ZIndex = 22,
	})
	corner(holder, 7)
	if iconType == "profile" then
		drawProfile(holder, 16, WHITE)
	elseif iconType == "cart" then
		drawCart(holder, 16, WHITE)
	elseif iconType == "wallet" then
		drawWallet(holder, 16, WHITE, SELBG)
	else
		drawGear(holder, 16, WHITE, SELBG)
	end
end

local function scrollToTarget(pageIdx, targetObj)
	selectPage(pageIdx)
	local meta = pageMeta[pageIdx]
	local pageObj = meta and meta.page
	if not pageObj or not targetObj then return end

	task.defer(function()
		if pageObj:IsA("ScrollingFrame") and targetObj:IsA("GuiObject") then
			local targetY = math.max(
				0,
				targetObj.AbsolutePosition.Y - pageObj.AbsolutePosition.Y + pageObj.CanvasPosition.Y - 8
			)
			local maxCanvasY = math.max(0, pageObj.AbsoluteCanvasSize.Y - pageObj.AbsoluteSize.Y)
			pageObj.CanvasPosition = Vector2.new(0, math.min(targetY, maxCanvasY))
		end
	end)
end

local function collectDynamicSearchEntries()
	local results = {}
	local seenKeys = {}

	for pageIdx, meta in ipairs(pageMeta) do
		local pageObj = meta.page
		if pageObj then
			for _, desc in ipairs(pageObj:GetDescendants()) do
				if desc:IsA("Frame") or desc:IsA("TextButton") or desc:IsA("ImageButton") then
					local texts = {}
					local primaryTitle = nil

					for _, child in ipairs(desc:GetDescendants()) do
						if child:IsA("TextLabel") or child:IsA("TextButton") then
							local raw = tostring(child.Text or "")
							local trimmed = raw:match("^%s*(.-)%s*$") or ""
							if trimmed ~= ""
								and not string.find(string.lower(trimmed), "^status:", 1, true)
								and not string.find(string.lower(trimmed), "^terakhir:", 1, true)
								and not string.find(string.lower(trimmed), "^total:", 1, true)
							then
								table.insert(texts, string.lower(trimmed))
								if not primaryTitle and #trimmed >= 2 and #trimmed <= 36 and not string.find(trimmed, "\n", 1, true) then
									primaryTitle = trimmed
								end
							end
						end
					end

					if primaryTitle then
						local dedupKey = tostring(pageIdx) .. ":" .. string.lower(primaryTitle)
						if not seenKeys[dedupKey] then
							seenKeys[dedupKey] = true
							table.insert(results, {
								title = primaryTitle,
								sub = meta.name .. " • Lompat ke bagian",
								searchBlob = string.lower(primaryTitle .. " " .. meta.name .. " " .. table.concat(texts, " ")),
								iconType = meta.iconType,
								pageIdx = pageIdx,
								targetObj = desc,
							})
						end
					end
				end
			end
		end
	end

	return results
end

local function refreshSearchResults()
	local q = string.lower((search.Text or ""):match("^%s*(.-)%s*$") or "")
	clearSearchPopup()

	if q == "" or not main.Visible then
		searchPopup.Visible = false
		return
	end

	local pool = collectDynamicSearchEntries()
	local matches = {}
	for _, item in ipairs(pool) do
		if string.find(item.searchBlob, q, 1, true) then
			table.insert(matches, item)
		end
	end

	if #matches == 0 then
		local emptyLbl = label(searchPopup, "Tidak ditemukan: " .. search.Text, 11, SUB, Enum.Font.Gotham)
		emptyLbl.Size = UDim2.new(1, -8, 0, 30)
		emptyLbl.ZIndex = 21
		searchPopup.Size = UDim2.new(0, 232, 0, 42)
		searchPopup.Visible = true
		return
	end

	for idx, item in ipairs(matches) do
		local btn = mk("TextButton", searchPopup, {
			Name = "SearchResult_" .. tostring(idx),
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = CARD,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = idx,
			ZIndex = 21,
		})
		corner(btn, 8); stroke(btn, LINE, 1)
		createSearchIcon(btn, item.iconType)

		local tLbl = label(btn, item.title, 12, WHITE, Enum.Font.GothamBold)
		tLbl.Position = UDim2.new(0, 38, 0, 4)
		tLbl.Size = UDim2.new(1, -44, 0, 15)
		tLbl.ZIndex = 22

		local sLbl = label(btn, item.sub, 10, SUB, Enum.Font.Gotham)
		sLbl.Position = UDim2.new(0, 38, 0, 20)
		sLbl.Size = UDim2.new(1, -44, 0, 14)
		sLbl.ZIndex = 22

		btn.MouseButton1Click:Connect(function()
			scrollToTarget(item.pageIdx, item.targetObj)
			search.Text = ""
			searchPopup.Visible = false
			clearSearchPopup()
		end)
	end

	local popH = math.min(184, (#matches * 42) + 12)
	searchPopup.Size = UDim2.new(0, 232, 0, popH)
	searchPopup.Visible = true
end

search:GetPropertyChangedSignal("Text"):Connect(refreshSearchResults)
search.Focused:Connect(refreshSearchResults)

-- ===== BAR LOGO D =====
local bar = mk("Frame", gui, {
	Size = UDim2.new(0, 54, 0, 54), Position = UDim2.new(0, 12, 0.4, 0),
	BackgroundColor3 = Color3.fromRGB(8, 10, 20), BorderSizePixel = 0,
})
corner(bar, 15); stroke(bar, ACCENT, 1.5)

if dAsset then
	mk("ImageLabel", bar, {
		BackgroundTransparency = 1, Image = dAsset, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5),
	})
else
	local t = label(bar, "D", 26, TXT, Enum.Font.GothamBlack)
	t.Size = UDim2.new(1, 0, 1, 0); t.TextXAlignment = Enum.TextXAlignment.Center
end

makeDraggable(bar, bar, function()
	main.Visible = not main.Visible
	if not main.Visible then
		searchPopup.Visible = false
	end
end)

-- ===== TOMBOL ATAS =====
miniBtn.MouseButton1Click:Connect(function()
	main.Visible = false
	searchPopup.Visible = false
end)
closeBtn.MouseButton1Click:Connect(function()
	getgenv().DignoStopAll()
	gui:Destroy()
end)

-- ===== AUTO LOAD CONFIG SAAT STARTUP =====
local function applySavedConfig()
	local saved = loadConfigData()
	if not saved then return end

	isApplyingConfig = true
	for key, val in pairs(saved) do
		if type(val) == "boolean" and configState[key] ~= nil then
			configState[key] = val
		end
	end

	task.spawn(function()
		task.wait(0.35)
		for key, fn in pairs(toggleSetters) do
			if configState[key] == true then
				pcall(fn, true)
				task.wait(0.1)
			end
		end
		isApplyingConfig = false
		saveConfig()
	end)
end

applySavedConfig()

print("DIGNO aktif. Klik logo D untuk membuka.")

end)
if not ok then warn("[DIGNO ERROR] " .. tostring(err)) end
