# Game plan

Status: 24 December 2026, eighth version. Talos, the Hydra, the Minotaur and Medusa exist in the [game](game) folder. The fights are not linked yet. Double-click [play.cmd](play.cmd) to start it.
Items marked **(test)** are design guesses that only a prototype can prove.

## 1. The game in one page

**Pitch:** Greek titans invade modern cities. You are one small fighter who breaks them apart and builds weapons from the pieces.

**The hook: "Break it and take it. Leave it and face it."**

- Each boss has 3 breakable parts. Each part owns one attack and one power.
- Break a part, and the boss loses that attack for the rest of the fight.
- After the kill, you take the power of **one** part that you broke.
- The next boss **inherits the attack** of one part that you did not break.
- Inherited attacks can **link** with the next boss's own attacks. Section 6 explains the grammar.

This rule makes the fight and the build the same decision. "Which part do I hit?" also means "What do I become?" and "What do I face next?"

A quick search found one similar game, a 2023 jam entry named [The Scrapper](https://itch.io/jam/boss-rush-jam-2023/rate/1930860). Its weapons grow from salvage that bosses drop. I found no game with the inheritance rule, but the search was not exhaustive.

**Main decisions**

| Question | Recommendation | Main reason |
|---|---|---|
| Camera | Fixed-angle, top-down, lower during boss fights | Keeps threats visible and makes titans rise above you |
| Art | Low-poly 3D, flat colors | Trees fall in any direction, and weapons swap without new sprites |
| Engine | Godot 4.8 with GDScript | One project gives a desktop build and a browser demo |
| Structure | 5 bosses to win, then endless | A run needs an ending before "endless" means something |
| Hero | Red-cloaked fighter with a folding blade-gun | Easy to follow from above, and one weapon model covers both attacks |
| Defense | Roll only at first, no parry | One defense is easier to tune and to read |

## 2. What to take from each game

| Game | Take | Leave |
|---|---|---|
| Furi | Duels built on counterattack. Healing rewards the riskier defense. | No upgrades at all |
| Dark Souls | Attacks commit you. Rolls have a vulnerable end. | Stamina bar, slow heal animation |
| Monster Hunter | Part breaks change the fight | Long hunts, material grind |
| Enter the Gungeon | Roll through bullets. Cover lasts for a moment. | Large pool of similar guns |
| Nier: Automata | Melee and ranged attacks flow together. A perfect dodge opens a counter. Giant machines that you climb. | Changes of game genre during a fight |
| Celeste | Forgiving inputs, instant retry | Platforming |
| Hollow Knight, Silksong | Clear boss tells. Landing hits funds your other tools. | Long walk back to the boss |
| Left 4 Dead 2 | A director that controls pacing | Co-op, for now |
| Ferra | Each boss is one object, and all its attacks come from it. Phase marks and a visible timer. | Garden tools as the theme |
| Black Myth: Wukong | Bosses as spectacle. You gain powers from defeated enemies. | Production scale |

Three research findings shape the plan:

1. **Boss games fail on sameness.** Critics of [Unyielder](https://www.kotaworld.it/en/en-games/4778-unyielder-the-boss-rush-that-surrenders-to-itself-recension) said that one learned boss teaches all of them. Player complaints about [BloodRush](https://vaporlens.app/app/2471390/blood_rush_undying_wish) name a small roster, a fixed order and a diluted perk pool.
2. **Shared ammo creates aggression.** In Hyper Light Drifter, one sword hit restores one bullet. One [design essay](https://hiddenwonders.xyz/encouraging-aggression-in-games/) argues that this removes the safe option to hoard and snipe.
3. **Filler hurts boss games.** Furi [left out minions, grinding and loot](https://www.thegamebakers.com/furi-and-creating-memorable-moments/) to keep the focus on bosses. Your waves must therefore be short and have a purpose.

## 3. Game loops

**Second to second (2 to 5 seconds)**

1. Read the tell.
2. Roll through the attack or bait it into the environment.
3. Hit with the sword. Each hit loads one bullet.
4. Fire the pistol to build stagger.
5. Finish the staggered target.

**One cycle (about 5 minutes)**

1. **Wave, 60 seconds.** Learn the arena and collect one upgrade.
2. **Boss, about 3 minutes.** Choose which parts to break.
3. **Reward, 20 seconds.** Take one power.
4. **Route, 10 seconds.** Choose one of two doors. Each door shows the biome, the boss, the inherited attack and any link.

**One run (25 to 30 minutes)**

Five cycles, then a victory screen. The player then stops or continues into endless mode.

**Between runs**

New weapons, powers, bosses and modifiers enter the pool. Permanent stat increases do not exist. The player improves, and the options grow.

## 4. Combat

### The sword and pistol need each other

| Tool | Job | Limit |
|---|---|---|
| Sword | Damage, part breaks, loads bullets | Puts you in danger |
| Pistol | Builds stagger, hits distant parts, triggers objects | 6 bullets, no pickups |
| Roll | Avoids damage, repositions | Vulnerable at the end |
| Finisher | Double part damage and restores 1 health | Only on a staggered target |

The player has **5 health points**, and most hits cost 1. Small numbers are easier to read than percentages.

Part damage counts at half value toward boss health **(test)**. A full break therefore costs time, and a fast kill leaves more parts for the next boss.

### One folding weapon

You still hold one melee and one ranged weapon. On screen they are **one object that folds** between two forms. The sword and pistol become a gunblade. The scythe and rifle become the signature pair.

- The ranged model attaches to a socket on the melee handle. All 16 pairs therefore need only 8 models.
- The fold animation plays during the attack, so it never delays an input.
- Heavy guns have **recoil that moves you**. Fire backward to close a gap, or forward to escape.
- Recoil has no protection frames. It adds to the roll and does not replace it.

### Controls

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Move | WASD | Left stick |
| Aim | Mouse | Right stick |
| Melee (hold for heavy) | Left click | Right shoulder |
| Shoot | Right click | Right trigger |
| Roll | Space | Left shoulder or B |
| Interact | E | A |

### Starting numbers (test)

These numbers are at 60 frames per second, and the prototype uses them. Expect to change all of them after you play.

| Value | Start at |
|---|---|
| Run speed | 11.4 m/s |
| Roll | 24 frames total, 6.2 m distance |
| Roll protection | Frames 1 to 14 |
| Roll recovery | Frames 15 to 24 |
| Perfect dodge window | First 6 frames |
| Input buffer | 9 frames |
| Boss tell | 32 to 38 frames in a barrage, 40 to 62 for one large attack, 74 to 86 for a boulder |
| Freeze on hit | 7 frames light, 12 for the third swing, 14 to 23 heavy, 7 to 13 for a heavy that misses, 18 finisher |
| Heavy charge | Ready after 16 frames, full after 46. A full charge deals double damage |
| Lunge | A sword swing carries you up to 7.5 m to a target |

For comparison, a [Dark Souls II wiki](https://darksouls2.wiki.gg/wiki/Rolling) lists 6 to 17 protected frames at 30 frames per second. Its normal roll has 25 frames.

### Impact rules

- A heavy hit, a finisher, a broken part and damage to you each show an **impact frame**. A heavy strike that misses also shows one. It is a pale tint with speed lines that fades in 3 to 8 frames. It never inverts the picture, because the user felt sick from strong flashes and shake.
- Impact frames appear at most 3 times each second. One key turns off flashes and shake.
- Each large hit uses the same recipe: freeze, impact frame, camera kick, sparks, dust and a low sound.
- The music becomes quieter for a moment on each large hit.

### Telegraph rules

Each large attack uses the same four steps:

1. **Raise.** The body turns away from the target. The limb stays inside the screen.
2. **Heat.** The limb glows and shakes. Embers move into it.
3. **Glint.** A bright flash and one clear sound appear 16 frames before the hit starts. This is the moment to roll.
4. **Strike.** The hit takes 6 frames. The ground turns white just before it lands.

A boulder follows the same rule. Talos slams his hand down and tears it out of the ground, lifts it, and throws it at its circle. Nothing falls without a visible cause.

### Feel rules

- **Commit, but not forever.** A swing locks you until its hit frames end. After that, a roll cancels the recovery.
- **Buffer inputs.** Celeste [remembers early presses and accepts late ones](https://maddythorson.medium.com/celeste-forgiveness-31e4a40399f1). Do the same for roll, melee and shoot.
- **Favor the player.** Make the player hurtbox smaller than the model. Make enemy hurtboxes slightly larger.
- **Act on press.** Furi's dash starts on [button release](https://www.thegamebakers.com/furi-and-creating-memorable-moments/) to allow a charge, and some players perceived lag. Avoid that problem.
- **Retry in under 2 seconds.**

## 5. Upgrades and synergies

Do not write a list of unique items. Build a small grammar, because its pieces combine. Bosses use the same tags (section 6), so your build can also use what a boss leaves behind.

**Power = trigger + effect**

| Triggers | Effects |
|---|---|
| Third melee hit | Burn: damage over time, ignites plants |
| Perfect dodge | Shock: jumps between targets, spreads in water |
| Last bullet | Freeze: slows, turns water into a bridge |
| Finisher | Push: throws targets into water, walls and cliffs |
| Part break | Echo: repeats your last attack |
| Object destroyed | Mark: the next melee hit deals more damage |

Six triggers and six effects give 36 powers from 12 pieces of code. Effects can start other triggers, and that is where synergies come from.

**Example builds**

- **Storm fisher:** The last bullet shocks. Push throws enemies into the river. Shock then hits everything in the water.
- **Lumberjack:** A destroyed object causes an echo. Each fallen tree repeats your heavy swing.
- **Ghost:** A perfect dodge marks the target. A mark makes the finisher come sooner.
- **Arsonist:** The third hit burns. Long grass carries the fire to the next group.

**Rules that keep builds healthy**

- Powers attach to a **slot** (melee, ranged or roll), not to a weapon. A new weapon never removes a build.
- One of every three offers matches a tag that the player already has.
- The first possible synergy appears by cycle 2.
- A chain of effects stops after 3 steps.
- Avoid flat bonuses such as "+10% damage". They do not change how you play.

### Weapons

You hold one melee and one ranged weapon. Each weapon must change your **position or timing**, not only its damage.

| Melee | Identity | Ranged | Identity |
|---|---|---|---|
| Sword | Balanced, three-hit string | Pistol | Accurate, safe while moving |
| Scythe | Wide arc, best at the outer edge | Rifle | Slow, pierces parts, recoil throws you |
| Hammer | Slow, destroys objects, high stagger | Shotgun | Close range, pushes enemies into objects |
| Twin blades | Fast, loads bullets quickly | Rocket launcher | One shot, destroys terrain, can hurt you |

**Unlocked combos** are powers with an input sequence. Example: roll, shoot, melee gives a spinning slash that loads three bullets.

## 6. Bosses

**Direction:** David against Goliath. Greek titans broke out of their prison, and they come up through modern cities. You are the size of their thumb.

### What the reference fights do

| Fight | How it looks | How it works | What it teaches us |
|---|---|---|---|
| [Engels, Nier: Automata](https://lparchive.org/NieR-Automata/Update%2005/) | A living oil rig with building-sized saws for arms | You meet one saw arm first. Later you learn that it was only an arm. Slams leave a gap between the arms. | Show a limb first, then show the body. **Avoid:** its arms leave quickly, so openings feel short. |
| [Midir, Dark Souls 3](https://darksouls3.wiki.fextralife.com/page/revision/Darkeater+Midir) | A huge dragon with a long neck and tail | The head is the target, and each combo ends with the head in reach. Under half health, a new phase starts. | Reward the brave position in front of the face. **Avoid:** [camera problems and chasing](https://steamcommunity.com/app/374320/discussions/0/1741101364280239386/) that players report. |
| [Kang-Jin Loong, Black Myth: Wukong](https://www.neoseeker.com/black-myth-wukong/walkthrough/Boss_-_Kang-Jin_Loong) | A lightning dragon above a frozen lake | It attacks from the air, then lands. Enough head damage knocks it down. | Make the whole arena part of the attack. **Avoid:** long periods when you cannot hit it. |
| [High Dragun, Enter the Gungeon](https://enterthegungeon.wiki.gg/wiki/High_Dragun) | A giant dragon that faces you across the room | Its thrown knives become turrets that you must destroy. At low health, only its heart takes damage. | Give the player a second target under pressure. End on one exposed heart. |
| [Bone Hydra, Hades](https://goombastomp.com/celebrating-the-boss-battles-of-hades/) | A skeletal hydra that rises from lava | It stays in one place, and extra heads appear at set health levels. | A fixed body keeps attacks readable. **Avoid:** a critic found it repetitive, so each phase needs new decisions. |
| [Shadow of the Colossus](https://mrpuddins.wixsite.com/koboldstew/post/inspirations-iii-shadow-of-the-colossus-designing-truly-epic-monster-confrontations) | Moving buildings of stone and fur | You climb the body to reach the weak point. The ground shakes with each step. | The boss is also the level |

### How to make a boss feel like Goliath

1. **Use the size of the screen.** The hero is about 8% of the screen height. The boss fills the width, and Typhon does not fit at all.
2. **Lower the camera for boss fights.** Waves use a steep view. Bosses use a lower view, so that they rise above you. The game moves the camera, and the player never does.
3. **Show scale with known objects.** Cars, windows and street lamps tell the eye how large a fist is.
4. **Move slowly, hit quickly.** Large limbs rise slowly and fall fast. The shadow arrives before the fist.
5. **Make the world react.** Windows break, cars jump, and dust falls on each step.
6. **Never make the player feel weak.** Each hit must break armor, open a crack or move a limb.

### The shape of a fight (about 3 minutes)

| Act | Time | What happens |
|---|---|---|
| **1. The limbs** | 70 s | Hands, feet and heads attack your street. Break parts to bring the titan down. |
| **2. The climb** | 20 s, one or two times | The titan falls. Run up its arm and dodge shots on the way. Hit the exposed weak point. |
| **3. The face** | 60 s | The titan is angry, close and damaged. The inherited attack and the link arrive here. One large finisher ends it. |

### Talos: how the myth became rules

In [Apollonius](https://www.theoi.com/Gigante/GiganteTalos.html), Talos throws boulders at the Argo. Medea calls the Keres, and he cuts his ankle on a rock. His ichor runs out like molten lead. Another version says that Poeas shot him in the ankle.

| Myth | Rule in the game |
|---|---|
| He throws boulders | He tears one out of the ground, or he picks up a car. A boulder stays on the road with a cyan edge. |
| A rock cuts his ankle | Strike the boulder back, or bait a step or a stomp onto it |
| The Keres | They come for each ankle wound. He drops and holds the wound, then he limps. All his attacks are one third slower for 5.5 seconds. |
| Ichor is his life | At half health it glows in his veins. A wound dims the glow and takes his fury away. |
| The arrow of Poeas | At zero health the hero raises the pistol. One press fires the arrow, and the light runs out of his body through the ankle. |

**Second phase:** each wind-up is shorter. A slam makes a shock ring, the fist sticks in the road, and the pull makes a second ring. A sweep comes back, and he throws two boulders.

**The square and the street.** The arena is a narrow street that opens into a wide square.

| Object | Helps you | Hurts you |
|---|---|---|
| Car, tanker | Strike it, and it slides to his foot and explodes. He reels. A fist that hits a car is dead for 8 seconds. | He throws cars. A blast from a shot hurts you too. |
| Column | An attack that hits it stops, and he reels with an open ankle. A heavy strike or a full sword combo drops it on him. It blocks the furnace beam. | It breaks, so each one helps once |
| Water tower | One shot drops it on him. He falls for 2.8 seconds, loses his fury and is slow for 7 seconds. | There are only four |
| Tall building | He climbs it. Three shots at the glowing grip pull him down. | He jumps from it with a large slam |

**No text explains these rules.** Cyan marks each thing that reacts. The player finds the rest.

### How to keep the action constant

- **The titan causes every threat.** An earlier version dropped random rubble between attacks, and it felt random. Faster attacks now keep the pressure.
- **One decision every 2 seconds (test).** Leave, roll through, break the part, or use the environment.
- **Something is always in reach.** No titan stays out of range for more than 4 seconds. The pistol can always reach a part.
- **No waiting between combos.** The end of each large attack leaves a limb on the ground. That limb is the opening.
- **Rest comes only from success.** The climb and the stagger are the only pauses.
- **Limit the load.** Never show more than one large attack and two small threats at the same time.

### The roster

Each titan has one arena rule and one special counter. The counter often comes from its myth.

| Titan | Place | Arena rule | Special counter |
|---|---|---|---|
| **Talos**, bronze giant | City street | You fight around his feet while his fists fall | Myth: his ichor runs through one ankle. Strike his own boulder back into it. The Keres then drain him. The pistol ends the fight, as the arrow of Poeas did. |
| **Hydra** | Flooded jungle suburb | Heads that you cut grow back as two | Burn the stump within 4 seconds. Bait its own fire onto it, or use a fuel tank. |
| **Medusa** | Glass towers | Her gaze turns the hero to stone and grows statues | Stand behind glass. The reflection turns her own snakes to stone. |
| **Minotaur** | Museum, interior | Its charges break the walls and change the maze | Stand in front of a pillar. The horns stick, and you can reach the nose ring. |
| **Scylla and Charybdis** | Broken bridge | Heads bite from one side, a whirlpool pulls from the other | Bait a head into a fuel truck. It bites the truck, and the truck explodes. |
| **Typhon**, father of monsters | Rooftop in a storm | He is larger than the screen, and his storm covers the roof | Lead his lightning to a rod. The rod sends it back to his chest. |

**Typhon is always the fifth boss.** The other five shuffle, and four of them appear in each run. You see him behind the skyline during earlier fights, and he is closer each time.

The Hydra has a useful trap: greedy cutting makes the fight harder. No other titan punishes damage.

### Two layers

"Every boss is unique" and "bosses combine" pull in opposite directions. Two layers solve this:

| Layer | Shared? | Content |
|---|---|---|
| **Identity** | Never | Body, arena rule, special counter, movement, intro and music |
| **Grammar** | Always | Attacks that leave things behind, and attacks that use those things |

[Ferra](https://toffee.itch.io/ferra) shows the value of a strong identity. It has only 3 bosses, and it placed [second for boss design](https://itch.io/jam/boss-rush-jam-2023/rate/1930124) in its jam. Every attack comes from one object.

### The grammar

**Boss attack = shape + motion + what it leaves + what it uses**

- A **setup** attack leaves something in the arena.
- A **payoff** attack uses something in the arena.
- A **link** forms when a payoff uses what a setup left.

Six tags connect everything. Bosses, player powers and the environment all share them.

| Tag | Left by | Used by |
|---|---|---|
| Water | Rivers, floods, waves | Charge electrifies it. Freeze turns it into ground. |
| Plant | Grass, vines, trees | Fire spreads through it |
| Fire | Breath, burn powers, fuel | Wind moves it as a wall |
| Charge | Lightning, power lines, shock powers | Jumps along metal and water |
| Metal | Cars, armor plates | A pull drags it. Charge jumps between pieces. Heat makes it burn. |
| Rubble | Statues, pillars, broken walls | Wind, sweeps and charges throw it |

**The player can steal a link.** If a titan floods the floor, your shock power works on that water too. The titan's setup is also your setup.

### Breakable parts

| Titan | Setup part | Payoff part | Third part |
|---|---|---|---|
| Talos | Fists: drop armor plates, leave metal | Furnace: a beam that heats all metal | Heel: a shock ring |
| Hydra | Lightning head: charges water | Acid head: pools that fire can light | Fire head: a lane of fire |
| Medusa | Gaze: makes statues, leaves rubble | Tail: sweeps all rubble at you | Hair: venom shots that follow you |
| Minotaur | Axe: splits the floor, leaves rubble | Horns: a charge that pushes all rubble ahead | Hooves: shake the pillars down |
| Scylla and Charybdis | Jaws: drop cars, leave metal | Whirlpool: pulls all metal and rubble through you | Fins: waves, leave water |
| Typhon | Storm: lightning, leaves charge | Snake fingers: strike along water and metal | Wings: wind that moves fire and rubble |

### Example links between bosses

| You left this part | Next boss | Result |
|---|---|---|
| Medusa's gaze | Scylla and Charybdis | The whirlpool drags stone statues through you |
| Minotaur's horns | Medusa | A charge throws her own statues at you |
| Hydra's lightning head | Typhon | His fingers strike along the flooded roof |
| Talos's furnace | Hydra | The beam burns the jungle, but it also burns the stumps **for you** |

The last example is the goal. A part that you leave can hurt you or help you, and a skilled player plans for it.

Break the setup or break the payoff, and the link ends.

### Fairness rules

- Show each attack alone before you show a link that contains it.
- Allow one active link at a time. Endless mode allows two.
- Every link has a counter: break a part, use the roll, or use the environment.
- Never let two unavoidable attacks overlap. A script checks every pair of boss and inherited attack.
- Each door shows the link before the player chooses it.
- Climbs never cause a fall to death. A missed step returns you to the ground.

### Build rules

- Give each titan 6 to 8 attacks. Show the acts as marks on the health bar.
- Give each attack a unique pose, sound and ground shape.
- Make each attack a data file: tell, shape, motion, timing, leaves, uses.
- Show an inherited attack as a ghostly projection. This avoids new animations for every pair.
- Keep the titan in front of the player, but let it walk, lunge and leap. The first prototype kept Talos in one place, and he felt lifeless.
- Show every edge of the arena with a real object, such as a wall or a barrier. Never use an invisible wall.
- Build arena rules and climbs by hand. Do not try to generate them.

Titans cost more than small bosses. Build Talos completely before you start the second one.

## 7. Waves and the director

Valve's Left 4 Dead director changes [how often threats arrive, not how hard they hit](https://steamcdn-a.akamaihd.net/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf). It estimates player intensity and moves through four phases:

1. **Build up:** send full threats until intensity peaks.
2. **Sustain:** continue for 3 to 5 seconds.
3. **Fade:** send minimal threats until intensity drops.
4. **Relax:** hold for 30 to 45 seconds. Use 5 to 8 seconds here, because these waves are short **(test)**.

Valve does not apply the director to boss encounters. Do the same.

**Give each wave a purpose.** Wave enemies use small versions of the next titan's attacks. The wave then teaches the boss. The titan is visible in the distance during the wave.

Start with 5 enemy roles: rusher, shooter, shield, bomber and support. Reskin them by biome before you add new ones.

## 8. Environment

**Rule:** Each object helps the player, helps the enemy and has a clear tell. Cut any object that does not do all three.

| Object | Helps you | Hurts you |
|---|---|---|
| Tree | Falls on enemies, then gives short cover | Bosses knock it onto you, and it burns |
| River | Small enemies drown, water spreads shock | Carries you downstream, costs 1 health |
| Long grass | Hides you from shooters, burns enemies | Hides ambushers, and fire spreads |
| Cliff edge | Push enemies off | You can fall and lose 1 health |
| Parked car | Cover, then an explosion | Bosses throw it |
| Power line | Electrifies a puddle | Electrifies your puddle |
| Pillar | Stops a charge and stuns the boss | Falling debris reduces your space |

Titans are too large to push or drown. Water still spreads shock through them, and objects still hurt them.

Cover must be temporary. An Enter the Gungeon developer said that tables should [buy a moment, not a hiding place](https://videogamesuncovered.com/features/vgu-interviews-enter-the-gungeon/).

**Build order for places**

1. City street, for Talos. Cars, lamps and buildings show scale best.
2. Flooded jungle suburb, for the Hydra. Water, plants and fire.
3. Museum interior, for the Minotaur. Tight space, pillars, breakable walls.
4. Glass towers, for Medusa. Mirrors and statues.
5. Broken bridge over a river, for Scylla and Charybdis.
6. Stormy rooftop, for Typhon.

Mountains and plains wait until after the first release.

## 9. Procedural generation

Generate **arenas**, not a dungeon. A boss rush does not need corridors.

Dead Cells rejected full random generation because its levels [felt illogical and chaotic](https://deepnight.net/tutorial/the-level-design-of-dead-cells-a-hybrid-approach/). Its team used handmade rooms and let the generator arrange them. Use the same idea:

1. Pick a biome and one handmade arena layout.
2. Fill marked sockets with objects from the biome list.
3. Rotate or mirror the layout.
4. Check the result: all ground is reachable, the center is clear, and at least 3 objects are usable.
5. If a check fails, try the next seed.

The titan's position and the climb route stay fixed. Only the street around them changes.

Start with 3 layouts for each place. Save the seed with each run, because it makes bugs repeatable and allows a daily challenge.

## 10. Replay value

In order of value for effort:

1. **Break choices.** The same boss gives a different power and a different next fight.
2. **Weapon pairs.** Four melee and four ranged weapons give 16 pairs.
3. **Shuffled order and inheritance.** The player cannot memorize a run.
4. **Player-set difficulty.** After a win, add modifiers for higher rewards. Example: "Bosses inherit two attacks."
5. **Daily seed.** Everyone gets the same run once per day.
6. **Visible timer.** Ferra shows a developer time, and players said that it made them repeat runs. Show your best time for each boss.

**Difficulty across stages**

- The user found Talos a little easy. This is correct for the first stage.
- Each later stage must be harder than the stage before it.
- Make a boss harder with shorter wind-ups, more attacks with a second part, smaller safe gaps and more attacks at the same time. Do not only add health, because more health only makes a fight longer.
- Measure each boss with `tests/balance.gd`. The bot cannot die, so compare the hits that it takes in each minute. Talos baseline on 23 December 2026: 2.6 hits a minute and 61 to 104 seconds. Hydra, second version: 11 hits a minute and 111 to 173 seconds (first version: 7.6 hits). After the gameplay pass: Talos 2.5 hits and 78 to 116 seconds, Hydra 11 hits and 87 to 143 seconds. The user called this difficulty good. On 24 December: Hydra 13.0 hits, Minotaur 11.8, Medusa 11.7.

**Endless mode**

- It opens after the fifth boss.
- Each lap adds one inherited attack, up to 3.
- Health and damage stop growing after lap 2, because larger numbers only make fights longer.
- The score rewards parts broken and hits avoided, not only survival.

**Avoid:** permanent stat upgrades, daily login rewards and a large pool of weak items.

## 11. Art direction

| Option | Strengths | Costs | Verdict |
|---|---|---|---|
| **Low-poly 3D, flat colors** | Free rotation, real tree physics, shared animations, easy recolor | Needs good lighting to avoid a generic look | **Choose this** |
| 3D rendered as pixel art | Distinct look from the same models | Small details shimmer. The best Godot kit I found needs a desktop-only renderer. | Try later as a filter |
| Hand-drawn pixel art | Strong identity | Every weapon, direction and animation needs new frames | Too slow for this design |
| Painted 2D | Beautiful | Highest skill and time cost | Avoid |

Dead Cells supports this choice. Its team [animated 3D models and converted them to pixel sprites](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-), because one artist could not redraw every change.

You can start with free models. [KayKit](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) and Quaternius offer characters, nature and city packs. Most use the CC0 license, but check each pack before release.

**Look:** chunky shapes with procedural texture in shaders, such as bricks, asphalt and hammered bronze. A low sun behind the titan sends shafts of light between the towers. The world is pale and quiet. The titan and the hero are the only painted figures.

**Concept art:** The folder [concept-art](concept-art) shows this direction: [Talos](concept-art/01-talos.png), [the climb](concept-art/02-climb.png), [Hydra](concept-art/03-hydra.png), [Medusa](concept-art/04-medusa.png), [Minotaur](concept-art/05-minotaur.png), [Scylla](concept-art/06-scylla.png), [Typhon](concept-art/07-typhon.png) and [the hero](concept-art/08-hero.png). These are real 3D models, posed by hand. They are not screenshots of a game. The first set is in [v1](concept-art/v1).

### The hero

**Inspiration:** Ruby Rose from RWBY. The parts that suit this game are the archetype, not the exact design.

| Keep the idea | Make it your own |
|---|---|
| Small, fast figure with a bright hooded cloak | New name, face, hair and outfit |
| Oversized weapon that folds between blade and gun | New weapon shape with your own parts |
| A trail of red fragments on each dash | Embers or autumn leaves, not rose petals |
| Gun recoil as movement | Your own numbers and combos |

Do not use the name, the rose emblem or the exact costume in a public release. RWBY belongs to another company.

**Story seed:** In Greek myth, Zeus struck Typhon with [an adamantine sickle](https://www.perseus.tufts.edu/hopper/text?doc=Apollod.+1.6.3). Every weapon in this game contains a piece of that blade. This is why they can cut a titan. The scythe is the piece closest to its first form.

**Why the design suits a top-down camera:** The cloak is one large color shape that you can follow. A long weapon shows the aim direction. The cloak also hides simple leg animation.

**Visibility rule:** One Ferra player wrote that the character was [easy to lose in dense moments](https://itch.io/jam/boss-rush-jam-2023/rate/1930124). Add a white outline to the hero, and fade the dash trail within 0.3 seconds.

### Color rules for a readable fight

**The boss and the hero own the color. The world does not.** [Cuphead](https://medium.com/super-jump/creating-clarity-in-cuphead-b938eabb89f3) reserves strong contrast and motion for things the player can interact with.

| Layer | Color rule |
|---|---|
| Enemy attacks and fire | Bright yellow-orange with a white core. Anything this color hurts. |
| Player and player attacks | Crimson with a white outline. No enemy uses crimson. |
| Usable objects | Thin cyan edge that gets brighter when you are near |
| Weak points | Bright cyan glow. Cyan always means "act here". |
| Titans and enemies | One strong color each, darker than the world, with a dark outline. Never crimson. Bronze details are allowed. |
| World | Pale, almost grey, with a slight tint for each place. No outline. Distant buildings fade into haze. Haze never covers the titan. |

**Measured contrast**

I measured the average color saturation of each layer in the concept art. The scale is 0 (grey) to 1 (pure color).

| Scene | World | Boss | Difference |
|---|---|---|---|
| First version, jungle | 0.47 | 0.52 | 0.05 |
| First version, city | 0.29 | 0.54 | 0.25 |
| New, Talos | 0.15 | 0.84 | 0.69 |
| New, Hydra | 0.17 | 0.71 | 0.54 |
| New, Minotaur (lowest) | 0.15 | 0.47 | 0.32 |

**Limit for the game:** the world stays below 0.25, and the boss is at least 0.3 higher.

**Checks for every arena**

- Convert a screenshot to greyscale. You must still find the player, each enemy and each attack.
- Give each attack a unique shape, because color alone fails color-blind players.
- Test the crimson hero against green titans with a red-green color-blind filter.
- Draw enemy attacks above all other effects.
- Reduce your own effects before you reduce enemy tells.
- Include settings for screen shake and flashes.

## 12. Engine

| Engine | For | Against | Verdict |
|---|---|---|---|
| **Godot 4.8** | Free, small, text-based scenes, desktop and browser builds | Browser build has limits, new language for you | **Choose this** |
| Three.js + TypeScript | You know the language. Players start from a link. | You build the editor, effects, audio and animation tools yourself | Second choice |
| Unity 6 | Mature, large asset store | Heavier browser builds, license terms above $200K revenue | Good, not needed |
| Unreal 5 | Best high-end visuals | Heavy for this style. Browser support is reported as new and experimental. | Avoid |
| Phaser | Small, fast 2D browser games | No 3D | Only for 2D |

**Installation**

You need Godot on your machine to build the game. Players do not need it.

1. Run `winget install GodotEngine.GodotEngine`. It is free and needs no account.
2. Use the standard version, not the one named Mono. Mono is the C# version.
3. Install the export templates from inside Godot later, when you first make a build to share.

**Settings to fix on day one**

- Use **GDScript**, not C#. Godot 4 [cannot export C# projects to the web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).
- Use the **Forward+** renderer on desktop. It gives soft shadows in corners and glow. The browser build uses Compatibility automatically, so it looks simpler.
- Treat desktop as the real product and the browser as the demo.

**Choose Three.js instead if** "plays from a link in 3 seconds" matters more to you than a Steam release.

## 13. Roadmap

Each stage has a gate. Do not start the next stage until the gate passes.

| Stage | Build | Gate |
|---|---|---|
| **0. Feel** | Grey boxes. One street, Talos with two fists, one foot and the ankle plug. Sword, pistol, roll, one car that explodes. | You retry 5 times with no upgrades because you want to. You can name what killed you each time. He feels huge. |
| **1. Hook** | The Hydra, part powers, inheritance, the furnace link, 6 powers, scythe and rifle | Two runs lead you to break different parts for a reason. You use a boss's own link against it once. |
| **2. Slice** | Final art for the city, sound, waves, director, 3 titans, 4 weapons | A stranger plays for 20 minutes without your help |
| **3. Full run** | 5 cycles, 6 places, 6 titans, 8 weapons, 36 powers, unlocks | Players start a second run without a prompt |
| **4. Endless** | Endless laps, daily seed, modifiers, more places | Release |

**Not in the plan:** multiplayer, story, crafting, a second character, an open world and mobile.

## 14. Main risks

| Risk | Early sign | Response |
|---|---|---|
| The hook is annoying, not interesting | Players break the same part every time | Change part powers per run, or drop inheritance |
| Inherited attacks create unfair fights | Deaths with no possible dodge | Limit inheritance to a tested list of pairs |
| Links make bosses feel the same | Testers describe bosses by tags, not by name | Reduce links, strengthen the arena rules |
| Bosses take too long to make | Boss 2 takes as long as boss 1 | Share attack data, cut to 4 bosses |
| Titans feel slow or static | Testers wait for an opening | Add small threats, shorten the pause between large attacks |
| The low camera hides the ground | Testers misjudge distance | Raise the camera in steps of 5 degrees |
| Chaos hides threats | Testers ask "What hit me?" | Remove effects, then enemies |
| Waves feel like filler | Testers rush them | Cut waves to 45 seconds or remove them |

## 15. Decisions for you

1. **Starting weapon (decided on 26 December 2026):** Sword and pistol first. The scythe and rifle is the first unlock.
2. **Platform:** Steam first, or browser first? The plan assumes Steam first with Godot.
3. **Tone of the titans:** Mythical creatures, as in the concept art, or half machine like Nier: Automata?

## Source notes

- I read the Valve slides, the Furi and GOG interviews, the Dead Cells level article and the Godot export page.
- I saw only search excerpts of the Dead Cells art, Cuphead and Celeste articles and the Dark Souls II wiki.
- I also saw only excerpts of the Enter the Gungeon interviews and the review pages.
- I read the Ferra page and part of its jam comments, and I viewed four screenshots. I did not play it.
- RWBY details come from fan wikis.
- I read pages about Engels, High Dragun, Shadow of the Colossus and the Hades bosses. I saw only search excerpts for Midir and Kang-Jin Loong.
- Details of the Greek myths come from [Greek Mythology Guide](https://greekmythologyguide.com/myths/greek-monsters-list), Apollodorus and general knowledge.
- Notes in section 2 without a link come from general knowledge of the games.
- Unity and Unreal terms come from third-party articles. Check the official pages before you depend on them.

More sources: [Furi interview on GOG](https://www.gog.com/news/gog_interview_the_game_bakers_and_furis_success), [Godot 3D pixel shader](https://fcidade.itch.io/pixel-3d-godot-shader), [hit freeze values](https://sharik.fr/game-feel/blog/en/hit-stop-game-feel/), [Unity runtime fee](https://unity.com/blog/unity-is-canceling-the-runtime-fee), [Unreal 5.9 browser report](https://shiftdelete.net/en/unreal-engine-5-9-browser-builds-ai-tools).
