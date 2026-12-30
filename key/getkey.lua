--// Cấu hình (thay bằng link thật của bạn)
local CONFIG = {
	Title = "KUZENHUB | KEY SYSTEM",
	GetKeyURL = "https://your-getkey-website.com", -- Link web lấy key 12h
	DiscordURL = "https://discord.gg/your-invite", -- Link Discord hỗ trợ
	VerifyEndpoint = "https://zyqhdikygtlrucczfbaz.supabase.co/functions/v1/verify-key", -- Edge Function xác thực
	FallbackScriptURL = "https://raw.githubusercontent.com/minhtramday/KUZENHUB/refs/heads/main/run/random.lua",
}

--// Services
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RbxAnalyticsService = game:GetService("RbxAnalyticsService")

local LocalPlayer = Players.LocalPlayer

--// Hàm lấy HWID an toàn trên nhiều executor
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

--// Hàm copy clipboard an toàn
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

--// Hàm gửi HTTP POST tương thích nhiều executor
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
	return false, "Executor không hỗ trợ hàm HTTP request (request / http_request).", 0
end

--// Xóa UI cũ nếu đã chạy trước đó
local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
if guiParent:FindFirstChild("KuzenKeyUI") then
	guiParent:FindFirstChild("KuzenKeyUI"):Destroy()
end

--// Tạo giao diện
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "KuzenKeyUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 380, 0, 260)
Main.Position = UDim2.new(0.5, -190, 0.5, -130)
Main.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(65, 72, 95)
MainStroke.Thickness = 1.2
MainStroke.Parent = Main

-- Thanh tiêu đề
local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -50, 0, 42)
TitleLabel.Position = UDim2.new(0, 16, 0, 4)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = CONFIG.Title
TitleLabel.TextColor3 = Color3.fromRGB(240, 242, 255)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 15
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Main

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -38, 0, 10)
CloseBtn.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = Main

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui:Destroy()
end)

-- Ô nhập Key
local KeyBox = Instance.new("TextBox")
KeyBox.Size = UDim2.new(1, -32, 0, 40)
KeyBox.Position = UDim2.new(0, 16, 0, 56)
KeyBox.BackgroundColor3 = Color3.fromRGB(30, 33, 43)
KeyBox.PlaceholderText = "Nhập key của bạn tại đây..."
KeyBox.PlaceholderColor3 = Color3.fromRGB(130, 138, 160)
KeyBox.Text = ""
KeyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
KeyBox.Font = Enum.Font.Gotham
KeyBox.TextSize = 13
KeyBox.ClearTextOnFocus = false
KeyBox.BorderSizePixel = 0
KeyBox.Parent = Main

local KeyCorner = Instance.new("UICorner")
KeyCorner.CornerRadius = UDim.new(0, 8)
KeyCorner.Parent = KeyBox

-- Nhãn trạng thái
local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -32, 0, 22)
StatusLabel.Position = UDim2.new(0, 16, 0, 102)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Trạng thái: Chờ nhập key..."
StatusLabel.TextColor3 = Color3.fromRGB(160, 168, 190)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = Main

local function setStatus(text, color)
	StatusLabel.Text = text
	StatusLabel.TextColor3 = color or Color3.fromRGB(160, 168, 190)
end

-- Hàm tạo nút
local function makeButton(text, pos, size, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bgColor
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.Parent = Main

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn

	return btn
end

-- Hàng 1: Xác minh
local VerifyBtn = makeButton(
	"XÁC MINH KEY",
	UDim2.new(0, 16, 0, 134),
	UDim2.new(1, -32, 0, 38),
	Color3.fromRGB(56, 132, 255)
)

-- Hàng 2: Lấy Key & Discord Hỗ Trợ
local GetKeyBtn = makeButton(
	"LẤY KEY (12H)",
	UDim2.new(0, 16, 0, 184),
	UDim2.new(0.5, -22, 0, 38),
	Color3.fromRGB(46, 160, 96)
)

local DiscordBtn = makeButton(
	"DISCORD HỖ TRỢ",
	UDim2.new(0.5, 6, 0, 184),
	UDim2.new(0.5, -22, 0, 38),
	Color3.fromRGB(88, 101, 242)
)

-- Ghi chú nhỏ ở đáy
local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, -32, 0, 20)
Footer.Position = UDim2.new(0, 16, 1, -28)
Footer.BackgroundTransparency = 1
Footer.Text = "HWID Lock: 1 Key / 1 Thiết bị"
Footer.TextColor3 = Color3.fromRGB(115, 122, 145)
Footer.Font = Enum.Font.Gotham
Footer.TextSize = 11
Footer.Parent = Main

--// Sự kiện nút
GetKeyBtn.MouseButton1Click:Connect(function()
	if copyToClipboard(CONFIG.GetKeyURL) then
		setStatus("Đã copy link lấy key! Dán vào trình duyệt.", Color3.fromRGB(90, 220, 130))
	else
		setStatus("Không hỗ trợ copy. Link: " .. CONFIG.GetKeyURL, Color3.fromRGB(255, 200, 90))
	end
end)

DiscordBtn.MouseButton1Click:Connect(function()
	if copyToClipboard(CONFIG.DiscordURL) then
		setStatus("Đã copy link Discord hỗ trợ!", Color3.fromRGB(130, 150, 255))
	else
		setStatus("Không hỗ trợ copy. Link: " .. CONFIG.DiscordURL, Color3.fromRGB(255, 200, 90))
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

	local ok, body, status = httpPostJson(CONFIG.VerifyEndpoint, {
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
		setStatus("Key hợp lệ! Đang tải script...", Color3.fromRGB(90, 230, 130))
		task.wait(0.6)
		ScreenGui:Destroy()

		-- Ưu tiên chạy code server trả về (an toàn hơn); nếu server không gửi code thì fallback về URL
		if type(data.script) == "string" and #data.script > 0 then
			local fn, err = loadstring(data.script)
			if fn then
				fn()
			else
				warn("Lỗi biên dịch script:", err)
			end
		else
			loadstring(game:HttpGet(CONFIG.FallbackScriptURL))()
		end
	else
		local msg = data.message or "Key không hợp lệ, đã hết hạn hoặc sai thiết bị!"
		setStatus(msg, Color3.fromRGB(255, 95, 95))
	end
end)
