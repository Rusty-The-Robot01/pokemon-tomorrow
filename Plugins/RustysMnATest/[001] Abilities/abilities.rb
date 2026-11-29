#===============================================================================
# Power of Teamwork
#===============================================================================
Battle::AbilityEffects::OnSwitchIn.add(:POWEROFTEAMWORK,
  proc { |ability, battler, battle, switch_in|
    if battler.allAllies.any? { |b| b.hasActiveAbility?([:POWEROFTEAMWORK]) }
      battler.pbCanRaiseStatStage?(:ATTACK, battler)
      battler.pbRaiseStatStageByAbility(:ATTACK, 1, battler)
      battler.pbCanRaiseStatStage?(:SPEED, battler)
      battler.pbRaiseStatStageByAbility(:SPEED, 1, battler)
      battle.pbDisplay(_INTL("{1} is powered up by from the help of its allies!", battler.pbThis))
    battle.pbHideAbilitySplash(battler)
    end
  }
)
#===============================================================================
# Perfect Pitch
#===============================================================================
Battle::AbilityEffects::DamageCalcFromUser.add(:PERFECTPITCH,
  proc { |ability, user, target, move, mults, power, type|
    mults[:attack_multiplier] *= 1.3 if move.soundMove?
  }
)

Battle::AbilityEffects::DamageCalcFromTarget.add(:PUNKROCK,
  proc { |ability, user, target, move, mults, power, type|
    mults[:final_damage_multiplier] /= 2 if move.soundMove?
  }
)
#===============================================================================
# Parasite
#===============================================================================
Battle::AbilityEffects::OnBeingHit.add(:PARASITE,
  proc { |ability, user, target, move, battle|
    next if user.fainted?
    next if !move.pbContactMove?(user) || !user.affectedByContactEffect?
    next if user.unlosableAbility? || [:LINGERINGAROMA, :MUMMY].include?(user.ability_id)
    next if user.ability == ability
    battle.pbShowAbilitySplash(target)
    battle.pbShowAbilitySplash(user, true, false) if user.opposes?(target)
    old_ability = user.ability
    user.ability = ability
    battle.pbReplaceAbilitySplash(user) if user.opposes?(target)
    if Battle::Visuals::USE_ABILITY_SPLASH
      battle.pbDisplay(_INTL("{1} contracted a {2} from {3}!", user.pbThis, user.abilityName, target.pbThis(true)))
    else
      battle.pbDisplay(_INTL("{1} Ability became {2} because of {3}!",
                             user.pbOfThis, user.abilityName, target.pbThis(true)))
    end
    battle.pbHideAbilitySplash(user) if user.opposes?(target)
    battle.pbHideAbilitySplash(target)
    user.pbOnLosingAbility(old_ability)
    user.pbTriggerAbilityOnGainingIt
  }
)