class_name TalkText
extends RefCounted
## Town Talk's words, and nothing else: the conversations citizens hold, the facts each one needs before it may be said,
## and what they shout at a danger. Every line must be true when it is said, so a row asks for whatever it speaks of.
##
## A row: "topic" (one of TOPICS), "lines" (2 to 4, each up to 42 letters), any of NEEDS, and optionally "solo" (one line,
## muttered by a person standing alone), "by" (who says each line, as places in the group; BY when left out) and "child" (a row
## with role CHILD or this is a child's: only a group with a child says it, and that group says nothing else).

## What a group can talk about, the most pressing first (spec 5.1).
const TOPICS := [&"now", &"strange", &"past", &"coming", &"tonight", &"faith", &"daily"]
## The facts a row can ask for.
const NEEDS := ["event", "look", "fell", "state", "mission", "won", "dead", "bell", "known", "ago", "nights", "role", "light", "quiet", "kin", "tie"]
## Who says each line when a row does not say: two people, turn about.
const BY := [0, 1, 0, 1]
## The missions a row can name; "crusade" is one more, for past nights only.
const MISSIONS: PackedStringArray = ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "three_omens",
	"feud", "mask", "usurper", "trial", "miras_house", "broken_lanterns", "bell_ringers", "market_panic", "informer",
	"hide_faithful", "silence_witness"]

const ROWS: Array = [
	# --- What just happened: a power, by how it looks -------------------------------------------------------------------------
	{"topic": &"now", "event": &"cast", "look": &"lightning", "state": &"calm", "lines": ["Lightning. Out of nowhere.", "It happens.", "Does it?"]},
	{"topic": &"now", "event": &"cast", "look": &"lightning", "state": &"calm", "lines": ["It had the whole sky to hit.", "And it came here."]},
	{"topic": &"now", "event": &"cast", "look": &"lightning", "state": &"uneasy", "lines": ["Lightning doesn't aim.", "This one did."]},
	{"topic": &"now", "event": &"cast", "look": &"lightning", "state": &"known", "lines": ["That was the god.", "You can tell?", "It didn't miss."]},
	{"topic": &"now", "event": &"cast", "look": &"fire", "state": &"calm", "lines": ["Something is burning.", "Is it ours?", "Not yet."]},
	{"topic": &"now", "event": &"cast", "look": &"fire", "state": &"calm", "lines": ["Do you smell smoke?", "Someone's supper.", "I hope it's supper."]},
	{"topic": &"now", "event": &"cast", "look": &"fire", "state": &"uneasy", "lines": ["Who lights a fire there?", "Nobody. That's the trouble."]},
	{"topic": &"now", "event": &"cast", "look": &"fire", "state": &"known", "lines": ["It likes fire, this god.", "Everyone likes fire.", "Not like this."]},
	{"topic": &"now", "event": &"cast", "look": &"storm", "state": &"calm", "lines": ["That wind came from nowhere.", "It can go back there."]},
	{"topic": &"now", "event": &"cast", "look": &"storm", "state": &"calm", "lines": ["Hold your hat.", "What hat?", "Exactly."]},
	{"topic": &"now", "event": &"cast", "look": &"storm", "state": &"uneasy", "lines": ["The wind is angry about something.", "Don't ask it what."]},
	{"topic": &"now", "event": &"cast", "look": &"storm", "state": &"known", "lines": ["Was that its breath?", "Whose breath?", "You know whose."]},
	{"topic": &"now", "event": &"cast", "look": &"flood", "state": &"calm", "lines": ["There's water in the street.", "Good. It needed a wash."]},
	{"topic": &"now", "event": &"cast", "look": &"flood", "state": &"calm", "lines": ["My shoes are wet.", "The whole street is wet.", "I said my shoes."]},
	{"topic": &"now", "event": &"cast", "look": &"flood", "state": &"uneasy", "lines": ["Water doesn't do that.", "Tell that to the water."]},
	{"topic": &"now", "event": &"cast", "look": &"flood", "state": &"known", "lines": ["Now the god sends water.", "Did anyone ask for water?", "I did. In spring."]},
	{"topic": &"now", "event": &"cast", "look": &"quake", "state": &"calm", "lines": ["Did the ground move?", "It's old ground. It settles."]},
	{"topic": &"now", "event": &"cast", "look": &"quake", "state": &"calm", "lines": ["My teeth are still shaking.", "You have teeth?"]},
	{"topic": &"now", "event": &"cast", "look": &"quake", "state": &"uneasy", "lines": ["The ground knows something.", "I wish it would keep quiet."]},
	{"topic": &"now", "event": &"cast", "look": &"quake", "state": &"known", "lines": ["It's walking about.", "What is?", "Look up. No, don't."]},
	{"topic": &"now", "event": &"cast", "look": &"quake", "role": CitizenProfile.Role.CHILD, "lines": ["Why is there a hole there?", "Eat your bread."]},
	{"topic": &"now", "event": &"cast", "look": &"miasma", "state": &"calm", "lines": ["What is that smell?", "The tanner.", "The tanner is holding his nose."]},
	{"topic": &"now", "event": &"cast", "look": &"miasma", "state": &"calm", "lines": ["Don't breathe that.", "For how long?"]},
	{"topic": &"now", "event": &"cast", "look": &"miasma", "state": &"uneasy", "lines": ["That is no fog.", "It has a smell.", "It has a direction."]},
	{"topic": &"now", "event": &"cast", "look": &"miasma", "state": &"known", "lines": ["Even the air is the god's now.", "I was still using it."]},
	{"topic": &"now", "event": &"cast", "look": &"unnatural", "lines": ["What was that?", "I didn't see it.", "You were looking right at it."]},
	{"topic": &"now", "event": &"cast", "look": &"unnatural", "lines": ["Did you see that?", "No. And neither did you."]},
	{"topic": &"now", "event": &"cast", "look": &"unnatural", "lines": ["There must be a reason for that.", "There is. I don't like it."]},
	{"topic": &"now", "event": &"cast", "look": &"noise", "lines": ["What was that noise?", "Nothing. It's always nothing."]},
	{"topic": &"now", "event": &"cast", "look": &"noise", "lines": ["Did you hear that?", "I'm trying not to."]},
	# What just happened: a death (never a child's: TownMemory does not count one).
	{"topic": &"now", "event": &"death", "lines": ["Someone died over there.", "Did you know them?", "Not well. And not now."]},
	{"topic": &"now", "event": &"death", "lines": ["Somebody should say a prayer.", "Which one?", "The shortest one."]},
	{"topic": &"now", "event": &"death", "lines": ["We should call a priest.", "For the dead, or for us?"]},
	{"topic": &"now", "event": &"death", "lines": ["Don't look.", "I already looked.", "Then don't tell me."]},
	{"topic": &"now", "event": &"death", "state": [&"calm", &"uneasy"], "lines": ["Bad heart, I think.", "You're a doctor?", "I have a bad heart."]},
	{"topic": &"now", "event": &"death", "state": &"known", "lines": ["It took somebody.", "How does it choose?", "Stand behind me."]},
	# What just happened: a building came down.
	{"topic": &"now", "event": &"collapse", "fell": &"tavern", "lines": ["The tavern fell down!", "Did they save the barrels?"]},
	{"topic": &"now", "event": &"collapse", "fell": &"smithy", "lines": ["The smithy is down.", "The smith always hit too hard."]},
	{"topic": &"now", "event": &"collapse", "fell": &"windmill", "lines": ["The windmill fell over.", "There goes the bread."]},
	{"topic": &"now", "event": &"collapse", "fell": &"watermill", "lines": ["The water mill is gone.", "The river looks pleased."]},
	{"topic": &"now", "event": &"collapse", "fell": &"cathedral", "lines": ["The Temple came down.", "Was anybody praying?", "They are now."]},
	{"topic": &"now", "event": &"collapse", "fell": &"bell_tower", "lines": ["The bell tower fell.", "Who will warn us now?", "It just did."]},
	{"topic": &"now", "event": &"collapse", "fell": &"house", "lines": ["There was a house there.", "They owed me a ladder.", "Take the nails."]},
	{"topic": &"now", "event": &"collapse", "fell": &"market", "lines": ["That stall is flat.", "Then everything is half price."]},
	{"topic": &"now", "event": &"collapse", "fell": &"dock", "lines": ["The dock is in the water.", "It was always close to it."]},
	{"topic": &"now", "event": &"collapse", "fell": &"barracks", "lines": ["The barracks fell.", "Who guards us now?", "Who guarded us before?"]},
	{"topic": &"now", "event": &"collapse", "fell": &"bridge", "lines": ["The bridge is gone.", "I owe money on the other side.", "Lucky you."]},
	{"topic": &"now", "event": &"collapse", "fell": &"tower", "lines": ["That tower stood a hundred years.", "And then it stopped."]},
	{"topic": &"now", "event": &"collapse", "fell": &"farm", "lines": ["That was a good farm.", "And the cows?", "They won't talk about it."]},
	{"topic": &"now", "event": &"collapse", "fell": &"citadel", "lines": ["A piece of the Citadel fell.", "The piece with the tax books?"]},
	# --- How strange it is: an uneasy town doubts, a town that knows says it ------------------------------------------------------
	{"topic": &"strange", "state": &"uneasy", "lines": ["My mother says a god is angry.", "Your mother says that about soup."]},
	{"topic": &"strange", "state": &"uneasy", "lines": ["The cat won't leave the cellar.", "Is there room for us?"]},
	{"topic": &"strange", "state": &"uneasy", "lines": ["Something is watching us.", "It must be bored by now."]},
	{"topic": &"strange", "state": &"uneasy", "lines": ["This doesn't feel right.", "Nothing feels right before supper."]},
	{"topic": &"strange", "state": &"known", "lines": ["It's a god. It has to be.", "Which one?", "Does it matter?"]},
	{"topic": &"strange", "state": &"known", "lines": ["What does it want from us?", "What does anyone want from us?", "Money."]},
	{"topic": &"strange", "state": &"known", "lines": ["I'm not afraid of a god.", "Say it louder.", "No."]},
	{"topic": &"strange", "state": &"known", "lines": ["Should we kneel?", "My knees are bad.", "Then kneel slowly."]},
	# --- Past nights: each mission, won by the god and lost by the god ------------------------------------------------------------
	{"topic": &"past", "mission": "warning", "won": true, "lines": ["A star fell over the gate.", "What did the watchman say?", "Less than he wanted to."]},
	{"topic": &"past", "mission": "warning", "won": false, "lines": ["The watchman saw a star fall.", "Did he tell anyone?", "Twice."]},
	{"topic": &"past", "mission": "tax_collector", "won": true, "lines": ["The tax man had bad luck.", "Good. Who do we pay now?"]},
	{"topic": &"past", "mission": "tax_collector", "won": true, "lines": ["The taxes never got there.", "Good. Do we pay again?"]},
	{"topic": &"past", "mission": "tax_collector", "won": false, "lines": ["The collector got through.", "Then hide the good spoons."]},
	{"topic": &"past", "mission": "spoiled_harvest", "won": true, "lines": ["The grain went bad all at once.", "All of it?", "The mice are fine."]},
	{"topic": &"past", "mission": "spoiled_harvest", "won": false, "lines": ["The Citadel has our grain now.", "They'll guard it well.", "With their teeth."]},
	{"topic": &"past", "mission": "lost_lamb", "won": true, "lines": ["The Temple lost someone.", "Lost them where?", "If it knew, they'd be found."]},
	{"topic": &"past", "mission": "lost_lamb", "won": false, "lines": ["Did the runaway get far?", "Nobody does."]},
	{"topic": &"past", "mission": "first_prayers", "won": true, "lines": ["The beggars are humming.", "A Temple song?", "Not one I know."]},
	{"topic": &"past", "mission": "first_prayers", "won": false, "lines": ["The poor wanted to pray alone.", "And?", "They got guards."]},
	{"topic": &"past", "mission": "three_omens", "won": true, "lines": ["Three signs in one day.", "I saw four.", "You drink."]},
	{"topic": &"past", "mission": "three_omens", "won": false, "lines": ["The priest says it was weather.", "He said it very loudly."]},
	{"topic": &"past", "mission": "feud", "won": true, "lines": ["The watch fought the wardens.", "Who won?", "The man who sells bandages."]},
	{"topic": &"past", "mission": "feud", "won": false, "lines": ["The districts made peace.", "Peace at last.", "Give it a week."]},
	{"topic": &"past", "mission": "mask", "won": true, "lines": ["The Temple is missing two people.", "Did it look behind the altar?"]},
	{"topic": &"past", "mission": "mask", "won": false, "lines": ["Somebody told the Temple.", "Told it what?", "Everything. Even about your soup."]},
	{"topic": &"past", "mission": "usurper", "won": true, "lines": ["They made Oren captain.", "Was he the best man?", "He was the last one."]},
	{"topic": &"past", "mission": "usurper", "won": false, "lines": ["Did Oren get the command?", "No. And don't ask him."]},
	{"topic": &"past", "mission": "trial", "won": true, "lines": ["The trial fell apart.", "Was she innocent?", "Nobody got that far."]},
	{"topic": &"past", "mission": "trial", "won": false, "lines": ["Nobody talks about Hesta.", "Then why do you?"]},
	{"topic": &"past", "mission": "miras_house", "won": true, "lines": ["People smile on Mira's street.", "Who smiles on that street?", "That's what I said."]},
	{"topic": &"past", "mission": "miras_house", "won": false, "lines": ["The Temple asked about Mira.", "What did you say?", "Which Mira?"]},
	{"topic": &"past", "mission": "broken_lanterns", "won": true, "lines": ["All six shrines went dark.", "Who pays for the new oil?", "Guess."]},
	{"topic": &"past", "mission": "broken_lanterns", "won": false, "lines": ["They kept the shrines burning.", "Good. I hate the dark."]},
	{"topic": &"past", "mission": "bell_ringers", "won": true, "lines": ["The wall posts sent runners.", "With what news?", "They never got to that."]},
	{"topic": &"past", "mission": "bell_ringers", "won": false, "lines": ["A ringer got through.", "With good news?", "Good news never runs."]},
	{"topic": &"past", "mission": "market_panic", "won": true, "lines": ["I lost a shoe at the fair.", "Everyone lost a shoe at the fair."]},
	{"topic": &"past", "mission": "market_panic", "won": false, "lines": ["They held the fair to the end.", "I paid too much.", "Then it was a good fair."]},
	{"topic": &"past", "mission": "informer", "won": true, "lines": ["That quiet man is gone.", "Which quiet man?", "See how quiet?"]},
	{"topic": &"past", "mission": "informer", "won": false, "lines": ["Somebody gave the Temple names.", "Whose names?", "I didn't stay to hear."]},
	{"topic": &"past", "mission": "hide_faithful", "won": true, "lines": ["They searched my house.", "And what did they find?", "My good cheese."]},
	{"topic": &"past", "mission": "hide_faithful", "won": false, "lines": ["They came to search the houses.", "Did they take anyone?", "Nobody asks that."]},
	{"topic": &"past", "mission": "silence_witness", "won": true, "lines": ["Someone saw something, they say.", "Saw what?", "They stopped saying."]},
	{"topic": &"past", "mission": "silence_witness", "won": false, "lines": ["The Temple knows something.", "That would be new."]},
	{"topic": &"past", "mission": "crusade", "won": true, "lines": ["The knights went home.", "All of them?", "The ones who could walk."]},
	{"topic": &"past", "mission": "crusade", "won": false, "lines": ["The knights say we are saved.", "From what?", "They'll tell us."]},
	# Past nights: what was seen, whatever the mission. The town is whole again, so these speak of new roofs and new neighbours.
	{"topic": &"past", "look": &"lightning", "lines": ["That lightning, the other day.", "It came down like it knew us."]},
	{"topic": &"past", "look": &"fire", "lines": ["My coat still smells of smoke.", "Mine too.", "That is my coat."]},
	{"topic": &"past", "look": &"storm", "lines": ["That wind took my hat.", "I have a hat to sell you."]},
	{"topic": &"past", "look": &"flood", "lines": ["I found a fish in my cellar.", "Did you eat it?", "We don't talk about it."]},
	{"topic": &"past", "look": &"quake", "lines": ["Remember when the ground moved?", "My wife moved too.", "Where to?", "Her mother's."]},
	{"topic": &"past", "look": &"miasma", "lines": ["That bad air, the other day.", "What did you do?", "Breathed less."]},
	{"topic": &"past", "dead": &"many", "lines": ["Who lives in that house now?", "People who haven't heard."]},
	{"topic": &"past", "dead": &"many", "lines": ["I like the new neighbours.", "Learn their names slowly."]},
	{"topic": &"past", "dead": &"few", "lines": ["Nice funeral.", "Did you know them?", "I knew the soup."]},
	{"topic": &"past", "fell": &"tavern", "lines": ["They built the tavern again.", "They always start with the tavern."]},
	{"topic": &"past", "fell": &"house", "lines": ["New walls, new neighbours.", "What are they like?", "Trusting."]},
	{"topic": &"past", "fell": &"cathedral", "lines": ["They built the Temple up again.", "Just like before?", "With a thicker roof."]},
	{"topic": &"past", "fell": [&"windmill", &"watermill"], "lines": ["They mended the mill.", "Same flour?", "More sand."]},
	{"topic": &"past", "fell": &"smithy", "lines": ["They gave the smith a new roof.", "An iron one?", "He isn't that rich."]},
	{"topic": &"past", "bell": true, "lines": ["Did you sleep through that bell?", "I prayed through it."]},
	{"topic": &"past", "known": true, "lines": ["They say it was a god, that time.", "Which time?", "Pick one."]},
	{"topic": &"past", "known": true, "lines": ["Do you think it will forget us?", "It knows the way."]},
	{"topic": &"past", "lines": ["Nothing happened, they say.", "They always say that."]},
	{"topic": &"past", "lines": ["Where were you, that time?", "Under the bed.", "I know. I was there first."]},
	{"topic": &"past", "lines": ["I tell my children it was nothing.", "Do they believe you?", "Do you?"]},
	# --- A crusade marches on this town -------------------------------------------------------------------------------------------
	{"topic": &"coming", "lines": ["Knights are coming. Hundreds.", "To save us?", "From us, I think."]},
	{"topic": &"coming", "lines": ["The knights will need beds.", "They can have mine. And its fleas."]},
	{"topic": &"coming", "lines": ["Do we cheer for the knights?", "Cheer for whoever wins."]},
	{"topic": &"coming", "lines": ["Crusaders eat a lot.", "Then hide the pigs."]},
	{"topic": &"coming", "lines": ["They fight for us, you know.", "Did you ask them to?"]},
	{"topic": &"coming", "lines": ["My cousin joined the knights.", "Is he brave?", "He's hungry."]},
	{"topic": &"coming", "lines": ["Will the knights knock?", "Yes. With a tree."]},
	{"topic": &"coming", "lines": ["Is the gate strong enough?", "For the wind, yes."]},
	# --- The night's own business: only what the whole town knows, never what the god wants ----------------------------------------
	{"topic": &"tonight", "mission": "warning", "lines": ["Why do watchmen look up?", "It's cheaper than the tavern."]},
	{"topic": &"tonight", "mission": "warning", "lines": ["If the bell rings, run home.", "And if it doesn't?", "Walk home."]},
	{"topic": &"tonight", "mission": "tax_collector", "light": &"night", "lines": ["He comes tonight.", "I have nothing left.", "He takes that too."]},
	{"topic": &"tonight", "mission": "tax_collector", "light": &"day", "lines": ["He comes today.", "I have nothing left.", "He takes that too."]},
	{"topic": &"tonight", "mission": "tax_collector", "lines": ["They sent more than one collector.", "One to count, the rest to carry."]},
	{"topic": &"tonight", "mission": "spoiled_harvest", "lines": ["The Citadel takes the grain.", "All of it?", "They leave us the sacks."]},
	{"topic": &"tonight", "mission": "spoiled_harvest", "lines": ["Count the carts going up.", "Why?", "I like to know what I lost."]},
	{"topic": &"tonight", "mission": "lost_lamb", "lines": ["Someone ran from the Temple.", "Did they say why?", "They ran. That's why."]},
	{"topic": &"tonight", "mission": "lost_lamb", "lines": ["The Temple looks in every doorway.", "Hand them a broom."]},
	{"topic": &"tonight", "mission": "first_prayers", "lines": ["The Temple's men are out again.", "Did we forget a holy day?"]},
	{"topic": &"tonight", "mission": "first_prayers", "lines": ["The poor pray a lot lately.", "For supper, mostly."]},
	{"topic": &"tonight", "mission": "three_omens", "lines": ["Come and hear the priest.", "Which one? They are everywhere."]},
	{"topic": &"tonight", "mission": "three_omens", "lines": ["The sermon is about the weather.", "Is he for it or against it?"]},
	{"topic": &"tonight", "mission": "three_omens", "light": &"day", "lines": ["Three sermons today.", "I can sleep through three."]},
	{"topic": &"tonight", "mission": "feud", "lines": ["The watch won't greet the wardens.", "They never had much to say."]},
	{"topic": &"tonight", "mission": "feud", "lines": ["They sign the Concord soon.", "Who brings the ink?", "Both sides. Two bottles."]},
	{"topic": &"tonight", "mission": "mask", "lines": ["Careful what you say.", "Why?", "That's how it starts."]},
	{"topic": &"tonight", "mission": "mask", "lines": ["Everybody is so polite here.", "I know. It's awful."]},
	{"topic": &"tonight", "mission": "usurper", "lines": ["The Citadel votes on a captain.", "Do we vote too?", "We watch."]},
	{"topic": &"tonight", "mission": "usurper", "lines": ["Who will command us next?", "The one who shouts more."]},
	{"topic": &"tonight", "mission": "trial", "lines": ["Did she do it?", "There's a trial. Someone did."]},
	{"topic": &"tonight", "mission": "trial", "lines": ["They want a platform in the square.", "For a play?", "For a verdict."]},
	{"topic": &"tonight", "mission": "trial", "light": &"night", "lines": ["The trial is tonight.", "Bring a chair."]},
	{"topic": &"tonight", "mission": "trial", "light": &"day", "lines": ["The trial is today.", "Bring a chair."]},
	{"topic": &"tonight", "mission": "miras_house", "lines": ["Mira's house was shut for years.", "Would you open it?"]},
	{"topic": &"tonight", "mission": "miras_house", "lines": ["I still miss Mira.", "Miss her more quietly."]},
	{"topic": &"tonight", "mission": "broken_lanterns", "lines": ["Why so many shrines?", "For the light.", "What are they afraid of?"]},
	{"topic": &"tonight", "mission": "broken_lanterns", "lines": ["That's holy oil in the shrines.", "It smells like lamp oil.", "Holy lamp oil."]},
	{"topic": &"tonight", "mission": "broken_lanterns", "light": &"night", "lines": ["The Vigil walks all night.", "Somebody has to keep warm."]},
	{"topic": &"tonight", "mission": "bell_ringers", "lines": ["Why put men on the wall?", "To look at us.", "From up there?"]},
	{"topic": &"tonight", "mission": "bell_ringers", "lines": ["The bell scares my goat.", "Everything scares your goat."]},
	{"topic": &"tonight", "mission": "market_panic", "lines": ["Are you going to the fair?", "I have two coins.", "Then go and look."]},
	{"topic": &"tonight", "mission": "market_panic", "lines": ["Wardens at the fair again.", "To stop thieves?", "To stop dancing."]},
	{"topic": &"tonight", "mission": "informer", "lines": ["People talk too much here.", "Who does?", "I can't say."]},
	{"topic": &"tonight", "mission": "informer", "lines": ["Close the shutters.", "There's nobody there.", "There's always somebody."]},
	{"topic": &"tonight", "mission": "hide_faithful", "lines": ["They search house by house.", "What for?", "They'll know when they find it."]},
	{"topic": &"tonight", "mission": "hide_faithful", "lines": ["Did you clean the house?", "For guests?", "For inquisitors."]},
	{"topic": &"tonight", "mission": "silence_witness", "lines": ["Somebody saw something.", "I saw nothing. Twice."]},
	{"topic": &"tonight", "mission": "silence_witness", "lines": ["What did you see?", "Nothing.", "Keep seeing it."]},
	# The night's business, for every mission.
	{"topic": &"tonight", "light": &"night", "quiet": true, "lines": ["Quiet night.", "Don't say that."]},
	{"topic": &"tonight", "light": &"day", "quiet": true, "lines": ["Quiet day.", "Don't say that."]},
	{"topic": &"tonight", "light": &"day", "quiet": true, "lines": ["Nice day.", "So far."]},
	{"topic": &"tonight", "light": &"night", "lines": ["Do you have candles?", "One.", "Then talk fast."]},
	{"topic": &"tonight", "light": &"night", "lines": ["Early to bed. Bar the door.", "And the window?", "And the window."]},
	{"topic": &"tonight", "light": &"night", "lines": ["It's late.", "It's been late for years."]},
	{"topic": &"tonight", "lines": ["Did you lock the door?", "Twice.", "It has one lock."]},
	{"topic": &"tonight", "lines": ["Where are you going?", "Home. Before it starts again."]},
	{"topic": &"tonight", "lines": ["The watch walked by twice.", "Are we safe or suspected?"]},
	{"topic": &"tonight", "quiet": true, "lines": ["I don't like this quiet.", "Then sing.", "I like it better now."]},
	{"topic": &"tonight", "lines": ["Stay for supper.", "What is it?", "Does it matter?", "No."]},
	# --- Faith: one of the group is a believer --------------------------------------------------------------------------------------
	{"topic": &"faith", "lines": ["I asked, and it answered.", "What did it say?", "It doesn't say. It does."]},
	{"topic": &"faith", "lines": ["Do you still light a candle?", "A small one. In the cellar."]},
	{"topic": &"faith", "lines": ["Do you pray at the Temple?", "With my mouth, yes."]},
	{"topic": &"faith", "lines": ["Does it hear us?", "It hears. It doesn't always agree."]},
	{"topic": &"faith", "lines": ["I left it some bread.", "Did it eat?", "Something did."]},
	{"topic": &"faith", "lines": ["What did you ask for?", "Rain.", "Next time, say how much."]},
	{"topic": &"faith", "lines": ["Is it a kind god?", "It's a near one."]},
	{"topic": &"faith", "lines": ["I'm not afraid any more.", "You're shaking.", "That's something else."]},
	{"topic": &"faith", "lines": ["Don't say its name here.", "I don't know its name.", "Good."]},
	{"topic": &"faith", "lines": ["My neighbour believes too.", "How do you know?", "He looks up a lot."]},
	# --- Daily life, by trade: the one with the trade is person 0 ---------------------------------------------------------------------
	{"topic": &"daily", "role": CitizenProfile.Role.RESIDENT, "lines": ["My roof leaks.", "Everyone's roof leaks.", "Mine leaks on me."]},
	{"topic": &"daily", "role": CitizenProfile.Role.RESIDENT, "lines": ["The neighbours are loud.", "You are the neighbours."]},
	{"topic": &"daily", "role": CitizenProfile.Role.MERCHANT, "lines": ["Business is terrible.", "You said that last year.", "I was right last year."]},
	{"topic": &"daily", "role": CitizenProfile.Role.MERCHANT, "lines": ["That's my last price.", "You said that before.", "It was true before."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CRAFT, "lines": ["I made my own chair.", "Is that why you stand?"]},
	{"topic": &"daily", "role": CitizenProfile.Role.CRAFT, "lines": ["Who broke this?", "It was old.", "I sold it to you new."]},
	{"topic": &"daily", "role": CitizenProfile.Role.LABORER, "lines": ["My back hurts.", "Lift with your legs.", "They hurt too."]},
	{"topic": &"daily", "role": CitizenProfile.Role.LABORER, "lines": ["One sack isn't heavy.", "And the second?", "The second is a mule's job."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CLERGY, "lines": ["You missed the sermon.", "I heard it from here."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CLERGY, "lines": ["Repent, my friend.", "Of what?", "I have a list."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CAREGIVER, "lines": ["Drink this. It helps.", "What's in it?", "It helps."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CAREGIVER, "lines": ["How is your cough?", "Gone.", "And the other one?"]},
	{"topic": &"daily", "role": CitizenProfile.Role.FARMER, "lines": ["Too dry for barley.", "And last year?", "Too wet for barley."]},
	{"topic": &"daily", "role": CitizenProfile.Role.FARMER, "lines": ["My cow looks at me strangely.", "You do eat her friends."]},
	{"topic": &"daily", "role": CitizenProfile.Role.BAKER, "by": [1, 0], "lines": ["Bread's smaller.", "The price isn't."]},
	{"topic": &"daily", "role": CitizenProfile.Role.BAKER, "by": [1, 0], "lines": ["There's sand in this loaf.", "That's for the teeth."]},
	{"topic": &"daily", "role": CitizenProfile.Role.WASHER, "lines": ["Ash on the sheets again.", "Call them grey."]},
	{"topic": &"daily", "role": CitizenProfile.Role.WASHER, "lines": ["This stain won't come out.", "Wine?", "I don't ask."]},
	{"topic": &"daily", "role": CitizenProfile.Role.DOCKWORKER, "lines": ["The fish are bigger this year.", "What do they eat?", "Better than us."]},
	{"topic": &"daily", "role": CitizenProfile.Role.DOCKWORKER, "lines": ["The boat is late.", "It sank in spring.", "That explains it."]},
	{"topic": &"daily", "role": CitizenProfile.Role.MONK, "lines": ["I gave up talking for a year.", "When does it start?"]},
	{"topic": &"daily", "role": CitizenProfile.Role.MONK, "lines": ["This beer is for the sick.", "I feel sick."]},
	{"topic": &"daily", "role": CitizenProfile.Role.BEGGAR, "lines": ["A coin for an honest soul?", "Where?"]},
	{"topic": &"daily", "role": CitizenProfile.Role.BEGGAR, "lines": ["I had a house once.", "What happened?", "Weather."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Why is everybody whispering?", "Eat your bread."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Are there monsters?", "No. Only taxes."]},
	{"topic": &"daily", "role": CitizenProfile.Role.BELLKEEPER, "lines": ["I'm deaf on this side.", "From the bell?", "What?"]},
	{"topic": &"daily", "role": CitizenProfile.Role.WATCHMAN, "lines": ["Move along.", "I live here.", "Then move along home."]},
	{"topic": &"daily", "role": CitizenProfile.Role.MAYOR, "lines": ["We are doing all we can.", "What are you doing?", "All we can."]},
	{"topic": &"daily", "role": CitizenProfile.Role.NOBLE, "lines": ["Do you know who I am?", "Someone with clean shoes."]},
	{"topic": &"daily", "role": CitizenProfile.Role.ENGINEER, "lines": ["This wall will stand forever.", "You said that about the last one."]},
	# Daily life, one voice: somebody alone.
	{"topic": &"daily", "solo": true, "role": CitizenProfile.Role.BAKER, "light": &"day", "lines": ["Hot bread! Yesterday's price!"]},
	{"topic": &"daily", "solo": true, "role": CitizenProfile.Role.BAKER, "light": &"day", "lines": ["Fresh bread! Fresher than me!"]},
	{"topic": &"daily", "solo": true, "role": CitizenProfile.Role.MERCHANT, "light": &"day", "lines": ["Two for one! One is good!"]},
	{"topic": &"daily", "solo": true, "role": CitizenProfile.Role.MERCHANT, "light": &"day", "lines": ["No money back! Ask the last one!"]},
	{"topic": &"daily", "solo": true, "role": CitizenProfile.Role.CLERGY, "lines": ["Forgive them. Most of them."]},
	{"topic": &"daily", "solo": true, "lines": ["I locked it. I'm sure I locked it."]},
	{"topic": &"daily", "solo": true, "lines": ["Now, where was I going?"]},
	{"topic": &"daily", "solo": true, "lines": ["It's only a noise. Only a noise."]},
	{"topic": &"daily", "solo": true, "lines": ["Don't look up. Don't look up."]},
	{"topic": &"daily", "solo": true, "lines": ["One more errand. Then home."]},
	{"topic": &"daily", "solo": true, "lines": ["My feet know the way home."]},
	{"topic": &"daily", "solo": true, "lines": ["Was that stone always there?"]},
	{"topic": &"daily", "solo": true, "lines": ["I'm not talking to myself."]},
	{"topic": &"daily", "solo": true, "lines": ["If I stand still, I'm not here."]},
	{"topic": &"daily", "solo": true, "lines": ["Bread, candles, rope. Not the rope."]},
	{"topic": &"daily", "solo": true, "lines": ["Someone owes me money. But who?"]},
	{"topic": &"daily", "solo": true, "lines": ["I'd leave, but I paid the rent."]},
	# Daily life, anybody.
	{"topic": &"daily", "lines": ["Strange weather.", "At least it's weather."]},
	{"topic": &"daily", "lines": ["How is the family?", "Hungry.", "Still?", "Again."]},
	{"topic": &"daily", "lines": ["You look tired.", "This is my good face."]},
	{"topic": &"daily", "lines": ["I'm saving for a horse.", "How much do you have?", "One leg."]},
	{"topic": &"daily", "lines": ["Is the soup good?", "It's warm.", "I asked if it's good.", "I know."]},
	{"topic": &"daily", "lines": ["I found a coin.", "That's mine.", "It's a button.", "Still mine."]},
	{"topic": &"daily", "lines": ["My knee says rain.", "And the other one?", "They don't talk."]},
	{"topic": &"daily", "lines": ["You owe me three coins.", "I owe everyone three coins."]},
	{"topic": &"daily", "lines": ["I dreamed about a pig.", "Was it a good dream?", "It was my uncle."]},
	{"topic": &"daily", "lines": ["The rats have moved out.", "That's good.", "Is it?"]},
	{"topic": &"daily", "lines": ["They raised the rent.", "For that room?", "It has a door now."]},
	{"topic": &"daily", "lines": ["Is that a new hat?", "It's an old bucket.", "It suits you."]},
	{"topic": &"daily", "lines": ["When I was young, we had less.", "Less what?", "Less of you."]},
	{"topic": &"daily", "lines": ["My brother wants to be a knight.", "Can he fight?", "He can fall."]},
	{"topic": &"daily", "lines": ["Did you sell the donkey?", "He came back.", "With the money?"]},
	{"topic": &"daily", "lines": ["My wife wants to move.", "Where to?", "She won't tell me."]},
	{"topic": &"daily", "by": [0, 1, 2], "lines": ["Who's paying?", "Not me.", "I only came to stand here."]},
	{"topic": &"daily", "by": [0, 1, 2], "lines": ["We should do something.", "About what?", "I vote we don't."]},
	# --- A child and a grown-up: the child is speaker 0 -------------------------------------------------------------------------
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Can I stay up?", "Until when?", "Until something happens."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["I counted all the cats.", "How many?", "One. He moves a lot."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["I'll be a knight one day.", "Eat your soup first."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["I can hold my breath forever.", "Show me. Quietly."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Why do you lock the door?", "So the house stays in."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["My tooth fell out.", "Which one?", "The loud one."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Tell me a story.", "You live in one."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Is the priest ever wrong?", "Not out loud."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["What is a tax?", "A game. We always lose."]},
	{"topic": &"daily", "role": CitizenProfile.Role.CHILD, "lines": ["Are we rich?", "We have each other.", "So, no."]},
	{"topic": &"tonight", "role": CitizenProfile.Role.CHILD, "light": &"night", "lines": ["Does the moon see us?", "It has better things to do."]},
	{"topic": &"tonight", "role": CitizenProfile.Role.CHILD, "light": &"night", "lines": ["Why must I go to bed?", "Because I want to."]},
	{"topic": &"strange", "role": CitizenProfile.Role.CHILD, "by": [1, 0], "lines": ["Who are you waving at?", "The one up there."]},
	{"topic": &"now", "role": CitizenProfile.Role.CHILD, "event": &"cast", "look": [&"lightning", &"storm"], "lines": ["Is the sky allowed to do that?", "Nobody asked it."]},
	{"topic": &"coming", "role": CitizenProfile.Role.CHILD, "lines": ["Will I see the horses?", "From the cellar, yes."]},
	{"topic": &"past", "role": CitizenProfile.Role.CHILD, "look": &"flood", "lines": ["When is the next flood?", "Why?", "I made a boat."]},
]

## One short shout, by the look of the danger ("collapse" for a falling roof, "fall" for what has none); "any" serves every one.
const SHOUTS := {
	&"fire": ["Fire!"],
	&"lightning": ["Lightning!"],
	&"storm": ["The wind!"],
	&"flood": ["The water!"],
	&"quake": ["The ground!"],
	&"miasma": ["Don't breathe!"],
	&"collapse": ["The roof!"],
	&"fall": ["Look out!", "Get back!"],
	&"any": ["Run!", "Get inside!"],
}


## Whether `row` may be said under `facts`: every need it names is met (a fact that is missing never is), it is a lone
## line only for a person alone, and there are enough people ("people", two when not given) for its speakers. A child's row
## (is_childs()) is for a group with a child ("child") and every other row for a group without one.
static func fits(row: Dictionary, facts: Dictionary) -> bool:
	if is_childs(row) != bool(facts.get("child", false)):
		return false
	var solo: bool = row.get("solo", false)
	if solo != bool(facts.get("solo", false)):
		return false
	# How many it takes to say it. Asked of many rows at once, so nothing is built for a row without "by".
	var by: Array = row.get("by", [])
	var speakers: int = (1 if solo else 2) if by.is_empty() else int(by.max()) + 1
	if speakers > int(facts.get("people", 2)):
		return false
	for need: String in NEEDS:
		if row.has(need) and not (facts.has(need) and _met(row[need], facts[need])):
			return false
	return true


## Whether `row` is a child's: its role is CHILD, or it is marked "child".
static func is_childs(row: Dictionary) -> bool:
	var role: Variant = row.get("role")
	return row.get("child", false) or (role is int and role == CitizenProfile.Role.CHILD)


## The rows of `topic` that may be said under `facts`, as indexes in `rows`. With `index` (by_topic() of the same rows,
## made once) only that topic's rows are looked at.
static func fitting(topic: StringName, facts: Dictionary, rows: Array = ROWS, index := {}) -> PackedInt32Array:
	var found := PackedInt32Array()
	for i: int in (index.get(topic, PackedInt32Array()) if not index.is_empty() else range(rows.size())):
		if rows[i].topic == topic and fits(rows[i], facts):
			found.append(i)
	return found


## Each topic's rows, as indexes in `rows`.
static func by_topic(rows: Array) -> Dictionary:
	var index := {}
	for i in rows.size():
		var topic: StringName = rows[i].topic
		var of: PackedInt32Array = index.get(topic, PackedInt32Array())
		of.append(i)
		index[topic] = of
	return index


## What somebody shouts at a danger of this `look`: its own words or anybody's, picked by the caller's `roll`.
static func shout(look: StringName, roll: int) -> String:
	var words: Array = SHOUTS.get(look, []) + SHOUTS[&"any"]
	return words[posmod(roll, words.size())]


## A fact that is a list holds the need (the group's roles, a night's looks); a need that is a list holds the fact; of two
## lists, one of the need's is enough.
static func _met(need: Variant, fact: Variant) -> bool:
	if fact is Array and need is Array:
		return (need as Array).any(func(one: Variant) -> bool: return one in (fact as Array))
	if fact is Array:
		return need in (fact as Array)
	if need is Array:
		return fact in (need as Array)
	return need == fact
