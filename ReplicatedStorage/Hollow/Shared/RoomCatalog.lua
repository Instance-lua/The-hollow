--!strict

local RoomCatalog = {}

export type Context = {
	Id: number,
	Name: string,
	Model: Model,
	Center: CFrame,
	Bounds: Vector3,
	Threat: number,
	VisitCount: number,
	Director: any,
}

export type Definition = {
	Weight: number,
	Size: Vector3,
	FloorColor: Color3,
	WallColor: Color3,
	Threat: number,
	Populate: (Context) -> (),
	OnFirstEntry: (Context, Player) -> (),
	OnEntry: (Context, Player) -> (),
	OnExit: (Context, Player) -> (),
	OnPulse: (Context, number) -> (),
}

local function Part(Parent: Instance, Name: string, Size: Vector3, Transform: CFrame, Color: Color3, Material: Enum.Material): Part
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

local function Light(Parent: Instance, Color: Color3, Range: number, Brightness: number)
	local Object = Instance.new("PointLight")
	Object.Color = Color
	Object.Range = Range
	Object.Brightness = Brightness
	Object.Parent = Parent
	return Object
end

RoomCatalog.Archive = {
	Weight = 4,
	Size = Vector3.new(42, 18, 42),
	FloorColor = Color3.fromRGB(69, 57, 47),
	WallColor = Color3.fromRGB(43, 37, 32),
	Threat = 1,

	Populate = function(Context: Context)
		for Index = 1, 7 do
			local X = ((Index - 1) % 4 - 1.5) * 9
			local Z = (math.floor((Index - 1) / 4) - 0.5) * 15
			local Shelf = Part(Context.Model, "ArchiveShelf", Vector3.new(4, 10, 2), Context.Center * CFrame.new(X, 5, Z), Color3.fromRGB(92, 58, 38), Enum.Material.Wood)
			for Row = 1, 4 do
				Part(Context.Model, "BookRow", Vector3.new(3.4, 1, 1.6), Shelf.CFrame * CFrame.new(0, -4 + Row * 1.7, 0), Color3.fromRGB(115 + Row * 12, 69, 48), Enum.Material.SmoothPlastic)
			end
		end
	end,

	OnFirstEntry = function(Context: Context, Player: Player)
		Context.Director:AwardLore(Player, "A page has been left open for you.")
		Context.Director:SpawnCreature(Context, "DustWarden", 1)
	end,

	OnEntry = function(Context: Context, Player: Player)
		Context.Director:Message(Player, "The archive records your arrival.")
	end,

	OnExit = function(Context: Context, Player: Player)
		Context.Director:ClearCondition(Player, "ArchiveFocus")
	end,

	OnPulse = function(Context: Context, DeltaTime: number)
		Context.Threat = math.max(0, Context.Threat - DeltaTime * 0.02)
	end,
}

RoomCatalog.Foundry = {
	Weight = 2,
	Size = Vector3.new(46, 20, 42),
	FloorColor = Color3.fromRGB(72, 42, 35),
	WallColor = Color3.fromRGB(48, 29, 27),
	Threat = 4,

	Populate = function(Context: Context)
		for Index = -2, 2 do
			local Vent = Part(Context.Model, "PressureVent", Vector3.new(5, 0.6, 5), Context.Center * CFrame.new(Index * 8, 0.4, 0), Color3.fromRGB(255, 91, 36), Enum.Material.Neon)
			Vent:SetAttribute("Hazard", "Heat")
			local Fire = Instance.new("Fire")
			Fire.Size = 4
			Fire.Heat = 3
			Fire.Parent = Vent
		end
		local Furnace = Part(Context.Model, "Furnace", Vector3.new(8, 12, 8), Context.Center * CFrame.new(0, 6, -13), Color3.fromRGB(255, 83, 28), Enum.Material.Neon)
		Furnace.Shape = Enum.PartType.Cylinder
		Light(Furnace, Color3.fromRGB(255, 104, 48), 30, 3)
	end,

	OnFirstEntry = function(Context: Context, Player: Player)
		Context.Director:SpawnCreature(Context, "CinderHound", 2)
		Context.Director:Message(Player, "The foundry is still burning.")
	end,

	OnEntry = function(Context: Context, Player: Player)
		Context.Director:SetCondition(Player, "Heat", true)
	end,

	OnExit = function(Context: Context, Player: Player)
		Context.Director:SetCondition(Player, "Heat", false)
	end,

	OnPulse = function(Context: Context, DeltaTime: number)
		Context.Threat = math.min(9, Context.Threat + DeltaTime * 0.03)
	end,
}

RoomCatalog.Mire = {
	Weight = 3,
	Size = Vector3.new(44, 18, 46),
	FloorColor = Color3.fromRGB(45, 64, 51),
	WallColor = Color3.fromRGB(30, 47, 39),
	Threat = 3,

	Populate = function(Context: Context)
		for Index = 1, 9 do
			local Pool = Part(Context.Model, "MirePool", Vector3.new(math.random(5, 9), 0.25, math.random(5, 9)), Context.Center * CFrame.new(math.random(-17, 17), 0.25, math.random(-18, 18)), Color3.fromRGB(53, 120, 83), Enum.Material.Glass)
			Pool.Transparency = 0.25
			Pool.CanCollide = false
			Pool:SetAttribute("Hazard", "Mire")
		end
		for Index = 1, 5 do
			local Root = Part(Context.Model, "MireRoot", Vector3.new(1, math.random(4, 8), 1), Context.Center * CFrame.new(math.random(-17, 17), 2, math.random(-17, 17)), Color3.fromRGB(65, 83, 52), Enum.Material.Wood)
			Root.Shape = Enum.PartType.Cylinder
		end
	end,

	OnFirstEntry = function(Context: Context, Player: Player)
		Context.Director:SpawnCreature(Context, "MireStalker", 1)
		Context.Director:AwardLore(Player, "The water shifts against the current.")
	end,

	OnEntry = function(Context: Context, Player: Player)
		Context.Director:SetCondition(Player, "Mire", true)
	end,

	OnExit = function(Context: Context, Player: Player)
		Context.Director:SetCondition(Player, "Mire", false)
	end,

	OnPulse = function(Context: Context, DeltaTime: number)
		Context.Threat = 2.5 + math.abs(math.sin(os.clock() * 0.4))
	end,
}

RoomCatalog.Observatory = {
	Weight = 1,
	Size = Vector3.new(50, 22, 50),
	FloorColor = Color3.fromRGB(43, 47, 73),
	WallColor = Color3.fromRGB(29, 31, 54),
	Threat = 2,

	Populate = function(Context: Context)
		local Map = Part(Context.Model, "StarChart", Vector3.new(22, 0.3, 22), Context.Center * CFrame.new(0, 0.4, 0), Color3.fromRGB(72, 82, 153), Enum.Material.Neon)
		Map.Shape = Enum.PartType.Cylinder
		Map.CanCollide = false
		for Index = 1, 12 do
			local Angle = math.pi * 2 * Index / 12
			local Star = Part(Context.Model, "Star", Vector3.new(1.2, 1.2, 1.2), Context.Center * CFrame.new(math.cos(Angle) * 16, 7, math.sin(Angle) * 16), Color3.fromRGB(180, 190, 255), Enum.Material.Neon)
			Star.Shape = Enum.PartType.Ball
			Star.CanCollide = false
			Light(Star, Star.Color, 9, 0.7)
		end
	end,

	OnFirstEntry = function(Context: Context, Player: Player)
		Context.Director:RevealNextRoom(Player, Context)
		Context.Director:AwardLore(Player, "The stars map a route through the dark.")
	end,

	OnEntry = function(Context: Context, Player: Player)
		Context.Director:GrantInsight(Player, 1)
	end,

	OnExit = function(Context: Context, Player: Player)
		Context.Director:RecordExit(Player, Context)
	end,

	OnPulse = function(Context: Context, DeltaTime: number)
		Context.Threat = math.max(0, Context.Threat - DeltaTime * 0.035)
	end,
}

return RoomCatalog
