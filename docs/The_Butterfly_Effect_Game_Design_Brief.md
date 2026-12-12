# THE BUTTERFLY EFFECT

## Game Design Brief & Single-Level Gameplay Blueprint

**Tagline:** *One Move. Infinite Consequences.*\
**Genre:** Environmental puzzle / physics-based exploration\
**Visual style:** 2D side-view pixel art\
**Scope:** One ordinary room that gradually transforms through a
connected chain of puzzles\
**Core experience:** Explore, interpret a riddle, find an object, change
its position or state, observe the consequence, and use the changed room
to solve the next puzzle.

------------------------------------------------------------------------

# 1. High Concept

*The Butterfly Effect* is a pixel-art environmental puzzle game set
entirely inside one ordinary bedroom. At first glance, the room looks
familiar and harmless: a bed, desk, bookshelf, lamp, chair, window,
clock, boxes, books and other everyday objects.

The player makes one tiny change---returning a misplaced book to a
shelf. That action disturbs a small object that had been holding
something else in place. The object falls, the room's balance changes,
and a chain of consequences begins.

Each new consequence introduces a short riddle. The riddle hints at an
object or relationship in the room. The player explores, identifies the
relevant object, and physically moves, rotates, pushes, pulls, places or
activates it. That action changes the environment and reveals the next
playable puzzle.

The room remembers what the player has done. Objects stay where they are
left, mechanisms remain activated, and earlier changes continue to
affect later puzzles. The player is not simply completing unrelated
mini-games: they are gradually reshaping one connected environment.

**The central promise:** The player never needs to leave the room. The
room itself becomes the puzzle.

## Design pillars

1.  **Small action, large consequence:** A tiny, ordinary interaction
    causes a meaningful environmental change.
2.  **One persistent room:** The same bedroom evolves instead of being
    replaced by separate puzzle maps.
3.  **Riddle-led discovery:** Clues describe what to notice or change
    without simply naming the solution.
4.  **Different kinds of thinking:** Each stage introduces a distinct
    interaction or physics idea.
5.  **Visible cause and effect:** Players should be able to see what
    changed and understand why.
6.  **Experimentation over guessing:** Players can test ideas, observe
    feedback and recover from mistakes.
7.  **A satisfying chain:** Each puzzle grows naturally from the
    consequences of the previous one.

------------------------------------------------------------------------

# 2. Player Fantasy and Experience

The player should feel like a curious person investigating an ordinary
room that is behaving in increasingly unusual ways.

At the beginning, the player thinks they are tidying or correcting
something. As the room changes, they realise that objects are connected
in ways they did not notice. By the end, they understand that the room's
systems---weight, light, gravity, water, airflow and mechanisms---can be
influenced through small changes.

The emotional progression should be:

-   **Curiosity:** What is unusual about this room?
-   **Discovery:** That small object was affecting something else.
-   **Surprise:** The room changed much more than expected.
-   **Understanding:** I can work out how these objects are connected.
-   **Experimentation:** What happens if I move this instead?
-   **Mastery:** I understand the room's rules.
-   **Payoff:** All the small changes have finally made escape possible.

The game should feel clever and playful, not punishing or frightening.

------------------------------------------------------------------------

# 3. Setting: The Ordinary Bedroom

## 3.1 Visual identity

Use a warm, detailed, side-view pixel-art bedroom. It should look like a
believable lived-in room rather than a fantasy dungeon or laboratory.

Suggested atmosphere:

-   Warm afternoon or late-evening light.
-   Muted, cosy colours with a few brighter interactive objects.
-   Pixel-art furniture with clear silhouettes.
-   Small details such as dust in a sunbeam, a gently moving curtain, a
    ticking clock and scattered stationery.
-   Subtle sound effects: footsteps, wood creaks, a book sliding, a
    switch clicking, a glass object rolling and a mechanism moving.
-   A fixed side-on camera so the player can understand the room's
    layout.

The room can become surreal through its physics and interactions while
its furniture and visual identity remain recognisably ordinary.

## 3.2 Room layout

The bedroom should be designed as one continuous playable space.

Suggested left-to-right arrangement:

-   **Left side:** Entry point, bed, bedside table and a few boxes.
-   **Centre-left:** Bookshelf, decorative stone and a small floor area.
-   **Centre:** Study desk, chair, lamp, books and stationery.
-   **Centre-right:** Window, curtains, flowerpot and a small fan.
-   **Right side:** Door, lock mechanism and the route to the exit.

The layout must leave enough open floor space for the player to walk,
carry objects and see environmental changes. Furniture can overlap
visually, but important interactable objects must remain readable.

## 3.3 Main room objects

  -----------------------------------------------------------------------
  Object                              Possible interaction or role
  ----------------------------------- -----------------------------------
  Misplaced book                      The first object the player returns
                                      to its place

  Decorative stone                    Falls and becomes the pivot for the
                                      room-balancing puzzle

  Bookshelf                           Holds books; may block access or
                                      affect light and balance

  Books                               Movable weights; can also reveal or
                                      hide objects

  Backpack                            Heavy movable object used in
                                      balancing

  Chair                               Movable furniture; can help the
                                      player reach objects

  Small table                         Movable weight and possible
                                      obstruction

  Flowerpot                           Movable object; can be part of a
                                      later environmental clue

  Desk lamp                           Can be switched on, moved and
                                      rotated

  Mirror                              Redirects light

  Wall clock                          Its pendulum can react to room
                                      movement and reveal a small item

  Magnet                              Used to attract selected metal
                                      objects

  Metal pieces                        Small items used in a mechanism

  Window                              Can open to let wind into the room

  Curtains                            React to airflow and can affect the
                                      route of the breeze

  Fan                                 Can redirect or strengthen airflow

  Loose papers                        Show the direction of airflow

  Valve or tap                        Controls water flow in a later
                                      puzzle

  Floating objects                    Can become stepping stones when
                                      water rises

  Door and lock                       Final objective; requires the
                                      collected key and activated
                                      mechanism
  -----------------------------------------------------------------------

Not every object must be used in every puzzle. The room should contain
enough decorative detail to feel natural, while important objects
receive clearer visual emphasis.

------------------------------------------------------------------------

# 4. Core Gameplay Loop

Every puzzle follows the same readable loop:

1.  **Notice:** A new environmental change or clue attracts the player's
    attention.
2.  **Read:** A short riddle appears.
3.  **Explore:** The player moves around the room and inspects possible
    objects.
4.  **Interpret:** The player works out which object, property or
    relationship the riddle refers to.
5.  **Manipulate:** The player moves, rotates, picks up, drops, pushes,
    pulls or activates the object.
6.  **Observe:** The room reacts. The player sees and hears the
    consequence.
7.  **Understand:** The consequence reveals a new clue, route, object or
    mechanic.
8.  **Continue:** The next riddle begins, while previous changes remain
    in the room.

A successful action should never feel like a random trigger. The player
should see a clear physical or mechanical relationship between the
action and its consequence.

## Riddle presentation

Show riddles in a compact, attractive pixel-art dialogue panel. The
panel should not cover the object the player needs to inspect.

Example:

> **"I have a spine but no bones. Put me where I belong."**

The player can close the panel and explore. The riddle can remain
accessible in a small journal or clue log.

## Interaction vocabulary

Keep the controls simple and consistent:

-   Move left/right: A/D or arrow keys.
-   Jump: Space.
-   Interact / pick up / put down: E.
-   Drop or cancel carrying: Q or the same interaction key, depending on
    the final control scheme.
-   Rotate an object: Q/E while holding it, or left/right interaction
    prompts.
-   Inspect clue: E near a highlighted object.

Do not give every object a completely different control scheme. The
challenge should come from understanding the environment, not memorising
controls.

------------------------------------------------------------------------

# 5. The Persistent-Room Rule: The Room Remembers

This is one of the most important features.

-   Objects remain where the player leaves them.
-   If a chair is moved during an earlier puzzle, it stays in that
    position.
-   If a lamp is rotated, its light direction remains changed.
-   If a valve is opened, the water state remains changed until the
    player closes it.
-   If a mechanism is activated, it stays activated unless the puzzle
    specifically requires a reversible state.
-   Earlier changes can affect later puzzles.

The room should not automatically reset between riddles. A new riddle is
a new consequence in the same evolving environment.

## Player recovery

Experimentation should be encouraged, so avoid making every incorrect
move permanently ruin the level.

Useful recovery options:

-   Allow most movable objects to be repositioned.
-   Let the player undo the last object movement where practical.
-   Use a checkpoint after each major chain reaction.
-   If the room becomes temporarily difficult to navigate, provide a
    safe reset for the current mechanism---not a full-room reset.
-   Make dangerous or irreversible states rare and clearly signposted.

The player should feel free to experiment without fearing that one
mistake has destroyed the run.

------------------------------------------------------------------------

# 6. Complete Single-Level Gameplay

## Opening: The misplaced book

The game begins with the player standing inside the bedroom. The room is
quiet and ordinary. The exit door is visible, but it is not yet the
focus.

The player can walk around and inspect objects. A book on the floor or
at an unusual angle on the shelf is visually noticeable.

### Riddle 01

> **"I have a spine but no bones. Put me where I belong."**

### Player action

-   The player approaches the misplaced book.
-   An interaction prompt appears.
-   The player picks it up.
-   The player places it back in the bookshelf.

### First consequence

The book had been wedged against a small decorative stone. Once the book
is removed, the stone rolls off the shelf and falls onto the floor near
the centre of the room.

The floor gives a small creak. A subtle camera movement and a few
objects shifting tell the player that something larger has changed.

The stone becomes the central pivot for the first major puzzle.

------------------------------------------------------------------------

## Puzzle 1: The Balance

**Mechanic:** Weight distribution, torque and equilibrium.

### Situation

The bedroom is mounted on a hidden central balancing mechanism. The
decorative stone has slipped into the pivot position, revealing that the
floor and much of the room can tilt like a giant seesaw.

The room leans to one side. Loose books slide, the chair shifts and
objects begin to move. The player must restore a stable balance.

### Riddle 02

> **"Too much on one side, too little on the other. Move the weight
> until neither side is stronger."**

### Playable interface

The player can move selected pieces of furniture and objects:

-   Backpack.
-   Stack of books.
-   Chair.
-   Small table.
-   Flowerpot.
-   Other clearly marked movable weights.

Each object has a weight value. Its distance from the central pivot also
matters.

The puzzle is not simply to put the same number of objects on each side.
A heavy object close to the pivot can have a different effect from the
same object far away.

### Simple physics rule

For a simplified seesaw model:

**Torque = Weight × Distance from pivot**

The room is balanced when the total turning effect on the left equals
the total turning effect on the right.

In a game implementation, use a simplified, readable model rather than
requiring realistic engineering simulation. Give each object a defined
mass value and calculate its contribution based on its position relative
to the pivot.

### Feedback

-   Show the room's tilt visibly.
-   Objects slide slightly when the room is unbalanced.
-   A small balance indicator can show whether the room is leaning left
    or right.
-   Do not reveal the exact correct placement immediately.
-   Give the player feedback after each move.

### Success condition

The player reaches a stable balance within an acceptable tolerance.

The room settles. The floor stops tilting, and the wall clock begins
swinging normally again.

### Next consequence

The clock's pendulum swings and knocks a small key loose from behind the
clock. The key falls behind the bookshelf, where it cannot be reached
from the floor.

This introduces the next riddle.

------------------------------------------------------------------------

## Puzzle 2: The Hidden Key

**Mechanic:** Exploration, rearranging objects and using furniture to
reach hidden spaces.

### Riddle 03

> **"I hide behind the stories you have read. Move what holds them, and
> find what fell."**

### Player discovery

The player notices that the key has fallen behind the bookshelf. The
shelf is too close to the wall to reach behind.

### Playable actions

1.  Move the small table away from the bookshelf.
2.  Move the chair into a useful position.
3.  Use the chair to reach the upper or rear part of the shelf.
4.  Shift selected books or carefully move the shelf if the design
    permits.
5.  Reach behind the bookshelf and collect the key.

The puzzle should use spatial reasoning rather than a long sequence of
arbitrary clicks.

### Success condition

The player collects the key. It remains in a small inventory slot or
visible key indicator.

### Next consequence

Moving the small table exposes a wall switch and reveals that the desk
lamp is connected to it. The player notices a symbol or unusual mark on
the wall, but it is hidden by darkness or a shadow.

This introduces light manipulation.

------------------------------------------------------------------------

## Puzzle 3: The Light and the Shadow

**Mechanic:** Light direction, shadows, object placement and optional
shadow platforms.

### Riddle 04

> **"I have no shape of my own, yet I follow everything. Find me where
> the light cannot reach."**

### Situation

The player switches on the desk lamp. Its light creates shadows across
the wall and floor.

A hidden symbol is partly covered by a shadow. The player must change
the arrangement of objects and the direction of the light to reveal it.

### Playable actions

The player can:

-   Move the desk lamp.
-   Rotate the lamp.
-   Move the chair.
-   Move a flowerpot or box.
-   Rotate a mirror to redirect light.

### Main objective

Position the light and objects so that the entire hidden symbol becomes
visible.

The symbol can be a simple pattern, sequence or visual clue. It should
be readable in pixel art and should not require extremely precise pixel
placement.

### Optional stronger twist: solid shadows

If scope and implementation time allow, introduce the idea that a
particular shadow becomes a temporary platform.

For example:

-   A lamp casts a shadow across a gap.
-   A correctly aligned object extends the shadow.
-   A mirror redirects the light and changes the shadow shape.
-   When the shadow forms a continuous route, the player can cross it.

This should be a controlled game mechanic, not an attempt to make every
ordinary shadow physically solid.

### Success condition

The symbol is fully revealed or the shadow bridge becomes continuous.

### Next consequence

Revealing the symbol activates a small wall compartment. It opens and
reveals a magnet.

The next riddle introduces magnetism.

------------------------------------------------------------------------

## Puzzle 4: The Magnet

**Mechanic:** Magnetic attraction and object collection.

### Riddle 05

> **"I pull without touching. I attract what cannot resist me. Find what
> I can bring together."**

### Situation

The player collects the magnet from the hidden compartment. Several
small metal objects are scattered around the room.

### Playable objects

-   Paperclips.
-   A metal pin.
-   A washer or small metal piece.

### Player actions

-   Pick up the magnet.
-   Move it near metal objects.
-   Observe which objects respond.
-   Collect the required pieces.
-   Bring them to a small mechanism near the door.

The game should clearly distinguish magnetic objects from non-magnetic
decorative objects through visual feedback or a subtle sound.

### Success condition

The player collects the required metal pieces and places them into the
mechanism.

### Next consequence

The mechanism releases a latch on the window. The window opens, and wind
enters the room. The curtains move and loose papers begin to flutter.

This introduces airflow.

------------------------------------------------------------------------

## Puzzle 5: The Wind

**Mechanic:** Airflow direction, movable obstacles and environmental
response.

### Riddle 06

> **"You cannot see me, but I move everything. Give me a path, and I
> will show you the way."**

### Situation

The open window lets wind into the room. The player can observe the
direction of the breeze through moving curtains and loose papers.

A small paper pinwheel is on the desk, but it is not spinning.

### Playable objects

-   Curtains.
-   Cardboard box.
-   Loose papers.
-   Small fan.
-   Paper pinwheel.

### Player actions

The player changes the arrangement of objects to guide the airflow
towards the pinwheel.

For example:

1.  Move the cardboard box so it redirects the breeze.
2.  Adjust the curtains to reduce or redirect the airflow.
3.  Position the fan to help guide the wind.
4.  Observe the paper and curtain animations to understand the direction
    of airflow.
5.  Make the pinwheel spin.

### Success condition

The pinwheel spins for a short, continuous period.

### Next consequence

The pinwheel's movement presses a small button underneath the desk. The
button activates the electronic part of the door lock.

The door lock begins blinking, but the door still needs the key
collected in Puzzle 2.

At this point, the player understands that earlier actions and collected
objects are coming together.

------------------------------------------------------------------------

## Optional Puzzle 5B: The Water

**Mechanic:** Water flow, floating objects and route construction.

This is an optional extension if the game jam schedule allows another
substantial puzzle. It should be included only if it can be integrated
without making the level too long.

### Riddle

> **"I follow the path you give me. Guide me well, and what was heavy
> may rise."**

### Situation

A small leak or hidden water channel is revealed after the airflow
mechanism activates. The player finds a valve or tap.

### Playable actions

-   Turn the valve.
-   Redirect the water into a shallow section of the room.
-   Watch lightweight objects float.
-   Move floating objects into useful positions.
-   Use them as temporary stepping stones or to carry a small object to
    an otherwise inaccessible place.

### Success condition

The player uses the floating objects to reach or activate a small
mechanism.

### Design note

Water should be a clear, controlled mechanic. The room does not need a
complex fluid simulation. A few defined water levels and floating object
states are enough to communicate the idea.

If this optional puzzle is included, it should connect to the final door
mechanism rather than feeling like an unrelated bonus.

------------------------------------------------------------------------

## Final Puzzle: The Exit

**Mechanic:** Combining earlier discoveries and completing the chain.

### Final riddle

> **"You changed the room without changing its walls. What began with
> one misplaced thing must now bring everything together."**

### Situation

The door's electronic lock is active, but it remains closed.

The player has already: - Collected the key. - Activated the pinwheel
mechanism. - Changed the room's balance. - Revealed the hidden symbol
and opened the compartment.

### Final actions

1.  Approach the door.
2.  Use the collected key in the lock.
3.  Ensure the electronic mechanism is activated.
4.  Interact with the door.
5.  Watch the lock release.
6.  Open the door and leave the room.

### Ending

The room becomes quiet. The chain of movements stops. The player exits.

Show a short completion message:

**LEVEL COMPLETE**

*One small move changed everything.*

------------------------------------------------------------------------

# 7. Additional Physics and Environmental Ideas

These are possible mechanics for the same room or future expansions.
They should not all be forced into the first playable version.

## 7.1 Gravity shift

A small special object changes the direction of gravity when moved or
rotated.

Possible effects:

-   Books fall towards a wall.
-   Furniture shifts to another surface.
-   The player can use a wall as a temporary floor.
-   A previously unreachable object becomes accessible.

Keep the rule consistent and communicate the active gravity direction
clearly. This is a larger mechanic and may be better suited to a later
update or a more advanced section.

## 7.2 Water and buoyancy

Changing a valve redirects water.

Possible effects:

-   Water fills a shallow section.
-   Light objects float.
-   Floating objects become stepping stones.
-   A floating object can reach a switch or carry a small item.

## 7.3 Chain-reaction mechanisms

A single object can affect more than one system.

For example, moving a bookshelf might:

-   Change the room's balance.
-   Block a window.
-   Change a shadow.
-   Knock a book down.
-   Reveal a pressure plate.

This is the strongest expression of the game's central theme. It makes
the room feel interconnected rather than like a row of isolated puzzle
stations.

------------------------------------------------------------------------

# 8. Object Interaction System

Important objects should be more than decorative assets. Each should
have clear properties and possible consequences.

## 8.1 Core object properties

  -----------------------------------------------------------------------
  Property                            Meaning
  ----------------------------------- -----------------------------------
  Mass                                How heavy the object is

  Position                            Where the object is located

  Orientation                         Which direction it faces or points

  Movability                          Whether it can be picked up, pushed
                                      or rotated

  Material/type                       Wood, metal, paper, glass, fabric,
                                      etc.

  Interaction                         What the player can do with it

  Effect                              Which environmental systems it can
                                      influence

  State                               Its current condition, such as
                                      open, closed, on, off, wet or
                                      activated
  -----------------------------------------------------------------------

## 8.2 Interaction types

Use a small, reusable interaction set:

-   Pick up.
-   Put down.
-   Push.
-   Pull.
-   Rotate.
-   Switch on/off.
-   Open/close.
-   Turn a valve.
-   Inspect.
-   Use an inventory item.

Avoid creating a unique interaction system for every object unless there
is a strong gameplay reason.

## 8.3 Object examples

  Object          Interaction               Possible consequence
  --------------- ------------------------- -----------------------------------------------
  Book            Pick up and move          Releases a wedged object or changes weight
  Bookshelf       Push or move              Changes balance, access or light
  Backpack        Pick up and place         Changes weight distribution
  Chair           Move                      Changes balance and helps reach objects
  Table           Move                      Changes balance or reveals a switch
  Lamp            Switch on, move, rotate   Changes light and shadows
  Mirror          Rotate                    Redirects light
  Box             Push                      Changes airflow or activates a pressure plate
  Magnet          Move near metal           Attracts selected metal objects
  Valve           Turn                      Changes water flow
  Fan             Switch or rotate          Changes airflow
  Curtains        Move or open              Changes airflow and light
  Rope or lever   Pull or activate          Changes a mechanism
  Door key        Use                       Unlocks the final door

Not every object needs every property. Give each object only the systems
it needs.

------------------------------------------------------------------------

# 9. Riddle and Clue Design

Riddles should be short, understandable and connected to the object or
property the player needs to notice.

## Riddle design rules

1.  Describe the object's identity, function or behaviour indirectly.
2.  Avoid clues that could refer equally well to many unrelated objects.
3.  Give the player enough visual evidence to connect the riddle to the
    room.
4.  Make the solution depend on an action, not simply selecting the
    correct object.
5.  Let the environment provide feedback when the player is close to the
    right idea.
6.  Do not make the wording so poetic that it becomes impossible to
    understand.

## Current riddle list

  -----------------------------------------------------------------------
  Stage                               Riddle
  ----------------------------------- -----------------------------------
  Opening                             "I have a spine but no bones. Put
                                      me where I belong."

  Balance                             "Too much on one side, too little
                                      on the other. Move the weight until
                                      neither side is stronger."

  Hidden key                          "I hide behind the stories you have
                                      read. Move what holds them, and
                                      find what fell."

  Light and shadow                    "I have no shape of my own, yet I
                                      follow everything. Find me where
                                      the light cannot reach."

  Magnet                              "I pull without touching. I attract
                                      what cannot resist me. Find what I
                                      can bring together."

  Wind                                "You cannot see me, but I move
                                      everything. Give me a path, and I
                                      will show you the way."

  Optional water                      "I follow the path you give me.
                                      Guide me well, and what was heavy
                                      may rise."

  Final                               "You changed the room without
                                      changing its walls. What began with
                                      one misplaced thing must now bring
                                      everything together."
  -----------------------------------------------------------------------

## Hint system

Hints should be progressive:

-   **Hint 1:** Direct the player's attention towards a relevant area.
-   **Hint 2:** Suggest the property they need to think about, such as
    weight, light or airflow.
-   **Hint 3:** Give a more specific suggestion about the interaction.

Hints should not immediately reveal the exact solution. The player
should retain the satisfaction of solving the puzzle.

------------------------------------------------------------------------

# 10. Feedback and Readability

Players must understand that the room has reacted to their actions.

Use multiple forms of feedback:

## Visual feedback

-   Small objects visibly roll, fall, swing or slide.
-   The room's tilt changes smoothly.
-   The lamp's light cone changes when rotated.
-   Shadows visibly move.
-   Curtains and papers respond to airflow.
-   Metal objects move towards the magnet.
-   Floating objects rise with the water.
-   Mechanisms visibly move when activated.

## Audio feedback

-   Soft pickup and placement sounds.
-   Wooden creaks when furniture moves.
-   A rolling sound for the stone.
-   A low mechanical sound when the room tilts.
-   A switch click when a mechanism activates.
-   A distinct success sound when a puzzle is solved.
-   A subtle audio change when the next riddle appears.

## Interface feedback

-   Small interaction prompts near objects.
-   A compact riddle panel.
-   A clue journal.
-   A small inventory indicator for collected items.
-   Optional balance indicator during the seesaw puzzle.
-   Clear state indicators for switches, locks and mechanisms.

Avoid filling the screen with instructions. The room should communicate
most of the information.

------------------------------------------------------------------------

# 11. Level Flow and Dependency Map

The intended chain is:

``` text
Misplaced book
      |
      v
Book returned to shelf
      |
      v
Decorative stone falls
      |
      v
ROOM BALANCE PUZZLE
      |
      v
Room becomes level
      |
      v
Clock pendulum knocks loose key
      |
      v
HIDDEN KEY PUZZLE
      |
      v
Player reaches behind bookshelf
      |
      v
Key collected; table moved
      |
      v
Wall switch and lamp revealed
      |
      v
LIGHT AND SHADOW PUZZLE
      |
      v
Hidden symbol revealed
      |
      v
Wall compartment opens
      |
      v
MAGNET PUZZLE
      |
      v
Metal pieces collected
      |
      v
Window latch releases
      |
      v
WIND PUZZLE
      |
      v
Pinwheel spins and presses button
      |
      v
Door electronics activate
      |
      v
Key + active mechanism
      |
      v
EXIT OPENS
```

The optional water puzzle can be inserted before the final door if it
contributes a meaningful consequence and can be implemented reliably.

## Important dependency rule

Do not make the player complete a puzzle and then discover that its
consequence has no purpose. Every major stage should do at least one of
these:

-   Reveal the next object.
-   Open a new part of the room.
-   Change a physical rule.
-   Create a new route.
-   Activate a mechanism.
-   Provide an item needed later.
-   Change an earlier object in a way that matters later.

------------------------------------------------------------------------

# 12. Difficulty and Fairness

The difficulty should come from understanding relationships, not from
hidden pixel-perfect interactions.

## Make puzzles fair

-   Important objects should have distinct silhouettes.
-   Interactable objects should have subtle visual cues.
-   Riddles should point towards a recognisable object or property.
-   The player should see the result of a wrong move.
-   Important objects should not be hidden behind purely decorative
    clutter.
-   The game should not require frame-perfect timing unless timing is
    the actual mechanic.

## Make puzzles interesting

-   Let the player test different arrangements.
-   Give objects different weights and useful positions.
-   Make light and shadow respond visibly to movement.
-   Let airflow be visible through curtains and paper.
-   Let magnetic attraction be selective and consistent.
-   Make previous changes persist.

## Avoid frustration

-   Provide a way to recover movable objects.
-   Keep the player from getting permanently trapped by an ordinary
    mistake.
-   Give hints after a reasonable period of inactivity, without forcing
    them.
-   Make the current objective clear even when the solution is not.
-   Use checkpoints after major environmental changes.

------------------------------------------------------------------------

# 13. Visual and Audio Direction

## Pixel-art visual style

Recommended style:

-   2D side-view pixel art.
-   Consistent tile and sprite scale.
-   Readable furniture silhouettes.
-   Limited, cohesive colour palette.
-   Warm ambient lighting at the beginning.
-   Slightly more dramatic lighting as the room changes.
-   Smooth, small animations that preserve the pixel-art look.

The bedroom should not become visually unrecognisable. Its ordinary
appearance is what makes the consequences surprising.

## Animation priorities

Prioritise these animations:

1.  Player walking and jumping.
2.  Picking up and placing objects.
3.  Book sliding into the shelf.
4.  Stone rolling and falling.
5.  Room tilting and settling.
6.  Clock pendulum swinging.
7.  Key falling.
8.  Lamp turning and light changing.
9.  Mirror rotating.
10. Magnet attracting metal pieces.
11. Curtains and papers moving in the wind.
12. Pinwheel spinning.
13. Door lock activating and door opening.

## Sound design

Use sound to reinforce cause and effect:

-   Ambient bedroom tone.
-   Clock ticking.
-   Footsteps.
-   Object pickup and drop.
-   Furniture scraping.
-   Stone rolling.
-   Wood creaking.
-   Lamp switch.
-   Magnetic attraction.
-   Window opening.
-   Wind.
-   Pinwheel spinning.
-   Lock clicking.
-   Door opening.

A short musical accent can accompany major chain reactions, but do not
drown out the environmental sounds.

------------------------------------------------------------------------

# 14. Technical Implementation Plan

The earlier technical concept considered Three.js, Rapier Physics,
Blender and Web Audio. Those tools are suitable if the project is being
built as a browser-based 3D environment, but the chosen visual direction
is now **2D pixel art**.

For a 2D pixel-art game, a 2D engine such as Godot is a natural option.
If the team has already committed to a different engine or web stack,
the same systems can be implemented there.

## Recommended system architecture

Keep the game divided into small systems:

### A. Player controller

Responsible for:

-   Walking.
-   Jumping.
-   Interacting.
-   Picking up and dropping objects.
-   Using inventory items.
-   Displaying interaction prompts.

### B. Object interaction system

Each interactable object should define:

-   Object ID.
-   Current position.
-   Current rotation.
-   Mass or weight, if relevant.
-   Whether it can be moved.
-   Available interaction types.
-   Current state.
-   Consequences or connected systems.

### C. Puzzle manager

Responsible for:

-   Current puzzle stage.
-   Riddle display.
-   Success conditions.
-   Hint progression.
-   Triggering the next stage.
-   Saving puzzle state.

### D. Environment manager

Responsible for:

-   Room tilt.
-   Lighting state.
-   Shadow state.
-   Gravity state, if implemented.
-   Water level.
-   Airflow state.
-   Mechanism activation.

### E. Inventory and clue journal

Responsible for:

-   Collected key.
-   Collected magnet or other tools.
-   Current clues.
-   Completed puzzle records.

### F. Audio and animation manager

Responsible for:

-   Environmental sound effects.
-   Object movement sounds.
-   Puzzle success cues.
-   Room transition animations.

## Physics implementation notes

Do not attempt to simulate every object in the bedroom with unrestricted
realistic physics. A controlled simulation will be more stable and
easier to tune.

### Balance puzzle

-   Assign a mass value to each movable object.
-   Calculate its distance from the pivot.
-   Calculate the net torque.
-   Convert the result into a target room tilt.
-   Smoothly animate the room towards that tilt.
-   Use a tolerance range for the solved state.
-   Prevent excessive rotation that would make the player or objects
    behave unpredictably.

### Light and shadow puzzle

-   Use a controlled light source.
-   Update the shadow projection when the lamp, mirror or objects move.
-   Define which shadow regions are valid or walkable if using shadow
    platforms.
-   Keep the collision shape separate from the visual shadow rendering.

### Magnet puzzle

-   Give each metal object a magnetic property.
-   Check the magnet's distance from eligible objects.
-   Move eligible objects towards the magnet in a controlled way.
-   Do not attract non-metal objects.

### Wind puzzle

-   Represent airflow as a simple directional field or a set of defined
    airflow zones.
-   Use curtains and loose papers as visual indicators.
-   Let boxes, fans and curtains alter the airflow route.
-   Trigger success when the pinwheel receives enough airflow for the
    required duration.

### Water puzzle, if included

-   Use a few discrete water levels rather than a full fluid simulation.
-   Define which objects float.
-   Update the positions of floating objects based on the water state.
-   Use simple collision and platform rules.

------------------------------------------------------------------------

# 15. Scope Control: What to Build First

The full concept contains many mechanics. For a game jam, a polished
short experience is better than many unfinished systems.

## Essential version

Build these first:

1.  One complete bedroom.
2.  Player movement and interaction.
3.  Persistent movable objects.
4.  Opening misplaced-book event.
5.  Room-balancing puzzle.
6.  Hidden-key puzzle.
7.  Light-and-shadow puzzle.
8.  Magnet puzzle.
9.  Wind puzzle.
10. Final door and ending.

## Optional stretch features

Only attempt these after the essential version works:

-   Solid shadow platforms.
-   Gravity shifting.
-   Water and buoyancy.
-   Multiple solutions for selected puzzles.
-   A full clue journal.
-   More complex chain reactions where one action affects several
    systems.
-   Extra animations and environmental details.

## Development milestones

### Milestone 1 --- Room prototype

-   Create the bedroom.
-   Add player movement.
-   Add camera and collision.
-   Place furniture and objects.

### Milestone 2 --- Interaction system

-   Implement picking up and dropping.
-   Implement pushing and rotating.
-   Add interaction prompts.
-   Ensure object positions persist.

### Milestone 3 --- First chain reaction

-   Implement the misplaced book.
-   Make the stone fall.
-   Add the room's balance mechanism.
-   Test the balance puzzle from beginning to end.

### Milestone 4 --- Exploration and key

-   Add the clock and pendulum event.
-   Add the key.
-   Add the bookshelf and chair interaction.

### Milestone 5 --- Light and shadow

-   Add lamp controls.
-   Add mirror rotation.
-   Add shadow and symbol logic.
-   Test visibility and clue readability.

### Milestone 6 --- Magnet and wind

-   Add magnetic object properties.
-   Add metal-piece collection.
-   Add the window, curtains and airflow.
-   Add pinwheel activation.

### Milestone 7 --- Ending and polish

-   Add the door lock.
-   Connect the key and electronic mechanism.
-   Add the ending.
-   Add audio, animations, hints and checkpoints.
-   Test the full level with a player who has not seen the design.

------------------------------------------------------------------------

# 16. Playtesting Checklist

Before calling the level complete, test the following:

## Understanding

-   Can a new player identify the first misplaced book?
-   Is the first riddle understandable?
-   Does the player notice the stone falling?
-   Can the player understand why the room tilts?
-   Are the later riddles connected to visible clues?

## Puzzle quality

-   Does each puzzle require a different kind of thinking?
-   Does each successful action visibly affect the room?
-   Are the mechanics consistent?
-   Can the player recover from incorrect object placement?
-   Are there any puzzles where the solution feels arbitrary?

## Persistence

-   Do objects stay where they are placed?
-   Do activated mechanisms remain activated?
-   Do previous changes affect later stages?
-   Does the room reset only when the player deliberately restarts?

## Completion

-   Can the player collect the key?
-   Can the player activate the door mechanism?
-   Does the final door require both conditions?
-   Can the player finish the level without a soft lock?

------------------------------------------------------------------------

# 17. What Makes This Game Different?

The game's identity should not be simply "an escape room with physics
puzzles."

It is about the connection between ordinary objects and unexpected
consequences.

A book is not just a book. It may be holding a stone in place.

A stone is not just a stone. It may become the pivot that changes the
entire room.

A chair is not just furniture. It may help the player reach a key, alter
a shadow or change the room's balance.

A lamp is not just a source of light. It may reveal a hidden symbol or
create a route.

The same room becomes increasingly complex because the player keeps
changing it.

## Three signature features

### 1. The room remembers

The environment retains the player's previous actions. The room becomes
a record of the player's decisions.

### 2. Multiple solutions

Where practical, allow different object arrangements to solve a puzzle.
Reward experimentation instead of requiring one exact sequence.

### 3. Unexpected consequences

An object can influence more than one environmental system. Moving
something may change balance, light, access or airflow simultaneously.

These features make the butterfly effect a real gameplay system rather
than just a title.

------------------------------------------------------------------------

# 18. Final Game Identity

# THE BUTTERFLY EFFECT

## One Move. Infinite Consequences.

**A pixel-art environmental puzzle adventure set inside one ordinary
bedroom, where every small action changes the environment and creates a
new problem to solve.**

The player begins by returning a misplaced book. That tiny action
releases a stone, changes the room's balance and starts a chain of
riddles and physics-based puzzles.

By moving and rearranging ordinary objects, the player discovers how
weight, light, shadows, magnetism, airflow and mechanisms are connected.

The room remembers every change. Nothing is isolated. Each solution
creates the next challenge, until all the player's small actions come
together to unlock the exit.

**The final design principle:**

> Don't ask the player to find the key to the room. Ask them to
> understand the room well enough to make their own way out.

------------------------------------------------------------------------

## Quick Reference

  -----------------------------------------------------------------------
  Category                            Final direction
  ----------------------------------- -----------------------------------
  Title                               The Butterfly Effect

  Tagline                             One Move. Infinite Consequences.

  Genre                               Environmental puzzle

  Visual style                        2D pixel art

  Setting                             One ordinary bedroom

  Main objective                      Reach and unlock the exit

  Core interaction                    Move, rotate, push, pull and
                                      activate objects

  Puzzle delivery                     Riddles that lead to environmental
                                      interactions

  Main mechanics                      Balance, exploration, light/shadow,
                                      magnetism, airflow

  Optional mechanics                  Gravity, water and buoyancy

  Signature feature                   The room remembers

  Puzzle philosophy                   Small actions create visible,
                                      connected consequences

  Scope                               One polished, complete playable
                                      level
  -----------------------------------------------------------------------
