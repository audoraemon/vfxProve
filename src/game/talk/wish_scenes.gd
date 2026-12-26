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

	# --- Burn the tithe barn -----------------------------------------------------------------------------------------------------
	{"wish": "barn", "when": &"open", "kind": &"stage", "say": [[&"wisher", "One sack in ten is theirs. Burn the barn."]]},
	{"wish": "barn", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They take a tenth."], [&"wisher", "They always count in their own favour."]]},
	{"wish": "barn", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "That barn is still there. Look at it."]]},
	{"wish": "barn", "when": &"granted", "kind": &"react", "say": [[&"wisher", "There goes their tenth."]]},
	{"wish": "barn", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Now we both have an empty barn."]]},

	# --- Strike down the cruel sergeant ------------------------------------------------------------------------------------------
	{"wish": "sergeant", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He hits people who look at him."], [&"wisher", "I looked at him."]]},
	{"wish": "sergeant", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That sergeant laughs when we bow."]]},
	{"wish": "sergeant", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"sergeant", "Heads down when I walk by."]]},
	{"wish": "sergeant", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"sergeant", "Bow lower. Lower."]]},
	{"wish": "sergeant", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He's still here. I still look down."]]},
	{"wish": "sergeant", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I can look up again."]]},
	{"wish": "sergeant", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Nobody will bow to him now."]]},
	{"wish": "sergeant", "when": &"failed", "kind": &"react", "say": [[&"wisher", "He's gone. He never learned a thing.", {"mood": &"sorrow"}]]},

	# --- Save the heretic from the pyre ------------------------------------------------------------------------------------------
	{"wish": "heretic", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They want to burn someone I know."], [&"wisher", "For a question."]]},
	{"wish": "heretic", "when": &"open", "kind": &"stage", "not": [&"act", &"dragged"], "say": [[&"wisher", "They will come for him. I know it."]]},
	{"wish": "heretic", "when": &"act", "kind": &"react", "needs": [&"open"], "not": [&"dragged"], "say": [[&"wisher", "The Temple guards. They have come.", {"mood": &"fear"}]]},
	{"wish": "heretic", "when": &"dragged", "kind": &"react", "needs": [&"open"], "say": [[&"son", "I only asked who made Halcyon!", {"mood": &"fear"}], [&"soldier", "Ask him yourself."]]},
	{"wish": "heretic", "when": &"granted", "kind": &"react", "say": [[&"wisher", "No fire. No fire. Thank you."]]},
	{"wish": "heretic", "when": &"granted", "kind": &"react", "say": [[&"son", "I still have the question.", {"mood": &"faith"}]]},
	{"wish": "heretic", "when": &"failed", "kind": &"react", "say": [[&"wisher", "It was only a question.", {"mood": &"sorrow"}]]},

	# --- Get my family out of the town -------------------------------------------------------------------------------------------
	{"wish": "family_out", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Get them out. I can stay."]]},
	{"wish": "family_out", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Something terrible is coming here."], [&"wisher", "Please take my family away first."]]},
	{"wish": "family_out", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"family", "Why does everyone tell us to go?"]]},
	{"wish": "family_out", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"family", "Did somebody take the good pot?"]]},
	{"wish": "family_out", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "They're not all out yet. Please.", {"mood": &"worry"}]]},
	{"wish": "family_out", "when": &"granted", "kind": &"react", "say": [[&"wisher", "They're out. Now I'm not afraid."]]},
	{"wish": "family_out", "when": &"granted", "kind": &"react", "say": [[&"wisher", "It'll be a quiet house. A good quiet."]]},
	{"wish": "family_out", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I asked you for all of them.", {"mood": &"sorrow"}]]},

	# --- Strike down the zealot, unseen ------------------------------------------------------------------------------------------
	{"wish": "zealot", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That priest writes our names in a book."], [&"wisher", "Let nobody see it happen."]]},
	{"wish": "zealot", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He smells sin on everyone but himself."]]},
	{"wish": "zealot", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"zealot", "I smell doubt in this street."]]},
	{"wish": "zealot", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"zealot", "You prayed too fast this morning."]]},
	{"wish": "zealot", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He still has that book. And my name."]]},
	{"wish": "zealot", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Nobody saw. Not even me."]]},
	{"wish": "zealot", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Halcyon can ask him now."]]},
	{"wish": "zealot", "when": &"failed", "kind": &"react", "say": [[&"wisher", "That is not how I asked for it.", {"mood": &"sorrow"}]]},

	# --- Turn the doubting priest ------------------------------------------------------------------------------------------------
	{"wish": "priest", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That priest stops in his prayers."], [&"wisher", "Finish one for him."]]},
	{"wish": "priest", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I saw a priest look up and shrug."]]},
	{"wish": "priest", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"priest", "Halcyon? Hello? Is it me?", {"mood": &"worry"}]]},
	{"wish": "priest", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"priest", "I say the words. I hear nothing.", {"mood": &"worry"}]]},
	{"wish": "priest", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He still prays to the ceiling."]]},
	{"wish": "priest", "when": &"granted", "kind": &"react", "say": [[&"priest", "Oh. So that's what an answer is.", {"mood": &"faith"}]]},
	{"wish": "priest", "when": &"granted", "kind": &"react", "say": [[&"wisher", "You answered him. You really did."]]},
	{"wish": "priest", "when": &"failed", "kind": &"react", "say": [[&"wisher", "He was so close to asking.", {"mood": &"sorrow"}]]},

	# --- Silence the Crown's eye (The Warning) -----------------------------------------------------------------------------------
	{"wish": "eyes_of_the_crown", "when": &"open", "kind": &"stage", "say": [[&"wisher", "One of the watchmen works for the King."], [&"wisher", "Don't let him tell."]]},
	{"wish": "eyes_of_the_crown", "when": &"open", "kind": &"stage", "say": [[&"wisher", "The Crown has an eye in this town."]]},
	{"wish": "eyes_of_the_crown", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"watchman", "The King will want to hear of this."]]},
	{"wish": "eyes_of_the_crown", "when": &"granted", "kind": &"react", "say": [[&"wisher", "The Crown will hear nothing from him."]]},
	{"wish": "eyes_of_the_crown", "when": &"granted", "kind": &"react", "say": [[&"wisher", "One eye shut. Thank you."]]},
	{"wish": "eyes_of_the_crown", "when": &"failed", "kind": &"react", "say": [[&"wisher", "There goes the word to the King.", {"mood": &"sorrow"}]]},

	# --- Bring the watchman home (The Warning) -----------------------------------------------------------------------------------
	{"wish": "fathers_return", "when": &"open", "kind": &"stage", "say": [[&"wisher", "One of the watchmen has a cold supper."], [&"wisher", "Send him home. Alive."]]},
	{"wish": "fathers_return", "when": &"open", "kind": &"stage", "not": [&"act"], "say": [[&"wisher", "He's always at his post. Never at home."]]},
	{"wish": "fathers_return", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"watchman", "I promised to be home for supper."]]},
	{"wish": "fathers_return", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"watchman", "I think I'll just go home."]]},
	{"wish": "fathers_return", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "He's walking home! Let him walk."]]},
	{"wish": "fathers_return", "when": &"granted", "kind": &"react", "say": [[&"watchman", "Is there any soup left?", {"mood": &"faith"}]]},
	{"wish": "fathers_return", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He's at his own door. Thank you."]]},
	{"wish": "fathers_return", "when": &"failed", "kind": &"react", "say": [[&"wisher", "There's a plate waiting for him.", {"mood": &"sorrow"}]]},

	# --- Spare our poor neighbour's coin (The King's Tribute) --------------------------------------------------------------------
	{"wish": "poor_fortune", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He has one pot of coins. One pot."], [&"wisher", "Leave him that."]]},
	{"wish": "poor_fortune", "when": &"open", "kind": &"stage", "say": [[&"wisher", "My neighbour is poorer than me."], [&"wisher", "I didn't know that was possible."]]},
	{"wish": "poor_fortune", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "They're at his door. Now. Please!", {"mood": &"fear"}]]},
	{"wish": "poor_fortune", "when": &"held", "kind": &"react", "say": [[&"wisher", "The collectors won't knock there now."]]},
	{"wish": "poor_fortune", "when": &"half", "kind": &"stage", "needs": [&"open"], "not": [&"held"], "say": [[&"wisher", "He sleeps with the pot in his arms."]]},
	{"wish": "poor_fortune", "when": &"failed", "kind": &"react", "say": [[&"wisher", "It was all he had.", {"mood": &"sorrow"}]]},
	{"wish": "poor_fortune", "when": &"granted", "kind": &"last", "say": [[&"wisher", "They never got his pot. Thank you."]]},

	# --- Spare the merchant's goods (The King's Tribute) -------------------------------------------------------------------------
	{"wish": "merchant_plea", "when": &"open", "kind": &"stage", "say": [[&"wisher", "If they pay, the children don't eat."]]},
	{"wish": "merchant_plea", "when": &"open", "kind": &"stage", "say": [[&"wisher", "The merchant gave us bread on trust."], [&"wisher", "Don't let them take it all."]]},
	{"wish": "merchant_plea", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "The collector is at the house! Please!", {"mood": &"fear"}]]},
	{"wish": "merchant_plea", "when": &"held", "kind": &"react", "say": [[&"wisher", "No collector wants that door now."]]},
	{"wish": "merchant_plea", "when": &"half", "kind": &"stage", "needs": [&"open"], "not": [&"held"], "say": [[&"wisher", "There are so many mouths in that house."]]},
	{"wish": "merchant_plea", "when": &"failed", "kind": &"react", "say": [[&"wisher", "What will the children eat now?", {"mood": &"sorrow"}]]},
	{"wish": "merchant_plea", "when": &"granted", "kind": &"last", "say": [[&"wisher", "They got nothing there. Thank you."]]},

	# --- Drive the cruel collector from our street (The King's Tribute) ----------------------------------------------------------
	{"wish": "corrupt_collector", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He takes the coin, then the chair."], [&"wisher", "Make him leave. Just leave."]]},
	{"wish": "corrupt_collector", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I don't want him dead."], [&"wisher", "I want him far away."]]},
	{"wish": "corrupt_collector", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"collector", "People here have such nice chairs."]]},
	{"wish": "corrupt_collector", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"collector", "One coin for the King. One for my shoes."]]},
	{"wish": "corrupt_collector", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He's still in town. Hide the chairs."]]},
	{"wish": "corrupt_collector", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He's off our street. Shut the door!"]]},
	{"wish": "corrupt_collector", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I hope he likes it wherever he is."]]},
	{"wish": "corrupt_collector", "when": &"failed", "kind": &"react", "say": [[&"wisher", "That's not what I asked for.", {"mood": &"sorrow"}]]},

	# --- Let not one coin of ours reach the Treasury (The King's Tribute) --------------------------------------------------------
	{"wish": "broken_authority", "when": &"open", "kind": &"stage", "say": [[&"wisher", "That one takes our coin to the King."], [&"wisher", "Don't let him arrive."]]},
	{"wish": "broken_authority", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I marked my coin. I want it to be lost."]]},
	{"wish": "broken_authority", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"collector", "Everything arrives. I always arrive."]]},
	{"wish": "broken_authority", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "He's still out there with that bag."]]},
	{"wish": "broken_authority", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He brought the Treasury nothing."]]},
	{"wish": "broken_authority", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He'll never hand it over now."]]},
	{"wish": "broken_authority", "when": &"failed", "kind": &"react", "say": [[&"wisher", "He got there. Of course he did.", {"mood": &"sorrow"}]]},

	# --- Keep our coin, but let no man die for it (The King's Tribute) -----------------------------------------------------------
	{"wish": "bloodless_rebellion", "when": &"open", "kind": &"stage", "not": [&"held"], "say": [[&"wisher", "Stop them. But don't kill them."]]},
	{"wish": "bloodless_rebellion", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They have mothers too. Awful mothers."]]},
	{"wish": "bloodless_rebellion", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"collector", "Nobody ever asks how I am."]]},
	{"wish": "bloodless_rebellion", "when": &"held", "kind": &"stage", "say": [[&"wisher", "No tribute, and they all still breathe."]]},
	{"wish": "bloodless_rebellion", "when": &"failed", "kind": &"react", "say": [[&"wisher", "It was only coin. It was only coin.", {"mood": &"sorrow"}]]},
	{"wish": "bloodless_rebellion", "when": &"granted", "kind": &"last", "say": [[&"wisher", "No tribute. And the collectors all live."]]},

	# --- Spare the farmer's granary (The Broken Harvest) -------------------------------------------------------------------------
	{"wish": "farmers_prayer", "when": &"open", "kind": &"stage", "say": [[&"wisher", "One of those granaries fed a family."], [&"wisher", "Leave that one standing."]]},
	{"wish": "farmers_prayer", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He built it with his own hands. Badly."], [&"wisher", "But he built it."]]},
	{"wish": "farmers_prayer", "when": &"danger", "kind": &"react", "needs": [&"held"], "say": [[&"wisher", "Not that one! Please, not that one!", {"mood": &"fear"}]]},
	{"wish": "farmers_prayer", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "It still stands. A bit crooked."]]},
	{"wish": "farmers_prayer", "when": &"failed", "kind": &"react", "say": [[&"wisher", "It took him three summers to build.", {"mood": &"sorrow"}]]},
	{"wish": "farmers_prayer", "when": &"granted", "kind": &"last", "say": [[&"wisher", "His granary still stands. Thank you."]]},

	# --- Let the crown go hungry, as we do (The Broken Harvest) ------------------------------------------------------------------
	{"wish": "crown_shall_starve", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Not one cart. Let them taste hunger."]]},
	{"wish": "crown_shall_starve", "when": &"open", "kind": &"stage", "say": [[&"wisher", "I want the crown to lick its plate."]]},
	{"wish": "crown_shall_starve", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "A cart is on the road! Do you see it?", {"mood": &"fear"}]]},
	{"wish": "crown_shall_starve", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "Nothing has reached them yet. Nothing!"]]},
	{"wish": "crown_shall_starve", "when": &"failed", "kind": &"react", "say": [[&"wisher", "They're eating. I can hear them chew.", {"mood": &"sorrow"}]]},
	{"wish": "crown_shall_starve", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Now the crown is hungry too."]]},
	{"wish": "crown_shall_starve", "when": &"granted", "kind": &"last", "say": [[&"wisher", "Not one sack. They can boil the crown."]]},

	# --- Be rid of the rival miller (The Broken Harvest) -------------------------------------------------------------------------
	{"wish": "rival_miller", "when": &"open", "kind": &"stage", "say": [[&"wisher", "The other flour is half chalk."], [&"wisher", "Mine is only a third."]]},
	{"wish": "rival_miller", "when": &"open", "kind": &"stage", "say": [[&"wisher", "This town needs one miller. Me."]]},
	{"wish": "rival_miller", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"miller", "They love my flour. It crunches."]]},
	{"wish": "rival_miller", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "Still selling chalk over there."]]},
	{"wish": "rival_miller", "when": &"granted", "kind": &"react", "say": [[&"wisher", "I'll raise my prices slowly."]]},
	{"wish": "rival_miller", "when": &"granted", "kind": &"react", "say": [[&"wisher", "What a shame. What a lovely shame."]]},

	# --- Get his friend out of the town with him (The Lost Lamb) -----------------------------------------------------------------
	{"wish": "lamb_friend", "when": &"open", "kind": &"stage", "say": [[&"wisher", "The boy priest has a friend."], [&"wisher", "Don't leave the friend behind."]]},
	{"wish": "lamb_friend", "when": &"open", "kind": &"stage", "not": [&"act"], "say": [[&"wisher", "One runs, the other waits. Take both."]]},
	{"wish": "lamb_friend", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"friend", "I said I would come too. So I come."]]},
	{"wish": "lamb_friend", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"friend", "Wait for me! Not so fast!"]]},
	{"wish": "lamb_friend", "when": &"act", "kind": &"stage", "needs": [&"open"], "set": &"way", "say": [[&"friend", "Do you know the way?"], [&"acolyte", "No."], [&"friend", "Good. Me neither."]]},
	{"wish": "lamb_friend", "when": &"granted", "kind": &"react", "say": [[&"wisher", "The friend is out. Thank you."]]},
	{"wish": "lamb_friend", "when": &"failed", "kind": &"react", "say": [[&"wisher", "They only had each other.", {"mood": &"sorrow"}]]},

	# --- Let him leave without the hounds behind him (The Lost Lamb) -------------------------------------------------------------
	{"wish": "lamb_fearless", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Let him walk out. Not run. Walk."]]},
	{"wish": "lamb_fearless", "when": &"open", "kind": &"stage", "say": [[&"wisher", "He has been afraid since he was six."], [&"wisher", "Let him leave without it."]]},
	{"wish": "lamb_fearless", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"investigator", "I always find them. Always."]]},
	{"wish": "lamb_fearless", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "He's behind the boy! Stop him!", {"mood": &"fear"}]]},
	{"wish": "lamb_fearless", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He didn't have to look back."]]},
	{"wish": "lamb_fearless", "when": &"failed", "kind": &"react", "say": [[&"wisher", "He got away. Still running, poor boy.", {"mood": &"sorrow"}]]},

	# --- Let the frightened man pray (First Prayers) -----------------------------------------------------------------------------
	{"wish": "answer_my_prayer", "when": &"open", "kind": &"stage", "not": [&"act"], "say": [[&"wisher", "There's one who is afraid to kneel."], [&"wisher", "Help him."]]},
	{"wish": "answer_my_prayer", "when": &"open", "kind": &"stage", "not": [&"act"], "say": [[&"wisher", "They hold his arm so he can't fold it."]]},
	{"wish": "answer_my_prayer", "when": &"open", "kind": &"stage", "set": &"other", "not": [&"act"], "say": [[&"afraid", "If I pray, they will know.", {"mood": &"worry"}]]},
	{"wish": "answer_my_prayer", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "He's going! He's really going!"]]},
	{"wish": "answer_my_prayer", "when": &"granted", "kind": &"react", "say": [[&"afraid", "I was afraid the whole time. I did it.", {"mood": &"faith"}]]},
	{"wish": "answer_my_prayer", "when": &"granted", "kind": &"react", "say": [[&"wisher", "He prayed. Did you hear how loud?"]]},
	{"wish": "answer_my_prayer", "when": &"failed", "kind": &"react", "say": [[&"wisher", "He never got to say it.", {"mood": &"sorrow"}]]},

	# --- Keep our old shrine hidden (First Prayers) ------------------------------------------------------------------------------
	{"wish": "hidden_faith", "when": &"open", "kind": &"stage", "say": [[&"wisher", "Our shrine is small. Keep it secret."]]},
	{"wish": "hidden_faith", "when": &"open", "kind": &"stage", "say": [[&"wisher", "My mother prayed there. And hers."], [&"wisher", "Let nobody find it."]]},
	{"wish": "hidden_faith", "when": &"danger", "kind": &"react", "needs": [&"held"], "say": [[&"wisher", "Careful! That's near the shrine!", {"mood": &"fear"}]]},
	{"wish": "hidden_faith", "when": &"half", "kind": &"stage", "needs": [&"held"], "say": [[&"wisher", "Still ours. Still quiet."]]},
	{"wish": "hidden_faith", "when": &"failed", "kind": &"react", "say": [[&"wisher", "We kept it for a hundred years.", {"mood": &"sorrow"}]]},
	{"wish": "hidden_faith", "when": &"granted", "kind": &"last", "say": [[&"wisher", "Our shrine is still ours. Thank you."]]},

	# --- Show us one wonder together (First Prayers) -----------------------------------------------------------------------------
	{"wish": "divine_proof", "when": &"open", "kind": &"stage", "say": [[&"wisher", "If only one sees it, nobody believes."], [&"wisher", "Show it to more than one."]]},
	{"wish": "divine_proof", "when": &"open", "kind": &"stage", "say": [[&"wisher", "They all want a sign. Give them one. Big."]]},
	{"wish": "divine_proof", "when": &"open", "kind": &"stage", "set": &"other", "say": [[&"doubter", "I won't say it unless you saw it too."]]},
	{"wish": "divine_proof", "when": &"half", "kind": &"stage", "needs": [&"open"], "say": [[&"wisher", "They still argue about it."]]},
	{"wish": "divine_proof", "when": &"granted", "kind": &"react", "say": [[&"doubter", "You saw that. Tell me you saw that.", {"mood": &"faith"}]]},
	{"wish": "divine_proof", "when": &"granted", "kind": &"react", "say": [[&"wisher", "They saw it together. Let them argue now."]]},
	{"wish": "divine_proof", "when": &"failed", "kind": &"react", "say": [[&"wisher", "It was to be for all of them at once.", {"mood": &"sorrow"}]]},

	# --- Bring the lost doubter to pray (First Prayers) --------------------------------------------------------------------------
	{"wish": "abandoned_soul", "when": &"open", "kind": &"stage", "not": [&"act"], "say": [[&"wisher", "One of them stands far from the rest."], [&"wisher", "Don't forget that one."]]},
	{"wish": "abandoned_soul", "when": &"open", "kind": &"stage", "not": [&"act"], "say": [[&"wisher", "There's one nobody asks any more."]]},
	{"wish": "abandoned_soul", "when": &"open", "kind": &"stage", "set": &"other", "not": [&"act"], "say": [[&"doubter", "Nobody comes this far for me.", {"mood": &"sorrow"}]]},
	{"wish": "abandoned_soul", "when": &"act", "kind": &"react", "needs": [&"open"], "say": [[&"wisher", "Look! The lost one wants to pray."]]},
	{"wish": "abandoned_soul", "when": &"granted", "kind": &"react", "say": [[&"doubter", "You came all this way. For me.", {"mood": &"faith"}]]},
	{"wish": "abandoned_soul", "when": &"granted", "kind": &"react", "say": [[&"wisher", "Nobody was forgotten. Thank you."]]},
	{"wish": "abandoned_soul", "when": &"failed", "kind": &"react", "say": [[&"wisher", "I said, don't forget that one.", {"mood": &"sorrow"}]]},
]
