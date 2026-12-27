class_name StoryData
## Every item, recipe, character and quest in the game.

const ITEMS := {
	"fiber": ["Plant fibre", "Strong strands. Ties things together.", 0.9], "dew": ["Dewdrop", "Pure water. Drink it to heal (H).", 0.9], "berry": ["Wild berry", "Sweet. Everybody in the forest wants one.", 1.0],
	"thorn": ["Thorn", "Sharp as a needle, as long as your arm.", 0.9], "nectar": ["Nectar", "Liquid sunshine from the meadow flowers.", 0.9], "spore": ["Glow spore", "Still warm with Mosslight.", 1.0],
	"bark": ["Bark chip", "Light and tough. Good armour, bad pillow.", 0.9], "resin": ["Resin", "Tree glue. Never dries, never forgives.", 0.9], "chitin": ["Chitin plate", "A piece of insect shell.", 0.9],
	"silk": ["Spider silk", "Stronger than steel, if steel was this thin.", 0.9], "stinger": ["Wasp stinger", "Hold it by the other end.", 0.9], "jelly": ["Royal jelly", "The rarest food in the forest.", 1.0],
	"claw": ["Mantis claw", "The Green Knight's own blade.", 0.9], "capspore": ["Redcap spores", "Bouncy, somehow.", 1.0], "pollen": ["Lily pollen", "Golden dust from the lake lilies.", 1.0], "pin": ["Sewing pin", "A giant steel lance. Somebody dropped it.", 0.22],
	"clockseed": ["Dandelion seed", "A sail that wants to fly.", 0.5], "larva": ["Ant larva", "Fat, sleepy and very precious.", 1.0], "heartspore": ["Heart spore", "It beats like a tiny heart.", 1.5], "tonic": ["Nectar tonic", "Heals a lot (H).", 0.9],
	"stem": ["Plant stems", "Cut grass and stalks. Good for frames.", 0.8], "bigleaf": ["Big leaf", "A roof, a sail, a plate. All at once.", 0.55], "petal": ["Petal", "Soft and bright. Smells wonderful.", 0.7], "glowsap": ["Glow sap", "The light inside the dark forest's plants.", 0.9], "pearl": ["Lake pearl", "Grown slowly, in the deep part of the lake.", 0.8]}
const MESH := {"capspore": "berry", "pollen": "nectar", "clockseed": "glider", "heartspore": "spore", "tonic": "nectar", "stem": "i_stem", "bigleaf": "i_bigleaf", "petal": "i_petal", "glowsap": "i_glowsap", "pearl": "i_pearl"}

# what, needs, chapter it unlocks, kind, power
const RECIPES := {
	"dagger": ["Thorn dagger", {"thorn": 1, "resin": 1, "fiber": 2}, 1, "weapon", 12, "Your first real tooth."],
	"tent": ["Leaf tent", {"bigleaf": 4, "stem": 6, "fiber": 2}, 1, "build", 0, "Sleep inside until the morning. You also wake up here if something goes wrong. Press B to place."],
	"lamp": ["Glow lamp", {"glowsap": 1, "stem": 2, "fiber": 1}, 1, "build", 0, "A light you can put anywhere. Press B to place."],
	"boat": ["Leaf boat", {"bark": 3, "stem": 8, "bigleaf": 3, "resin": 2}, 2, "build", 0, "Sails on the lake and on slow rivers. Press B to place."],
	"vest": ["Bark vest", {"bark": 4, "fiber": 4}, 1, "armor", 0.15, "Blocks 15% of damage."],
	"sling": ["Seed slingshot", {"bark": 2, "resin": 3, "fiber": 5}, 2, "tool", 15, "Press 2 to use. Shoots seeds."],
	"tonic": ["Nectar tonic", {"nectar": 2, "dew": 1}, 2, "item", 60, "Heals 60 health."],
	"pinsword": ["Pin sword", {"pin": 1, "fiber": 4, "resin": 2}, 2, "weapon", 22, "Steel. Nothing else here is steel."],
	"shell": ["Beetle-shell armour", {"chitin": 8, "resin": 4, "fiber": 6}, 3, "armor", 0.35, "Blocks 35% of damage."],
	"mantis": ["Mantis blade", {"claw": 1, "chitin": 5, "resin": 3}, 3, "weapon", 36, "Fast, curved and very rude."],
	"lantern": ["Glowcap lantern", {"spore": 4, "fiber": 3, "bark": 1}, 4, "tool", 0, "Press F for light."],
	"royal": ["Royal armour", {"chitin": 12, "resin": 5, "jelly": 2}, 4, "armor", 0.52, "Blocks 52% of damage."],
	"silkline": ["Silk line", {"silk": 4, "thorn": 2}, 5, "tool", 0, "Press G to pull yourself to what you look at."],
	"mossblade": ["Mosslight blade", {"heartspore": 3, "silk": 4, "resin": 2}, 5, "weapon", 60, "It hums when it is near the dark."]}

const NPCS := {
	"barnaby": ["stag", "Barnaby", "hollow", Vector3(-9, 0, -9), 2.7, Color(1.0, 0.95, 0.9)], "sela": ["snail", "Sela", "shop", Vector3(6, 0, -8), 1.8, Color(1, 1, 1)], "dot": ["ladybug", "Dot", "dot", Vector3(0, 0, 0), 1.35, Color(1, 1, 1)],
	"gus": ["caterpillar", "Gus", "gus", Vector3(0, 0, 0), 1.9, Color(1, 1, 1)], "thistle": ["hopper", "Captain Thistle", "meadow", Vector3(5, 0, 4), 1.4, Color(1, 1, 1)], "ambra": ["ant_queen", "Queen Ambra", "nest:queen", Vector3(4, 0, 4), 2.6, Color(1.2, 1.05, 0.8)],
	"luna": ["moth", "Luna", "moth", Vector3(0, 4, 0), 1.7, Color(1, 1, 1)], "rook": ["stag", "Rook", "heart", Vector3(0, 0, 14), 2.6, Color(0.7, 0.75, 1.0)]}

const CHAPTERS := ["", "Small", "Follow the Water", "The Open Sky", "Under the Mound", "Where the Light Went"]

const MAIN := [
	{"name": "Very, Very Small", "ch": 1, "steps": [
		{"t": "say", "say": [["you", "...My head. Where is the picnic? Where is my backpack?"], ["you", "That is not a tree. That is grass. That is GRASS."], ["you", "I touched the ring of pale mushrooms... and now the mushrooms are bigger than me."]]},
		{"t": "go", "at": "hollow", "r": 24, "text": "Follow the trail towards the light"},
		{"t": "talk", "who": "barnaby", "text": "Talk to the giant beetle", "say": [["barnaby", "Easy, little one. If I wanted to squash you I would have done it by accident already."], ["you", "You can talk."], ["barnaby", "You can finally hear. That is what being small is for."], ["barnaby", "I am Barnaby. You stepped into a fairy ring. It does not happen often. The last one was forty summers ago."], ["you", "How do I get big again?"], ["barnaby", "With Mosslight, the glow that lives under this forest. But the light has been going out, and the dark has been spreading from the north."], ["barnaby", "One step at a time. First: learn not to die."]]}], "reward": {"dew": 2}},
	{"name": "First Steps", "ch": 1, "steps": [
		{"t": "get", "item": "fiber", "n": 6, "text": "Gather plant fibre"}, {"t": "get", "item": "dew", "n": 3, "text": "Gather dewdrops (drink them with H)"},
		{"t": "talk", "who": "barnaby", "text": "Go back to Barnaby", "say": [["barnaby", "Fibre to tie, dew to drink. With those two you can live a whole week."], ["barnaby", "Now you need a tooth. Everything here has one. Find a thorn and some resin. Resin leaks from the big trees."]]}], "reward": {"fiber": 2}},
	{"name": "A Tooth of Your Own", "ch": 1, "steps": [
		{"t": "get", "item": "thorn", "n": 1, "text": "Find a thorn"}, {"t": "get", "item": "resin", "n": 2, "text": "Collect resin near the giant trunks"},
		{"t": "craft", "item": "dagger", "text": "Craft a Thorn dagger (Tab, then Craft)"},
		{"t": "talk", "who": "barnaby", "text": "Show Barnaby your dagger", "say": [["barnaby", "Ha! A fine tooth. Try not to need it. Most of us down here are friendly."], ["barnaby", "The snail Sela keeps a shop at the old stump, south-east of here. She knows armour. Tell her I sent you, and be patient. She is a snail."]]}], "reward": {"resin": 1}},
	{"name": "The Slowest Shop in the Forest", "ch": 1, "steps": [
		{"t": "go", "at": "shop", "r": 26, "text": "Walk to the Old Stump"},
		{"t": "talk", "who": "sela", "text": "Talk to Sela the snail", "say": [["sela", "Wel... come."], ["you", "Barnaby sent me. He said you know about armour."], ["sela", "Darling, I LIVE in my armour. You live in a shirt."], ["sela", "Bring bark and fibre. Bark lies around the trunks. I will show you how to wear a tree."]]},
		{"t": "get", "item": "bark", "n": 4, "text": "Gather bark chips by the trunks"}, {"t": "get", "item": "fiber", "n": 4, "text": "Gather plant fibre"},
		{"t": "craft", "item": "vest", "text": "Craft the Bark vest"},
		{"t": "talk", "who": "sela", "text": "Let Sela check the fit", "say": [["sela", "Mmm. Rustic. If you find lost human things out there, the big shiny ones, tell me where they are. I collect them."], ["sela", "One more thing. North of the Hollow there is a grove of redcaps. I need their spores from the top of the stump. I would go myself, but it would take me until spring."]]}], "reward": {"dew": 2}},
	{"name": "Bounce", "ch": 1, "steps": [
		{"t": "go", "at": "bounce", "r": 26, "text": "Find the Redcap Grove"},
		{"t": "do", "ev": "bounce", "n": 4, "text": "Jump on red mushrooms (hold Space to bounce higher)", "at": "bounce"},
		{"t": "pick", "item": "capspore", "n": 4, "text": "Collect redcap spores in the grove", "at": [[-400, 290], [-406, 293], [-393, 287], [-412, 326]]},
		{"t": "talk", "who": "sela", "text": "Bring the spores to Sela", "take": {"capspore": 4}, "say": [["sela", "You are covered in spores and you are smiling. Good. That is the correct way to visit the grove."], ["sela", "Oh. Barnaby was looking for you. Something about a friend who did not come home."]]}], "reward": {"resin": 3, "bark": 2}},
	{"name": "Dot", "ch": 1, "steps": [
		{"t": "talk", "who": "barnaby", "text": "Talk to Barnaby", "say": [["barnaby", "Dot is missing. Little ladybug, big mouth. She went to the brook for a drink this morning."], ["barnaby", "Ladybugs do not get lost. They get stuck. Please, go and look east of here."]]},
		{"t": "go", "at": "dot", "r": 16, "text": "Search for Dot by the brook"},
		{"t": "talk", "who": "dot", "text": "Help the ladybug", "say": [["dot", "Do NOT laugh."], ["you", "You are glued to the ground."], ["dot", "It is resin. It LOOKED like honey. Bring me dewdrops, five should do it. And if you tell Barnaby about the honey thing I will deny it."]]},
		{"t": "get", "item": "dew", "n": 5, "text": "Collect dewdrops to free Dot"},
		{"t": "talk", "who": "dot", "text": "Wash the resin off Dot", "take": {"dew": 5}, "say": [["dot", "Free! FREE! Okay. I owe you one flight. My left wing is still sticky, so not today."], ["dot", "Listen, I saw something from up there. The red ants have left their mound and they are going to the lake. Angry ants. Their eyes were glowing blue."], ["dot", "Something is wrong with the forest. You should follow the water and see for yourself."]]}], "reward": {"nectar": 2}, "hp": 10},
	{"name": "Follow the Water", "ch": 2, "steps": [
		{"t": "go", "at": "bridge1", "r": 16, "text": "Find the log bridge over the brook"},
		{"t": "go", "at": "shore", "r": 26, "text": "Follow the brook to the lake"},
		{"t": "say", "say": [["you", "It is an ocean. It is a puddle and it is an ocean."]]},
		{"t": "craft", "item": "sling", "text": "Craft a Seed slingshot"}], "reward": {"dew": 2}},
	{"name": "Stepping Stones", "ch": 2, "steps": [
		{"t": "pick", "item": "pollen", "n": 5, "text": "Hop across the lily pads and gather lily pollen", "at": [[92, 380], [126, 352], [160, 324], [190, 300], [222, 320]], "up": 1.0},
		{"t": "go", "at": "island", "r": 10, "text": "Reach the little island"},
		{"t": "say", "say": [["you", "There is a page here, pinned under a pebble. Human handwriting. Tiny human handwriting."], ["you", "\"Day 12. The beetle says there is a light that can make me big again. - E.\" Somebody was here before me."]]}], "reward": {"nectar": 3}},
	{"name": "First Blood", "ch": 2, "steps": [
		{"t": "kill", "kind": "ant_red", "n": 5, "text": "Red ants are raiding the shore. Stop them!", "spawn": ["ant_red", 5, "shore"], "gloom": true},
		{"t": "say", "say": [["you", "Their eyes... there is something growing on them. Glowing threads, like roots."]]},
		{"t": "talk", "who": "barnaby", "text": "Tell Barnaby what you saw", "say": [["you", "The ants had glowing threads growing out of their shells."], ["barnaby", "...Gloom. So it has come this far south."], ["barnaby", "When Mosslight is healthy it feeds the forest. When it is broken it feeds ON the forest. It takes your head and it wears you like a coat."], ["barnaby", "My brother Rook went north to mend it. That was two winters ago."], ["you", "I am sorry."], ["barnaby", "Do not be sorry, be armed. South of the lake, humans once had a picnic. They dropped a sword there. They call it a pin."]]}], "reward": {"chitin": 3}, "hp": 10},
	{"name": "The Lost Picnic", "ch": 2, "steps": [
		{"t": "go", "at": "bridge2", "r": 16, "text": "Cross the river south of the lake"},
		{"t": "go", "at": "picnic", "r": 34, "text": "Find the Lost Picnic"},
		{"t": "pick", "item": "pin", "n": 1, "text": "Take the sewing pin", "at": [[392, 583]]},
		{"t": "kill", "kind": "ant_red", "n": 4, "text": "More ants! Defend yourself", "spawn": ["ant_red", 4, "picnic"], "gloom": true},
		{"t": "craft", "item": "pinsword", "text": "Craft the Pin sword"},
		{"t": "say", "say": [["you", "This is OUR picnic blanket. My friends were here. They looked for me."], ["you", "From down here I can see the meadow in the north. If anybody saw where the ants come from, they will be out in the open."]]}], "reward": {"tonic": 2}},
	{"name": "Captain Thistle", "ch": 3, "steps": [
		{"t": "go", "at": "meadow", "r": 28, "text": "Go north to the meadow"},
		{"t": "talk", "who": "thistle", "text": "Talk to the grasshopper", "say": [["thistle", "HALT! Who goes there? Friend, foe, or fertiliser?"], ["you", "Friend?"], ["thistle", "Excellent! Captain Thistle, Meadow Guard. I am also the lieutenant, the sergeant and the cook."], ["thistle", "The guard was forty strong. Then the wasps went mad. You carry steel. Would you care to be promoted?"]]},
		{"t": "kill", "kind": "wasp", "n": 5, "text": "Drive the mad wasps from their nest", "spawn": ["wasp", 5, "wasps"], "gloom": true},
		{"t": "talk", "who": "thistle", "text": "Report to Captain Thistle", "say": [["thistle", "Five! FIVE! I am making you a corporal. It comes with no money and no food."], ["thistle", "Now then. You want to know where the Gloom comes from? You need to look from up high. Climb Windcrest, the great hill to the north."]]}], "reward": {"stinger": 2, "chitin": 4}, "hp": 10},
	{"name": "Dandelion Day", "ch": 3, "steps": [
		{"t": "go", "at": "hilltop", "r": 26, "text": "Climb Windcrest Hill"},
		{"t": "say", "say": [["you", "I can see everything. The lake, the meadow... and the north-west is black. Like somebody spilled ink on the forest."]]},
		{"t": "pick", "item": "clockseed", "n": 1, "text": "Pick a dandelion seed at the top", "at": [[488, -478]], "up": 1.5},
		{"t": "tool", "item": "glider", "text": "", "say": [["you", "It is pulling me up already. This is a terrible idea."], ["you", "(Jump off the hill, then HOLD SPACE in the air to glide. Look down to go faster, look up to float.)"]]},
		{"t": "do", "ev": "glide", "n": 250, "text": "Glide down from the hill (metres)", "at": "meadow"},
		{"t": "talk", "who": "thistle", "text": "Land near Captain Thistle", "say": [["thistle", "You FLEW! With a PLANT! I saluted the whole way down."], ["thistle", "Bad news, corporal. The Green Knight has blocked the road to the ant mound. A mantis. The size of a house. He has beaten everybody who asked him to move."], ["thistle", "Including me. Twice. Get better armour before you ask him."]]}], "reward": {"chitin": 3, "tonic": 1}},
	{"name": "Shell on Shell", "ch": 3, "steps": [
		{"t": "get", "item": "chitin", "n": 8, "text": "Collect chitin plates from hostile bugs"}, {"t": "craft", "item": "shell", "text": "Craft the Beetle-shell armour"}], "reward": {"dew": 3}},
	{"name": "Wings", "ch": 3, "steps": [
		{"t": "get", "item": "nectar", "n": 6, "text": "Gather meadow nectar for Dot"},
		{"t": "talk", "who": "dot", "text": "Bring the nectar to Dot at the Hollow", "take": {"nectar": 6}, "say": [["dot", "Is that... real nectar? Not resin? You checked?"], ["dot", "MMMF. Okay. OKAY. My wing is good. I promised you a flight, so get on."], ["dot", "Whistle with R whenever you want me. I will find you anywhere. Except the dark forest. I do not do the dark forest."]]},
		{"t": "do", "ev": "fly", "n": 400, "text": "Fly with Dot (R to call and climb on)", "at": "mantis"}], "reward": {"dew": 2}, "hp": 10},
	{"name": "The Green Knight", "ch": 3, "steps": [
		{"t": "go", "at": "mantis", "r": 40, "text": "Go to the Green Knight's court"},
		{"t": "say", "say": [["knight", "Little steel thing. Everybody bows here, or everybody bleeds."], ["you", "I just need to get past."], ["knight", "Then you have chosen."]]},
		{"t": "kill", "kind": "boss_mantis", "n": 1, "text": "Defeat the Green Knight", "spawn": ["boss_mantis", 1, "mantis"], "boss": true},
		{"t": "say", "say": [["knight", "Ha... good. Good. Something was in my head, and you knocked it out. Take the claw, I will grow another."], ["knight", "The ants are not your enemy. Their Queen is fighting the same darkness. Go and help her."]]},
		{"t": "craft", "item": "mantis", "text": "Craft the Mantis blade"}], "reward": {"claw": 1, "chitin": 6, "resin": 3}, "early": true, "hp": 10},
	{"name": "Under the Mound", "ch": 4, "steps": [
		{"t": "go", "at": "nest", "r": 24, "text": "Climb the great ant mound"},
		{"t": "do", "ev": "enter_nest", "n": 1, "text": "Climb down into the nest (E at the hole)", "at": "nest"},
		{"t": "go", "at": "nest:hub", "r": 16, "text": "Follow the tunnel down"},
		{"t": "kill", "kind": "ant_soldier", "n": 4, "text": "Gloomed soldiers! Fight through", "spawn": ["ant_soldier", 4, "nest:hub"], "gloom": true},
		{"t": "go", "at": "nest:farm", "r": 20, "text": "Find the glowing garden"},
		{"t": "get", "item": "spore", "n": 6, "text": "Gather glow spores in the garden", "near": "nest:farm"},
		{"t": "craft", "item": "lantern", "text": "Craft the Glowcap lantern (F to use)"}], "reward": {"tonic": 2}},
	{"name": "Queen Ambra", "ch": 4, "steps": [
		{"t": "go", "at": "nest:queen", "r": 26, "text": "Find the Queen's chamber, deep below"},
		{"t": "kill", "kind": "ant_soldier", "n": 5, "text": "Free the Queen's guard from the Gloom", "spawn": ["ant_soldier", 5, "nest:queen"], "gloom": true},
		{"t": "talk", "who": "ambra", "text": "Speak with Queen Ambra", "say": [["ambra", "You walk like a giant and you are the size of a crumb. You are the human."], ["ambra", "The Gloom came through my northern tunnels. It took my soldiers. Then it took my children."], ["you", "Your children?"], ["ambra", "Five larvae, carried to the edge of the dark forest. My workers are too afraid to go. I am too large to fit through my own door."], ["ambra", "Bring them home and I will open every storeroom I have."]]}], "reward": {"dew": 3}, "hp": 10},
	{"name": "The Lost Brood", "ch": 4, "steps": [
		{"t": "go", "at": "brood", "r": 24, "text": "Leave the nest and go to the edge of the dark forest"},
		{"t": "pick", "item": "larva", "n": 5, "text": "Rescue the ant larvae", "at": [[-215, -150], [-250, -128], [-190, -185], [-262, -190], [-228, -212]]},
		{"t": "kill", "kind": "spider", "n": 3, "text": "Wolf spiders! Protect the larvae", "spawn": ["spider", 3, "brood"]},
		{"t": "talk", "who": "ambra", "text": "Bring the larvae back to Queen Ambra", "take": {"larva": 5}, "say": [["ambra", "One. Two. Three. Four. Five."], ["ambra", "I have eleven thousand children and I would have missed every one of these."], ["ambra", "Take the royal jelly. Make armour worthy of my house. Then go through the root gate and find Luna, the moth. She remembers how the light was made."]]}], "reward": {"jelly": 3, "chitin": 8}, "hp": 10},
	{"name": "Worthy of the House", "ch": 4, "steps": [
		{"t": "get", "item": "chitin", "n": 12, "text": "Collect chitin plates"}, {"t": "craft", "item": "royal", "text": "Craft the Royal armour"}], "reward": {"tonic": 2}},
	{"name": "Through the Root Gate", "ch": 5, "steps": [
		{"t": "go", "at": "gate", "r": 20, "text": "Enter the twilight forest by the root gate"},
		{"t": "say", "say": [["you", "It was afternoon ten steps ago. It has been night in here for a long time."]]},
		{"t": "talk", "who": "luna", "text": "Find Luna the moth", "say": [["luna", "A light that walks. How rude of you to be so late."], ["luna", "Four Mosslight stones held this forest together. The Gloom has put them to sleep. Wake them and the way to the Heart will open."], ["you", "And at the Heart?"], ["luna", "Mosslight enough to make you as tall as the sky. And the one who guards it. He was a hero once. That is the saddest kind of monster."]]}], "reward": {"spore": 3}},
	{"name": "Four Sleeping Stones", "ch": 5, "steps": [
		{"t": "do", "ev": "stone", "n": 4, "text": "Wake the four Mosslight stones", "at": "stones"},
		{"t": "talk", "who": "luna", "text": "Return to Luna", "say": [["luna", "Do you feel it? The roots are humming. I had forgotten the tune."], ["luna", "But the Weaver has closed the road to the Heart with her webs. She is old and hungry, and she does not talk while she eats."]]}], "reward": {"tonic": 2, "spore": 3}, "hp": 10},
	{"name": "The Weaver", "ch": 5, "steps": [
		{"t": "go", "at": "weaver", "r": 38, "text": "Find the Weaver's lair"},
		{"t": "kill", "kind": "boss_weaver", "n": 1, "text": "Defeat the Weaver", "spawn": ["boss_weaver", 1, "weaver"], "boss": true},
		{"t": "get", "item": "silk", "n": 4, "text": "Collect her silk"}, {"t": "get", "item": "thorn", "n": 2, "text": "Find two thorns"},
		{"t": "craft", "item": "silkline", "text": "Craft the Silk line (G to pull yourself)"}], "reward": {"silk": 9, "tonic": 2}, "early": true, "hp": 10},
	{"name": "The Heart Stump", "ch": 5, "steps": [
		{"t": "go", "at": "heart", "r": 48, "text": "Go to the Heart Stump"},
		{"t": "pick", "item": "heartspore", "n": 3, "text": "Gather heart spores around and on top of the great stump", "at": [[-575, -600], [-640, -612], [-610, -650]], "up": 1.2},
		{"t": "craft", "item": "mossblade", "text": "Forge the Mosslight blade"}], "reward": {"tonic": 2}},
	{"name": "The Gloomwarden", "ch": 5, "steps": [
		{"t": "go", "at": "heart", "r": 30, "text": "Step into the clearing below the Heart Stump"},
		{"t": "say", "say": [["warden", "GO... BACK... SMALL... LIGHT..."], ["you", "That is a stag beetle. That is... Rook?"], ["warden", "NO... ROOK... ONLY... GLOOM..."]]},
		{"t": "kill", "kind": "boss_warden", "n": 1, "text": "Break the Gloom that holds Rook", "spawn": ["boss_warden", 1, "heart"], "boss": true},
		{"t": "heal", "text": ""},
		{"t": "talk", "who": "rook", "text": "Talk to Rook", "say": [["rook", "Is it... still winter?"], ["you", "It has been two winters. Barnaby is waiting for you."], ["rook", "Barney. He still tells that joke about squashing people by accident?"], ["you", "Every time."], ["rook", "Look up, little one. You did what I could not. The Heart is awake. It will give you one wish, and I think I know which."]]}], "reward": {"jelly": 1}, "hp": 20},
	{"name": "Home", "ch": 5, "steps": [
		{"t": "talk", "who": "barnaby", "text": "Return to Barnaby at the Hollow", "say": [["barnaby", "I heard the ground humming. I have not heard that since I was a grub."], ["barnaby", "And Rook... he walked in this morning and complained about my housekeeping. I cried a little. Beetles can do that. Do not write it down."], ["barnaby", "The Heart has sent its light here, for you. Touch the ring and you will be big again. Or..."], ["barnaby", "Or stay. There is always room in the Hollow for somebody who does not mind being small."]]},
		{"t": "choice", "text": "Go home, or stay small?"}], "reward": {}}]

# side stories: giver, name, steps, reward, main quest number that unlocks it
const SIDE := {
	"roof": {"name": "A Roof of Leaves", "from": 2, "steps": [
		{"t": "talk", "who": "barnaby", "text": "Barnaby worries about the weather", "say": [["barnaby", "My knees hurt. All six of them. That means rain."], ["barnaby", "A raindrop is as big as your head, little one. You need a roof. Swing your blade at the plants. Stems, leaves, all of it is useful."], ["you", "Won't the forest mind?"], ["barnaby", "It grows back. It always grows back. That is its best trick."]]},
		{"t": "do", "ev": "cut", "n": 10, "text": "Cut down plants with your blade"},
		{"t": "do", "ev": "place_tent", "n": 1, "text": "Craft a leaf tent (Tab) and place it (B)"},
		{"t": "talk", "who": "barnaby", "text": "Tell Barnaby about your roof", "say": [["barnaby", "A house! A house made of lunch! Rest in it when you are hurt. You will wake up there, too."]]}], "reward": {"lamp": 2, "dew": 4}, "hp": 5},
	"high": {"name": "High Places", "from": 3, "steps": [
		{"t": "talk", "who": "sela", "text": "Sela remembers the old lookouts", "say": [["sela", "The birds are long gone, darling, but the old lookout nests are still up in the trees."], ["sela", "Jump at a trunk and hold on. You can climb anything that has bark. I would come too, but I would arrive in autumn."]]},
		{"t": "do", "ev": "look", "n": 6, "text": "Climb to 6 lookout nests in the trees", "at": "lookouts"},
		{"t": "talk", "who": "sela", "text": "Tell Sela what you saw", "say": [["sela", "The lake like a coin. The dark like spilled ink. Yes. I knew it would still look like that."]]}], "reward": {"silk": 3, "tonic": 2}, "hp": 15},
	"pearls": {"name": "Breathless", "from": 7, "steps": [
		{"t": "talk", "who": "sela", "text": "Sela dreams of the deep lake", "say": [["sela", "Down where the light turns green, the old mussels grow pearls. I have only ever seen one. It rolled past me. I could not catch it."], ["you", "I can hold my breath."], ["sela", "Swim down with your nose, not with your feet. And come up before you want to."]]},
		{"t": "get", "item": "pearl", "n": 6, "text": "Dive in Mirror Lake and open mussels", "near": "clams"},
		{"t": "talk", "who": "sela", "text": "Bring the pearls to Sela", "take": {"pearl": 6}, "say": [["sela", "Oh. Oh, look at them. Six little moons."], ["sela", "Keep the rest, if there is a rest. And have this. I was saving it for a rainy day, and lately there are so many."]]}], "reward": {"tonic": 4, "chitin": 6}, "hp": 20},
	"sail": {"name": "Paddle Out", "from": 8, "steps": [
		{"t": "talk", "who": "barnaby", "text": "Barnaby has always wanted a boat", "say": [["barnaby", "I cannot swim. I float, but upside down. It is not the same."], ["barnaby", "If somebody made a boat, somebody could tell me what the middle of the lake looks like."]]},
		{"t": "do", "ev": "place_boat", "n": 1, "text": "Craft a leaf boat (Tab) and place it on the lake (B)"},
		{"t": "do", "ev": "sail", "n": 350, "text": "Sail across Mirror Lake"},
		{"t": "talk", "who": "barnaby", "text": "Tell Barnaby about the lake", "say": [["you", "It is blue. And quiet. And there are fish as big as houses."], ["barnaby", "Houses! ...I am glad that I float upside down at home."]]}], "reward": {"resin": 6, "bark": 8, "tonic": 2}, "hp": 10},
	"gus": {"name": "Gus Is Hungry", "from": 2, "steps": [
		{"t": "talk", "who": "gus", "text": "Meet the caterpillar north of the Hollow", "say": [["gus", "Food?"], ["you", "Hello. I am..."], ["gus", "Are you food?"], ["you", "No."], ["gus", "Do you HAVE food? I need berries. Eight. No. Eight is fine. Eight for NOW."]]},
		{"t": "get", "item": "berry", "n": 8, "text": "Collect berries for Gus"},
		{"t": "talk", "who": "gus", "text": "Feed Gus", "take": {"berry": 8}, "say": [["gus", "Mmmf. Thank. You. I feel... sleepy. And sort of... wing-shaped."], ["gus", "If I look different next time, it is still me. Probably. Bring me five nectar when I wake up?"]]},
		{"t": "get", "item": "nectar", "n": 5, "text": "Collect nectar for Gus"},
		{"t": "talk", "who": "gus", "text": "Visit Gus again", "take": {"nectar": 5}, "say": [["gus", "LOOK AT ME. I am GORGEOUS. I have been gorgeous the whole TIME."], ["gus", "Here, I made this when I was a tube. I do not need it any more."]]}], "reward": {"silk": 4, "tonic": 2}, "hp": 15},
	"lost": {"name": "Lost and Found", "from": 4, "steps": [
		{"t": "do", "ev": "lost", "n": 8, "text": "Find 8 lost human things across the map", "at": "lost"},
		{"t": "talk", "who": "sela", "text": "Tell Sela about the treasures", "say": [["sela", "A coin. A key. A button as big as a bed. Oh, my slow heart."], ["sela", "You walked the whole world for me. Take these. No, take them. I have had them since before you were small."]]}], "reward": {"jelly": 1, "chitin": 10, "tonic": 3}, "hp": 20},
	"pages": {"name": "The Journal of E.", "from": 8, "steps": [
		{"t": "do", "ev": "page", "n": 12, "text": "Find the 12 pages of the lost journal", "at": "pages"},
		{"t": "talk", "who": "barnaby", "text": "Ask Barnaby about E.", "say": [["you", "Edith. She was here forty summers ago. What happened to her?"], ["barnaby", "She found the light. She had her wish in her hand. And she gave it to the forest, so it would live a little longer."], ["you", "She stayed small."], ["barnaby", "She stayed. She is why the ring of pale mushrooms grows. It is her garden. She would have liked you."]]}], "reward": {"heartspore": 1, "tonic": 3}, "hp": 25},
	"hunt": {"name": "Spider Season", "from": 18, "steps": [
		{"t": "talk", "who": "thistle", "text": "Captain Thistle has a mission", "say": [["thistle", "Corporal! Spiders! Eight-legged, eight-eyed, zero manners! Thin them out and I shall make you a MAJOR."]]},
		{"t": "kill", "kind": "spider", "n": 8, "text": "Hunt wolf spiders in the dark forest"},
		{"t": "talk", "who": "thistle", "text": "Report to Captain Thistle", "say": [["thistle", "Major! MAJOR! I would hug you but my legs are very sharp."]]}], "reward": {"silk": 5, "chitin": 8}, "hp": 15},
	"farm": {"name": "Bee Good", "from": 11, "steps": [
		{"t": "talk", "who": "sela", "text": "Sela has a sweet idea", "say": [["sela", "Nectar... in resin. Candy, darling. It will take me a year to finish. Bring me ten nectar and six resin and I will start now."]]},
		{"t": "get", "item": "nectar", "n": 10, "text": "Collect nectar"}, {"t": "get", "item": "resin", "n": 6, "text": "Collect resin"},
		{"t": "talk", "who": "sela", "text": "Bring everything to Sela", "take": {"nectar": 10, "resin": 6}, "say": [["sela", "Perfect. Come back next spring. In the meantime, have some I made earlier. Much, much earlier."]]}], "reward": {"tonic": 5}, "hp": 10}}

const PAGES := ["Day 1. I am the size of my own thumbnail. My name is Edith and I am writing this so I stay calm. I am not calm.", "Day 3. A beetle offered me breakfast. It was a leaf. I said thank you.", "Day 5. I slept in a snail shell. Empty. I checked twice.", "Day 9. Rain is terrifying. Each drop is a bathtub.", "Day 12. The beetle says there is a light that can make me big again.", "Day 20. The ants shared their sugar. I taught them to wave.", "Day 31. I flew. A dandelion took me from the hill to the lake. I screamed the whole way and then I wanted to do it again.", "Day 44. Nobody has come to look for me. I think I was already small, before.", "Day 60. The mantis asked me to dance. I think it was a duel. I think I won?", "Day 71. The light under the forest is tired. The beetle did not want to tell me.", "Day 80. I found the Heart. It would give me my size back. It would be the last thing it ever did.", "Day 81. I planted a ring of pale mushrooms where I first woke up, so the next one is not alone. Be kind to the beetle. - Edith"]

const WHO := {"you": "You", "knight": "The Green Knight", "warden": "The Gloomwarden"}
const TIPS := {1: "The forest is friendly here. Look around.", 2: "Something is wrong by the lake. Keep your blade ready.", 3: "Wasps and gloomed ants now roam the meadow and forest.", 4: "Soldier ants hunt near the mound.", 5: "The twilight forest is full of spiders. Dot will not fly there."}
