-- One highlight, full size. Two modes:
--   browse: swipe through a list, open the book at the highlight.
--   review: today's queue with Again, Keep and Retire.

local AppScreen = require("cckit/screen")
local Icons = require("cckit/icons")
local Theme = require("cckit/theme")
local dates = require("cckit/dates")
local gfx = require("cckit/gfx")
local pixels = require("cckit/pixels")
local ui = require("cckit/ui")
local Jump = require("cc/jump")
local Palette = require("cc/palette")
local _ = require("gettext")

local floor, max = math.floor, math.max
local S = Theme.S

local Detail = AppScreen:extend{}

function Detail:setup()
    self.reviewed = 0
    self.finished = false
end

function Detail:item()
    return self.items[self.index]
end

-- Painting -----------------------------------------------------------------

function Detail:renderHighlight(bb, item, y, bottom)
    local m = self.m
    local colour = Palette.colour(item.colour)
    local x = m.pad + S(4)
    local w = m.w - 2 * m.pad - S(8)

    -- Short highlights get larger type, and the whole block sits in the
    -- middle of the page rather than at the top.
    local size = #item.text < 160 and 22 or 18
    local note_h = 0
    if item.note then
        note_h = math.min(S(200), gfx.measureBlock(item.note, w - S(52), 14) + S(40))
    end
    local fixed = S(50) + S(20) + note_h + S(56)
    local text_h = math.min(gfx.measureBlock(item.text, w - S(22), size), bottom - y - fixed)
    local spare = bottom - y - fixed - text_h
    if spare > 0 then
        y = y + floor(spare * 0.4)
    end
    self.text_size = size

    -- Meaning chip.
    local meaning = self.app.store:meaning(item.colour)
    local mw = gfx.measure(meaning, 14, true) + S(36)
    gfx.rrect(bb, x, y, mw, S(32), S(16), colour)
    gfx.rrect(bb, x + S(3), y + S(3), mw - S(6), S(26), S(13), Theme.c.paper)
    gfx.circle(bb, x + S(16), y + S(16), S(6), colour)
    gfx.text(bb, meaning, x + S(28), y + S(5), { size = 14, bold = true })
    y = y + S(50)

    -- The quote, with a colour bar beside it.
    local bar = S(6)
    local meta_h = S(56)
    local text_max = bottom - y - note_h - meta_h
    local th = gfx.textblock(bb, item.text, x + bar + S(16), y, w - bar - S(16), text_max, { size = self.text_size })
    gfx.rrect(bb, x, y, bar, max(th, S(30)), S(3), colour)
    y = y + max(th, S(30)) + S(20)

    if item.note then
        gfx.rrect(bb, x, y, w, note_h - S(16), m.radius, Theme.c.surface)
        Icons.draw(bb, "edit", x + S(20), y + S(22), S(16), Theme.c.text2, Theme.c.surface)
        gfx.textbox(bb, item.note, x + S(40), y + S(10), w - S(52), note_h - S(32),
            { size = 14, bg = Theme.c.surface })
        y = y + note_h
    end

    Icons.draw(bb, "book", x + S(10), y + S(12), S(18), Theme.c.text2, Theme.c.paper)
    gfx.text(bb, item.book, x + S(28), y + S(1), { size = 14, bold = true, max_width = w - S(28) })
    local where = {}
    if item.chapter then
        where[#where + 1] = item.chapter
    end
    if item.pageno then
        where[#where + 1] = string.format(_("page %d"), item.pageno)
    end
    if item.datetime ~= "" then
        where[#where + 1] = dates.friendly(item.datetime)
    end
    gfx.text(bb, table.concat(where, "  \194\183  "), x + S(28), y + S(28),
        { size = 12, color = Theme.grey.text2, max_width = w - S(28) })
end

function Detail:renderFinished(bb, y)
    local m = self.m
    ui.empty(bb, 0, y, m.w, m.h - y - S(120), "check", _("Review done for today"),
        string.format(_("You reviewed %d. Highlights you keep come back after longer and longer gaps."), self.reviewed))
    ui.button(self, bb, m.pad, m.h - m.pad - S(50), m.w - 2 * m.pad, S(50), _("Close"),
        { fill = Theme.c.ink }, function() self:close() end)
end

function Detail:render(bb)
    local m = self.m
    gfx.fill(bb, 0, 0, m.w, m.h, Theme.c.paper)
    local review = self.mode == "review"
    local item = self:item()

    local title, subtitle
    if review then
        title = _("Today's review")
        subtitle = self.finished and "" or string.format(_("%d of %d"), self.index, #self.items)
    else
        title = item and item.book or ""
        subtitle = string.format("%d / %d", self.index, #self.items)
    end
    local actions = {}
    if item and not self.finished then
        actions[1] = { icon = "book", fn = function() self:openInBook() end }
    end
    local y = ui.appBar(self, bb, {
        title = title, subtitle = subtitle, back = function() self:close() end, actions = actions,
    })
    if review and #self.items > 0 then
        -- Progress through today's queue as a coloured bar.
        local done = floor(m.w * (self.index - (self.finished and 0 or 1)) / #self.items)
        gfx.fill(bb, done, y - m.stripe, m.w - done, m.stripe, Theme.c.surface)
    end
    y = y + S(20)

    if self.finished or not item then
        self:renderFinished(bb, y)
        return
    end

    local buttons_h = S(54)
    local bottom = m.h - m.pad - buttons_h - S(16)
    self:renderHighlight(bb, item, y, bottom)

    local by = m.h - m.pad - buttons_h
    if review then
        local gap = m.gap
        local bw = floor((m.w - 2 * m.pad - 2 * gap) / 3)
        local colour = Palette.colour(item.colour)
        local light_text = not pixels.isLight(colour.r, colour.g, colour.b)
        ui.button(self, bb, m.pad, by, bw, buttons_h, _("Again"), { icon = "undo" }, function()
            self:grade("again")
        end)
        ui.button(self, bb, m.pad + bw + gap, by, bw, buttons_h, _("Keep"), { icon = "check", fill = colour, light = light_text }, function()
            self:grade("keep")
        end)
        ui.button(self, bb, m.pad + 2 * (bw + gap), by, bw, buttons_h, _("Retire"), { icon = "close" }, function()
            self:grade("retire")
        end)
    else
        ui.button(self, bb, m.pad, by, m.w - 2 * m.pad, buttons_h, _("Open in book"), { icon = "book" }, function()
            self:openInBook()
        end)
    end
end

-- Actions ------------------------------------------------------------------

function Detail:grade(grade)
    local item = self:item()
    if not item then
        return
    end
    self.app.store:grade(item, grade)
    self.reviewed = self.reviewed + 1
    if self.index >= #self.items then
        self.finished = true
    else
        self.index = self.index + 1
    end
    self:redraw()
end

function Detail:swiped(direction)
    if self.mode == "review" then
        if direction == "south" then
            self:close()
        end
        return
    end
    if direction == "west" and self.index < #self.items then
        self.index = self.index + 1
        self:redraw()
    elseif direction == "east" and self.index > 1 then
        self.index = self.index - 1
        self:redraw()
    elseif direction == "south" then
        self:close()
    end
end

-- Closes every Colour Codes screen, then opens the book at the highlight.
function Detail:openInBook()
    local item = self:item()
    if not item then
        return
    end
    self.app.store:save()
    local screen = self
    while screen do
        local parent = screen.parent
        screen.parent = nil
        screen:close()
        screen = parent
    end
    Jump.open(self.app.plugin_ui, item)
end


return Detail
