# modern_hud

FiveM için modern, framework bağımsız HUD.

## Özellikler
- **Otomatik framework algılama:** Qbox, QBCore, ESX ya da Standalone
- **Durum halkaları:** can, zırh, açlık, susuzluk, stres, oksijen (su altında), ses (pma-voice)
- **Araç paneli:** hız, vites, RPM, yakıt, emniyet kemeri
- **Pusula + sokak / bölge adı** (ekranın üstünde)
- Değerler düşünce yanıp sönen uyarı, aracın dışındayken minimap gizli
- Yakıt desteği: ox_fuel, LegacyFuel, cdn-fuel, ps-fuel, lj-fuel (yoksa GTA'nın kendi yakıtı)

## Kurulum
1. `modern_hud` klasörünü sunucunun `resources` klasörüne at.
2. `server.cfg` dosyasına framework'ten **sonra** ekle:
   ```
   ensure modern_hud
   ```
3. Sunucuda başka bir HUD varsa (qb-hud, esx_hud vb.) onu kapat.

## Komutlar
| Komut / Tuş | İşlev |
|---|---|
| `/hud` | HUD'u aç / kapat |
| `B` (veya `/kemer`) | Emniyet kemeri tak / çıkar |

Kemer tuşu oyuncunun kendi ayarlarından (Ayarlar → Tuş Atamaları → FiveM) değiştirilebilir.
`qb-smallresources` çalışıyorsa onun kemeri kullanılır, dahili kemer kapanır.

## Ayarlar
Bütün ayarlar `config.lua` içinde: hız birimi, hangi göstergelerin açık olacağı, uyarı eşiği, kemer tuşu.

## Diğer scriptler için
```lua
exports.modern_hud:SetHudVisible(false) -- HUD'u gizle (ör. ara sahnede)
exports.modern_hud:IsSeatbeltOn()       -- kemer takılı mı?
```
Açlık/susuzluk/stres için QBCore'un standart `hud:client:UpdateNeeds` ve `hud:client:UpdateStress` event'lerini dinler, ESX'te `esx_status:onTick` kullanır.

## Tarayıcıda önizleme
`html/index.html` dosyasını tarayıcıda açarsan HUD demo verilerle çalışır; tasarım değişikliklerini oyuna girmeden görebilirsin.
