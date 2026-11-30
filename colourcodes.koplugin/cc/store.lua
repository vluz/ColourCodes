-- Saved settings: colour meanings, review states, daily goal, export folder.

local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")
local Palette = require("cc/palette")
local Review = require("cc/review")

local Store = {}
Store.__index = Store

Store.DEFAULT_EXPORT_DIR = "/mnt/onboard/Highlights"

function Store:new()
    local o = setmetatable({}, self)
    o.settings = LuaSettings:open(DataStorage:getSettingsDir() .. "/colourcodes.lua")
    o.meanings = o.settings:readSetting("meanings") or {}
    for name, meaning in pairs(Palette.default_meanings) do
        if o.meanings[name] == nil then
            o.meanings[name] = meaning
        end
    end
    o.states = o.settings:readSetting("states") or {}
    o.goal = o.settings:readSetting("goal") or 5
    o.export_dir = o.settings:readSetting("export_dir") or Store.DEFAULT_EXPORT_DIR
    o.done = o.settings:readSetting("done") or {}
    return o
end

function Store:save()
    self.settings:saveSetting("meanings", self.meanings)
    self.settings:saveSetting("states", self.states)
    self.settings:saveSetting("goal", self.goal)
    self.settings:saveSetting("export_dir", self.export_dir)
    self.settings:saveSetting("done", self.done)
    self.settings:flush()
end

function Store:meaning(colour)
    local m = self.meanings[colour]
    if m and m ~= "" then
        return m
    end
    return Palette.labels[colour] or colour
end

-- How many highlights were reviewed today.
function Store:doneToday()
    local today = Review.today()
    if self.done.date ~= today then
        return 0
    end
    return self.done.count or 0
end

function Store:grade(item, grade)
    local today = Review.today()
    self.states[item.key] = Review.grade(self.states[item.key], grade, today)
    if self.done.date ~= today then
        self.done = { date = today, count = 0 }
    end
    self.done.count = (self.done.count or 0) + 1
    self:save()
end

-- Today's queue from a list of highlights, after what is already done.
function Store:queue(items)
    local left = math.max(0, self.goal - self:doneToday())
    return Review.queue(items, self.states, Review.today(), left)
end

return Store
