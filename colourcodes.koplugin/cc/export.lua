-- Writes highlights to one Markdown file, grouped by meaning, then book.

local Palette = require("cc/palette")
local fs = require("cckit/fs")

local Export = {}

local function quote(text)
    return "> " .. text:gsub("\r?\n", "\n> ")
end

-- Returns the Markdown text.
function Export.markdown(items, store, title)
    local out = { "# " .. (title or "Colour Codes"), "", "Exported " .. os.date("%Y-%m-%d %H:%M") .. ".", "" }
    local by_colour = {}
    for _, item in ipairs(items) do
        by_colour[item.colour] = by_colour[item.colour] or {}
        table.insert(by_colour[item.colour], item)
    end
    for _, colour in ipairs(Palette.names) do
        local list = by_colour[colour]
        if list then
            out[#out + 1] = string.format("## %s (%s)", store:meaning(colour), Palette.labels[colour])
            out[#out + 1] = ""
            table.sort(list, function(a, b)
                if a.book ~= b.book then
                    return a.book < b.book
                end
                return (a.pageno or 0) < (b.pageno or 0)
            end)
            local book
            for _, item in ipairs(list) do
                if item.book ~= book then
                    book = item.book
                    out[#out + 1] = "### " .. book
                    out[#out + 1] = ""
                end
                out[#out + 1] = quote(item.text)
                out[#out + 1] = ""
                local where = {}
                if item.chapter then
                    where[#where + 1] = item.chapter
                end
                if item.pageno then
                    where[#where + 1] = "page " .. item.pageno
                end
                if #where > 0 then
                    out[#out + 1] = table.concat(where, ", ")
                    out[#out + 1] = ""
                end
                if item.note then
                    out[#out + 1] = "Note: " .. item.note
                    out[#out + 1] = ""
                end
            end
        end
    end
    return table.concat(out, "\n")
end

-- Writes the file and returns its path, or nil on failure.
function Export.write(items, store, title)
    if not fs.mkdirs(store.export_dir) then
        return nil
    end
    local path = fs.join(store.export_dir, "colour-codes-" .. os.date("%Y-%m-%d-%H%M") .. ".md")
    if fs.write(path, Export.markdown(items, store, title)) then
        return path
    end
    return nil
end

return Export
