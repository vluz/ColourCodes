-- Home screen: highlights from every book, filtered by colour meaning
-- and by book, with today's review at the top.

local AppScreen = require("cckit/screen")
local Icons = require("cckit/icons")
local Theme = require("cckit/theme")
local gfx = require("cckit/gfx")
local ui = require("cckit/ui")
local Detail = require("cc/detail")
local Export = require("cc/export")
local Meanings = require("cc/meanings")
local Palette = require("cc/palette")


local _ = require("gettext")

local floor, ceil = math.floor, math.ceil
local S = Theme.S

local PER_PAGE = 4

local Board = AppScreen:extend{}

function Board:setup()
    self.page = 1
    self.colour = "all"
    -- Opened from a book: start with that book's highlights.
    local app = self.app
    self.book = nil
    if app.current_file then
        for _, b in ipairs(app.books) do
            if b.file == app.current_file then
                self.book = b
            end
        end
    end
    self:applyFilter()
end

function Board:applyFilter()
    local items = {}
    for _, item in ipairs(self.app.items) do
        if (self.colour == "all" or item.colour == self.colour)
            and (not self.book or item.file == self.book.file) then
            items[#items + 1] = item
        end
    end
    self.items = items
    if self.page > self:pages() then
        self.page = self:pages()
    end
end

function Board:pages()
    return math.max(1, ceil(#self.items / PER_PAGE))
end

-- Colours that are used at least once, in palette order.
function Board:usedColours()
    local used = {}
    for _, item in ipairs(self.app.items) do
        used[item.colour] = (used[item.colour] or 0) + 1
    end
    local list = {}
    for _, name in ipairs(Palette.names) do
        if used[name] then
            list[#list + 1] = name
        end
    end
    return list, used
end

-- Painting -----------------------------------------------------------------

function Board:card(bb, item, x, y, w, h)
    local m = self.m
    local bar = S(8)
    local pad = S(14)
    local colour = Palette.colour(item.colour)
    gfx.card(bb, x, y, w, h, m.radius, Theme.c.paper, S(3))
    gfx.rrectStroke(bb, x, y, w, h, m.radius, S(1), Theme.c.line, Theme.c.paper)
    gfx.rrect(bb, x, y, bar + m.radius, h, m.radius, colour)
    gfx.fill(bb, x + bar, y, m.radius, h, Theme.c.paper)
    gfx.fill(bb, x + bar + m.radius - S(1), y, S(1), h, Theme.c.paper)

    local tx = x + bar + pad
    local tw = w - bar - 2 * pad
    local foot_h = S(30)
    local note_h = item.note and S(24) or 0
    local text_h = h - S(14) - foot_h - note_h - S(6)
    gfx.textbox(bb, "\226\128\156" .. item.text .. "\226\128\157", tx, y + S(12), tw, text_h, { size = 14 })
    if item.note then
        gfx.text(bb, _("Note: ") .. item.note:gsub("%s+", " "), tx, y + S(12) + text_h,
            { size = 12, color = Theme.grey.text2, max_width = tw })
    end

    local fy = y + h - foot_h
    local meaning = self.app.store:meaning(item.colour)
    local mw = gfx.measure(meaning, 12, true) + S(26)
    gfx.rrect(bb, tx, fy, mw, S(22), S(11), Theme.c.surface)
    gfx.circle(bb, tx + S(11), fy + S(11), S(5), colour)
    gfx.text(bb, meaning, tx + S(21), fy + S(1), { size = 12, bold = true })
    local where = item.book
    if item.pageno then
        where = where .. "  \194\183  p. " .. item.pageno
    end
    gfx.text(bb, where, tx + mw + S(10), fy + S(1), { size = 12, color = Theme.grey.text2, max_width = tw - mw - S(10) })
end

function Board:reviewBanner(bb, y)
    local m = self.m
    local queue = self.app.store:queue(self.items)
    local h = S(56)
    local x, w = m.pad, m.w - 2 * m.pad
    gfx.rrect(bb, x, y, w, h, floor(h / 2), Theme.c.ink)
    gfx.spectrum(bb, x + S(24), y + floor(h / 2) - S(4), S(36), S(8))
    local title, sub
    if #queue > 0 then
        title = string.format(#queue == 1 and _("Review 1 highlight") or _("Review %d highlights"), #queue)
        sub = _("Today's review")
    else
        title = _("Review done for today")
        sub = string.format(_("%d reviewed. See you tomorrow."), self.app.store:doneToday())
    end
    gfx.text(bb, title, x + S(76), y + S(7), { size = 15, bold = true, color = Theme.grey.on_ink })
    gfx.text(bb, sub, x + S(76), y + S(30), { size = 11, color = Theme.grey.on_ink })
    if #queue > 0 then
        Icons.draw(bb, "play", x + w - S(30), y + floor(h / 2), S(20), Theme.c.on_ink, Theme.c.ink)
        self:hit(x, y, w, h, function()
            self:push(Detail:new{ app = self.app, items = queue, index = 1, mode = "review" })
        end)
    end
    return h
end

function Board:banner(bb, y, label, on_tap, on_clear, dot)
    local m = self.m
    local h = S(40)
    gfx.rrect(bb, m.pad, y, m.w - 2 * m.pad, h, floor(h / 2), Theme.c.surface)
    local lx = m.pad + S(16)
    if dot then
        gfx.circle(bb, lx + S(8), y + floor(h / 2), S(8), dot)
        lx = lx + S(26)
    end
    gfx.textIn(bb, label, lx, y, m.w - 2 * m.pad - (lx - m.pad) - S(56), h, { size = 14, bold = true, align = "left" })
    if on_clear then
        Icons.draw(bb, "close", m.w - m.pad - S(22), y + floor(h / 2), S(14), Theme.c.ink, Theme.c.surface)
        self:hit(m.w - m.pad - S(50), y - S(6), S(50) + m.pad, h + S(12), on_clear)
    elseif on_tap then
        Icons.draw(bb, "edit", m.w - m.pad - S(24), y + floor(h / 2), S(18), Theme.c.ink, Theme.c.surface)
    end
    if on_tap then
        self:hit(m.pad, y, m.w - 2 * m.pad - (on_clear and S(50) or 0), h, on_tap)
    end
    return h
end

function Board:render(bb)
    local m = self.m
    local app = self.app
    gfx.fill(bb, 0, 0, m.w, m.h, Theme.c.paper)

    local n = #app.items
    local y = ui.appBar(self, bb, {
        title = _("Colour Codes"),
        subtitle = n > 0 and string.format(_("%d highlights in %d books"), n, #app.books) or nil,
        back = function() self:close() end,
        actions = {
            { icon = "palette", fn = function() self:push(Meanings:new{ app = app }) end },
            { icon = "more", fn = function() self:menu() end },
        },
    })

    if n == 0 then
        ui.empty(bb, 0, y, m.w, m.h - y, "palette", _("No highlights yet"),
            _("Highlight text in a book and pick a colour. Each colour can mean something: give the colours names with the palette button."))
        return
    end

    local colours, counts = self:usedColours()
    local chips = { { id = "all", label = _("All") } }
    for _i, name in ipairs(colours) do
        chips[#chips + 1] = { id = name, dot = Palette.colour(name) }
    end
    y = y + m.gap + S(4)
    ui.chips(self, bb, m.pad, y, m.w - 2 * m.pad, chips, self.colour, function(id)
        self.colour = id
        self.page = 1
        self:applyFilter()
        self:redraw()
    end)
    y = y + m.chip_h + m.gap + S(4)

    if self.colour ~= "all" then
        local label = string.format(_("%s means: %s  (%d)"), _(Palette.labels[self.colour]),
            app.store:meaning(self.colour), counts[self.colour] or 0)
        local colour = self.colour
        y = y + self:banner(bb, y, label, function()
            Meanings.rename(self, app, colour)
        end, nil, Palette.colour(self.colour)) + m.gap
    end
    if self.book then
        y = y + self:banner(bb, y, string.format(_("Book: %s"), self.book.title), function()
            self:bookSheet()
        end, function()
            self.book = nil
            self.page = 1
            self:applyFilter()
            self:redraw()
        end) + m.gap
    end

    y = y + self:reviewBanner(bb, y) + m.gap + S(4)

    if #self.items == 0 then
        ui.empty(bb, 0, y, m.w, m.h - y, "palette", _("No highlights here"), nil)
        return
    end

    local pager_h = S(40)
    local area_h = m.h - y - pager_h - S(10)
    local card_h = floor((area_h - (PER_PAGE - 1) * m.gap) / PER_PAGE)
    local first = (self.page - 1) * PER_PAGE
    for i = 1, PER_PAGE do
        local index = first + i
        local item = self.items[index]
        if not item then
            break
        end
        local cy = y + (i - 1) * (card_h + m.gap)
        self:card(bb, item, m.pad, cy, m.w - 2 * m.pad, card_h)
        self:hit(m.pad, cy, m.w - 2 * m.pad, card_h, function()
            self:push(Detail:new{ app = app, items = self.items, index = index, mode = "browse" })
        end)
    end
    ui.pager(self, bb, m.h - pager_h - S(8), self.page, self:pages(),
        function() self:turn(-1) end, function() self:turn(1) end)
end

-- Actions ------------------------------------------------------------------

function Board:turn(delta)
    local page = self.page + delta
    if page < 1 or page > self:pages() then
        return
    end
    self.page = page
    self:redraw()
end

function Board:swiped(direction)
    if direction == "west" then
        self:turn(1)
    elseif direction == "east" then
        self:turn(-1)
    end
end

function Board:bookSheet()
    local rows = {
        { icon = "book", text = _("All books"), checked = self.book == nil, fn = function()
            self.book = nil
            self.page = 1
            self:applyFilter()
        end },
    }
    for _i, b in ipairs(self.app.books) do
        rows[#rows + 1] = {
            icon = "book",
            text = b.title,
            sub = string.format(b.count == 1 and _("%d highlight") or _("%d highlights"), b.count),
            checked = self.book and self.book.file == b.file,
            fn = function()
                self.book = b
                self.page = 1
                self:applyFilter()
            end,
        }
        if #rows >= 12 then
            break
        end
    end
    self:showOverlay(ui.sheet{ title = _("Show highlights from"), rows = rows })
end

function Board:export()
    local store = self.app.store
    local title = "Colour Codes"
    if self.book then
        title = title .. ": " .. self.book.title
    end
    if self.colour ~= "all" then
        title = title .. " (" .. store:meaning(self.colour) .. ")"
    end
    local path = Export.write(self.items, store, title)
    if path then
        self:showToast(string.format(_("Saved %d highlights to %s"), #self.items, path:match("[^/]+$")), 4)
    else
        self:showToast(_("Could not save the file"))
    end
end

function Board:goalSheet()
    local store = self.app.store
    local rows = {}
    for _i, n in ipairs{ 3, 5, 10, 20 } do
        rows[#rows + 1] = {
            icon = "check",
            text = string.format(_("%d a day"), n),
            checked = store.goal == n,
            fn = function()
                store.goal = n
                store:save()
            end,
        }
    end
    self:showOverlay(ui.sheet{ title = _("Daily review"), rows = rows })
end

function Board:menu()
    local store = self.app.store
    self:showOverlay(ui.sheet{
        title = _("Colour Codes"),
        rows = {
            { icon = "book", text = _("Books"), sub = self.book and self.book.title or _("All books"),
              fn = function() self:bookSheet() end },
            { icon = "check", text = _("Daily review"), sub = string.format(_("%d a day"), store.goal),
              fn = function() self:goalSheet() end },
            { icon = "text", text = _("Export as Markdown"),
              sub = string.format(_("The %d highlights shown, to %s"), #self.items, store.export_dir),
              fn = function() self:export() end },
        },
    })
end

function Board:onChildClosed()
    self:applyFilter()
    self:redraw("full")
end

function Board:onClosing()
    self.app.store:save()
end

return Board
