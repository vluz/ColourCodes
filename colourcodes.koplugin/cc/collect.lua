-- Gathers highlights from every book in KOReader's reading history.
--
-- Each book keeps its highlights in its own settings file under the key
-- "annotations" (frontend/apps/reader/modules/readerannotation.lua).
-- Bookmarks share that list but have no "drawer", so they are skipped.
-- For the book that is open right now, the live list is used, because
-- its settings file may not have been saved yet.

local Palette = require("cc/palette")

local Collect = {}

local function fileName(path)
    return path:match("([^/]+)%.[^./]+$") or path:match("([^/]+)$") or path
end

-- Turns one book's annotation list into highlight items.
function Collect.fromAnnotations(annotations, book, default_colour)
    local items = {}
    for _, a in ipairs(annotations or {}) do
        if type(a) == "table" and a.drawer and type(a.text) == "string" and a.text:match("%S") then
            local text = a.text:gsub("^%s+", ""):gsub("%s+$", "")
            items[#items + 1] = {
                key = table.concat({ book.file, a.datetime or "", tostring(a.page or ""), text:sub(1, 40) }, "#"),
                file = book.file,
                book = book.title,
                text = text,
                note = type(a.note) == "string" and a.note:match("%S") and a.note or nil,
                colour = Palette.normalise(a.color, default_colour),
                chapter = type(a.chapter) == "string" and a.chapter or nil,
                pageno = tonumber(a.pageno),
                page = a.page,
                datetime = a.datetime or "",
            }
        end
    end
    return items
end

-- Reads every book in the history. current_ui is KOReader's reader when
-- the plugin is opened from a book, or nil.
-- Returns items (newest first) and books ({ file, title, count }).
function Collect.all(current_ui, default_colour)
    local files, seen = {}, {}
    local current_file = current_ui and current_ui.document and current_ui.document.file
    if current_file then
        files[1] = current_file
        seen[current_file] = true
    end
    local ok, ReadHistory = pcall(require, "readhistory")
    if ok and ReadHistory and ReadHistory.hist then
        for _, entry in ipairs(ReadHistory.hist) do
            if entry.file and not seen[entry.file] then
                seen[entry.file] = true
                files[#files + 1] = entry.file
            end
        end
    end

    local DocSettings = require("docsettings")
    local items, books = {}, {}
    for _, file in ipairs(files) do
        local annotations, title
        if file == current_file then
            annotations = current_ui.annotation and current_ui.annotation.annotations
            local props = current_ui.doc_props
            title = props and props.display_title
        else
            local read_ok, settings = pcall(function()
                if not DocSettings:hasSidecarFile(file) then
                    return nil
                end
                return DocSettings:open(file)
            end)
            if read_ok and settings then
                annotations = settings:readSetting("annotations")
                local props = settings:readSetting("doc_props")
                title = props and (props.display_title or props.title)
            end
        end
        if annotations and #annotations > 0 then
            local book = { file = file, title = (title and title ~= "") and title or fileName(file) }
            local found = Collect.fromAnnotations(annotations, book, default_colour)
            if #found > 0 then
                book.count = #found
                books[#books + 1] = book
                for _, item in ipairs(found) do
                    items[#items + 1] = item
                end
            end
        end
    end
    table.sort(items, function(a, b)
        if a.datetime ~= b.datetime then
            return a.datetime > b.datetime
        end
        return a.key < b.key
    end)
    table.sort(books, function(a, b)
        return a.title:lower() < b.title:lower()
    end)
    return items, books
end

return Collect
