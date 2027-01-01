--!nolint
-- Puts the finished island and lighting into the place file, so it is visible and
-- editable in Roblox Studio before pressing Play.
-- Usage: lune run tools/bake.luau raw.rbxlx PetEmpire.rbxlx
local H = require("../tests/harness")
local process = require("@lune/process")
local fs = require("@lune/fs")

H.load(process.args[1])
local builder = H.server.require(H.game:GetService("ServerScriptService").PetEmpireServer.Services.MapBuilder)
builder.BuildMap().Parent = H.game:GetService("Workspace")
builder.SetUpLighting(H.game:GetService("Lighting"))
fs.writeFile(process.args[2], H.roblox.serializePlace(H.place, true))
print("Wrote " .. process.args[2])
