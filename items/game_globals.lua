SMODS.Atlas {
    key = "modicon",
    path = "icon.png",
    px = 32,
    py = 32
}

function string_split (inputstr, sep)
   -- if sep is null, set it as space
   if sep == nil then
      sep = '%s'
   end
   -- define an array
   local t={}
   -- split string based on sep   
   for str in string.gmatch(inputstr, '([^'..sep..']+)') 
   do
      -- insert the substring in table
      table.insert(t, str)
   end
   -- return the array
   return t
end

-- Changes the hand used by all Anjellyze and Concrab Jokers
local function gl_reroll_hands()
    local _poker_hands = {}

    -- This filters out all Poker hands that are invisible (Foak, Flush House and Flush Five) and the hand Anjellyze already has.
    -- This prevents Anjellyze from rerolling to them
    for handname, _ in pairs(G.GAME.hands) do
        if SMODS.is_poker_hand_visible(handname) and handname ~= G.GAME.current_round.anjellyze_hand then
            _poker_hands[#_poker_hands + 1] = handname
        end
    end

    G.GAME.current_round.anjellyze_hand = pseudorandom_element(_poker_hands, 'gl_anjellyze')
end

local function reset_grasslanders_junklake_card()
    G.GAME.current_round.grasslanders_junklake_card = { rank = 'Ace', id=14}

    -- Counting all ranks
    local rank_count = {}
    for _, playing_card in ipairs(G.playing_cards) do
        if not SMODS.has_no_rank(playing_card) then
            local id = playing_card:get_id()
            rank_count[id] = (rank_count[id] or 0) + 1
        end
    end

    -- Checking the validity of all cards
    local valid_idol_cards = {}
    for _, playing_card in ipairs(G.playing_cards) do
        if not SMODS.has_no_rank(playing_card) and (rank_count[playing_card:get_id()] or 0) >= 3 then
            valid_idol_cards[#valid_idol_cards + 1] = playing_card
        end
    end

    -- Picking a random card out of the valid cards.
    local idol_card = pseudorandom_element(valid_idol_cards, 'gl_junklake' .. G.GAME.round_resets.ante)
    if idol_card then
        G.GAME.current_round.grasslanders_junklake_card.rank = idol_card.base.value
        G.GAME.current_round.grasslanders_junklake_card.id = idol_card.base.id
    end
end

local function reset_grasslanders_santile_card()
    G.GAME.current_round.grasslanders_santile_card = { rank = 'Ace', suit = 'Spades' }
    local valid_idol_cards = {}
    for _, playing_card in ipairs(G.playing_cards) do
        if not SMODS.has_no_suit(playing_card) and not SMODS.has_no_rank(playing_card) then
            valid_idol_cards[#valid_idol_cards + 1] = playing_card
        end
    end

    local idol_card = pseudorandom_element(valid_idol_cards, 'gl_santile' .. G.GAME.round_resets.ante)
    if idol_card then
        G.GAME.current_round.grasslanders_santile_card.rank = idol_card.base.value
        G.GAME.current_round.grasslanders_santile_card.suit = idol_card.base.suit
        G.GAME.current_round.grasslanders_santile_card.id = idol_card.base.id
    end
end

local function reset_grasslanders_litabelle_card()
    G.GAME.current_round.grasslanders_litabelle_card = { rank = 'Queen' }
    local valid_mail_cards = {}
    for _, playing_card in ipairs(G.playing_cards) do
        if not SMODS.has_no_rank(playing_card) then
            valid_mail_cards[#valid_mail_cards + 1] = playing_card
        end
    end
    local mail_card = pseudorandom_element(valid_mail_cards, 'grasslanders_litabelle_card' .. G.GAME.round_resets.ante)
    if mail_card then
        G.GAME.current_round.grasslanders_litabelle_card.rank = mail_card.base.value
        G.GAME.current_round.grasslanders_litabelle_card.id = mail_card.base.id
    end
end

function grasslanders.reset_game_globals(run_start)
    if run_start then
        if G.GAME.modifiers.gl_doubleblind then
            G.GAME.starting_params.ante_scaling = 2
        end
        if G.GAME.modifiers.gl_green_stake then
            G.GAME.modifiers.scaling = (G.GAME.modifiers.scaling or 1) + 1
        end
        if G.GAME.modifiers.gl_trizap then
            func = function()
                for i=1, 6 do
                    local valid_cards = {}
                    for _,v in ipairs(G.playing_cards) do
                        if not(v.edition and v.edition.negative) then
                            valid_cards[#valid_cards+1] = v
                        end
                    end

                    local card = pseudorandom_element(valid_cards, 'gl_challenge_trizap')
                    card.set_edition('e_negative', true, true)
                end
                return true
            end
        end
        if G.GAME.modifiers.gl_blind_double then
            G.GAME.starting_params.ante_scaling = 2
        end
        if G.GAME.modifiers.gl_plingitkaizo then
            G.GAME.starting_params.ante_scaling = 5
        end

        gl_reroll_hands()
        G.GAME.current_round.plingit_hand = 'Inactive'
        reset_grasslanders_litabelle_card()
    end

    reset_grasslanders_junklake_card()
    reset_grasslanders_santile_card()
end

local grasslanders_calculate_ref = grasslanders.calculate
function grasslanders.calculate(self, context)
    grasslanders_calculate_ref(self,context)
    if context.after then
        gl_reroll_hands()
        G.GAME.current_round.plingit_hand = context.scoring_name
        reset_grasslanders_litabelle_card()
    end

    if context.end_of_round and context.game_over == false and context.main_eval then
        G.GAME.current_round.plingit_hand = 'Inactive'

        if context.beat_boss then
            if G.GAME.modifiers.gl_antecocotom then
                if #G.jokers.cards < G.jokers.config.card_limit then
                    SMODS.add_card {
                        key = 'j_grasslanders_cocotom',
                        key_append = 'gl_cocotom_challenge' -- Optional, useful for manipulating the random seed and checking the source of the creation in `in_pool`.
                    }
                end
            end
            if G.GAME.modifiers.gl_finalscore then
                if G.GAME.round_resets.ante + 1 == 8 then
                    G.GAME.starting_params.ante_scaling = 10
                else
                    G.GAME.starting_params.ante_scaling = 1
                end
            end
        end
    end
    
    if 
        context.end_of_round or 
        context.press_play or 
        context.pre_discard or 
        (context.scoring_name == "NULL" and G.STATE == G.STATES.SELECTING_HAND) 
    then
        grasslanders.alert_debuff(false)
    end

    if context.setting_blind then
        if G.GAME.modifiers.gl_boss_rush then
            G.GAME.blind.boss = true
        end
    end
end

function grasslanders.alert_debuff(title, text)
    local add = false
    if title and text then
        add = true
    end
    blind = G.GAME.blind.config.blind
    if add and not blind.boss_warning_text then
        blind.get_loc_debuff_text = function ()
            return text
        end
        blind.boss_warning_text = UIBox{
        definition = 
            {n=G.UIT.ROOT, config = {align = 'cm', colour = G.C.CLEAR, padding = 0.2}, nodes={
            {n=G.UIT.R, config = {align = 'cm', maxw = 1}, nodes={
                {n=G.UIT.O, config={object = DynaText({scale = 0.7, string = title, maxw = 9, colours = {G.C.WHITE},float = true, shadow = true, silent = true, pop_in = 0, pop_in_rate = 6})}},
            }},
            {n=G.UIT.R, config = {align = 'cm', maxw = 1}, nodes={
                {n=G.UIT.O, config={func = "update_blind_debuff_text", object = DynaText({scale = 0.6, string = text, maxw = 9, colours = {G.C.WHITE},float = true, shadow = true, silent = true, pop_in = 0, pop_in_rate = 6})}},
            }}
        }},
        config = {
            align = 'cm',
            offset ={x=0,y=-3.1}, 
            major = G.play,
            }
        }
        blind.boss_warning_text.attention_text = true
        blind.boss_warning_text.states.collide.can = false
        if SMODS.hand_debuff_source then
            SMODS.hand_debuff_source:juice_up(0.05, 0.1)
        else
            G.GAME.blind.children.animatedSprite:juice_up(0.05, 0.02)
        end
        play_sound('chips1', math.random()*0.1 + 0.55, 0.12)
    elseif not add then
        if blind.boss_warning_text then 
            blind.boss_warning_text:remove()
            blind.boss_warning_text = nil
        end
    end
end

local add_to_pool_ref = SMODS.add_to_pool
SMODS.add_to_pool = function(prototype_obj, args)

    if prototype_obj.key:sub(1, 2) == "bl" then
        if grasslanders.config.clackerblinds >= 3 then
            if 
                (not (prototype_obj.key == "bl_small" or prototype_obj.key == "bl_big")) and
                prototype_obj.key:sub(1, 2) == "bl" and
                not prototype_obj.original_mod
            then
                return false
            end
        end
    end

    if 
        G.GAME.modifiers.gl_grasslandersOnly and 
        prototype_obj.key:sub(1, 2) == "j_" 
    then
        if prototype_obj.key:sub(3, 14) ~= "grasslanders" then
            return false
        end
    end

    local result = add_to_pool_ref(prototype_obj, args)


    return result
end

local get_new_blind_ref = SMODS.get_new_blind
SMODS.get_new_blind = function(blind_type)
    if G.GAME.modifiers.gl_boss_rush then
        if blind_type == "small" or blind_type == "big" then
            blind_type = "boss"
        end
    end
    return get_new_blind_ref(blind_type)
end
--[[
function G.FUNCS.gl_showGrasslanderJokers(e)
    G.ACTIVE_MOD_UI = SMODS.Mods["grasslanders"]
    G.FUNCS.your_collection_jokers(e)
end]]

local create_mod_badges_ref = SMODS.create_mod_badges
SMODS.create_mod_badges = function(obj, badges)
    local valid = true

    if obj and obj.key then
        local split_key = string_split(obj.key, "_")
        
        if split_key[2] == "grasslanders" then
            if (
                grasslanders.config.mod_badge == 1 or
                (split_key[1] == "bl" and grasslanders.config.mod_badge == 2)
            ) then
                valid = false
            end
        end
    end
    
    if valid then
        create_mod_badges_ref(obj, badges)
    end
end

local HUD_blind_badge_ref = G.FUNCS.HUD_blind_badge
G.FUNCS.HUD_blind_badge = function(e)
    if not (grasslanders.config.mod_badge == 2) then
        return HUD_blind_badge_ref(e)
    end
end