-- GMod Radio Entity - Shared
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.Name = "Радио Станция"
ENT.Author = "Your Name"
ENT.Description = "Красивое радио с поддержкой MP3 потоков"
ENT.PrintName = "Радио Станция"
ENT.Category = "Fun"
ENT.Spawnable = true
ENT.Editable = true

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "RadioPlaying")
	self:NetworkVar("String", 0, "RadioURL")
	self:NetworkVar("Float", 0, "RadioVolume")
	self:NetworkVar("String", 1, "RadioTitle")
end