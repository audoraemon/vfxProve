class_name PanicScenes
extends RefCounted
## The words the people of Market Panic say, and nothing else (Mission Talk). A fair: bad pies, small lies and three wardens who keep it
## cheerful. How a row is written: SceneText. One who ran may be alive and may come back; a warden who is not at his post may only be away; the
## fair is by day or by night. The moments are MarketPanicDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The fair ------------------------------------------------------------------------------------------------------------------------------
	{"when": &"fair", "kind": &"stage", "set": &"a", "say": [[&"goer", "Two coins for a pie?"], [&"goer2", "It's a big pie."], [&"goer", "It's a small pie in a big crust."]]},
	{"when": &"fair", "kind": &"stage", "set": &"a", "say": [[&"goer", "Did you see the dancing bear?"], [&"goer2", "That was my uncle."]]},
	{"when": &"fair", "kind": &"stage", "set": &"b", "say": [[&"goer", "I sold my turnips."], [&"goer2", "All of them?"], [&"goer", "To my cousin."]]},
	{"when": &"fair", "kind": &"stage", "set": &"b", "say": [[&"goer", "Hold my purse."], [&"goer2", "It's empty."], [&"goer", "Then hold it gently."]]},
	{"when": &"fair", "kind": &"stage", "set": &"c", "say": [[&"goer", "The music is awful."], [&"goer2", "There is no music."], [&"goer", "That explains it."]]},
	{"when": &"fair", "kind": &"stage", "set": &"c", "say": [[&"goer", "Best fair in years!"], [&"goer2", "It's the only fair in years."]]},
	{"when": &"fair", "kind": &"stage", "set": &"d", "needs": [&"night"], "say": [[&"goer", "They think I'm in bed."], [&"goer2", "Who?"], [&"goer", "Everyone at home."]]},
	{"when": &"fair", "kind": &"stage", "set": &"d", "needs": [&"day"], "say": [[&"goer", "I should be at work."], [&"goer2", "So should I."], [&"goer", "One more pie, then."]]},
	{"when": &"fair", "kind": &"stage", "set": &"e", "say": [[&"goer", "I won a goose!"], [&"goer2", "Where is it?"], [&"goer", "It won, really."]]},

	{"when": &"warden", "kind": &"stage", "say": [[&"warden", "Be cheerful. Not too cheerful."]]},
	{"when": &"warden", "kind": &"stage", "say": [[&"goer", "Is it safe here, warden?"], [&"warden", "I'm standing here, aren't I?"]]},
	{"when": &"warden", "kind": &"stage", "set": &"b", "say": [[&"goer", "May I dance on the barrels?"], [&"warden", "No."], [&"goer", "Near the barrels?"]]},
	{"when": &"warden", "kind": &"stage", "set": &"b", "say": [[&"goer", "Somebody stole my hat."], [&"warden", "It's on your head."]]},

	# --- Those who are still coming ----------------------------------------------------------------------------------------------------------------
	{"when": &"waiting", "kind": &"stage", "say": [[&"waiting", "Are we going or not?"], [&"waiting2", "When everybody has shoes on."]]},
	{"when": &"waiting", "kind": &"stage", "say": [[&"waiting", "Save your coins for the pies."], [&"waiting2", "What coins?"]]},
	{"when": &"on_way", "kind": &"stage", "say": [[&"fairgoer", "I can smell the pies!"], [&"fairgoer2", "That's the tannery."]]},
	{"when": &"on_way", "kind": &"stage", "say": [[&"fairgoer", "Last one there buys!"], [&"fairgoer2", "I'm slow and I'm poor."]]},
	{"when": &"more_come", "kind": &"react", "say": [[&"goer", "Here come the others. Hide the pies!"]]},
	{"when": &"more_come", "kind": &"react", "say": [[&"goer", "More people! Now it's a party!"]]},

	# --- What the player does ----------------------------------------------------------------------------------------------------------------------------
	{"when": &"danger", "kind": &"react", "say": [[&"goer", "Is that part of the show?", {"mood": &"fear"}], [&"goer2", "I hope so.", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"warden", "Nobody runs! Walk! Smile!", {"mood": &"fear"}]]},
	{"when": &"danger", "kind": &"react", "say": [[&"warden", "It's all part of the fair! I think!", {"mood": &"fear"}]]},
	{"when": &"some_ran", "kind": &"stage", "say": [[&"goer", "Where did they all go?", {"mood": &"worry"}], [&"goer2", "More pies for us."]]},
	{"when": &"some_ran", "kind": &"stage", "say": [[&"goer", "Should we go too?", {"mood": &"worry"}], [&"goer2", "I paid for the whole fair."]]},
	{"when": &"half", "kind": &"react", "not": [&"some_ran"], "say": [[&"goer", "Still here?"], [&"goer2", "There is still pie."]]},
	{"when": &"half", "kind": &"react", "needs": [&"some_ran"], "say": [[&"goer", "Some of us are missing.", {"mood": &"worry"}], [&"goer2", "Finish your drink.", {"mood": &"worry"}]]},
	{"when": &"half", "kind": &"react", "needs": [&"some_ran"], "say": [[&"warden", "A few went home early. That's all.", {"mood": &"worry"}]]},
	{"when": &"warden_gone", "kind": &"react", "say": [[&"goer", "Wasn't there one more warden?", {"mood": &"worry"}], [&"goer2", "A moment ago, yes.", {"mood": &"worry"}]]},
	{"when": &"no_warden", "kind": &"stage", "say": [[&"goer", "Nobody is watching us."], [&"goer2", "At last!"], [&"goer", "No. I mean nobody."]]},
	{"when": &"no_warden", "kind": &"stage", "say": [[&"goer", "I'll dance on the barrels now."], [&"goer2", "It's no fun if it's allowed."]]},
	{"when": &"relief", "kind": &"react", "say": [[&"newwarden", "I'm the new warden. Where's the old one?"], [&"goer", "Have a pie first."]]},
	{"when": &"relief", "kind": &"react", "say": [[&"newwarden", "They said it was a quiet fair."]]},
	{"when": &"known", "kind": &"react", "say": [[&"goer", "A god came to our fair?"], [&"goer2", "Did it pay?"]]},
	{"when": &"known", "kind": &"react", "say": [[&"warden", "That one is not on my list.", {"mood": &"fear"}]]},

	# --- After the win --------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"warden", "The fair is over. Go home. Please."]]},
	{"when": &"won", "kind": &"stage", "say": [[&"goer", "I never got my pie."], [&"goer2", "Take one. Nobody is selling."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "say": [[&"bystander", "How was the fair?"], [&"bystander2", "Short."]]},

	# --- The last line of a lost night -------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_market_closed", "kind": &"last", "say": [[&"warden", "The market is closed. Home, all of you."]]},
	{"when": &"end_market_closed", "kind": &"last", "say": [[&"goer", "Already? I still have a coin!"]]},
	{"when": &"end_market_closed", "kind": &"last", "say": [[&"witness", "The fair is closed. I missed it again."]], "anywhere": true},

	# --- Between the moments -------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"fair", "kind": &"quiet", "say": [[&"goer", "Three pies was one too many."]]},
	{"when": &"fair", "kind": &"quiet", "say": [[&"goer", "Nice ribbon."], [&"goer2", "It's a bandage."]]},
	{"when": &"fair", "kind": &"quiet", "say": [[&"goer", "Don't look at the prices."]]},
	{"when": &"fair", "kind": &"quiet", "say": [[&"goer", "Is that the mayor?"], [&"goer2", "That's a goose."]]},
	{"when": &"fair", "kind": &"quiet", "say": [[&"goer", "One more song, then home."]]},
	{"when": &"fair", "kind": &"quiet", "say": [[&"goer", "My feet want to dance. I don't."]]},
	{"when": &"warden", "kind": &"quiet", "say": [[&"warden", "No fighting. No fires. No geese."]]},
	{"when": &"warden", "kind": &"quiet", "say": [[&"warden", "I'd like a pie. I'm on duty."]]},
	{"when": &"waiting", "kind": &"quiet", "say": [[&"waiting", "Did you lock the door?"], [&"waiting2", "What door?"]]},
	{"when": &"on_way", "kind": &"quiet", "say": [[&"fairgoer", "Left at the smell."]]},
]
