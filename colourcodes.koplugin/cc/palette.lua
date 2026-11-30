-- KOReader's nine highlight colours, their screen colours and the
-- default meanings offered to start with.
--
-- Names and values from frontend/apps/reader/modules/readerhighlight.lua
-- and BlitBuffer.HIGHLIGHT_COLORS (KOReader v2026.07.1). "gray" has no
-- value there. KOReader draws it as a light grey.

local Blitbuffer = require("ffi/blitbuffer")

local Palette = {}

Palette.names = { "red", "orange", "yellow", "green", "olive", "cyan", "blue", "purple", "gray" }

Palette.labels = {
    red = "Red", orange = "Orange", yellow = "Yellow", green = "Green", olive = "Olive",
    cyan = "Cyan", blue = "Blue", purple = "Purple", gray = "Grey",
}

Palette.default_meanings = {
    red = "Disagree",
    orange = "Important",
    yellow = "Quote",
    green = "Look up",
    olive = "Example",
    cyan = "Question",
    blue = "New word",
    purple = "Idea",
    gray = "Unsorted",
}

local known = {}
for i, name in ipairs(Palette.names) do
    known[name] = i
end

function Palette.index(name)
    return known[name] or #Palette.names
end

-- Returns a known colour name for whatever is stored in a highlight.
function Palette.normalise(name, default)
    if type(name) == "string" then
        name = name:lower()
        if name == "grey" then
            name = "gray"
        end
        if known[name] then
            return name
        end
    end
    return default or "yellow"
end

local cache = {}

-- The colour as KOReader shows it in books.
function Palette.colour(name)
    if cache[name] then
        return cache[name]
    end
    local hex = Blitbuffer.HIGHLIGHT_COLORS and Blitbuffer.HIGHLIGHT_COLORS[name]
    local c
    if hex then
        local r, g, b = hex:match("#(%x%x)(%x%x)(%x%x)")
        c = Blitbuffer.ColorRGB32(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16), 0xFF)
    else
        c = Blitbuffer.ColorRGB32(160, 160, 160, 0xFF)
    end
    cache[name] = c
    return c
end

return Palette
