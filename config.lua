Config = {}

-- 'auto' sunucudaki framework'u kendisi bulur.
-- Elle secmek istersen: 'qbx' | 'qb' | 'esx' | 'standalone'
Config.Framework = 'auto'

-- Hiz birimi: 'kmh' veya 'mph'
Config.SpeedUnit = 'kmh'

-- Minimap sadece aractayken gorunsun mu?
Config.MinimapOnlyInVehicle = true

-- GTA'nin minimap altindaki can / zirh barlarini gizle
Config.HideDefaultHealthBars = true

-- Bu degerin altina dusen gostergeler yanip soner
Config.LowThreshold = 20

-- Hangi gostergeler acik?
Config.Show = {
    health   = true,
    armor    = true,
    hunger   = true,
    thirst   = true,
    stress   = true,
    oxygen   = true,   -- sadece su altindayken gorunur
    voice    = true,   -- pma-voice varsa mesafe modunu gosterir
    compass  = true,   -- ustte pusula + sokak adi
}

Config.HideArmorWhenEmpty = true
Config.HideStressWhenZero = true

-- Dahili emniyet kemeri.
-- qb-smallresources calisiyorsa onun kemeri kullanilir, bu otomatik kapanir.
Config.Seatbelt = {
    enabled   = true,
    key       = 'B',
    blockExit = true,  -- kemer takiliyken F ile inmeyi engelle
}
