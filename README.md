# Tourist Tycoon

Ein Low-Poly-Idle-Spiel in Godot: Restauriere die berühmten Sehenswürdigkeiten von Rom, Paris, Kairo, Kyoto, Bad Gastein, Berlin und Hongkong.

Spielbare Web-Version (wird bei jedem Merge in `main` neu gebaut): GitHub Pages dieses Repos.

## Einrichten (einmalig)

1. **Godot 4.8 (stable)** installieren: <https://godotengine.org/download/archive/4.8-stable/>.
   Genau diese Version nehmen, sonst schreibt Godot beim Öffnen viele Dateien um und es gibt unnötige Konflikte.
2. Repo klonen:
   ```bash
   git clone https://github.com/LeonMoeritz/tourist-tycoon.git
   cd tourist-tycoon
   ```
3. Godot starten, **Importieren** → `project.godot` wählen. Beim ersten Öffnen baut Godot seinen Cache im Ordner `.godot/` (steht in `.gitignore`, wird nie committet).
4. Mit **F5** spielen.

Ohne Editor geht es auch:
```bash
godot --headless --path . --import
```
```bash
godot --path .
```

## Projektaufbau

| Ordner | Inhalt |
| --- | --- |
| `scripts/` | Das ganze Spiel in GDScript (`main.gd` Szene und Ablauf, `camera_rig.gd` Kamera, `map_input.gd` Finger und Maus, `game.gd` Zustand des Spiels, `ui.gd` Leisten und Rahmen der Menüs, …) |
| `scripts/ui/` | Inhalt der Menüs: ein Menü je Datei in `panels/`, Weltkarte (`world_menu.gd`), Bausteine wie Knöpfe und Zeilen (`ui_kit.gd`), Töne (`sounds.gd`) |
| `scripts/game/` | Die Regeln: Preise und Einnahmen (`economy.gd`), Ziele (`goals.gd`), Namen und Zahlen (`texts.gd`), Spielstand auf dem Gerät (`save_file.gd`) |
| `scripts/dev/` | Nur zum Prüfen: Bilder (`pictures.gd`) und Simulation (`simulation.gd`) |
| `shaders/` | Low-Poly-Shader, Halos, Lichtstrahlen |
| `data/` | Städte als JSON plus Laufkarten (`*_walk.bin`) – **erzeugt**, nicht von Hand ändern |
| `models/` | Meshes je Stadt (`*.res`) – **erzeugt** |
| `icons/` | Bilder der Sehenswürdigkeiten – **erzeugt** |
| `web/` | Seite um die Web-Version mit dem Ladebalken für den Download (`shell.html`) |
| `tools/web/` | Die Web-Version, aus der Städte und Modelle exportiert werden |
| `tools/` | Exporter (`export.js`, `receive.py`, `build_models.gd`) und Build-Helfer |

Wie eine Stadt von der Web-Version nach Godot kommt, und Regeln für Aussehen und Spiel: siehe [PORTING.md](PORTING.md).

## Zusammenarbeit

Kurz: nie direkt auf `main` pushen, sondern Branch → Pull Request → Review → Merge. Details in [CONTRIBUTING.md](CONTRIBUTING.md).

## Bilder zum Prüfen

Das Spiel kann ohne Bedienung Screenshots machen, z. B.:
```bash
godot --path . -- shot=check.png hour=12 look=4 open=trevi run=20
```
Weitere Schalter stehen in `scripts/dev/pictures.gd` (`read_args`).

## Städte prüfen

Lässt jede Stadt zwei Minuten ohne Bild laufen und meldet Skriptfehler, steckengebliebene Autos und Leute, die durch Warteschlangen laufen. Die CI macht das bei jedem Pull Request:
```bash
tools/check_cities.sh
```

## Eine Stadt neu bauen

Der Plan jeder Stadt steht in `tools/web/js/<stadt>.js`. Ein Befehl macht daraus die Stadt im Spiel (Einzelheiten in [PORTING.md](PORTING.md)):
```bash
THREE=<pfad zu three.min.js 0.160> bash tools/make_city.sh paris
```

Die Straßenpläne folgen Kartendaten von © OpenStreetMap-Mitwirkenden (ODbL), stark vereinfacht (`data/roads.json`).

## Build und Deployment

`.github/workflows/deploy-web.yml` baut bei jedem Pull Request die Web-Version (als Test) und veröffentlicht sie bei jedem Push auf `main` über GitHub Pages.

Hinweis: In `export_presets.cfg` steht ein lokaler Windows-Pfad zur Export-Vorlage. Für einen eigenen Web-Export die Vorlagen über *Editor → Export-Vorlagen verwalten* installieren und `custom_template/release` lokal leer lassen; die CI macht das automatisch.
