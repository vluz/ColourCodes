--[[--
Colour Codes: give each highlight colour a meaning, see highlights from
every book together, review a few each day, and export them.
--]]--

local Dispatcher = require("dispatcher")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

-- Plugin modules load here, while the plugin folder is on package.path.
local Board = require("cc/board")
local Collect = require("cc/collect")
local Store = require("cc/store")

local ColourCodes = WidgetContainer:extend{
    name = "colourcodes",
    is_doc_only = false,
}

function ColourCodes:init()
    Dispatcher:registerAction("colourcodes_open", {
        category = "none", event = "ColourCodesOpen", title = _("Colour Codes"), general = true,
    })
    self.ui.menu:registerToMainMenu(self)
end

function ColourCodes:addToMainMenu(menu_items)
    menu_items.colourcodes = {
        text = _("Colour Codes"),
        sorting_hint = "tools",
        callback = function()
            self:open()
        end,
    }
end

function ColourCodes:open()
    -- Highlights without a stored colour use the reader's default colour.
    local default_colour = G_reader_settings:readSetting("highlight_color") or "yellow"
    local items, books = Collect.all(self.ui, default_colour)
    local doc = self.ui and self.ui.document
    local app = {
        store = Store:new(),
        items = items,
        books = books,
        plugin_ui = self.ui,
        current_file = doc and doc.file or nil,
    }
    Board:new{ app = app }:open()
end

function ColourCodes:onColourCodesOpen()
    self:open()
    return true
end

return ColourCodes
