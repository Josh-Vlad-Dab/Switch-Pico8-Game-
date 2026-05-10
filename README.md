# Switch-Pico8-Game-
A game made for my Human Computer Interactions course


# switch

a pico-8 platformer where you switch between three forms to overcome obstacles and enemies.


## forms

you have three forms, switched with **z**. each has a unique ability:

- **red form** — melee attack with **x**. close range, lunges forward, deals damage to enemies
- **yellow form** — jump with **x**. The only form that can jump.
- **blue form** — dash with **x**. horizontal dash that ignores gravity.

switching forms plays a short transition animation and briefly freezes movement.


## hazards

- **lasers** — vertical laser walls marked by animated sprites. they knock you back based on which side you hit them from. dash through them to pass safely.
- **lava** — instant knockback upward on contact.
- **walker enemies** — patrol back and forth, deal contact damage.
- **shooter enemies** — face the player and fire horizontal projectiles. projectiles deal one heart of damage on contact then disappear.

---

## checkpoints

touch a checkpoint tile to save your position and current coin count. on death you respawn at the last checkpoint with full health. coins collected after the checkpoint are lost on death. kills are also rolled back to prevent farming.

---

## scoring

| item | value |
|---|---|
| coin collected | +100 |
| enemy killed | +500 |
| win bonus | +1000 |
| each death | -100 |

score is shown on the end screen after reaching the goal. minimum score is 0.

---

## controls

| button | action |
|---|---|
| left / right | move |
| down | drop through one-way platforms |
| z | switch form |
| x | action (attack / jump / dash) |

---

## tips

- you can only jump as the yellow form — switch before you need to, not after you fall.
- lasers knock you back hard, but a well-timed dash lets you pass right through.
- falling from a great height stuns you on landing. try not to fall too far.
- shooter enemies always aim at you. use cover or dash through their projectiles.
- checkpoints restore full health. backtrack if you need to heal.

---

## credits

built in [pico-8](https://www.lexaloffle.com/pico-8.php).
