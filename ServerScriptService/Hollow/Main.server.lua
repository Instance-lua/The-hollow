--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remote = ReplicatedStorage.Hollow.Remotes.HollowUpdate
local Director = require(script.Parent.DungeonDirector)

local Dungeon = Director.new(Remote)
Dungeon:Start()
