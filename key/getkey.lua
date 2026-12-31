--// Cấu hình KUZENHUB
local CONFIG = {
	Title = "KUZENHUB | KEY SYSTEM",
	GetKeyURL = "https://kuzen-hub.vercel.app",
	DiscordURL = "https://discord.gg/YmrYuvKDj",
	VerifyEndpoint = "https://zyqhdikygtlrucczfbaz.supabase.co/functions/v1/verify-key",
	FallbackScriptURL = "https://raw.githubusercontent.com/minhtramday/KUZENHUB/refs/heads/main/run/random.lua",
	KeyFileName = "KuzenHub_Key.txt",
}

--// Services
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

local LocalPlayer = Players.LocalPlayer

local function getHWID()
	local ok, hwid = pcall(function()
		if gethwid then
			return gethwid()
		end
		return RbxAnalyticsService:GetClientId()
	end)
	if ok and type(hwid) == "string" and #hwid > 0 then
		return hwid
	end
	return tostring(LocalPlayer.UserId)
end

local function copyToClipboard(text)
	if setclipboard then
		setclipboard(text)
		return true
	elseif toclipboard then
		toclipboard(text)
		return true
	end
	return false
end

--// Hàm lưu / đọc / xóa key trên máy (tương thích nhiều executor)
local function saveKey(key)
	pcall(function()
		if writefile then
			writefile(CONFIG.KeyFileName, key)
		end
	end)
end

local function loadSavedKey()
	local ok, content = pcall(function()
		if isfile and readfile and isfile(CONFIG.KeyFileName) then
			return readfile(CONFIG.KeyFileName)
		end
		return ""
	end)
	if ok and type(content) == "string" then
		return content:gsub("^%s+", ""):gsub("%s+$", "")
	end
	return ""
end

local function clearSavedKey()
	pcall(function()
		if isfile and delfile and isfile(CONFIG.KeyFileName) then
			delfile(CONFIG.KeyFileName)
		end
	end)
end

local function httpPostJson(url, bodyTable)
	local req = (syn and syn.request) or http_request or request or (fluxus and fluxus.request)
	if req then
		local ok, res = pcall(function()
			return req({
				Url = url,
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json",
				},
				Body = HttpService:JSONEncode(bodyTable),
			})
		end)
		if ok and res and res.Body then
			return true, res.Body, res.StatusCode
		end
		return false, tostring(res), 0
	end
	return false, "Executor không hỗ trợ HTTP request.", 0
end

local function runHubScript(data)
	if type(data) == "table" and type(data.script) == "string" and #data.script > 0 then
		local fn, err = loadstring(data.script)
		if fn then
			fn()
		else
			warn("Lỗi biên dịch script:", err)
		end
	else
		loadstring(game:HttpGet(CONFIG.FallbackScriptURL))()
	end
end

--// Kiểm tra key đã lưu trước đó trước khi mở UI
local savedKey = loadSavedKey()
local startupError = nil
if savedKey ~= "" then
	local ok, body = httpPostJson(CONFIG.VerifyEndpoint, {
		key = savedKey,
		hwid = getHWID(),
	})
	if ok then
		local decodeOk, data = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		if decodeOk and type(data) == "table" then
			if data.valid == true then
				-- Key cũ còn hạn -> tự chạy script luôn, không hiện menu
				runHubScript(data)
				return
			else
				-- Key cũ hết hạn hoặc bị khóa -> xóa file và báo lên UI
				clearSavedKey()
				startupError = data.message or "Key đã lưu đã hết hạn! Vui lòng lấy key mới."
			end
		end
	end
end

--// Xóa UI cũ nếu tồn tại
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
if guiParent:FindFirstChild("KuzenKeyUI") then
	guiParent:FindFirstChild("KuzenKeyUI"):Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "KuzenKeyUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

-- Khung viền 7 màu ngoài cùng
local OuterFrame = Instance.new("Frame")
OuterFrame.Name = "OuterFrame"
OuterFrame.Size = UDim2.new(0, 396, 0, 274)
OuterFrame.Position = UDim2.new(0.5, -198, 0.5, -137)
OuterFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
OuterFrame.BorderSizePixel = 0
OuterFrame.Active = true
OuterFrame.Draggable = true
OuterFrame.Parent = ScreenGui

local OuterCorner = Instance.new("UICorner")
OuterCorner.CornerRadius = UDim.new(0, 20)
OuterCorner.Parent = OuterFrame

local RainbowStroke = Instance.new("UIStroke")
RainbowStroke.Thickness = 2.6
RainbowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RainbowStroke.Parent = OuterFrame

local RainbowSequence = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 56, 100)),
	ColorSequenceKeypoint.new(0.16, Color3.fromRGB(255, 152, 48)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 232, 64)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(45, 235, 148)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(56, 165, 255)),
	ColorSequenceKeypoint.new(0.83, Color3.fromRGB(162, 86, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 56, 100)),
})

local OuterRainbowGrad = Instance.new("UIGradient")
OuterRainbowGrad.Color = RainbowSequence
OuterRainbowGrad.Parent = OuterFrame

local StrokeRainbowGrad = Instance.new("UIGradient")
StrokeRainbowGrad.Color = RainbowSequence
StrokeRainbowGrad.Parent = RainbowStroke

-- Nền thiên hà bên trong (bo góc 18)
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(1, -6, 1, -6)
Main.Position = UDim2.new(0, 3, 0, 3)
Main.BackgroundColor3 = Color3.fromRGB(10, 12, 24)
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.ZIndex = 2
Main.Parent = OuterFrame

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 18)
MainCorner.Parent = Main

local GalaxyBg = Instance.new("Frame")
GalaxyBg.Name = "GalaxyBg"
GalaxyBg.Size = UDim2.new(1, 0, 1, 0)
GalaxyBg.BackgroundColor3 = Color3.fromRGB(12, 14, 30)
GalaxyBg.BorderSizePixel = 0
GalaxyBg.ZIndex = 2
GalaxyBg.Parent = Main

local NebulaGrad = Instance.new("UIGradient")
NebulaGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(18, 12, 42)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(11, 22, 48)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(28, 13, 46)),
})
NebulaGrad.Rotation = 35
NebulaGrad.Parent = GalaxyBg

local stars = {}
for i = 1, 24 do
	local star = Instance.new("Frame")
	local sz = math.random(2, 3)
	star.Size = UDim2.new(0, sz, 0, sz)
	star.Position = UDim2.new(math.random(3, 96) / 100, 0, math.random(4, 94) / 100, 0)
	star.BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(175, 220, 255) or Color3.fromRGB(255, 255, 255)
	star.BackgroundTransparency = math.random(20, 75) / 100
	star.BorderSizePixel = 0
	star.ZIndex = 3
	star.Parent = GalaxyBg

	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(1, 0)
	sc.Parent = star

	table.insert(stars, { obj = star, phase = math.random() * math.pi * 2 })
end

local function spawnShootingStar()
	if not Main or not Main.Parent then return end

	local meteor = Instance.new("Frame")
	meteor.Size = UDim2.new(0, math.random(85, 130), 0, 2.5)
	local startX = math.random(-90, 240)
	local startY = math.random(-25, 120)
	meteor.Position = UDim2.new(0, startX, 0, startY)
	meteor.Rotation = 34
	meteor.BackgroundColor3 = Color3.fromRGB(220, 242, 255)
	meteor.BackgroundTransparency = 0.05
	meteor.BorderSizePixel = 0
	meteor.ZIndex = 4
	meteor.Parent = GalaxyBg

	local mc = Instance.new("UICorner")
	mc.CornerRadius = UDim.new(1, 0)
	mc.Parent = meteor

	local mg = Instance.new("UIGradient")
	mg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 1.0),
		NumberSequenceKeypoint.new(0.7, 0.25),
		NumberSequenceKeypoint.new(1.0, 0.0),
	})
	mg.Parent = meteor

	local tw = TweenService:Create(
		meteor,
		TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Position = UDim2.new(0, startX + 240, 0, startY + 160),
			BackgroundTransparency = 1,
		}
	)
	tw:Play()
	tw.Completed:Connect(function()
		meteor:Destroy()
	end)
end

-- Thanh tiêu đề
local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -56, 0, 42)
TitleLabel.Position = UDim2.new(0, 18, 0, 6)
TitleLabel.BackgroundTransparency = 1
TitleLabel.ZIndex = 6
TitleLabel.Text = CONFIG.Title
TitleLabel.TextColor3 = Color3.fromRGB(245, 247, 255)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 15
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Main

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -42, 0, 12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(26, 30, 50)
CloseBtn.ZIndex = 6
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(230, 234, 248)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = Main

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 10)
CloseCorner.Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui:Destroy()
end)

-- Ô nhập Key
local KeyBox = Instance.new("TextBox")
KeyBox.Size = UDim2.new(1, -36, 0, 42)
KeyBox.Position = UDim2.new(0, 18, 0, 58)
KeyBox.BackgroundColor3 = Color3.fromRGB(20, 24, 42)
KeyBox.BackgroundTransparency = 0.15
KeyBox.ZIndex = 6
KeyBox.PlaceholderText = "Nhập key của bạn tại đây..."
KeyBox.PlaceholderColor3 = Color3.fromRGB(135, 145, 175)
KeyBox.Text = savedKey
KeyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyBox.Font = Enum.Font.Gotham
KeyBox.TextSize = 13
KeyBox.ClearTextOnFocus = false
KeyBox.BorderSizePixel = 0
KeyBox.Parent = Main

local KeyCorner = Instance.new("UICorner")
KeyCorner.CornerRadius = UDim.new(0, 12)
KeyCorner.Parent = KeyBox

local KeyStroke = Instance.new("UIStroke")
KeyStroke.Color = Color3.fromRGB(95, 110, 170)
KeyStroke.Thickness = 1
KeyStroke.Transparency = 0.45
KeyStroke.Parent = KeyBox

-- Nhãn trạng thái
local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -36, 0, 22)
StatusLabel.Position = UDim2.new(0, 18, 0, 106)
StatusLabel.BackgroundTransparency = 1
StatusLabel.ZIndex = 6
StatusLabel.Text = startupError or "Trạng thái: Chờ nhập key..."
StatusLabel.TextColor3 = startupError and Color3.fromRGB(255, 95, 95) or Color3.fromRGB(170, 180, 208)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = Main

local function setStatus(text, color)
	StatusLabel.Text = text
	StatusLabel.TextColor3 = color or Color3.fromRGB(170, 180, 208)
end

local function makeButton(text, pos, size, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bgColor
	btn.ZIndex = 6
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Parent = Main

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn

	return btn
end

local VerifyBtn = makeButton(
	"XÁC MINH KEY",
	UDim2.new(0, 18, 0, 138),
	UDim2.new(1, -36, 0, 38),
	Color3.fromRGB(56, 132, 255)
)

local GetKeyBtn = makeButton(
	"LẤY KEY (12H)",
	UDim2.new(0, 18, 0, 186),
	UDim2.new(0.5, -24, 0, 38),
	Color3.fromRGB(36, 178, 118)
)

local DiscordBtn = makeButton(
	"DISCORD HỖ TRỢ",
	UDim2.new(0.5, 6, 0, 186),
	UDim2.new(0.5, -24, 0, 38),
	Color3.fromRGB(106, 87, 242)
)

local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, -36, 0, 20)
Footer.Position = UDim2.new(0, 18, 1, -28)
Footer.BackgroundTransparency = 1
Footer.ZIndex = 6
Footer.Text = "Auto-Save Key • HWID Lock: 1 Key / 1 Thiết bị"
Footer.TextColor3 = Color3.fromRGB(135, 145, 175)
Footer.Font = Enum.Font.Gotham
Footer.TextSize = 11
Footer.Parent = Main

--// Chuyển động 7 màu + sao băng thiên hà
local clock = 0
local meteorTimer = 0
local animConn
animConn = RunService.RenderStepped:Connect(function(dt)
	if not ScreenGui or not ScreenGui.Parent then
		if animConn then animConn:Disconnect() end
		return
	end

	clock += dt
	local rot = (clock * 125) % 360
	OuterRainbowGrad.Rotation = rot
	StrokeRainbowGrad.Rotation = (rot + 180) % 360

	for _, item in ipairs(stars) do
		local wave = (math.sin(clock * 3.2 + item.phase) + 1) * 0.5
		item.obj.BackgroundTransparency = 0.2 + wave * 0.65
	end

	meteorTimer += dt
	if meteorTimer >= 1.15 then
		meteorTimer = 0
		spawnShootingStar()
	end
end)

GetKeyBtn.MouseButton1Click:Connect(function()
	if copyToClipboard(CONFIG.GetKeyURL) then
		setStatus("Đã copy link lấy key! Dán vào trình duyệt.", Color3.fromRGB(90, 225, 140))
	else
		setStatus("Không hỗ trợ copy. Link: " .. CONFIG.GetKeyURL, Color3.fromRGB(255, 205, 95))
	end
end)

DiscordBtn.MouseButton1Click:Connect(function()
	if copyToClipboard(CONFIG.DiscordURL) then
		setStatus("Đã copy link Discord hỗ trợ!", Color3.fromRGB(145, 165, 255))
	else
		setStatus("Không hỗ trợ copy. Link: " .. CONFIG.DiscordURL, Color3.fromRGB(255, 205, 95))
	end
end)

local isChecking = false
VerifyBtn.MouseButton1Click:Connect(function()
	if isChecking then return end

	local key = KeyBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if key == "" then
		setStatus("Vui lòng nhập key trước khi xác minh!", Color3.fromRGB(255, 100, 100))
		return
	end

	isChecking = true
	VerifyBtn.Text = "ĐANG KIỂM TRA..."
	setStatus("Đang kết nối máy chủ xác thực...", Color3.fromRGB(255, 215, 90))

	local ok, body = httpPostJson(CONFIG.VerifyEndpoint, {
		key = key,
		hwid = getHWID(),
	})

	isChecking = false
	VerifyBtn.Text = "XÁC MINH KEY"

	if not ok then
		setStatus("Lỗi kết nối: " .. body, Color3.fromRGB(255, 95, 95))
		return
	end

	local decodeOk, data = pcall(function()
		return HttpService:JSONDecode(body)
	end)

	if not decodeOk or type(data) ~= "table" then
		setStatus("Phản hồi từ server không hợp lệ.", Color3.fromRGB(255, 95, 95))
		return
	end

	if data.valid == true then
		saveKey(key)
		setStatus("Key hợp lệ! Đã lưu key & đang tải script...", Color3.fromRGB(90, 230, 130))
		task.wait(0.6)
		ScreenGui:Destroy()
		runHubScript(data)
	else
		clearSavedKey()
		local msg = data.message or "Key không hợp lệ hoặc đã hết hạn!"
		setStatus(msg, Color3.fromRGB(255, 95, 95))
	end
end)
