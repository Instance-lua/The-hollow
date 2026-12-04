--!strict

local Room = {}
Room.__index = Room

export type RoomType = typeof(setmetatable({} :: {
	Id: number,
	Name: string,
	Definition: any,
	Model: Model,
	Center: CFrame,
	Bounds: Vector3,
	Director: any,
	VisitCount: number,
	Occupants: {[Player]: boolean},
	Threat: number,
	Destroyed: boolean,
}, Room))

local function MakePart(Parent: Instance, Name: string, Size: Vector3, Transform: CFrame, Color: Color3, Material: Enum.Material)
	local Object = Instance.new("Part")
	Object.Name = Name
	Object.Size = Size
	Object.CFrame = Transform
	Object.Color = Color
	Object.Material = Material
	Object.Anchored = true
	Object.TopSurface = Enum.SurfaceType.Smooth
	Object.BottomSurface = Enum.SurfaceType.Smooth
	Object.Parent = Parent
	return Object
end

function Room.new(Id: number, Name: string, Definition: any, Center: CFrame, Parent: Instance, Director: any): RoomType
	local Model = Instance.new("Model")
	Model.Name = Name .. "_" .. Id
	Model.Parent = Parent
	local Bounds = Definition.Size
	MakePart(Model, "Floor", Vector3.new(Bounds.X, 2, Bounds.Z), Center, Definition.FloorColor, Enum.Material.Slate)
	MakePart(Model, "NorthWall", Vector3.new(Bounds.X, Bounds.Y, 2), Center * CFrame.new(0, Bounds.Y / 2, -Bounds.Z / 2), Definition.WallColor, Enum.Material.Rock)
	MakePart(Model, "SouthWall", Vector3.new(Bounds.X, Bounds.Y, 2), Center * CFrame.new(0, Bounds.Y / 2, Bounds.Z / 2), Definition.WallColor, Enum.Material.Rock)
	MakePart(Model, "WestWall", Vector3.new(2, Bounds.Y, Bounds.Z), Center * CFrame.new(-Bounds.X / 2, Bounds.Y / 2, 0), Definition.WallColor, Enum.Material.Rock)
	MakePart(Model, "EastWall", Vector3.new(2, Bounds.Y, Bounds.Z), Center * CFrame.new(Bounds.X / 2, Bounds.Y / 2, 0), Definition.WallColor, Enum.Material.Rock)
	local self = setmetatable({
		Id = Id,
		Name = Name,
		Definition = Definition,
		Model = Model,
		Center = Center,
		Bounds = Bounds,
		Director = Director,
		VisitCount = 0,
		Occupants = {},
		Threat = Definition.Threat,
		Destroyed = false,
	}, Room)
	Definition.Populate(self)
	return self
end

function Room:Contains(Position: Vector3): boolean
	local LocalPosition = self.Center:PointToObjectSpace(Position)
	return math.abs(LocalPosition.X) < self.Bounds.X / 2 and math.abs(LocalPosition.Z) < self.Bounds.Z / 2
end

function Room:Enter(Player: Player)
	if self.Destroyed or self.Occupants[Player] then
		return
	end
	self.Occupants[Player] = true
	self.VisitCount += 1
	if self.VisitCount == 1 then
		self.Definition.OnFirstEntry(self, Player)
	end
	self.Definition.OnEntry(self, Player)
	self.Director:RoomEntered(Player, self)
end

function Room:Exit(Player: Player)
	if not self.Occupants[Player] then
		return
	end
	self.Occupants[Player] = nil
	self.Definition.OnExit(self, Player)
	self.Director:RoomExited(Player, self)
end

function Room:Pulse(DeltaTime: number)
	if not self.Destroyed then
		self.Definition.OnPulse(self, DeltaTime)
	end
end

function Room:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	for Player in pairs(self.Occupants) do
		self:Exit(Player)
	end
	self.Model:Destroy()
end

return Room
