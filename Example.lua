repeat task.wait() until game:IsLoaded()

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')
local UserInputService = game:GetService('UserInputService')
local SoundService = game:GetService('SoundService')
local TweenService = game:GetService('TweenService')


local Modules = ReplicatedStorage.Modules
local Remotes = ReplicatedStorage.Remotes

local SpriteSheet = require(Modules.SpriteSheet)
local Trove = require(Modules.Trove)
local Utils = require(Modules.Utils)


local PlayerTrove = Trove.new()
local DialogueTrove = Trove.new()
local EventTrove = Trove.new() -- threads of running memevents

local FunctionTroves = {
	SpoopedOut = Trove.new()
}


local Map = workspace:WaitForChild('Map')


repeat task.wait() until Players.LocalPlayer ~= nil -- how can this even error...?


local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera


local Character: Model
local Animate: LocalScript
local Humanoid: Humanoid
local Root: Part


local HUD = Player:WaitForChild('PlayerGui'):WaitForChild('HUD')

-- These are only TEMPLATES now. Events clone them, they never show/modify the originals.
local Six = HUD:WaitForChild('Six')
local Seven = HUD:WaitForChild('Seven')

local Tweenslop = HUD:WaitForChild('Tweenslop')

local EscapeZeldri = HUD:WaitForChild('EscapeZeldri')

local FolkImage = HUD:WaitForChild('FolkImage')

local NearYourHouseGui = HUD:WaitForChild('NearYourHouseGui')

local HatsunePhone = HUD:WaitForChild('HatsunePhone')

local UwuClark = HUD:WaitForChild('UwuClark')

local ZeldriHear = HUD:WaitForChild('ZeldriHear')

local RestFrame = HUD:WaitForChild('RestFrame')

local StaminaGui = HUD:WaitForChild('Stamina')
local StaminaBar = StaminaGui:WaitForChild('Bar')

local FolkValley = HUD:WaitForChild('FolkValley')

local NotebookCount = HUD:WaitForChild('NotebookCount')

local DialogueFrame = HUD:WaitForChild('DialogueFrame')
local DialogueLabel = DialogueFrame.Label


local Camera_FOV = 0
local Camera_FOVAlpha = 0.1


local PleaseRestActive = false


local ArmColor = Color3.fromRGB(103, 135, 98)
local ArmBobScale = 0.4

local ArmAnimations = {
	Hit = {
		Keyframes = {
			{
				Duration = 0.1, Ease = 'Smooth',
				Offset1 = CFrame.new(-0.6, -0.7, -4.6) * CFrame.Angles(math.rad(-90), math.rad(-8), math.rad(34)),
			},
			{
				Duration = 0.1, Ease = 'Smooth',
				Offset1 = CFrame.new(0.7, -0.7, -4.6) * CFrame.Angles(math.rad(-60), math.rad(-8), math.rad(15)),
			},
		},
	},
	YellowDoorOpen = {
		Keyframes = {
			{
				Duration = 0.15, Ease = 'Smooth',
				Offset1 = CFrame.new(0.5, -0.7, -4.4) * CFrame.Angles(math.rad(-60), math.rad(-10), math.rad(15)),
				Offset2 = CFrame.new(-0.5, -0.7, -4.4) * CFrame.Angles(math.rad(-60), math.rad(10), math.rad(-15)),
			},
			{
				Duration = 0.3, Ease = 'Smooth',
				Offset1 = CFrame.new(2.2, -1.6, -3.6) * CFrame.Angles(math.rad(-25), math.rad(-30), math.rad(0)),
				Offset2 = CFrame.new(-2.2, -1.6, -3.6) * CFrame.Angles(math.rad(-25), math.rad(30), math.rad(-0)),
			},
		},
	},
}

local ArmEases = {
	Smooth = function(A) return A * A * (3 - 2 * A) end,
	Out = function(A) return 1 - (1 - A) ^ 3 end,
	In = function(A) return A * A * A end,
}


-- NOTE: Way easier to handle other stuff that also have multipliers no need to thank me =)
local Camera_FOVMultipliers = {
	SpoopedOut = 1,
	PoopMode = 1,
}

local SpoopMult = 2


local function GetFOVMult()
	local Result = 1
	for _, Mult in Camera_FOVMultipliers do
		Result = Result * Mult
	end
	return Result
end


------------------------CLONING---

-- Everything an event clones gets tracked here so a respawn / re-init can wipe it all.
local ActiveClones = {}

local function Track(Object)
	ActiveClones[Object] = true
	Object.Destroying:Once(function()
		ActiveClones[Object] = nil
	end)
	return Object
end


local function CleanClones()
	for Object in ActiveClones do
		Object:Destroy()
	end
	table.clear(ActiveClones)
end


-- Clones a HUD template next to the original (still hidden until the event shows it)
local function CloneGui(Original)
	local Clone = Original:Clone()
	Clone.Parent = Original.Parent
	return Track(Clone)
end


-- Clones a sound from SFX. Destroys itself when it finishes. Does NOT play.
local function CloneSound(Name)
	local Original = SoundService.SFX[Name]
	local Clone = Original:Clone()
	Clone.Parent = SoundService.SFX
	Clone.Ended:Once(function()
		Clone:Destroy()
	end)
	return Track(Clone)
end


local function PlaySFX(Name)
	local Sound = CloneSound(Name)
	Sound:Play()
	return Sound
end


local function WaitLoaded(Sound)
	if not Sound.IsLoaded then
		Sound.Loaded:Wait()
	end
end


local function FolkIntro()
	local BasePosition = UDim2.new(0.5, 0, 0.144, 0)
	local EndPosition = UDim2.new(0.5, 0, -0.3, 0)

	PlaySFX('FolkIntro')
	PlaySFX('FolkIntro2')

	local Folk = CloneGui(FolkValley)

	Folk.Position = BasePosition
	Folk.ImageTransparency = 1
	Folk.Visible = true

	TweenService:Create(Folk, TweenInfo.new(1, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		ImageTransparency = 0
	}):Play()

	PlayerTrove:Add(task.delay(3.5, function()
		TweenService:Create(Folk, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
			Position = EndPosition
		}):Play()

		task.wait(2)

		Folk:Destroy()
	end))
end


local function AddDialogue(Text, Duration, FadeIn, FadeOut)
	if not Text then return end


	FadeOut = FadeOut or 0.5
	FadeIn = FadeIn or 0.2
	Duration = 3


	local selfTrove = DialogueTrove:Add(Trove.new())


	local Label = selfTrove:Add(DialogueLabel:Clone())
	Label.Visible = true
	Label.Text = Text
	Label.Parent = DialogueFrame

	Label.TextTransparency = 1
	Label.TextStrokeTransparency = 1


	TweenService:Create(Label, TweenInfo.new(FadeIn), {
		TextTransparency = 0, TextStrokeTransparency = 0.4
	}):Play()

	selfTrove:Add(task.delay(Duration, function()
		TweenService:Create(Label, TweenInfo.new(FadeOut), {
			TextTransparency = 1, TextStrokeTransparency = 1
		}):Play()

		task.wait(FadeOut)

		Label:Destroy()
	end))

	return selfTrove
end


local function GetNPC(NPC)
	return workspace.Map[workspace:GetAttribute('Map')].Characters:FindFirstChild(NPC)
end


local function GetRestOffset1()
	return CFrame.new(1.4, -2.1, -4) * CFrame.Angles(0, math.rad(-30), math.rad(21))
end


local function GetRestOffset2()
	return CFrame.new(-1.4, -15, -4) * CFrame.Angles(0, math.rad(30), math.rad(-21))
end


local function MakeArmPart(Name)
	local Part = Instance.new('Part')
	Part.Name = Name
	Part.Anchored = true
	Part.CanCollide = false
	Part.CanQuery = false
	Part.CanTouch = false
	Part.Color = ArmColor
	Part.Material = Enum.Material.SmoothPlastic


	local Mesh = Instance.new('SpecialMesh')
	Mesh.MeshId = 'rbxassetid://73706483794360'
	Mesh.Scale = Vector3.new(0.25, 0.7, 0.25)
	Mesh.Parent = Part


	Part.Parent = workspace.CurrentCamera
	return Part
end


local GameClient = {
	Memevents = {Troves = {}, CustomValues = {}}, -- A bit of an upgrade.

	spawnLocation = function()
		return Map[workspace:GetAttribute('Map')].Spawns.Spawn
	end,

	walkSpeed = 30,
	sprintSpeed = 45,
	lowStaminaSpeed = 28,
	tiredSpeed = 31 -- trolg
}

 
------------------------MEMEVENTS---


GameClient.Memevents.PoopMode = function()
	PlaySFX('VineBoom')

	Camera_FOVMultipliers.PoopMode = 0

	local Frame = CloneGui(EscapeZeldri)
	local Text = Frame:WaitForChild('TextLabel')

	Frame.BackgroundTransparency = 1
	Text.TextTransparency = 1
	Text.TextColor3 = Color3.fromRGB(255, 255, 255)

	Frame.Visible = true

	TweenService:Create(Frame, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.5
	}):Play()

	TweenService:Create(Text, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		TextTransparency = 0,
	}):Play()

	task.wait(1.1)

	TweenService:Create(Text, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		TextColor3 = Color3.fromRGB(255, 0, 0),
	}):Play()

	task.wait(1.3)

	TweenService:Create(Frame, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1
	}):Play()

	TweenService:Create(Text, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		TextTransparency = 1,
	}):Play()

	task.wait(0.5)

	Frame:Destroy()
end


GameClient.Memevents.Backrooms = function()--AddDialogue('Arby\'s! We have, the meats!')
	--Dialogue
	task.spawn(function()
		local WiredSound = PlaySFX('Wired')
		repeat task.wait() until WiredSound.IsLoaded

		AddDialogue('It\'s just the way we\'re', 0.8)
		task.wait(0.7)
		AddDialogue('Wired...', 2)
	end)
	
	
	--Clark
	local BasePosition = UDim2.new(0.162, 0, 0.61, 0)
	local BaseTransparency = 0.5
	
	local Info = TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

	local Clark = CloneGui(UwuClark)
	Clark.ImageTransparency = 1
	Clark.Visible = true

	local X = 0
	
	task.spawn(function()
		-- stops on its own once the clone is destroyed (used to loop forever)
		while Clark.Parent and task.wait() do
			Clark.Position = BasePosition + UDim2.new(X, 0, 0, 0)
			X += 0.001
		end
	end)
	
	TweenService:Create(Clark, Info, {ImageTransparency = BaseTransparency}):Play()
	
	task.wait(1.3)
	
	TweenService:Create(Clark, Info, {ImageTransparency = 1}):Play()
	
	task.wait(1)
	
	Clark:Destroy()
end


GameClient.Memevents.Troves.IEarThat = Trove.new()


GameClient.Memevents.IEarThat = function()
	local Bin = GameClient.Memevents.Troves.IEarThat
	Bin:Clean()
	
	local BasePosition = UDim2.new(0.95, 0, 0.95, 0)
	local StartEndPosition = UDim2.new(1.2, 0, 0.95, 0)

	local Hear = Bin:Add(CloneGui(ZeldriHear))
	
	Bin:Add(task.spawn(function()
		Hear.Position = StartEndPosition
		Hear.Visible = true

		TweenService:Create(Hear, TweenInfo.new(0.3), {
			Position = BasePosition
		}):Play()
		
		task.wait(2.5)

		TweenService:Create(Hear, TweenInfo.new(0.3), {
			Position = StartEndPosition
		}):Play()

		task.wait(0.3)

		Hear:Destroy()
	end))
end


GameClient.Memevents.DoorKnocks = function()
	PlaySFX('DoorKnocks')
end


GameClient.Memevents.HatsunePhone = function()
	local Phone = CloneGui(HatsunePhone)
	Phone.Visible = true

	local Ringtone = PlaySFX('HatsuneRingtone')
	WaitLoaded(Ringtone)
	task.wait(Ringtone.TimeLength)

	Phone:Destroy()
end

GameClient.Memevents.Troves.NearYourHouse = Trove.new()

GameClient.Memevents.NearYourHouse = function()
	local Bin = GameClient.Memevents.Troves.NearYourHouse
	Bin:Clean()

	local Gui = Bin:Add(CloneGui(NearYourHouseGui))
	local HouseKM = Gui:WaitForChild('KM')
	
	Bin:Add(task.spawn(function()
		Gui.Visible = true

		task.spawn(function()
			repeat
				local Zeldri = GetNPC('Zeldri')

				if Root and Zeldri then
					HouseKM.Text = tostring(math.floor((Root.Position - Zeldri.PrimaryPart.Position).Magnitude))..' KM'
				end
				task.wait()
			until not Gui.Parent
		end)

		for i = 1, 6 do
			local Boom = PlaySFX('VineBoom')
			WaitLoaded(Boom)
			task.wait(Boom.TimeLength + 0.3)
		end

		Gui:Destroy()
	end))
end


GameClient.Memevents.MarkFolkson = function()
	local Scream = PlaySFX('FlapjackScream')
	repeat task.wait() until Scream.IsLoaded
	
	local RandomImages = {
		'101485076164080',
		'102896173610941',
		'11279001296',
		'112247228478851',
		'103421264757270',--walking
		'136398722583413',
		"15989060288",
		'18129054995',
		'127458949234136',
		
	}

	-- pick once so we actually preload the image we show
	local Chosen = 'rbxassetid://'..RandomImages[math.random(1, #RandomImages)]
	
	game:GetService('ContentProvider'):PreloadAsync({Chosen})

	local Image = CloneGui(FolkImage)
	Image.Image = Chosen
	Image.Visible = true
	Image.ImageTransparency = 0
	
	TweenService:Create(Image, TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {ImageTransparency = 1}):Play()

	task.wait(2)

	Image:Destroy()
end

GameClient.Memevents.Troves.SixSeven = Trove.new()

GameClient.Memevents.SixSeven = function()
	local Bin = GameClient.Memevents.Troves.SixSeven
	Bin:Clean()

	local SixClone = Bin:Add(CloneGui(Six))
	local SevenClone = Bin:Add(CloneGui(Seven))
	
	Bin:Add(task.spawn(function()
		SixClone.Visible = true
		SevenClone.Visible = true
		
		for i = 1, 2 do
			local Sound = PlaySFX('SixSeven')
			WaitLoaded(Sound)
			task.wait(Sound.TimeLength + 0.2)
		end

		SixClone:Destroy()
		SevenClone:Destroy()
	end))
end


GameClient.Memevents.Troves.Tweenslop = Trove.new()


GameClient.Memevents.Troves.Tweenslop2 = Trove.new()

GameClient.Memevents.Tweenslop2 = function()
	local Bin = GameClient.Memevents.Troves.Tweenslop2
	Bin:Clean()

	-- built from the Tweenslop template at event time instead of once at load
	local Label = CloneGui(Tweenslop)
	Label.Position = UDim2.fromScale(0.216, 0.417)
	Label.Name = 'Tweenslop2'
	Label.Image = 'rbxassetid://118062632012603'
	Label.Visible = false

	local Sound = CloneSound('Tweenslop2')
	local Stop

	Bin:Add(function()
		if Stop then
			Stop()
			Stop = nil
		end

		Sound:Destroy()
		Label:Destroy()
	end)

	Bin:Add(task.spawn(function()
		game:GetService('ContentProvider'):PreloadAsync({Sound, Label})

		Label.Visible = true
		Sound:Play()

		Stop = SpriteSheet:Play(Label, 1140, 1200, 6, 5, 12, 28)

		task.wait(Sound.TimeLength)

		Stop()
		Stop = nil
		Label:Destroy()
	end))
end


GameClient.Memevents.YouAreTweenslopLOL = function()
	if not Character or not Root then return end
	
	local Sound = PlaySFX('Tweenslop2')

	local Holder = Track(Instance.new('Frame'))
	Holder.BackgroundTransparency = 1
	Holder.Position = UDim2.fromScale(0.1, 0.4)
	Holder.Size = UDim2.fromScale(0.2, 0.35)
	Holder.Parent = HUD

	local Background = Instance.new('ImageLabel')
	Background.BackgroundTransparency = 1
	Background.Size = UDim2.fromScale(1, 1)
	Background.Image = 'rbxassetid://99833424700172'
	Background.ZIndex = 1
	Background.Parent = Holder

	local Viewport = Instance.new('ViewportFrame')
	Viewport.BackgroundTransparency = 1
	Viewport.Size = UDim2.fromScale(1, 1)
	Viewport.ZIndex = 2
	Viewport.Parent = Holder

	Character.Archivable = true
	local Clone = Character:Clone()

	for _, Item in Clone:GetDescendants() do
		if Item:IsA('BaseScript') or Item:IsA('Sound') then
			Item:Destroy()
		end
	end

	Clone.PrimaryPart.Anchored = true
	Clone:PivotTo(CFrame.new())
	local World = Instance.new('WorldModel')
	World.Parent = Viewport
	Clone.Parent = World

	local Cam = Instance.new('Camera')
	Cam.FieldOfView = 35
	Cam.Parent = Viewport
	Viewport.CurrentCamera = Cam

	local CloneHumanoid = Clone:FindFirstChildOfClass('Humanoid')
	local Animator = CloneHumanoid:FindFirstChildOfClass('Animator') or Instance.new('Animator', CloneHumanoid)

	local Animation = Instance.new('Animation')
	Animation.AnimationId = 'rbxassetid://133615597181177'

	local Track_ = Animator:LoadAnimation(Animation)
	Track_.Looped = true
	Track_:Play()

	task.spawn(function()
		-- used to be `while Cam and Holder`, which never became false
		while Holder.Parent do
			Background.Rotation = math.cos(os.clock() * 10) * 30
			Background.Size = UDim2.fromScale(1, math.abs(math.sin(os.clock() * 10)) + 0.2)
			Cam.CFrame = CFrame.lookAt(Vector3.new(8, -0.5, -9), Vector3.new(0, 1, 0)) * CFrame.Angles(math.rad(math.sin(os.clock() * 30) * 1), math.rad(0), math.rad(0)) + Vector3.new(math.abs(math.cos(os.clock() * 20) * 2) - (2 / 1), math.sin(os.clock() * 10) * 1.2, 0)
			task.wait()
		end
	end)
	
	Sound.Ended:Wait()
	
	Holder:Destroy()
end


GameClient.Memevents.Tweenslop = function()
	local Bin = GameClient.Memevents.Troves.Tweenslop
	Bin:Clean()

	local Images = {
		'rbxassetid://84840928773864',
		'rbxassetid://71736877362886'
	}

	local Label = CloneGui(Tweenslop)
	local Sound = CloneSound('Tweenslop')
	local Stop

	Bin:Add(function()
		if Stop then
			Stop()
			Stop = nil
		end

		Sound:Destroy()
		Label:Destroy()
	end)

	Bin:Add(task.spawn(function()
		WaitLoaded(Sound)

		Label.Image = Images[math.random(1, #Images)]
		Label.Visible = true
		Sound:Play()
		
		if Label.Image == 'rbxassetid://84840928773864' then
			Stop = SpriteSheet:Play(Label, 1596, 1200, 6, 5, 12)
		elseif Label.Image == 'rbxassetid://71736877362886' then
			Stop = SpriteSheet:Play(Label, 2464, 1920, 8, 8, 12)
		end

		task.wait(Sound.TimeLength)

		if Stop then
			Stop()
			Stop = nil
		end

		Label:Destroy()
	end))
end


----------------------------------
----------------------------------


-- Runs a memevent in its own tracked thread so it gets cancelled on cleanup
function GameClient:RunMemevent(Name)
	local Event = GameClient.Memevents[Name]

	-- Memevents also holds `Troves` / `CustomValues`, those are not events
	if typeof(Event) ~= 'function' then
		warn('[GameClient] unknown memevent: '..tostring(Name))
		return
	end

	EventTrove:Add(task.spawn(Event))
end


function GameClient:PleaseRest(bool)	
	if bool ~= PleaseRestActive then
		RestFrame.Visible = bool

		TweenService:Create(SoundService.SFX.PleaseRest, TweenInfo.new(0.5), {
			Volume = bool and 5 or 0
		}):Play()
	end
	
	PleaseRestActive = bool
end


-- Calls when zeldri is in sight
function GameClient:SpoopedOut()
	FunctionTroves.SpoopedOut:Clean()

	Camera_FOVMultipliers.SpoopedOut = math.max(1, (Camera_FOVMultipliers.SpoopedOut - 1)) * SpoopMult

	PlaySFX('SpoopedOut')

	FunctionTroves.SpoopedOut:Add(task.spawn(function()
		repeat
			Camera_FOVMultipliers.SpoopedOut = math.lerp(Camera_FOVMultipliers.SpoopedOut, 1, 0.06)
			task.wait()
		until Camera_FOVMultipliers.SpoopedOut <= 1
		Camera_FOVMultipliers.SpoopedOut = 1
	end))
end


function GameClient:PlayArmAnimation(Name)
	if GameClient._PlayArm then
		GameClient._PlayArm(Name)
	end
end


UserInputService.InputBegan:Connect(function(Input, GameProccessedEvent)
	if GameProccessedEvent then return end
	if Input.KeyCode == Enum.KeyCode.R then
		GameClient:RunMemevent('Backrooms')
	end
end)


-- Wipes everything events / function effects created. Called from PlayerTrove.
local function CleanupEvents()
	EventTrove:Clean()
	DialogueTrove:Clean()

	for _, Bin in GameClient.Memevents.Troves do
		Bin:Clean()
	end

	for _, Bin in FunctionTroves do
		Bin:Clean()
	end

	CleanClones()

	for Key in Camera_FOVMultipliers do
		Camera_FOVMultipliers[Key] = 1
	end

	GameClient:PleaseRest(false)
end


function GameClient:InitPlayer()
	PlayerTrove:Clean()
	PlayerTrove:Add(CleanupEvents)

	Character = Player.Character or Player.CharacterAdded:Wait()
	Animate = Character:WaitForChild('Animate')
	Humanoid = Character and Character:FindFirstChildOfClass('Humanoid')
	Root = Character.PrimaryPart

	local CameraSubject = Root


	if not Humanoid or not Root then return end


	local IsSprinting = false
	local LookingBack = false
	local DoFootstep = false
	
	
	local Stamina = 100
	local MaxStamina = Stamina


	local BobMult = 0
	local BobAdder = 0.05
	local BobDeadder = 0.03

	local BobAmount = 0.5
	local BobTime = 0
	local Phase = 0

	local BobSprintMult = 2

	local BobAdderSprintMult = 1.2
	
	
	local StaminaDrain = 0.22
	local StaminaRefill = 0.25
	
	local StaminaTiredAmount = 30
	
	local StaminaWaitForRefill = 0 -- When 0 refills stamina, its somewhere in the code but it starts at 30-40'ish when sprinting


	local Camera_X = 0
	Camera_FOV = 60

	local CameraOffset = Vector3.new(0, 0, 0)

	local CameraAlpha = 0.2
	local CameraOffsetAlpha = 0.5 -- Bob alpha too
	
	local CanSeeZeldri = false
	local OldCanSeeZeldri = false
	
	
	local Zeldri


	local SprintFOV = 80
	local WalkingFOV = 60
	


	local function SetTransparency()
		for _, part in Character:GetChildren() do
			if not part:IsA("BasePart") then 
				if not part:IsA("Accessory") then continue end
				part.Handle.LocalTransparencyModifier = 1
				continue
			end
			part.LocalTransparencyModifier = 1
		end
	end 


	local Arm1 = PlayerTrove:Add(MakeArmPart('Arm1'))
	local Arm2 = PlayerTrove:Add(MakeArmPart('Arm2'))


	local ArmOffset1 = GetRestOffset1()
	local ArmOffset2 = GetRestOffset2()


	local ArmAnimId = 0
	local CurrentArmAnim = nil
	local ArmBobBlend = 1


	local function PlayArm(Name)
		local Anim = ArmAnimations[Name]
		if not Anim then return end
		ArmAnimId += 1
		local ThisId = ArmAnimId
		CurrentArmAnim = Name
		task.spawn(function()
			local function Tween(To1, To2, Duration, Ease)
				local From1, From2 = ArmOffset1, ArmOffset2
				local EaseFunc = ArmEases[Ease or 'Smooth']
				local Start = os.clock()
				while true do
					if ThisId ~= ArmAnimId then return false end
					local A = math.clamp((os.clock() - Start) / Duration, 0, 1)
					local Eased = EaseFunc(A)
					ArmOffset1 = From1:Lerp(To1, Eased)
					ArmOffset2 = From2:Lerp(To2, Eased)
					if A >= 1 then return true end
					RunService.RenderStepped:Wait()
				end
			end
			for _, Key in Anim.Keyframes do
				if not Tween(Key.Offset1 or GetRestOffset1(), Key.Offset2 or GetRestOffset2(), Key.Duration, Key.Ease) then return end
				if Key.Hold then
					task.wait(Key.Hold)
					if ThisId ~= ArmAnimId then return end
				end
			end
			if not Tween(GetRestOffset1(), GetRestOffset2(), 0.35, 'Out') then return end
			CurrentArmAnim = nil
		end)
	end


	GameClient._PlayArm = PlayArm


	PlayerTrove:Add(function()
		ArmAnimId += 1
		GameClient._PlayArm = nil
	end)



	--//updates
	local function UpdateCamera()
		local Delta = UserInputService:GetMouseDelta()
		local MouseSensitivity = UserInputService.MouseDeltaSensitivity * 2


		Camera_X -= Delta.X / MouseSensitivity
		Camera_FOV = if IsSprinting then SprintFOV else WalkingFOV * GetFOVMult()


		local Angle = CFrame.Angles(0, math.rad(Camera_X + if LookingBack then 180 else 0), 0)

		local Origin = CameraSubject.Position + Humanoid.CameraOffset + Angle:VectorToWorldSpace(CameraOffset)


		Camera.CFrame = CFrame.new(Origin) * Angle

		Camera.CameraType = Enum.CameraType.Scriptable
		Camera.FieldOfView = math.lerp(Camera.FieldOfView, Camera_FOV, Camera_FOVAlpha)

		SetTransparency()
	end


	local function UpdateCharacter()
		local MoveDirection = if LookingBack then -Humanoid.MoveDirection else Humanoid.MoveDirection

		local IsMoving = MoveDirection.Magnitude > 0
		local MoveUnit = MoveDirection.Unit

		local MoveSpeed = 0
		
		
		local IsTired = Stamina <= StaminaTiredAmount
		IsSprinting = Stamina > 0 and IsMoving and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		LookingBack = UserInputService:IsKeyDown(Enum.KeyCode.Space)
		
		
		if IsSprinting then
			MoveSpeed = GameClient.sprintSpeed
		else
			if Stamina > 0 then
				MoveSpeed = GameClient.walkSpeed
			else
				if not IsTired then
					MoveSpeed = GameClient.tiredSpeed
				else
					MoveSpeed = GameClient.lowStaminaSpeed
				end
			end
		end
		
		
		GameClient:PleaseRest(Stamina <= 0)


		if IsMoving then
			BobTime += 0.02 * (MoveSpeed / 4)
			BobMult = math.min(BobAmount * if IsSprinting then BobSprintMult else 1, BobMult + BobAdder * if IsSprinting then BobAdderSprintMult else 1)
			
			if IsSprinting then
				Stamina = math.max(0, Stamina - StaminaDrain)
				StaminaWaitForRefill = 20
			end
		else
			BobMult = math.max(0, BobMult - BobDeadder)
			if BobMult == 0 then
				BobTime = 0
			end
			
			StaminaWaitForRefill = math.max(0, StaminaWaitForRefill - 1)
			
			if StaminaWaitForRefill <= 0 then
				Stamina = math.min(MaxStamina, Stamina + StaminaRefill)
			end
		end


		Phase = BobTime


		local Bob_Y = math.abs(math.sin(Phase)) * BobMult
		local Bob_X = 0 or math.cos(Phase) * BobMult
				
				
		if IsMoving then
			if math.floor(Bob_Y * 100) <= 20 then
				if DoFootstep then
					if SoundService.SFX.Footstep.IsPlaying then
						SoundService.SFX.Footstep:Stop()
					end
					SoundService.SFX.Footstep.PlaybackSpeed = Random.new():NextNumber(0.6, 1.3)
					SoundService.SFX.Footstep:Play()
				end

				DoFootstep = false
			else
				DoFootstep = true
			end
		end
		
		
		Zeldri = workspace.Map[workspace:GetAttribute('Map')].Characters:FindFirstChild('Zeldri')
		
		if Zeldri then
			CanSeeZeldri = Utils:CanSee(Zeldri.PrimaryPart, Root)
			
			
			if CanSeeZeldri and not OldCanSeeZeldri then
				GameClient:SpoopedOut()
			end
			
			
			OldCanSeeZeldri = CanSeeZeldri
		end
		
		
		Camera_FOVMultipliers.PoopMode = math.lerp(Camera_FOVMultipliers.PoopMode, 1, 0.03)


		CameraOffset = CameraOffset:Lerp(Vector3.new(Bob_X, Bob_Y, 0), CameraOffsetAlpha)


		Root.AssemblyLinearVelocity = MoveUnit * MoveSpeed
		Root.AssemblyAngularVelocity = Vector3.zero
	end


	local function UpdateArms(DeltaTime)
		local BlendTarget = if CurrentArmAnim then 0 else 1
		ArmBobBlend = math.lerp(ArmBobBlend, BlendTarget, math.min(1, DeltaTime * 10))

		local BobX = math.cos(Phase) * BobMult * ArmBobScale * ArmBobBlend
		local BobY = -math.abs(math.sin(Phase)) * BobMult * ArmBobScale * ArmBobBlend

		local ArmBobCF = CFrame.new(BobX, BobY, 0)

		Arm1.CFrame = Camera.CFrame * ArmBobCF * ArmOffset1
		Arm2.CFrame = Camera.CFrame * ArmBobCF * ArmOffset2
	end
	

	local function UpdateNotebookCount()
		NotebookCount.Text = workspace:GetAttribute('CollectedNotebooks')..'/'..Utils:GetNotebookCount()..' Notebooks'
	end
	
	
	local function UpdateStaminaBar()
		StaminaBar.Size = UDim2.new(math.min(100, Stamina / 100), 0, 1, 0)
	end
	
	
	PlayerTrove:BindToRenderStep('ZeldriChar', Enum.RenderPriority.Character.Value + 1, UpdateCharacter)
	PlayerTrove:BindToRenderStep('ZeldriCam', Enum.RenderPriority.Camera.Value + 1, UpdateCamera)
	PlayerTrove:BindToRenderStep('ZeldriArms', Enum.RenderPriority.Camera.Value + 2, UpdateArms)
	PlayerTrove:BindToRenderStep('NotebookUpdate', 1000, UpdateNotebookCount)
	PlayerTrove:BindToRenderStep('StaminaUpdate', 1000, UpdateStaminaBar)

	Animate.idle.Animation1.AnimationId = 'rbxassetid://126989476855445'
	Animate.idle.Animation2.AnimationId = 'rbxassetid://126989476855445'
	Animate.walk.WalkAnim.AnimationId = 'rbxassetid://134992134126390'
	Animate.run.RunAnim.AnimationId = 'rbxassetid://134992134126390'

	Humanoid.CameraOffset = Vector3.new(0, 1, 0)
	Humanoid.JumpPower = 0
	Humanoid.WalkSpeed = 0

	Character:PivotTo(GameClient.spawnLocation().CFrame * CFrame.new(0, 3, 0))

	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = false
	
	ZeldriHear.Visible = false
	UwuClark.Visible = false
	HatsunePhone.Visible = false
	FolkValley.Visible = false
	NotebookCount.Visible = true
	StaminaGui.Visible = true
	NearYourHouseGui.Visible = false
	FolkImage.Visible = false
	EscapeZeldri.Visible = false
	Tweenslop.Visible = false
	Six.Visible = false
	Seven.Visible = false
	
	HUD.Enabled = true
	
	PlayerTrove:Add(function()
		ZeldriHear.Visible = false
		UwuClark.Visible = false
		HatsunePhone.Visible = false
		FolkValley.Visible = false
		NotebookCount.Visible = false
		StaminaGui.Visible = false
		NearYourHouseGui.Visible = false
		FolkImage.Visible = false
		EscapeZeldri.Visible = false
		Tweenslop.Visible = false
		
		HUD.Enabled = false

		-- give the player their mouse / camera back
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
		Camera.CameraType = Enum.CameraType.Custom
	end)
	
	PlayerTrove:Add(Remotes.PlayerArmAnim.OnClientEvent:Connect(function(Name)
		GameClient:PlayArmAnimation(Name)
	end))
	
	PlayerTrove:Add(Remotes.Memevent.OnClientEvent:Connect(function(Name)
		GameClient:RunMemevent(Name)
	end))
	
	PlayerTrove:Add(Remotes.RefillStamina.OnClientEvent:Connect(function()
		Stamina = MaxStamina
	end))
	
	PlayerTrove:Add(task.delay(0.5, FolkIntro))
	
	for _, Sound in Root:GetChildren() do
		if Sound:IsA('Sound') then
			Sound:Destroy()
		end
	end
end


return GameClient
