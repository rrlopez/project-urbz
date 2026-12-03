# Spec card: collectibles

## Purpose
Collectibles that always do something (story, convenience, relationships, cosmetics) rather than filler checklist clutter, capped per district to keep exploration meaningful.

## Data files and schema sections
`/data/collectibles/<id>.json` and `/data/collectibles/sets.json` (world_layout.md section 6.1, verified schema and examples below).

```json
{
  "id": "luning_then_photo_001",
  "category": "luning_then",
  "name_key": "col.luning_then.001.name",
  "description_key": "col.luning_then.001.desc",
  "district": "daungan",
  "location": { "chunk": "chunk_4_7", "object_id": "obj_fish_port_wall_photo" },
  "visibility": "hidden",
  "reveal_hint": "rumor_old_photo_at_port",
  "requires": { "any": [ { "trust_gte": 15 }, { "flag": "asked_sister_agnes_about_port" } ] },
  "on_collect": [
    { "add_collectible": "luning_then_photo_001" },
    { "add_clue": "port_before_reclamation" }
  ],
  "set": "luning_then_photos",
  "rarity": "common"
}
```

```json
{
  "sets": [
    {
      "id": "luning_then_photos",
      "name_key": "set.luning_then",
      "count": 12,
      "rewards": [
        { "at": 4, "effects": [ { "unlock_service": "photo_gallery_view" } ] },
        { "at": 12, "effects": [ { "add_clue": "city_founding_secret" }, { "set_flag": "luning_historian" } ] }
      ]
    }
  ]
}
```

## Rules and numbers
- 11 collectible categories (world_layout.md section 6 table): Tita Nena's pages (main clues), Tsismis snippets (rumor material), Luning Then photos (city lore/gallery), Pasalubong keepsakes (decoration/relationships), Pusa and Askal dex (strays to befriend/photograph), Street art and murals (city-state boost, cosmetic), Merienda map entries (need boosts/recipes), Jeepney art panels (cosmetic/fast-travel), Lost-and-found items (favors/debts), Radio cassettes and dedications (music/story), Outfit pieces (customization/disguise).
- `requires` uses the shared condition language (`any`/`all`/`not`, trust/flag checks — see systems/condition-effect-engine.md).
- `on_collect` runs effects (`add_collectible`, `add_clue`, etc. — same effect language).
- Sets define rewards unlocked at a collected count (`at` + `effects`).
- Collection state saved as a list of collected IDs (see systems/save-load.md, batch 7).
- Collectibles respect world state: e.g. a mural collectible can vanish if the wall is demolished — a missable-but-reconstructible moment; missable content must be rare and clearly flagged in the data.
- Density targets per district (full game): 10-15 collectibles; vertical slice (Tabing-Ilog): about 10.
- Open decision: total collectible count and set rewards still TBD, aim for quality over quantity (world_layout.md open decision #4).

## Interfaces
- Collectible framework: ID registry, save-state list, set tracker, gallery UI in the Kuwaderno (see systems/kuwaderno.md) — all TBD, not yet created.
- Functions: TBD.

## Required tests
- `requires` gating correctly hides/reveals a collectible.
- `on_collect` effects fire exactly once per collectible.
- Set reward fires at the correct collected count.
- Missable collectible (e.g. a demolished mural) is clearly flagged and does not softlock its set.

## Source refs
- docs/design/UGNAYAN_world_layout.md sections 5, 6, 6.1, 9 (open decision #4)
