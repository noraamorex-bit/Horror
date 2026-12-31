--[[
	World — builds (and rebuilds) the whole level into workspace.World.
	World.build() -> refs, World.destroy(), World.folder(), World.refs(), World.signs()
]]

local House = require(script.Parent.House)
local Interior = require(script.Parent.Interior)
local Dress = require(script.Parent.Dress)
local Haunt = require(script.Parent.Haunt)
local Refit = require(script.Parent.Refit)
local Furnish = require(script.Parent.Furnish)
local Finish = require(script.Parent.Finish)
local Exterior = require(script.Parent.Exterior)
local Neighborhood = require(script.Parent.Neighborhood)
local Burrow = require(script.Parent.Burrow)
local Depth = require(script.Parent.Depth)
local Props = require(script.Parent.Props)
local Signs = require(script.Parent.Signs)
local Grain = require(script.Parent.Grain)
local Contact = require(script.Parent.Contact)

local World = {}
local ctx
local folder: Folder? = nil
local refs = {}

function World.init(c)
	ctx = c
end

function World.build()
	World.destroy()
	local f = Instance.new("Folder")
	f.Name = "World"
	f.Parent = workspace
	folder = f
	refs = House.build(ctx, f)
	Finish.build(ctx, f)
	Interior.build(ctx, f, refs)
	-- the lived-in layer: laundry, posters, toasters, toys
	refs.Dressing = Dress.build(ctx, f)
	-- (v131) what he's done to the house: the attic, the scratched photo, the drawings
	-- (v143) the house furnished: halls, bedrooms, warm pools of light (World/Furnish)
	for _, p in Furnish.build(ctx, f) do
		table.insert(refs.Dressing, p)
	end
	for _, p in Haunt.build(ctx, f) do
		table.insert(refs.Dressing, p)
	end
	-- (v179) the refit: the cellar's rows, the piano, the pool table, the radios
	for _, p in Refit.build(ctx, f) do
		table.insert(refs.Dressing, p)
	end
	Exterior.build(ctx, f, refs)
	Neighborhood.build(ctx, f)
	-- under it all: what he dug (the secret ending, FinaleService)
	refs.Burrow = Burrow.build(ctx, f)
	-- Halloween: tonight's candies (only during the event)
	if ctx.Halloween then
		ctx.Halloween.place(f)
	end
	-- the winter event: snow outside, the tree in the living room, tonight's presents
	if ctx.Winter then
		for _, p in ctx.Winter.build(f) do
			table.insert(refs.Dressing, p)
		end
	end
	-- last: pull apart any surfaces that would flicker against each other
	Depth.resolve(f)
	-- (v185) a soft shade where the furniture meets the floor
	Contact.build(f, ctx.Layout.Y)
	-- nicer Creator Store models for the small props, loaded in the background
	Props.watch(f)
	-- (v185) real surfaces on the floors, bricks, plaster and siding, loaded in the background too
	Grain.watch(f)
	Props.preload("PoliceCar")
	-- objective markers for doors
	for _, door in ctx.Doors.all() do
		ctx.Objectives.setTarget("Door_" .. door.Id, door.Position)
	end
	return refs
end

function World.destroy()
	if folder then
		folder:Destroy()
		folder = nil
	end
	refs = {}
end

-- the blackout: his wet footprints from the attic hatch along the upstairs hall (Signs)
function World.signs()
	if folder and not folder:FindFirstChild("Footprints") then
		Signs.footprints(folder)
	end
	-- (v179) and the black coat and the top hat are gone from the hat stand
	if folder then
		Refit.uninvited(folder)
	end
end

function World.folder(): Folder
	return folder :: Folder
end

function World.refs()
	return refs
end

return World
