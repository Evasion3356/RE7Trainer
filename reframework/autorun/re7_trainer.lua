-- RE7 Trainer for REFramework.
-- Menu: press Insert. Its window opens together with REFramework's.
--
-- Threading: UI and hotkeys run on the render thread, so they only change cfg or
-- queue work. Everything that calls into the game runs from UpdateBehavior.

if reframework:get_game_name() ~= "re7" then return end

local CFG_PATH = "re7_trainer.json"

local cfg = {
    -- Player
    god_mode = false,
    no_hits = false,
    auto_guard = false,
    damage_taken = 1.0,
    move_speed = 1.0,
    game_speed = 1.0,
    fast_accel = false,
    fast_back = false,
    no_forbid = false,
    no_shake = false,
    light = false,         -- change the flashlight
    light_power = 1.0,
    light_r = 1.0,
    light_g = 1.0,
    light_b = 1.0,
    -- Combat
    infinite_clip = false, -- the game's own flag
    no_clip_usage = false, -- shots are given back
    infinite_reserve = false,
    infinite_items = false,
    keep_keys = false,     -- and story keys with it
    no_recoil = false,
    no_spread = false,
    reload_speed = 1.0,
    aim_assist = false,
    crosshair = 1,         -- index into crosshair.labels
    crosshair_look = 1,    -- index into crosshair.looks
    crosshair_fixed = false, -- always crosshair_size wide
    crosshair_size = 0.0,  -- 0: as when aiming, 1: twice that
    crosshair_width = 1.0, -- stretch the game's crosshairs
    crosshair_height = 1.0,
    -- The custom crosshair, in pixels on a screen 1080 high.
    crosshair_length_x = 12.0,
    crosshair_length_y = 12.0,
    crosshair_thickness = 2.0,
    crosshair_gap = 6.0,
    crosshair_dot = 0.0,
    crosshair_circle = 0.0, -- radius
    crosshair_outline = 1.0,
    crosshair_spread = 14.0, -- added to the gap when not aiming
    crosshair_kick = 8.0,    -- and for a moment after a shot
    crosshair_no_top = false,
    crosshair_color = false, -- use the three below, 0 to 1
    crosshair_r = 0.0,
    crosshair_g = 1.0,
    crosshair_b = 1.0,
    crosshair_rave = false, -- a random color each frame
    one_hit_kill = false,
    damage_dealt = 1.0,
    ai_off = false,
    -- World
    item_vision = false,
    highlight = false,
    open_doors = false,
    full_map = false,
    -- ESP and aimbot
    esp = false,
    esp_box = true,
    esp_name = true,
    esp_health = true,
    esp_line = false,
    esp_traps = true,
    esp_distance = 60.0,   -- metres
    aimbot = false,
    aim_always = false,    -- false: only while aiming a gun
    aim_silent = false,    -- turn the shots, not the view
    aim_visible = true,
    aim_circle = true,
    aim_point = 1,         -- index into AIM_POINTS
    aim_fov = 15.0,        -- degrees from the crosshair
    aim_smooth = 2.0,      -- 0 snaps
    triggerbot = false,
    trigger_always = false,
    -- DLC
    card_player = false,
    card_player_sum = 21,
    card_banker = false,
    card_banker_sum = 1053,
    card_reveal = false,
    card_safe = false,
    bedroom_unnoticed = false,
    scrap_free = false,
    scrap_mult = 1.0,
    crusher_speed = 1.0,
    craft_free = false,
    hero_air = false,
    zoe_charge = false,
    zoe_throwables = false,
    hero_grenades = false,
    hero_throw = 1.0,
    jack_finish = false,
    jack_bonus_mult = 1.0,
    jack_bonus_infinite = false,
    jack_blaster = false,
    jack_satiety_mult = 1.0,
    jack_satiety_full = false,
    hotkeys_enabled = true,
    show_window = true,
    language = "auto",     -- or a code in lang.LIST
    keys = {
        god_mode = 0x61,       -- Numpad 1
        infinite_clip = 0x62,  -- Numpad 2
        infinite_items = 0x63, -- Numpad 3
        one_hit_kill = 0x64,   -- Numpad 4
        ai_off = 0x65,         -- Numpad 5
        heal = 0x66,           -- Numpad 6
        save_pos = 0x67,       -- Numpad 7
        load_pos = 0x68,       -- Numpad 8
        esp = 0x69,            -- Numpad 9
        aimbot = 0x60,         -- Numpad 0
        triggerbot = 0x6E,     -- Numpad .
        item_vision = 0x6B,    -- Numpad +
        freeze_enemies = 0x6D, -- Numpad -
        undo_pos = 0x6A,       -- Numpad *
        open_box = 0x6F,       -- Numpad /
    },
}

do
    local ok, loaded = pcall(json.load_file, CFG_PATH)
    if ok and type(loaded) == "table" then
        for k, v in pairs(loaded) do
            if k ~= "keys" and type(v) == type(cfg[k]) then cfg[k] = v end
        end
        if type(loaded.keys) == "table" then
            for k, v in pairs(loaded.keys) do
                if cfg.keys[k] and type(v) == "number" then cfg.keys[k] = math.floor(v) end
            end
        end
    end
end

local function save_cfg() json.dump_file(CFG_PATH, cfg) end
save_cfg() -- create the file on first run, and add any new settings

-- Not persisted: surprising to find on after a restart.
local freeze_enemies = false

-- Places from the Cheat Engine table's teleporter: { area, name, x, y, z }.
local PLACES = {
    { "Boat House", "1F - Entrance", 104.543, -3.498, 77.890 },
    { "Boat House", "1F - Safe Room", 111.062, -3.502, 79.470 },
    { "Boat House", "2F - Storage", 111.647, 0.496, 77.827 },
    { "Main House", "1F - Dining Area", 20.422, 0.000, 0.788 },
    { "Main House", "1F - Drawing Room", -21.873, -0.000, -6.532 },
    { "Main House", "1F - Drawing Room - Supplies - Grenade Launcher", -22.184, 0.000, 2.270 },
    { "Main House", "1F - Garage", 32.105, -1.850, -3.502 },
    { "Main House", "1F - Kitchen", 20.846, -0.000, 7.874 },
    { "Main House", "1F - Laundry Room", 31.157, -0.000, 12.055 },
    { "Main House", "1F - Living Room", 13.037, 0.000, 3.429 },
    { "Main House", "1F - Main Hall", -0.341, -0.000, 7.840 },
    { "Main House", "1F - Main Hall - Clock Pendulum", -4.145, -0.000, 8.925 },
    { "Main House", "1F - Main Hall - Shotgun", -0.318, 0.161, -5.248 },
    { "Main House", "1F - Monitoring Room", -10.247, 0.000, 7.383 },
    { "Main House", "1F - Pantry", 13.178, 0.000, 8.715 },
    { "Main House", "1F - Safe Room - Pre-Processing Area", -18.712, -0.000, 25.281 },
    { "Main House", "2F - Bathroom", 27.619, 4.000, 1.271 },
    { "Main House", "2F - Grandmas Room", 11.201, 4.000, 7.330 },
    { "Main House", "2F - Grandmas Room - Broken Shotgun", 11.519, 4.000, 10.695 },
    { "Main House", "2F - Kids Room", 10.860, 4.000, -0.734 },
    { "Main House", "2F - Kids Room - Main House Attic", 11.653, 7.978, 1.885 },
    { "Main House", "2F - Master Bedroom", -8.749, 4.000, 5.134 },
    { "Main House", "2F - Master Bedroom - Below Bed", -13.834, 1.900, 5.385 },
    { "Main House", "2F - Master Bedroom - Storage", -10.458, 4.000, 0.309 },
    { "Main House", "2F - Recreation Room", 19.204, 4.000, 7.278 },
    { "Main House", "2F - Recreation Room - Blue Dogs Head", 21.881, 4.000, 3.444 },
    { "Old House", "1F - Cellar - Stone Statuette", -52.479, -4.970, 75.406 },
    { "Old House", "1F - Dining Room", -38.057, -2.950, 82.528 },
    { "Old House", "1F - Entrance", -21.952, -2.950, 76.493 },
    { "Old House", "1F - Gallery", -20.899, -2.950, 93.810 },
    { "Old House", "1F - Gallery - Outside - Burner Grip", -17.538, -2.950, 96.268 },
    { "Old House", "1F - Gallery - Outside - Safe Room", -2.271, -2.884, 97.223 },
    { "Old House", "1F - Greenhouse", 41.956, -2.907, 77.705 },
    { "Old House", "1F - Guest Room", -29.690, -2.950, 82.270 },
    { "Old House", "1F - Living Room", -28.930, -2.950, 77.714 },
    { "Old House", "1F - Outside - Crow Key", -41.934, -2.982, 106.810 },
    { "Old House", "1F - Pre-Gallery - Old House Map", -23.489, -2.950, 89.092 },
    { "Old House", "1F - Tunnel Entrance - Crank", -3.708, -2.950, 77.568 },
    { "Old House", "1F - Water Station - Burner Nozzle", -60.247, -2.950, 91.144 },
    { "Old House", "2F - Altar", 5.256, -0.950, 81.038 },
    { "Old House", "2F - Contaminated Room", -10.238, 0.850, 78.867 },
    { "Old House", "2F - Detention Room", -31.775, 0.850, 83.030 },
    { "Old House", "2F - Detention Room - D-Series Arm", -41.986, 0.850, 82.999 },
    { "Old House", "2F - Kids Room", -16.042, 0.850, 89.439 },
    { "Processing Area", "Boiler Room", -20.006, -5.251, 6.125 },
    { "Processing Area", "Dissection Room", -10.282, -5.250, 7.796 },
    { "Processing Area", "Incinerator Room", -30.298, -5.250, 17.506 },
    { "Processing Area", "Morgue", -3.200, -7.750, 9.378 },
    { "Processing Area", "Processing Area Map", -21.022, -5.250, 10.226 },
    { "Processing Area", "Red Dogs Head", -2.031, -5.250, 12.908 },
    { "Processing Area", "Scorpion Key", -16.140, -5.250, 17.680 },
    { "Processing Area", "Workshop - Keycard (Red)", -41.813, -5.250, 9.892 },
    { "Salt Mine", "Cultivation Room", -20.724, -41.232, -167.345 },
    { "Salt Mine", "Exit - Safe Room", -67.705, -16.240, -109.054 },
    { "Salt Mine", "Office - Safe Room", -23.310, -41.230, -183.979 },
    { "Salt Mine", "Storage Space - E-Necrotoxin", -26.136, -41.982, -175.961 },
    { "Testing Area", "1F - Monitoring Room - D-Series Head", 35.603, -0.600, 30.632 },
    { "Testing Area", "1F - Pre-Party Room", 57.047, -0.599, 23.184 },
    { "Testing Area", "2F - Entrance", 38.879, 4.002, 16.786 },
    { "Testing Area", "2F - Supply Room", 38.605, 4.013, 36.468 },
    { "Wrecked Ship", "1F - Bunk Room [1]", 58.214, 21.400, 26.485 },
    { "Wrecked Ship", "1F - Bunk Room [2]", 57.736, 21.400, 18.185 },
    { "Wrecked Ship", "1F - Laundry Room - Fuse", 68.770, 21.400, 20.409 },
    { "Wrecked Ship", "1F - Maintenance Room - Safe Room", 88.282, 21.473, 20.119 },
    { "Wrecked Ship", "1F - Recreation Room", 61.430, 21.400, 31.649 },
    { "Wrecked Ship", "1F - Stockroom", 80.491, 21.400, 30.738 },
    { "Wrecked Ship", "2F - Break Room", 78.483, 25.400, 29.934 },
    { "Wrecked Ship", "2F - Bunk Room - Captains Cabin Locker Key", 56.150, 25.400, 19.800 },
    { "Wrecked Ship", "2F - Dining Room", 69.520, 25.400, 29.457 },
    { "Wrecked Ship", "2F - Guest Room - Safe Room", 87.964, 25.400, 20.467 },
    { "Wrecked Ship", "2F - Lounge", 79.816, 25.400, 23.333 },
    { "Wrecked Ship", "3F - Control Room", 59.613, 29.400, 18.876 },
    { "Wrecked Ship", "3F - Security", 85.816, 29.400, 22.102 },
    { "Wrecked Ship", "3F - Shower Room", 78.161, 29.400, 24.745 },
    { "Wrecked Ship", "3F - Sick Bay - Power Cable", 74.926, 29.406, 30.968 },
    { "Wrecked Ship", "4F - Bridge", 67.619, 34.890, 34.240 },
    { "Wrecked Ship", "4F - Captains Cabin - Locker", 61.132, 34.890, 18.783 },
    { "Wrecked Ship", "4F - Captains Cabin - Lug Wrench", 60.933, 34.890, 22.078 },
    { "Wrecked Ship", "S1 - Office", 70.571, 14.396, 32.733 },
    { "Wrecked Ship", "S2 - Cargo Bay", 65.894, 7.890, 10.970 },
    { "Wrecked Ship", "S2 - Locker Room", 68.188, 7.900, 22.601 },
    { "Wrecked Ship", "S2 - No. 1 Engine Room", 95.595, 7.890, -4.706 },
    { "Wrecked Ship", "S2 - No. 2 Engine Room", 71.726, 7.907, -3.202 },
    { "Wrecked Ship", "S2 - Rest Area", 59.963, 7.900, 25.209 },
    { "Yard", "Secret - Repair Kit", 7.373, -1.588, 18.647 },
    { "Yard", "Trailer", 17.836, -1.480, 37.099 },
}

---------------------------------------------------------------- state
local player = nil    -- { go, status, damage, damage_addr, inventory, camera, movement, gun, order, equip }
local view = { items = {}, box = {} } -- snapshot for the UI
local saved_pos, undo_pos = nil, nil
local game_speed_applied = false
local next_slow_tick = 0
local jobs = {}
local hook_status = {}
local last_error, last_message = nil, nil

local function queue(fn) jobs[#jobs + 1] = fn end

local function guarded(what, fn, ...)
    local ok, res = pcall(fn, ...)
    if ok then return res end
    last_error = what .. ": " .. tostring(res)
    log.error("[re7_trainer] " .. last_error)
    return nil
end

local function try_call(obj, name, ...)
    if obj == nil then return nil end
    local ok, res = pcall(obj.call, obj, name, ...)
    if ok then return res end
    return nil
end

local function each(list, fn)
    if not list then return end
    for i = 0, (list:call("get_Count") or 0) - 1 do
        local e = list:call("get_Item", i)
        if e then fn(e, i) end
    end
end

local function is_a(obj, type_name)
    return obj:get_type_definition():is_a(type_name)
end

local function singleton(name) return sdk.get_managed_singleton(name) end

local function static_value(type_name, field)
    return sdk.find_type_definition(type_name):get_field(field):get_data(nil)
end

-- Strings come back from the game as Lua strings or as System.String objects.
local function text_of(s)
    if type(s) == "userdata" or type(s) == "table" then s = try_call(s, "ToString") end
    return type(s) == "string" and s or nil
end

-- Fields the trainer changes and later puts back: id -> { obj, field, original }.
local overrides = {}

local function release(id)
    local o = overrides[id]
    if not o then return end
    overrides[id] = nil
    pcall(o.obj.set_field, o.obj, o.field, o.original)
end

-- While on, keeps obj's field at value. Otherwise puts the original back.
local function keep(id, on, obj, field, value)
    if not on or not obj then release(id) return end
    local o = overrides[id]
    if o and o.obj ~= obj then release(id) o = nil end
    if not o then overrides[id] = { obj = obj, field = field, original = obj:get_field(field) } end
    obj:set_field(field, value)
end

---------------------------------------------------------------- language
-- All texts are written in English here and looked up by it in re7_trainer/lang/<code>.lua. What is
-- missing there stays English.
local lang = {
    texts = {}, active = "en", packs = {}, failed = {},
    -- Code, name, and the English name for the fonts of Arabic and Thai, which have no other scripts. REFramework's has not those two.
    LIST = { { "auto", "Same as the game" }, { "en", "English" }, { "fr", "Français" }, { "it", "Italiano" }, { "de", "Deutsch" },
        { "es", "Español (España)" }, { "es_419", "Español (Latinoamérica)" }, { "pt_br", "Português (Brasil)" }, { "pl", "Polski" },
        { "ru", "Русский", "Russian" }, { "ar", "Arabic" }, { "th", "Thai" }, { "ja", "日本語", "Japanese" }, { "ko", "한국어", "Korean" },
        { "zh_cn", "简体中文", "Simplified Chinese" }, { "zh_tw", "繁體中文", "Traditional Chinese" } },
    OF_GAME = { [0] = "ja", [2] = "fr", [3] = "it", [4] = "de", [5] = "es", [6] = "ru", [7] = "pl", [10] = "pt_br", [11] = "ko",
        [12] = "zh_tw", [13] = "zh_cn", [21] = "ar", [26] = "th", [32] = "es_419" }, -- via.Language
    FONTS = { ar = "re7_trainer_arabic.ttf", th = "re7_trainer_thai.ttf" }, loaded_fonts = {},
}

-- All are loaded now, as REFramework before 2026-10-10 finds files next to a script only while the script starts.
for _, entry in ipairs(lang.LIST) do
    local code = entry[1]
    if code ~= "auto" and code ~= "en" then
        local ok, pack = pcall(require, "re7_trainer.lang." .. code)
        if ok then lang.packs[code] = pack else lang.failed[code] = pack end
    end
end

-- The font of the stable release (1.5.9.1) has only Latin letters. Builds with font sizes have one for all languages here.
function lang.supported() return imgui.push_font_size ~= nil end

-- With more arguments, text is a format.
local function tr(text, ...)
    text = lang.texts[text] or text
    if select("#", ...) > 0 then return string.format(text, ...) end
    return text
end

-- For widgets. The English label stays behind "##", where imgui does not show it but tells widgets apart by it.
function lang.label(label)
    local plain = label:match("^(.-)##") or label
    local text = lang.visual(lang.texts[plain] or plain)
    return text ~= plain and text .. "##" .. label or label
end

-- imgui draws characters one by one from left to right, and Arabic letters change with their neighbors. So turn a
-- line into the characters to draw, just before it is drawn or measured. Everything else works with the plain text.
lang.FORMS, lang.VISUAL = {}, {}
do
    local next_form, letter = 0xFE80, 0x621
    -- How many forms each letter has: alone, at the end, at the start, in the middle. 0 is not a letter.
    for n in ("122224242444442222444444440000004444444224"):gmatch("%d") do
        n = tonumber(n)
        if n > 0 then lang.FORMS[letter] = { first = next_form, count = n } end
        next_form, letter = next_form + n, letter + 1
    end
    lang.FORMS[0x640] = { first = 0x640, count = 4, stretch = true }
end
lang.LAM_ALEF = { [0x622] = 0xFEF5, [0x623] = 0xFEF7, [0x625] = 0xFEF9, [0x627] = 0xFEFB }
lang.MIRROR = { ["("] = ")", [")"] = "(", ["["] = "]", ["]"] = "[", ["«"] = "»", ["»"] = "«" }

-- Thai marks above a letter have no width and stand in one place. The font has copies of them in other places (see
-- tools/make_fonts.py): lower when nothing is below them, and further left next to a tall letter.
-- U+200B in the translations shows where a line may break, as Thai has no spaces between words.
function lang.visual_thai(text)
    local done = lang.VISUAL[text]
    if done then return done end
    if not text:find("\xE0[\xB8\xB9]") or not utf8.len(text) then return text end
    local out, chars = {}, {}
    for _, c in utf8.codes(text) do
        if c == 0xE33 then -- am: a ring above and aa, with a tone mark between them
            local tone = chars[#chars]
            local has_tone = tone and tone >= 0xE48 and tone <= 0xE4B
            if has_tone then chars[#chars] = 0xE4D chars[#chars + 1] = tone else chars[#chars + 1] = 0xE4D end
            chars[#chars + 1] = 0xE32
        elseif c ~= 0x200B then
            chars[#chars + 1] = c
        end
    end
    local tall, above = false, false
    for i, c in ipairs(chars) do
        local upper = c == 0xE31 or c >= 0xE34 and c <= 0xE37 or c == 0xE47 or c == 0xE4D
        if upper then
            out[i] = utf8.char(tall and 0xF700 + (c - 0xE30) or c)
            above = true
        elseif c >= 0xE48 and c <= 0xE4C then
            out[i] = utf8.char((above and (tall and 0xF750 or 0xF740) or tall and 0xF730 or 0xF720) + (c - 0xE48))
        else
            out[i] = utf8.char(c)
            if c < 0xE38 or c > 0xE3A then tall, above = c == 0xE1B or c == 0xE1D or c == 0xE1F or c == 0xE2C, false end
        end
    end
    done = table.concat(out)
    lang.VISUAL[text] = done
    return done
end

function lang.visual(text)
    if lang.active == "th" then return lang.visual_thai(text) end
    if lang.active ~= "ar" then return text end
    local done = lang.VISUAL[text]
    if done then return done end
    if not text:find("[\xD8\xD9]") or not utf8.len(text) then return text end
    local chars = {}
    for _, c in utf8.codes(text) do -- without vowel signs and direction marks
        if not (c >= 0x64B and c <= 0x65F or c == 0x670 or c >= 0x200B and c <= 0x200F or c >= 0x202A and c <= 0x202E) then chars[#chars + 1] = c end
    end
    local out, i, joined = {}, 1, false -- joined: the letter before reaches to this one
    while i <= #chars do
        local c, form = chars[i], lang.FORMS[chars[i]]
        if form then
            local alef = c == 0x644 and lang.LAM_ALEF[chars[i + 1]]
            if alef then
                out[#out + 1] = utf8.char(alef + (joined and 1 or 0))
                i, joined = i + 1, false
            else
                local after = lang.FORMS[chars[i + 1]]
                local reaches = form.count == 4 and after ~= nil and after.count > 1
                local n = (joined and form.count > 1 and 1 or 0) + (reaches and 2 or 0)
                out[#out + 1] = utf8.char(form.stretch and c or form.first + n)
                joined = reaches
            end
        else
            -- Numbers, formats and Latin words keep their order, with what stands between them.
            local last = nil
            if c < 0x80 and utf8.char(c):find("[%w%%+]") then
                for k = i, #chars do
                    if lang.FORMS[chars[k]] then break end
                    if chars[k] < 0x80 and utf8.char(chars[k]):find("[%w%%+]") then last = k end
                end
            end
            out[#out + 1] = last and utf8.char(table.unpack(chars, i, last)) or lang.MIRROR[utf8.char(c)] or utf8.char(c)
            i, joined = last or i, false
        end
        i = i + 1
    end
    for a = 1, #out // 2 do out[a], out[#out + 1 - a] = out[#out + 1 - a], out[a] end
    done = table.concat(out)
    lang.VISUAL[text] = done
    return done
end

-- Runs fn with the font of the language: REFramework's has no Arabic or Thai.
function lang.with_font(fn)
    local file = lang.FONTS[lang.active]
    if not file then fn() return end
    local size = imgui.get_default_font_size()
    lang.loaded_fonts[file] = lang.loaded_fonts[file] or imgui.load_font(file, size)
    imgui.push_font(lang.loaded_fonts[file], size)
    local ok, err = pcall(fn)
    imgui.pop_font()
    if not ok then error(err, 0) end
end

-- Called regularly, as the language can be changed in the game's options at any time.
function lang.update()
    local game = sdk.find_type_definition("via.gui.GUISystem"):get_method("get_MessageLanguage"):call(nil)
    if game ~= lang.game then
        lang.game = game
        lang.forget_names()
    end
    local wanted = cfg.language
    if wanted == "auto" then wanted = lang.OF_GAME[game] or "en" end
    if not lang.supported() then wanted = "en" end
    if wanted == lang.active then return end
    lang.active, lang.texts, lang.VISUAL = wanted, lang.packs[wanted] or {}, {}
    lang.forget_names() -- some have a translated part
    if lang.failed[wanted] then error(lang.failed[wanted], 0) end -- once: active is set
end

---------------------------------------------------------------- player
local function resolve_player()
    local manager = singleton("app.ObjectManager")
    local go = manager and manager:call("getPlayer()")
    -- While loading, this can be a destroyed object. Calls on it throw in the engine.
    if not go or not go:call("get_Valid") then player = nil return end
    if player and player.go == go then return end
    player = nil

    local components = go:call("get_Components")
    if not components or not components.get_elements then return end
    for _, c in ipairs(components:get_elements()) do
        if is_a(c, "app.PlayerStatus") then
            local damage = c:get_field("PlayerDamageController")
            -- Still being set up: retry next frame.
            if not damage or not damage:call("getHealthInfo") then return end
            player = {
                go = go,
                status = c,
                damage = damage,
                damage_addr = damage:get_address(),
                camera = c:get_field("PlayerCamera"),
                movement = c:get_field("PlayerMovement"),
                gun = c:get_field("PlayerGun"),
                order = c:get_field("PlayerOrder"),
                equip = c:get_field("EquipManager"),
                inventory = c:get_field("Inventory"),
                hand_light = c:get_field("PlayerHandLight"),
                motion = c:get_field("PlayerMotionController"),
            }
            return
        end
    end
end

local function component(type_name)
    return player.go:call("getComponent(System.Type)", sdk.typeof(type_name))
end

-- The gun in hand, or nil.
local function current_gun()
    local weapon = player and try_call(player.equip, "get_equipWeaponRight")
    if weapon and is_a(weapon, "app.WeaponGun") then return weapon end
    return nil
end

local function heal()
    if player then player.damage:call("recoveryHealthAll", player.damage:call("get_maxHealth")) end
end

local function add_max_health(amount)
    if player then player.damage:call("addMaxHealth", amount) end
end

-- Permanent upgrades, which the game saves as levels. The last entry of the table is the top
-- level: past it the game keeps using that entry. The growth levels (PlayerGrowthManager) are
-- another system, which these items do not touch.
local UPGRADES = {
    { name = "Steroids", owner = "damage", level = "StimulantLevel", set = "setStimulantLevel",
        table = "PlayerMaxHealthTable", list = "MaxHealthList", text = "Level %d of %d, max health %.0f" },
    { name = "Stabilizer", owner = "motion", level = "DepressantLevel", set = "setDepressantLevel",
        table = "PlayerReloadSpeedRateTable", list = "ReloadSpeedRateList", text = "Level %d of %d, reload speed x%.2f" },
}

-- Returns level, top level, effect of the level; nil where the chapter has no such upgrade.
local function read_upgrade(u)
    local owner = player and player[u.owner]
    local levels = owner and owner:get_field(u.table)
    local list = levels and levels:get_field(u.list)
    local top = list and list:call("get_Count") - 1 or 0
    if top < 1 then return nil end
    local level = owner:get_field(u.level)
    return level, top, list:call("get_Item", math.max(0, math.min(level, top)))
end

-- change is a number of levels, or nil for the top level.
local function change_upgrade(u, change)
    local level, top = read_upgrade(u)
    if not level then return end
    local wanted = change and math.max(0, math.min(level + change, top)) or top
    if change ~= -1 and wanted <= level then
        last_message = tr("%s is already at the top level", tr(u.name))
        return
    end
    player[u.owner]:call(u.set, wanted)
    last_message = tr("%s: level %d of %d", tr(u.name), wanted, top)
end

local function move_to(position)
    local transform = player.go:call("get_Transform")
    undo_pos = transform:call("get_Position")
    local mover = component("app.MovementController")
    if mover then
        mover:call("warp(via.vec3, via.Quaternion)", position, transform:call("get_Rotation"))
    else
        transform:call("set_Position", position)
        -- Without warp() the character controller drags the player back.
        local controller = component("via.physics.CharacterController")
        if controller then controller:call("warp") end
    end
end

local function save_position()
    if not player then return end
    saved_pos = player.go:call("get_Transform"):call("get_Position")
    last_message = "Position saved"
end

local function load_position()
    if not player or not saved_pos then return end
    move_to(saved_pos)
    last_message = "Position loaded"
end

local function undo_teleport()
    if not player or not undo_pos then return end
    move_to(undo_pos)
    last_message = "Back at the previous position"
end

local function teleport(place)
    if not player then return end
    move_to(Vector3f.new(place[3], place[4], place[5]))
    last_message = tr("Teleported: %s, %s", tr(place[1]), lang.place(place[2]))
end

---------------------------------------------------------------- hooks
local function hook(type_name, method_name, pre, post)
    local label = type_name:gsub("^app%.", "") .. "." .. method_name:gsub("%(.*", "")
    local td = sdk.find_type_definition(type_name)
    local m = td and td:get_method(method_name)
    if not m then
        hook_status[#hook_status + 1] = { label, false }
        log.error("[re7_trainer] method not found: " .. label)
        return
    end
    sdk.hook(m, pre, post)
    hook_status[#hook_status + 1] = { label, true }
end

local function store_this(args)
    thread.get_hook_storage().this = sdk.to_int64(args[2])
end

local function this_of(args) return sdk.to_managed_object(args[2]) end
local function pass(ret) return ret end

-- NOTE: a post hook that returns nil makes the game see 0, so always return.
local FALSE, TRUE = sdk.to_ptr(0), sdk.to_ptr(1)
local SKIP = sdk.PreHookResult.SKIP_ORIGINAL

-- addDamageCore turns one hit into lost health: it sets the health once for the hit, then
-- again if the target must not die from it. Only that first change is replaced.
-- HealthInfo address -> how to change it.
local hits = {}
hook("app.DamageController", "addDamageCore", function(args)
    local target = this_of(args)
    local info = target and target:get_field("HealthInfo")
    if not info then return end
    local kind, change = target:get_field("CharType"), nil -- app.CharacterDefine.Type
    if kind == 0 then
        if cfg.god_mode then change = { full = true }
        elseif cfg.damage_taken ~= 1.0 then change = { rate = cfg.damage_taken } end
    elseif kind == 1 then
        if cfg.one_hit_kill then change = { kill = true }
        elseif cfg.damage_dealt ~= 1.0 then change = { rate = cfg.damage_dealt } end
    end
    local address = info:get_address()
    hits[address] = change
    thread.get_hook_storage().health = address
end, function(ret)
    local address = thread.get_hook_storage().health
    if address then hits[address] = nil end
    return ret
end)

hook("app.HealthInfo", "set_health", function(args)
    local address = sdk.to_int64(args[2])
    local change = hits[address]
    if not change then return end
    hits[address] = nil
    local info = this_of(args)
    local old, new = info:get_field("Health"), sdk.to_float(args[3])
    if change.full then
        args[3] = sdk.float_to_ptr(info:get_field("MaxHealth"))
    elseif new < old then
        args[3] = sdk.float_to_ptr(change.kill and 0.0 or math.max(0.0, old - (old - new) * change.rate))
    end
end, pass)

hook("app.PlayerDamageController", "get_isEnableDamage", nil, function(ret)
    if cfg.no_hits then return FALSE end
    return ret
end)
hook("app.PlayerDamageController", "checkGuardSuccess(via.GameObject, app.Collision.AttackUserData)", nil, function(ret)
    if cfg.auto_guard then return TRUE end
    return ret
end)

-- Guns. Enemies and turrets use the same classes, so check who holds it.
local function player_gun(args)
    local gun = this_of(args)
    return gun and gun:get_field("UserType") == 0 and gun or nil
end
local function store_player_gun(args) thread.get_hook_storage().mine = player_gun(args) ~= nil end

local silent = {} -- silent aim, see further down

for _, class in ipairs({ "app.WeaponGun", "app.CH8WeaponGun" }) do
    hook(class, "get_isLoadNumInfinity", store_player_gun, function(ret)
        if cfg.infinite_clip and thread.get_hook_storage().mine then return TRUE end
        return ret
    end)
    hook(class, "get_isBulletStackNumInfinity", store_player_gun, function(ret)
        if cfg.infinite_reserve and thread.get_hook_storage().mine then return TRUE end
        return ret
    end)
    for _, axis in ipairs({ "get_recoilXAngle", "get_recoilYAngle" }) do
        hook(class, axis, store_player_gun, function(ret)
            if cfg.no_recoil and thread.get_hook_storage().mine then return sdk.float_to_ptr(0.0) end
            return ret
        end)
    end
    -- The spread is swapped for the length of the shot.
    hook(class, "fireBullet(via.Ray, System.Boolean)", function(args)
        silent.redirect(args)
        local gun = cfg.no_spread and player_gun(args)
        local param = gun and (try_call(gun, "get_weaponGunParameter") or gun:get_field("WeaponGunParameter"))
        if not param then return end
        local old = {}
        for _, field in ipairs({ "Radius", "DiffusionRadius", "AimDiffusionRadius" }) do
            old[field] = param:get_field(field)
            param:set_field(field, 0.0001)
        end
        local storage = thread.get_hook_storage()
        storage.param, storage.old = param, old
    end, function(ret)
        local storage = thread.get_hook_storage()
        for field, value in pairs(storage.old or {}) do storage.param:set_field(field, value) end
        return ret
    end)
end

hook("app.WeaponGun", "shoot(via.Ray, System.Boolean, System.Boolean)", function(args)
    local gun = cfg.no_clip_usage and player_gun(args)
    if not gun then return end
    local storage = thread.get_hook_storage()
    storage.gun, storage.loaded = gun, gun:call("get_loadNum")
end, function(ret)
    local storage = thread.get_hook_storage()
    if storage.gun and storage.gun:call("get_loadNum") < storage.loaded then
        storage.gun:call("set_loadNum", storage.loaded)
    end
    return ret
end)

for _, class in ipairs({ "app.PlayerStatus", "app.CH8PlayerStatus" }) do
    hook(class, "get_passiveReloadSpeedRate", nil, function(ret)
        if cfg.reload_speed == 1.0 then return ret end
        return sdk.float_to_ptr(math.max(sdk.to_float(ret), cfg.reload_speed))
    end)
end

-- The game has a crosshair per kind of gun (app.ReticleGUI.WeaponTypeDef) and finds the one for the
-- gun in hand in a list. The gauntlets of End of Zoe have their own, made in CH9ReticleGUI, which
-- are not replaced.
local crosshair = {
    applied = "1 1 false", -- the settings the crosshair was last set up with
    labels = { "Game default", "Handgun", "Machine gun", "Shotgun", "Remote bomb", "Burner", "Magnum",
        "Grenade launcher", "Custom" }, -- types 0 to 6 after the first
    looks = { "Game default", "Always aiming", "Always not aiming" },
    states = { false, "notifyHold", "notifyCasualHold" }, -- what plays each look
    steady = "notifyHold", -- the look on screen
}

function crosshair.is_custom() return cfg.crosshair == #crosshair.labels end
function crosshair.is_fixed() return cfg.crosshair_fixed and not crosshair.is_custom() end
function crosshair.colored() return not crosshair.off and (cfg.crosshair_color or cfg.crosshair_rave) end

hook("app.ReticleGUI", "findWeaponTypeData", function(args)
    thread.get_hook_storage().gui = this_of(args)
end, function(ret)
    local wanted, found = cfg.crosshair - 2, nil
    local gui = thread.get_hook_storage().gui
    -- Nothing found: this item has no crosshair.
    if not gui or wanted < 0 or crosshair.is_custom() or sdk.to_int64(ret) == 0 then return ret end
    guarded("crosshair type", function()
        each(gui:get_field("_WeaponTypeDatas"), function(data)
            if data:get_field("WeaponType") == wanted then found = data end
        end)
    end)
    return found and sdk.to_ptr(found:get_address()) or ret
end)

-- The crosshair does not follow the real spread: it plays an animation per state. A fixed look
-- also leaves out the kick when firing. A fixed size is one look, the aiming one if none is picked. notifyNoHold, the gun being down, is the game's own option.
function crosshair.state(name)
    if name == "notifyFiring" then crosshair.fired = os.clock() end
    local look = crosshair.states[cfg.crosshair_look] or (crosshair.is_fixed() and "notifyHold")
    if name ~= "notifyFiring" then crosshair.steady = look or name end
    return look or name
end

for _, name in ipairs({ "notifyHold", "notifyCasualHold", "notifyFiring" }) do
    hook("app.ReticleGUI", name, function(args)
        local state = crosshair.state(name)
        if state == name then return end
        this_of(args):call(state)
        return SKIP
    end, pass)
end

-- The color from the game's options is an animation. Ours is multiplied with it, so it needs white.
hook("app.ReticleGUI", "applyReticleColor", function(args)
    if crosshair.applying then return end
    crosshair.game_color = sdk.to_int64(args[3]) & 0xFFFFFFFF
    if crosshair.colored() then args[3] = sdk.to_ptr(0) end -- app.OptionMenu.ReticleColor.White
end, pass)

function crosshair.apply_color(gui)
    local now = gui:get_field("ReticleColor")
    local wanted = crosshair.game_color or now
    if crosshair.colored() then
        if now ~= 0 then crosshair.game_color = now end
        wanted = 0
    end
    if wanted == now then return end
    crosshair.applying = true
    local ok, err = pcall(gui.call, gui, "applyReticleColor", wanted)
    crosshair.applying = false
    if not ok then error(err, 0) end
end

-- The crosshair on screen, or nil, and the player's component that shows it.
function crosshair.gui()
    if not player then return nil end
    local now = os.clock()
    if not player.reticle and now >= (player.next_reticle or 0) then
        player.next_reticle = now + 1.0
        for _, c in ipairs(player.go:call("get_Components"):get_elements()) do
            if is_a(c, "app.PlayerReticleController") then player.reticle = c end
        end
    end
    local gui = player.reticle and player.reticle:get_field("ReticleGUI")
    return gui and gui:call("get_Valid") and gui or nil, player.reticle
end

-- The panel around all types: the game's animations for aiming and firing are on those inside.
function crosshair.style(gui, width, height, r, g, b, alpha)
    local cache = gui:get_field("TypeElement")
    local panel = cache and cache:call("get_Element")
    if not panel then return end
    panel:call("set_Scale", Vector3f.new(width, height, 1.0))
    panel:call("set_ColorScale", Vector4f.new(r, g, b, alpha))
end

function crosshair.rgb()
    if cfg.crosshair_rave then return math.random(), math.random(), math.random() end
    if cfg.crosshair_color then return cfg.crosshair_r, cfg.crosshair_g, cfg.crosshair_b end
    return 1.0, 1.0, 1.0
end

function crosshair.update()
    local c = crosshair
    local settings = cfg.crosshair .. " " .. cfg.crosshair_look .. " " .. tostring(c.is_fixed())
    -- Once on, keep going to set it back.
    c.styled = c.styled or c.colored() or c.is_custom() or c.is_fixed()
        or cfg.crosshair_width ~= 1.0 or cfg.crosshair_height ~= 1.0
    if c.applied == settings and not c.styled then return end
    local gui, controller = c.gui()
    if not gui then return end -- the next one is set up with the new settings anyway
    if c.applied ~= settings then
        c.applied = settings
        local id = text_of(gui:get_field("_ItemDataID"))
        local state = controller:get_field("ReticleState") -- app.PlayerReticleController.ReticleDisplayState
        if id and gui:get_field("_ActiveWeaponTypeData") then
            gui:call("setWeaponItemID", sdk.create_managed_string(id))
            local play = ({ "notifyNoHold", "notifyCasualHold", "notifyHold", "notifyHold" })[state]
            if play then gui:call(play) end
        end
    end
    if c.styled then
        c.apply_color(gui)
        local width, height = cfg.crosshair_width, cfg.crosshair_height
        if c.is_custom() then width, height = 1.0, 1.0 end
        local size = c.is_fixed() and 1.0 + math.max(0.0, math.min(1.0, cfg.crosshair_size)) or 1.0
        local r, g, b = c.rgb()
        c.style(gui, width * size, height * size, r, g, b, c.is_custom() and 0.0 or 1.0)
    end
end

function crosshair.reset()
    crosshair.off = true
    local gui = crosshair.styled and crosshair.gui()
    if not gui then return end
    crosshair.apply_color(gui)
    crosshair.style(gui, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0)
end

-- Key items leave the bag once the story is done with them. They cannot be thrown away, so
-- keeping them would fill it up. These are supplies, whatever type the game gives them.
local KEY_ITEM = 4 -- app.Item.ItemCategoryType
local SUPPLIES = {
    CylinderKey = true, -- lock pick
    SpareKey = true,    -- corrosive
    SaveTape = true,    -- cassette tape
}
hook("app.Inventory", "reduceItem(System.String, System.Int32, System.Boolean)", function(args)
    if not cfg.infinite_items then return end
    local id, manager = sdk.to_managed_object(args[3]), singleton("app.ItemManager")
    local data = id and manager and manager:call("findItemData", id)
    if data and data:get_field("Category") == KEY_ITEM and not cfg.keep_keys and not SUPPLIES[text_of(id)] then return end
    thread.get_hook_storage().kept = true
    return SKIP
end, function(ret)
    if thread.get_hook_storage().kept then return TRUE end
    return ret
end)

-- Movement and camera.
for _, class in ipairs({ "app.PlayerMovement", "app.CH9PlayerMovement" }) do
    hook(class, "getMoveSpeed", nil, function(ret)
        if cfg.move_speed == 1.0 then return ret end
        return sdk.float_to_ptr(sdk.to_float(ret) * cfg.move_speed)
    end)
end
for _, class in ipairs({ "app.PlayerMovement", "app.CH8PlayerMovement" }) do
    hook(class, "getMoveDirectionSpeedRate", nil, function(ret)
        if not cfg.fast_back then return ret end
        return sdk.float_to_ptr(math.max(sdk.to_float(ret), 1.0))
    end)
end

-- Skipped, but with the shake cleared: else the view would keep the angle it had.
local shake_offsets = nil
hook("app.PlayerCamera", "updateCameraShakeValue", function(args)
    if not cfg.no_shake then return end
    local camera = this_of(args)
    if not shake_offsets then
        shake_offsets = {}
        local td = sdk.find_type_definition("app.PlayerCamera")
        for _, name in ipairs({ "Movement", "Action", "Postural", "Damage", "Other" }) do
            for _, part in ipairs({ "Position", "Rotation" }) do
                shake_offsets[#shake_offsets + 1] =
                    { td:get_field(name .. "Shake" .. part):get_offset_from_base(), part == "Rotation" and 1.0 or 0.0 }
            end
        end
    end
    for _, o in ipairs(shake_offsets) do
        camera:write_float(o[1], 0.0)
        camera:write_float(o[1] + 4, 0.0)
        camera:write_float(o[1] + 8, 0.0)
        camera:write_float(o[1] + 12, o[2])
    end
    return SKIP
end, pass)

-- World.
hook("app.MapManager", "get_MapFullOpen", nil, function(ret)
    if cfg.full_map then return TRUE end
    return ret
end)
hook("app.ItemHereIcon", "calcFadeVal", nil, function(ret)
    if cfg.item_vision then return sdk.float_to_ptr(1.0) end
    return ret
end)
-- The door only counts as unlocked while the player pushes it, so saves stay as they were.
hook("app.DoorPush", "setInteract", function(args)
    local door = cfg.open_doors and this_of(args)
    if door and door:get_field("IsLocked") then
        door:set_field("IsLocked", false)
        thread.get_hook_storage().door = door
    end
end, function(ret)
    local door = thread.get_hook_storage().door
    if door then door:set_field("IsLocked", true) end
    return ret
end)

-- Runs every frame for everything with an AI, which also makes it the list of enemies.
local agents = {} -- address -> { obj, go, enemy, seen }
hook("app.AI.ThinkBase", "updateThinkOff", function(args)
    local address = sdk.to_int64(args[2])
    local agent = agents[address]
    if not agent then
        local obj = this_of(args)
        if not obj then return end
        -- Holding the object keeps its address from being used for another one.
        -- Its GameObject is kept too: only that can be asked later whether it still exists.
        agent = { obj = obj, enemy = is_a(obj, "app.EnemyThinkBase"), go = obj:call("get_GameObject") }
        agents[address] = agent
    end
    agent.seen = os.clock()
    if cfg.ai_off then
        -- The game clears this itself once the original runs again.
        agent.obj:set_field("IsThinkOff", true)
        return SKIP
    end
end, pass)

---------------------------------------------------------------- hooks for the DLC
local BANKER, PLAYER = 1, 2 -- app.CardGameMaster.PosType
hook("app.CardGameMaster", "calcSum", function(args)
    local who = sdk.to_int64(args[3]) & 0xFFFFFFFF
    thread.get_hook_storage().who = who
    if cfg.card_reveal and who == BANKER then args[4] = FALSE end
end, function(ret)
    local who = thread.get_hook_storage().who
    if who == PLAYER and cfg.card_player then return sdk.to_ptr(cfg.card_player_sum) end
    if who == BANKER and cfg.card_banker then return sdk.to_ptr(cfg.card_banker_sum) end
    return ret
end)

-- setResult adds the round's bet plus this to what the loser has lost, never less than 0. A loss
-- of 0 is normal there (items lower the bet), and skips the machine. updateBet uses it too, for
-- the bet on show, which stays as it is.
local NO_LOSS = sdk.to_ptr(-100000 & 0xFFFFFFFF)
local in_result = false
hook("app.CardGameMaster", "setResult", function() in_result = true end, function(ret)
    in_result = false
    return ret
end)
hook("app.CardGameMaster", "calcPlayerBetAdd", nil, function(ret)
    if in_result and cfg.card_safe then return NO_LOSS end
    return ret
end)

-- Joe's gauntlets. update reads the charge from the animation, where 2 is the top level, and
-- clears IsCharging, so whether the punch is held has to be noted before.
hook("app.CH9GauntletChargeGauge", "update", function(args)
    local gauge = cfg.zoe_charge and this_of(args)
    thread.get_hook_storage().gauge = gauge and gauge:get_field("IsCharging") and gauge or nil
end, function(ret)
    local gauge = thread.get_hook_storage().gauge
    if gauge then gauge:call("setChargeLevel", 2) end
    return ret
end)

-- The gauntlet's voice is a message in the wind-up animation: "Charging" from frame 36 (both hands:
-- 43) to 181, then "Charge complete". The game asks for the current one again every frame. The
-- first becomes "Charge complete", and the rest of that wind-up stays silent.
local CHARGING = { 0xc16b53f8, 0x4bdf3f06, 0x3c58688b, 0x65bc85c6 } -- c16b53f8-3f06-4bdf-8b68-583cc685bc65
local COMPLETE = { 0x88419afd, 0x4991613d, 0x2e15bea6, 0xbf09c548 } -- 88419afd-613d-4991-a6be-152e48c509bf
local MESSAGE_ID = sdk.find_type_definition("app.SequenceTrackObject.MessageTrack"):get_field("MessageID"):get_offset_from_base()
local FULL_FROM, FULL_TO = 180.0, 185.0 -- where the sounds of a full charge begin, at 181 and 184
local complete_said, wind_up_step = false, nil
local function is_message(track, id)
    for i = 1, 4 do
        if track:read_dword(MESSAGE_ID + 4 * (i - 1)) ~= id[i] then return false end
    end
    return true
end
local function set_message(track, id)
    for i = 1, 4 do track:write_dword(MESSAGE_ID + 4 * (i - 1), id[i]) end
end
hook("app.CH9PlayerMelee.<>c__DisplayClass70_0", "<processMeleeChargeStart>b__0", function()
    complete_said, wind_up_step = false, "begin"
end, pass)
-- The game plays one arm animation on several layers at once (app.PlayerDefine.Layer: both arms,
-- the right hand, the arm reference). They have to stay together. The first one is the main one.
local function arm_layers(args)
    local melee = this_of(args):get_field("<>4__this")
    local motion = melee:get_field("Motion")
    local index = sdk.to_managed_object(args[3]):get_field("LayerIndex")
    local main = motion:call("getLayer", index)
    if not main then return nil end
    local layers, bank, id = { main }, main:call("get_MotionBankID"), main:call("get_MotionID")
    for i = 0, motion:call("getLayerCount") - 1 do
        local layer = i ~= index and motion:call("getLayer", i)
        if layer and layer:call("get_MotionID") == id and layer:call("get_MotionBankID") == bank then layers[#layers + 1] = layer end
    end
    return layers
end
local function set_frames(layers, frame)
    for _, layer in ipairs(layers) do layer:call("set_Frame", frame) end
end
-- Of the wind-up only the sounds of a full charge are left, and the blend from the pose before.
-- The held pose follows its last frame.
hook("app.CH9PlayerMelee.<>c__DisplayClass70_0", "<processMeleeChargeStart>b__1", function(args)
    if not wind_up_step or not cfg.zoe_charge then return end
    local layers = arm_layers(args)
    if not layers then return end
    local frame = layers[1]:call("get_Frame")
    if wind_up_step == "begin" then
        wind_up_step = "sounds"
        if frame < FULL_FROM then set_frames(layers, FULL_FROM) end
    elseif frame >= FULL_TO then
        if layers[1]:call("get_Interpolating") then
            set_frames(layers, FULL_TO)
        else
            wind_up_step = nil
            set_frames(layers, math.max(frame, layers[1]:call("get_EndFrame") - 1.0))
        end
    end
end, pass)

-- The game's animation of the held pose shakes the arm, up to 3 degrees a frame, for as long as the
-- punch is held. Nothing else is in it, so it can stand still.
local STILL_FRAME = 103.0 -- where it shakes the least
local still -- { layers, speeds, seen }
local function let_go()
    if not still then return end
    local was = still
    still = nil
    for i, layer in ipairs(was.layers) do pcall(function() layer:call("set_Speed", was.speeds[i]) end) end
end
local function update_held_arm() -- before the game's own update: nobody held the pose since the last one
    if still and not still.seen then let_go() end
    if still then still.seen = false end
end
hook("app.CH9PlayerMelee.<>c__DisplayClass71_0", "<processMeleeChargeLoop>b__1", function(args)
    if not cfg.zoe_charge then return end
    if not still then
        local layers = arm_layers(args)
        if not layers then return end
        still = { layers = layers, speeds = {} }
        for i, layer in ipairs(layers) do
            local speed = layer:call("get_Speed")
            still.speeds[i] = speed > 0.0 and speed or 1.0
            layer:call("set_Speed", 0.0)
        end
    end
    still.seen = true
    set_frames(still.layers, STILL_FRAME) -- should the engine not go by the speed
end, pass)
hook("app.SequenceController", "requestMessage", function(args)
    if not cfg.zoe_charge then return end
    local track = sdk.to_managed_object(args[3])
    if not track then return end
    local charging = is_message(track, CHARGING)
    if not charging and not is_message(track, COMPLETE) then return end
    if complete_said then return SKIP end
    complete_said = true
    if charging then
        set_message(track, COMPLETE)
        thread.get_hook_storage().track = track -- the game goes on using it
    end
end, function(ret)
    local track = thread.get_hook_storage().track
    if track then set_message(track, CHARGING) end
    return ret
end)
-- The game skips the same step for its own reward, Infinite Weapons.
hook("app.CH9WeaponThrowable", "reduceWeapon", function()
    if cfg.zoe_throwables then return SKIP end
end, pass)

-- Marguerite's food is no hit: this lowers the health itself, and counts up to a scripted death
-- (see update_dlc).
hook("app.BedRoom.BedRoomManager", "addDamageCount", function()
    if cfg.god_mode then return SKIP end
end, pass)

hook("app.BedRoom.BedRoomMonitoringGimick", "checkGimickState", function(args)
    thread.get_hook_storage().gimmick = cfg.bedroom_unnoticed and this_of(args) or nil
end, function(ret)
    local gimmick = thread.get_hook_storage().gimmick
    if gimmick then gimmick:call("set_isMotherCheckOK", true) end
    return ret
end)

local giving_scrap = false -- the trainer's own buttons are not multiplied
hook("app.PlayerJunkPartsManager", "addJunkParts", function(args)
    if cfg.scrap_mult == 1.0 or giving_scrap then return end
    args[3] = sdk.to_ptr(math.floor((sdk.to_int64(args[3]) & 0xFFFFFFFF) * cfg.scrap_mult))
end, pass)
hook("app.PlayerJunkPartsManager", "subJunkParts", function()
    thread.get_hook_storage().free = cfg.scrap_free
    if cfg.scrap_free then return SKIP end
end, function(ret)
    if thread.get_hook_storage().free then return TRUE end
    return ret
end)

local function free_craft(ret)
    if cfg.craft_free then return FALSE end -- a price of 0
    return ret
end
hook("app.CraftItemManager", "getItemPrice", nil, free_craft)
hook("app.CraftSkillManager", "getCraftCost(app.WeaponProperties.CustomizeWeaponType)", nil, free_craft)
hook("app.CraftSkillManager", "getCraftCost(app.SkillProperties.SkillType)", nil, free_craft)
hook("app.CraftSkillManager", "getCraftCostCrusher", nil, free_craft)

hook("app.Crusher", "update", function(args)
    if cfg.crusher_speed == 1.0 then return end
    local storage = thread.get_hook_storage()
    storage.crusher = this_of(args)
    storage.before = storage.crusher:get_field("ProductionTimer")
end, function(ret)
    local storage = thread.get_hook_storage()
    if storage.crusher then
        local now = storage.crusher:get_field("ProductionTimer")
        local step = now - storage.before
        -- It drops when a batch is done: leave that frame alone.
        if step > 0 then storage.crusher:set_field("ProductionTimer", now + step * (cfg.crusher_speed - 1.0)) end
    end
    return ret
end)

hook("app.CH8GameManager", "updateTimeLeft", function()
    if cfg.hero_air then return SKIP end
end, pass)
-- One more before, one fewer after: the game's own code does the rest of the work.
hook("app.CH8PlayerThrowable", "reduceItem", function(args)
    local item = cfg.hero_grenades and this_of(args):get_field("Item")
    if item then item:set_field("ItemStackNum", item:get_field("ItemStackNum") + 1) end
end, pass)
hook("app.CH8WeaponThrowable", "onStartThrow", function(args)
    if cfg.hero_throw == 1.0 then return end
    local storage = thread.get_hook_storage()
    storage.weapon = this_of(args)
    storage.rate = storage.weapon:get_field("_throwSpeedRate")
    storage.weapon:set_field("_throwSpeedRate", storage.rate * cfg.hero_throw)
end, function(ret)
    local storage = thread.get_hook_storage()
    if storage.weapon then storage.weapon:set_field("_throwSpeedRate", storage.rate) end
    return ret
end)

local function finish_course()
    local master = singleton("app.BirthdayGameMaster")
    if master then master:call("notifyGameClear") end
end
hook("app.BirthdayGameMaster", "notifyGameStart", nil, function(ret)
    if cfg.jack_finish then queue(finish_course) end
    return ret
end)
hook("app.BirthdayTimer", "addBonusTime", function(args)
    if cfg.jack_bonus_mult ~= 1.0 then
        args[3] = sdk.float_to_ptr(sdk.to_float(args[3]) * cfg.jack_bonus_mult)
    end
end, pass)
local HOUR = 35990000000 -- 59:59 in ticks of 100 ns
hook("app.BirthdayTimer", "update", function(args)
    local timer = this_of(args)
    -- Without a running bonus there is nothing to put back.
    if not timer:get_field("BonusStop") then overrides["bonus time"] = nil return end
    keep("bonus time", cfg.jack_bonus_infinite, timer, "CurrentBonusTime", HOUR)
end, pass)
hook("app.BirthdayBlasterManager", "update", function(args)
    local timer = cfg.jack_blaster and this_of(args):get_field("BlasterTimer")
    if not timer then return end
    local storage = thread.get_hook_storage()
    storage.timer, storage.value = timer, timer:get_field("TimerSec")
end, function(ret)
    local storage = thread.get_hook_storage()
    -- Larger steps are the timer being started or reset.
    if storage.timer and math.abs(storage.timer:get_field("TimerSec") - storage.value) < 0.5 then
        storage.timer:set_field("TimerSec", storage.value)
    end
    return ret
end)
hook("app.SatietyLevelControl", "addSatietyLevel", function(args)
    if cfg.jack_satiety_full then
        args[3] = sdk.float_to_ptr(this_of(args):get_field("TargetSatietyLevel"))
    elseif cfg.jack_satiety_mult ~= 1.0 then
        args[3] = sdk.float_to_ptr(sdk.to_float(args[3]) * cfg.jack_satiety_mult)
    end
end, pass)

---------------------------------------------------------------- kept up every frame
-- Skipping cutscenes and opening the save menu. fast: set while a scene is skipped, see story.skip.
local story = { fast = nil, speed = 50.0 }

local function current_scene()
    return sdk.find_type_definition("via.SceneManager"):get_method("get_CurrentScene"):call(nil)
end

local function update_player()
    local movement, camera = player and player.movement, player and player.camera
    keep("accel", cfg.fast_accel, movement, "_AccelSec", 0.0)
    keep("deccel", cfg.fast_accel, movement, "_DeccelSec", 0.0)
    local param = cfg.aim_assist and camera and camera:get_field("PlayerCameraParameter")
    keep("aim assist", cfg.aim_assist, param and param:get_field("AimAssist"), "ScreenThreshold", 1000.0)
    if cfg.no_forbid and player and player.order then
        for _, what in ipairs({ "Jog", "Crouch", "UpperAction", "Guard", "OpenQuickSlot" }) do
            player.order:set_field("Is" .. what .. "Forbidden", false)
        end
    end
    local speed = story.fast and story.fast.running and story.speed or cfg.game_speed
    if speed ~= 1.0 or game_speed_applied then
        local scene = current_scene()
        if scene then
            scene:call("set_TimeScale", speed)
            game_speed_applied = speed ~= 1.0
        end
    end
end

local light = nil -- { obj, power, color } of the changed flashlight
local function restore_light()
    if not light then return end
    try_call(light.obj, "set_Intensity", light.power)
    try_call(light.obj, "set_Color", light.color)
    light = nil
end
local function update_light()
    local control = cfg.light and player and player.hand_light and player.hand_light:get_field("HandLightPowerController")
    local obj = control and control:get_field("_Light")
    if light and light.obj ~= obj then restore_light() end
    if not obj then return end
    if not light then light = { obj = obj, power = obj:call("get_Intensity"), color = obj:call("get_Color") } end
    obj:call("set_Intensity", light.power * cfg.light_power)
    obj:call("set_Color", Vector3f.new(cfg.light_r, cfg.light_g, cfg.light_b))
end

-- The psychostimulants' effect. Its clock counts up, so 0 is a fresh dose.
local vision_on = false
local function update_vision()
    local manager = (cfg.item_vision or vision_on) and singleton("app.GameManager")
    if not manager then return end
    keep("vision range", cfg.item_vision, manager, "MegusuriRangeSq", 100000.0)
    if cfg.item_vision then
        if not player then return end
        if not manager:get_field("IsMegusuriOn") then manager:call("megusuriStart", false, 0.0) end
        manager:set_field("MegusuriTime", 0.0)
        vision_on = true
    else
        manager:call("megusuriEndRequest", false)
        vision_on = false
    end
end

local lit = {} -- address -> { obj, icon, near, far }: interactables seen from afar
local function restore_highlight()
    for _, l in pairs(lit) do
        pcall(l.obj.set_field, l.obj, "CameraInDistMaxSq", l.near)
        if l.icon then pcall(l.icon.set_field, l.icon, "FarCameraInDistSq", l.far) end
    end
    lit = {}
end
local function update_highlight()
    if not cfg.highlight or not player then
        if next(lit) then restore_highlight() end
        return
    end
    local manager, found = singleton("app.InteractManager"), {}
    each(manager and manager:get_field("ListObj"), function(obj)
        local address = obj:get_address()
        local l = lit[address]
        if not l then
            local icon = obj:get_field("FarIconDisp")
            l = { obj = obj, icon = icon, near = obj:get_field("CameraInDistMaxSq"),
                far = icon and icon:get_field("FarCameraInDistSq") }
            obj:set_field("CameraInDistMaxSq", l.near * 1000000.0)
            if icon then icon:set_field("FarCameraInDistSq", l.far * 1000000.0) end
        end
        found[address] = l
        lit[address] = nil
    end)
    restore_highlight() -- what the game no longer lists
    lit = found
end

local function update_dlc()
    -- The death scene is chosen before the last meal, from the count so far. The checks are
    -- inlined, so there is nothing to hook.
    local bedroom = cfg.god_mode and singleton("app.BedRoom.BedRoomManager")
    if bedroom and bedroom:get_field("CurrentDamageCount") > 0 then bedroom:set_field("CurrentDamageCount", 0) end
end

---------------------------------------------------------------- one-off actions
local function set_clip(change)
    local gun = current_gun()
    if not gun then last_message = "No gun in hand" return end
    gun:call("set_loadNum", change and gun:call("get_loadNum") + change or gun:call("get_maxLoadNum"))
end

local function set_game_field(field, value, message)
    local manager = singleton("app.GameManager")
    if not manager then return end
    manager:set_field(field, value)
    last_message = message
end

local function set_difficulty(value)
    local manager = singleton("app.GameManager")
    if manager then manager:call("set_gameDifficulty", value) end
end

local function set_inventory_size(level)
    if player and player.inventory then player.inventory:call("setExtendLv", level) end
end

local function add_scrap(amount)
    local manager = singleton("app.PlayerJunkPartsManager")
    if not manager then return end
    giving_scrap = true
    local ok, err = pcall(manager.call, manager, "addJunkParts", amount)
    giving_scrap = false
    if not ok then error(err, 0) end
end

local function call_marguerite()
    local manager = singleton("app.BedRoom.BedRoomManager")
    local timer = manager and manager:get_field("MotherReturnTimer")
    if not timer then return end
    timer:call("set_isSet", true)
    timer:call("forceOver")
end

-- Changes to a gun's parameters last until the game is closed: address -> { obj, original values }.
local tuned = {}
local GUN_FIELDS = { "MaxLoadNum", "DiffusionNum", "Range" }
local function gun_param()
    local gun = current_gun()
    return gun and (try_call(gun, "get_weaponGunParameter") or gun:get_field("WeaponGunParameter"))
end
local function tune_gun(field, value)
    local param = gun_param()
    if not param then return end
    local address = param:get_address()
    if not tuned[address] then
        tuned[address] = { obj = param, old = {} }
        for _, f in ipairs(GUN_FIELDS) do tuned[address].old[f] = param:get_field(f) end
    end
    param:set_field(field, value)
end
local function reset_guns()
    for _, t in pairs(tuned) do
        for field, value in pairs(t.old) do pcall(t.obj.set_field, t.obj, field, value) end
    end
    tuned = {}
end

---------------------------------------------------------------- items
-- app.Item.ItemCategoryType, name. The menu sorts them by name, "Other" last. Files (5) and maps (6) are left out.
local CATEGORIES = {
    { 2, "Ammo" }, { 10, "Discardable key items" }, { 3, "Healing" }, { 4, "Key items" }, { 7, "Materials" },
    { 11, "Supply boxes" }, { 8, "Throwables" }, { 9, "Usable key items" }, { 1, "Weapons" }, { 0, "Other" },
}
local categories_sorted = nil -- the language they are sorted for
local function sort_categories()
    if categories_sorted == lang.active then return end
    categories_sorted = lang.active
    -- Japanese and Chinese have no simple order by character, so they keep the English one.
    local english = categories_sorted == "ja" or categories_sorted == "zh_cn" or categories_sorted == "zh_tw"
    local function key(c)
        local name = (english and c[2] or tr(c[2])):lower()
        for letter, plain in pairs({ ["É"] = "e", ["Ú"] = "u", ["ä"] = "a", ["أ"] = "ا" }) do name = name:gsub(letter, plain) end
        return (name:gsub("^(\xE0\xB9[\x80-\x84])(\xE0\xB8[\x80-\xBF])", "%2%1")) -- Thai sorts these vowels after the letter
    end
    table.sort(CATEGORIES, function(a, b)
        if (a[1] == 0) ~= (b[1] == 0) then return b[1] == 0 end
        return key(a) < key(b)
    end)
end
local catalog = nil -- category -> { { id, name }, ... }
local item_names = {}

-- A text of an item in the game's language, without its formatting, or nil.
local function item_text(data, field)
    local get_message = sdk.find_type_definition("via.gui.message"):get_method("get(System.Guid)")
    local ok, text = pcall(function() return get_message:call(nil, data:get_field(field)) end)
    text = ok and text_of(text)
    text = text and text:gsub("<[bB][rR]%s*/?>", " "):gsub("<[^>]*>", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    return text ~= "" and text or nil
end

local function item_name(id, data)
    if not item_names[id] then
        local name = item_text(data, "NameMsg")
        if not name then return id end
        item_names[id] = name
    end
    return item_names[id]
end

local function build_catalog()
    local manager = singleton("app.ItemManager")
    if not manager then return end
    local found, uses = {}, {}
    -- Not from the enum app.ItemID: that one lacks the tapes and many keys.
    local seen = {}
    each(manager:get_field("_ItemSettings"), function(settings)
        each(settings:get_field("_Settings"), function(data)
            local id, list = text_of(data:get_field("ItemDataID")), data:get_field("Category")
            if id and id ~= "" and id ~= "NoName" and not seen[id] then
                seen[id] = true
                local name = item_name(id, data)
                found[list] = found[list] or {}
                table.insert(found[list], { id = id, name = name, category = list })
                uses[name] = (uses[name] or 0) + 1
            end
        end)
    end)
    if not next(found) then return end
    for _, list in pairs(found) do
        for _, e in ipairs(list) do
            e.label = (uses[e.name] > 1 and e.name ~= e.id) and e.name .. " [" .. e.id .. "]" or e.name
        end
        table.sort(list, function(a, b) return a.label < b.label end)
    end
    catalog = found
end

-- One weapon of a kind is all the game can handle: with a second one, moving them between the
-- inventory and the item box fails.
local WEAPON = 1 -- app.Item.ItemCategoryType

local function add_to_box(entry, count)
    local box = player and player.inventory and player.inventory:call("get_ItemBoxData")
    if not box then last_message = "Load a save first" return end
    local id = sdk.create_managed_string(entry.id)
    if entry.category == WEAPON then
        count = 1
        if player.inventory:call("getTotalStackNumIncludeItemBox", id, false) > 0 then
            last_message = tr("You already have %s", entry.name)
            return
        end
    end
    if box:call("isCanAddItem", id, count) and box:call("addItem", id, count, nil) then
        last_message = tr("%s x%d is in the item box", entry.name, count)
    else
        last_message = "The item box does not take that"
    end
end

-- Inventory.addItem has ref parameters. This is the game's own list of starting items, which
-- creates each item, fills up stacks and finds the slots. One list with one entry is reused.
local give_list, give_entry, give_ids = nil, nil, {}

local function give_one(inventory, id, count)
    if not give_list then
        local list = sdk.create_instance("app.AddItemListData"):add_ref()
        local entry = sdk.create_instance("app.AddItemListData.Data"):add_ref()
        list:get_field("_AddItems"):call("Add", entry)
        give_list, give_entry = list, entry
    end
    give_entry:set_field("ItemDataID", id)
    give_entry:set_field("Num", count)
    give_list:call("addItem2Inventory", inventory)
end

-- Takes one item out of the item box, with the rounds in it if it is a gun. The game gives
-- nothing that is still in there, so every copy leaves the box first and the rest go back.
local function move_from_box(inventory, id, name)
    local box, copies = inventory:call("get_ItemBoxData"), {}
    for _ = 1, 200 do
        local stored = box:call("findItem", id)
        if not stored then break end
        copies[#copies + 1] = stored:add_ref()
        box:call("removeItem(app.ItemBoxData.ItemParam)", stored)
    end
    if #copies == 0 then last_message = tr("The item box does not give %s", name) return end

    local ok, err = pcall(give_one, inventory, id, 1)
    local moved = inventory:call("getTotalStackNum", id, false) > 0
    local first, left = copies[1], 0
    if moved then first:set_field("Num", first:get_field("Num") - 1) end
    for _, stored in ipairs(copies) do
        local count = stored:get_field("Num")
        if count > 0 then
            box:call("get_Items"):call("Add", stored)
            left = left + count
        end
    end
    if not moved then
        last_message = tr("%s could not be moved, it is still in the item box", name)
        if not ok then error(err, 0) end
        return
    end

    local rounds = first:get_field("WeaponGunSaveData")
    if rounds then
        each(inventory:call("findItems", id, false), function(item)
            local gun = item:call("get_GameObject"):call("getComponent(System.Type)", sdk.typeof("app.WeaponGun"))
            if gun then gun:call("setWeaponGunSaveData", rounds) end
        end)
    end
    last_message = left > 0 and tr("%s is in the inventory, %d more in the item box", name, left) or tr("%s is in the inventory", name)
end

local function add_to_inventory(entry, count)
    local inventory, manager = player and player.inventory, singleton("app.ItemManager")
    if not inventory or not manager then last_message = "Load a save first" return end
    local menus = singleton("app.MenuManager")
    if menus and (menus:call("isOpenInventoryMenu") or menus:call("isOpenItemBoxMenu")) then
        last_message = "Close the inventory first"
        return
    end
    -- Kept for good: the entry goes on pointing at it.
    give_ids[entry.id] = give_ids[entry.id] or sdk.create_managed_string(entry.id):add_ref()
    local id = give_ids[entry.id]
    local data = manager:call("findItemData", id)
    if not data then last_message = "The game does not know that item" return end
    local stack, category = math.max(1, data:get_field("MaxStackNum")), data:get_field("Category")
    -- The game passes over weapons and key items that are already owned.
    local single = category == WEAPON or (stack == 1 and category == KEY_ITEM)
    local before = inventory:call("getTotalStackNum", id, false)
    if single then
        if before > 0 then last_message = tr("You already have %s", entry.name) return end
        if inventory:call("getTotalStackNumIncludeItemBox", id, false) > 0 then
            if inventory:call("isCanAddItem(System.String, System.Int32)", id, 1) then
                move_from_box(inventory, id, entry.name)
            else
                last_message = tr("No room for %s in the inventory", entry.name)
            end
            return
        end
    end
    local wanted = single and 1 or count
    local added = 0
    while added < wanted do -- at most one stack at a time
        local n = math.min(stack, wanted - added)
        if not inventory:call("isCanAddItem(System.String, System.Int32)", id, n) then break end
        give_one(inventory, id, n)
        local now = inventory:call("getTotalStackNum", id, false) - before
        local short = now < added + n
        added = now
        if short then break end
    end
    if added <= 0 then
        last_message = tr("No room for %s in the inventory", entry.name)
    elseif added < wanted then
        last_message = tr("%s x%d added, no room for the other %d", entry.name, added, wanted - added)
    else
        last_message = tr("%s x%d is in the inventory", entry.name, added)
    end
end

-- 21's trump cards are items named after app.CardGameItem.ItemType, one per slot. The game keeps
-- the hand in a list of its own next to the inventory.
local TRUMP_NAMES = { BetUp_2 = "Two-Up", BetUp_2p = "Two-Up (Draw 1)" } -- the game calls both Two-Up
local trumps = nil -- { { id, type, name, label, tip }, ... }
function lang.forget_names() catalog, item_names, trumps = nil, {}, nil end

local function build_trumps()
    local cards, manager = singleton("app.CardGameManager"), singleton("app.ItemManager")
    local types = cards and manager and cards:get_field("ItemTypeData")
    if not types then return end
    local found, uses, missing = {}, {}, {}
    each(types:get_field("ItemTypeDataParamList"), function(param)
        local type, id = param:get_field("ItemType"), param:call("get_itemTypeStr")
        local data = type ~= 0 and id and manager:call("findItemData", id)
        if not data then return end
        id = text_of(id)
        -- Some have a name but no prefab file, for example BetUp_21: nobody can hold those.
        local prefab = data:get_field("ItemPrefab")
        if not prefab or not (prefab:call("get_Exist") or prefab:call("get_Ready")) then
            missing[#missing + 1] = id
            return
        end
        local name = TRUMP_NAMES[id] and tr(TRUMP_NAMES[id]) or item_name(id, data)
        found[#found + 1] = { id = id, type = type, name = name, tip = item_text(data, "ManualMsg") }
        uses[name] = (uses[name] or 0) + 1
    end)
    if #found == 0 then return end
    log.info(string.format("[re7_trainer] %d trump cards, without a prefab: %s", #found, table.concat(missing, ", ")))
    for _, e in ipairs(found) do
        e.label = (uses[e.name] > 1 and e.name ~= e.id) and e.name .. " [" .. e.id .. "]" or e.name
    end
    table.sort(found, function(a, b) return a.label < b.label end)
    trumps = found
end

-- What CardGameManager.updatePlayerHandItemAdd does, without the dealing animation and the
-- explanation the game's turn order waits for.
-- A card whose prefab is not loaded is skipped without a word, so that is loaded first.
local function add_trump(entry, give_up)
    local cards, inventory = singleton("app.CardGameManager"), player and player.inventory
    if not cards or not cards:get_field("NowMaster") or not inventory then last_message = "Start a game of 21 first" return end
    local menus = singleton("app.MenuManager")
    if menus and menus:call("isOpenInventoryMenu") then last_message = "Close your trump cards first" return end
    if inventory:call("getEmptySlotNum") < 1 then last_message = "No room for another trump card" return end
    give_ids[entry.id] = give_ids[entry.id] or sdk.create_managed_string(entry.id):add_ref()
    local id = give_ids[entry.id]
    local data = singleton("app.ItemManager"):call("findItemData", id)
    local prefab = data and data:get_field("ItemPrefab")
    if not prefab then last_message = tr("The game has no card to give for %s", entry.name) return end
    if not prefab:call("get_Ready") and os.clock() < (give_up or math.huge) then
        prefab:call("set_Standby", true)
        last_message = tr("Loading %s...", entry.name)
        give_up = give_up or os.clock() + 5
        queue(function() add_trump(entry, give_up) end)
        return
    end
    local before = inventory:call("getTotalStackNum", id, false)
    give_one(inventory, id, 1)
    if inventory:call("getTotalStackNum", id, false) <= before then
        local ready = prefab:call("get_Ready")
        last_message = ready and tr("The game did not take %s", entry.name) or tr("%s could not be loaded", entry.name)
        log.error(string.format("[re7_trainer] trump card %s refused: ready %s, exists %s, category %s, stack %s, owned %s, free slots %s, test %s",
            entry.id, ready, prefab:call("get_Exist"), data:get_field("Category"), data:get_field("MaxStackNum"), before,
            inventory:call("getEmptySlotNum"), inventory:call("isAddItem(System.String, System.Int32)", id, 1)))
        return
    end
    cards:call("addPlayerHandItemList", entry.type)
    last_message = tr("%s is in your hand", entry.name)
end

-- What app.fsm.OpenMenuItemBox does at a real item box, and CH8OpenMenuItemBox in Not a Hero.
local function open_item_box()
    local menus = singleton("app.MenuManager")
    if not menus or not player or not player.inventory then last_message = "Load a save first" return end
    if not menus:call("isCanOpenInventoryScreen") then
        last_message = "The item box cannot open right now"
        return
    end
    local skills = singleton("app.CH8SettingSkill_Item")
    if skills then skills:call("checkDLCItems") end
    if not menus:call("openItemBoxMenu", 0, 1.0) then -- ItemBoxMode.Default, fade-in time
        last_message = "The item box did not open"
        return
    end
    if skills then skills:call("openItemBox") end
    last_message = "Item box opened. Close this window to use it."
end

-- What the save points do: app.InteractSendFsm, CH8InteractSavePoint and CH9InteractSave.
-- app.GameManager.ChapterNo -> method, its save mode, check. Other modes have no save points.
story.saves = { [35] = { "CH8OpenSaveMenu", 2, "isCanOpenInventoryScreen" },
    [37] = { "openCH9SaveMenu", 1, "isCanOpenInventoryScreenCH9" } }
for _, chapter in ipairs({ 2, 4, 5, 6 }) do -- Chapter0, 1, 3 and 4
    story.saves[chapter] = { "openSaveMenu", 2, "isCanOpenInventoryScreen" }
end

function story.open_save()
    local menus, manager = singleton("app.MenuManager"), singleton("app.GameManager")
    if not menus or not manager or not player then last_message = "Load a save first" return end
    local how = story.saves[manager:call("get_CurrentChapter")]
    if not how then last_message = "This part of the game has no save points" return end
    if menus:call("isOpenSaveMenuGUI") or not menus:call(how[3]) then
        last_message = "The save menu cannot open right now"
        return
    end
    if not menus:call(how[1], how[2]) then last_message = "The save menu did not open" return end
    last_message = "Save menu opened. Close this window to use it."
end

---------------------------------------------------------------- snapshot for the UI
local function refresh_view()
    local v = { items = {}, box = {} }
    if player then
        v.health, v.max_health = player.damage:call("get_health"), player.damage:call("get_maxHealth")
        v.position = player.go:call("get_Transform"):call("get_Position")
        v.upgrades = {}
        for i, u in ipairs(UPGRADES) do
            local level, top, effect = read_upgrade(u)
            v.upgrades[i] = level and tr(u.text, level, top, effect)
        end
        local gun = current_gun()
        if gun then
            v.loaded, v.capacity = gun:call("get_loadNum"), gun:call("get_maxLoadNum")
            local param = gun_param()
            v.gun = {}
            for _, f in ipairs(GUN_FIELDS) do v.gun[f] = param and param:get_field(f) end
        end
        if player.inventory then
            v.size = player.inventory:call("get_ExtendLv")
            each(player.inventory:call("get_ItemList"), function(e)
                local item = is_a(e, "app.Item") and e or e:get_field("ItemBehavior")
                local data = item and item:call("get_ItemData")
                if not data then return end
                local id = text_of(item:get_field("ItemDataID")) or "?"
                v.items[#v.items + 1] = { obj = item, name = item_name(id, data),
                    count = item:call("getStackNum"), max = item:call("getMaxStackNum"),
                    weapon = data:get_field("Category") == WEAPON }
            end)
            local box, manager = player.inventory:call("get_ItemBoxData"), singleton("app.ItemManager")
            each(box and box:call("get_Items"), function(e)
                local id = text_of(e:get_field("ItemDataID"))
                local data = id and manager and manager:call("findItemData", sdk.create_managed_string(id))
                if not data then return end
                v.box[#v.box + 1] = { obj = e, name = item_name(id, data), count = e:get_field("Num"),
                    max = data:get_field("MaxStackNum"), weapon = data:get_field("Category") == WEAPON }
            end)
        end
        if not catalog then build_catalog() end
    end
    local manager = singleton("app.GameManager")
    if manager then
        v.difficulty = manager:get_field("GameDifficulty")
        v.play_time = manager:get_field("LastSavePlayTime")
        v.restarts = manager:get_field("RestartCount")
    end
    local scrap = singleton("app.PlayerJunkPartsManager")
    v.scrap = scrap and scrap:call("get_CurrentJunkPartsCount")
    v.cards = singleton("app.CardGameManager") ~= nil
    if v.cards and not trumps then build_trumps() end
    v.bedroom = singleton("app.BedRoom.BedRoomManager") ~= nil
    v.hero = singleton("app.CH8GameManager") ~= nil
    v.zoe = player ~= nil and is_a(player.status, "app.CH9PlayerStatus")
    v.birthday = singleton("app.BirthdayGameMaster") ~= nil
    view = v
end

---------------------------------------------------------------- ESP and aimbot
local AIM_POINTS = { "Head", "Body", "Nearest" }
local HEAD_JOINTS = { "head", "head_0", "neck_1", "neck_0", "neck" }
local BODY_JOINTS = { "spine_2", "spine_1", "chest", "spine_0", "spine", "hips", "hip", "cog" }

-- By the em#### code that starts the object's name. Taken from what the enemy's classes do in
-- the game's code, noted here; the rest show their code.
local ENEMY_NAMES = {
    ["2000"] = "Mia",             -- the axe fight, Chapter1Battle4
    ["3000"] = "Jack",            -- corpse bags, garage, "WithFather"
    ["3001"] = "Jack",            -- the same moves in a DLC
    ["3002"] = "Jack",            -- 3102 calls its order "JackOrder"
    ["3090"] = "Jack",            -- eats in Jack's 55th Birthday
    ["3100"] = "Marguerite",      -- patrols, sends insects
    ["3101"] = "Marguerite",      -- the same in a DLC
    ["3102"] = "Marguerite",      -- hunts together with 3002
    ["3600"] = "Marguerite",      -- mutated: wall crawling, "MotherHolePoint"
    ["4000"] = "Molded",
    ["4090"] = "Molded",
    ["4100"] = "Quick Molded",    -- on all fours, walls
    ["4200"] = "Fat Molded",      -- vomits
    ["4400"] = "Mama Molded",     -- shoots and lays young
    ["4450"] = "Little Crawler",  -- those young, exploding
    ["4460"] = "Little Crawler",
    ["4500"] = "Lucas",           -- mutated: core, spit beam, blade
    ["5400"] = "Flying insect",   -- hovers, stings
    ["5510"] = "Insect nest",     -- does nothing but make insects
    ["5520"] = "Insect swarm",    -- "FollowBug"
    ["5540"] = "Insects",
    ["5552"] = "Insects",
    ["5700"] = "Flying insect",   -- the same again in End of Zoe
    ["5800"] = "Insect nest",
    ["5850"] = "Insect swarm",
    ["5901"] = "Insects",
    ["6400"] = "Swamp Man",       -- the last fight of chapter 9-4, insects in the head
    ["6800"] = "Zoe",             -- carried to "JoeHouse"
    ["7500"] = "Alligator",       -- dives, pounces
    ["7700"] = "Molded",
    ["7800"] = "Quick Molded",
    ["7900"] = "Fat Molded",
    ["8000"] = "Jack",            -- scissors and chainsaw
    ["8001"] = "Jack",            -- the same in a DLC
    ["8100"] = "Jack",            -- mutated: "processJackFinish"
    ["8900"] = "Eveline",         -- last boss: face and tentacles
    ["8910"] = "Eveline",
    ["8940"] = "Eveline",
    ["8950"] = "Eveline",         -- "LastBossMode"
    ["9800"] = "Molded",          -- "MoldedEm9800", in 21
}

local targets = {}      -- living enemies: { key, go, transform, damage, name, head, body }
local aim_target = nil  -- the entry of targets the aimbot is following
-- Where silent aim sends a shot fired now: { target, body }. False: nowhere, the crosshair is
-- on an object the player may want to shoot. Nil: no target.
silent.aim = nil
local last_aim = 0
local esp_view = nil    -- snapshot for drawing: { fov, enemies }
local frozen = {}       -- enemy GameObjects whose time was stopped
local cast_ray, cast_query, cast_result, bullet_filter, damage_filter
local trigger = nil     -- while the triggerbot is on an enemy: { pressed, since }

-- Enemies do not share one skeleton, so look for the usual names, then fall back to
-- the points the game's own aim assist uses.
local function find_joints(target, actions)
    local by_name = {}
    local joints = target.transform:call("get_Joints")
    if not joints then return end
    for _, joint in ipairs(joints:get_elements()) do
        local name = joint:call("get_Name")
        if name then by_name[name:lower()] = joint end
    end
    local function first(names)
        for _, name in ipairs(names) do
            if by_name[name] then return by_name[name] end
        end
    end
    local assist = nil
    local controller = actions and actions:get_field("enemyAimAssistController")
    each(controller and controller:get_field("Units"), function(unit)
        assist = assist or unit:get_field("joint")
    end)
    target.head = first(HEAD_JOINTS) or assist
    target.body = first(BODY_JOINTS) or assist
end

local function unfreeze_all()
    for go in pairs(frozen) do
        if try_call(go, "get_Valid") then try_call(go, "set_TimeScale", 1.0) end
    end
    frozen = {}
end

local function refresh_targets()
    local now, old, list, still_active = os.clock(), {}, {}, false
    for _, t in ipairs(targets) do old[t.key] = t end
    if not freeze_enemies and next(frozen) then unfreeze_all() end
    for key, agent in pairs(agents) do
        local go = agent.enemy and agent.go
        local valid = go and go:call("get_Valid")
        -- A frozen or paused enemy stops thinking, so only what is gone is dropped at once.
        if not valid and now - agent.seen > 1.0 then
            agents[key] = nil
        elseif valid then
            if freeze_enemies and not frozen[go] then
                go:call("set_TimeScale", 0.0)
                frozen[go] = true
            end
            local t = old[key]
            if not t then
                local status = agent.obj:get_field("<status>k__BackingField")
                local damage = status and status:get_field("<enemyDamageController>k__BackingField")
                if damage then
                    local name = go:call("get_Name") or ""
                    t = { key = key, go = go, transform = go:call("get_Transform"), damage = damage,
                        actions = status:get_field("<enemyActionController>k__BackingField"),
                        name = ENEMY_NAMES[name:match("^[eE]m(%d%d%d%d)")] or name }
                end
            end
            -- Enemies the game has put aside do not think and are not drawn.
            if t and go:call("get_Draw") and not t.damage:call("get_isDead") then
                if not t.head and not t.body then find_joints(t, t.actions) end
                list[#list + 1] = t
                still_active = still_active or t == aim_target
            end
        end
    end
    targets = list
    if not still_active then aim_target = nil end
end

local function is_alive(t)
    return t.go:call("get_Valid") and not t.damage:call("get_isDead")
end

local function target_points(t)
    local root = t.transform:call("get_Position")
    local head = t.head and t.head:call("get_Position")
    local body = t.body and t.body:call("get_Position")
    local fallback = Vector3f.new(root.x, root.y + 1.0, root.z)
    return head or body or fallback, body or head or fallback, root
end

-- Position and axes of the camera. Cameras look along their negative Z axis.
local function camera_pose()
    local camera = sdk.get_primary_camera()
    if not camera then return nil end
    local m = camera:call("get_WorldMatrix")
    return Vector3f.new(m[3].x, m[3].y, m[3].z), Vector3f.new(-m[2].x, -m[2].y, -m[2].z), camera
end

-- The engine does not check the object behind a hit: when it was just destroyed, its address leads
-- nowhere and REFramework raises "is not a managed object". Such a hit counts as nothing there.
-- Any other error is passed on, see targeting().
local function hit_object(index)
    local ok, hit, root = pcall(function()
        local collidable = cast_result:call("getContactCollidable", index)
        local go = collidable and collidable:call("get_GameObject")
        if not go or not go:call("get_Valid") then return nil end
        local transform = go:call("get_Transform")
        return go, transform and transform:call("get_Root")
    end)
    if ok then return hit, root end
    if not tostring(hit):find("is not a managed object", 1, true) then error(hit, 0) end
    return nil
end

-- A ray like the ones of the game's aim assist.
-- Calls visit(object, its root transform, index) for everything the ray hits except the
-- player, nearest first, until it returns something other than nil.
local function cast(from, to, filter, visit)
    cast_query:call("set_FilterInfo", filter)
    cast_query:call("setRay(via.vec3, via.vec3)", from, to)
    cast_result:call("clear")
    cast_ray:call(nil, cast_query, cast_result)
    local own = player.go:call("get_Transform")
    for i = 0, math.min(cast_result:call("get_NumContactPoints"), 16) - 1 do
        local hit, root = hit_object(i)
        if hit and hit ~= player.go and root ~= own then
            local result = visit(hit, root, i)
            if result ~= nil then return result end
        end
    end
    return nil
end

local function prepare_cast()
    if cast_ray then return end
    bullet_filter = static_value("app.Collision.CollisionSystem.Filter", "EffectCheckBullet")
    damage_filter = static_value("app.Collision.CollisionSystem.Filter", "DamageCheckDefault")
    cast_result = sdk.create_instance("via.physics.CastRayResult"):add_ref()
    cast_query = sdk.create_instance("via.physics.CastRayQuery"):add_ref()
    cast_query:call("clearOptions")
    cast_query:call("enableAllHits")
    cast_query:call("enableNearSort")
    cast_ray = sdk.find_type_definition("via.physics.System")
        :get_method("castRay(via.physics.CastRayQuery, via.physics.CastRayResult)")
end

local function can_see(from, to, t)
    prepare_cast()
    -- The first thing that is not the player decides.
    return cast(from, to, bullet_filter, function(hit, root)
        return hit == t.go or root == t.transform
    end) ~= false
end

-- Rays are not free, so each enemy is checked ten times a second.
local function update_visible(t, from, to)
    local now = os.clock()
    if t.visible == nil or now >= t.next_check then
        t.visible = can_see(from, to, t)
        t.next_check = now + 0.1
    end
    return t.visible
end

local function wrap_degrees(a) return (a + 180.0) % 360.0 - 180.0 end

-- Turn needed to look from the camera at a point, in degrees: yaw (left is positive),
-- pitch (up is positive) and the angle between the point and the crosshair.
local function angles_to(from, forward, to)
    local x, y, z = to.x - from.x, to.y - from.y, to.z - from.z
    local length = math.sqrt(x * x + y * y + z * z)
    if length < 0.01 then return nil end
    x, y, z = x / length, y / length, z / length
    local function clamp(v) return math.max(-1.0, math.min(1.0, v)) end
    local yaw = math.deg(math.atan(-x, -z) - math.atan(-forward.x, -forward.z))
    local pitch = math.deg(math.asin(clamp(y)) - math.asin(clamp(forward.y)))
    local off = math.deg(math.acos(clamp(x * forward.x + y * forward.y + z * forward.z)))
    return wrap_degrees(yaw), pitch, off
end

-- Scripted events, or the game moving the camera itself.
local function in_cutscene()
    if try_call(player.status, "get_isEventActionActive") or try_call(player.status, "get_isGameEventActive") then
        return true
    end
    -- app.PlayerCamera.CameraTypeEnum: FullAnimation, InterpRotation2FullAnim
    local kind = player.camera and player.camera:get_field("CameraType")
    return kind == 6 or kind == 7
end

-- Sets what app.VideoControl sets itself when the player confirms its skip prompt.
function story.skip_movies()
    local scene, skipped = current_scene(), false
    local found = scene and scene:call("findComponents(System.Type)", sdk.typeof("app.VideoControl"))
    for _, c in ipairs(found and found:get_elements() or {}) do
        -- Without these it is a screen in the world. VideoType 1 is the title movie, state 2 is Playing.
        local story_movie = c:get_field("IsFullControl") or c:get_field("IsCutinCancel") or c:get_field("IsOneButtonCancel")
        if story_movie and c:get_field("VideoType") ~= 1 and c:call("getMovieState") == 2 then
            c:set_field("IsMovieCancel", true)
            skipped = true
        end
    end
    return skipped
end

-- Sounds do not go by the time scale. The game object and all below it, for story.hush.
function story.add_actor(go)
    local actors = story.fast.actors
    if not go or actors[go:get_address()] or not go:call("get_Valid") then return end
    actors[go:get_address()] = go
    local child, left = go:call("get_Transform"):call("get_Child"), 100
    while child and left > 0 do
        story.add_actor(child:call("get_GameObject"))
        child, left = child:call("get_Next"), left - 1
    end
end

-- Ends the subtitles with their voices, and the sounds of everything that takes part in the scene.
-- WwiseManager.stopAll() without an object would end the music and the room's own sounds for good.
function story.hush()
    local messages, scene = singleton("app.MessageSystem"), current_scene()
    if messages then messages:call("requestEndAllMessage") end
    if player then story.add_actor(player.go) end
    local running = scene and scene:call("findComponents(System.Type)", sdk.typeof("app.GameEventController"))
    for _, c in ipairs(running and running:get_elements() or {}) do
        local setting = c:call("get_eventSetting")
        if setting then
            story.add_actor(setting:call("get_GameObject"))
            story.add_actor(setting:call("get_rootObject"))
            each(setting:get_field("EventActions"), function(action)
                story.add_actor(action:call("get_GameObject"))
                story.add_actor(action:call("get_actionTargetObj"))
            end)
        end
    end
    local stop = sdk.find_type_definition("via.wwise.WwiseManager"):get_method("stopAll(via.GameObject, via.GameObject, "
        .. "System.Single, via.wwise.EvaluatesEstimatedDurationType, System.Boolean, System.Single)")
    for _, go in pairs(story.fast.actors) do
        if go:call("get_Valid") then stop:call(nil, go, go, 0.0, 0, false, 0.0) end
    end
end

function story.mute(on)
    sdk.find_type_definition("via.wwise.WwiseManager"):get_method("set_MuteDialog"):call(nil, on)
end

function story.stop(message)
    if not story.fast then return end
    guarded("cutscene sound", story.hush)
    story.fast = nil
    guarded("cutscene sound", story.mute, false)
    last_message = message
end

-- Scenes in the engine set flags, give items and start the next part from their animations. The game
-- looks for those between the last frame and this one, so big steps find them and a cut would not.
function story.skip()
    if story.fast then story.stop("Stopped skipping") return end
    local movie = story.skip_movies()
    if player and in_cutscene() then
        local now = os.clock()
        story.fast = { started = now, seen = now, running = true, actors = {}, next_pulse = 0 }
        guarded("cutscene sound", story.mute, true)
        last_message = "Skipping the cutscene"
    else
        last_message = movie and "Movie skipped" or "No cutscene is playing"
    end
end

function story.update()
    local fast = story.fast
    if not fast then return end
    local now = os.clock()
    -- Normal speed as soon as the player has control: enemies would be fast too.
    fast.running = player ~= nil and in_cutscene()
    if fast.running then fast.seen = now end
    -- Scenes made of several events have short gaps. The limit is for one that waits for the player.
    if now - fast.seen > 0.5 then story.stop("Cutscene skipped") return end
    if now - fast.started > 20 then story.stop("Stopped skipping: the scene does not end") return end
    if now >= fast.next_pulse then
        fast.next_pulse = now + 0.1
        story.skip_movies()
        guarded("cutscene sound", story.hush)
    end
end

function story.draw()
    if not story.fast then return end
    local screen = imgui.get_display_size()
    draw.filled_rect(0, 0, screen.x, screen.y, 0xFF000000)
    local text = lang.visual(tr("Skipping..."))
    draw.text(text, (screen.x - imgui.calc_text_size(text).x) * 0.5, screen.y * 0.5, 0xFFFFFFFF)
end

local function aim_at(t, from, forward, max_angle)
    if not is_alive(t) then return nil end
    local head, body = target_points(t)
    local at_body = cfg.aim_point == 2
    local point = at_body and body or head
    local yaw, pitch, off = angles_to(from, forward, point)
    if cfg.aim_point == 3 then
        local yaw2, pitch2, off2 = angles_to(from, forward, body)
        if off2 and (not off or off2 < off) then
            at_body, point, yaw, pitch, off = true, body, yaw2, pitch2, off2
        end
    end
    if not off or off > max_angle then return nil end
    if cfg.aim_visible and not update_visible(t, from, point) then return nil end
    return { yaw = yaw, pitch = pitch, off = off, body = at_body }
end

function silent.reacts(go)
    for _, c in ipairs(go:call("get_Components"):get_elements()) do
        if is_a(c, "app.Collision.HitController") then return true end
    end
    return false
end

-- Whether the crosshair is on something other than an enemy that can be shot, such as a gas
-- cylinder, a bomb or a crate. Checked ten times a second, like the enemies.
silent.on_object, silent.next_check = false, 0
function silent.object_under_crosshair(from, forward)
    local now = os.clock()
    if now < silent.next_check then return silent.on_object end
    silent.next_check = now + 0.1
    prepare_cast()
    local to = Vector3f.new(from.x + forward.x * 100.0, from.y + forward.y * 100.0, from.z + forward.z * 100.0)
    local point, object
    cast(from, to, damage_filter, function(hit, root, i)
        for _, agent in pairs(agents) do
            if agent.enemy and agent.go and agent.go:call("get_Valid")
                and (hit == agent.go or root == agent.go:call("get_Transform")) then
                -- A living enemy in front counts as the target, a dead one is looked past.
                for _, t in ipairs(targets) do
                    if t.go == agent.go and is_alive(t) then return false end
                end
                return nil
            end
        end
        local root_go = root and root:call("get_GameObject")
        if not silent.reacts(hit) and not (root_go and root_go ~= hit and silent.reacts(root_go)) then return nil end
        point = cast_result:call("getContactPoint", i):get_field("Position")
        object = { go = hit, transform = root }
        return true
    end)
    silent.on_object = object ~= nil and can_see(from, point, object)
    return silent.on_object
end

-- lateUpdate adds these two fields, in degrees, to the player's own camera input and
-- then clears them, so the game's limits and state stay correct. They are assigned, not
-- added to, because nothing clears them while the game is paused. Negative is up: recoil
-- goes through addVerticalRotation, which subtracts.
local function update_aimbot()
    local now = os.clock()
    local dt = math.min(now - last_aim, 0.1)
    last_aim = now
    silent.aim = nil
    local view_camera = cfg.aimbot and player and player.camera
    if not view_camera or (not cfg.aim_always and not view_camera:call("get_isGunAim"))
        or in_cutscene() then
        aim_target = nil
        return
    end
    local from, forward = camera_pose()
    if not from then return end

    -- Stay on the current enemy until it dies, hides or leaves the area. With silent aim the
    -- player chooses, so it is always the one nearest to the crosshair.
    local aim = aim_target and not cfg.aim_silent and aim_at(aim_target, from, forward, cfg.aim_fov * 1.25)
    if not aim then
        aim_target = nil
        for _, t in ipairs(targets) do
            local found = aim_at(t, from, forward, cfg.aim_fov)
            if found and (not aim or found.off < aim.off) then aim, aim_target = found, t end
        end
    end
    if not aim then return end
    if cfg.aim_silent then
        if silent.object_under_crosshair(from, forward) then aim_target, silent.aim = nil, false return end
        silent.aim = { target = aim_target, body = aim.body }
        return
    end
    local share = cfg.aim_smooth <= 0 and 1.0 or 1.0 - math.exp(-dt * 30.0 / cfg.aim_smooth)
    view_camera:set_field("AdditionalHorizontalRotation", aim.yaw * share)
    view_camera:set_field("AdditionalVerticalRotation", -aim.pitch * share)
end

-- The living enemy under the crosshair, found like PlayerCamera.checkAimAtEnemy does: the
-- bullet filter only stops at the world, enemies' hit areas need the damage filter.
local function enemy_under_crosshair()
    local from, forward = camera_pose()
    if not from then return nil end
    prepare_cast()
    local to = Vector3f.new(from.x + forward.x * 100.0, from.y + forward.y * 100.0, from.z + forward.z * 100.0)
    local point
    local target = cast(from, to, damage_filter, function(hit, root, i)
        for _, t in ipairs(targets) do
            if (hit == t.go or root == t.transform) and is_alive(t) then
                point = cast_result:call("getContactPoint", i):get_field("Position")
                return t
            end
        end
    end)
    return target and can_see(from, point, target) and target or nil
end

-- Whether a shot fired now would hit an enemy. Silent aim may have a target behind a wall, when
-- "Only visible" is off: that one is not worth the ammo.
function silent.would_hit()
    if silent.aim == false then return false end
    if silent.aim and is_alive(silent.aim.target) then
        local from = camera_pose()
        local head, body = target_points(silent.aim.target)
        if from and update_visible(silent.aim.target, from, silent.aim.body and body or head) then return true end
    end
    return enemy_under_crosshair() ~= nil
end

-- Decides whether the fire button counts as pressed this frame; the hook below does the
-- pressing. The button is let go between shots, for the guns that need that.
local function update_triggerbot()
    local old = trigger
    trigger = nil
    if not cfg.triggerbot or not player or not player.camera then return end
    local aiming = player.camera:call("get_isGunAim")
    if (not aiming and not cfg.trigger_always) or in_cutscene() then return end
    -- An empty gun would only click. Without a gun, the button would swing the knife.
    local gun = current_gun()
    if not gun or (gun:call("get_loadNum") < 1 and not gun:call("get_isLoadNumInfinity")) then return end
    if not silent.would_hit() then return end
    local now = os.clock()
    if not old then
        trigger = { pressed = true, since = now }
    elseif now - old.since >= 0.05 then
        trigger = { pressed = not old.pressed, since = now }
    else
        trigger = old
    end
end

for _, command in ipairs({ "checkAttackRightCommand", "checkAttackRightOnCommand" }) do
    hook("app.PlayerGun", command, nil, function(ret)
        if trigger and trigger.pressed then return TRUE end
        return ret
    end)
end

local function update_visibility()
    if not cfg.esp or not player then return end
    local from = camera_pose()
    if not from then return end
    for _, t in ipairs(targets) do
        if is_alive(t) then
            local head, body, root = target_points(t)
            local x, y, z = root.x - from.x, root.y - from.y, root.z - from.z
            if x * x + y * y + z * z <= cfg.esp_distance * cfg.esp_distance then
                update_visible(t, from, cfg.aim_point == 2 and body or head)
            end
        end
    end
end

local function update_esp()
    if not player or not (cfg.esp or (cfg.aimbot and cfg.aim_circle)) or in_cutscene() then
        esp_view = nil
        return
    end
    local from, _, camera = camera_pose()
    if not from then esp_view = nil return end
    local v = { fov = camera:call("get_FOV"), enemies = {} }
    for _, t in ipairs(cfg.esp and targets or {}) do
        if is_alive(t) then
            local head, _, root = target_points(t)
            local x, y, z = root.x - from.x, root.y - from.y, root.z - from.z
            local distance = math.sqrt(x * x + y * y + z * z)
            if distance <= cfg.esp_distance then
                v.enemies[#v.enemies + 1] = {
                    -- At least 0.6 m tall, for anything lying down or on all fours.
                    top = Vector3f.new(root.x, math.max(head.y + 0.2, root.y + 0.6), root.z),
                    bottom = root,
                    name = t.name,
                    distance = distance,
                    health = t.damage:call("get_health"),
                    max_health = t.damage:call("get_maxHealth"),
                    visible = t.visible,
                    aimed = t == aim_target,
                }
            end
        end
    end
    esp_view = v
end

-- Traps for the ESP. Nothing in the game lists them, so the scene is searched for one kind every
-- tenth of a second. core: the field with the hit controller of the part that explodes.
local traps = { found = {}, kind = 0, next_search = 0 }

function traps.fsm_spent(tracker)
    return function(c)
        local fsm = c:get_field(tracker)
        local state = fsm and fsm:call("getCurrentStateName") or ""
        return state:find("Explosion") ~= nil or state:find("Broken") ~= nil
    end
end

-- Oil cans and the crates that explode are the same component.
function traps.crate_spent(type_field)
    return function(c) return c:get_field(type_field) ~= 1 or c:get_field("IsExplosion") end
end

function traps.gas_spent(c) return c:get_field("BombRno") >= 3 end -- Exploded, End

traps.kinds = {
    { "app.WireTrap", "Tripwire", traps.fsm_spent("FsmStateTracker"), core = "CoreHitController" },
    { "app.WireTrapIMD", "Tripwire", traps.fsm_spent("FsmStateTracker"), core = "CoreHitController" },
    { "app.CH9WireTrap", "Tripwire", traps.fsm_spent("_FsmStateTracker"), core = "_CoreHitController" },
    { "app.Oilcan", "Trapped crate", traps.crate_spent("OilcanType") },
    { "app.CH8Oilcan2", "Trapped crate", traps.crate_spent("OilcanType") },
    { "app.CH9Bomb", "Trapped crate", traps.crate_spent("BombType") },
    { "app.BombBoxControlIMD", "Trapped crate", function(c)
        local can = c:get_field("MyOilcan")
        -- With the crate type it is already in the list above.
        return c:get_field("IsUsed") or (can and (can:get_field("OilcanType") == 1 or can:get_field("IsExplosion")))
    end },
    { "app.GasBomb", "Gas trap", traps.gas_spent },
    { "app.CH8GasBomb", "Gas trap", traps.gas_spent },
    { "app.CH9GasBomb", "Gas trap", traps.fsm_spent("_FsmStateTracker") },
    { "app.CH8InfraredTrap", "Laser trap", function(c) -- CoreState.Wait, WireState.Disable
        return c:get_field("coreState") ~= 0 or c:get_field("wireState") == 2
    end, core = "CoreHitController" },
    { "app.CH8Gunturret", "Turret", function(c) return c:get_field("IsBroken") end },
    { "app.CH9MoldTrap", "Mold trap", function() return false end },
}

function traps.wanted() return cfg.esp and cfg.esp_traps and player ~= nil end

function traps.search()
    if not traps.wanted() then traps.found = {} return end
    local now = os.clock()
    if now < traps.next_search then return end
    traps.next_search = now + 0.1
    traps.kind = traps.kind % #traps.kinds + 1
    local kind, list = traps.kinds[traps.kind], {}
    traps.found[traps.kind] = list -- also when the search fails
    local scene = current_scene()
    local found = scene and scene:call("findComponents(System.Type)", sdk.typeof(kind[1]))
    for _, c in ipairs(found and found:get_elements() or {}) do
        local go = c:call("get_GameObject")
        local core = kind.core and c:get_field(kind.core)
        local core_go = core and core:call("get_GameObject") or go
        if go then list[#list + 1] = { obj = c, go = go, core = core_go, transform = core_go:call("get_Transform") } end
    end
end

function traps.update()
    traps.view = nil
    if not traps.wanted() or in_cutscene() then return end
    local from = camera_pose()
    if not from then return end
    local view = {}
    for i, list in pairs(traps.found) do
        local kind = traps.kinds[i]
        for _, t in ipairs(list) do
            -- The game switches objects off that are used up or not there yet.
            if t.go:call("get_Valid") and t.core:call("get_Valid") and (t.go:call("get_Draw") or t.go:call("get_Update"))
                and not kind[3](t.obj) then
                local p = t.transform:call("get_Position")
                local x, y, z = p.x - from.x, p.y - from.y, p.z - from.z
                local distance = math.sqrt(x * x + y * y + z * z)
                if distance <= cfg.esp_distance then
                    view[#view + 1] = { at = p, top = Vector3f.new(p.x, p.y + 0.3, p.z), name = kind[2], distance = distance }
                end
            end
        end
    end
    traps.view = view
end

function traps.draw()
    local screen, color = imgui.get_display_size(), 0xFF20A0FF -- orange
    for _, t in ipairs(traps.view or {}) do
        local at, top = draw.world_to_screen(t.at), draw.world_to_screen(t.top)
        if at and top then
            local half = math.max(math.abs(at.y - top.y) * 0.5, 4.0)
            if cfg.esp_box then draw.outline_rect(at.x - half, at.y - half, half * 2, half * 2, color) end
            if cfg.esp_line then draw.line(screen.x * 0.5, screen.y, at.x, at.y, color) end
            if cfg.esp_name then draw.text(lang.visual(string.format("%s  %.0f m", tr(t.name), t.distance)), at.x - half, at.y + half + 2, color) end
        end
    end
end

local WHITE, BLACK = 0xFFFFFFFF, 0xC0000000 -- colours are 0xAABBGGRR
local VISIBLE, HIDDEN, AIMED = 0xFF40FF40, 0xFF4060FF, 0xFF00FFFF

local function draw_enemy(e, screen)
    local top, bottom = draw.world_to_screen(e.top), draw.world_to_screen(e.bottom)
    if not top or not bottom then return end -- behind the camera
    local height = math.max(bottom.y - top.y, 4.0)
    local width = height * 0.5
    local left = (top.x + bottom.x - width) * 0.5
    local color = e.aimed and AIMED or e.visible and VISIBLE or HIDDEN
    if cfg.esp_box then draw.outline_rect(left, top.y, width, height, color) end
    if cfg.esp_line then draw.line(screen.x * 0.5, screen.y, bottom.x, bottom.y, color) end
    if cfg.esp_health and e.max_health > 0 then
        local share = math.max(0.0, math.min(1.0, e.health / e.max_health))
        draw.filled_rect(left - 7, top.y, 4, height, BLACK)
        draw.filled_rect(left - 7, top.y + height * (1.0 - share), 4, height * share, VISIBLE)
    end
    local label = {}
    if cfg.esp_name then label[1] = string.format("%s  %.0f m", tr(e.name), e.distance) end
    if cfg.esp_health then label[#label + 1] = string.format("%.0f / %.0f", e.health, e.max_health) end
    if #label > 0 then draw.text(lang.visual(table.concat(label, "  ")), left, bottom.y + 2, WHITE) end
end

local function draw_esp()
    local v = esp_view
    if not v then return end
    local screen = imgui.get_display_size()
    for _, e in ipairs(v.enemies) do draw_enemy(e, screen) end
    if cfg.aimbot and cfg.aim_circle and v.fov and v.fov > 0 then
        local radius = math.tan(math.rad(cfg.aim_fov)) / math.tan(math.rad(v.fov * 0.5)) * screen.y * 0.5
        draw.outline_circle(screen.x * 0.5, screen.y * 0.5, radius, 0x80FFFFFF, 64)
    end
end

-- Whether the game would show its own crosshair now.
function crosshair.is_showing()
    if not crosshair.is_custom() then return false end
    local gui, controller = crosshair.gui()
    if not gui or not gui:call("get_IsOpen") or not gui:call("isShow") then return false end
    local state = controller:get_field("ReticleState")
    -- 0: Hide. 1: NoHold, only shown with the game's option for it (ReticleDisplay.AlwaysDisplay).
    if state == 0 or (state == 1 and gui:get_field("ReticleDisplay") ~= 0) then return false end
    local menus = singleton("app.MenuManager")
    if menus and (menus:call("isOpenInventoryMenu") or menus:call("isOpenItemBoxMenu") or menus:call("isOpenPauseMenu")) then
        return false
    end
    crosshair.gun_down = state == 1
    return not in_cutscene()
end

-- The gap follows aiming and firing like the game's crosshairs do.
function crosshair.update_custom()
    local c, now = crosshair, os.clock()
    c.showing = false -- also when the next line fails
    c.showing = c.is_showing()
    local wide = cfg.crosshair_look == 3 or (cfg.crosshair_look == 1 and (c.gun_down or c.steady ~= "notifyHold"))
    local wanted = wide and cfg.crosshair_spread or 0.0
    c.spread = (c.spread or 0.0) + (wanted - (c.spread or 0.0)) * math.min(1.0, (now - (c.spread_time or 0)) * 15.0)
    c.spread_time = now
    c.kick = cfg.crosshair_kick * math.max(0.0, 1.0 - (now - (c.fired or -1.0)) / 0.15)
end

function crosshair.draw_custom()
    local c, screen = crosshair, imgui.get_display_size()
    local x, y, scale = screen.x * 0.5, screen.y * 0.5, screen.y / 1080.0
    local r, g, b = 1.0, 1.0, 1.0
    if cfg.crosshair_rave then r, g, b = math.random(), math.random(), math.random()
    elseif cfg.crosshair_color then r, g, b = cfg.crosshair_r, cfg.crosshair_g, cfg.crosshair_b end
    local function byte(v) return math.floor(math.max(0.0, math.min(1.0, v)) * 255.0 + 0.5) end
    local color = 0xFF000000 | byte(b) << 16 | byte(g) << 8 | byte(r)
    local thick = math.max(1.0, cfg.crosshair_thickness * scale)
    local gap = (cfg.crosshair_gap + (c.spread or 0.0) + (c.kick or 0.0)) * scale
    local across, down = cfg.crosshair_length_x * scale, cfg.crosshair_length_y * scale
    local lines = {}
    if across > 0 then
        lines[1] = { x - gap - across, y - thick * 0.5, across, thick }
        lines[2] = { x + gap, y - thick * 0.5, across, thick }
    end
    if down > 0 then
        lines[#lines + 1] = { x - thick * 0.5, y + gap, thick, down }
        if not cfg.crosshair_no_top then lines[#lines + 1] = { x - thick * 0.5, y - gap - down, thick, down } end
    end
    local dot, circle = cfg.crosshair_dot * scale * 0.5, cfg.crosshair_circle * scale
    -- The outline is the same shape, larger and black, below everything else.
    local function shapes(edge, shade)
        if circle > 0 then
            -- There is no thickness for circles, so this is several, half a pixel apart.
            for i = 0, math.ceil((thick + 2 * edge) * 2) do
                local radius = circle + (c.spread or 0.0) * scale - thick * 0.5 - edge + i * 0.5
                if radius > 0 then draw.outline_circle(x, y, radius, shade, 64) end
            end
        end
        for _, l in ipairs(lines) do
            draw.filled_rect(l[1] - edge, l[2] - edge, l[3] + 2 * edge, l[4] + 2 * edge, shade)
        end
        if dot > 0 then draw.filled_circle(x, y, dot + edge, shade, 32) end
    end
    local outline = cfg.crosshair_outline * scale
    if outline > 0 then shapes(outline, 0xFF000000) end
    shapes(0.0, color)
end

-- An error that is not a Lua error was raised inside the engine, which may be left in a bad
-- state. Repeating it every frame can crash the game, so stop at the first one.
local targeting_stopped, failures = false, {}

-- Errors from REFramework do not say where they happened, so add the line of the script.
local function with_line(err)
    err = tostring(err)
    if err:find("%.lua:%d+:") then return err end
    for level = 2, 20 do
        local info = debug.getinfo(level, "l")
        if not info then break end
        if info.currentline > 0 then return err .. " (line " .. info.currentline .. ")" end
    end
    return err
end

local function targeting(what, fn)
    if targeting_stopped then return end
    local ok, err = xpcall(fn, with_line)
    if ok then failures[what] = 0 return end
    failures[what] = (failures[what] or 0) + 1
    last_error = what .. ": " .. tostring(err)
    log.error("[re7_trainer] " .. last_error)
    if failures[what] >= 10 or tostring(err):find("(...)", 1, true) then
        targeting_stopped, targets, aim_target, esp_view, trigger = true, {}, nil, nil, nil
        silent.aim = nil
        log.error("[re7_trainer] ESP, aimbot and triggerbot stopped")
    end
end

-- Silent aim: the shot keeps its start (the camera, or near the muzzle for blasters) and gets another
-- direction. The game passes the ray by address, so it is given the address of a changed copy.
function silent.redirect(args)
    if not silent.aim then return end
    targeting("silent aim", function()
        if not player_gun(args) or not is_alive(silent.aim.target) then return end
        local head, body = target_points(silent.aim.target)
        local to = silent.aim.body and body or head
        local ray = sdk.to_valuetype(args[3], "via.Ray") -- from at 0, dir at 0x10
        local x, y, z = to.x - ray:read_float(0), to.y - ray:read_float(4), to.z - ray:read_float(8)
        local length = math.sqrt(x * x + y * y + z * z)
        if length < 0.01 then return end
        ray:write_float(0x10, x / length)
        ray:write_float(0x14, y / length)
        ray:write_float(0x18, z / length)
        thread.get_hook_storage().ray = ray -- the game reads it after this hook
        args[3] = sdk.to_ptr(ray:address())
    end)
end

-- Taken after the animations, so the boxes sit on this frame's pose.
re.on_application_entry("BeginRendering", function() targeting("esp", update_esp) end)
re.on_frame(function() targeting("esp drawing", function() lang.with_font(draw_esp) end) end)
re.on_frame(function() guarded("skip drawing", lang.with_font, story.draw) end)
re.on_application_entry("BeginRendering", function() guarded("traps", traps.update) end)
re.on_frame(function() guarded("trap drawing", lang.with_font, traps.draw) end)

re.on_pre_application_entry("UpdateBehavior", function()
    update_held_arm()
    guarded("player", resolve_player)
    guarded("skip cutscene", story.update)
    guarded("player options", update_player)
    guarded("flashlight", update_light)
    guarded("dlc", update_dlc)

    local now = os.clock()
    if now >= next_slow_tick then
        next_slow_tick = now + 0.25
        guarded("language", lang.update)
        guarded("item vision", update_vision)
        guarded("highlight", update_highlight)
        targeting("targets", refresh_targets)
        if reframework:is_drawing_ui() then guarded("view", refresh_view) end
    end

    targeting("aimbot", update_aimbot)
    targeting("triggerbot", update_triggerbot)
    targeting("visibility", update_visibility)
    guarded("trap search", traps.search)
    guarded("crosshair", crosshair.update)
    guarded("custom crosshair", crosshair.update_custom)

    if #jobs > 0 then
        local pending = jobs
        jobs = {}
        for _, job in ipairs(pending) do guarded("action", job) end
        next_slow_tick = 0
    end
end)

re.on_script_reset(function()
    pcall(story.stop)
    let_go()
    pcall(unfreeze_all)
    pcall(restore_highlight)
    pcall(restore_light)
    pcall(reset_guns)
    pcall(crosshair.reset)
    for id in pairs(overrides) do release(id) end
    if vision_on then
        pcall(function() singleton("app.GameManager"):call("megusuriEndRequest", false) end)
    end
    if game_speed_applied then
        pcall(function() current_scene():call("set_TimeScale", 1.0) end)
    end
end)

---------------------------------------------------------------- hotkeys
local ACTIONS = {
    { "god_mode",       "God mode" },
    { "infinite_clip",  "No reload" },
    { "infinite_items", "Unlimited items" },
    { "one_hit_kill",   "One-hit kills" },
    { "ai_off",         "Enemy AI off" },
    { "freeze_enemies", "Freeze enemies", function()
        freeze_enemies = not freeze_enemies
        last_message = tr("Freeze enemies") .. ": " .. tr(freeze_enemies and "ON" or "OFF")
    end },
    { "heal",           "Heal",          function() queue(heal) end },
    { "save_pos",       "Save position", function() queue(save_position) end },
    { "load_pos",       "Load position", function() queue(load_position) end },
    { "undo_pos",       "Undo teleport", function() queue(undo_teleport) end },
    { "open_box",       "Open item box", function() queue(open_item_box) end },
    { "item_vision",    "Item vision" },
    { "esp",            "ESP" },
    { "aimbot",         "Aimbot" },
    { "triggerbot",     "Triggerbot" },
}

local held, rebinding = {}, nil

local function key_name(vk)
    if vk >= 0x60 and vk <= 0x69 then return "Numpad " .. (vk - 0x60) end
    local pad = { [0x6A] = "*", [0x6B] = "+", [0x6D] = "-", [0x6E] = ".", [0x6F] = "/" }
    if pad[vk] then return "Numpad " .. pad[vk] end
    if vk >= 0x70 and vk <= 0x87 then return "F" .. (vk - 0x6F) end
    if (vk >= 0x30 and vk <= 0x39) or (vk >= 0x41 and vk <= 0x5A) then return string.char(vk) end
    return string.format("Key 0x%02X", vk)
end

re.on_frame(function()
    if rebinding then
        local vk = reframework:get_first_key_down()
        -- Mouse buttons are VK 1-6; the click on "Rebind" must not count.
        if vk and vk > 6 then
            if vk ~= 0x1B then cfg.keys[rebinding] = vk save_cfg() end -- Esc cancels
            held[vk] = true
            rebinding = nil
        end
        return
    end
    -- Sample each key once so two actions sharing a key both fire.
    local down, pressed = {}, {}
    for _, vk in pairs(cfg.keys) do
        if down[vk] == nil then
            down[vk] = reframework:is_key_down(vk)
            pressed[vk] = down[vk] and not held[vk]
        end
    end
    held = down
    if not cfg.hotkeys_enabled then return end
    for _, a in ipairs(ACTIONS) do
        if pressed[cfg.keys[a[1]]] then
            if a[3] then
                a[3]()
            else
                cfg[a[1]] = not cfg[a[1]]
                last_message = tr(a[2]) .. ": " .. tr(cfg[a[1]] and "ON" or "OFF")
                save_cfg()
            end
        end
    end
end)

---------------------------------------------------------------- UI toolkit
-- The bindings do not name imgui's colour slots. Only numbers below 33 are used: those are
-- the same in every REFramework build so far. Draw lists and font sizes are missing from the
-- stable release (1.5.9.1), where plain widgets are used instead.
-- Widgets look up their texts themselves. Only texts with values in them need tr().
local ui = { page = "Player", inset = 0, heights = {}, slides = {}, wraps = {}, columns = {}, title = "" }

local function rgb(hex, alpha) -- 0xRRGGBB to imgui's 0xAABBGGRR
    return (alpha or 255) << 24 | (hex & 0xFF) << 16 | (hex & 0xFF00) | hex >> 16
end

local COLOR = {
    text = rgb(0xEAE2D8), dim = rgb(0x9C908A), gold = rgb(0xD0AC6C), red = rgb(0xA8222F),
    bright = rgb(0xD2394A), green = rgb(0x74B56E), window = rgb(0x0F0C0D, 248), side = rgb(0x151112),
    card = rgb(0x1C1718), line = rgb(0x352A2C), off = rgb(0x3A3032), hover = rgb(0xFFFFFF, 10),
}

local STYLE_COLORS = {
    [0] = COLOR.text, [1] = COLOR.dim, [2] = COLOR.window, [3] = 0, [4] = rgb(0x1C1718, 252),
    [5] = COLOR.line, [7] = rgb(0x2A2224), [8] = rgb(0x382B2E), [9] = rgb(0x472F34),
    [14] = 0, [15] = rgb(0x43363A), [16] = rgb(0x5C464B), [17] = COLOR.red,
    [18] = COLOR.bright, [19] = COLOR.red, [20] = COLOR.bright,
    [21] = rgb(0x2F2527), [22] = rgb(0x5A2029), [23] = COLOR.red,
    [24] = rgb(0x3D1C22), [25] = rgb(0x5A2029), [26] = COLOR.red,
    [30] = rgb(0x43363A), [31] = COLOR.red, [32] = COLOR.bright,
}
local STYLE_VARS = {
    { "Alpha", 1.0 }, { "WindowPadding", 0, 0 }, { "WindowRounding", 0 }, { "WindowBorderSize", 1 },
    { "WindowMinSize", 600, 420 }, { "ChildRounding", 0 }, { "ChildBorderSize", 0 },
    { "PopupRounding", 4 }, { "FramePadding", 9, 5 }, { "FrameRounding", 4 }, { "FrameBorderSize", 0 },
    { "ItemSpacing", 8, 7 }, { "ItemInnerSpacing", 6, 5 }, { "ScrollbarSize", 9 },
    { "ScrollbarRounding", 5 }, { "GrabRounding", 3 }, { "GrabMinSize", 12 },
}

-- Runs fn, then always finish: anything left open in imgui breaks every other window.
function ui.scope(finish, fn, ...)
    local ok, err = pcall(fn, ...)
    finish()
    if not ok then error(err, 0) end
end

function ui.px(n) return math.floor(n * ui.scale + 0.5) end

function ui.styled(fn)
    local colors, vars = 0, 0
    ui.scope(function()
        imgui.pop_style_var(vars)
        imgui.pop_style_color(colors)
    end, function()
        for slot, color in pairs(STYLE_COLORS) do
            ui.push_color(slot, color)
            colors = colors + 1
        end
        for _, v in ipairs(STYLE_VARS) do
            local id = imgui.ImGuiStyleVar and imgui.ImGuiStyleVar[v[1]]
            if id then
                local scale = v[1] == "Alpha" and 1.0 or ui.scale
                imgui.push_style_var(id, v[3] and Vector2f.new(v[2] * scale, v[3] * scale) or v[2] * scale)
                vars = vars + 1
            end
        end
        fn()
    end)
end

-- As a signed number, because the binding reads the colour as a 32-bit int.
function ui.push_color(slot, color)
    imgui.push_style_color(slot, color >= 0x80000000 and color - 0x100000000 or color)
end

function ui.canvas() return imgui.get_window_draw_list and imgui.get_window_draw_list() end

function ui.font(size, fn, ...)
    if not imgui.push_font_size then return fn(...) end
    imgui.push_font_size(ui.px(size))
    ui.scope(imgui.pop_font_size, fn, ...)
end

function ui.child(id, width, height, fn)
    imgui.begin_child_window(id, { width, height }, false, 0)
    ui.scope(imgui.end_child_window, fn)
end

-- Width left on the current line, inside the page's or card's margin.
function ui.avail()
    local bar = imgui.get_scroll_max_y() > 0 and ui.px(9) or 0
    return math.max(imgui.get_window_size().x - imgui.get_cursor_pos().x - ui.inset - bar, 40)
end

-- The parts of a word between which a line may break. Chinese and Japanese have no spaces: there it may break
-- after every character, but not before closing punctuation, nor after opening. Korean (EA to ED) has spaces.
function ui.parts(word)
    local parts, last = {}, nil
    if word:find("\u{200B}", 1, true) then -- Thai has no spaces: its texts mark where a line may end
        for part in (word .. "\u{200B}"):gmatch("(.-)\u{200B}") do
            if part ~= "" then parts[#parts + 1] = part end
        end
        return parts
    end
    if not word:find("[\xE3-\xE9\xEF]") then return { word } end
    for c in word:gmatch("[\0-\x7F\xC2-\xF4][\x80-\xBF]*") do
        local wide = c:byte() >= 0xE3 and c:byte() <= 0xE9 or c:byte() == 0xEF
        if last and ((wide or last.wide) and not ui.CLOSING[c] and not ui.OPENING[last.char]) then
            parts[#parts + 1] = c
        else
            parts[math.max(#parts, 1)] = (parts[#parts] or "") .. c
        end
        last = { char = c, wide = wide }
    end
    return parts
end

ui.CLOSING, ui.OPENING = {}, {}
for c in ("、 。 ， ！ ？ ： ； ） 」 』 》 】 ” ’ … — ％ · ー ・ っ ゃ ゅ ょ ッ ャ ュ ョ ァ ィ ゥ ェ ォ , . ! ? : ; ) %"):gmatch("[^ ]+") do ui.CLOSING[c] = true end
for c in ("（ 「 『 《 【 “ ‘ ("):gmatch("[^ ]+") do ui.OPENING[c] = true end

function ui.wrap(text, width)
    local key = string.format("%d|%d|%s", width, ui.size("A").y, text)
    local lines = ui.wraps[key]
    if lines then return lines end
    lines = {}
    local line
    for word in text:gmatch("[^ \t\r\n]+") do
        for i, part in ipairs(ui.parts(word)) do
            local longer = line and line .. (i == 1 and " " or "") .. part or part
            if line and ui.size(longer).x > width then
                lines[#lines + 1] = line
                line = part
            else
                line = longer
            end
        end
    end
    lines[#lines + 1] = line
    ui.wraps[key] = lines
    return lines
end

function ui.text(text, color) imgui.text_colored(lang.visual(text), color or COLOR.text) end

function ui.size(text) return imgui.calc_text_size(lang.visual(text)) end

function ui.paint(canvas, at, color, text) canvas:add_text(at, color, lang.visual(text)) end

-- How far to move a text to the right within width: Arabic starts there.
function ui.start(text, width) return lang.active == "ar" and math.max(0, width - ui.size(text).x) or 0 end

-- A line of text at the start of the line.
function ui.line(text, color)
    local shift = ui.start(text, ui.avail())
    if shift > 0 then
        local at = imgui.get_cursor_screen_pos()
        imgui.set_cursor_screen_pos({ at.x + shift, at.y })
    end
    ui.text(text, color)
end

function ui.note(text, color)
    for _, line in ipairs(ui.wrap(tr(text), ui.avail())) do ui.line(line, color or COLOR.dim) end
end

-- Runs fn(size) in the normal font size, or in the largest one in which text is not wider than width.
function ui.fit(text, width, fn, base)
    base = base or 16
    local needed = ui.size(text).x
    if needed <= width or width <= 0 then fn(base) return end
    local size = math.max(10, math.floor(base * width / needed))
    ui.font(size, fn, size)
end

-- Width for texts in front of widgets: the same for all in the card that ask for the same base, and wider than
-- it if one of them needs that. Later texts only count from the next frame on.
function ui.column(text, base)
    local key = table.concat({ lang.active, ui.title, base, ui.scale }, "|")
    ui.columns[key] = math.max(ui.columns[key] or base, ui.size(tr(text)).x + ui.px(12))
    return math.max(base, math.min(ui.columns[key], math.floor(ui.avail() * 0.5)))
end

-- Text in front of a framed widget, on the same line.
function ui.label(text, width, color)
    text = tr(text)
    local canvas, at = ui.canvas(), imgui.get_cursor_screen_pos()
    if canvas then
        ui.fit(text, width - ui.px(6), function(size)
            ui.paint(canvas, { at.x + ui.start(text, width - ui.px(10)), at.y + ui.px(5 + (16 - size) * 0.5) }, color or COLOR.text, text)
        end)
        imgui.set_cursor_screen_pos({ at.x + width, at.y })
    else
        ui.text(text, color)
        imgui.same_line()
    end
end

function ui.field(text, base, color) ui.label(text, ui.column(text, base), color) end

-- Text that takes the height of a framed widget and ends the line.
function ui.value(text, color)
    text = tr(text)
    if not ui.canvas() then ui.text(text, color) return end
    local at = imgui.get_cursor_screen_pos()
    ui.label(text, 0, color)
    local size = ui.size(text)
    imgui.item_size({ at.x, at.y }, { at.x + size.x, at.y + size.y + ui.px(10) })
end

function ui.card(title, fn)
    local canvas, at, width, pad = ui.canvas(), imgui.get_cursor_screen_pos(), ui.avail(), ui.px(14)
    local height = ui.heights[title] -- of the last frame: the background goes under the content
    if canvas and height then
        canvas:add_rect_filled({ at.x, at.y }, { at.x + width, at.y + height }, COLOR.card, ui.px(6), 0)
        canvas:add_rect({ at.x, at.y }, { at.x + width, at.y + height }, COLOR.line, ui.px(6), 0, 1.0)
    end
    local inset = ui.inset
    ui.inset, ui.title = inset + pad, title
    imgui.set_cursor_screen_pos({ at.x + pad, at.y + pad })
    imgui.begin_group()
    ui.scope(function()
        imgui.end_group()
        ui.inset = inset
        local bottom = imgui.get_cursor_screen_pos().y - ui.px(7) + pad
        ui.heights[title] = bottom - at.y
        imgui.set_cursor_screen_pos({ at.x, bottom + ui.px(5) })
        imgui.spacing()
    end, function()
        ui.line(tr(title), COLOR.gold)
        fn()
    end)
end

-- Returns changed, value, like imgui.checkbox. hotkey is a name in cfg.keys.
function ui.switch(label, value, tip, hotkey, width)
    local canvas = ui.canvas()
    tip = tip and tr(tip)
    if not canvas then
        local changed, v = imgui.checkbox(lang.label(label), value)
        if tip and imgui.is_item_hovered() then imgui.set_tooltip(lang.visual(tip)) end
        return changed, v
    end
    width = width or ui.avail()
    local at, track_w, track_h = imgui.get_cursor_screen_pos(), ui.px(34), ui.px(18)
    local right = at.x + width - track_w
    local cap = hotkey and cfg.hotkeys_enabled and cfg.keys[hotkey] and ui.key_cap(cfg.keys[hotkey])
    local cap_w, line_h, small_h = 0, ui.size("A").y, 0
    local lines = {}
    ui.font(14, function()
        small_h = ui.size("A").y
        if cap then cap_w = ui.size(cap).x + ui.px(12) end
        if tip then lines = ui.wrap(tip, width - track_w - cap_w - ui.px(24)) end
    end)
    local pad = ui.px(4)
    local height = math.max(line_h + #lines * (small_h + 1), track_h) + pad * 2
    local pressed = imgui.invisible_button(label, { width, height }, 8) -- 8: reachable by keyboard
    if imgui.is_item_hovered() then
        canvas:add_rect_filled({ at.x - ui.px(6), at.y }, { at.x + width + ui.px(6), at.y + height },
            COLOR.hover, ui.px(4), 0)
    end
    if pressed then value = not value end

    ui.fit(tr(label), width - track_w - cap_w - ui.px(cap and 20 or 8), function(size)
        ui.paint(canvas, { at.x + ui.start(tr(label), width - track_w - cap_w - ui.px(24)), at.y + pad + ui.px((16 - size) * 0.5) }, value and COLOR.text or rgb(0xC9BFB7), tr(label))
    end)
    local top = at.y + pad + math.max(0, (line_h - track_h) * 0.5)
    ui.font(14, function()
        for i, line in ipairs(lines) do
            ui.paint(canvas, { at.x + ui.start(line, width - track_w - cap_w - ui.px(24)), at.y + pad + line_h + 1 + (i - 1) * (small_h + 1) }, COLOR.dim, line)
        end
        if cap then
            local x = right - cap_w - ui.px(10)
            canvas:add_rect({ x, top }, { x + cap_w, top + track_h }, COLOR.off, ui.px(3), 0, 1.0)
            ui.paint(canvas, { x + ui.px(6), top + (track_h - small_h) * 0.5 }, COLOR.dim, cap)
        end
    end)

    local slide = ui.slides[label] or (value and 1.0 or 0.0)
    slide = slide + ((value and 1.0 or 0.0) - slide) * 0.3
    ui.slides[label] = slide
    canvas:add_rect_filled({ right, top }, { right + track_w, top + track_h },
        value and COLOR.red or COLOR.off, track_h * 0.5, 0)
    canvas:add_circle_filled({ right + track_h * 0.5 + (track_w - track_h) * slide, top + track_h * 0.5 },
        track_h * 0.5 - ui.px(3), value and COLOR.text or COLOR.dim, 24)
    return pressed, value
end

function ui.toggle(label, key, tip, width)
    local changed, v = ui.switch(label, cfg[key], tip, key, width)
    if changed then cfg[key] = v save_cfg() end
end

-- Toggles in two columns, or in one if a label is too long: { { label, key }, ... }
function ui.toggles(list)
    local gap = ui.px(28)
    local width = math.floor((ui.avail() - gap) * 0.5)
    local left = imgui.get_cursor_screen_pos().x
    for _, t in ipairs(list) do
        if ui.size(tr(t[1])).x > width - ui.px(42) then
            for _, row in ipairs(list) do ui.toggle(row[1], row[2]) end
            return
        end
    end
    for i, t in ipairs(list) do
        if i % 2 == 0 then
            imgui.same_line()
            imgui.set_cursor_screen_pos({ left + width + gap, imgui.get_cursor_screen_pos().y })
        end
        ui.toggle(t[1], t[2], nil, width)
    end
end

function ui.slider(label, key, lo, hi, format, neutral)
    ui.field(label, ui.px(140), neutral and cfg[key] ~= neutral and COLOR.gold or nil)
    local reset_w = math.max(ui.px(60), ui.size(tr("Reset")).x + ui.px(20))
    imgui.set_next_item_width(ui.avail() - (neutral and reset_w + ui.px(8) or 0))
    local changed, v = imgui.slider_float("##" .. key, cfg[key], lo, hi, lang.visual(tr(format)))
    if changed then cfg[key] = v save_cfg() end
    if neutral then
        imgui.same_line()
        if ui.button("Reset##" .. key) then cfg[key] = neutral save_cfg() end
    end
end

function ui.multiplier(label, key, lo, hi) ui.slider(label, key, lo, hi, "%.2fx", 1.0) end

-- As wide as the line, if without a width.
function ui.button(label, width)
    width = width or ui.avail()
    local height, pressed = ui.size("A").y + ui.px(10), false
    ui.fit(tr(label:match("^(.-)##") or label), width - ui.px(10), function()
        pressed = imgui.button(lang.label(label), { width, height })
    end)
    return pressed
end

-- Calls fn(i, width) for equally wide buttons that fill the line, or several lines if their texts need it.
function ui.grid(labels, fn)
    local avail, gap, widest = ui.avail(), ui.px(8), 0
    for _, l in ipairs(labels) do widest = math.max(widest, ui.size(tr(l:match("^(.-)##") or l)).x + ui.px(10)) end
    local per_line
    for lines = 1, #labels do
        per_line = math.ceil(#labels / lines)
        if (avail - gap * (per_line - 1)) / per_line >= widest then break end
    end
    for i = 1, #labels do
        local column = (i - 1) % per_line
        local here = math.min(per_line, #labels - (i - 1 - column))
        if column > 0 then imgui.same_line() end
        fn(i, math.floor((avail - gap * (here - 1)) / here))
    end
end

-- Buttons that queue their action: { { label, fn, tip }, ... }
function ui.buttons(list)
    local labels = {}
    for i, b in ipairs(list) do labels[i] = b[1] end
    ui.grid(labels, function(i, width)
        local b = list[i]
        if ui.button(b[1], width) then queue(b[2]) end
        if b[3] and imgui.is_item_hovered() then imgui.set_tooltip(lang.visual(tr(b[3]))) end
    end)
end

-- One of several, as buttons with the picked one in red: the bindings have no radio buttons.
function ui.choice(key, labels)
    ui.grid(labels, function(i, width)
        ui.push_color(21, cfg[key] == i and COLOR.red or rgb(0x2F2527))
        ui.scope(function() imgui.pop_style_color(1) end, function()
            if ui.button(labels[i] .. "##" .. key, width) then cfg[key] = i save_cfg() end
        end)
    end)
end

function ui.main_button(label, fn)
    ui.push_color(21, rgb(0x7A1C27))
    ui.scope(function() imgui.pop_style_color(1) end, ui.buttons, { { label, fn } })
end

function ui.amounts(label, value, id, amounts, fn)
    ui.field(label, ui.px(60), COLOR.dim)
    ui.label(value, ui.px(100))
    local list = {}
    for i, n in ipairs(amounts) do list[i] = { "+" .. n .. "##" .. id, function() fn(n) end } end
    ui.buttons(list)
end

function ui.combo(label, index, labels)
    ui.field(label, ui.px(90))
    imgui.set_next_item_width(ui.avail())
    local shown = {}
    for i, text in ipairs(labels) do shown[i] = lang.visual(tr(text)) end
    return imgui.combo("##" .. label, index, shown)
end

-- The game's own text about something, wrapped. "%" could be read as a format there.
function ui.tip(text)
    if text and imgui.is_item_hovered() then
        local lines = {}
        for i, line in ipairs(ui.wrap((text:gsub("%%", tr(" percent"))), ui.px(320))) do lines[i] = lang.visual(line) end
        imgui.set_tooltip(table.concat(lines, "\n"))
    end
end

-- A combo with a tooltip for each entry, which imgui.combo cannot do. entries: { { label, tip }, ... }
function ui.picker(label, index, entries)
    ui.field(label, ui.px(90))
    local width, id, picked = ui.avail(), "picker##" .. label, nil
    local canvas, at, text = ui.canvas(), imgui.get_cursor_screen_pos(), entries[index].label
    local line_h = ui.size("A").y
    -- As high as its entries, 7 is the space between them, and scrolling beyond 360.
    local height, list_h = line_h + ui.px(10), math.min(math.ceil(#entries * (line_h + ui.px(7))), ui.px(360))
    if canvas then -- drawn like a closed combo
        if imgui.invisible_button("##" .. label, { width, height }) then imgui.open_popup(id) end
        local hot, right = imgui.is_item_hovered(), at.x + width
        local mid_x, mid_y, r = right - height * 0.5, at.y + height * 0.5, line_h * 0.4
        canvas:add_rect_filled({ at.x, at.y }, { right, at.y + height }, STYLE_COLORS[hot and 8 or 7], ui.px(4), 0)
        canvas:add_rect_filled({ right - height, at.y }, { right, at.y + height }, STYLE_COLORS[hot and 22 or 21], ui.px(4), 0)
        ui.paint(canvas, { at.x + ui.px(9), at.y + ui.px(5) }, COLOR.text, text)
        canvas:add_triangle_filled({ mid_x - r, mid_y - r * 0.6 }, { mid_x + r, mid_y - r * 0.6 }, { mid_x, mid_y + r * 0.8 }, COLOR.text)
    elseif imgui.button(text .. "##" .. label, { width, height }) then
        imgui.open_popup(id)
    end
    ui.tip(entries[index].tip)
    -- Under the box, or above it where the screen ends. 8: only when it opens.
    local below = at.y + height + list_h < imgui.get_display_size().y
    imgui.set_next_window_pos({ at.x, below and at.y + height or math.max(0, at.y - list_h) }, 8)
    if not imgui.begin_popup(id) then return index end
    ui.scope(imgui.end_popup, function()
        imgui.begin_child_window(id, { width, list_h }, false, 0)
        ui.scope(imgui.end_child_window, function()
            for i, e in ipairs(entries) do
                if imgui.menu_item(lang.visual(e.label), "", i == index, true) then picked = i end
                ui.tip(e.tip)
            end
        end)
        if picked then imgui.close_current_popup() end
    end)
    return picked or index
end

function ui.key_cap(vk) return (key_name(vk):gsub("Numpad", "Num")) end

function ui.dot(color, text, width)
    text = tr(text)
    local canvas, at, size = ui.canvas(), imgui.get_cursor_screen_pos(), ui.size("A").y
    if canvas then
        canvas:add_circle_filled({ at.x + ui.px(5), at.y + size * 0.5 }, ui.px(4), color, 16)
        imgui.set_cursor_screen_pos({ at.x + ui.px(16), at.y })
        ui.fit(text, width or 0, function() ui.text(text, COLOR.dim) end)
    else
        ui.text(text, color)
    end
end

function ui.bar(at, width, height, share, color)
    local canvas = ui.canvas()
    share = math.max(0.0, math.min(1.0, share))
    canvas:add_rect_filled({ at.x, at.y }, { at.x + width, at.y + height }, COLOR.off, height * 0.5, 0)
    if width * share >= height then
        canvas:add_rect_filled({ at.x, at.y }, { at.x + width * share, at.y + height }, color, height * 0.5, 0)
    end
end

---------------------------------------------------------------- UI pages
function ui.slider_int(label, key, lo, hi)
    ui.field(label, ui.px(140))
    imgui.set_next_item_width(ui.avail())
    local changed, v = imgui.slider_int("##" .. key, cfg[key], lo, hi)
    if changed then cfg[key] = v save_cfg() end
end

local function page_player()
    ui.card("Survival", function()
        ui.toggle("God mode", "god_mode", "Every hit leaves you at full health. Scripted deaths still kill.")
        ui.toggle("Ignore hits", "no_hits", "Attacks do not register at all. May break scripted grabs.")
        ui.toggle("Always guard", "auto_guard", "Every hit counts as guarded.")
        ui.multiplier("Damage taken", "damage_taken", 0.0, 3.0)
        ui.main_button("Heal", heal)
        ui.buttons({ { "+250 max health", function() add_max_health(250.0) end } })
    end)
    ui.card("Permanent upgrades", function()
        if not view.upgrades then ui.note("Load a save first.") return end
        local any = false
        for i, u in ipairs(UPGRADES) do
            if view.upgrades[i] then
                any = true
                ui.field(u.name, ui.px(90))
                ui.value(view.upgrades[i])
                ui.buttons({ { "-1##" .. u.name, function() change_upgrade(u, -1) end },
                    { "+1##" .. u.name, function() change_upgrade(u, 1) end },
                    { "Max##" .. u.name, function() change_upgrade(u) end } })
            end
        end
        ui.note(any and "Kept in your save, like the items themselves. Changing Steroids removes added max health."
            or "None in this chapter.")
    end)
    ui.card("Movement", function()
        ui.multiplier("Move speed", "move_speed", 0.5, 5.0)
        ui.multiplier("Game speed", "game_speed", 0.1, 3.0)
        ui.toggle("Instant acceleration", "fast_accel")
        ui.toggle("Full speed backwards", "fast_back")
        ui.toggle("Lift restrictions", "no_forbid", "Run, crouch, guard and use weapons where the story forbids it.")
    end)
    ui.card("View", function()
        ui.toggle("No camera shake", "no_shake")
        ui.toggle("Custom flashlight", "light")
        if cfg.light then
            ui.multiplier("Brightness", "light_power", 0.1, 20.0)
            ui.slider("Red", "light_r", 0.0, 1.0, "%.2f")
            ui.slider("Green", "light_g", 0.0, 1.0, "%.2f")
            ui.slider("Blue", "light_b", 0.0, 1.0, "%.2f")
        end
    end)
end

local function page_combat()
    ui.card("Ammo", function()
        ui.toggle("No reload", "infinite_clip", "The clip never empties. Enemies' guns are not affected.")
        ui.toggle("Shots are free", "no_clip_usage", "Like the above, but the game does not mark the gun as infinite.")
        ui.toggle("Unlimited reserve ammo", "infinite_reserve")
        ui.toggle("Unlimited items", "infinite_items", "Ammo, medicine, bombs, lock picks, corrosive, tapes and materials are not used up.")
        if cfg.infinite_items then
            ui.toggle("Keep story keys too", "keep_keys", "Normally a key goes away when its lock is open. Kept ones take up room in the bag.")
        end
        ui.field(view.loaded and tr("Clip: %d / %d", view.loaded, view.capacity) or "No gun in hand", ui.px(140))
        ui.buttons({ { "Fill##clip", set_clip }, { "+10##clip", function() set_clip(10) end },
            { "+25##clip", function() set_clip(25) end }, { "+50##clip", function() set_clip(50) end } })
    end)
    ui.card("Handling", function()
        ui.toggle("No recoil", "no_recoil")
        ui.toggle("No spread", "no_spread")
        ui.toggle("Stronger aim assist", "aim_assist", "The game's own aim assist, over the whole screen. It may only work with a controller.")
        ui.multiplier("Reload speed", "reload_speed", 1.0, 35.0)
    end)
    ui.card("Crosshair", function()
        local changed, v = ui.combo("Crosshair", cfg.crosshair, crosshair.labels)
        if changed then cfg.crosshair = v save_cfg() end
        ui.choice("crosshair_look", crosshair.looks)
        if crosshair.is_custom() then
            ui.slider("Line width", "crosshair_length_x", 0.0, 100.0, "%.0f")
            ui.slider("Line height", "crosshair_length_y", 0.0, 100.0, "%.0f")
            ui.slider("Thickness", "crosshair_thickness", 1.0, 20.0, "%.1f")
            ui.slider("Gap", "crosshair_gap", 0.0, 100.0, "%.0f")
            ui.slider("Dot", "crosshair_dot", 0.0, 30.0, "%.1f")
            ui.slider("Circle", "crosshair_circle", 0.0, 150.0, "%.0f")
            ui.slider("Outline", "crosshair_outline", 0.0, 5.0, "%.1f")
            ui.slider("Wider unaimed", "crosshair_spread", 0.0, 100.0, "%.0f")
            ui.slider("Kick when firing", "crosshair_kick", 0.0, 50.0, "%.0f")
            ui.toggle("No top line", "crosshair_no_top")
            ui.note("Shown in the middle of the screen while this page is open. 0 leaves a part out.")
        else
            ui.toggle("Fixed size", "crosshair_fixed", "The crosshair stays this wide, also when moving or firing.")
            if cfg.crosshair_fixed then ui.slider("Size", "crosshair_size", 0.0, 1.0, "%.2f") end
            ui.multiplier("Width", "crosshair_width", 0.25, 4.0)
            ui.multiplier("Height", "crosshair_height", 0.25, 4.0)
            ui.note("The game's own crosshairs, by the gun they belong to. Pick Custom for thickness and more.")
        end
        ui.toggle("Custom color", "crosshair_color", "Replaces the crosshair color from the game's options.")
        if cfg.crosshair_color then
            ui.field("Color", ui.px(140))
            imgui.set_next_item_width(ui.avail())
            local picked, color = imgui.color_edit3("##crosshair_color", Vector3f.new(cfg.crosshair_r, cfg.crosshair_g, cfg.crosshair_b))
            if picked then
                cfg.crosshair_r, cfg.crosshair_g, cfg.crosshair_b = color.x, color.y, color.z
                save_cfg()
            end
        end
        ui.toggle("Rave mode", "crosshair_rave", "A random color every frame. Warning: this flashes very fast.")
    end)
    ui.card("Enemies", function()
        ui.toggle("One-hit kills", "one_hit_kill", "Bosses can get stuck when they skip a phase.")
        ui.multiplier("Damage dealt", "damage_dealt", 0.1, 100.0)
        ui.toggle("Enemy AI off", "ai_off", "They stop making decisions.")
        local changed, v = ui.switch("Freeze enemies", freeze_enemies, "Their time stands still.", "freeze_enemies")
        if changed then freeze_enemies = v end
    end)
end

-- In ui, because a function can have only 200 locals.
function ui.page_weapons()
    ui.card("Gun in hand", function()
        local gun = view.gun
        if not gun or not gun.MaxLoadNum then ui.note("No gun in hand.") return end
        for _, s in ipairs({ { "Clip size", "MaxLoadNum", 1, 500 }, { "Pellets", "DiffusionNum", 1, 50 } }) do
            ui.field(s[1], ui.px(140))
            imgui.set_next_item_width(ui.avail())
            local changed, v = imgui.slider_int("##" .. s[2], gun[s[2]], s[3], s[4])
            if changed then gun[s[2]] = v queue(function() tune_gun(s[2], v) end) end
        end
        ui.field("Range", ui.px(140))
        imgui.set_next_item_width(ui.avail())
        local changed, v = imgui.slider_float("##Range", gun.Range, 1.0, 500.0, lang.visual(tr("%.0f m")))
        if changed then gun.Range = v queue(function() tune_gun("Range", v) end) end
        ui.buttons({ { "Reset all guns", reset_guns } })
        ui.note("Lasts until you close the game.")
    end)
end

local function page_targeting()
    ui.card("ESP", function()
        ui.toggle("ESP", "esp", "Shows enemies through walls: green when you can hit them, red when not.")
        if not cfg.esp then return end
        ui.toggles({ { "Boxes", "esp_box" }, { "Names", "esp_name" }, { "Health", "esp_health" }, { "Lines", "esp_line" } })
        ui.toggle("Traps", "esp_traps", "Tripwires, trapped crates and more, in orange. Gone once they are used up.")
        ui.slider("Distance", "esp_distance", 5.0, 200.0, "%.0f m")
    end)
    ui.card("Aimbot", function()
        ui.toggle("Aimbot", "aimbot")
        if cfg.aimbot then
            ui.toggle("Silent aim", "aim_silent", "Your view stays free. Shots go to the enemy nearest to the crosshair, unless you aim at something else that can be shot, such as a gas cylinder.")
            ui.toggles({ { "Without aiming", "aim_always" }, { "Only visible", "aim_visible" }, { "Show area", "aim_circle" } })
            ui.choice("aim_point", AIM_POINTS)
            ui.slider("Area", "aim_fov", 1.0, 60.0, "%.0f degrees")
            if not cfg.aim_silent then ui.slider("Smoothness", "aim_smooth", 0.0, 20.0, "%.1f") end
        end
        ui.toggle("Triggerbot", "triggerbot", "Fires when an enemy is under the crosshair. With silent aim: as soon as a visible enemy is in its area.")
        if cfg.triggerbot then ui.toggle("Also without aiming", "trigger_always") end
    end)
end

ui.place_area, ui.place_index = 1, 1
lang.places = { active = "en" }
-- The parts of a place's name, "1F - Main Hall - Shotgun", are translated on their own.
function lang.place(name)
    if lang.places.active ~= lang.active then lang.places = { active = lang.active } end
    if not lang.places[name] then
        local parts = {}
        for part in (name .. " - "):gmatch("(.-) %- ") do parts[#parts + 1] = tr(part) end
        lang.places[name] = table.concat(parts, " - ")
    end
    return lang.places[name]
end
local areas, area_labels = {}, {}
for _, place in ipairs(PLACES) do
    if not areas[place[1]] then
        areas[place[1]] = { places = {}, labels = {} }
        area_labels[#area_labels + 1] = place[1]
    end
    local area = areas[place[1]]
    area.places[#area.places + 1] = place
    area.labels[#area.labels + 1] = place[2]
end

local function page_teleport()
    ui.card("Your position", function()
        local p = view.position
        ui.note(p and string.format("%.2f, %.2f, %.2f", p.x, p.y, p.z) or "Load a save first.")
        ui.buttons({ { "Save position", save_position }, { "Load position", load_position },
            { "Undo teleport", undo_teleport } })
    end)
    ui.card("Places", function()
        local changed, i = ui.combo("Area", ui.place_area, area_labels)
        if changed then ui.place_area, ui.place_index = i, 1 end
        local area = areas[area_labels[ui.place_area]]
        local names = {}
        for n, name in ipairs(area.labels) do names[n] = lang.place(name) end
        changed, i = ui.combo("Place", ui.place_index, names)
        if changed then ui.place_index = i end
        local place = area.places[ui.place_index]
        ui.main_button("Teleport", function() teleport(place) end)
        ui.note("Only go to an area the game has loaded, or you fall through the floor. Undo teleport brings you back.")
    end)
end

ui.item_kind, ui.item_index, ui.item_count = 2, 1, 10 -- a category, not its place in the list
local function item_rows(title, rows, set)
    ui.card(title, function()
        if #rows == 0 then ui.note("Nothing here.") end
        for i, row in ipairs(rows) do
            ui.label(row.name, ui.avail() - math.min(ui.px(260), math.floor(ui.avail() * 0.6)))
            ui.label(string.format("%d / %d", row.count, row.max), ui.px(80), COLOR.gold)
            if row.max > 1 and not row.weapon then
                ui.buttons({ { "+10##" .. title .. i, function() set(row, row.count + 10) end },
                    { "Fill##" .. title .. i, function() set(row, math.max(row.max, row.count)) end } })
            else
                ui.value("")
            end
        end
    end)
end

local function page_items()
    ui.card("Open the item box", function()
        ui.main_button("Open item box", open_item_box)
        ui.note("Works anywhere you could open the inventory.")
    end)
    ui.card("Add items", function()
        if not catalog then ui.note("Load a save first.") return end
        sort_categories()
        local labels, lists, kinds, at = {}, {}, {}, 1
        for _, c in ipairs(CATEGORIES) do
            if catalog[c[1]] then
                kinds[#kinds + 1] = c[1]
                if c[1] == ui.item_kind then at = #kinds end
                labels[#labels + 1] = c[2]
                lists[#lists + 1] = catalog[c[1]]
            end
        end
        if #lists == 0 then ui.note("The game lists no items here.") return end
        local changed, i = ui.combo("Category", at, labels)
        if changed then at, ui.item_index = i, 1 end
        ui.item_kind = kinds[at]
        local names = {}
        for n, e in ipairs(lists[at]) do names[n] = e.label end
        ui.item_index = math.min(ui.item_index, #names)
        changed, i = ui.combo("Item", ui.item_index, names)
        if changed then ui.item_index = i end
        local entry = lists[at][ui.item_index]
        if entry.category ~= WEAPON then
            ui.field("Count", ui.px(90))
            imgui.set_next_item_width(ui.avail())
            changed, i = imgui.slider_int("##count", ui.item_count, 1, 100)
            if changed then ui.item_count = i end
        end
        local count = ui.item_count
        ui.main_button("Add to inventory", function() add_to_inventory(entry, count) end)
        ui.buttons({ { "Add to item box", function() add_to_box(entry, count) end } })
        ui.buttons({ { "Read the item list again", build_catalog, "For example after starting a DLC." } })
        ui.note("What does not fit in the inventory still fits in the item box. Key items can confuse the story.")
    end)
    item_rows("Inventory", view.items, function(row, n) row.obj:call("setStackNum", n) end)
    item_rows("Item box", view.box, function(row, n) row.obj:set_field("Num", n) end)
    ui.card("Inventory size", function()
        ui.note(view.size and tr("Now: size %d of 3. Making it smaller can lose items.", view.size + 1) or "Load a save first.")
        ui.buttons({ { "Size 1", function() set_inventory_size(0) end }, { "Size 2", function() set_inventory_size(1) end },
            { "Size 3", function() set_inventory_size(2) end } })
    end)
end

local function page_world()
    ui.card("Save the game", function()
        ui.main_button("Open tape recorder (save)", story.open_save)
        ui.note("Works where you could open the inventory, in the main story, Not a Hero and End of Zoe. "
            .. "On Madhouse the game still takes a cassette tape.")
    end)
    ui.card("Cutscenes", function()
        ui.main_button("Skip current cutscene", story.skip)
        ui.note("The screen is black until the scene is over. Press it again to stop.")
    end)
    ui.card("Finding things", function()
        ui.toggle("Item vision", "item_vision", "Shows items through walls, as if you just took psychostimulants.")
        ui.toggle("Highlight interactables", "highlight", "Their icons show from any distance.")
        ui.toggle("Full map", "full_map")
        ui.toggle("Open locked doors", "open_doors", "Skipping ahead can break the story. Keep a save.")
    end)
    ui.card("Game", function()
        ui.field("Difficulty", ui.px(140))
        local list = {}
        for i, name in ipairs({ "Easy", "Normal", "Madhouse" }) do
            list[i] = { (view.difficulty == i - 1 and "> " or "") .. tr(name) .. "##difficulty", function() set_difficulty(i - 1) end }
        end
        ui.buttons(list)
        ui.field(view.play_time and tr("Play time %d:%02d", view.play_time // 3600, view.play_time // 60 % 60)
            or "Play time", ui.px(140))
        ui.buttons({ { "Reset##time", function() set_game_field("LastSavePlayTime", 0.0, "Play time reset") end } })
        ui.field(view.restarts and tr("Restarts %d", view.restarts) or "Restarts", ui.px(140))
        ui.buttons({ { "Reset##restarts", function() set_game_field("RestartCount", 0, "Restart count reset") end } })
    end)
end

ui.trump_index = 1
-- The title of a card for a mode, which says so when that mode runs.
function ui.mode(name, running) return running and tr(name) .. "  " .. tr("(running)") or name end
local function page_dlc()
    ui.note("Each part works while you play that mode.")
    ui.card(ui.mode("21", view.cards), function()
        ui.toggle("Set your total", "card_player")
        if cfg.card_player then ui.slider_int("Your total", "card_player_sum", 1, 30) end
        ui.toggle("Losing costs you nothing", "card_safe")
        ui.toggle("Opponent always busts", "card_banker")
        ui.toggle("Reveal the opponent's total", "card_reveal")
        if view.cards and trumps then
            ui.trump_index = ui.picker("Trump card", math.min(ui.trump_index, #trumps), trumps)
            local entry = trumps[ui.trump_index]
            ui.main_button("Add trump card", function() add_trump(entry) end)
        else
            ui.note("Start a game of 21 to add trump cards.")
        end
    end)
    ui.card(ui.mode("Bedroom", view.bedroom), function()
        ui.toggle("Marguerite never notices", "bedroom_unnoticed", "Anything out of place counts as put back.")
        ui.buttons({ { "Make her come now", call_marguerite } })
    end)
    ui.card(ui.mode("Nightmare", view.scrap), function()
        ui.toggle("Unlimited scrap", "scrap_free")
        ui.toggle("Everything is free", "craft_free")
        ui.multiplier("Scrap found", "scrap_mult", 1.0, 100.0)
        ui.multiplier("Crusher speed", "crusher_speed", 1.0, 50.0)
        ui.field(view.scrap and tr("Scrap %d", view.scrap) or "Scrap", ui.px(140))
        ui.buttons({ { "+1000##scrap", function() add_scrap(1000) end }, { "+10000##scrap", function() add_scrap(10000) end },
            { "+100000##scrap", function() add_scrap(100000) end } })
    end)
    ui.card(ui.mode("Not a Hero", view.hero), function()
        ui.toggle("Unlimited air", "hero_air")
        ui.toggle("Unlimited grenades", "hero_grenades")
        ui.multiplier("Throw speed", "hero_throw", 0.5, 10.0)
    end)
    ui.card(ui.mode("End of Zoe", view.zoe), function()
        ui.toggle("Gauntlets charge instantly", "zoe_charge")
        ui.toggle("Unlimited throwing weapons", "zoe_throwables")
        if view.zoe then
            ui.field("Add gauntlet", ui.px(140))
            local list = {}
            for i, g in ipairs({ { "CH9_WP001", "AMG-78" }, { "CH9_WP000", "AMG-78A" }, { "CH9_WP006", "AMG-Dual" } }) do
                list[i] = { g[2], function() add_to_inventory({ id = g[1], name = g[2] }, 1) end }
            end
            ui.buttons(list)
        else
            ui.note("Start End of Zoe to add a gauntlet.")
        end
    end)
    ui.card(ui.mode("Jack's 55th Birthday", view.birthday), function()
        ui.toggle("Clear courses at the start", "jack_finish")
        ui.buttons({ { "Clear this course now", finish_course } })
        ui.toggle("Bonus time never ends", "jack_bonus_infinite", "Once a bonus is running.")
        ui.multiplier("Bonus time", "jack_bonus_mult", 1.0, 100.0)
        ui.toggle("Bonus weapon never runs out", "jack_blaster")
        ui.toggle("One meal fills Jack", "jack_satiety_full")
        ui.multiplier("Food value", "jack_satiety_mult", 1.0, 50.0)
    end)
end

local function page_hotkeys()
    ui.card("Hotkeys", function()
        ui.toggle("Enable hotkeys", "hotkeys_enabled")
        for _, a in ipairs(ACTIONS) do
            local waiting = rebinding == a[1]
            local right = math.min(ui.px(230), math.floor(ui.avail() * 0.5))
            ui.label(a[2], ui.avail() - right)
            ui.label((key_name(cfg.keys[a[1]]):gsub("Numpad", tr("Numpad"))), math.floor(right * 0.48), COLOR.gold)
            if ui.button((waiting and "Press a key" or "Rebind") .. "##" .. a[1]) then
                rebinding = a[1]
            end
        end
        ui.note("Esc cancels a rebind.")
    end)
end

local function page_status()
    ui.card("Language", function()
        if not lang.supported() then ui.note("Other languages need a nightly build of REFramework.") return end
        local names, index = {}, 1
        for i, l in ipairs(lang.LIST) do
            names[i] = lang.FONTS[lang.active] and l[3] or l[2]
            if l[1] == cfg.language then index = i end
        end
        local changed, i = ui.combo("Language", index, names)
        if changed then cfg.language = lang.LIST[i][1] save_cfg() end
    end)
    if last_error then
        ui.card("Last error", function()
            ui.note(last_error, COLOR.bright)
            if imgui.button(lang.label("Clear error")) then last_error = nil end
        end)
    end
    local attached = 0
    for _, h in ipairs(hook_status) do if h[2] then attached = attached + 1 end end
    ui.card("Game hooks", function()
        ui.note(tr("%d of %d attached", attached, #hook_status))
        for _, h in ipairs(hook_status) do
            ui.dot(h[2] and COLOR.green or COLOR.bright, h[2] and h[1] or tr("MISSING") .. "  " .. h[1])
        end
    end)
end

-- Name, page, and the settings counted in the badge.
local PAGES = {
    { "Player", page_player, { "god_mode", "no_hits", "auto_guard", "damage_taken", "move_speed", "game_speed",
        "fast_accel", "fast_back", "no_forbid", "no_shake", "light" } },
    { "Combat", page_combat, { "infinite_clip", "no_clip_usage", "infinite_reserve", "infinite_items", "no_recoil",
        "no_spread", "reload_speed", "aim_assist", "one_hit_kill", "damage_dealt", "ai_off", "crosshair",
        "crosshair_look", "crosshair_fixed", "crosshair_color", "crosshair_rave" } },
    { "Weapons", ui.page_weapons, {} },
    { "ESP and aimbot", page_targeting, { "esp", "aimbot", "triggerbot" } },
    { "Teleport", page_teleport, {} },
    { "Items", page_items, {} },
    { "World", page_world, { "item_vision", "highlight", "open_doors", "full_map" } },
    { "DLC", page_dlc, { "card_player", "card_safe", "card_banker", "card_reveal", "bedroom_unnoticed", "scrap_free",
        "scrap_mult", "crusher_speed", "craft_free", "hero_air", "hero_grenades", "hero_throw", "zoe_charge", "zoe_throwables", "jack_finish",
        "jack_bonus_mult", "jack_bonus_infinite", "jack_blaster", "jack_satiety_mult", "jack_satiety_full" } },
    { "Hotkeys", page_hotkeys, {} },
    { "Status", page_status, {} },
}

---------------------------------------------------------------- UI window
local function draw_nav(page, width)
    local name, active = page[1], 0
    for _, key in ipairs(page[3]) do
        if cfg[key] == true or (type(cfg[key]) == "number" and cfg[key] ~= 1.0) then active = active + 1 end
    end
    if name == "Combat" and freeze_enemies then active = active + 1 end
    local canvas, selected = ui.canvas(), ui.page == name
    if not canvas then
        ui.push_color(21, selected and COLOR.red or rgb(0x2F2527))
        ui.scope(function() imgui.pop_style_color(1) end, function()
            if imgui.button(lang.label(name .. "##nav"), { width, 0 }) then ui.page = name end
        end)
        return
    end
    local at, height = imgui.get_cursor_screen_pos(), ui.px(34)
    if imgui.invisible_button(name .. "##nav", { width, height }, 8) then ui.page, selected = name, true end
    local hovered = imgui.is_item_hovered()
    if selected then
        canvas:add_rect_filled_multi_color({ at.x, at.y }, { at.x + width, at.y + height },
            rgb(0xA8222F, 110), rgb(0xA8222F, 0), rgb(0xA8222F, 0), rgb(0xA8222F, 110))
        canvas:add_rect_filled({ at.x, at.y }, { at.x + ui.px(3), at.y + height }, COLOR.bright, 0, 0)
    elseif hovered then
        canvas:add_rect_filled({ at.x, at.y }, { at.x + width, at.y + height }, COLOR.hover, 0, 0)
    end
    local line_h = ui.size("A").y
    ui.fit(tr(name), width - ui.px(50), function(size)
        ui.paint(canvas, { at.x + ui.px(18) + ui.start(tr(name), width - ui.px(52)), at.y + (height - line_h) * 0.5 + ui.px((16 - size) * 0.5) },
            (selected or hovered) and COLOR.text or COLOR.dim, tr(name))
    end)
    local error_here = name == "Status" and last_error
    if active > 0 or error_here then
        local badge = error_here and "!" or tostring(active)
        local x, y = at.x + width - ui.px(20), at.y + height * 0.5
        ui.font(14, function()
            local size = ui.size(badge)
            canvas:add_circle_filled({ x, y }, ui.px(9), COLOR.red, 20)
            ui.paint(canvas, { x - size.x * 0.5, y - size.y * 0.5 }, COLOR.text, badge)
        end)
    end
end

local function draw_header(origin, width, height)
    local canvas = ui.canvas()
    local health = player and view.health
    local status = health and tr("Health: %.0f / %.0f", health, view.max_health)
        or tr("Load a save to use the trainer.")
    if canvas then
        canvas:add_rect_filled_multi_color({ origin.x, origin.y }, { origin.x + width, origin.y + height },
            rgb(0x4A121A), rgb(0x171112), rgb(0x171112), rgb(0x2A0D12))
        canvas:add_rect_filled({ origin.x, origin.y + height - 1 }, { origin.x + width, origin.y + height },
            COLOR.red, 0, 0)
        ui.font(25, function()
            ui.paint(canvas, { origin.x + ui.px(18), origin.y + ui.px(9) }, COLOR.text, "RE7 TRAINER")
        end)
        ui.font(14, function()
            ui.paint(canvas, { origin.x + ui.px(19), origin.y + ui.px(39) }, COLOR.gold, "Resident Evil 7")
            local bar_w = ui.px(200)
            local x = origin.x + width - bar_w - ui.px(56)
            ui.fit(status, width - ui.px(240), function()
                local text_w = ui.size(status).x
                ui.paint(canvas, { x + bar_w - text_w, origin.y + ui.px(16) }, health and COLOR.text or COLOR.dim, status)
            end, 14)
            if health then
                local share = view.max_health > 0 and health / view.max_health or 0
                ui.bar({ x = x, y = origin.y + ui.px(38) }, bar_w, ui.px(7), share,
                    share > 0.35 and COLOR.green or COLOR.bright)
            end
        end)
    else
        imgui.set_cursor_screen_pos({ origin.x + ui.px(18), origin.y + ui.px(9) })
        ui.text("RE7 TRAINER   " .. status, COLOR.gold)
    end
    imgui.set_cursor_screen_pos({ origin.x + width - ui.px(40), origin.y + ui.px(16) })
    if imgui.button("X##close", { ui.px(28), ui.px(28) }) then cfg.show_window = false save_cfg() end
    if imgui.is_item_hovered() then
        imgui.set_tooltip(lang.visual(tr("Close. To reopen: Script Generated UI, RE7 Trainer.")))
    end
end

local function draw_window()
    local origin, size = imgui.get_window_pos(), imgui.get_window_size()
    local header, footer, side = ui.px(62), ui.px(30), ui.px(170)
    for _, page in ipairs(PAGES) do side = math.max(side, ui.size(tr(page[1])).x + ui.px(52)) end
    side = math.min(side, ui.px(230))
    local body = math.max(size.y - header - footer, 50)
    local canvas = ui.canvas()
    draw_header(origin, size.x, header)
    if canvas then
        canvas:add_rect_filled({ origin.x, origin.y + header }, { origin.x + side, origin.y + size.y }, COLOR.side, 0, 0)
    end

    imgui.set_cursor_screen_pos({ origin.x, origin.y + header + ui.px(10) })
    ui.child("##nav", side, body - ui.px(10), function()
        for _, page in ipairs(PAGES) do draw_nav(page, side) end
    end)

    imgui.set_cursor_screen_pos({ origin.x + side, origin.y + header })
    ui.child("##page_" .. ui.page, size.x - side - 1, body, function() -- one per page keeps its scroll position
        local margin = ui.px(16)
        ui.inset = margin
        local at = imgui.get_cursor_screen_pos()
        imgui.set_cursor_screen_pos({ at.x + margin, at.y + margin })
        imgui.begin_group()
        ui.scope(imgui.end_group, function()
            for _, page in ipairs(PAGES) do
                if page[1] == ui.page then guarded("ui " .. page[1], page[2]) end
            end
            imgui.spacing()
        end)
    end)

    imgui.set_cursor_screen_pos({ origin.x + side + ui.px(16), origin.y + size.y - footer + ui.px(6) })
    local room = size.x - side - ui.px(56)
    if last_message or not last_error then
        ui.dot(last_message and COLOR.gold or COLOR.off, last_message or "Ready", last_error and room * 0.5 or room)
        if last_error then
            room = room - math.min(room * 0.5, ui.size(tr(last_message or "Ready")).x) - ui.px(24)
            imgui.same_line()
        end
    end
    if last_error then ui.dot(COLOR.bright, "An error occurred, see Status.", room) end
end

-- Its own window, shown together with REFramework's.
re.on_frame(function()
    if not cfg.show_window or not reframework:is_drawing_ui() then return end
    guarded("window", lang.with_font, function()
        ui.scale = ui.size("A").y / 16.0
        ui.styled(function()
            local screen = imgui.get_display_size()
            local width, height = math.min(ui.px(780), screen.x), math.min(ui.px(700), screen.y)
            imgui.set_next_window_size({ width, height }, 4) -- 4: only the first time
            imgui.set_next_window_pos({ math.max(screen.x - width - 60, 0), math.max((screen.y - height) * 0.5, 0) }, 4)
            -- No title bar, scrollbar, wheel scrolling or collapsing.
            imgui.begin_window("RE7 Trainer", nil, 1 | 8 | 16 | 32)
            ui.scope(imgui.end_window, draw_window)
        end)
    end)
end)

re.on_frame(function()
    local editing = cfg.show_window and reframework:is_drawing_ui() and ui.page == "Combat"
    if crosshair.is_custom() and (crosshair.showing or editing) then
        guarded("crosshair drawing", crosshair.draw_custom)
    end
end)

re.on_draw_ui(function()
    if not imgui.tree_node("RE7 Trainer") then return end
    guarded("menu", lang.with_font, function()
        local changed, v = imgui.checkbox(lang.label("Show the trainer window"), cfg.show_window)
        if changed then cfg.show_window = v save_cfg() end
    end)
    imgui.tree_pop()
end)
