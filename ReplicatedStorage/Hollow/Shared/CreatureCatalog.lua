--!strict

local Players = game:GetService("Players")
local CreatureCatalog = {}

local function NearestPlayer(Context, Range: number): Player?
	local BestPlayer = nil
	local BestDistance = Range
	for _, Player in ipairs(Players:GetPlayers()) do
		local Character = Player.Character
		local Root = Character and Character:FindFirstChild("HumanoidRootPart")
		local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
		if Root and Humanoid and Humanoid.Health > 0 then
			local Distance = (Root.Position - Context.Root.Position).Magnitude
			if Distance < BestDistance then
				BestDistance = Distance
				BestPlayer = Player
			end
		end
	end
	return BestPlayer
end

local function Pursue(Context, Range: number)
	local Target = NearestPlayer(Context, Range)
	Context.Target = Target
	if not Target or not Target.Character then
		Context.State = "Guarding"
		Context.Humanoid:MoveTo(Context.Room.Center.Position)
		return
	end
	local TargetRoot = Target.Character:FindFirstChild("HumanoidRootPart")
	local TargetHumanoid = Target.Character:FindFirstChildOfClass("Humanoid")
	if not TargetRoot or not TargetHumanoid then
		return
	end
	Context.State = "Pursuing"
	Context.Humanoid:MoveTo(TargetRoot.Position)
	if (TargetRoot.Position - Context.Root.Position).Magnitude < 4.5 and os.clock() - Context.LastAttack > Context.Definition.AttackDelay then
		Context.LastAttack = os.clock()
		TargetHumanoid:TakeDamage(Context.Director:ResolveDamage(Context, Target))
		Context.Director:CreatureHit(Context, Target)
	end
end

CreatureCatalog.DustWarden = {
	Health = 70,
	Speed = 10,
	Damage = 8,
	AttackDelay = 1.6,
	Color = Color3.fromRGB(151, 133, 108),

	OnSpawn = function(Context)
		Context.Director:RoomMessage(Context.Room, "A Dust Warden pulls itself from the archive.")
	end,

	Behavior = function(Context, DeltaTime: number)
		Pursue(Context, 55)
		Context.Humanoid.WalkSpeed = Context.Target and 10 or 6
		if Context.Target and Context.Target.Character then
			local TargetRoot = Context.Target.Character:FindFirstChild("HumanoidRootPart")
			if TargetRoot and (TargetRoot.Position - Context.Root.Position).Magnitude < 12 then
				Context.Director:ApplyDisorientation(Context.Target, 2)
			end
		end
	end,

	OnDefeated = function(Context, Player: Player?)
		if Player then
			Context.Director:Reward(Player, 35)
			Context.Director:DropResource(Context.Root.Position, "OldPage")
		end
	end,
}

CreatureCatalog.CinderHound = {
	Health = 95,
	Speed = 16,
	Damage = 12,
	AttackDelay = 1.2,
	Color = Color3.fromRGB(207, 79, 45),

	OnSpawn = function(Context)
		local Fire = Instance.new("Fire")
		Fire.Size = 4
		Fire.Heat = 3
		Fire.Parent = Context.Root
		Context.Director:RoomMessage(Context.Room, "A Cinder Hound bursts from the furnace.")
	end,

	Behavior = function(Context, DeltaTime: number)
		Pursue(Context, 68)
		Context.Humanoid.WalkSpeed = Context.Target and 19 or 11
		if Context.Target and Context.Target.Character then
			local TargetRoot = Context.Target.Character:FindFirstChild("HumanoidRootPart")
			if TargetRoot and (TargetRoot.Position - Context.Root.Position).Magnitude < 8 then
				Context.Director:ApplyBurn(Context.Target, 3)
			end
		end
	end,

	OnDefeated = function(Context, Player: Player?)
		if Player then
			Context.Director:Reward(Player, 55)
			Context.Director:DropResource(Context.Root.Position, "CinderCore")
		end
	end,
}

CreatureCatalog.MireStalker = {
	Health = 125,
	Speed = 8,
	Damage = 15,
	AttackDelay = 2,
	Color = Color3.fromRGB(69, 139, 99),

	OnSpawn = function(Context)
		Context.Director:RoomMessage(Context.Room, "A shape moves beneath the mire.")
	end,

	Behavior = function(Context, DeltaTime: number)
		Pursue(Context, 48)
		Context.Humanoid.WalkSpeed = Context.Target and 12 or 7
		if Context.Target and Context.Target.Character then
			local TargetRoot = Context.Target.Character:FindFirstChild("HumanoidRootPart")
			if TargetRoot and (TargetRoot.Position - Context.Root.Position).Magnitude < 6 then
				Context.Director:ApplyMireMark(Context.Target, 5)
			end
		end
	end,

	OnDefeated = function(Context, Player: Player?)
		if Player then
			Context.Director:Reward(Player, 70)
			Context.Director:DropResource(Context.Root.Position, "MireBloom")
		end
	end,
}

return CreatureCatalog
