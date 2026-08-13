# Just Another TD

Tower defence on **Godot 4.3+** where towers evolve through combat **feats**.

See [DESIGN.md](DESIGN.md) for the core fantasy and systems.

**Visual identity:** *Lantern Ashes* — a twilight siege road with swaying grass, drifting cloud shadows, ember motes that scatter from the cursor, copper archer wards, frost crystals, and a relic to defend.

## Run

1. Install [Godot 4.3+](https://godotengine.org/download)
2. Import this folder as a project
3. Press F5

### Controls

| Input | Action |
|-------|--------|
| Begin Siege | Dismiss title overlay and start playing |
| Level 1 / Level 2 | Lantern Road or Molten Gorge |
| LMB on map | Place selected tower, or select a built tower |
| Hover a tower | Show feats / evolution panel |
| 1 / 2 / 3 | Archer ($50) / Frost ($60) / Mortar ($75) |
| B | Place tower at cursor |
| Space | Start next wave |
| Esc | Deselect / cancel |
| F12 | Open unit test runner (dev) |

After defeat, **Start Again** reloads the current map. Clearing level 1 unlocks a prompt to proceed to **Molten Gorge**.

## Towers

| Tower | Role |
|-------|------|
| Archer | Single-target ember arrows |
| Frost | Ice shards that slow; snowflake trail on chilled enemies |
| Mortar | Arcing splash shells with AoE explosion |

Each tower earns feats in combat, then spends evolution points on a branch (Marksman / Glacier / Inferno, and so on).

## Maps

1. **Lantern Road** — 8 waves, moss field, lantern path
2. **Molten Gorge** — 10 waves, scorched biome, winding canyon

## Status

Playable two-map slice: placement, waves, four monster types, three towers with feats/evolutions, splash mortar, hover/click tower panel, and a living battlefield (grass, motes, cloud shadows).

## Fonts

- [Cinzel](https://fonts.google.com/specimen/Cinzel) (OFL) — display
- [Outfit](https://fonts.google.com/specimen/Outfit) (OFL) — UI
