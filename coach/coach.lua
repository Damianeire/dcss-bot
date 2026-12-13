------------------------------------------------------------------------------
-- DCSS coach: watches your game and flags risky moments.
--
-- Load it at the END of your init.txt (after any ready() of your own):
--     lua_file = /path/to/coach.lua
-- or include it from a folder passed with -rcdir.
--
-- What it does each turn:
--   * Warns (in colour) when you are in trouble and lists the escape and
--     healing options you actually have.
--   * Writes every warning to the game's Notes, prefixed "COACH", plus a
--     follow-up ten turns later saying what happened and what you used.
--     Notes are saved in your morgue file, so the whole game can be reviewed.
--
-- Settings (put these in init.txt BEFORE the lua_file line, or edit below):
--   : COACH_MODE = "warn"    -- "warn": messages + notes; "notes": notes only;
--                            -- "off": do nothing
--   : COACH_LOW_HP = 50      -- % HP for a danger warning with enemies in view
--   : COACH_CRIT_HP = 33     -- % HP for an "act now" warning
------------------------------------------------------------------------------

coach = coach or {}
local C = coach

C.mode = COACH_MODE or "warn"
C.low_hp = (COACH_LOW_HP or 50) / 100
C.crit_hp = (COACH_CRIT_HP or 33) / 100
C.cooldown = 10           -- turns before the same warning can repeat
C.followup_turns = 10     -- turns after a warning before logging the outcome

-- Consumables worth reaching for in a bad spot, by class and subtype.
C.emergency = {
    potion = {
        ["heal wounds"] = true, ["curing"] = true, ["haste"] = true,
        ["berserk rage"] = true, ["might"] = true, ["invisibility"] = true,
        ["mist"] = true, ["cancellation"] = false,
    },
    scroll = {
        ["teleportation"] = true, ["blinking"] = true, ["fog"] = true,
        ["fear"] = true, ["butterflies"] = true, ["summoning"] = true,
    },
}

-- Invocations and abilities worth mentioning when they are usable.
C.emergency_abilities = {
    ["Berserk"] = true, ["Trog's Hand"] = true, ["Heroism"] = true,
    ["Finesse"] = true, ["Recall Orcish Followers"] = true,
    ["Divine Protection"] = true, ["Purification"] = true,
    ["Heal Other"] = false, ["Minor Healing"] = true, ["Major Healing"] = true,
    ["Lesser Healing"] = true, ["Greater Healing"] = true,
    ["Cleansing Flame"] = true, ["Divine Shield"] = true,
    ["Draconian Breath"] = true, ["Breathe Fire"] = true,
    ["Blink"] = true, ["Evoke Blink"] = true, ["Stomp"] = true,
}

------------------------------------------------------------------------------
-- State
------------------------------------------------------------------------------

C.last_turn = -1
C.last_place = nil
C.last_depth = nil
C.cooldowns = {}
C.seen_threats = {}
C.pending = {}
C.in_fight = false
C.disabled = false

------------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------------

local function hp_frac()
    local hp, mhp = you.hp()
    if not mhp or mhp <= 0 then
        return 1, hp, mhp
    end
    return hp / mhp, hp, mhp
end

local function enemies_str(n)
    return n == 1 and "1 enemy" or (n .. " enemies")
end

local function pct(f)
    return math.floor(f * 100 + 0.5) .. "%"
end

local function say(colour, msg)
    if C.mode == "warn" then
        crawl.mpr("<" .. colour .. ">COACH: " .. msg .. "</" .. colour .. ">")
    end
end

local function note(msg)
    crawl.take_note("COACH " .. msg)
end

-- Ready to fire this warning key again?
local function off_cooldown(key)
    local t = C.cooldowns[key]
    return not t or you.turns() - t >= C.cooldown
end

local function set_cooldown(key)
    C.cooldowns[key] = you.turns()
end

-- Hostile, non-trivial monsters in view.
local function scan_enemies()
    local enemies = {}
    local r = you.los and you.los() or 7
    for x = -r, r do
        for y = -r, r do
            if (x ~= 0 or y ~= 0) and you.see_cell(x, y) then
                local m = monster.get_monster_at(x, y)
                if m and m:attitude() == 0
                        and not m:is_firewood()
                        and not m:is_safe() then
                    local dist = math.max(math.abs(x), math.abs(y))
                    table.insert(enemies, {
                        name = m:name(),
                        threat = m:threat(),
                        unique = m:is_unique(),
                        dist = dist,
                        adjacent = dist == 1,
                    })
                end
            end
        end
    end
    table.sort(enemies, function(a, b)
        if a.threat ~= b.threat then
            return a.threat > b.threat
        end
        return a.dist < b.dist
    end)
    return enemies
end

-- Known emergency consumables: list of names, plus a count map for
-- detecting what got used between a warning and its follow-up.
local function emergency_items()
    local names, counts = {}, {}
    for _, it in ipairs(items.inventory()) do
        local cls = it.class(true)
        local sub = it.subtype()
        local wanted = false
        if sub and C.emergency[cls] and C.emergency[cls][sub] then
            wanted = true
        elseif cls == "wand" and sub then
            wanted = true
        end
        if wanted then
            local label = cls .. " of " .. sub
            table.insert(names, it.quantity > 1
                and (it.quantity .. "x " .. label) or label)
            counts[label] = (counts[label] or 0) + it.quantity
        end
    end
    return names, counts
end

local function usable_abilities()
    local found = {}
    local info = you.ability_info and you.ability_info() or nil
    if not info then
        return found
    end
    for _, a in ipairs(info) do
        if a[2] and C.emergency_abilities[a[1]] then
            table.insert(found, a[1])
        end
    end
    return found
end

local function options_string()
    local names = emergency_items()
    for _, a in ipairs(usable_abilities()) do
        table.insert(names, a)
    end
    if #names == 0 then
        return nil
    end
    return table.concat(names, ", ")
end

local function enemy_summary(enemies, limit)
    local parts = {}
    for i = 1, math.min(#enemies, limit or 4) do
        table.insert(parts, enemies[i].name)
    end
    if #enemies > (limit or 4) then
        table.insert(parts, "+" .. (#enemies - (limit or 4)) .. " more")
    end
    return table.concat(parts, ", ")
end

local function count_adjacent(enemies)
    local n = 0
    for _, e in ipairs(enemies) do
        if e.adjacent then
            n = n + 1
        end
    end
    return n
end

-- Remember a warning so we can log what happened ten turns later.
local function schedule_followup(kind, hp)
    local _, counts = emergency_items()
    table.insert(C.pending, {
        kind = kind,
        due = you.turns() + C.followup_turns,
        hp = hp,
        counts = counts,
        place = you.where(),
    })
end

local function process_followups(enemies)
    local still = {}
    for _, p in ipairs(C.pending) do
        if you.turns() >= p.due then
            local f = hp_frac()
            local _, counts = emergency_items()
            local used = {}
            for label, n in pairs(p.counts) do
                local now = counts[label] or 0
                if now < n then
                    table.insert(used, (n - now > 1 and (n - now) .. "x " or "")
                        .. label)
                end
            end
            local where = you.where() ~= p.place
                and (" Now on " .. you.where() .. ".") or ""
            note("follow-up (" .. p.kind .. "): HP " .. pct(p.hp) .. " -> "
                .. pct(f) .. ", " .. enemies_str(#enemies) .. " in view. Used: "
                .. (#used > 0 and table.concat(used, ", ") or "nothing")
                .. "." .. where)
        else
            table.insert(still, p)
        end
    end
    C.pending = still
end

------------------------------------------------------------------------------
-- Checks
------------------------------------------------------------------------------

local function check_level_change(f)
    local place = you.where()
    if C.last_place and place ~= C.last_place then
        local depth = you.depth()
        local went_down = C.last_depth and depth and depth > C.last_depth
            and you.branch() == C.last_branch
        if went_down and f < 0.7 then
            note("descended to " .. place .. " at " .. pct(f) .. " HP.")
            say("yellow", "Arrived on " .. place .. " at " .. pct(f)
                .. " HP. New levels are safer explored at full health.")
        end
    end
    C.last_place = place
    C.last_depth = you.depth()
    C.last_branch = you.branch()
end

local function check_new_threats(enemies)
    for _, e in ipairs(enemies) do
        if e.threat >= 3 or e.unique then
            -- Once per monster per game: returning to its level is no news.
            local key = e.name
            if not C.seen_threats[key] then
                C.seen_threats[key] = true
                local why = e.threat >= 3 and "extremely dangerous" or "a unique"
                note(e.name .. " (" .. why .. ") in view at " .. you.where()
                    .. ", HP " .. pct(hp_frac()) .. ".")
                say("lightred", e.name .. " is " .. why
                    .. ". Check it with x then v before engaging; retreating"
                    .. " upstairs is often right.")
            end
        end
    end
end

local function check_fight_start(enemies, f)
    local fighting = false
    for _, e in ipairs(enemies) do
        if e.threat >= 1 and e.dist <= 2 then
            fighting = true
        end
    end
    if fighting and not C.in_fight and f < 0.7 then
        note("started a fight at " .. pct(f) .. " HP vs "
            .. enemy_summary(enemies) .. ".")
    end
    C.in_fight = fighting
end

local function check_danger(enemies, f)
    if #enemies == 0 then
        return
    end

    local adjacent = count_adjacent(enemies)
    local opts = options_string()

    if f <= C.crit_hp and adjacent > 0 and off_cooldown("critical") then
        set_cooldown("critical")
        set_cooldown("danger")
        local msg = pct(f) .. " HP with " .. enemy_summary(enemies)
            .. ". Act now."
            .. (opts and (" Options: " .. opts .. ".")
                or " No known escape items: retreat if you can.")
        say("lightred", msg)
        note("CRITICAL " .. msg)
        schedule_followup("critical", f)
        return
    end

    if f <= C.low_hp and off_cooldown("danger") then
        set_cooldown("danger")
        local msg = pct(f) .. " HP, " .. enemies_str(#enemies) .. " in view ("
            .. enemy_summary(enemies) .. ")."
            .. (opts and (" Options: " .. opts .. ".") or "")
        say("yellow", msg)
        note("danger " .. msg)
        schedule_followup("danger", f)
        return
    end

    if adjacent >= 3 and off_cooldown("surrounded") then
        set_cooldown("surrounded")
        local msg = adjacent .. " enemies adjacent. Back into a corridor or"
            .. " doorway so only one can reach you."
        say("yellow", msg)
        note("surrounded at " .. pct(f) .. " HP: " .. enemy_summary(enemies)
            .. ".")
        schedule_followup("surrounded", f)
    end
end

------------------------------------------------------------------------------
-- Main hook
------------------------------------------------------------------------------

function C.tick()
    if C.mode == "off" or C.disabled then
        return
    end
    local turn = you.turns()
    if turn == C.last_turn then
        return
    end
    C.last_turn = turn

    local f = hp_frac()
    local enemies = scan_enemies()

    check_level_change(f)
    process_followups(enemies)
    check_new_threats(enemies)
    check_fight_start(enemies, f)
    check_danger(enemies, f)
end

-- Never let a coach bug break the game: report once and switch off.
function C.safe_tick()
    -- Say once per session that the coach is running, so a working install
    -- is visible even before anything goes wrong.
    if not C.announced and C.mode ~= "off" then
        C.announced = true
        crawl.mpr("<lightgreen>COACH: watching ("
            .. (C.mode == "notes" and "notes only" or "warnings + notes")
            .. ", danger below " .. math.floor(C.low_hp * 100)
            .. "% HP).</lightgreen>")
    end
    local ok, err = pcall(C.tick)
    if not ok then
        C.disabled = true
        crawl.mpr("<lightred>COACH disabled after an error: "
            .. tostring(err) .. "</lightred>")
        crawl.take_note("COACH error: " .. tostring(err))
    end
end

-- Chain onto any ready() defined before this file was loaded.
if not C.installed then
    C.installed = true
    local previous_ready = ready
    function ready()
        if previous_ready then
            previous_ready()
        end
        C.safe_tick()
    end
end
