-- Opens a book at a highlight.
--
-- EPUB and other reflowable books store the position as an XPointer
-- string and move with the "GotoXPointer" event. PDF and other page
-- books store a page number and move with "GotoPage"
-- (readerrolling.lua and readerpaging.lua, KOReader v2026.07.1).

local Event = require("ui/event")
local UIManager = require("ui/uimanager")

local Jump = {}

local function goTo(ui, item)
    if not ui or not item.page then
        return
    end
    if ui.link and ui.link.addCurrentLocationToStack then
        pcall(ui.link.addCurrentLocationToStack, ui.link)
    end
    if ui.rolling and type(item.page) == "string" then
        ui:handleEvent(Event:new("GotoXPointer", item.page, item.page))
    else
        local page = tonumber(item.page) or item.pageno
        if page then
            ui:handleEvent(Event:new("GotoPage", page))
        end
    end
end

-- plugin_ui is the reader or file manager the plugin was loaded in.
function Jump.open(plugin_ui, item)
    local doc = plugin_ui and plugin_ui.document
    if doc and doc.file == item.file then
        UIManager:nextTick(function()
            goTo(plugin_ui, item)
        end)
        return
    end
    local after_open = function(new_ui)
        UIManager:nextTick(function()
            goTo(new_ui, item)
        end)
    end
    if doc and plugin_ui.switchDocument then
        plugin_ui:switchDocument(item.file, nil, after_open)
    else
        local ReaderUI = require("apps/reader/readerui")
        ReaderUI:showReader(item.file, nil, nil, nil, after_open)
    end
end

return Jump
