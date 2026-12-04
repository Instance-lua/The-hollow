--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RoomClass = require(script.Parent.Room)
local CreatureClass = require(script.Parent.Creature)
local RoomCatalog = require(ReplicatedStorage.Hollow.Shared.RoomCatalog)
local CreatureCatalog = require(ReplicatedStorage.Hollow.Shared.CreatureCatalog)

local DungeonDirector = {}
DungeonDirector.__index = DungeonDirector

local function ChooseRoom(PreviousName: string?): (string, any)
	local Total = 0
	for Name, Definition in pairs(RoomCatalog) do
		if Name ~= PreviousName then
			Total += Definition.Weight
		end
	end
	local Roll = math.random() * Total
	for Name, Definition in pairs(RoomCatalog) do
		if Name ~= PreviousName then
			Roll -= Definition.Weight
			if Roll <= 0 then
				return Name, Definition
			end
		end
	end
	return next(RoomCatalog)
end

function DungeonDirector.new(Remote: RemoteEvent)
	local World = Instance.new("Folder")
	World.Name = "HollowWorld"
	World.Parent = workspace
	local self = setmetatable({
		Remote = Remote,
		World = World,
		Rooms = {},
		Creatures = {},
		PlayerData = {},
		Connections = {},
		NextCreatureId = 0,
		Spawn = CFrame.new(0, 5, 0),
		Running = false,
	}, DungeonDirector)
	self:Build()
	self:BindPlayers()
	return self
end

function DungeonDirector:Build()
	local PreviousName = nil
	for Index = 1, 7 do
		local Name, Definition = ChooseRoom(PreviousName)
		local Center = CFrame.new((Index - 1) * 58, 0, 0)
		local RoomObject = RoomClass.new(Index, Name, Definition, Center, self.World, self)
		table.insert(self.Rooms, RoomObject)
		PreviousName = Name
	end
	self.Spawn = self.Rooms[1].Center * CFrame.new(0, 5, 0)
	local Exit = Instance.new("Part")
	Exit.Name = "ExtractionGate"
	Exit.Size = Vector3.new(8, 12, 2)
	Exit.CFrame = self.Rooms[7].Center * CFrame.new(0, 6, -20)
	Exit.Anchored = true
	Exit.Material = Enum.Material.Neon
	Exit.Color = Color3.fromRGB(84, 255, 170)
	Exit.Parent = self.Rooms[7].Model
	local Prompt = Instance.new("ProximityPrompt")
	Prompt.ActionText = "Extract"
	Prompt.ObjectText = "Dungeon Exit"
	Prompt.HoldDuration = 1.25
	Prompt.Parent = Exit
	Prompt.Triggered:Connect(function(Player)
		self:Extract(Player)
	end)
end

function DungeonDirector:BindPlayers()
	Players.PlayerAdded:Connect(function(Player)
		self:CreatePlayer(Player)
		Player.CharacterAdded:Connect(function(Character)
			task.wait(0.15)
			Character:PivotTo(self.Spawn)
		end)
	end)
	Players.PlayerRemoving:Connect(function(Player)
		local Data = self.PlayerData[Player]
		if Data and Data.CurrentRoom then
			Data.CurrentRoom:Exit(Player)
		end
		self.PlayerData[Player] = nil
	end)
	for _, Player in ipairs(Players:GetPlayers()) do
		self:CreatePlayer(Player)
		if Player.Character then
			Player.Character:PivotTo(self.Spawn)
		end
	end
end

function DungeonDirector:CreatePlayer(Player: Player)
	self.PlayerData[Player] = {
		Coins = 0,
		Insight = 0,
		Visited = {},
		Resources = {},
		Conditions = {},
		CurrentRoom = nil,
		Extracted = false,
	}
	self:Update(Player)
end

function DungeonDirector:Start()
	if self.Running then
		return
	end
	self.Running = true
	table.insert(self.Connections, RunService.Heartbeat:Connect(function(DeltaTime)
		for _, RoomObject in ipairs(self.Rooms) do
			RoomObject:Pulse(DeltaTime)
		end
		for _, CreatureObject in ipairs(self.Creatures) do
			CreatureObject:Step(DeltaTime)
		end
		self:UpdateRoomMembership()
	end))
end

function DungeonDirector:UpdateRoomMembership()
	for _, Player in ipairs(Players:GetPlayers()) do
		local Character = Player.Character
		local Root = Character and Character:FindFirstChild("HumanoidRootPart")
		local Data = self.PlayerData[Player]
		if Root and Data then
			local FoundRoom = nil
			for _, RoomObject in ipairs(self.Rooms) do
				if RoomObject:Contains(Root.Position) then
					FoundRoom = RoomObject
					break
				end
			end
			if FoundRoom ~= Data.CurrentRoom then
				if Data.CurrentRoom then
					Data.CurrentRoom:Exit(Player)
				end
				Data.CurrentRoom = FoundRoom
				if FoundRoom then
					FoundRoom:Enter(Player)
				end
			end
		end
	end
end

function DungeonDirector:RoomEntered(Player: Player, RoomObject: any)
	local Data = self.PlayerData[Player]
	if Data then
		Data.Visited[RoomObject.Id] = true
		self:Message(Player, "Entered " .. RoomObject.Name)
		self:Update(Player)
	end
end

function DungeonDirector:RoomExited(Player: Player, RoomObject: any)
	self:SetCondition(Player, "Heat", false)
	self:SetCondition(Player, "Mire", false)
end

function DungeonDirector:SpawnCreature(RoomObject: any, Name: string, Amount: number)
	local Definition = CreatureCatalog[Name]
	if not Definition then
		return
	end
	for Index = 1, Amount do
		self.NextCreatureId += 1
		table.insert(self.Creatures, CreatureClass.new(self.NextCreatureId, Name, Definition, RoomObject, self))
	end
end

function DungeonDirector:CreatureDefeated(CreatureObject: any)
	for Index = #self.Creatures, 1, -1 do
		if self.Creatures[Index] == CreatureObject then
			table.remove(self.Creatures, Index)
			break
		end
	end
end

function DungeonDirector:CreatureDamaged(CreatureObject: any, Amount: number, Player: Player?)
	if Player then
		self:Message(Player, "Hit " .. CreatureObject.Name .. " for " .. math.floor(Amount))
	end
end

function DungeonDirector:ResolveDamage(CreatureObject: any, Player: Player): number
	local Data = self.PlayerData[Player]
	if Data and Data.Conditions.Guard then
		return math.floor(CreatureObject.Definition.Damage * 0.65)
	end
	return CreatureObject.Definition.Damage
end

function DungeonDirector:CreatureHit(CreatureObject: any, Player: Player)
	self:Message(Player, CreatureObject.Name .. " hit you")
end

function DungeonDirector:Reward(Player: Player, Amount: number)
	local Data = self.PlayerData[Player]
	if Data then
		Data.Coins += Amount
		self:Update(Player)
	end
end

function DungeonDirector:DropResource(Position: Vector3, Name: string)
	local Drop = Instance.new("Part")
	Drop.Name = Name
	Drop.Shape = Enum.PartType.Ball
	Drop.Size = Vector3.new(1.5, 1.5, 1.5)
	Drop.Position = Position + Vector3.new(0, 2, 0)
	Drop.Anchored = false
	Drop.Material = Enum.Material.Neon
	Drop.Color = Color3.fromRGB(115, 230, 190)
	Drop.Parent = self.World
	local Prompt = Instance.new("ProximityPrompt")
	Prompt.ActionText = "Collect"
	Prompt.ObjectText = Name
	Prompt.Parent = Drop
	Prompt.Triggered:Connect(function(Player)
		local Data = self.PlayerData[Player]
		if Data then
			Data.Resources[Name] = (Data.Resources[Name] or 0) + 1
			self:Message(Player, "Collected " .. Name)
			self:Update(Player)
			Drop:Destroy()
		end
	end)
	game:GetService("Debris"):AddItem(Drop, 45)
end

function DungeonDirector:SetCondition(Player: Player, Name: string, Enabled: boolean)
	local Data = self.PlayerData[Player]
	if not Data then
		return
	end
	Data.Conditions[Name] = if Enabled then true else nil
	local Humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
	if Humanoid then
		Humanoid.WalkSpeed = if Data.Conditions.Mire then 11 else 16
	end
end

function DungeonDirector:ApplyBurn(Player: Player, Duration: number)
	local Data = self.PlayerData[Player]
	if not Data or Data.Conditions.Burning then
		return
	end
	Data.Conditions.Burning = true
	task.spawn(function()
		for Index = 1, Duration do
			if not Player.Parent or not Data.Conditions.Burning then
				break
			end
			local Humanoid = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
			if Humanoid then
				Humanoid:TakeDamage(3)
			end
			task.wait(1)
		end
		Data.Conditions.Burning = nil
	end)
end

function DungeonDirector:ApplyDisorientation(Player: Player, Duration: number)
	local Data = self.PlayerData[Player]
	if not Data or Data.Conditions.Disoriented then
		return
	end
	Data.Conditions.Disoriented = true
	self:Message(Player, "The Warden's presence clouds your focus.")
	task.delay(Duration, function()
		if Data then
			Data.Conditions.Disoriented = nil
		end
	end)
end

function DungeonDirector:ApplyMireMark(Player: Player, Duration: number)
	local Data = self.PlayerData[Player]
	if not Data or Data.Conditions.Marked then
		return
	end
	Data.Conditions.Marked = true
	self:Message(Player, "The Mire Stalker has marked your trail.")
	task.delay(Duration, function()
		if Data then
			Data.Conditions.Marked = nil
		end
	end)
end

function DungeonDirector:AwardLore(Player: Player, MessageText: string)
	local Data = self.PlayerData[Player]
	if Data then
		Data.Insight += 1
		self:Message(Player, MessageText)
		self:Update(Player)
	end
end

function DungeonDirector:GrantInsight(Player: Player, Amount: number)
	local Data = self.PlayerData[Player]
	if Data then
		Data.Insight += Amount
		self:Update(Player)
	end
end

function DungeonDirector:RevealNextRoom(Player: Player, RoomObject: any)
	local NextRoom = self.Rooms[RoomObject.Id + 1]
	if NextRoom then
		self:Message(Player, "You glimpse the " .. NextRoom.Name .. " ahead.")
	end
end

function DungeonDirector:RecordExit(Player: Player, RoomObject: any)
	local Data = self.PlayerData[Player]
	if Data then
		Data.LastRoom = RoomObject.Name
	end
end

function DungeonDirector:RoomMessage(RoomObject: any, MessageText: string)
	for Player in pairs(RoomObject.Occupants) do
		self:Message(Player, MessageText)
	end
end

function DungeonDirector:Message(Player: Player, MessageText: string)
	self.Remote:FireClient(Player, "Message", MessageText)
end

function DungeonDirector:Update(Player: Player)
	local Data = self.PlayerData[Player]
	if not Data then
		return
	end
	local Count = 0
	for _ in pairs(Data.Visited) do
		Count += 1
	end
	self.Remote:FireClient(Player, "Stats", {
		Coins = Data.Coins,
		Insight = Data.Insight,
		Rooms = Count,
	})
end

function DungeonDirector:Extract(Player: Player)
	local Data = self.PlayerData[Player]
	if not Data or Data.Extracted then
		return
	end
	local Count = 0
	for _ in pairs(Data.Visited) do
		Count += 1
	end
	if Count < 4 then
		self:Message(Player, "Explore four rooms before extracting.")
		return
	end
	Data.Extracted = true
	Data.Coins += 150 + Data.Insight * 10
	self:Message(Player, "Extraction secured. Your discoveries are safe.")
	self:Update(Player)
	task.delay(2, function()
		if Player.Character then
			Player.Character:PivotTo(self.Spawn)
		end
		Data.Visited = {}
		Data.Resources = {}
		Data.Insight = 0
		Data.Extracted = false
		self:Update(Player)
	end)
end

return DungeonDirector
