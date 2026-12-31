local skill = fk.CreateSkill{
  name = "default_equip_skill",
}

skill:addEffect("cardskill", {
  prompt = function(self, player, selected_cards, _)
    if not selected_cards or #selected_cards == 0 then return " " end
    return "#default_equip_skill:::" .. Fk:getCardById(selected_cards[1]).name
  end,
  mod_target_filter = function(self, player, to_select, selected, card, distance_limited)
    return #to_select:getAvailableEquipSlots(card.sub_type) > 0
  end,
  can_use = Util.CanUseToSelf,
  on_use = function (self, room, cardUseEvent)
    local targets = cardUseEvent.tos
    if #targets == 1 then
      local target = targets[1]
      local subType = cardUseEvent.card.sub_type
      local equipsExist = target:getEquipments(subType)

      if cardUseEvent.toPutSlot == nil and #equipsExist > 0 and not target:hasEmptyEquipSlot(subType) then
        local choices = table.map(equipsExist, function(id, index)
          return "#EquipmentChoice:" .. index .. "::" .. Fk:translate(Fk:getCardById(id).name)
        end)
        if target:hasEmptyEquipSlot(subType) then
          table.insert(choices, target:getAvailableEquipSlots(subType)[1])
        end
        cardUseEvent.toPutSlot = room:askToChoice(target, {
          choices = choices,
          skill_name = "replace_equip",
          prompt = "#GameRuleReplaceEquipment",
        })
      end
    end
  end,
})

skill:addAI(Fk.Ltk.AI.newCardSkillStrategy {
  keep_value = 2.02,
  use_value = 2.04,
  use_priority = 4.1,

  on_use = function(self, logic, use)
    if not use.tos or #use.tos == 0 then
      use.tos = { use.from }
    end
  end,
})

return skill
