class_name Person extends RefCounted
## Somebody in the streets: a tourist, a local, a guide or the VIP. What is known about them; people.gd decides what they do.

const STRAIGHT := 1 << 30         # for sway: nothing is left to move

# who it is
var i := 0                        # number of their place on the map
var kind := ""                    # "" tourist or guide, "local", or "vip"
var trip                          # the Tourism.Tourist this person is, or null
var speed := 2.4
var size := 1.0
var looks := Color()              # clothes, see People.dress()
var own := 0.0                    # rhythm of the steps
var robe: MeshInstance3D          # carried along: the VIP's clothes, Matteo's roses, or the rose somebody bought

# what they are doing
var state := ""                   # walk, queue, enter, look, out, leave, go_home, to_stop, wait, board, ride, guide, errand, gone
var t := 0.0                      # seconds left of it, where it takes a certain time
var last := -1.0                  # when it had its last turn
var idle := false                 # stands still or is out of the picture: every second turn will do
var cheer := 0.0                  # seconds they go on cheering ...
var hop := 0.0                    # ... and how high they jump right now
var buy := 0.0                    # stands still to buy a rose

# where they are
var pos := Vector3.ZERO
var ry := 0.0                     # which way they look
var want := INF                   # direction to turn to
var moving := false
var place: SightPlace                  # the sight they are at or on the way to ...
var spot := -1                    # ... their place on its grounds
var slot := -1                    # ... or in its line
var stop: Buses.Stop              # the bus stop this person waits at
var next: Buses.Stop              # and the one they get off at

# their way
var path := PackedVector4Array()  # w = 1: step inside here
var leg := 0                      # the point they are walking to
var from := Vector3.INF           # where the part of the way they are on begins, and how long it is
var whole := 0.0
var porch := 0                    # so many points at the start of the way lead out of a building or a bus
var skip := 0.0                   # seconds behind a wall, on the way to a seat
var wob := 0.1                    # how far to the right of the ideal line they keep
var sway := STRAIGHT              # the next point of it that has to be moved a little to the right, see People._sway

# at a crossing
var near := false                 # on a crossing, or about to use one
var on := 0                       # the crossing this person is on
var into := 0                     # the crossing this person is about to step on
var asks := 0                     # the crossing they want to use but may not yet
var held := 0.0                   # seconds they have waited there

# how they are shown
var hidden := false
var show := 1.0                   # 0 to 1: how visible ...
var grow := 0.0                   # ... they have just come, or are about to vanish
var out := 1.0
var h := 0.12                     # drawn height, follows pos.y softly
var msg := Transform3D()          # what the graphics card knows: from where to where, see glide.gd
var told := false                 # does it know anything yet?
var calm := false                 # stands still ...
var was := Vector3.INF            # ... here ...
var aim := INF                    # ... and looks there: nothing new to tell
var eyed := -1                    # which view it was last compared with
