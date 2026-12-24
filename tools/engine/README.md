# The engine of the web version

Godot's own web template weighs 32 MB (9.6 MB on the way to the player), and most of it this game never uses: physics, navigation, video, XR, the big text machine.
`.github/workflows/engine.yml` builds one without them from the source of the same version of Godot, when options.txt or without.build
changes or by hand, and commits it here as `web_nothreads_release.zip`, on the same branch. The workflow that publishes the game takes it.
- options.txt: what is left out as a whole (the options of Godot's own build)
- without.build: single classes that are left out (a build profile)

A new version of Godot: change GODOT_VERSION in both workflows and EMSCRIPTEN here in engine.yml (the browser's console names it at the start of the game), and the new zip comes by itself.
Does the game suddenly need something that was left out, the console says `Class ... is disabled` or `Unknown class`: take it out of without.build or options.txt.
Until then the workflow notices it by itself (tools/shader_list.js runs the game in a browser) and publishes with Godot's own big one.
