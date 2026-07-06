local MOD_STATE_KEY = "aaor_amber_acorn_joker_order"

local function is_amber_acorn(blind)
    if not blind then return false end

    local config_blind = blind.config and blind.config.blind
    return blind.name == "Amber Acorn"
        or (config_blind and (config_blind.key == "bl_final_acorn" or config_blind.name == "Amber Acorn"))
end

local function save_joker_order()
    if not (G and G.GAME and G.jokers and G.jokers.cards) then return end

    local order = {}
    for _, card in ipairs(G.jokers.cards) do
        if card.sort_id then
            order[#order + 1] = card.sort_id
        end
    end

    G.GAME[MOD_STATE_KEY] = #order > 1 and order or nil
end

local function restore_joker_order(saved_order, clear_state)
    if not (G and G.GAME and G.jokers and G.jokers.cards) then return end

    saved_order = saved_order or G.GAME[MOD_STATE_KEY]
    if type(saved_order) ~= "table" or #saved_order <= 1 then
        if clear_state ~= false then G.GAME[MOD_STATE_KEY] = nil end
        return
    end

    local cards_by_sort_id = {}
    local included = {}
    for _, card in ipairs(G.jokers.cards) do
        if card.sort_id then
            cards_by_sort_id[card.sort_id] = card
        end
    end

    local restored_cards = {}
    for _, sort_id in ipairs(saved_order) do
        local card = cards_by_sort_id[sort_id]
        if card then
            restored_cards[#restored_cards + 1] = card
            included[card] = true
        end
    end

    for _, card in ipairs(G.jokers.cards) do
        if not included[card] then
            restored_cards[#restored_cards + 1] = card
        end
    end

    G.jokers.cards = restored_cards
    G.jokers:set_ranks()
    G.jokers:align_cards()
    if clear_state ~= false then G.GAME[MOD_STATE_KEY] = nil end
end

local function queue_delayed_restore(saved_order)
    if not (G and G.E_MANAGER and Event) then return end

    G.E_MANAGER:add_event(Event({
        trigger = "after",
        delay = 1,
        func = function()
            restore_joker_order(saved_order, false)
            return true
        end
    }))
end

local set_blind_ref = Blind.set_blind
function Blind:set_blind(blind, reset, silent)
    local should_save = blind and not reset and (blind.name == "Amber Acorn" or blind.key == "bl_final_acorn")
    if should_save then save_joker_order() end

    return set_blind_ref(self, blind, reset, silent)
end

local defeat_ref = Blind.defeat
function Blind:defeat(silent)
    local should_restore = is_amber_acorn(self)
    local ret = defeat_ref(self, silent)
    if should_restore then restore_joker_order(nil, true) end
    return ret
end

local disable_ref = Blind.disable
function Blind:disable()
    local should_restore = is_amber_acorn(self)
    local saved_order = G and G.GAME and G.GAME[MOD_STATE_KEY]
    local ret = disable_ref(self)
    if should_restore then
        restore_joker_order(saved_order, false)
        queue_delayed_restore(saved_order)
    end
    return ret
end

function SMODS.current_mod.reset_game_globals(run_start)
    if run_start and G and G.GAME then
        G.GAME[MOD_STATE_KEY] = nil
    end
end
