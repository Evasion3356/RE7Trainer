-- Mock of the REFramework Lua API and the game objects the trainer touches,
-- followed by the test cases. Run through run_tests.py, which sets SCRIPT.
-- Every eq() prints "ok ..." or raises.
-- Stricter than the game: unknown methods and fields raise, there they are silently nil.
local hooks, cbs, saved, ptr = {}, {}, nil, {}
local KEYS, CLICK, CHECK, SLIDE, PICK, NAV, ERR = {}, {}, {}, {}, {}, nil, nil
local labels = {}

local function eq(a, b, w)
    if a ~= b then error(w .. ": got " .. tostring(a) .. " want " .. tostring(b), 2) end
    print("ok  " .. w)
end

local function obj(kind, fields, methods, bases)
    local o = { kind = kind, f = fields or {}, m = methods or {} }
    o.addr = #ptr + 1
    ptr[o.addr] = o
    function o:call(n, ...)
        local f = self.m[n]
        if f == nil then error("mock " .. kind .. " has no method " .. n) end
        if type(f) == "function" then return f(...) end
        return f
    end
    function o:get_address() return self.addr end
    function o:get_field(n)
        if self.f[n] == nil then error("mock " .. kind .. " has no field " .. n) end
        local v = self.f[n]
        if v == NIL then return nil end
        return v
    end
    function o:set_field(n, v)
        local old = self.f[n]
        if old == nil then error("mock " .. kind .. " has no field " .. n) end
        if type(old) == "number" then assert(math.type(old) == math.type(v), n .. " number type") end
        self.f[n] = v
    end
    function o:write_float(at, v) self.floats = self.floats or {} self.floats[at] = v end
    function o:get_type_definition()
        return { is_a = function(_, t) return t == kind or (bases and bases[t]) or false end }
    end
    function o:add_ref() return self end
    return o
end
NIL = {}
local function list(t)
    return obj("List", {}, { get_Count = function() return #t end, get_Item = function(i) return t[i + 1] end })
end
local function array(t) return { get_elements = function() return t end } end
local function v3(x, y, z) return { x = x, y = y, z = z } end
Vector3f = { new = v3 }
Vector4f = { new = function(x, y, z, w) return { x = x, y = y, z = z, w = w } end }
Vector2f = { new = function(x, y) return { x = x, y = y } end }

---------------------------------------------------------------- the game
local info = obj("info", { Health = 500.0, MaxHealth = 1000.0 })
info.m.set_health = function(v) info.f.Health = v end
local damage = obj("damage", { HealthInfo = info, CharType = 0 }, {
    getHealthInfo = info, get_health = function() return info.f.Health end, get_maxHealth = 1000.0,
    recoveryHealthAll = function(n) info.f.Health = n end, addMaxHealth = function(n) MAXUP = n end })
local threshold = obj("assist", { ScreenThreshold = 0.25 })
local camera = obj("camera", { PlayerCameraParameter = obj("pcp", { AimAssist = threshold }), CameraType = 0,
    AdditionalHorizontalRotation = 0.0, AdditionalVerticalRotation = 0.0 }, { get_isGunAim = function() return AIMING == true end })
local movement = obj("movement", { _AccelSec = 0.3, _DeccelSec = 0.4 })
local order = obj("order", { IsJogForbidden = true, IsCrouchForbidden = true, IsUpperActionForbidden = true,
    IsGuardForbidden = true, IsOpenQuickSlotForbidden = true })
local param = obj("param", { MaxLoadNum = 10, DiffusionNum = 1, Range = 50.0, Radius = 0.5, DiffusionRadius = 0.6, AimDiffusionRadius = 0.7 })
local LOADED = 5
local function gun_of(user)
    return obj("gun", { UserType = user, WeaponGunParameter = param }, {
        get_loadNum = function() return LOADED end, set_loadNum = function(n) LOADED = n end, get_maxLoadNum = 10,
        get_isLoadNumInfinity = false }, { ["app.WeaponGun"] = true })
end
local gun, enemy_gun = gun_of(0), gun_of(1)
local HELD = gun
local lamp = obj("lamp", {}, { get_Intensity = 2.0, get_Color = "white", set_Intensity = function(v) LAMP = v end,
    set_Color = function(v) LAMPCOLOR = v end })

local function item_data(category, name, max) return obj("data", { Category = category, NameMsg = name, MaxStackNum = max }) end
local DATA = { HandgunBullet = item_data(2, "Handgun Ammo", 30), Fuse = item_data(4, "Fuse", 1), Herb = item_data(7, "Herb", 5),
    CylinderKey = item_data(4, "Lock Pick", 1), Knife = item_data(1, "Knife", 1), CKnife = item_data(1, "Knife", 1), Chapter1Map = item_data(6, "Map", 1) }
local function str(s) return obj("string", {}, { ToString = s }) end
local COUNT = 7
local item = obj("item", { ItemDataID = "HandgunBullet" }, { get_ItemData = DATA.HandgunBullet, getMaxStackNum = 30,
    getStackNum = function() return COUNT end, setStackNum = function(n) COUNT = n end }, { ["app.Item"] = true })
local slot = obj("slot", { ItemBehavior = obj("item2", { ItemDataID = "Herb" },
    { get_ItemData = DATA.Herb, getStackNum = 1, getMaxStackNum = 5 }) })
local boxed = obj("boxed", { ItemDataID = "Herb", Num = 2 })
local ROOM, ADDED, SIZE = true, nil, 0
local box = obj("box", {}, { get_Items = function()
        local l = list { boxed }
        l.m.Add = function(p) STORED[#STORED + 1] = p end
        return l
    end, isCanAddItem = function() return ROOM end,
    findItem = function() return STORED[1] end,
    ["removeItem(app.ItemBoxData.ItemParam)"] = function(p) assert(p == STORED[1]) table.remove(STORED, 1) end,
    addItem = function(id, n, extra) ADDED = id.m.ToString .. " " .. n .. " " .. tostring(extra) return true end })
local inventory = obj("inventory", {}, { get_ItemBoxData = box, get_ItemList = list { item, slot },
    get_ExtendLv = function() return SIZE end, setExtendLv = function(n) SIZE = n end,
    findItems = function() return list { obj("new gun", {}, { get_GameObject = obj("new gun go", {}, {
        ["getComponent(System.Type)"] = obj("gun", {}, { setWeaponGunSaveData = function(r) ROUNDS = r end }) }) }) } end,
    getTotalStackNum = function() return OWNED end, getTotalStackNumIncludeItemBox = function() return OWNED + in_box() end,
    ["isCanAddItem(System.String, System.Int32)"] = function() return OWNED < SPACE end })
OWNED, SPACE, STORED = 0, 100, {}
local rounds = obj("rounds")
function in_box() local n = 0 for _, p in ipairs(STORED) do n = n + p.f.Num end return n end
local function store(...) -- one entry per number
    STORED = {}
    for i, n in ipairs { ... } do STORED[i] = obj("stored", { Num = n, WeaponGunSaveData = i == 1 and rounds or obj("other rounds") }) end
end
local EVENT = false
damage.f.StimulantLevel, damage.f.PlayerMaxHealthTable = 1, obj("mht", { MaxHealthList = list { 1000.0, 1200.0, 1500.0 } })
damage.m.setStimulantLevel = function(n) damage.f.StimulantLevel = n end
local motion = obj("motion", { DepressantLevel = 5, PlayerReloadSpeedRateTable = obj("rst", { ReloadSpeedRateList = list { 1.0, 1.5 } }) })
motion.m.setDepressantLevel = function(n) motion.f.DepressantLevel = n end
local status = obj("status", { PlayerDamageController = damage, PlayerCamera = camera, PlayerMovement = movement, PlayerMotionController = motion, PlayerGun = obj("pg"),
    PlayerOrder = order, EquipManager = obj("equip", {}, { get_equipWeaponRight = function() return HELD end }), Inventory = inventory,
    PlayerHandLight = obj("phl", { HandLightPowerController = obj("hlp", { _Light = lamp }) }) },
    { get_isEventActionActive = function() return EVENT end, get_isGameEventActive = false }, { ["app.PlayerStatus"] = true })
local POS = v3(1, 2, 3)
local transform = obj("transform", {}, { get_Position = function() return POS end, get_Rotation = "ROT", set_Position = function(p) POS = p end })
transform.m.get_Root = transform
local mover = obj("mover", {}, { ["warp(via.vec3, via.Quaternion)"] = function(p, r) POS, WARPROT = p, r end })
local PLAYING, VALID = false, true
local player_go = obj("go", {}, { get_Valid = function() return VALID end, get_Transform = transform,
    get_Components = function() assert(VALID, "destroyed object") return array { status, RETICLE } end,
    ["getComponent(System.Type)"] = function(t) return t == "app.MovementController" and mover or nil end })

local manager = obj("game", { IsMegusuriOn = false, MegusuriTime = 5.0, MegusuriRangeSq = 100.0, GameDifficulty = 1,
    LastSavePlayTime = 3700.0, RestartCount = 3 }, { megusuriEndRequest = function(s) VISIONEND = s end })
manager.m.megusuriStart = function(skill, time) manager.f.IsMegusuriOn = true VISION = { skill, time } end
manager.m.set_gameDifficulty = function(n) manager.f.GameDifficulty = n end
local icon = obj("icon", { FarCameraInDistSq = 4.0 })
local thing = obj("thing", { CameraInDistMaxSq = 2.0, FarIconDisp = icon })
local THINGS = { thing }
local scene = obj("scene", {}, { set_TimeScale = function(n) TS = n end })
local TRAPS = {}
HUSHED = {}
scene.m["findComponents(System.Type)"] = function(t) SEARCHED = (SEARCHED or 0) + 1 return array(TRAPS[t] or {}) end
local S = {
    ["app.ObjectManager"] = obj("om", {}, { ["getPlayer()"] = function() return PLAYING and player_go or nil end }),
    ["app.MenuManager"] = obj("menus", {}, {
        isOpenInventoryMenu = function() return BAGOPEN == true end, isOpenItemBoxMenu = false,
        isOpenPauseMenu = function() return PAUSED == true end,
        isCanOpenInventoryScreen = function() return CANOPEN == true end,
        isCanOpenInventoryScreenCH9 = function() return CANOPEN9 == true end,
        isOpenSaveMenuGUI = function() return SAVEOPEN == true end,
        openSaveMenu = function(mode) SAVES = "main " .. mode return obj("handle") end,
        CH8OpenSaveMenu = function(mode) SAVES = "hero " .. mode return obj("handle") end,
        openCH9SaveMenu = function(mode) SAVES = "zoe " .. mode return obj("handle") end,
        openItemBoxMenu = function(mode, fade) BOXES = mode .. " " .. fade return obj("handle") end,
    }),
    ["app.ItemManager"] = obj("im", { _ItemSettings = list { obj("settings", { _Settings = (function()
        local all = {}
        for id, data in pairs(DATA) do data.f.ItemDataID = id all[#all + 1] = data end
        return list(all)
    end)() }) } }, { findItemData = function(id) return DATA[id.m.ToString] end }),
    ["app.GameManager"] = manager,
    ["app.InteractManager"] = obj("interact", { ListObj = list(THINGS) }),
}

---------------------------------------------------------------- REFramework
local shake = { PositionMovement = 0 }
local rays = {}
local query = obj("query", {}, { clearOptions = NIL, enableAllHits = NIL, enableNearSort = NIL, set_FilterInfo = function(f) FILTER = f end,
    ["setRay(via.vec3, via.vec3)"] = function(a, b) RAY = { a, b } end })
local result = obj("result", {}, { clear = NIL, get_NumContactPoints = function() return #(rays[FILTER] or {}) end,
    getContactCollidable = function(i) return rays[FILTER][i + 1] end,
    getContactPoint = function() return obj("point", { Position = v3(0, 1, -5) }) end })
local function to_int(v) return type(v) == "table" and v.addr or v end
sdk = {
    PreHookResult = { SKIP_ORIGINAL = "skip" },
    get_managed_singleton = function(n) return S[n] end,
    typeof = function(n) return n end,
    to_ptr = function(x) assert(math.type(x) == "integer", "to_ptr needs an integer") return x end,
    to_int64 = to_int, to_float = function(x) return x end,
    float_to_ptr = function(x) assert(math.type(x) == "float", "float_to_ptr needs a float") return x end,
    to_valuetype = function(p, t)
        assert(t == "via.Ray") local copy = {}
        for k, v in pairs(ptr[p].floats) do copy[k] = v end
        local ray = obj("ray", {}, {}) ray.floats = copy
        function ray:read_float(at) return self.floats[at] end
        function ray:address() return self.addr end
        return ray
    end,
    to_managed_object = function(a) return ptr[to_int(a)] end,
    create_managed_string = str,
    create_instance = function(t)
        if t == "app.AddItemListData.Data" then return obj("entry", { ItemDataID = "", Num = 1 }) end
        if t == "app.AddItemListData" then
            local entries = {}
            return obj("give", { _AddItems = obj("List", {}, { Add = function(e) entries[#entries + 1] = e end }) }, {
                addItem2Inventory = function(inv)
                    assert(#entries == 1 and inv.kind == "inventory")
                    if REFUSE or in_box() > 0 then return end
                    local n = math.min(entries[1].f.Num, SPACE - OWNED)
                    GIVEN = (GIVEN or "") .. entries[1].f.ItemDataID.m.ToString .. " " .. n .. "," OWNED = OWNED + n
                end })
        end
        return t:find("Query") and query or result
    end,
    get_primary_camera = function() return obj("cam", {}, { get_FOV = 60.0,
        get_WorldMatrix = { [2] = v3(0, 0, 1), [3] = v3(0, 1, 0) } }) end,
    find_type_definition = function(t)
        return {
            get_field = function(_, f)
                return { get_data = function() return f end, get_offset_from_base = function() if f == "MessageID" then return 0x28 end SHAKES = (SHAKES or 0) + 16 return SHAKES end }
            end,
            get_fields = function()
                local out = { { get_name = function() return "NoName" end, is_static = function() return true end } }
                for id in pairs(DATA) do out[#out + 1] = { get_name = function() return id end, is_static = function() return true end } end
                return out
            end,
            get_method = function(_, m)
                return { t = t, m = m, call = function(_, _, a)
                    if m == "get_CurrentScene" then return scene end
                    if m == "get_MessageLanguage" then return LANGUAGE end
                    if m == "set_MuteDialog" then MUTED = a return end
                    if m:find("^stopAll") then HUSHED[a] = (HUSHED[a] or 0) + 1 return end
                    if m:find("^get%(") then return a end
                end }
            end,
        }
    end,
    hook = function(m, pre, post) HOOKED = (HOOKED or "") .. m.t .. "::" .. m.m .. "\n" hooks[m.t .. "." .. m.m:gsub("%(.*System.Guid.*", "")] = { pre, post } end,
}
local storage
thread = { get_hook_storage = function() return storage end }
-- Runs a hooked method as the game would. original(args) returns its result.
local function fire(name, args, original)
    local h = hooks[name]
    if not h then error("not hooked: " .. name) end
    local before = storage
    storage = {}
    local mine = storage
    local skip = h[1] and h[1](args)
    local ret = "skipped"
    if skip ~= "skip" and original then ret = original(args) end
    storage = mine
    if h[2] then ret = h[2](ret) end
    storage = before
    return ret, skip == "skip"
end
json = { load_file = function() return CFG end, dump_file = function(_, c) saved = c end }
log = { info = function() end, error = function(m) ERR = m end }
local DRAW = true
reframework = { get_game_name = function() return "re7" end, is_drawing_ui = function() return DRAW end,
    is_key_down = function(_, k) return KEYS[k] == true end, get_first_key_down = function() return (next(KEYS)) end }
re = setmetatable({}, { __index = function(_, n)
    return function(a, b)
        local f, old = b or a, cbs[n]
        cbs[n] = old and function() old() f() end or f
    end
end })
local function xy(x, y) return function() return { x = x, y = y } end end
local function changed(set, l, v)
    if set[l] ~= nil then return true, set[l] end
    return false, v
end
local canvas = setmetatable({}, { __index = function(_, n)
    return function(_, ...) for i = 1, select("#", ...) do assert(select(i, ...) ~= nil, n) end end
end })
local depth = 0
MENU, TIPS, HOVER = {}, {}, false
imgui = {
    ImGuiStyleVar = { Alpha = 0, FramePadding = 11 }, get_window_size = xy(100000, 1000), get_window_pos = xy(0, 0),
    get_cursor_pos = xy(0, 0), get_cursor_screen_pos = xy(0, 0), get_display_size = xy(1920, 1080),
    get_scroll_max_y = function() return 0 end, calc_text_size = function(s) return { x = #s * 8, y = 16 } end,
    text = function(s) assert(type(s) == "string") labels[s] = true end,
    text_colored = function(s) assert(type(s) == "string") labels[s] = true end,
    tree_node = function() return true end,
    button = function(l) labels[l] = true return l == NAV or CLICK[l] == true end,
    invisible_button = function(l) return l == NAV or CLICK[l] == true end,
    checkbox = function(l, v) assert(type(v) == "boolean", l) labels[l] = true return changed(CHECK, l, v) end,
    slider_float = function(l, v) assert(math.type(v) == "float", l) return changed(SLIDE, l, v) end,
    slider_int = function(l, v) assert(math.type(v) == "integer", l) labels[l] = true return changed(SLIDE, l, v) end,
    combo = function(l, v, t) assert(t[v], l .. " index") labels[l] = t return changed(PICK, l, v) end,
    color_edit3 = function(l, v) return changed(PICK, l, v) end,
    is_item_hovered = function() return HOVER end, set_tooltip = function(s) assert(type(s) == "string") TIPS[s] = true end,
    open_popup = function(id) POPUP = id end, begin_popup = function(id) if id == POPUP then depth = depth + 1 return true end return false end,
    end_popup = function() depth = depth - 1 end, close_current_popup = function() POPUP = nil end,
    menu_item = function(l) MENU[#MENU + 1] = l return l == CHOOSE end,
    begin_window = function() depth = depth + 1 end, end_window = function() depth = depth - 1 end,
    begin_group = function() depth = depth + 1 end, end_group = function() depth = depth - 1 end,
    begin_child_window = function(id, size) depth = depth + 1 if id:find("^picker") then LIST_H = size[2] end end, end_child_window = function() depth = depth - 1 end,
    push_style_color = function(slot) assert(slot < 33) depth = depth + 1 end,
    pop_style_color = function(n) depth = depth - n end,
    push_style_var = function() depth = depth + 1 end, pop_style_var = function(n) depth = depth - n end,
}
for _, n in ipairs { "same_line", "spacing", "set_cursor_screen_pos", "set_next_item_width", "set_next_window_size",
    "set_next_window_pos", "tree_pop" } do imgui[n] = function() end end

-- A language without texts, which notes what is looked up: run_tests.py compares that with the translations.
SEEN, LANGUAGE = {}, 12
package.loaded["re7_trainer.lang.zh_tw"] = setmetatable({}, { __index = function(_, text) SEEN[text] = true end })
package.path = SCRIPT:gsub("[^/]+$", "") .. "?.lua;" .. package.path
CFG = { damage_taken = "bad", no_such_setting = true, move_speed = 1.0, keys = { heal = 0x66, nonsense = 5 } }
dofile(SCRIPT)
eq(saved.damage_taken, 1.0, "wrong setting type ignored")
eq(saved.no_such_setting, nil, "unknown setting ignored")
local T = 0
os.clock = function() T = T + 1 return T end
local function tick() cbs.on_pre_application_entry() end
local PAGES = { "Player", "Combat", "Weapons", "ESP and aimbot", "Teleport", "Items", "World", "DLC", "Hotkeys", "Status" }
local function ui()
    labels = {}
    cbs.on_draw_ui()
    for _, p in ipairs(PAGES) do NAV = p .. "##nav" cbs.on_frame() end
    NAV = nil
    assert(depth == 0, "imgui left open: " .. depth)
end
local function set(l, v)
    ui() assert(labels[l], "no such switch: " .. l)
    CHECK = { [l] = v } ui() CHECK = {}
end
local function click(l)
    ui() assert(labels[l], "no such button: " .. l)
    CLICK = { [l] = true } ui() CLICK = {} tick()
end
local function slide(l, v) SLIDE = { ["##" .. l] = v } ui() SLIDE = {} tick() end
local function tap(k) KEYS = { [k] = true } cbs.on_frame() cbs.on_frame() KEYS = {} cbs.on_frame() end
local function gives(v) return function() return v end end
local function clean(w) eq(ERR, nil, w) end

---------------------------------------------------------------- menu
tick() ui() clean("no player: no errors")
VALID = false PLAYING = true tick() ui() clean("destroyed player object: no errors")
VALID = true tick() ui() clean("in game: no errors")
imgui.get_window_draw_list = function() return canvas end
imgui.push_font_size, imgui.pop_font_size, imgui.item_size = function() depth = depth + 1 end, function() depth = depth - 1 end, function() end
ui() ui() clean("drawn menu: no errors")
imgui.get_window_draw_list = nil

---------------------------------------------------------------- health
local ADC, GUARD = "app.DamageController.addDamageCore", "app.PlayerDamageController.checkGuardSuccess(via.GameObject, app.Collision.AttackUserData)"
local enemy_info = obj("enemy info", { Health = 100.0, MaxHealth = 100.0 })
local enemy_damage = obj("enemy damage", { HealthInfo = enemy_info, CharType = 1 }, { get_isDead = function() return enemy_info.f.Health <= 0 end,
    get_health = function() return enemy_info.f.Health end, get_maxHealth = 100.0 })
local function set_health(i, v)
    local args = { 0, i, v }
    fire("app.HealthInfo.set_health", args, function(a) i.f.Health = a[3] end)
end
local function hit(target, amount)
    local i = target.f.HealthInfo
    fire(ADC, { 0, target, 0 }, function() set_health(i, i.f.Health - amount) end)
    return i.f.Health
end
eq(hit(damage, 100.0), 400.0, "damage as usual")
slide("damage_taken", 0.25) eq(hit(damage, 100.0), 375.0, "a quarter of the damage")
local FOOD = "app.BedRoom.BedRoomManager.addDamageCount"
local _, food_skipped = fire(FOOD, {}, gives(0)) eq(food_skipped, false, "food hurts")
set("God mode", true) eq(hit(damage, 5000.0), 1000.0, "god mode") _, food_skipped = fire(FOOD, {}, gives(0)) eq(food_skipped, true, "food does not hurt in god mode")
set("God mode", false) slide("damage_taken", 1.0)
eq(hit(enemy_damage, 10.0), 90.0, "enemy damage as usual")
slide("damage_dealt", 3.0) eq(hit(enemy_damage, 10.0), 60.0, "three times the damage")
set("One-hit kills", true) eq(hit(enemy_damage, 1.0), 0.0, "one-hit kill") enemy_info.f.Health = 100.0
eq(hit(damage, 100.0), 900.0, "one-hit kills: not for the player")
fire(ADC, { 0, enemy_damage, 0 }, function() set_health(enemy_info, 99.0) set_health(enemy_info, 1.0) end)
eq(enemy_info.f.Health, 1.0, "the game may still save the target") enemy_info.f.Health = 50.0
set_health(enemy_info, 40.0) eq(enemy_info.f.Health, 40.0, "health changes outside a hit untouched")
set("One-hit kills", false) slide("damage_dealt", 1.0) enemy_info.f.Health = 100.0
click("Heal") eq(info.f.Health, 1000.0, "heal") click("+250 max health") eq(MAXUP, 250.0, "max health")
tick() ui() assert(labels["Level 1 of 2, max health 1200"], "steroids shown") assert(labels["Level 5 of 1, reload speed x1.50"], "past the top level")
click("Max##Steroids") eq(damage.f.StimulantLevel, 2, "steroids maxed") click("+1##Steroids") eq(damage.f.StimulantLevel, 2, "stops at the top")
click("-1##Steroids") eq(damage.f.StimulantLevel, 1, "one level back") click("Max##Stabilizer") eq(motion.f.DepressantLevel, 5, "never lowered by Max")
damage.f.PlayerMaxHealthTable = NIL tick() ui() eq(labels["Max##Steroids"], nil, "hidden without a table") clean("upgrades: no errors")
local E = "app.PlayerDamageController.get_isEnableDamage"
eq(fire(E, { 0, damage }, gives(1)), 1, "hits count") set("Ignore hits", true) eq(fire(E, { 0, damage }, gives(1)), 0, "hits ignored")
eq(fire(GUARD, {}, gives(0)), 0, "guard off") set("Always guard", true) eq(fire(GUARD, {}, gives(0)), 1, "guard on")

---------------------------------------------------------------- guns
for _, class in ipairs { "app.WeaponGun", "app.CH8WeaponGun" } do
    for _, t in ipairs { { ".get_isLoadNumInfinity", "No reload", 0, 1 }, { ".get_isBulletStackNumInfinity", "Unlimited reserve ammo", 0, 1 },
        { ".get_recoilXAngle", "No recoil", 2.5, 0.0 }, { ".get_recoilYAngle", "No recoil", 2.5, 0.0 } } do
        set(t[2], false) eq(fire(class .. t[1], { 0, gun }, gives(t[3])), t[3], class .. t[1] .. " off")
        set(t[2], true) eq(fire(class .. t[1], { 0, gun }, gives(t[3])), t[4], class .. t[1] .. " on")
        eq(fire(class .. t[1], { 0, enemy_gun }, gives(t[3])), t[3], class .. t[1] .. " not for enemies")
    end
    gun.m.get_weaponGunParameter = class == "app.CH8WeaponGun" and param or nil
    local FB, during = class .. ".fireBullet(via.Ray, System.Boolean)", nil
    local function shot() during = param.f.DiffusionRadius end
    set("No spread", false) fire(FB, { 0, gun }, shot) eq(during, 0.6, class .. " spread")
    set("No spread", true) fire(FB, { 0, gun }, shot) eq(during, 0.0001, class .. " no spread")
    eq(param.f.DiffusionRadius + param.f.Radius, 1.1, "spread restored")
    fire(FB, { 0, enemy_gun }, shot) eq(during, 0.6, "enemy spread")
end
local SH = "app.WeaponGun.shoot(via.Ray, System.Boolean, System.Boolean)"
local function shoot() LOADED = LOADED - 1 end
fire(SH, { 0, gun }, shoot) eq(LOADED, 4, "shot costs a bullet") set("Shots are free", true)
fire(SH, { 0, gun }, shoot) eq(LOADED, 4, "shot refunded") fire(SH, { 0, enemy_gun }, shoot) eq(LOADED, 3, "enemy shot not refunded")
click("Fill##clip") eq(LOADED, 10, "fill clip") click("+25##clip") eq(LOADED, 35, "+25")
HELD = nil click("Fill##clip") clean("no gun: no errors") HELD = gun tick()
slide("MaxLoadNum", 99) eq(param.f.MaxLoadNum, 99, "clip size") slide("Range", 80.0) eq(param.f.Range, 80.0, "range")
click("Reset all guns") eq(param.f.MaxLoadNum + param.f.Range, 60.0, "guns reset")
local RL = "app.PlayerStatus.get_passiveReloadSpeedRate"
eq(fire(RL, {}, gives(1.2)), 1.2, "reload speed") slide("reload_speed", 35.0) eq(fire(RL, {}, gives(1.2)), 35.0, "fast reload")
local RI = "app.Inventory.reduceItem(System.String, System.Int32, System.Boolean)"
eq(fire(RI, { 0, inventory, str("Herb"), 1 }, gives(1)), 1, "items used") set("Unlimited items", true)
local r, skipped = fire(RI, { 0, inventory, str("Herb"), 1 }, gives(0)) eq(r, 1, "item kept: success") eq(skipped, true, "item kept")
r, skipped = fire(RI, { 0, inventory, str("Fuse"), 1 }, gives(1)) eq(skipped, false, "key used up")
r, skipped = fire(RI, { 0, inventory, str("CylinderKey"), 1 }, gives(1)) eq(skipped, true, "lock pick kept")
set("Keep story keys too", true) r, skipped = fire(RI, { 0, inventory, str("Fuse"), 1 }, gives(1)) eq(skipped, true, "key kept on request")

---------------------------------------------------------------- movement and view
local MS = "app.PlayerMovement.getMoveSpeed"
eq(fire(MS, {}, gives(2.0)), 2.0, "speed") slide("move_speed", 2.0) eq(fire(MS, {}, gives(2.0)), 4.0, "double speed")
eq(fire("app.CH9PlayerMovement.getMoveSpeed", {}, gives(2.0)), 4.0, "double speed, Joe")
local BS = "app.PlayerMovement.getMoveDirectionSpeedRate"
eq(fire(BS, {}, gives(0.5)), 0.5, "slow backwards") set("Full speed backwards", true) eq(fire(BS, {}, gives(0.5)), 1.0, "fast backwards")
set("Instant acceleration", true) tick() eq(movement.f._AccelSec, 0.0, "instant acceleration")
set("Instant acceleration", false) tick() eq(movement.f._AccelSec, 0.3, "acceleration restored") eq(movement.f._DeccelSec, 0.4, "deceleration restored")
eq(order.f.IsJogForbidden, true, "restricted") set("Lift restrictions", true) tick() eq(order.f.IsJogForbidden, false, "restrictions lifted")
slide("game_speed", 0.5) eq(TS, 0.5, "slow motion") slide("game_speed", 1.0) eq(TS, 1.0, "normal time")
local SK = "app.PlayerCamera.updateCameraShakeValue"
r, skipped = fire(SK, { 0, camera }) eq(skipped, false, "shake") set("No camera shake", true)
r, skipped = fire(SK, { 0, camera }) eq(skipped, true, "no shake") local ones = 0
for _, v in pairs(camera.floats) do ones = ones + v end eq(ones, 5.0, "five rotations set to none")
set("Stronger aim assist", true) tick() eq(threshold.f.ScreenThreshold, 1000.0, "aim assist")
set("Stronger aim assist", false) tick() eq(threshold.f.ScreenThreshold, 0.25, "aim assist restored")
set("Custom flashlight", true) slide("light_power", 3.0) slide("light_b", 0.0) eq(LAMP, 6.0, "flashlight power") eq(LAMPCOLOR.z, 0.0, "flashlight colour")
set("Custom flashlight", false) tick() eq(LAMP, 2.0, "flashlight restored") eq(LAMPCOLOR, "white", "flashlight colour restored")

---------------------------------------------------------------- teleport
click("Save position") POS = v3(9, 9, 9) click("Load position") eq(POS.x, 1, "load position") eq(WARPROT, "ROT", "keeps the direction")
click("Undo teleport") eq(POS.x, 9, "undo teleport")
PICK = { ["##Area"] = 2 } ui() PICK = { ["##Place"] = 2 } ui() PICK = {} ui()
eq(#labels["##Area"], 8, "eight areas") click("Teleport") eq(math.type(POS.x), "float", "teleported") assert(POS.x ~= 9)

---------------------------------------------------------------- items
tick() ui() eq(table.concat(labels["##Category"], "|"), "Ammo|Key items|Materials|Weapons", "categories")
PICK = { ["##Category"] = 4 } ui() PICK = {} ui() eq(table.concat(labels["##Item"], "|"), "Knife|Knife [CKnife]", "same names told apart")
click("Add to item box") eq(ADDED, "Knife 1 nil", "one weapon to the box") eq(labels["##count"], nil, "no count for weapons") ROOM, ADDED = false, nil click("Add to item box") eq(ADDED, nil, "full box")
click("Add to inventory") eq(GIVEN, "Knife 1,", "one weapon, whatever the count") GIVEN = nil
click("Add to inventory") eq(GIVEN, nil, "weapon already owned") ROOM, ADDED = true, nil click("Add to item box") eq(ADDED, nil, "no second weapon in the box")
OWNED = 0 store(1) click("Add to item box") eq(ADDED, nil, "nor with one in the box")
click("Add to inventory") eq(GIVEN, "Knife 1,", "moved out of the box") eq(in_box(), 0, "box let go") eq(OWNED, 1, "in the inventory") eq(ROUNDS, rounds, "rounds kept")
OWNED, ROUNDS = 0, nil store(1, 1) click("Add to inventory") eq(OWNED, 1, "one of two moved") eq(#STORED, 1, "the other stays") eq(ROUNDS, rounds, "its own rounds")
OWNED = 0 store(10) click("Add to inventory") eq(OWNED, 1, "one of a pile moved") eq(in_box(), 9, "the pile stays") clean("move: no errors")
OWNED, REFUSE = 0, true store(1, 1) click("Add to inventory") eq(in_box(), 2, "all put back when the game refuses") eq(OWNED, 0, "none moved") REFUSE = nil
SPACE = 0 click("Add to inventory") eq(in_box(), 2, "stays in the box without room") SPACE, STORED, GIVEN = 100, {}, nil
PICK = { ["##Category"] = 1 } ui() PICK = {} SLIDE = { ["##count"] = 70 } ui() SLIDE = {}
BAGOPEN = true click("Add to inventory") eq(GIVEN, nil, "not with the bag open") BAGOPEN = nil
click("Add to inventory") eq(GIVEN, "HandgunBullet 30,HandgunBullet 30,HandgunBullet 10,", "stack by stack") GIVEN = nil
click("Add to inventory") eq(GIVEN, "HandgunBullet 30,", "stops when full") eq(OWNED, 100, "filled") GIVEN = nil
click("Add to inventory") eq(GIVEN, nil, "no room") clean("inventory: no errors")
click("Open item box") eq(BOXES, nil, "box stays shut when the inventory would")
CANOPEN = true click("Open item box") eq(BOXES, "0 1.0", "box opened") clean("item box: no errors")
BOXES = nil tap(0x6F) tick() eq(BOXES, "0 1.0", "box opened by hotkey")
local function save_in(chapter) SAVES = nil manager.m.get_CurrentChapter = chapter click("Open tape recorder (save)") return SAVES end
eq(save_in(5), "main 2", "save menu in the story") eq(save_in(35), "hero 2", "in Not a Hero")
eq(save_in(37), nil, "End of Zoe asks its own check") CANOPEN9 = true eq(save_in(37), "zoe 1", "in End of Zoe") CANOPEN9 = nil
eq(save_in(31), nil, "not in 21") eq(save_in(20), nil, "nor in Jack's 55th Birthday") eq(save_in(7), nil, "nor in a tape")
SAVEOPEN = true eq(save_in(5), nil, "not while it is open") SAVEOPEN = nil
CANOPEN = nil eq(save_in(5), nil, "nor when the inventory cannot open") CANOPEN = true clean("save menu: no errors")

local function movie(kind, full, state)
    return obj("video", { IsFullControl = full, IsCutinCancel = false, IsOneButtonCancel = false, VideoType = kind, IsMovieCancel = false },
        { getMovieState = state })
end
local film, tv, title, over = movie(0, true, 2), movie(0, false, 2), movie(1, true, 2), movie(0, true, 4)
TRAPS["app.VideoControl"] = { film, tv, title, over } TS = nil click("Skip current cutscene")
eq(film.f.IsMovieCancel, true, "movie skipped") eq(tv.f.IsMovieCancel, false, "not a screen in the world")
eq(title.f.IsMovieCancel, false, "nor the title movie") eq(over.f.IsMovieCancel, false, "nor one that ended") eq(TS, nil, "time as usual")
TRAPS["app.VideoControl"] = nil click("Skip current cutscene") tick() eq(TS, nil, "nothing to skip")
draw = { filled_rect = function(_, _, w) COVER = w end, text = function() end }
local function thing_below(name, valid, child)
    local go = obj(name, {}, { get_Valid = valid })
    local at = obj("transform", {}, { get_Child = child or NIL, get_Next = NIL, get_GameObject = go })
    if not child then at.m.get_Child = function() end end
    at.m.get_Next = function() end go.m.get_Transform = at
    return go, at
end
local head, head_at = thing_below("head", true) local actor, gone = thing_below("actor", true, head_at), thing_below("gone", false)
local stage = thing_below("stage", true)
local setting = obj("setting", { EventActions = list { obj("action", {}, { get_GameObject = stage, get_actionTargetObj = actor }),
    obj("action", {}, { get_GameObject = stage, get_actionTargetObj = gone }) } }, { get_GameObject = stage, get_rootObject = function() end })
TRAPS["app.GameEventController"] = { obj("running", {}, { get_eventSetting = setting }) }
S["app.MessageSystem"] = obj("messages", {}, { requestEndAllMessage = function() SILENT = (SILENT or 0) + 1 end })
transform.m.get_Child = function() end
EVENT = true click("Skip current cutscene") tick() eq(TS, 50.0, "scene skipped fast") eq(MUTED, true, "new voices muted") cbs.on_frame() eq(COVER, 1920, "screen covered") assert(SILENT > 0)
assert(HUSHED[actor] and HUSHED[head] and HUSHED[stage] and HUSHED[player_go], "sounds of the scene stopped") eq(HUSHED[gone], nil, "destroyed object left alone")
film.f.IsMovieCancel = false TRAPS["app.VideoControl"] = { film } tick() eq(film.f.IsMovieCancel, true, "movie inside the scene skipped")
EVENT = false tick() tick() eq(TS, 1.0, "normal speed after the scene") eq(MUTED, false, "voices back") COVER = nil cbs.on_frame() eq(COVER, nil, "screen back") EVENT = true tick() eq(TS, 1.0, "the next scene plays")
click("Skip current cutscene") tick() eq(TS, 50.0, "skipping") click("Skip current cutscene") tick() eq(TS, 1.0, "stopped by the same button")
click("Skip current cutscene") for _ = 1, 70 do tick() end eq(TS, 1.0, "gives up on a scene that does not end")
click("Skip current cutscene") tick() PLAYING = false tick() tick() eq(TS, 1.0, "stops when the player is gone") PLAYING = true
EVENT = nil TRAPS["app.VideoControl"], TRAPS["app.GameEventController"], S["app.MessageSystem"] = nil, nil, nil tick() clean("skipping: no errors")
S["app.CH8SettingSkill_Item"] = obj("skills", {}, {
    checkDLCItems = function() SKILLS = "check " end, openItemBox = function() SKILLS = SKILLS .. "open" end,
})
click("Open item box") eq(SKILLS, "check open", "Not a Hero extras") S["app.CH8SettingSkill_Item"] = nil
click("Fill##Inventory1") eq(COUNT, 30, "fill stack") click("+10##Item box1") eq(boxed.f.Num, 12, "box count") click("Size 3") eq(SIZE, 2, "size")

---------------------------------------------------------------- world
local MF, IC = "app.MapManager.get_MapFullOpen", "app.ItemHereIcon.calcFadeVal"
eq(fire(MF, {}, gives(0)), 0, "map") set("Full map", true) eq(fire(MF, {}, gives(0)), 1, "full map")
local door, seen = obj("door", { IsLocked = true }), nil
local function push() seen = door.f.IsLocked end
fire("app.DoorPush.setInteract", { 0, door }, push) eq(seen, true, "locked") set("Open locked doors", true)
fire("app.DoorPush.setInteract", { 0, door }, push) eq(seen, false, "opens") eq(door.f.IsLocked, true, "lock restored")
set("Item vision", true) tick() eq(VISION[2], 0.0, "vision started") eq(manager.f.MegusuriRangeSq, 100000.0, "vision range")
eq(manager.f.MegusuriTime, 0.0, "vision stays") eq(fire(IC, {}, gives(0.2)), 1.0, "icons fully visible")
set("Item vision", false) tick() eq(VISIONEND, false, "vision ended") eq(manager.f.MegusuriRangeSq, 100.0, "range restored")
VISIONEND = nil tick() eq(VISIONEND, nil, "vision ended once")
set("Highlight interactables", true) tick() tick() eq(thing.f.CameraInDistMaxSq, 2000000.0, "seen from afar, once") eq(icon.f.FarCameraInDistSq, 4000000.0, "icon")
THINGS[1] = nil tick() eq(thing.f.CameraInDistMaxSq, 2.0, "unlisted: restored") THINGS[1] = thing tick()
set("Highlight interactables", false) tick() eq(icon.f.FarCameraInDistSq, 4.0, "highlight restored")
click("Madhouse##difficulty") eq(manager.f.GameDifficulty, 2, "difficulty")
click("Reset##time") eq(manager.f.LastSavePlayTime, 0.0, "play time") click("Reset##restarts") eq(manager.f.RestartCount, 0, "restarts")
clean("no errors so far")

---------------------------------------------------------------- enemies
local TH = "app.AI.ThinkBase.updateThinkOff"
local function joint(name, y) return obj("joint", {}, { get_Name = name, get_Position = v3(0, y, -5) }) end
local body = obj("enemy transform", {}, { get_Position = v3(0, 0, -5), get_Joints = array { joint("Head", 1.8), joint("spine_1", 1.2) } })
body.m.get_Root = body
local HERE = true
local enemy_go = obj("enemy go", {}, { get_Valid = function() return HERE end, get_Draw = true, get_Name = "Em4000_01", get_Transform = body,
    set_TimeScale = function(n) ETS = n end })
local thinker = obj("think", { IsThinkOff = false, ["<status>k__BackingField"] = obj("es", {
    ["<enemyDamageController>k__BackingField"] = enemy_damage, ["<enemyActionController>k__BackingField"] = NIL }) },
    { get_GameObject = enemy_go }, { ["app.EnemyThinkBase"] = true })
r, skipped = fire(TH, { 0, thinker }) eq(skipped, false, "AI on") set("Enemy AI off", true)
r, skipped = fire(TH, { 0, thinker }) eq(skipped, true, "AI off") eq(thinker.f.IsThinkOff, true, "AI marked off") set("Enemy AI off", false)
set("Freeze enemies", true) tick() eq(ETS, 0.0, "frozen") tap(0x6D) tick() eq(ETS, 1.0, "unfrozen")

local shapes = {}
draw = setmetatable({ world_to_screen = function(p) return { x = 500 + p.x, y = 500 - p.y * 100 } end },
    { __index = function(_, n) return function(...) shapes[#shapes + 1] = { n, ... } end end })
local function drawn(kind)
    shapes = {} cbs.on_application_entry() cbs.on_frame()
    local n, text = 0, nil
    for _, s in ipairs(shapes) do if s[1] == kind then n, text = n + 1, s[2] end end
    return n, text
end
local collider = obj("collider", {}, { get_GameObject = enemy_go })
rays.EffectCheckBullet, rays.DamageCheckDefault = { collider }, { collider }
eq(drawn("outline_rect"), 0, "ESP off") set("ESP", true) tick() tick() eq(drawn("outline_rect"), 1, "ESP box")
eq(select(2, drawn("text")), "Molded  5 m  100 / 100", "ESP label")
EVENT = true eq(drawn("outline_rect"), 0, "ESP hidden in events") EVENT = false
enemy_info.f.Health = 0.0 eq(drawn("outline_rect"), 0, "dead: no box") enemy_info.f.Health = 100.0
set("Aimbot", true) tick() eq(camera.f.AdditionalVerticalRotation, 0.0, "aimbot waits for aiming")
AIMING = true tick() tick() assert(camera.f.AdditionalVerticalRotation < 0.0, "aims up") eq(camera.f.AdditionalHorizontalRotation, 0.0, "straight ahead")
local AR = "app.PlayerGun.checkAttackRightCommand"
eq(fire(AR, {}, gives(0)), 0, "no trigger") set("Triggerbot", true) tick() eq(fire(AR, {}, gives(0)), 1, "fires")
tick() eq(fire(AR, {}, gives(0)), 0, "lets go") LOADED = 0 tick() tick() eq(fire(AR, {}, gives(0)), 0, "empty gun") LOADED = 5
rays.EffectCheckBullet = { obj("wall", {}, { get_GameObject = obj("wall go", {}, { get_Valid = true, get_Transform = obj("wt", {}, { get_Root = NIL }) }) }) }
tick() tick() eq(fire(AR, {}, gives(0)), 0, "wall in between")
rays.EffectCheckBullet = { collider } set("Triggerbot", false)
local function shoot(who) -- fires from the camera, straight ahead; returns the height the shot turns to
    local ray = obj("ray") ray.floats = { [0] = 0.0, [4] = 1.0, [8] = 0.0, [0x10] = 0.0, [0x14] = 0.0, [0x18] = -1.0 }
    local up
    fire("app.WeaponGun.fireBullet(via.Ray, System.Boolean)", { 0, who, ray.addr, 1 }, function(args)
        up = ptr[args[3]].floats[0x14] / -ptr[args[3]].floats[0x18] return 0
    end)
    eq(ray.floats[0x14], 0.0, "the game's own ray untouched")
    return math.floor(up * 5 * 100 + 0.5) / 100
end
tick() tick() eq(shoot(gun), 0.0, "aimbot leaves the shot alone")
set("Silent aim", true) camera.f.AdditionalVerticalRotation = 0.0 tick() tick()
eq(camera.f.AdditionalVerticalRotation, 0.0, "silent: view stays") eq(shoot(gun), 0.8, "silent: shot goes to the head")
eq(shoot(enemy_gun), 0.0, "silent: enemy guns untouched")
local cylinder = obj("cylinder", {}, { get_Valid = true, get_Components = array { obj("hits", {}, {}, { ["app.Collision.HitController"] = true }) } })
local stand = obj("ct", {}, { get_GameObject = cylinder }) stand.m.get_Root = stand cylinder.m.get_Transform = stand
local cylinder_hit = obj("collider", {}, { get_GameObject = cylinder })
-- The bullet filter meets the cylinder too, so the enemy only counts without the visibility check.
set("Only visible", false) rays.DamageCheckDefault, rays.EffectCheckBullet = { cylinder_hit, collider }, { cylinder_hit }
tick() tick() eq(shoot(gun), 0.0, "silent: cylinder under the crosshair")
do -- the engine still lists an object that was just destroyed
    local gone = obj("gone", {}, { get_GameObject = function() error("sol_lua_push: 2071668662672 is not a managed object", 0) end })
    rays.DamageCheckDefault, rays.EffectCheckBullet = { gone, cylinder_hit }, { gone, cylinder_hit }
    tick() tick() eq(shoot(gun), 0.0, "destroyed object in the ray skipped") clean("destroyed object: no error")
    cylinder.m.get_Valid = false tick() tick() eq(shoot(gun), 0.8, "invalid object in the ray skipped") cylinder.m.get_Valid = true
    rays.EffectCheckBullet = { cylinder_hit }
end
rays.DamageCheckDefault = { collider, cylinder_hit } tick() tick() eq(shoot(gun), 0.8, "silent: enemy in front of it")
cylinder.m.get_Components = array {} rays.DamageCheckDefault = { cylinder_hit } tick() tick() eq(shoot(gun), 0.8, "silent: plain scenery ignored")
AIMING = false tick() eq(shoot(gun), 0.0, "silent: only while aiming") AIMING = true tick()
enemy_info.f.Health = 0.0 eq(shoot(gun), 0.0, "silent: not at the dead") enemy_info.f.Health = 100.0
-- Triggerbot with silent aim. The trigger is let go every other frame, so look at two.
local function fires()
    local n = 0
    for _ = 1, 2 do tick() n = n + fire(AR, {}, gives(0)) end
    return n > 0
end
set("Triggerbot", true) rays.DamageCheckDefault, rays.EffectCheckBullet = {}, { collider } tick() tick()
eq(fires(), true, "silent trigger: enemy off the crosshair")
rays.EffectCheckBullet = { cylinder_hit } tick() tick() eq(fires(), false, "silent trigger: not at walls")
cylinder.m.get_Components = array { obj("hits", {}, {}, { ["app.Collision.HitController"] = true }) }
rays.DamageCheckDefault = { cylinder_hit } tick() tick() eq(fires(), false, "silent trigger: not at objects")
rays.DamageCheckDefault, rays.EffectCheckBullet = {}, { collider } AIMING = false tick() eq(fires(), false, "silent trigger: only while aiming")
AIMING = true set("Silent aim", false) tick() eq(fires(), false, "without silent aim: only under the crosshair") set("Triggerbot", false)
set("Only visible", true) rays.DamageCheckDefault = { collider } clean("silent aim: no errors")
HERE = false tick() tick() eq(drawn("outline_rect"), 0, "gone enemy dropped")
do -- traps
    local valid, shown = true, true
    local function at(x) return obj("trap go", {}, { get_Valid = function() return valid end, get_Draw = function() return shown end,
        get_Update = function() return shown end, get_Transform = obj("t", {}, { get_Position = v3(x, 1, -5) }) }) end
    local function trap(kind, fields, x) return obj(kind, fields, { get_GameObject = at(x) }) end
    local function search() for _ = 1, 30 do tick() end end
    local state = "Wait"
    local tracker = obj("fsm", {}, { getCurrentStateName = function() return state end })
    local core = obj("hit", {}, { get_GameObject = at(1) })
    local crate = trap("crate", { OilcanType = 1, IsExplosion = false }, 0)
    local laser = trap("laser", { coreState = 0, wireState = 0, CoreHitController = NIL }, 0)
    local gas = trap("gas", { BombRno = 0 }, 0)
    TRAPS["app.WireTrap"] = { trap("wire", { FsmStateTracker = tracker, CoreHitController = core }, 0) }
    search() eq(drawn("outline_rect"), 1, "trap box") eq(select(2, drawn("text")), "Tripwire  5 m", "trap label")
    state = "Explosion" eq(drawn("outline_rect"), 0, "exploded tripwire gone") state = "Wait"
    EVENT = true eq(drawn("outline_rect"), 0, "traps hidden in events") EVENT = false
    shown = false eq(drawn("outline_rect"), 0, "switched off trap hidden") shown = true
    valid = false eq(drawn("outline_rect"), 0, "unloaded trap hidden") valid = true
    TRAPS = { ["app.Oilcan"] = { crate, trap("can", { OilcanType = 0, IsExplosion = false }, 0) } }
    search() eq(drawn("outline_rect"), 1, "trapped crate, not the oil can") eq(select(2, drawn("text")), "Trapped crate  5 m", "crate label")
    crate.f.IsExplosion = true eq(drawn("outline_rect"), 0, "exploded crate gone") crate.f.IsExplosion = false
    TRAPS["app.BombBoxControlIMD"] = { trap("box", { IsUsed = false, MyOilcan = crate }, 0) } search() eq(drawn("outline_rect"), 1, "crate not listed twice")
    TRAPS = { ["app.CH8InfraredTrap"] = { laser }, ["app.GasBomb"] = { gas } } search() eq(drawn("outline_rect"), 2, "laser and gas")
    laser.f.wireState = 2 gas.f.BombRno = 3 eq(drawn("outline_rect"), 0, "laser off, gas used up")
    TRAPS = { ["app.CH9Bomb"] = { trap("ch9", { BombType = 1, IsExplosion = false }, 0) }, ["app.CH8Gunturret"] = { trap("gun", { IsBroken = false }, 0) },
        ["app.CH9MoldTrap"] = { trap("mold", {}, 0) }, ["app.CH9GasBomb"] = { trap("gas9", { _FsmStateTracker = tracker }, 0) } }
    search() eq(drawn("outline_rect"), 4, "End of Zoe traps and turret")
    set("Traps", false) tick() eq(drawn("outline_rect"), 0, "traps off") local n = SEARCHED search() eq(SEARCHED, n, "no search when off")
    set("Traps", true) TRAPS = {} search()
end clean("enemies: no errors")

---------------------------------------------------------------- crosshair
do
    local played, looks, color = {}, nil, 2
    local panel = obj("panel", {}, { set_Scale = function(v) looks = v end, set_ColorScale = function(v) color = v end })
    local kinds = {}
    for i = 0, 6 do kinds[i + 1] = obj("kind", { WeaponType = i }) end
    local OPEN = true
    local gui = obj("reticle", { _WeaponTypeDatas = list(kinds), _ItemDataID = "Handgun_M19", _ActiveWeaponTypeData = kinds[1],
        TypeElement = obj("cache", {}, { get_Element = panel }), ReticleColor = 2, ReticleDisplay = 1 },
        { get_Valid = true, get_IsOpen = function() return OPEN end, isShow = true })
    local FIND, G = "app.ReticleGUI.findWeaponTypeData", "app.ReticleGUI."
    local function find(native) return ptr[to_int(fire(FIND, { 0, gui }, function() return native.addr end))] end
    for _, n in ipairs { "notifyHold", "notifyCasualHold", "notifyFiring" } do
        gui.m[n] = function() fire(G .. n, { 0, gui }, function() played[#played + 1] = n return 0 end) end
    end
    gui.m.notifyNoHold = function() played[#played + 1] = "notifyNoHold" end
    gui.m.setWeaponItemID = function(id) assert(id.m.ToString == "Handgun_M19") gui.f._ActiveWeaponTypeData = find(kinds[1]) end
    gui.m.applyReticleColor = function(v) fire(G .. "applyReticleColor", { 0, gui, v }, function(a) gui.f.ReticleColor = a[3] return 0 end) end
    local controller = obj("prc", { ReticleGUI = gui, ReticleState = 3 }, {}, { ["app.PlayerReticleController"] = true })
    local function plays(n) played = {} gui:call(n) return table.concat(played, ",") end
    local function pick(i) PICK = { ["##Crosshair"] = i } ui() PICK = {} played = {} tick() end
    RETICLE = controller for _ = 1, 3 do tick() end
    eq(find(kinds[3]), kinds[3], "crosshair unchanged by default") eq(looks, nil, "not styled by default") eq(#played, 0, "not set up again")
    pick(4) eq(gui.f._ActiveWeaponTypeData, kinds[3], "shotgun crosshair at once") eq(played[1], "notifyHold", "with its state")
    eq(find(kinds[6]), kinds[3], "for every gun") eq(fire(FIND, { 0, gui }, gives(0)), 0, "items without a crosshair keep none")
    pick(1) eq(gui.f._ActiveWeaponTypeData, kinds[1], "default is back")
    eq(plays("notifyFiring"), "notifyFiring", "firing look as usual")
    click("Always not aiming##crosshair_look") eq(played[#played], "notifyCasualHold", "look applied at once")
    eq(plays("notifyHold"), "notifyCasualHold", "never the aiming look") eq(plays("notifyFiring"), "notifyCasualHold", "no kick")
    click("Always aiming##crosshair_look") eq(plays("notifyCasualHold"), "notifyHold", "always the aiming look")
    click("Game default##crosshair_look") eq(plays("notifyCasualHold"), "notifyCasualHold", "looks back to default")
    slide("crosshair_width", 2.0) eq(looks.x, 2.0, "stretched") eq(looks.y, 1.0, "in width only") slide("crosshair_width", 1.0) eq(looks.x, 1.0, "and back")
    set("Fixed size", true) tick() eq(plays("notifyCasualHold"), "notifyHold", "fixed size: one look") eq(plays("notifyFiring"), "notifyHold", "fixed size: no kick")
    eq(looks.x, 1.0, "size 0: as when aiming") slide("crosshair_size", 0.5) eq(looks.x, 1.5, "larger") eq(looks.y, 1.5, "both ways")
    set("Fixed size", false) tick() eq(looks.x, 1.0, "size back") eq(plays("notifyFiring"), "notifyFiring", "kick back")
    set("Custom color", true) tick() eq(gui.f.ReticleColor, 0, "white below our color") eq(color.y, 1.0, "colored") eq(color.x, 0.0, "cyan")
    PICK = { ["##crosshair_color"] = v3(0.5, 0.25, 0.75) } ui() PICK = {} tick() eq(color.z, 0.75, "picked color") eq(saved.crosshair_r, 0.5, "color saved")
    gui:call("applyReticleColor", 3) eq(gui.f.ReticleColor, 0, "white after a change in the options")
    set("Custom color", false) tick() eq(gui.f.ReticleColor, 3, "the option's color is back") eq(color.x, 1.0, "no longer colored")
    DRAW = true
    local function shown() DRAW = false tick() local n = drawn("filled_rect") DRAW = true return n end
    eq(shown(), 0, "nothing drawn for the game's own") pick(9) eq(shown(), 8, "custom: four lines with outlines") eq(color.w, 0.0, "the game's hidden")
    eq(find(kinds[3]), kinds[3], "custom: type untouched")
    controller.f.ReticleState = 1 eq(shown(), 0, "not with the gun down") gui.f.ReticleDisplay = 0 eq(shown(), 8, "unless the game's option says so")
    controller.f.ReticleState = 0 eq(shown(), 0, "hidden state") controller.f.ReticleState = 3
    PAUSED = true eq(shown(), 0, "not in the pause menu") PAUSED = nil OPEN = false eq(shown(), 0, "not when closed") OPEN = true
    EVENT = true eq(shown(), 0, "not in events") EVENT = false set("No top line", true) eq(shown(), 6, "three lines") set("No top line", false)
    slide("crosshair_dot", 4.0) shown() eq((drawn("filled_circle")), 2, "dot") slide("crosshair_dot", 0.0)
    set("Rave mode", true) eq(shown(), 8, "rave") set("Rave mode", false)
    cbs.on_script_reset() eq(color.w, 1.0, "reset: shown again") eq(gui.f.ReticleColor, 3, "reset: color")
    pick(1) controller.f.ReticleGUI = NIL tick() RETICLE = nil clean("crosshair: no errors")
end

---------------------------------------------------------------- DLC
local CS = "app.CardGameMaster.calcSum"
local BET = "app.CardGameMaster.calcPlayerBetAdd"
local function lost_round() -- setResult: base bet 1, and never less than 0
    local add
    fire("app.CardGameMaster.setResult", {}, function() add = fire(BET, {}, gives(2)) return 0 end)
    return math.max(0, 1 + (add >= 0x80000000 and add - 0x100000000 or add))
end
eq(lost_round(), 3, "a lost round costs") set("Losing costs you nothing", true) eq(lost_round(), 0, "a lost round costs nothing")
eq(fire(BET, {}, gives(2)), 2, "the bet on show stays") set("Losing costs you nothing", false) eq(lost_round(), 3, "costs again")
eq(fire(CS, { 0, 0, 2, 0 }, gives(14)), 14, "card total") set("Set your total", true) eq(fire(CS, { 0, 0, 2, 0 }, gives(14)), 21, "21")
slide("card_player_sum", 17) eq(fire(CS, { 0, 0, 2, 0 }, gives(14)), 17, "17") eq(fire(CS, { 0, 0, 1, 1 }, gives(14)), 14, "opponent untouched")
set("Reveal the opponent's total", true) eq(fire(CS, { 0, 0, 1, 1 }, function(a) return a[4] end), 0, "face-down card counted")
set("Opponent always busts", true) eq(fire(CS, { 0, 0, 1, 1 }, gives(14)), 1053, "bust")
local master = obj("master") S["app.CardGameManager"] = obj("cards", { NowMaster = master,
    ItemTypeData = obj("types", { ItemTypeDataParamList = list {
        obj("t", { ItemType = 0 }, { get_itemTypeStr = str("NoUse") }), obj("t", { ItemType = 30 }, { get_itemTypeStr = str("Draw_2") }),
        obj("t", { ItemType = 55 }, { get_itemTypeStr = str("Remove") }), obj("t", { ItemType = 12 }, { get_itemTypeStr = str("BetUp_2p") }), obj("t", { ItemType = 11 }, { get_itemTypeStr = str("BetUp_2") }), obj("t", { ItemType = 20 }, { get_itemTypeStr = str("BetUp_21") }), obj("t", { ItemType = 99 }, { get_itemTypeStr = str("Unknown") }) } }) },
    { addPlayerHandItemList = function(t) HAND = (HAND or "") .. t .. "," end })
DATA.NoUse, DATA.Draw_2, DATA.Remove = item_data(0, "None", 1), item_data(0, "2 Card", 1), item_data(0, "Remove", 1)
local loaded, loadable = true, true
local card = obj("prefab", {}, { get_Ready = function() return loaded end, get_Exist = function() return loadable end,
    set_Standby = function() if loadable then loaded = true end end })
DATA.BetUp_2, DATA.BetUp_2p = item_data(0, "Two-Up", 1), item_data(0, "Two-Up", 1)
for _, id in ipairs { "BetUp_2", "BetUp_2p", "NoUse", "Draw_2" } do DATA[id].f.ManualMsg = "" end
DATA.Remove.f.ManualMsg = "Takes <b>100%</b> of\nit."
for _, id in ipairs { "BetUp_2", "BetUp_2p", "NoUse", "Draw_2", "Remove" } do DATA[id].f.ItemPrefab = card end
DATA.BetUp_21 = item_data(0, "21 Up", 1) DATA.BetUp_21.f.ItemPrefab = obj("prefab", {}, { get_Ready = false, get_Exist = false })
inventory.m["isAddItem(System.String, System.Int32)"] = 0
inventory.m.getEmptySlotNum = function() return SPACE - OWNED end
OWNED, SPACE, GIVEN = 0, 2, nil for _ = 1, 30 do tick() end click("2 Card##Trump card") MENU, TIPS, HOVER = {}, {}, true ui() HOVER = false
assert(TIPS["Takes 100 percent of it."], "the game's own description") assert(LIST_H >= 23 * #MENU and LIST_H <= 24 * #MENU, "the list is as high as its entries")
eq(table.concat(MENU, "|"), "2 Card|Remove|Two-Up|Two-Up (Draw 1)", "trump cards the game knows")
CHOOSE = "Remove" ui() CHOOSE = nil eq(POPUP, nil, "list closed") ui() assert(labels["Remove##Trump card"], "picked")
local plain, drawn_text = imgui.get_window_draw_list, {}
imgui.get_window_draw_list = function() return setmetatable({ add_text = function(_, _, _, s) drawn_text[s] = true end,
    add_triangle_filled = function(_, a, b, c, color) assert(a[1] < c[1] and c[1] < b[1] and a[2] < c[2] and color) ARROW = true end }, { __index = canvas }) end
CLICK = { ["##Trump card"] = true } ui() CLICK = {} assert(POPUP and ARROW and drawn_text.Remove, "drawn like a combo")
CHOOSE = "2 Card" ui() CHOOSE = "Remove" CLICK = { ["##Trump card"] = true } ui() CLICK = {} ui() CHOOSE = nil
imgui.get_window_draw_list = plain ui() assert(labels["Remove##Trump card"], "picked in the drawn list") clean("drawn list: no errors")
BAGOPEN = true click("Add trump card") eq(HAND, nil, "not with the hand open") BAGOPEN = nil
click("Add trump card") eq(GIVEN, "Remove 1,", "card in the inventory") eq(HAND, "55,", "and in the hand")
click("Add trump card") click("Add trump card") eq(HAND, "55,55,", "stops when full")
OWNED, loaded = 0, false click("Add trump card") tick() eq(HAND, "55,55,55,", "loaded first, then given") clean("trump cards: loaded")
OWNED, loaded, loadable, REFUSE = 0, false, false, true click("Add trump card") for _ = 1, 10 do tick() end
eq(HAND, "55,55,55,", "gives up on a card that does not load") assert(ERR:find("Remove refused: ready false")) ERR = nil loaded, loadable, REFUSE = true, true, nil
OWNED = 0 S["app.CardGameManager"].f.NowMaster = NIL click("Add trump card") eq(HAND, "55,55,55,", "only during a game")
S["app.CardGameManager"].f.NowMaster = master SPACE, GIVEN = 100, nil clean("trump cards: no errors")
local gimmick = obj("gimmick", {}, { set_isMotherCheckOK = function(v) NOTICED = v end })
fire("app.BedRoom.BedRoomMonitoringGimick.checkGimickState", { 0, gimmick }) eq(NOTICED, nil, "she looks")
set("Marguerite never notices", true) fire("app.BedRoom.BedRoomMonitoringGimick.checkGimickState", { 0, gimmick }) eq(NOTICED, true, "never notices")
S["app.BedRoom.BedRoomManager"] = obj("bed", { CurrentDamageCount = 2, MotherReturnTimer = obj("timer", {}, { set_isSet = NIL, forceOver = function() CAME = true end }) })
click("Make her come now") eq(CAME, true, "she comes")
local bed = S["app.BedRoom.BedRoomManager"]
tick() eq(bed.f.CurrentDamageCount, 2, "meals count") set("God mode", true) tick() eq(bed.f.CurrentDamageCount, 0, "meals forgotten in god mode")
set("God mode", false) clean("meals: no errors")
local gauge = obj("gauge", { IsCharging = true, ChargeLevel = 0 }) gauge.m.setChargeLevel = function(n) gauge.f.ChargeLevel = n end
local GU, RW = "app.CH9GauntletChargeGauge.update", "app.CH9WeaponThrowable.reduceWeapon"
local function charge(held) gauge.f.IsCharging, gauge.f.ChargeLevel = held, 0 fire(GU, { 0, gauge }, function() gauge.f.IsCharging = false end) return gauge.f.ChargeLevel end
eq(charge(true), 0, "charges slowly") set("Gauntlets charge instantly", true) eq(charge(true), 2, "charged at once") eq(charge(false), 0, "only while held")
local MC, RM, FRAME = "app.CH9PlayerMelee.<>c__DisplayClass70_0.<processMeleeChargeStart>b__", "app.SequenceController.requestMessage", 0.0
local FRAME2, SPEED2, FRAME3 = 0.0, 1.0, 7.0
second_layer = obj("layer", {}, { get_MotionID = 207, get_MotionBankID = 9, set_Frame = function(f) FRAME2 = f end, get_Speed = function() return SPEED2 end, set_Speed = function(v) SPEED2 = v end })
other_layer = obj("layer", {}, { get_MotionID = 1, get_MotionBankID = 9, set_Frame = function(f) FRAME3 = f end })
local charge_layer = obj("layer", {}, { get_MotionID = 207, get_MotionBankID = 9, get_Frame = function() return FRAME end, set_Frame = function(f) FRAME = f end, get_EndFrame = 239.0,
    get_Interpolating = function() return BLENDING end, get_InterpolationCountDownFrame = 9.0, get_InterpolationFrame = 10.0 })
local melee = obj("melee", { Motion = obj("motion", {}, { getLayer = function(i) return ({ [0] = other_layer, charge_layer, second_layer })[i] end, getLayerCount = 3 }) })
local step, track = obj("step", { ["<>4__this"] = melee }), obj("track") track.words = {}
local base = sdk.find_type_definition("app.SequenceTrackObject.MessageTrack"):get_field("MessageID"):get_offset_from_base()
function track:read_dword(at) return self.words[(at - base) // 4 + 1] end
function track:write_dword(at, v) self.words[(at - base) // 4 + 1] = v end
local LINES = { charging = { 0xc16b53f8, 0x4bdf3f06, 0x3c58688b, 0x65bc85c6 }, complete = { 0x88419afd, 0x4991613d, 0x2e15bea6, 0xbf09c548 }, other = { 1, 2, 3, 4 } }
local function say(line) track.words = { table.unpack(LINES[line]) } local heard = "nothing"
    fire(RM, { 0, obj("sequence"), track }, function() for n, w in pairs(LINES) do if table.concat(w, " ") == table.concat(track.words, " ") then heard = n end end end)
    eq(table.concat(track.words, " "), table.concat(LINES[line], " "), "track put back") return heard end
local function wind_up(from) FRAME = from or 5.0 fire(MC .. "0", { 0, step }) fire(MC .. "1", { 0, step, obj("arg", { LayerIndex = 1 }) }) return FRAME end
eq(wind_up(), 180.0, "begins with the fist back") eq(say("charging"), "complete", "says complete") eq(say("charging"), "nothing", "once") eq(say("complete"), "nothing", "and not again at the top")
local function go_on(at) FRAME = at fire(MC .. "1", { 0, step, obj("arg", { LayerIndex = 1 }) }) return FRAME end
eq(go_on(184.0), 184.0, "full charge is heard") BLENDING = true eq(go_on(186.0), 185.0, "the blend ends first") BLENDING = false eq(go_on(190.0), 238.0, "then the held pose") eq(go_on(238.5), 238.5, "once") eq(say("other"), "other", "other lines stay")
eq(wind_up(190.0), 190.0, "never back") eq(say("charging"), "complete", "next punch")
set("Gauntlets charge instantly", false) eq(wind_up(), 5.0, "normal when off") eq(say("charging"), "charging", "charging when off") eq(say("complete"), "complete", "complete when off")
set("Gauntlets charge instantly", true) clean("gauntlet voice: no errors")
local SPEED = 1.25 charge_layer.m.get_Speed = function() return SPEED end charge_layer.m.set_Speed = function(v) SPEED = v end
local function hold() fire("app.CH9PlayerMelee.<>c__DisplayClass71_0.<processMeleeChargeLoop>b__1", { 0, step, obj("arg", { LayerIndex = 1 }) }) end
FRAME = 0.0 hold() eq(SPEED, 0.0, "arm held still") eq(FRAME, 103.0, "in the steadiest pose") eq(FRAME2, 103.0, "on every layer with it") eq(SPEED2, 0.0, "both stopped") eq(FRAME3, 7.0, "not the others") FRAME = 104.0 hold() eq(FRAME, 103.0, "and put back") tick() hold() tick() hold() eq(SPEED, 0.0, "as long as it is held")
tick() eq(SPEED, 0.0, "one frame later") tick() eq(SPEED, 1.25, "moves again when let go") eq(SPEED2, 1.0, "both") tick() eq(SPEED, 1.25, "left alone then")
hold() eq(SPEED, 0.0, "next punch") set("Gauntlets charge instantly", false) hold() tick() hold() tick() eq(SPEED, 1.25, "moves when switched off") hold() eq(SPEED, 1.25, "shakes when off")
set("Gauntlets charge instantly", true) hold() cbs.on_script_reset() eq(SPEED, 1.25, "moves when scripts are reset") clean("held arm: no errors")
r, skipped = fire(RW, { 0, gauge }) eq(skipped, false, "throwable used up") set("Unlimited throwing weapons", true)
r, skipped = fire(RW, { 0, gauge }) eq(skipped, true, "throwable kept") local plain_type = status.get_type_definition
status.get_type_definition = function(self) local t = plain_type(self)
    return { is_a = function(_, n) return n == "app.CH9PlayerStatus" or t:is_a(n) end } end
DATA.CH9_WP001, OWNED, SPACE, STORED, GIVEN = item_data(1, "AMG-78", 1), 0, 100, {}, nil
for _ = 1, 3 do tick() end click("AMG-78") eq(GIVEN, "CH9_WP001 1,", "gauntlet added") status.get_type_definition, GIVEN = plain_type, nil
clean("End of Zoe: no errors")
local AJ, SJ, SCRAP = "app.PlayerJunkPartsManager.addJunkParts", "app.PlayerJunkPartsManager.subJunkParts", 0
local function add(a) SCRAP = SCRAP + a[3] end
S["app.PlayerJunkPartsManager"] = obj("junk", {}, { get_CurrentJunkPartsCount = function() return SCRAP end,
    addJunkParts = function(n) fire(AJ, { 0, 0, n }, add) end })
fire(AJ, { 0, 0, 10 }, add) eq(SCRAP, 10, "scrap") slide("scrap_mult", 3.0) fire(AJ, { 0, 0, 10 }, add) eq(SCRAP, 40, "triple scrap")
click("+1000##scrap") eq(SCRAP, 1040, "+1000 is not multiplied")
eq(fire(SJ, { 0, 0, 5 }, gives(0)), 0, "cannot pay") set("Unlimited scrap", true) r, skipped = fire(SJ, { 0, 0, 5 }, gives(0))
eq(r, 1, "paid") eq(skipped, true, "for free") local PRICE = "app.CraftItemManager.getItemPrice"
eq(fire(PRICE, {}, gives(50)), 50, "price") set("Everything is free", true) eq(fire(PRICE, {}, gives(50)), 0, "free")
local crusher = obj("crusher", { ProductionTimer = 1.0 }) slide("crusher_speed", 3.0)
fire("app.Crusher.update", { 0, crusher }, function() crusher.f.ProductionTimer = 1.5 end) eq(crusher.f.ProductionTimer, 2.5, "triple crusher")
fire("app.Crusher.update", { 0, crusher }, function() crusher.f.ProductionTimer = 0.2 end) eq(crusher.f.ProductionTimer, 0.2, "batch done")
r, skipped = fire("app.CH8GameManager.updateTimeLeft", {}) eq(skipped, false, "air") set("Unlimited air", true)
r, skipped = fire("app.CH8GameManager.updateTimeLeft", {}) eq(skipped, true, "unlimited air")
local bomb = obj("bomb", { ItemStackNum = 3 }) local thrower = obj("thrower", { Item = bomb })
local function throw() bomb.f.ItemStackNum = bomb.f.ItemStackNum - 1 end
fire("app.CH8PlayerThrowable.reduceItem", { 0, thrower }, throw) eq(bomb.f.ItemStackNum, 2, "grenade used")
set("Unlimited grenades", true) fire("app.CH8PlayerThrowable.reduceItem", { 0, thrower }, throw) eq(bomb.f.ItemStackNum, 2, "grenade kept")
local thrown = obj("thrown", { _throwSpeedRate = 1.0 }) slide("hero_throw", 3.0)
fire("app.CH8WeaponThrowable.onStartThrow", { 0, thrown }, function() seen = thrown.f._throwSpeedRate end) eq(seen, 3.0, "fast throw")
eq(thrown.f._throwSpeedRate, 1.0, "throw speed restored")
S["app.BirthdayGameMaster"] = obj("birthday", {}, { notifyGameClear = function() CLEAR = (CLEAR or 0) + 1 end })
fire("app.BirthdayGameMaster.notifyGameStart", {}) tick() eq(CLEAR, nil, "course runs") set("Clear courses at the start", true)
fire("app.BirthdayGameMaster.notifyGameStart", {}) tick() eq(CLEAR, 1, "course cleared") click("Clear this course now") eq(CLEAR, 2, "cleared by button")
local function third(a) return a[3] end
slide("jack_bonus_mult", 3.0) eq(fire("app.BirthdayTimer.addBonusTime", { 0, 0, 2.0 }, third), 2.0 * 3, "bonus time")
local BT, clock = "app.BirthdayTimer.update", obj("clock", { BonusStop = true, CurrentBonusTime = 50 })
fire(BT, { 0, clock }) eq(clock.f.CurrentBonusTime, 50, "bonus runs") set("Bonus time never ends", true)
fire(BT, { 0, clock }) assert(clock.f.CurrentBonusTime > 1000000000) set("Bonus time never ends", false)
fire(BT, { 0, clock }) eq(clock.f.CurrentBonusTime, 50, "bonus restored") set("Bonus time never ends", true) fire(BT, { 0, clock })
clock.f.BonusStop, clock.f.CurrentBonusTime = false, 0 fire(BT, { 0, clock }) eq(clock.f.CurrentBonusTime, 0, "ended bonus stays ended")
local tiny = obj("tiny", { TimerSec = 9.0 }) local blaster = obj("blaster", { BlasterTimer = tiny })
local function step(n) return function() tiny.f.TimerSec = tiny.f.TimerSec + n end end
fire("app.BirthdayBlasterManager.update", { 0, blaster }, step(-0.1)) eq(tiny.f.TimerSec, 8.9, "blaster runs out")
set("Bonus weapon never runs out", true) fire("app.BirthdayBlasterManager.update", { 0, blaster }, step(-0.1)) eq(tiny.f.TimerSec, 8.9, "blaster stays")
fire("app.BirthdayBlasterManager.update", { 0, blaster }, step(30.0)) eq(tiny.f.TimerSec, 38.9, "new blaster timer kept")
local jack = obj("jack", { TargetSatietyLevel = 100.0 }) local SL = "app.SatietyLevelControl.addSatietyLevel"
slide("jack_satiety_mult", 3.0) eq(fire(SL, { 0, jack, 5.0 }, third), 15.0, "food value") set("One meal fills Jack", true)
eq(fire(SL, { 0, jack, 5.0 }, third), 100.0, "full")

---------------------------------------------------------------- hotkeys, reset
local before = saved.god_mode tap(0x61) eq(saved.god_mode, not before, "hotkey toggles once") tap(0x61)
CLICK = { ["Rebind##heal"] = true } ui() CLICK = {} KEYS = { [0x70] = true } cbs.on_frame() eq(saved.keys.heal, 0x70, "rebind") KEYS = {} cbs.on_frame()
info.f.Health = 1.0 tap(0x70) tick() eq(info.f.Health, 1000.0, "rebound key works")
set("Enable hotkeys", false) before = saved.god_mode tap(0x61) eq(saved.god_mode, before, "hotkeys off") set("Enable hotkeys", true)
set("Instant acceleration", true) set("Highlight interactables", true) set("Item vision", true) slide("game_speed", 2.0) slide("MaxLoadNum", 77)
set("Freeze enemies", true) HERE = true fire(TH, { 0, thinker }) tick() tick() eq(ETS, 0.0, "frozen before the reset")
cbs.on_script_reset()
eq(movement.f._AccelSec, 0.3, "reset: acceleration") eq(thing.f.CameraInDistMaxSq, 2.0, "reset: highlight") eq(TS, 1.0, "reset: game speed")
eq(param.f.MaxLoadNum, 10, "reset: gun") eq(ETS, 1.0, "reset: unfrozen") eq(manager.f.MegusuriRangeSq, 100.0, "reset: vision range")
clean("no errors in the whole run")
do -- languages
    imgui.get_window_draw_list, imgui.get_window_size = function() return canvas end, xy(500, 1000)
    local lines, text_colored = {}, imgui.text_colored
    imgui.text_colored = function(s, color) lines[#lines + 1] = s return text_colored(s, color) end
    local function shown(l) tick() lines = {} ui() return labels[l] == true end
    local function whole() for _, l in ipairs(lines) do assert(utf8.len(l) and not l:find("\u{200B}", 1, true), "bad line: " .. l) assert(#l * 8 <= 500 or not l:find("[\x80-\xFF]"), "line too long: " .. l) end end
    LANGUAGE = 1 eq(shown("Heal"), true, "language: English") LANGUAGE = 13
    eq(shown("恢复生命值##Heal"), true, "language: follows the game") eq(labels["Heal"], nil, "language: no English left") whole()
    eq(table.concat(labels["##Area"], "|"):find("主屋", 1, true) ~= nil, true, "language: places") eq(table.concat(labels["##Place"], "|"):find("1F - ", 1, true) ~= nil, true, "language: floors kept")
    PICK = { ["##Language"] = 2 } ui() PICK = {} eq(saved.language, "en", "language: saved") eq(shown("Heal"), true, "language: English picked")
    PICK = { ["##Language"] = 1 } ui() PICK = {} LANGUAGE = 4 shown("")
    eq(table.concat(labels["##Category"], "|"), "Materialien|Munition|Waffen|Wichtige Objekte", "language: categories sorted by their names")
    local fonts = 0
    imgui.load_font, imgui.get_default_font_size = function(file) FONT = file return 7 end, function() return 16 end
    imgui.push_font, imgui.pop_font = function(id) assert(id == 7) fonts = fonts + 1 end, function() fonts = fonts - 1 end
    LANGUAGE = 21 eq(shown("ﺔﺤﺼﻟﺍ ﺓﺩﺎﻌﺘﺳﺍ##Heal"), true, "Arabic: joined, and from right to left") eq(FONT, "re7_trainer_arabic.ttf", "Arabic: its font")
    LANGUAGE = 26 eq(shown("รักษา##Heal"), true, "Thai") eq(FONT, "re7_trainer_thai.ttf", "Thai: its font") eq(fonts, 0, "font taken back")
    -- "ที่" in the texts: the tone mark goes up over the vowel. "ไม่": over the letter. "ปุ่ม": left of a tall letter.
    local text = table.concat(lines) eq(text:find("ที\u{F740}", 1, true) ~= nil, true, "Thai: tone mark over a vowel") eq(text:find("ม\u{F720}", 1, true) ~= nil, true, "Thai: tone mark over a letter")
    LANGUAGE = 99 eq(shown("Heal"), true, "language: English for one without a translation") LANGUAGE = 12 clean("language: no errors")
    imgui.text_colored, imgui.get_window_draw_list = text_colored, nil
end
local before_error = obj("broken", {}, {}) S["app.ObjectManager"] = before_error tick() assert(ERR, "error reported") ui() eq(labels["Clear error"], true, "error shown in Status")
