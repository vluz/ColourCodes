-- Spaced review: each highlight moves through boxes. "Keep" moves it to
-- the next box and a longer wait, "Again" sends it back to tomorrow,
-- "Retire" takes it out of review permanently. Pure Lua.
--
-- A state is { box = n, due = "YYYY-MM-DD" }, or { box = -1 } when retired.
-- A highlight with no state has never been reviewed.

local Review = {}

Review.INTERVALS = { 1, 3, 7, 16, 35, 90 }

function Review.today(now)
    return os.date("%Y-%m-%d", now or os.time())
end

function Review.addDays(date, days)
    local y, m, d = date:match("^(%d+)%-(%d+)%-(%d+)")
    local t = os.time{ year = tonumber(y), month = tonumber(m), day = tonumber(d) + days, hour = 12 }
    return os.date("%Y-%m-%d", t)
end

function Review.isRetired(state)
    return state ~= nil and state.box == -1
end

function Review.isDue(state, today)
    if state == nil then
        return true
    end
    return state.box ~= -1 and state.due ~= nil and state.due <= today
end

-- Returns the new state for a grade: "again", "keep" or "retire".
function Review.grade(state, grade, today)
    if grade == "retire" then
        return { box = -1 }
    elseif grade == "again" then
        return { box = 1, due = Review.addDays(today, Review.INTERVALS[1]) }
    end
    local box = math.min(#Review.INTERVALS, ((state and state.box and state.box > 0) and state.box or 0) + 1)
    return { box = box, due = Review.addDays(today, Review.INTERVALS[box]) }
end

-- Highlights to review today, at most `limit`. Highlights already seen
-- and now due come first, oldest due date first. Then new highlights,
-- oldest first, so the review works back through what was read.
function Review.queue(items, states, today, limit)
    local again, fresh = {}, {}
    for _, item in ipairs(items) do
        local state = states[item.key]
        if state == nil then
            fresh[#fresh + 1] = item
        elseif Review.isDue(state, today) then
            again[#again + 1] = item
        end
    end
    table.sort(again, function(a, b)
        local da, db = states[a.key].due, states[b.key].due
        if da ~= db then
            return da < db
        end
        return a.key < b.key
    end)
    table.sort(fresh, function(a, b)
        if a.datetime ~= b.datetime then
            return a.datetime < b.datetime
        end
        return a.key < b.key
    end)
    local queue = {}
    for _, list in ipairs{ again, fresh } do
        for _, item in ipairs(list) do
            if #queue >= limit then
                return queue
            end
            queue[#queue + 1] = item
        end
    end
    return queue
end

return Review
