# How to play

The game opens on a **setup screen**. Choose a points battle on a random map, or
**Play Tofrek, 1885** for the first scenario (described further down).

## Difficulty

There is one difficulty for the whole game: Easy, Normal, Hard or Brutal. Press the **Difficulty** button on
the first screen, in camp, on the campaign map or before the old mine. The same menu has the sound and the
battle camera. It counts for points battles, missions, Tofrek, every campaign, auto battle, the night raid
and the old mine. You can change it at any time, and it holds from the next battle on.

| | Enemies | Their health | Their aim | Your men who go down in battle | Night raid guards see |
|---|---|---|---|---|---|
| Easy | 75% | 80% | worse | never die | 85% as far |
| Normal | 100% | 100% | usual | may die if nobody reaches them | as far as usual |
| Hard | 120% | 120% | better | die more often, and a third of the rest keep an injury for good | 110% as far |
| Brutal | 125% | as real men | better | depends on where they were hit | 110% as far |

Pay and prices are the same at every difficulty, and the Officer never dies.

**Brutal has real bullets and real wounds**, for you and for them:

- One rifle bullet in the body usually puts a man down, and a head hit kills. No enemy has extra health,
  the boss included.
- A round that meets rock or iron at a shallow angle skips off it and flies on. One that goes through a wall
  is turned aside, and every round loses force with distance.
- Your men in the line of fire are not spared by luck.
- An arm or leg wound bleeds every turn until the man ends a turn with 2 AP left and no enemy in sight, or
  is patched up.
- How long you have to reach a fallen man, whether he lives and what stays with him depend on where he was
  hit. A body wound is the worst one to have if he is not killed at once. A man who walks home with a wound needs to heal
  too, and may keep it for good.

The numbers are in `data/realism.json`. The levels are in `data/difficulty.json`. Every number is a first guess.

## Points battles on random maps

Both sides are bought from points lists, and the map is new every time.

- **Points for each side**: 120, 180 or 240. This is what you may spend on your units:
  about 9, 15 or 20 men.
- **Difficulty** opens the settings. The enemy gets the same points as you on Normal (see *Difficulty*).
- **Map number**: the same number and choices always give the same battle, so you can
  replay one or pass it on. **New map** (or **R**) rolls another.
- The picture shows the map from above. The blue square is your camp, where all your
  units deploy. Each arrow is an enemy band, in the colour of the dots over its men.
- The list on the right is the enemy's whole force, with the side each band comes from,
  the enemy turn it steps out on, and its points.
- **To battle** (**Enter**), then choose your squads (see *Squads and NCOs*). *Other battle* on the
  deployment bar, or *Set up another battle* at the end, comes back here.

Your camp can be a thorn enclosure, a farmstead, wells, a stony rise or a halted
convoy. The enemy attacks from two or three sides, always out of scrub, over ground
that may have a dry stream bed, rises, thickets, boulders, old walls and houses. Broken
bands run back the way they came, and most come back once (see *How bands lose heart*). You
win when every band is broken at the same time.

| Enemy | Resolve | Smallest band | Each 2 more men | Largest band |
|---|---|---|---|---|
| Rifles | Shaky | 6 men, 6 points | 2 | 10 men, 10 points |
| Old guns | Shaky | 8 men, 12 points | 3 | 12 men, 18 points |
| Marksmen | Steady | 2 men, 4 points | 4 | 4 men, 8 points |
| Spears | Steady | 8 men, 20 points | 5 | 12 men, 30 points |
| Veteran spears | Resolute | 8 men, 28 points | 7 | 12 men, 42 points |
| Horsemen | Resolute | 4 men, 12 points | 6 | 8 men, 24 points |
| A leader in a band | | 3 points | | |

Cheap bands break easily and resolute ones cost more. See *How bands lose heart*.

The prices come from test battles: what each kind costs the House in men.
Rifles are cheap because they rarely hit men in cover. Old guns fire one volley and then
charge with spears. By this list Tofrek's enemy is worth 178 points against your 160, but
it is still a gentle battle. A force never has more than 168 men.

## Who you are fighting

The campaign is set round Suakin on the Red Sea in 1885. The men facing you follow Osman Digna, who
governed the east for the Mahdi, the leader of a religious uprising that threw out Sudan's Egyptian rulers. They
called themselves the **Ansar**, the helpers. They wanted independence: Sudan ruled by its own people,
under a strict religious state. Heavy taxes, rule from Egypt and ten hard years drove many
to join; so did anger at the ending of the slave trade, for some. In this region most were **Beja**,
herding and caravan people fighting in their own country. They were organised in bands with leaders and
banners. In 1884 they beat an Egyptian army at El Teb and broke into a British square at Tamai.

Not everyone took their side. The Beja were divided, and others fought for the government or tried to
stay out of it. Sources: `docs/reference/research_notes/eastern_sudan_communities.md`.

## Missions

**Mission** at the top left of the setup screen picks what kind of fight it is. *Hold the camp* is the
one described above. The others are taken from the kinds of action really fought in the Sudan between
1883 and 1899; the places are invented. The line under the battle's name says what you must do and how
it stands.

| Mission | You win by |
|---|---|
| The walled fort | Holding a small fort with a ditch and a machine gun on every corner, until every band is broken |
| The stronghold | Taking the redoubt inside their fort, and holding it for a turn |
| The hill | Taking the top. Straight up is open; a dry gully leads round behind |
| The village | Clearing every house |
| Surprise at dawn | Taking the leader's square before the camp has woken up |
| Raiders in the camp | Keeping two of four stacks of stores until dawn. You only see raiders close by or in firelight |
| The survey party | Bringing at least three of five unarmed people back to your edge |
| The relief | Getting a unit into a besieged farm while its garrison, which you command, still fights |
| Eyes on the camp | Getting within sight of three things, then bringing somebody back |
| The depot raid | Burning three of four stores and bringing three of five captives out |
| The hunt | Killing the leader before he reaches the far side of the map |

- **Holding**, **Asleep** and the like over a band say what it is waiting for. Men in trenches hold their
  fire until you are close, and don't come out unless you give them reason to.
- **Set fire** (**H**, 2 AP) burns the enemy's stores beside the unit. Dynamite thrown at them does it too.
- **Captives** can't move until one of your fighters stands next to them. Then they do as you tell them.
- **Machine guns and field guns** belong to whoever stands at them. Put a unit on the gun's square and it
  has the gun in hand; walk away and the gun stays, with the rounds that are left. The enemy's field guns
  fire shells that knock holes in walls. Dynamite wrecks a gun.
- **Cut the thorn** (**T**, 3 AP) hacks a gap in a hedge beside the unit. Anyone can; an engineer does it for 1 AP.

### Bonus objectives

A win is enough, but there is more to earn. What you can still get is shown at the top of the screen, and
what you got on the result screen.

- **Speed**, in three stages: Gold, Silver and Bronze, each worth less than the one before. The turns depend
  on the mission. There is none where the enemy sets the pace, as in the walled fort.
- **No losses**: not one of your fighters went down. Wounds that leave a man on his feet don't count, and
  neither do the people you came to fetch. This one is there in every battle.

| Mission | Gold by turn | Silver | Bronze |
|---|---|---|---|
| The stronghold | 12 | 15 | 18 |
| The hill | 7 | 9 | 12 |
| The village | 12 | 15 | 19 |
| Surprise at dawn | 5 | 6 | 8 |
| The survey party | 4 | 5 | 7 |
| The relief | 3 | 4 | 6 |
| Eyes on the camp | 5 | 6 | 8 |
| The depot raid | 11 | 14 | 17 |
| The hunt | 3 | 4 | 6 |

### The engineer

The **Engineer** (30 points) needs no NCO and carries **6 sticks of dynamite** and **3 grenades**. Click
the ability, then the ground. Everything he throws hurts **your own men too**, and you are told who is in reach.

| | Cost | Range | Hurts within | |
|---|---|---|---|---|
| Dynamite | 2 AP, 1 stick | 14 m | 2.5 m | Clears thorn, does not bring down a wall |
| Three-stick bundle | 3 AP, 3 sticks | 9 m | 4.5 m | Brings down a mud wall, or scatters a band |
| Grenade | 1 AP | 16 m | 2 m | Good for a room or a trench |
| Fire in the Hole (heroic) | Momentum | 14 m | 5 m | The biggest bundle he can lift. Uses up no sticks |

All of this is in `data/missions.json`, `data/abilities.json` and `data/units/`. The numbers are assumed.

## Squads and NCOs

Each squad is built round a named NCO. On **Who comes with you?** bring an NCO, then add
up to **3 teams** under him with the **+** buttons. A team can't come without an NCO; the
Officer commands everyone and is optional. **-** and **+** change how many men a team has,
**x** takes it out. Your choice is remembered for each battle size, and **Choose squads**
on the deployment bar reopens the screen.

**Armour** changes what a man or team is seen in: coat, light, medium or heavy. Press it to go to
the next. It is looks only for now, and the game remembers it.

| NCO | Points | Carries | His own kind of team | His abilities |
|---|---|---|---|---|
| Sgt Bell | 20 | Express Mk1 | Rifle teams shoot a fifth tighter | Hold the Line, Point Blank |
| CSM Hesketh | 30 | Express Mk1 | LMG teams shoot tighter and reload for 1 AP less | Hold the Line, Ammunition Up |
| Sgt Pike | 30 | Spats-25A | Spats teams reload for 1 AP less and take a third less harm hand to hand | Stopping Blast, Point Blank |
| Sgt Lavalley | 20 | DSL-CX crossbow | Scouts shoot tighter and get 1 AP of free movement a turn | Slip Away, On Me, Throw axe, Shield |

- Teams move and act on their own. Within **12 m** of its own NCO, any team is harder to
  suppress or pin (half as much again) and regains 1 Nerve a turn. Teams of his own kind
  also get the bonus in the table.
- Select an NCO or one of his teams to see his 12 m circle on the ground. A team in reach
  says "with Bell" under its name, and the unit's card spells out the bonus.
- When an NCO goes down, each of his teams loses 3 Nerve and the bonuses.
- After the battle you see how each NCO came out. One who went down is usually **wounded**,
  but may be **dead**: about 1 in 7 after a win, 1 in 3 after a defeat. In a single
  battle this changes nothing: everyone is back for the next one. In the campaign it counts.

### The Ottawa Scouts

The scout pairs and Sgt Moses Lavalley, who leads them, wear an orange maple leaf on both sleeves.
They fight by surprise, and do badly when they stand and trade blows with a band.

- **Ambush.** If no enemy within **30 m** has a clear view of them when your turn begins (15 m if they
  kneel or lie down), they are marked **unseen**. Their next attack flies two fifths tighter, and if it
  hits, the band mates within 4 m of that man are shaken, which usually stops them charging. It works on overwatch too.
- **Strike and withdraw.** After their first attack each turn they get 1 AP of free movement.
- **Hand axe.** Click an enemy beside them to strike for 1 AP. **Throw axe** costs 1 AP and reaches 10 m,
  without a sound. Each man has one, and gets it back only after the battle. They cut a gap in thorn for
  1 AP, where others need 3.
- **Leather shield.** 1 AP takes it on the arm or slings it again. From the front it turns many blows, and
  stops crossbow bolts and spent pellets, but not rifle bullets. With it up there is no crossbow, rifle or
  overwatch, only the axe, and the sergeant's pistol.

## The campaign: four linked battles

**Campaign: four linked battles** on the setup screen opens your camp. You fight **The halted
convoy**, then **Tofrek**, then **The wells**, a walled fort with a machine gun on every corner, and last you
storm **The stronghold**. The company is the same throughout: four NCOs, the Officer, a medic, an
engineer, 14 men and 2 scouts. If the engineer dies you can hire another for £45.

- **Wounded** men, NCOs and the Officer miss the next battle and then return. **Dead** men and
  NCOs are gone for good. The Officer is only ever wounded.
- About 3 in 10 ordinary men who go down die after a win, 5 in 10 after a defeat (for NCOs see
  above). A **field surgeon** halves that for one battle.
- You can only field men who are fit. The squad screen shows how many are still in camp.
- **XP**: everyone who comes through a battle earns 10 XP, and a good night raid earns more.
  Every 10 XP the men of a team have on average gives it +1 Nerve, up to +5.
- NCOs and teams also **spend** XP in camp, see *Training* below.
- Before the last battle you can go on **the night raid**, see below.
- Each battle pays, more for a win than for a defeat, and wages come out of it. Spend the
  rest in camp on new men, scouts, a surgeon, or **extra stores** (10 more points to field
  in the next battle, up to three times), or on better guns: see *Weapon upgrades* below.
- A lost battle doesn't end the campaign: you go on with what is left. It ends after the fourth
  battle, or when no NCO is fit to lead.
- The campaign is saved whenever you are in camp and after every battle. If you quit during a
  battle, you start that battle again.

Every number, and what a defeat does, is in `data/campaign.json` (`on_defeat`: `carry_on`,
`end` or `again`).

### Training: stats, skills and upgrades

Everyone in the company has his own stats from 1 to 20, his own XP and his own skills. Press **Train**
under an NCO, or anyone's name, to see him. A man earns 10 XP for each battle he fights in, and the
whole company earns what the night raid brings. Spending XP does not take away the Nerve it gave.

The NCOs, the Officer, the Medic, the Engineer and Big Tam also have 20 XP to spend before their first battle.

**Rolling.** Each soldier rolls 3d6 twice for every stat and keeps the better roll, so 12 is average and
nobody starts above 18. 19 and 20 take training. The NCOs, the Officer, the first Medic and Big Tam have
fixed stats that suit them (`named_roll` in `data/growth.json` makes them roll too: leaders three times,
the Officer four).

| Stat (2 XP a point) | Each point |
|---|---|
| Ranged accuracy | Shots spread 4% less |
| Ranged defense | Bullets find 3% less of him to hit; no help against pellets or canister |
| Melee accuracy | 3% better chance to land a blow, or to strike back |
| Melee defense | Blows at him land 3% less often |
| Toughness | 4 more HP |
| Stamina | Half a metre more movement a turn |
| Grit | Half a point of Nerve, so it takes more fire to pin him |
| Stealth | Guards on the night raid must come 25 cm nearer to spot him; in battle the enemy picks others first |
| Awareness | Overwatch shots spread 4% less |
| Leadership (NCOs and Officer) | Bonuses and orders reach half a metre further |

**Close combat.** A blow between average men lands 90% of the time. When an enemy misses one of yours,
he strikes back, with his blade or his rifle butt, unless he is lying down or pinned.

**In a team** every man shoots with his own accuracy. The other stats are the team's average, and the
skills are those of its lead man, the one with the main weapon. The most experienced man of the right
specialty leads, and he is the last to fall.

**Specialties.** A man is a rifleman, machine gunner or Spats gunner; change it on his sheet at any time.
Scouts are scouts. Skills from another specialty wait until he goes back to it.

**Default training.** Men and scouts train themselves: as you march, each spends his XP on the usual path
for his specialty, and his sheet shows what he has in mind. Spend some of it yourself first, or press
**Trains himself** to make him wait for you. The NCOs, the Officer, the Medic, the Engineer and Big Tam wait for you
unless you say otherwise. Gold means someone is waiting. Big Tam can be hired in camp for £50.

**A skill costs 10 XP.** The second pair opens once one of the first is learned. In time a man can have all four.

| | First pair | Second pair |
|---|---|---|
| Sgt Bell | Steady Shot, Fire Control | Standing Watch, Drill Sergeant |
| CSM Hesketh | Cool Head, Inspiring | Rallying Voice, Drill Sergeant |
| Sgt Pike | Birdshot, Quick Hands | Pepper Balls, Hard to Kill |
| Sgt Lavalley | Light Feet, Steady Shot | Inspiring, Fire Control |
| Officer | Steady Shot, Quick Hands | Standing Watch, Cool Head |
| Medic | Light Feet, Cool Head | Rallying Voice, Hard to Kill |
| Engineer | Light Feet, Cool Head | Quick Hands, Hard to Kill |
| Big Tam | Stand Fast, Light Feet | Hard to Kill, Cool Head |
| Rifleman | Steady Shot, Quick Hands | Standing Watch, Stand Fast |
| Machine gunner | Quick Hands, Cool Head | Traverse, Braced Gun |
| Spats gunner | Birdshot, Quick Hands | Pepper Balls, Stand Fast |
| Scout | Light Feet, Steady Shot | Ghost, Cool Head |

- **Standing Watch**: each shot on overwatch uses 1 AP less, so a rifle team fires four volleys, not two.
- **Birdshot** (2 AP, up to 12 m): spreads four times as wide as canister. It wounds a whole knot of
  men where canister kills one, and it never hits your own men behind the target.
- **Pepper Balls** (2 AP, 2 Nerve, up to 15 m): almost no harm, but nobody caught in front of the gun
  charges, and for this turn every two of them count as one man lost when their band decides whether
  to run. It stops a charge for a turn; it only breaks a band that was already close to breaking.
- The camp says what each of the others does. Skills that are new abilities get keys **6** to **8** in battle.

All of it is in `data/growth.json`: dice, prices, what a point is worth, who can learn what (`trees`)
and the default training (`paths`).

### Weapon upgrades

Press **Weapon upgrades** in camp. They cost money, not XP. Each one refits every gun of its kind in the
company, for the rest of the campaign. Money spent here is money not spent on men and stores. Points
battles use the standard guns.

| Gun | Upgrade | Price | What it does |
|---|---|---|---|
| Express rifles | Mk2 Bulldog | £60 | Replaces the Mk1. Shots spread 25% less; bullets go through a little less cover |
| | Burst selector | £80 | New ability, **Burst**: once a turn, two rounds a man for the AP of one shot. Needs the Mk2 and one battle fought |
| | 30-round magazine | £40 | 31 rounds before a reload, not 12; also fits the Officer's Mk3 |
| | Recoil compensator | £35 | Later shots of a turn, and of a burst, lose a third less accuracy |
| Express LMG | Quick bolt and buffer | £60 | 20 rounds a burst, not 15 |
| | 150-round box | £35 | 150 rounds before a reload, not 100 |
| Spats-25 | Spats-25B | £80 | A shot costs 1 AP, not 2, but each one after the first spreads wider. Special shells cost what they did. Needs one battle fought |
| | Ported barrel | £30 | Halves the accuracy the 25B loses from shot to shot. Needs the 25B |
| | Longer tube | £35 | 8 shells before a reload, not 6 |
| DSL-CX crossbow | 10-bolt cassette | £20 | 10 bolts, not 6; on the raid too |
| | Larger gas bottle | £35 | 3 bolts at a time, not 2 |

Prices, effects and what needs what are in `data/upgrades.json`.

## The contracts campaign (first draft)

**Contracts campaign (first draft)** on the setup screen opens a second campaign with its own save. There is
no fixed list of battles: you choose the work. All its story text is placeholder for now.

- **Contracts.** The British, the villages and a Jeddah merchant each offer one job at a time. Each shows the
  pay, the size of the fight and who will like or dislike it. You can take fair terms, push for more money
  (20% more, but one point less favor) or ask for less to earn goodwill. You can give a signed contract back
  for 2 favor.
- **Favor** runs from -10 to +10 for the villages, the British and the Mahdists. Friends pay a little better.
  An employer at -5 or below stops offering work, and Mahdists at -6 or below send more men against you.
  Villagers killed while you are freeing them cost favor and pay.
- **Renown** grows with every win and every well. It opens bigger contracts and brings more people to hire.
- **People for hire** shows named people with their strong points, their price and their wages. Some move on
  after each battle. A doctor halves the deaths in every battle, and an armorer makes weapon upgrades a
  quarter cheaper. Local people join once the villages' favor reaches 2.
- **Sink a well**: £40, and your engineer misses the next battle. The villages gain 2 favor, and you may field
  5 more points from then on, for up to four wells.
- **Sit this one out** lets the wounded heal for half the usual wages.
- It ends when you owe more than £100, or when all your NCOs are dead. A lost battle does not end it.

To change the words, edit `data/contracts_text.json`. The numbers are in `data/contracts.json`.

## The campaign map

**Campaign map** on the main screen opens the country around Suakin in 3D, made from real
elevation data. It is a full contracts campaign with its own save: take work, march to it, fight
it, and come back to the map with what is left of the company. The Egyptians hire here too.

- **Work on offer** is listed on the right, and each job has a flag where it is, in its employer's
  color. Click one to read it and sign on one of three terms. A signed job has a gold ring.
- Every job is **open until a certain day**. Sign and arrive too late, and it costs 2 favor.
- When the company is there, press **To battle**. Afterwards you are back on the map.
- **Wages** are paid every 5 days, not after each battle. The next pay day is at the top.
- **Wounds** take 9 days to heal, or 6 with a doctor.
- **Your company** opens the training, weapons and favor pages. Hiring and buying only work in a
  town: Suakin, Sinkat, Tokar or Erkowit.
- **Caravans** go to and fro on the roads. Within 3 miles of one you can buy food for £7 a day, and
  once a trip it may know whether a doubtful well is any good.
- **Sink a well** where the water is bad or missing: £40, and your engineer stays behind for 4 days.
  The well is good from then on, and the villages gain 2 favor.
- Other armies, camps of your own and weather are not in yet. The wording is placeholder text.

Getting about:

- **Click** a place or any spot on the ground to choose where to go. The gold line is today's
  march, the pale line the days after, with a disc for each night's camp. A red disc means no
  water that night. The pale ground around the company is how far it can get today.
- **End day** (**Enter** or **Space**) marches, or rests if you have chosen nowhere to go.
- The company covers about 10 miles a day on the caravan road, less on tracks and in open
  country, much less in hills and mountains.
- It carries **water** for 4 days and **supplies** for up to 14. Wells with a blue middle fill the
  water. Nobody is sure of the yellow ones until the company has been there: they may be
  good, poor or dry, so the warnings count them as dry.
- Food is sold at **Suakin**, for £5 a day.
- Green on the map means water is near: thorn scrub and acacia follow the dry watercourses, and palms
  stand round the good wells and at Tokar.
- **Reflections** at the top right turns the mirror in the sea off, if the map runs slowly.
- Without water or food the men tire and march slower. After two days without water they start to die,
  though the last five always hold on. A day's rest with water and food helps.
- **WASD** moves the view, **Q** and **E** or a right drag turn it, the **wheel** zooms, **Home** goes
  back to where you started. **Esc** returns to the main screen. The journey is saved after every order.

Every number is a first guess, in `data/campaign_map.json`.

## The old mine: six men underground

A contract for one squad, in an old gold mine that gunrunners use. Play it from **Old mine** on the
first screen, or sign the merchant's contract on the campaign map. A sergeant, an engineer, a medic and
three others go in, each on his own. Find the strongbox, take it (**[H]**), and get everyone back to
the way in. The mine has 5 to 8 rooms and a new layout each time.

- You see only what your men have reached. A room stays black until someone looks into it.
- Go in by a door and they run for cover. Blow a way through the rock beside them with dynamite and
  they are stunned for a turn, unless an earlier blast has warned them.
- **Pit props** hold up the roof. Point at one to see what would come down, and click to shoot it out.
  Mind your own men: the roof does not care whose side you are on.
- A man who goes down bleeds. Get someone next to him and **Check on him [T]** before his turns run out.
  The medic does it for less.
- **Go home [L]** ends it once those still standing are at the way in. Without the strongbox that is a loss.

| | A man you reach in time | A man you do not reach |
|---|---|---|
| Easy | lives | lives |
| Normal | lives | dies |
| Hard | lives, sometimes with an injury for good | dies |
| Brutal | real wounds: see below | dies |

See *Difficulty* for the real wounds on Brutal. An injury for good lowers one of his stats for the rest of the campaign. The pay is the same at every
difficulty. Auto battle works here too. Every number is a first
guess, in `data/mine.json`.

## Auto battle

Don't feel like fighting a battle? In any campaign, press **Auto battle** under *To battle* (or beside
*Start battle*, once you have chosen your squads) and your men fight it without you. It takes a few
seconds, longer for the big missions.

- It is the same battle on the same map, played out by the computer under the usual rules. It counts:
  pay, wages, favor and XP as usual, and men can be wounded or killed for good, NCOs too. The Officer
  is only ever wounded.
- It usually costs more than leading them yourself. Every wound your men take is 30% worse, and there
  is no bonus for speed or for losing nobody.
- It can be lost. The walled fort and the stronghold are the riskiest to leave to them.
- The squads you last chose for that battle go; if you did not choose, the usual line-up does.
- Loading a save does not change the result: the same company in the same battle gets the same outcome.
- Points battles, practice and the night raid have no auto battle. Nothing is lost by skipping those.

To tune it: `auto_battle` in `data/campaign.json` (`wound_pct`, `bonuses`, `max_turns`).

## The night raid

A stealth mission: 3 to 5 men slip into an enemy camp at night, set a charge on the
ammunition store and get out again. It is offered in the campaign camp before **The stronghold**;
skipping it costs you nothing but the advantage. **Night raid (practice)** on the setup
screen plays one on its own, with a new camp each time.

**The main objective is no alarm.** Blowing the store leaves each of the enemy's guns only 3
rounds in the next battle. Do it without an alarm and their reserves also come 3 turns late, and everyone in the company gets 10 XP. Then there are three
bonuses, 5 XP each, which only count if there was no alarm:

- **No detections**: no guard ever spots one of your men, not even one you silence in time.
- **No bodies found**: no guard finds a body. One left in the open costs nothing unless a guard
  sees it; one hidden in scrub or in a box is never found. A guard who finds a body shouts on his next turn,
  so silence him in time and only this bonus is lost, not the main objective.
- **No combat**: no takedowns and no shots at all.

How it works:

- It is turn-based. Guards only move on their own turn, and always walk the same rounds. Point
  at a guard to see a line to where he goes next.
- **Red ground** is what the guards see now: step on it and you are spotted. On **orange
  ground** a guard notices something and comes to look. Scrub hides a man unless a guard
  walks right up to him.
- Of the squares you can move to, **green** is safe, **yellow** is not watched now but will be
  on the guards' turn, and **red** gets you noticed or spotted. The text at the pointer says which.
- A guard who spots you (**!**) shouts on his next turn. You have what is left of yours to
  silence him. One who only heard or noticed something (**?**) walks over to look.
- **Takedown** [1], next to a guard: silent and certain. The **crossbow** is quiet too, but has
  one cassette of 6 bolts. An ordinary rifle shot raises the alarm.
- Before you start, up to two men can swap the crossbow for a **silenced rifle**. It hits
  harder and can be reloaded, but it is quieter, not silent: guards within 15 m of the man who
  fires, or 8 m of where the bullet strikes, come to look, and may find the body. Point at a
  guard to see how many others would hear. A shot costs 2 AP until the alarm is up.
- **Throw a pebble** [2] to draw guards to a spot. **Pick up / put down body** [3] and carry it
  to the scrub, or to one of the five **long boxes** in the camp. A box holds one body, and
  "Empty box" shows over each that has room while a man carries one. **Set the charge** [4] beside the store.
- Men sneak 12 m a turn. **R** makes one run 20 m, and guards within 8 m hear him.
- To finish, bring everyone back to the scrub in the south. **L** calls it off from there.
- If the alarm goes up it is an ordinary fight, with every man in the camp awake. You can
  still set the charge and get out: the store pays and their guns run short, but the enemy will not be late.

All the numbers are in `data/stealth.json`; each bonus has an `on` switch.

# The first scenario: Tofrek, 1885

One fight, based on the real battle of Tofrek near Suakin (22 March 1885). The
House of Douglas (up to 160 points of units: olive-coated soldiers in slouch hats and red scarves) holds
the half-built south-west corner of a thorn-hedge camp in a clearing in the
scrub. Two of your teams start outside, cutting scrub. 63 enemies come out of
the scrub in waves: from the west on the first enemy turn, from the south on
the second, and a late band after that (spearmen and riflemen in pale robes; the
coloured dot above each head shows which band). You cannot see into the scrub. Get everyone
behind the hedge and break the bands. Background: `docs/reference/research_notes/tofrek_1885.md`.

Prototype characters (one generation pass) and bare-bones controls only. Graphics and UI come later.

## Deployment (before turn 1)

The battle opens in a **deployment phase**. The enemy is still in the scrub and
cannot act, so you can set your men up first.

- First pick **who comes with you**: your NCOs and the teams under them (see *Squads and
  NCOs*). You have **160 points**. All costs are first guesses.

| Unit | Smallest team | Each extra man | Largest team |
|---|---|---|---|
| Officer | 1 man, 30 points | 10 | 3 men, 50 points |
| NCO | 1 man, 20 or 30 points | - | 1 man |
| Medic | 1 man, 15 points | - | 1 man |
| Rifle team | 2 men, 15 points | 5 | 5 men, 30 points (the usual size) |
| Spats team | 2 men, 30 points | 10 | 3 men, 40 points |
| LMG team | 2 men, 40 points | 10 | 3 men, 50 points |
| Ottawa Scout pair | 2 men, 25 points | - | 2 men |
| Big Tam (points battles) | 1 man, 30 points | - | 1 man |

  Every man adds 100 HP. Riflemen fire **volleys**: 2 AP, one round from each
  man still standing, and a man whose target falls picks the next one. Riflemen
  with an officer, Spats gun or LMG add one round each to the team's first shot of
  the turn. Bigger teams are a little easier to hit, and men drop out as the
  team loses HP.
- Click a soldier, then click a **blue** cell to put him there. Bright blue is
  where the selected soldier may go; faint blue is the rest of the zone.
- Units that start inside the redoubt (both reserve teams too) may go anywhere inside its hedge.
- The two working parties outside (LMG team, Ottawa Scouts) may be placed within
  **6 m** of where they were caught, outside the hedge. They still have to run
  in once the battle starts.
- **Shift-click** a comrade to swap places (only if both stay in their areas).
  No two units can share a cell; hedges, walls, wagons and horses block cells.
- **R** turns the selected soldier 45 degrees (looks only; facing has no rule
  effect yet).
- **Start battle** (or **Enter**) begins turn 1 with full AP. After that the
  normal rules apply.

## Stances: standing, kneeling, prone

Any House unit can stand (**V**), kneel (**B**) or lie down (**N**), with the keys or the
buttons at the bottom left. Each change costs **1 AP** (nothing while deploying). The whole team does
it together, and keeps the stance until you change it.

| | Standing | Kneeling | Prone |
|---|---|---|---|
| To hit | 1.8 m tall | 1.3 m | 0.5 m |
| Recoil | full | 70% | 40% |
| Spread of every shot | full | 85% | 70% |
| Friends behind | he is in the way | a standing man just behind can fire over him | anyone who isn't prone too fires over him, with no risk at all |
| Firing over cover | yes | yes, over cover a metre high | no: he can't fire at what he can't see |
| Hand to hand | | the same | takes **double** damage |
| Moving | full speed | half speed | crawls at a third |

- A standing unit still ducks behind cover for free. It then counts as kneeling, but moves at
  full speed. It does the same when pinned.
- Stances and **Take Cover** don't add up for recoil: the steadier of the two counts.
- Enemies duck behind cover but don't lie down.
- To move off fast, stand up first (1 AP).

The numbers are under `stances` and `stance_ap` in `data/rules.json`.

## Where a man is hit

Every bullet, pellet and blow hits one part of a man, and the part matters. The number that rises from him
says where: *24 leg*, *82 head*. No word means the body.

| Part | Harm | And then | Protected by |
|---|---|---|---|
| Head | double | | a helmet |
| Body | normal | | a buff coat, mail, a shield |
| Arm | 60% | his shots spread 60% wider and his blows land less often | a buff coat, a shield |
| Leg | 60% | he moves at 60% of his pace | |
| Horse | 80% | the rider is slowed in the same way | |

- **Your men** show it on their card and over their heads: *arm hurt*, *2 legs hurt*. In a team it counts by share:
  one lame man in five slows the team a little, and he is the next to fall. **Patch Up** binds one man's
  wounds. They heal after the battle.
- **The enemy** limps and misses in the same way, and each man with an arm or leg wound counts as half a man
  lost when his band decides whether to run.
- **Half the spearmen carry hide shields.** A shield stops birdshot, weakens canister and crossbow bolts, and hardly
  slows a pistol or rifle bullet. It covers only his front, so shoot him from the side or behind. It also turns some blows.
- **Behind cover** mostly heads and shoulders show: fewer hits, but bad ones.
- Ask your man whether a hit would finish the enemy (**Z**). See *Asking the soldier*. You can't choose the part to
  aim at yet.

The numbers are under `body_parts` and `arm_wound_spread_pct` onward in `data/rules.json`, and in `data/armour/`.

## Comrades in the line of fire

Your men look out for each other, so a round normally passes a comrade by. Each time
a weapon fires, a comrade in the way has at most a **10%** chance of being hit, and then by one
round, never a whole burst. A man within 2 m of the shooter is never hit. If someone is in the
way, the shooter says who before you click, the text turns amber and an amber ring shows under each of them. Lying down takes a man out of it. The enemy follows the same rule.
(`friendly_fire_pct` in `data/rules.json`: 0 turns it off.)

## Pistols

The first man of these units also carries a pistol. **X** (Switch weapon) draws it.

| Pistol | Who has it | Cost | Good for |
|---|---|---|---|
| Helical-magazine pistol, 40 rounds | Medic, Bell, Pike, Lavalley, the gunner of an LMG or Spats team | 1 AP for two quick shots | Finishing a spearman up close |
| .50 pistol, 12 rounds | Officer, Hesketh | 1 AP a shot | One hit stops anyone, even a rider, up close |

- **A pistol round stops in the first man it hits.** An Express round goes on through him. So a
  pistol never endangers comrades standing behind the target, and there is no
  warning for them. One of your men between you and the target is still in the way.
- Pistols are for close work, inside about 10 m. At 15 m even the .50 misses a third of the time.
- For an LMG or Spats gunner it is a use for the last AP of a turn. It also saves you when
  the gun is empty.
- On **overwatch**, and for *Point Blank*, a man draws his pistol by himself if his gun is empty
  or a comrade behind the enemy is in its way. Then he goes back to his gun.

## The medic

The **Medic** (15 points) is picked on the squad screen, under the Officer. He needs no NCO and
carries a pistol and **4 dressings** for the battle.

- **Patch Up** (2 AP, one dressing): a unit next to him, or he himself, gets back up to 60 HP, and one
  man's arm and leg wounds are bound up. Men who are down stay down.
- **Save a Life** (2 AP, one dressing): bandages one fallen man of a unit next to him, or of
  a unit that is all down (click where it lies). He is out of the fight but **will not die**: in the
  campaign he is only wounded. Everyone within 10 m gets 2 Nerve.
- **No Man Left Behind** (heroic move): does both for everyone within 10 m and uses no dressings.

The company has one medic. He can be wounded or die like anyone else; if he is dead, camp lets
you hire another for £40. The field surgeon is separate: he halves the deaths among the men
the medic did not reach.

## Big Tam, the sword and pistol fighter

A giant with a basket-hilted broadsword in one hand and a .50 pistol in the other. He
needs no NCO, and you can bring him to any **points battle** (he is not in the campaign yet).

- **The sword** costs 1 AP a blow. It kills a spearman or a rifleman outright, wherever it lands,
  and takes two blows for a horseman. A man with a shield turns more of them. He has to be right beside the man: click an enemy in the
  next square to strike, or anyone further off to shoot.
- **He takes a lot of killing**: 260 HP, and his sword turns 40% of the harm done to him hand to
  hand. It does nothing against bullets, and at 2.05 m he is a bigger target than the others.
- **Lying down** he can only shoot: the sword can neither strike nor turn a blow.
- **The risk**: a whole band around him still brings him down in a turn or two, and spears reach
  further than his sword. Send him at stragglers and broken-up bands, not into a fresh one.

His numbers are in `data/units/house_units.json` (`swordsman`) and `data/weapons/broadsword.json`.

## Abilities and Nerve

Abilities cost AP, **Nerve**, or both, and each works once per turn (Aim as often as you like). A wound
costs 1 Nerve, a band breaking gives everyone 2 back, and a unit that ends its
turn with 2 or more AP unspent and no enemy in sight gets 1 back.

| Who | Ability | Cost | What it does |
|---|---|---|---|
| Everyone | Overwatch | all AP (2 or more) | Fires on the enemy's turn at men who come into view within 20 m. Holds fire if a comrade is in the way |
| Everyone | Aim (**G**) | 1 AP | The next shot is steadier: see *Taking aim* |
| Everyone | Take Cover | 1 AP | Next to a wall, sandbags or a wagon: see *Taking cover* |
| Officer | Fire Control | 1 AP, 3 Nerve | A unit within 10 m gets 2 extra AP |
| Officer | Rally | 1 AP, 3 Nerve | Other units within 10 m regain 4 Nerve and shake off suppression |
| Bell, Hesketh | Hold the Line | 1 AP, 3 Nerve | Units within 8 m take half damage hand to hand and can't be suppressed until your next turn |
| Bell, Pike | Point Blank | 1 Nerve | Automatic: one free shot per enemy turn at a man who comes within 3 m |
| Hesketh | Ammunition Up | 1 AP, 2 Nerve | One team of his squad within 10 m reloads for free |
| Lavalley | On Me | 1 AP, 3 Nerve | Teams of his squad within 12 m can move up to half a full move for free |
| Rifle team | Rapid Volley | 2 AP, 3 Nerve | Two volleys for the price of one |
| LMG team | Suppress | 3 AP, 2 Nerve | Sweeps a burst across a whole band. Machine gun only |
| Spats team, Pike | Stopping Blast | 2 AP, 2 Nerve | Pins everyone in front who survives, up to 15 m. Spats-25A only |
| Big Tam | Headlong | 3 Nerve | The next moves this turn, up to half a full move, are free, so he can reach a man and still swing |
| Big Tam | Point Blank | 1 Nerve | As Bell and Pike, with his pistol |
| Ottawa Scouts, Lavalley | Slip Away | 2 Nerve | The next moves this turn, up to half a full move, are free |

**Asking the soldier.** The game never shows a percentage. Select a unit, point at an enemy and press **Z**, or click
**Ask** and then the enemy, and he tells you how he feels about the shot, the blow or the quiet kill. It is free.
He also says how much of a burst should land, whether a hit would finish the man, and if aiming first would help.
His answer stays on the enemy until something changes. It is always honest:

| Circles filled | He says something like | In ten tries it works about |
|---|---|---|
| 5 | "I've got him." | 9 times or more. Even then he can miss |
| 4 | "I like my chances." | 7 or 8 |
| 3 | "I might get him, I might not." | 5 or 6 |
| 2 | "I don't much like it." | 3 or 4 |
| 1 | "I'd need some luck." | 1 or 2 |
| 0 | "Not a hope from here." | hardly ever |

The answers are in `data/speech.json`.

**Taking aim.** **Aim** (**G**, 1 AP) makes a unit's next shot, burst or volley spread 40% less.

- Ask your man about a shot (**Z**) and he says if aiming first would help. If he says nothing about aiming, it
  would not, or there is no AP for both.
- The unit keeps its aim until it fires, even into your next turn, so it is a use for a last
  spare AP. It loses it by moving, changing stance or weapon, reloading, being hit or
  being pinned. It says "aiming" under its name. The first shot on overwatch uses it too.
- You can aim again after firing, in the same turn.
- Aim and stances don't add up for spread: the steadier of the two counts. Aim does
  nothing for recoil; kneeling, lying down and Take Cover do that.
- No sure things: a rifleman under stress still pulls a shot wide now and then, so an Express
  shot stays at about 95% at best.
- It is worth most for the machine gun, for pistols beyond 10 m and for long shots standing up.
  A rifle inside 60 m hits so often already that a second shot is the better buy.

**Taking cover.** A unit next to cover crouches by itself, as before. **Take Cover** puts it
properly behind it, for 1 AP, until it moves or the cover is shot away. It works toward the
side the cover is on, and nowhere else:

- Half the shots from that side miss the unit altogether. The men can still be suppressed.
- Recoil throws their aim off only half as much when they fire that way. This matters most
  for the machine gun and for a second or third volley in a turn.
- It does nothing against shots from the flank or from behind, or hand to hand.
- Enemy riflemen would rather shoot at someone in the open.

Point at a square you can walk to: **blue bars** show the sides that have cover there. A unit
that has taken cover says "in cover" under its name.

**Suppression.** Bullets passing within 1.5 m of a man wear him down. **!** over
his head means suppressed: he has 1 AP less and will not charge. **!!** means
pinned: he loses his next turn. An enemy on foot who is pinned lies flat, so he is much harder to
hit until then, and the turn after he comes on again: fire buys you time, it does not send
him home. Your own men can be suppressed too. It fades by half each turn. The silent crossbow does not suppress.

**How bands lose heart.** These men do not run easily.

- How long a band holds depends on **who it is**. Point at a man to see how his band stands and
  when it will break. Resolute bands have a **diamond** over each man instead of a dot, and veterans
  take more fire to suppress or pin; shaky ones take less.

| Resolve | Who | Breaks once this many are down | Turns round afterwards |
|---|---|---|---|
| Shaky | Rifles, old guns | 45% | 4 in 10 |
| Steady | Spears, marksmen | 60% | 6 in 10 |
| Resolute | Horsemen | 80% | 8 in 10 |
| Resolute | Veteran spears | 85% | 9 in 10 |

- The last man of any band runs.
- A broken band runs for one enemy turn. Then it may turn round and come on again, if at
  least two men are left. *Will come back* stands over them a turn ahead, so you can shoot them down
  first. This happens once for each band; it breaks for good after losing half the men who came back.
- **Killing a leader** does not break his band. Half the time it **wavers** and stands still for a
  turn. Otherwise it fights to **avenge him** for two: it charges even when suppressed, and riflemen drop to
  the spear and sword. Pinning or pepper still stops them.
- **Some of the fallen are only wounded**, about 1 in 17. Pass within 1.5 m and he gets up and strikes once.
  He is hurt already, and can only do it once.
- When every band has come on and only a handful are left (1 man in 20), they give up.

Resolve is set for each unit in `data/units/mahdist_units.json`, the rest in `data/rules.json`.

**The enemy commander.** When the enemy has 70 men or more, counting those still to
come, one leader commands. *Commander* stands over his head. He sends his men in and stays
back. When a band breaks he comes forward to where he can see you, but no nearer than 12 m.
While he lives, broken bands come back as described above; once he is dead only half as many do. Twice in a
battle he can also bring back a band that would not turn round, or has broken a second time. The band always runs for one enemy
turn first, and it must have at least 2 men who are within 25 m of him or got away off
the map. They form up where they are, or step back on where they left, and fight on from
the next turn. You see it coming a turn ahead, as **RALLY** over him with an arrow to
the place. To stop it, kill him or pin him: he can only do it while one of your units has
him in sight, so there is always someone who can try. Runners shot down before they get
away can't come back either. A rallied band breaks for good after losing half
the men who came back. If every band is broken at the same
moment, you have won and nobody is rallied.

## What the enemy will do next

On your turn a word over each band says what it will do on the next enemy turn,
and it keeps to that plan unless you interfere.

| Marker | What happens |
|---|---|
| **CHARGE** (red arrow) | It runs at the unit the arrow points to and strikes. Pin or suppress the men, kill enough to break the band, or move that unit out of reach |
| **FIRE** (yellow arrow) | Its riflemen fire at that unit. If the unit gets out of their sight, they walk toward it instead |
| Advance | It walks closer and does not attack |
| Movement in the scrub | A band steps out here next enemy turn |
| **RALLY** (purple arrow) | The commander will bring that broken band back. See *The enemy commander* |
| Pinned / Running | It does nothing / it leaves the field |
| Will come back | A broken band that is about to turn round |
| Wavering | Its leader has just been killed: it stands still |

A man already touching one of your units strikes, whatever the marker says.
Hover an enemy to read his band's plan.

## Momentum and heroic moves

Kills fill one bar for the whole squad: 1 for a man, 2 for a leader or rider, 3
when a band breaks. At 20, any one unit can make its heroic move (**5**, or the
gold button), which empties the bar. A full bar banks no more, so spend it.

| Who | Heroic move | What it does |
|---|---|---|
| Officer | Follow Me | Everyone within 15 m, the officer too, gets 2 extra AP and shakes off suppression |
| Bell, Hesketh | Not One Step Back | Everyone within 12 m regains all Nerve, takes half damage hand to hand and can't be suppressed. The NCO gets all AP back |
| Rifle team | Mad Minute | Reloads and takes a whole new turn |
| LMG team | Wall of Fire | Two bursts across a band; every survivor in sight is pinned |
| Spats team, Pike | Grand Slam | Three blasts at different men; everyone in front who survives is pinned, up to 20 m |
| Medic | No Man Left Behind | Everyone within 10 m is patched up and every fallen man there will live |
| Big Tam | Clear a Space | Strikes everyone within his sword's reach once, for no AP. Those left standing are pinned |
| Ottawa Scouts, Lavalley | Vanish | Reloads, takes a whole new turn and moves for free |

## Controls

| Do this | How |
|---|---|
| Select a House unit | Left-click it, or **Tab** for the next unit with AP left |
| Move | Left-click the ground. The coloured squares show how far: green 1 AP, yellow 2 AP, orange 3 to 4 AP. A line shows the path |
| Shoot | Left-click an enemy. **Z** while pointing at him, or the **Ask** button, asks your man how he feels about the shot first |
| Strike with the sword (Big Tam) | Left-click an enemy in the next square, corners included. Hover him first to see what the blow will do |
| Reload | **F** or the Reload button |
| Use an ability | **1** to **4**, or its button at the bottom of the screen. Hover a button to read what it does. For abilities with a target, click the target next; **Esc** cancels |
| Heroic move | **5** or the gold button, when momentum is full |
| Take aim | **G**, or its button at the bottom of the screen (1 AP) |
| Change stance | **V** stand, **B** kneel, **N** lie down, or the buttons at the bottom left (1 AP) |
| Switch weapon | **X** (anyone with a pistol, and teams with two kinds of long gun) |
| End turn | **Space** or the End turn button. The enemy then moves and attacks |
| Camera | **WASD** pan, **Q/E** rotate, mouse wheel zoom, right-drag orbit, **Home** reset |
| Camera behaviour | **C** or the Camera button: *close-ups* (follows the action, cuts in close for big moments), *follow* (never cuts in), *manual* (never moves by itself) |
| Speed up | Hold **Shift** while men move, shoot or the enemy takes its turn |
| Sound volume | **M** or the Sound button: 100%, 60%, 30%, off. Remembered between games |
| Test range | **F1** (Tab there to come back) |

## New in this build

- **Ask your man how he feels about a shot** instead of reading percentages, and he warns you of friends in the way.
  See *Asking the soldier*, under *Abilities and Nerve*, and *Comrades in the line of fire*.
- **Hits on the head, body, arms, legs and shield**, and wounds that matter. See *Where a man is hit*.
- **Aim**: spend 1 AP to steady the next shot. See *Taking aim*, under *Abilities and Nerve*.
- **Stances**: stand, kneel or lie down for 1 AP. See *Stances*.
- **The medic** patches men up and saves the fallen. See *The medic*.
- **Pistols** that do not shoot through people. See *Pistols*.
- In big battles the enemy commander can rally broken bands. See *The enemy commander*.
- **Take Cover**: an action for every unit. See *Taking cover*, under *Abilities and Nerve*.

## The night raid mission

- A stealth mission, in the campaign and as practice. See *The night raid*.
- Battles and raids earn the company XP, which steadies its Nerve.

## Squads

- Named NCOs with their own faces lead squads you build under them. See *Squads and NCOs*.

## Enemy plans and momentum

- Markers show what every enemy band will do next, and a momentum bar pays for heroic moves. Both are explained above.

## First sounds

- Guns, bullets hitting men and ground, blades, footsteps, hooves, cries, a shout when a band charges or breaks, drums at each turn, button clicks, a horn at the end, and wind.
- The guns are **real recordings** of modern rifles and shotguns, fitted to ours. Blades, parries, hits, falls, feet, hooves, cries, crowds, rifle bolts, bandages, explosions, the field gun, the crossbow and the wind are **real recordings** too, all free to use (`art/CREDITS.md`). The shouting crowds have no words in them. Only the buttons, drums and end-of-battle horns are still **made in code**.
- To use a bought sound, save it under the same name in `audio/bought/` (OGG or WAV) and rebuild. The game plays it instead of the free one. Git ignores that folder, because the repository is public and shops do not allow sharing their files. Loudness is set in `data/sounds.json`.

## The feel pass

- The camera starts closer and glides to whoever is acting. Pan with WASD and it leaves you alone until the next action.
- Close-ups only for big moments: a House unit going down, a leader or rider killed, two or more kills in one go, or a band breaking. At most one per side per turn.
- Bursts fire round by round, and hits land when the bullet does. Damage numbers rise from whoever is hit.
- Men run at a believable speed. A headline names what each enemy band is doing.
- House Express rifles hit a standing man about 9 times in 10 at 40 m and 7 in 10 at 90 m. Enemy rifles are unchanged.

## The battle screen

- **Top left**: the selected unit's card. Its portrait, health, action points (gold bars),
  Nerve, weapon and rounds, and what it is doing. A team shows its first man's face.
- **On the ground**: a soft pale ring under the selected unit.
- **Top centre**: whose turn it is, how many enemies stand, and Momentum.
- **Bottom centre**: everything the selected unit can do. **Bottom left**: its stance.
  **Bottom right**: *Next unit* and *End turn*. **Top right**: the log, camera and sound.

## Rules in this build

- Each unit has **4 AP** a turn. Moving costs 1 AP per quarter of the unit's
  Move (set by what it carries: the LMG team's machine gun slows it to 12 m).
- Every bullet is traced through the voxels. Sandbags, crates and stone soak
  up energy; the thorn hedge stops charges but not bullets. Scrub hides men
  and halves their speed but barely slows a bullet.
- Units next to cover (sandbags, walls) crouch: they show less of themselves
  and shoot a little steadier. The unit's card says "beside cover", or "in cover"
  once they have used Take Cover.
- A band that has just come out of the scrub forms up; from the next turn,
  once close, it **charges** at double speed and strikes. Riflemen stand and
  fire when they can see you. Its marker tells you a turn ahead. Bands must go round the hedge, through its gaps.
- The camp's transport (an alternate-history change: horses, three wagons and
  one rare two-ton truck) is cover. Wagons stop pistol rounds only; the
  truck's engine block and loads stop rifle rounds. Shooting near the horses,
  or enemies getting close, makes the herd **bolt** north off the map.
- A band that loses **enough of its men breaks** and runs for the north edge, but may come back once. The
  leader's West band A and South band A are veterans.
- **Win**: every band broken or dead at the same time, including the late one. **Lose**: every House unit down.
  "Fight again" restarts.

## What to look for when testing

1. Is it clear what to click, and what each unit can do?
2. Does moving feel right (distances, the coloured squares, the path line)?
3. Do your men's answers match how their shots turn out, at short and long range?
4. Is the fight too easy or too hard? Do the charges feel dangerous?
5. Anything that breaks, gets stuck, or is confusing.

Known limits: no throwing spears, and horses don't trample.
