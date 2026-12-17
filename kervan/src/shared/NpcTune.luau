-- Server NPC humanoids: states they never use are switched off so the engine stops testing for them each step
local NpcTune = {}

NpcTune.OFF = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.StrafingNoPhysics,
}

function NpcTune.lean(hum: Humanoid)
	for _, s in NpcTune.OFF do
		hum:SetStateEnabled(s, false)
	end
end

return NpcTune
