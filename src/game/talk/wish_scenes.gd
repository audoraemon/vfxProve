class_name WishScenes
extends RefCounted
## The words of the wishes' people, and nothing else (Mission Talk): the one who prays, and whoever the wish is about. How a row is written:
## SceneText. The one who prays speaks to the player, and only he or she does so before the town knows of a god. Who prays and who is meant
## are drawn by chance, so a line says "my son" only where the wish's own words do. A wish ends in more than one way (a brother killed, a
## soldier stopped by somebody else): the words for its end are true for each of them. Where a wish can fail only by the death of the one
## who prays, nobody is left to speak, and there is no row.

const ROWS: Array = [
	# --- For every wish here: waiting ---------------------------------------------------------------------------------------------
	{"wish": "any", "when": &"open", "kind": &"quiet", "say": [[&"wisher", "I asked. That's all I can do."]]},
	{"wish": "any", "when": &"open", "kind": &"quiet", "say": [[&"wisher", "I said it twice. In case."]]},
	{"wish": "any", "when": &"open", "kind": &"quiet", "not": [&"known"], "say": [[&"wisher", "Somebody must be listening."]]},
	{"wish": "any", "when": &"open", "kind": &"quiet", "needs": [&"known"], "say": [[&"wisher", "You're real. I knew it."]]},
	{"wish": "any", "when": &"granted", "kind": &"quiet", "say": [[&"wisher", "I won't say a word. I'll just smile."]]},
	{"wish": "any", "when": &"granted", "kind": &"quiet", "say": [[&"wisher", "I didn't think you would come."]]},

	# --- Burn the moneylender's house -----------------------------------------------------------------------------------------------
	{"wish": "moneylender", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He took my house. Burn his."]]},
	{"wish": "moneylender", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He keeps a book with my name in it."], [&"wisher", "Burn the book."]]},
	{"wish": "moneylender", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "His house still stands. So does my debt."]]},
	{"wish": "moneylender", "when": &"granted", "kind": &"react", "say": [[&"wisher", "There goes the book with my name in it."]]},
	{"wish": "moneylender", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I owe him nothing."], [&"wisher", "I owe you."]]},

	# --- Bring down the watchtower ---------------------------------------------------------------------------------------------------
	{"wish": "watchtower", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That tower looks into my window."], [&"wisher", "Bring it down."]]},
	{"wish": "watchtower", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I can't sleep. That tower never does."]]},
	{"wish": "watchtower", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "Still there. Still looking."]]},
	{"wish": "watchtower", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Now look at me. Go on. Look."]]},
	{"wish": "watchtower", "when": &"granted", "kind": &"react", "say": [[&"wisher", "The sky is bigger now."]]},

	# --- Strike down the cruel tax collector ---------------------------------------------------------------------------------------------
	{"wish": "tax_collector", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Our last coin, taken with a smile."], [&"wisher", "Strike the collector down."]]},
	{"wish": "tax_collector", "when": &"open", "kind": &"stage", "say": [[&"wisher", "There's a tax on my father's grave."], [&"wisher", "Please."]]},
	{"wish": "tax_collector", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"collector", "Everybody pays. Even the dead."]]},
	{"wish": "tax_collector", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"collector", "Tears are not money."]]},
	{"wish": "tax_collector", "when": &"open", "kind": &"quiet", "say": [[&"collector", "One for the crown. One for me."]]},
	{"wish": "tax_collector", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "The collector is still counting."]]},
	{"wish": "tax_collector", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I thought I would feel worse."]]},
	{"wish": "tax_collector", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I can breathe. Is that wrong?"]]},
	{"wish": "tax_collector", "when": &"failed", "kind": &"react", "say": [[&"wisher", "Gone. And my money is gone too.", {"mood": &"sorrow"}]]},

	# --- Save my child ----------------------------------------------------------------------------------------------------------------------
	{"wish": "child", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That soldier wants my child. Please."]]},
	{"wish": "child", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They have a list. My child is on it."]]},
	{"wish": "child", "when": &"act", "kind": &"react", "needs": [&"open"], "not": [&"dragged"], "say": [[&"wisher", "He's coming. He's coming!", {"mood": &"fear"}]]},
	{"wish": "child", "when": &"dragged", "kind": &"react", "needs": [&"open"], "say": [[&"child", "Let go of me!", {"mood": &"fear"}], [&"soldier", "Keep walking."]]},
	{"wish": "child", "when": &"half", "kind": &"stage", "needs": [&"open"], "not": [&"act"], "say": [[&"wisher", "I hear boots, and I stop breathing."]]},
	{"wish": "child", "when": &"granted", "kind": &"react", "say": [[&"wisher", "They wanted my child. You said no."]]},
	{"wish": "child", "when": &"granted", "kind": &"react", "needs": [&"was_dragged"], "say": [[&"child", "He held my arm. And then he didn't.", {"mood": &"faith"}]]},
	{"wish": "child", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I prayed. I prayed.", {"mood": &"sorrow"}]]},

	# --- Get my brother out of the town --------------------------------------------------------------------------------------------------------
	{"wish": "brother", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Get my brother out of here. Please."]]},
	{"wish": "brother", "when": &"open", "kind": &"stage", "say": [[&"wisher", "My brother has to leave this town."], [&"wisher", "He won't listen to me."]]},
	{"wish": "brother", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"brother", "I can't stay. I can't leave.", {"mood": &"worry"}]]},
	{"wish": "brother", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"brother", "Everyone tells me to go. Go where?", {"mood": &"worry"}]]},
	{"wish": "brother", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He's still here. Why is he still here?"]]},
	{"wish": "brother", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He's out. He's really out."]]},
	{"wish": "brother", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I'll miss him. Thank you."]]},
	{"wish": "brother", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I only had one brother.", {"mood": &"sorrow"}]]},

	# --- Show me a sign ---------------------------------------------------------------------------------------------------------------------------
	{"wish": "sign", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Show me a sign. A small one."]]},
	{"wish": "sign", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I only want to know I'm not alone."]]},
	{"wish": "sign", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "Maybe I said it wrong."]]},
	{"wish": "sign", "when": &"granted", "kind": &"react", "say": [[&"wisher", "That was for me. That was for me!"]]},
	{"wish": "sign", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I asked. And you answered."]]},

	# --- Keep the bailiff from my door ----------------------------------------------------------------------------------------------------------------
	{"wish": "bailiff", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I have a table and a door left."], [&"wisher", "He wants the door."]]},
	{"wish": "bailiff", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I was born behind that door. Please."]]},
	{"wish": "bailiff", "when": &"open", "kind": &"quiet", "say": [[&"bailiff", "I knock once."]]},
	{"wish": "bailiff", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "He's coming to my door. Please.", {"mood": &"fear"}]]},
	{"wish": "bailiff", "when": &"act", "kind": &"stage", "needs": [&"open"], "set": &"other", "say": [[&"bailiff", "It's nothing personal. It's a door."]]},
	{"wish": "bailiff", "when": &"act", "kind": &"stage", "needs": [&"open"], "set": &"other", "say": [[&"bailiff", "I only take what's written here."]]},
	{"wish": "bailiff", "when": &"half", "kind": &"stage", "needs": [&"open"], "not": [&"act"], "say": [[&"wisher", "Every step behind me could be him."]]},
	{"wish": "bailiff", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He never knocked. I still have a door."]]},
	{"wish": "bailiff", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I'll sleep behind my own door."]]},
	{"wish": "bailiff", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I should have asked you sooner.", {"mood": &"sorrow"}]]},

	# --- Let my neighbours believe ------------------------------------------------------------------------------------------------------------------------
	{"wish": "neighbours", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They laugh at my candle. Show them."]]},
	{"wish": "neighbours", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Let them see what I see."]]},
	{"wish": "neighbours", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"neighbour", "Praying again?"], [&"wisher", "You'll see.", {"pose": &"talk"}],
		[&"neighbour", "That's what worries me."]]},
	{"wish": "neighbours", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"neighbour", "Next door talks to the ceiling."]]},
	{"wish": "neighbours", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "Some of them still laugh at me."]]},
	{"wish": "neighbours", "when": &"granted", "kind": &"react", "say": [[&"wisher", "They saw it. All of them saw it!"]]},
	{"wish": "neighbours", "when": &"granted", "kind": &"react", "say": [[&"neighbour", "I laughed at that candle.", {"mood": &"faith"}],
		[&"neighbour", "I'd like to borrow it.", {"mood": &"faith"}]]},
	{"wish": "neighbours", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I wanted them to see. Not this.", {"mood": &"sorrow"}]]},

	# --- Scare off the bully, but do not hurt him ---------------------------------------------------------------------------------------------------------------
	{"wish": "bully", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Make him afraid. Just once."]]},
	{"wish": "bully", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Don't hurt him."], [&"wisher", "Just let him know how it feels."]]},
	{"wish": "bully", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"bully", "This street is mine.", {"mood": &"anger"}]]},
	{"wish": "bully", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"bully", "What are you looking at?", {"mood": &"anger"}]]},
	{"wish": "bully", "when": &"open", "kind": &"quiet", "say": [[&"bully", "Walk faster.", {"mood": &"anger"}]]},
	{"wish": "bully", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He still walks like he owns us."]]},
	{"wish": "bully", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Did you see his face?"]]},
	{"wish": "bully", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He gets scared too. I never knew."]]},
	{"wish": "bully", "when": &"failed", "kind": &"react", "say": [[&"wisher", "That isn't what I asked for.", {"mood": &"sorrow"}]]},

	# --- Free my son from the press gang ----------------------------------------------------------------------------------------------------------------------------
	{"wish": "pressed", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They want my son for the army."], [&"wisher", "He's all I have."]]},
	{"wish": "pressed", "when": &"open", "kind": &"stage", "say": [[&"wisher", "My son is no soldier. He's my son."]]},
	{"wish": "pressed", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "They're going for him. Please. Now.", {"mood": &"fear"}]]},
	{"wish": "pressed", "when": &"act", "kind": &"stage", "needs": [&"open"], "set": &"other", "say": [[&"son", "I'm no soldier!", {"mood": &"fear"}], [&"soldier", "You are now."]]},
	{"wish": "pressed", "when": &"act", "kind": &"stage", "needs": [&"open"], "set": &"other", "say": [[&"son", "I've never held a sword!", {"mood": &"fear"}],
		[&"soldier", "Nobody has, the first time."]]},
	{"wish": "pressed", "when": &"half", "kind": &"stage", "needs": [&"open"], "not": [&"act"], "say": [[&"wisher", "He hasn't packed. I won't let him pack."]]},
	{"wish": "pressed", "when": &"granted", "kind": &"react", "say": [[&"son", "I'm going home.", {"mood": &"faith"}]]},
	{"wish": "pressed", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I'll set two plates again."]]},
	{"wish": "pressed", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I only asked for him. Only him.", {"mood": &"sorrow"}]]},

	# --- Spare the widow's house: a neighbour of hers prays --------------------------------------------------------------------------------------------------------------
	{"wish": "lamb_shelter", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That house is all the widow has."]]},
	{"wish": "lamb_shelter", "when": &"open", "kind": &"stage", "say": [[&"wisher", "She has four walls. Leave her those."]]},
	{"wish": "lamb_shelter", "when": &"danger", "kind": &"react", "needs": [&"held"], "say": [[&"wisher", "Not her house. Please, not her house.", {"mood": &"fear"}]]},
	{"wish": "lamb_shelter", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "She doesn't know I'm praying for her."]]},
	{"wish": "lamb_shelter", "when": &"failed", "kind": &"react", "say": [[&"wisher", "What do I tell her now?", {"mood": &"sorrow"}]]},
	{"wish": "lamb_shelter", "when": &"granted", "kind": &"last", "say": [[&"wisher", "She still has a home. Thank you."]]},

	# --- Let no soldier die ----------------------------------------------------------------------------------------------------------------------------------------------
	{"wish": "lamb_merciful", "when": &"open", "kind": &"stage", "say": [[&"wisher", "My son serves. Let no soldier die."]]},
	{"wish": "lamb_merciful", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Under every helmet, I see my son."]]},
	{"wish": "lamb_merciful", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "No bad news yet. That's good news."]]},
	{"wish": "lamb_merciful", "when": &"failed", "kind": &"react", "say": [[&"wisher", "Was it my son? Somebody tell me.", {"mood": &"sorrow"}]]},
	{"wish": "lamb_merciful", "when": &"granted", "kind": &"last", "say": [[&"wisher", "They're all alive. He's alive."]]},

	# --- Let the bell stay silent -------------------------------------------------------------------------------------------------------------------------------------------
	{"wish": "unheard_omen", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Let the bell stay silent. Please."]]},
	{"wish": "unheard_omen", "when": &"open", "kind": &"stage", "say": [[&"wisher", "When that bell rings, doors get kicked in."]]},
	{"wish": "unheard_omen", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "No bell. Good. No bell."]]},
	{"wish": "unheard_omen", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Not one ring. Thank you."]]},
	{"wish": "unheard_omen", "when": &"failed", "kind": &"react", "say": [[&"wisher", "That's the bell. I asked for one thing.", {"mood": &"sorrow"}]]},

	# --- Spare the temple where I was wed --------------------------------------------------------------------------------------------------------------------------------------
	{"wish": "sacred_mercy", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Spare the temple. I was wed there."]]},
	{"wish": "sacred_mercy", "when": &"open", "kind": &"stage", "say": [[&"wisher", "We said yes to each other in there."], [&"wisher", "Leave it standing."]]},
	{"wish": "sacred_mercy", "when": &"danger", "kind": &"react", "needs": [&"held"], "say": [[&"wisher", "That was close. Please, not the temple.", {"mood": &"fear"}]]},
	{"wish": "sacred_mercy", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "Every time I look, it's still there."]]},
	{"wish": "sacred_mercy", "when": &"failed", "kind": &"react", "say": [[&"wisher", "We were wed there.", {"mood": &"sorrow"}]]},
	{"wish": "sacred_mercy", "when": &"granted", "kind": &"last", "say": [[&"wisher", "My children can be wed there too."]]},

	# --- Let our street sleep in peace -----------------------------------------------------------------------------------------------------------------------------------------------
	{"wish": "peaceful_streets", "when": &"open", "kind": &"stage", "say": [[&"wisher", "It's a small street. Pass it by."]]},
	{"wish": "peaceful_streets", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Our street never hurt anybody."]]},
	{"wish": "peaceful_streets", "when": &"danger", "kind": &"react", "needs": [&"held"], "say": [[&"wisher", "That was near our street. Please.", {"mood": &"fear"}]]},
	{"wish": "peaceful_streets", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "Our street is still whole. Thank you."]]},
	{"wish": "peaceful_streets", "when": &"failed", "kind": &"react", "say": [[&"wisher", "It was such a quiet street.", {"mood": &"sorrow"}]]},
	{"wish": "peaceful_streets", "when": &"granted", "kind": &"last", "say": [[&"wisher", "You passed us by. Thank you."]]},

	# --- Do it unseen, or they will punish us all --------------------------------------------------------------------------------------------------------------------------------------------
	{"wish": "unseen_famine", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Whatever you do, don't let them see."]]},
	{"wish": "unseen_famine", "when": &"open", "kind": &"stage", "say": [[&"wisher", "If they see you, they punish us."]]},
	{"wish": "unseen_famine", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "Did they see? Did anyone see?", {"mood": &"worry"}]]},
	{"wish": "unseen_famine", "when": &"granted", "kind": &"react", "say": [[&"wisher", "It's done. And nobody blames us."]]},
	{"wish": "unseen_famine", "when": &"failed", "kind": &"react", "say": [[&"wisher", "They saw. They'll blame us.", {"mood": &"sorrow"}]]},
]
