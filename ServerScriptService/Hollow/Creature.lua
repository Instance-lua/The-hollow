--!strict

local Creature = {}
Creature.__index = Creature

function Creature.new(Id: number, Name: string, Definition: any, RoomObject: any, Director: any)
	local Model = Instance.new("Model")
	Model.Name = Name .. "_" .. Id
	local Root = Instance.new("Part")
	Root.Name = "HumanoidRootPart"
	Root.Size = Vector3.new(2.5, 3, 2.5)
	Root.Color = Definition.Color
	Root.Material = Enum.Material.Slate
	Root.Position = RoomObject.Center.Position + Vector3.new(math.random(-12, 12), 4, math.random(-12, 12))
	Root.Parent = Model
	local Humanoid = Instance.new("Humanoid")
	Humanoid.MaxHealth = Definition.Health
	Humanoid.Health = Definition.Health
	Humanoid.WalkSpeed = Definition.Speed
	Humanoid.DisplayName = Name
	Humanoid.Parent = Model
	Model.PrimaryPart = Root
	Model.Parent = workspace:WaitForChild("HollowWorld")
	local self = setmetatable({
		Id = Id,
		Name = Name,
		Definition = Definition,
		Model = Model,
		Root = Root,
		Humanoid = Humanoid,
		Room = RoomObject,
		Director = Director,
		Target = nil,
		State = "Idle",
		LastAttack = 0,
		Destroyed = false,
		DeathOwner = nil,
	}, Creature)
	Definition.OnSpawn(self)
	Humanoid.Died:Connect(function()
		self:Defeat()
	end)
	return self
end

function Creature:Damage(Amount: number, Player: Player?)
	if self.Destroyed or self.Humanoid.Health <= 0 then
		return
	end
	self.DeathOwner = Player or self.DeathOwner
	self.Humanoid:TakeDamage(Amount)
	self.Director:CreatureDamaged(self, Amount, Player)
end

function Creature:Step(DeltaTime: number)
	if self.Destroyed or self.Humanoid.Health <= 0 then
		return
	end
	if self.Room.Destroyed then
		self:Destroy()
		return
	end
	self.Definition.Behavior(self, DeltaTime)
end

function Creature:Defeat()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Definition.OnDefeated(self, self.DeathOwner)
	self.Director:CreatureDefeated(self)
	task.delay(2.5, function()
		if self.Model.Parent then
			self.Model:Destroy()
		end
	end)
end

function Creature:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Model:Destroy()
	self.Director:CreatureDefeated(self)
end

return Creature
