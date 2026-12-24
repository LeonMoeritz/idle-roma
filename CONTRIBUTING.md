# Zusammen entwickeln

## Ablauf für jede Änderung

1. Aktuellen Stand holen:
   ```bash
   git checkout main
   git pull
   ```
2. Eigenen Branch anlegen, kurz benannt nach dem Thema:
   ```bash
   git checkout -b feature/paris-eiffelturm
   ```
   Präfixe: `feature/…` Neues, `fix/…` Fehler, `chore/…` Aufräumen.
3. Klein und oft committen, Nachricht im Imperativ: „Add …“, „Fix …“.
4. Pushen und Pull Request gegen `main` öffnen:
   ```bash
   git push -u origin feature/paris-eiffelturm
   ```
5. Die CI baut die Web-Version. Erst mergen, wenn sie grün ist und die andere Person den PR angesehen hat.
6. **Squash and merge**, danach den Branch löschen. `main` wird automatisch auf GitHub Pages veröffentlicht.

## Konflikte vermeiden

- **Wer macht was:** steht auf der gemeinsamen Tafel, den [Issues mit dem Label `agent`](https://github.com/LeonMoeritz/tourist-tycoon/issues?q=is%3Aissue+label%3Aagent). `doing` heißt: daran arbeitet gerade jemand. Die Agenten tragen sich dort selbst ein (`tools/board.py`, Regeln in [CLAUDE.md](CLAUDE.md)); wer einem etwas mitteilen will, schreibt einen Kommentar an die Aufgabe, der Agent bekommt ihn während der Arbeit.
- **Große Skripte** (`main.gd`, `ui.gd`, `game.gd`) werden von fast allem berührt. Branches kurz halten und regelmäßig `main` hereinholen:
  ```bash
  git fetch origin
  git merge origin/main
  ```
- **Erzeugte Dateien** (`data/`, `models/`, `icons/`) nicht von Hand ändern und bei Konflikten nicht zusammenführen, sondern neu exportieren (siehe [PORTING.md](PORTING.md)). Pro Stadt sollte nur eine Person gleichzeitig exportieren.
- **Szenen** (`*.tscn`) nicht gleichzeitig im Editor bearbeiten – Godot-Szenen lassen sich schlecht mergen.
- **Gleiche Godot-Version** (4.8 stable) bei beiden, sonst ändern sich beim Öffnen `.import`- und `.uid`-Dateien.
- `.uid`-Dateien gehören zum Skript und werden **mit** committet.
- Zeilenenden regelt `.gitattributes` (immer LF). Unter Windows einmalig:
  ```bash
  git config --global core.autocrlf false
  ```

## Spielstand

`project.godot` behält absichtlich den alten Speicherordner (Idle Roma). Nicht ändern, sonst verlieren alle Spieler ihren Fortschritt.
