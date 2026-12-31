function damage_about_to_be_received(damage, x, y, entity_thats_responsible, critical_hit_chance)
    if damage <= 0 then
        return damage, critical_hit_chance
    end
    local details = GetDamageDetails()
    local mult = CrossCall(
        "ew_friendly_fire_mult",
        entity_thats_responsible,
        details.damage_types,
        details.projectile_thats_responsible,
        x,
        y
    )
    return damage * mult, critical_hit_chance
end
