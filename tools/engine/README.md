# The engine of the web version

Godot's own web template weighs 32 MB (9.6 MB on the way to the player), and most of it this game never uses: physics, navigation, video, XR, the big text machine.
`.github/workflows/engine.yml` builds one without them from the source of the same version of Godot. It runs when something in this folder changes, or by hand, and leaves
`web_nothreads_release.zip` as an artifact. The one that is in use lies here; the workflow that publishes the game takes it (and Godot's own if it is not there).

A new version of Godot: change GODOT_VERSION in both workflows and EMSCRIPTEN here in engine.yml (the browser's console names it at the start of the game), and put the new zip here.
Does the game suddenly need something that was left out, the console says `Class ... is disabled` or `Unknown class`: take it out of options.txt.
