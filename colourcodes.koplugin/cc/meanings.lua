-- The colour key: what each highlight colour means. Tap a row to rename.

local AppScreen = require("cckit/screen")
local Icons = require("cckit/icons")
local Theme = require("cckit/theme")
local gfx = require("cckit/gfx")
local ui = require("cckit/ui")
local Palette = require("cc/palette")

local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local _ = require("gettext")

local floor = math.floor
local S = Theme.S

local Meanings = AppScreen:extend{}

-- Asks for a new meaning for one colour. Used here and from the board.
function Meanings.rename(screen, app, colour)
    local dialog
    dialog = InputDialog:new{
        title = string.format(_("What does %s mean?"), _(Palette.labels[colour]):lower()),
        input = app.store.meanings[colour] or "",
        input_hint = _(Palette.default_meanings[colour]),
        buttons = { {
            {
                text = _("Cancel"),
                id = "close",
                callback = function()
                    UIManager:close(dialog)
                end,
            },
            {
                text = _("Save"),
                is_enter_default = true,
                callback = function()
                    local text = dialog:getInputText():gsub("^%s+", ""):gsub("%s+$", "")
                    UIManager:close(dialog)
                    app.store.meanings[colour] = text ~= "" and text or Palette.default_meanings[colour]
                    app.store:save()
                    screen:redraw("full")
                end,
            },
        } },
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

function Meanings:render(bb)
    local m = self.m
    local app = self.app
    gfx.fill(bb, 0, 0, m.w, m.h, Theme.c.paper)
    local y = ui.appBar(self, bb, {
        title = _("Colour key"),
        subtitle = _("What each highlight colour means"),
        back = function() self:close() end,
    })

    local counts = {}
    for _i, item in ipairs(app.items) do
        counts[item.colour] = (counts[item.colour] or 0) + 1
    end

    y = y + S(8)
    local footer_h = S(84)
    local row_h = floor((m.h - y - footer_h) / #Palette.names)
    for _i, name in ipairs(Palette.names) do
        local colour = Palette.colour(name)
        local cy = y + floor(row_h / 2)
        gfx.circle(bb, m.pad + S(26), cy, S(20), colour)
        local meaning = app.store:meaning(name)
        gfx.text(bb, meaning, m.pad + S(62), cy - S(24), { size = 17, bold = true, max_width = m.w - S(200) })
        local n = counts[name] or 0
        local sub = _(Palette.labels[name])
        if n > 0 then
            sub = sub .. "  \194\183  " .. string.format(n == 1 and _("%d highlight") or _("%d highlights"), n)
        end
        gfx.text(bb, sub, m.pad + S(62), cy + S(4), { size = 12, color = Theme.grey.text2 })
        Icons.draw(bb, "edit", m.w - m.pad - S(22), cy, S(18), Theme.c.text2, Theme.c.paper)
        gfx.fill(bb, m.pad + S(62), y + row_h - S(1), m.w - 2 * m.pad - S(62), S(1), Theme.c.surface)
        self:hit(0, y, m.w, row_h, function()
            Meanings.rename(self, app, name)
        end)
        y = y + row_h
    end

    gfx.textbox(bb, _("Pick the colour when you highlight in a book. The meaning is only a name: the highlight itself keeps its colour."),
        m.pad + S(4), m.h - footer_h + S(14), m.w - 2 * m.pad - S(8), footer_h - S(20),
        { size = 12, fg = Theme.c.text2 })
end

return Meanings
