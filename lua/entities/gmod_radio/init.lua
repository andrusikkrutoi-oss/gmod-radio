-- GMod Radio Entity - Server Side
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
	self:SetModel("models/props_lab/monitor01b.mdl")
	self:SetSolid(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:GetPhysicsObject():Wake()
	
	-- Сетевые переменные
	self:SetNWBool("RadioPlaying", false)
	self:SetNWString("RadioURL", "")
	self:SetNWFloat("RadioVolume", 0.5)
	self:SetNWString("RadioTitle", "Радио")
	self:SetNWFloat("RadioDuration", 0)
	self:SetNWFloat("RadioPosition", 0)
	
	-- Внутренние переменные
	self.RadioChannel = 1
	self.Frequency = 104.5
	self.PlayingStreams = {}
end

function ENT:OnTakeDamage(dmginfo)
	if dmginfo:GetDamage() > 25 then
		self:TurnOff()
	end
end

-- Включить радио
function ENT:PlayStream(url, title)
	if not url or url == "" then return end
	
	self:SetNWString("RadioURL", url)
	self:SetNWString("RadioTitle", title or "Радио")
	self:SetNWBool("RadioPlaying", true)
	
	-- Отправляем команду клиентам
	net.Start("RadioPlay")
		net.WriteEntity(self)
		net.WriteString(url)
		net.WriteString(title or "Радио")
		net.WriteFloat(self:GetNWFloat("RadioVolume"))
	net.Broadcast()
end

-- Остановить радио
function ENT:StopStream()
	self:SetNWBool("RadioPlaying", false)
	
	net.Start("RadioStop")
		net.WriteEntity(self)
	net.Broadcast()
end

-- Переключить паузу
function ENT:TogglePause()
	net.Start("RadioTogglePause")
		net.WriteEntity(self)
		net.WriteFloat(self:GetNWFloat("RadioVolume"))
	net.Broadcast()
end

-- Установить громкость
function ENT:SetRadioVolume(volume)
	volume = math.Clamp(volume, 0, 1)
	self:SetNWFloat("RadioVolume", volume)
	
	net.Start("RadioVolumeChange")
		net.WriteEntity(self)
		net.WriteFloat(volume)
	net.Broadcast()
end

-- Выключить радио (повреждение)
function ENT:TurnOff()
	self:StopStream()
	self:Remove()
end

-- Использование (E клавиша)
function ENT:Use(activator, caller)
	if not IsValid(activator) then return end
	
	-- Открываем меню на клиенте
	net.Start("RadioOpenMenu")
		net.WriteEntity(self)
	net.Send(activator)
end

-- Консольные команды
concommand.Add("radio_play", function(ply, cmd, args)
	local radio = args[1] and Entity(tonumber(args[1]))
	local url = args[2]
	local title = table.concat(args, " ", 3) or "Радио"
	
	if IsValid(radio) and radio:GetClass() == "gmod_radio" then
		if ply:GetPos():Distance(radio:GetPos()) <= 300 then
			radio:PlayStream(url, title)
		end
	end
end)

concommand.Add("radio_stop", function(ply, cmd, args)
	local radio = args[1] and Entity(tonumber(args[1]))
	
	if IsValid(radio) and radio:GetClass() == "gmod_radio" then
		if ply:GetPos():Distance(radio:GetPos()) <= 300 then
			radio:StopStream()
		end
	end
end)

concommand.Add("radio_volume", function(ply, cmd, args)
	local radio = args[1] and Entity(tonumber(args[1]))
	local volume = args[2] and tonumber(args[2]) or 0.5
	
	if IsValid(radio) and radio:GetClass() == "gmod_radio" then
		if ply:GetPos():Distance(radio:GetPos()) <= 300 then
			radio:SetRadioVolume(volume)
		end
	end
end)

-- Обработка сообщения паузы
net.Receive("RadioTogglePauseRequest", function(len, ply)
	local radio = net.ReadEntity()
	if IsValid(radio) and radio:GetClass() == "gmod_radio" then
		if ply:GetPos():Distance(radio:GetPos()) <= 300 then
			radio:TogglePause()
		end
	end
end)