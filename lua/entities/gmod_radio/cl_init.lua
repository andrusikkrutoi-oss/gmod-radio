-- GMod Radio Entity - Client Side
include("shared.lua")

local radioPanel = nil
local currentRadio = nil

function ENT:Draw()
	self:DrawModel()
	
	local pos = self:GetPos() + self:GetUp() * 10
	local ang = Angle(0, LocalPlayer():EyeAngles().y - 90, 90)
	
	cam.Start3D2D(pos, ang, 0.1)
		-- Фон панели
		surface.SetDrawColor(20, 20, 30, 200)
		surface.DrawRect(0, 0, 300, 150)
		
		-- Граница
		surface.SetDrawColor(100, 150, 255, 255)
		surface.DrawOutlinedRect(0, 0, 300, 150, 2)
		
		-- Заголовок
		draw.SimpleText("📻 РАДИО", "DermaLarge", 150, 15, Color(100, 150, 255, 255), TEXT_ALIGN_CENTER)
		
		-- Название трека
		local title = self:GetNWString("RadioTitle", "Радио")
		draw.SimpleText(title, "DermaDefault", 150, 45, Color(200, 200, 200, 255), TEXT_ALIGN_CENTER)
		
		-- Статус
		local status = self:GetNWBool("RadioPlaying") and "🔊 ИГРАЕТ" or "⏸ ОСТАНОВЛЕНО"
		local statusColor = self:GetNWBool("RadioPlaying") and Color(100, 255, 100, 255) or Color(255, 100, 100, 255)
		draw.SimpleText(status, "DermaDefault", 150, 70, statusColor, TEXT_ALIGN_CENTER)
		
		-- Громкость (используем DermaDefault вместо DermaSmall)
		local volume = math.Round(self:GetNWFloat("RadioVolume", 0.5) * 100)
		draw.SimpleText("Громкость: " .. volume .. "%", "DermaDefault", 150, 95, Color(150, 150, 150, 255), TEXT_ALIGN_CENTER)
		
		-- Совет
		draw.SimpleText("[E] для открытия меню", "DermaDefault", 150, 125, Color(100, 150, 200, 255), TEXT_ALIGN_CENTER)
		
	cam.End3D2D()
end

function ENT:Think()
end

-- Сетевые сообщения для управления
net.Receive("RadioOpenMenu", function()
	local radio = net.ReadEntity()
	if not IsValid(radio) then return end
	
	currentRadio = radio
	CreateRadioMenu(radio)
end)

net.Receive("RadioPlay", function()
	local radio = net.ReadEntity()
	local url = net.ReadString()
	local title = net.ReadString()
	local volume = net.ReadFloat()
	
	if IsValid(radio) then
		PlayRadioSound(radio, url, volume)
	end
end)

net.Receive("RadioStop", function()
	local radio = net.ReadEntity()
	if IsValid(radio) then
		StopRadioSound(radio)
	end
end)

net.Receive("RadioVolumeChange", function()
	local radio = net.ReadEntity()
	local volume = net.ReadFloat()
	if IsValid(radio) then
		UpdateRadioVolume(radio, volume)
	end
end)

net.Receive("RadioTogglePause", function()
	local radio = net.ReadEntity()
	local volume = net.ReadFloat()
	if IsValid(radio) then
		ToggleRadioPause(radio, volume)
	end
end)

-- Проигрывание звука (3D звук)
function PlayRadioSound(radio, url, volume)
	if not IsValid(radio) then return end
	
	-- Останавливаем старый звук
	StopRadioSound(radio)
	
	-- Загружаем и проигрываем новый звук с позиции
	sound.PlayURL(url, "noblock", function(station)
		if not IsValid(radio) then return end
		
		radio.CurrentStream = station
		
		if IsValid(station) then
			-- Настраиваем громкость
			station:SetVolume(volume)
			
			-- Устанавливаем 3D позицию
			local function UpdatePos()
				if IsValid(radio) and IsValid(station) then
					station:SetPos(radio:GetPos())
				end
			end
			
			-- Обновляем позицию каждый кадр
			timer.Create("RadioPos_" .. radio:EntIndex(), 0.1, 0, UpdatePos)
		end
	end)
end

-- Остановка звука
function StopRadioSound(radio)
	if not IsValid(radio) then return end
	
	timer.Remove("RadioPos_" .. radio:EntIndex())
	
	if IsValid(radio.CurrentStream) then
		radio.CurrentStream:Stop()
		radio.CurrentStream = nil
	end
end

-- Обновление громкости
function UpdateRadioVolume(radio, volume)
	if IsValid(radio) and IsValid(radio.CurrentStream) then
		radio.CurrentStream:SetVolume(volume)
	end
end

-- Переключение паузы
function ToggleRadioPause(radio, volume)
	if IsValid(radio) and IsValid(radio.CurrentStream) then
		if radio.CurrentStream:GetState() == GSTATE_PLAYING then
			radio.CurrentStream:Pause()
		else
			radio.CurrentStream:Play()
		end
	end
end

-- Создание UI меню для радио
function CreateRadioMenu(radio)
	if not IsValid(radio) then return end
	
	-- Удаляем старую панель если она существует
	if IsValid(radioPanel) then
		radioPanel:Remove()
	end
	
	local frame = vgui.Create("DFrame")
	frame:SetSize(500, 450)
	frame:Center()
	frame:SetTitle("🎙️ Радио Станция - " .. radio:GetNWString("RadioTitle", "Радио"))
	frame:SetDraggable(true)
	frame:ShowCloseButton(true)
	frame:MakePopup()
	frame:SetBackgroundBlur(true)
	
	-- Основная панель
	local mainPanel = vgui.Create("DPanel", frame)
	mainPanel:Dock(FILL)
	mainPanel:DockMargin(10, 10, 10, 10)
	mainPanel.Paint = function(self, w, h)
		draw.RoundedBox(8, 0, 0, w, h, Color(30, 30, 40))
	end
	
	-- URL Ввод
	local urlLabel = vgui.Create("DLabel", mainPanel)
	urlLabel:SetText("URL потока MP3:")
	urlLabel:Dock(TOP)
	urlLabel:DockMargin(10, 10, 10, 5)
	urlLabel:SetTextColor(Color(200, 200, 200))
	
	local urlInput = vgui.Create("DTextEntry", mainPanel)
	urlInput:Dock(TOP)
	urlInput:DockMargin(10, 0, 10, 10)
	urlInput:SetHeight(30)
	urlInput:SetPlaceholderText("https://example.com/stream.mp3")
	urlInput.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 50))
		self:DrawTextEntryText(Color(200, 200, 200), Color(100, 150, 255), Color(200, 200, 200))
	end
	
	-- Название трека
	local titleLabel = vgui.Create("DLabel", mainPanel)
	titleLabel:SetText("Название трека:")
	titleLabel:Dock(TOP)
	titleLabel:DockMargin(10, 10, 10, 5)
	titleLabel:SetTextColor(Color(200, 200, 200))
	
	local titleInput = vgui.Create("DTextEntry", mainPanel)
	titleInput:Dock(TOP)
	titleInput:DockMargin(10, 0, 10, 10)
	titleInput:SetHeight(30)
	titleInput:SetValue(radio:GetNWString("RadioTitle", "Радио"))
	titleInput.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 50))
		self:DrawTextEntryText(Color(200, 200, 200), Color(100, 150, 255), Color(200, 200, 200))
	end
	
	-- Панель управления
	local controlPanel = vgui.Create("DPanel", mainPanel)
	controlPanel:Dock(TOP)
	controlPanel:DockMargin(10, 10, 10, 10)
	controlPanel:SetHeight(100)
	controlPanel.Paint = function(self, w, h)
		draw.RoundedBox(8, 0, 0, w, h, Color(40, 40, 50))
	end
	
	-- Кнопка проигрывания
	local playBtn = vgui.Create("DButton", controlPanel)
	playBtn:SetText("▶️ ИГРАТЬ")
	playBtn:SetSize(150, 35)
	playBtn:SetPos(10, 10)
	playBtn:SetFont("DermaDefault")
	playBtn:SetTextColor(Color(100, 200, 100))
	playBtn.Paint = function(self, w, h)
		local col = self:IsHovered() and Color(50, 100, 50) or Color(40, 80, 40)
		draw.RoundedBox(4, 0, 0, w, h, col)
		self:DrawText(self:GetText(), "DermaDefault", w/2, h/2 - 8, Color(100, 255, 100), TEXT_ALIGN_CENTER)
	end
	playBtn.DoClick = function()
		local url = urlInput:GetValue()
		local title = titleInput:GetValue()
		
		if url == "" then
			Notification(NOTIFY_ERROR, "Введите URL потока!", 3)
			return
		end
		
		LocalPlayer():ConCommand("radio_play " .. radio:EntIndex() .. " " .. url .. " " .. title)
	end
	
	-- Кнопка остановки
	local stopBtn = vgui.Create("DButton", controlPanel)
	stopBtn:SetText("⏹️ СТОП")
	stopBtn:SetSize(150, 35)
	stopBtn:SetPos(170, 10)
	stopBtn:SetFont("DermaDefault")
	stopBtn:SetTextColor(Color(200, 100, 100))
	stopBtn.Paint = function(self, w, h)
		local col = self:IsHovered() and Color(100, 50, 50) or Color(80, 40, 40)
		draw.RoundedBox(4, 0, 0, w, h, col)
		self:DrawText(self:GetText(), "DermaDefault", w/2, h/2 - 8, Color(255, 100, 100), TEXT_ALIGN_CENTER)
	end
	stopBtn.DoClick = function()
		LocalPlayer():ConCommand("radio_stop " .. radio:EntIndex())
	end
	
	-- Кнопка паузы
	local pauseBtn = vgui.Create("DButton", controlPanel)
	pauseBtn:SetText("⏸️ ПАУЗА")
	pauseBtn:SetSize(150, 35)
	pauseBtn:SetPos(330, 10)
	pauseBtn:SetFont("DermaDefault")
	pauseBtn:SetTextColor(Color(200, 200, 100))
	pauseBtn.Paint = function(self, w, h)
		local col = self:IsHovered() and Color(100, 100, 50) or Color(80, 80, 40)
		draw.RoundedBox(4, 0, 0, w, h, col)
		self:DrawText(self:GetText(), "DermaDefault", w/2, h/2 - 8, Color(255, 255, 100), TEXT_ALIGN_CENTER)
	end
	pauseBtn.DoClick = function()
		local radioEnt = radio
		if IsValid(radioEnt) then
			net.Start("RadioTogglePauseRequest")
				net.WriteEntity(radioEnt)
			net.SendToServer()
		end
	end
	
	-- Слайдер громкости
	local volLabel = vgui.Create("DLabel", controlPanel)
	volLabel:SetText("🔊 Громкость: 50%")
	volLabel:Dock(TOP)
	volLabel:DockMargin(10, 10, 10, 5)
	volLabel:SetTextColor(Color(200, 200, 200))
	
	local volSlider = vgui.Create("DSlider", controlPanel)
	volSlider:Dock(TOP)
	volSlider:DockMargin(10, 0, 10, 0)
	volSlider:SetHeight(25)
	volSlider:SetValue(radio:GetNWFloat("RadioVolume", 0.5))
	volSlider.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(50, 50, 60))
	end
	volSlider.OnValueChanged = function(self, val)
		volLabel:SetText("🔊 Громкость: " .. math.Round(val * 100) .. "%")
		LocalPlayer():ConCommand("radio_volume " .. radio:EntIndex() .. " " .. val)
	end
	
	-- Информационная панель
	local infoPanel = vgui.Create("DPanel", mainPanel)
	infoPanel:Dock(FILL)
	infoPanel:DockMargin(10, 10, 10, 10)
	infoPanel.Paint = function(self, w, h)
		draw.RoundedBox(8, 0, 0, w, h, Color(40, 40, 50))
		
		local status = radio:GetNWBool("RadioPlaying") and "🔊 ВКЛЮЧЕНО" or "⏸ ВЫКЛЮЧЕНО"
		local statusColor = radio:GetNWBool("RadioPlaying") and Color(100, 255, 100) or Color(255, 100, 100)
		
		draw.SimpleText("Статус: " .. status, "DermaDefault", 10, 10, statusColor)
		draw.SimpleText("Трек: " .. radio:GetNWString("RadioTitle", "Неизвестно"), "DermaDefault", 10, 35, Color(200, 200, 200))
		draw.SimpleText("Громкость: " .. math.Round(radio:GetNWFloat("RadioVolume", 0.5) * 100) .. "%", "DermaDefault", 10, 60, Color(200, 200, 200))
	end
	
	radioPanel = frame
end