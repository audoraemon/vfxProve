class_name FeudScenes
extends RefCounted
## The words the people of The Feud say, and nothing else (Mission Talk). The Town Watch and the Temple's wardens walk the streets side by side
## and cannot stand each other; two captains try to keep the peace until it is signed. How a row is written: SceneText. Every line must be true
## when it is said, gives no hint and no secret, and is at most 42 letters long: a man hurt may be dead, gone, ill or only asleep, so nobody
## says "killed". The moments are FeudDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The truce: a patrol of both sides ------------------------------------------------------------------------------------------
	{"when": &"truce", "kind": &"stage", "say": [[&"watch", "You walk too close."], [&"warden", "Halcyon wants us close."], [&"watch", "Halcyon never smelled you."]]},
	{"when": &"truce", "kind": &"stage", "say": [[&"warden", "Do you even pray?"], [&"watch", "On pay day."]]},
	{"when": &"truce", "kind": &"stage", "say": [[&"watch", "Do you ever stop preaching?"], [&"warden", "When people start listening."]]},
	{"when": &"truce", "kind": &"stage", "set": &"step", "say": [[&"warden", "Left foot first. As agreed."], [&"watch", "We never agreed on feet."]]},
	{"when": &"truce", "kind": &"stage", "set": &"step", "say": [[&"watch", "You breathe very loud."], [&"warden", "I breathe for Halcyon."]]},
	{"when": &"truce", "kind": &"stage", "set": &"step", "say": [[&"warden", "We walk in front next time."], [&"watch", "You walk in front of nobody."]]},
	{"when": &"truce", "kind": &"stage", "set": &"street", "say": [[&"bystander", "Are they friends now?"], [&"watch", "No."], [&"warden", "Yes."]]},
	{"when": &"truce", "kind": &"stage", "set": &"street", "say": [[&"watch", "I say good day. You say repent."], [&"warden", "Both are good advice."]]},
	{"when": &"truce", "kind": &"stage", "set": &"signing", "say": [[&"watch", "If they sign it, then it's forever."], [&"warden", "Forever is long."], [&"watch", "With you it is."]]},
	{"when": &"truce", "kind": &"stage", "set": &"signing", "say": [[&"warden", "They told me to smile at you."], [&"watch", "Is that a smile?"], [&"warden", "It is my best one."]]},

	{"when": &"hall", "kind": &"stage", "say": [[&"captain", "One paper, and my men sleep again."], [&"abbot", "Mine never sleep. They pray."], [&"captain", "That's what I said."]]},
	{"when": &"hall", "kind": &"stage", "not": [&"brawl"], "say": [[&"abbot", "Your watch has cleaner boots."], [&"captain", "Your wardens have cleaner hands."], [&"abbot", "Peace, then?"], [&"captain", "Peace."]]},
	{"when": &"hall", "kind": &"stage", "set": &"pen", "say": [[&"captain", "Did you bring a pen?"], [&"abbot", "I thought you had the pen."]]},
	{"when": &"hall", "kind": &"stage", "set": &"pen", "say": [[&"abbot", "Whose name stands first?"], [&"captain", "We could write very small."]]},

	{"when": &"signing_soon", "kind": &"stage", "say": [[&"captain", "It's nearly time."], [&"abbot", "I never thought we'd get here."], [&"captain", "Don't say that yet."]]},
	{"when": &"signing_soon", "kind": &"stage", "say": [[&"abbot", "Shall I read it out first?"], [&"captain", "Please don't."]]},
	{"when": &"waiting", "kind": &"react", "say": [[&"captain", "Where is the Temple's captain?"], [&"bystander", "Not here, Captain."]]},
	{"when": &"waiting", "kind": &"react", "say": [[&"abbot", "The Watch takes its time with peace."]]},

	# --- Something happened to one of them ----------------------------------------------------------------------------------------------
	{"when": &"blame", "kind": &"react", "not": [&"was_after_blame"], "say": [[&"accuser", "That was you! I saw you!", {"pose": &"point"}], [&"blamed", "I never touched him!"]]},
	{"when": &"blame", "kind": &"react", "not": [&"was_after_blame"], "say": [[&"accuser", "You stood right next to him!", {"pose": &"point"}], [&"blamed", "So did you!"]]},
	{"when": &"blame", "kind": &"react", "not": [&"was_after_blame"], "say": [[&"accuser", "What did you do to him?!", {"pose": &"point"}], [&"blamed", "Nothing! I swear it!"]]},
	{"when": &"again_blame", "kind": &"react", "say": [[&"accuser", "Again! It happened again!", {"pose": &"point"}], [&"blamed", "It wasn't us!"]]},
	{"when": &"again_blame", "kind": &"react", "say": [[&"accuser", "That's enough of your truce!", {"pose": &"point"}]]},

	{"when": &"grudge", "kind": &"react", "say": [[&"angrywatch", "I counted. You owe us one."], [&"angrywarden", "We owe you nothing."]]},
	{"when": &"grudge", "kind": &"react", "say": [[&"angrywarden", "Say that to my face."], [&"angrywatch", "I'm looking for it."]]},
	{"when": &"grudge", "kind": &"stage", "set": &"walk", "say": [[&"angrywatch", "Keep your hands where I see them."], [&"angrywarden", "They're folded in prayer."], [&"angrywatch", "That's what worries me."]]},
	{"when": &"grudge", "kind": &"stage", "set": &"walk", "say": [[&"angrywarden", "My brother warned me about you."], [&"angrywatch", "Your brother was right."]]},
	{"when": &"grudge", "kind": &"stage", "set": &"street", "say": [[&"bystander", "They used to say good morning.", {"mood": &"worry"}], [&"angrywatch", "Move along."]]},

	{"when": &"fight", "kind": &"react", "say": [[&"bystander", "The patrol is fighting itself!", {"mood": &"fear"}]]},
	{"when": &"shame", "kind": &"react", "say": [[&"watch", "Look at that. Brave as a hen."]]},

	# --- The captains go to calm it --------------------------------------------------------------------------------------------------------
	{"when": &"errand", "kind": &"react", "say": [[&"captain", "Come. Before somebody swings."], [&"abbot", "Yours started it."], [&"captain", "Walk now. Argue later."]]},
	{"when": &"errand", "kind": &"react", "say": [[&"abbot", "Children, all of them."], [&"captain", "Children with fists."]]},
	{"when": &"calming", "kind": &"react", "say": [[&"captain", "Shake hands. That's an order."], [&"angrywatch", "His hand is wet."]]},
	{"when": &"calming", "kind": &"react", "say": [[&"abbot", "Forgive him."], [&"angrywarden", "For what?"], [&"abbot", "For standing there."]]},
	{"when": &"after_calming", "kind": &"react", "not": [&"grudge", &"brawl"], "say": [[&"captain", "There. Was that so hard?"], [&"abbot", "Don't make it worse."]]},
	{"when": &"after_calming", "kind": &"react", "not": [&"grudge", &"brawl"], "say": [[&"abbot", "Peace again. Thank Halcyon."], [&"captain", "Thank my boots. They did the walking."]]},

	# --- A brawl ------------------------------------------------------------------------------------------------------------------------------
	{"when": &"brawl", "kind": &"react", "say": [[&"bystander", "The Watch and the Temple! Get inside!", {"mood": &"fear"}]]},
	{"when": &"brawl", "kind": &"react", "say": [[&"brawlwatch", "For the Watch!"], [&"brawlwarden", "For the Temple!"], [&"brawlwatch", "For my nose!"]]},
	{"when": &"brawl", "kind": &"react", "say": [[&"brawlwarden", "I waited a year for this!"], [&"brawlwatch", "I waited two!"]]},
	{"when": &"brawl", "kind": &"react", "set": &"captain", "not": [&"won"], "say": [[&"captain", "Stop it! All of you! Stop!", {"mood": &"anger"}]]},
	{"when": &"brawl", "kind": &"react", "set": &"captain", "not": [&"won"], "say": [[&"abbot", "Put that down! It's holy!", {"mood": &"anger"}]]},
	{"when": &"bruised", "kind": &"stage", "say": [[&"brawlwatch", "Don't look at me."], [&"brawlwarden", "I can't. My eye is shut."]]},
	{"when": &"bruised", "kind": &"stage", "say": [[&"brawlwarden", "This is not over."], [&"brawlwatch", "It never was."]]},
	{"when": &"bruised", "kind": &"stage", "set": &"rest", "say": [[&"watch", "Did you hear about the other patrol?"], [&"warden", "Keep walking."]]},
	{"when": &"bruised", "kind": &"stage", "set": &"rest", "say": [[&"captain", "One street. We can still sign."], [&"abbot", "Pray that it stays at one."]]},

	# --- A captain is gone ----------------------------------------------------------------------------------------------------------------------
	{"when": &"captain_lost", "kind": &"react", "say": [[&"abbot", "I can't make peace alone.", {"mood": &"worry"}]]},
	{"when": &"captain_lost", "kind": &"react", "say": [[&"abbot", "He was here a moment ago.", {"mood": &"worry"}]]},
	{"when": &"abbot_lost", "kind": &"react", "say": [[&"captain", "They'll say it was us.", {"mood": &"worry"}]]},
	{"when": &"abbot_lost", "kind": &"react", "say": [[&"captain", "Whose hand do I shake now?", {"mood": &"worry"}]]},
	{"when": &"captain_new", "kind": &"react", "say": [[&"captain", "I'm the captain now. Where do I sign?"]]},
	{"when": &"captain_new", "kind": &"react", "not": [&"brawl"], "say": [[&"captain", "Is it always this quiet?"], [&"abbot", "No."]]},
	{"when": &"abbot_new", "kind": &"react", "say": [[&"abbot", "The Temple sends me. I'll be brief."], [&"captain", "That would be a first."]]},
	{"when": &"abbot_new", "kind": &"react", "say": [[&"abbot", "Nobody told me what it says."], [&"captain", "It says be nice."]]},

	# --- The town around it ---------------------------------------------------------------------------------------------------------------------
	{"when": &"known", "kind": &"react", "say": [[&"warden", "Something is here. Not Halcyon.", {"mood": &"fear"}], [&"watch", "Then stay close, brother.", {"mood": &"fear"}]]},
	{"when": &"known", "kind": &"react", "say": [[&"watch", "That was no warden's work.", {"mood": &"worry"}], [&"warden", "Nor the Watch's. Walk faster.", {"mood": &"worry"}]]},
	{"when": &"tolled", "kind": &"react", "say": [[&"watch", "That's our bell."], [&"warden", "It hangs in our air."]]},
	{"when": &"danger", "kind": &"react", "say": [[&"captain", "Was that one of yours?", {"mood": &"worry"}], [&"abbot", "I was going to ask you.", {"mood": &"worry"}]]},

	# --- After the win -----------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"captain", "So much for our paper."], [&"abbot", "We could frame it."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"abbot", "A year of talks. Gone."], [&"captain", "They were never listening."]]},
	{"when": &"won", "kind": &"stage", "set": &"street", "say": [[&"bystander", "So who keeps the streets now?"], [&"watch", "We do."], [&"warden", "We do."]]},
	{"when": &"won", "kind": &"stage", "set": &"street", "say": [[&"watch", "Walk on the other side."], [&"warden", "Gladly."]]},

	# --- The last line of a lost day ----------------------------------------------------------------------------------------------------------------
	{"when": &"end_concord", "kind": &"last", "say": [[&"captain", "Signed. From now on we stand together."]]},
	{"when": &"end_concord", "kind": &"last", "say": [[&"abbot", "Signed. Halcyon be praised."]]},
	{"when": &"end_concord", "kind": &"last", "say": [[&"witness", "They signed it. Now they agree on us."]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"captain", "Enough. We sign it tomorrow."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "They never signed it. Not yet."]], "anywhere": true},

	# --- Between the moments --------------------------------------------------------------------------------------------------------------------------
	{"when": &"truce", "kind": &"quiet", "say": [[&"watch", "Don't look at him. Just walk."]]},
	{"when": &"truce", "kind": &"quiet", "say": [[&"watch", "My father hated wardens too."]]},
	{"when": &"truce", "kind": &"quiet", "say": [[&"warden", "Patience. Halcyon loves patience."]]},
	{"when": &"truce", "kind": &"quiet", "say": [[&"warden", "He hums. He always hums."]]},
	{"when": &"grudge", "kind": &"quiet", "say": [[&"angrywatch", "One more. Just one more."]]},
	{"when": &"grudge", "kind": &"quiet", "say": [[&"angrywarden", "I forgive him. I forgive him not."]]},
	{"when": &"bruised", "kind": &"quiet", "won": true, "say": [[&"brawlwatch", "My good ear is on that side."]]},
	{"when": &"bruised", "kind": &"quiet", "won": true, "say": [[&"brawlwarden", "I hit a man with a prayer book."]]},
	{"when": &"hall", "kind": &"quiet", "say": [[&"captain", "Smile. The people are looking."]]},
	{"when": &"hall", "kind": &"quiet", "say": [[&"abbot", "I'd rather sign with a fish."]]},
]
