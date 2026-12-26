class_name MaskScenes
extends RefCounted
## The words the people of The Mask say, and nothing else (Mission Talk). Spies of the Inquisition hide in a town where everybody already whispers
## about everybody. How a row is written: SceneText. THE RULE HERE: a suspect's words are the same for a spy and an honest man, and so is who says
## them and when, so no word is ever a clue; nobody says "he" or "she" of a suspect; one who is gone need not be dead. The moments are
## MaskDirector.TALK_MOMENTS and what MissionTalk adds to them.

const ROWS: Array = [
	# --- The groups talk ---------------------------------------------------------------------------------------------------------------------
	{"when": &"chat", "kind": &"stage", "set": &"a", "say": [[&"suspect", "They say there are spies here."], [&"suspect2", "Who says?"], [&"suspect", "The spies, I think."]]},
	{"when": &"chat", "kind": &"stage", "set": &"a", "say": [[&"suspect", "Do I look like a spy to you?"], [&"suspect2", "Everyone looks like a spy to me."]]},
	{"when": &"chat", "kind": &"stage", "set": &"b", "say": [[&"suspect", "Why do you ask so many questions?"], [&"suspect2", "Why do you answer so few?"]]},
	{"when": &"chat", "kind": &"stage", "set": &"b", "say": [[&"suspect", "Nice weather."], [&"suspect2", "Why? Who's asking?"]]},
	{"when": &"chat", "kind": &"stage", "set": &"c", "say": [[&"suspect", "My neighbour writes things down."], [&"suspect2", "What things?"],
		[&"suspect", "What I eat. When I sneeze."]]},
	{"when": &"chat", "kind": &"stage", "set": &"c", "say": [[&"suspect", "Somebody told the Temple about my cat."], [&"suspect2", "What did it do?"],
		[&"suspect", "It looked at the moon."]]},
	{"when": &"chat", "kind": &"stage", "set": &"d", "say": [[&"suspect", "Let's talk about something safe."], [&"suspect2", "Cheese?"], [&"suspect", "Cheese is safe."]]},
	{"when": &"chat", "kind": &"stage", "set": &"d", "say": [[&"suspect", "I trust nobody here."], [&"suspect2", "Not even me?"], [&"suspect", "I just said so."]]},
	{"when": &"chat", "kind": &"stage", "set": &"e", "say": [[&"suspect", "Don't turn around."], [&"suspect2", "Why?"], [&"suspect", "Now you turned around."]]},
	{"when": &"chat", "kind": &"stage", "set": &"e", "say": [[&"suspect", "Speak up."], [&"suspect2", "Not here."], [&"suspect", "Then why did you call me?"]]},
	{"when": &"chat", "kind": &"stage", "set": &"look", "say": [[&"stranger", "They stand here. Then they stand there."], [&"stranger2", "What do they talk about?"],
		[&"stranger", "They stop when I look."]]},
	{"when": &"chat", "kind": &"stage", "set": &"look", "say": [[&"stranger", "All that talk and not one smile."]]},
	{"when": &"chat", "kind": &"stage", "set": &"look", "say": [[&"stranger", "Which one is it, do you think?"], [&"stranger2", "I think you think too much."]]},

	# --- What the player does ---------------------------------------------------------------------------------------------------------------------
	{"when": &"startled", "kind": &"react", "say": [[&"stranger", "What was that?!", {"mood": &"fear"}], [&"stranger2", "Don't ask. Don't look. Don't stay.", {"mood": &"fear"}]]},
	{"when": &"startled", "kind": &"react", "say": [[&"stranger", "Nobody saw that. Agreed?", {"mood": &"worry"}]]},
	{"when": &"tested", "kind": &"stage", "say": [[&"suspect", "Did you see what I did?"], [&"suspect2", "I saw what you did."], [&"suspect", "I didn't do anything."]]},
	{"when": &"tested", "kind": &"stage", "say": [[&"suspect", "Do I look calm?"], [&"suspect2", "Too calm."]]},
	{"when": &"cleared", "kind": &"stage", "say": [[&"honest", "I only came out to buy onions."]]},
	{"when": &"cleared", "kind": &"stage", "say": [[&"stranger", "You have an honest face."], [&"honest", "That's dangerous here."]]},
	{"when": &"one_gone", "kind": &"react", "say": [[&"stranger", "One of the whisperers is gone.", {"mood": &"worry"}], [&"stranger2", "Don't count them.", {"mood": &"worry"}]]},
	{"when": &"one_gone", "kind": &"react", "say": [[&"suspect", "One of us is gone.", {"mood": &"worry"}], [&"suspect2", "Write that down. No. Don't.", {"mood": &"worry"}]]},

	# --- They all walk ---------------------------------------------------------------------------------------------------------------------------------
	{"when": &"walk", "kind": &"react", "say": [[&"suspect", "To the Temple, then. Walk slowly."], [&"suspect2", "Why slowly?"], [&"suspect", "So nobody asks why we hurry."]]},
	{"when": &"walk", "kind": &"react", "say": [[&"suspect", "I have a few things to say to a priest."]]},
	{"when": &"walk", "kind": &"stage", "say": [[&"stranger", "There they go, to the Temple."], [&"stranger2", "What for?"], [&"stranger", "Somebody has a story to tell."]]},
	{"when": &"walk", "kind": &"stage", "say": [[&"suspect", "What will you pray for?"], [&"suspect2", "That nobody asks me that."]]},
	{"when": &"running", "kind": &"react", "say": [[&"eye", "Make way! Inquisition!"]]},
	{"when": &"running", "kind": &"react", "say": [[&"eye", "I have names! So many names!"]]},
	{"when": &"running", "kind": &"react", "set": &"street", "say": [[&"stranger", "One of them was a spy?"], [&"stranger2", "I told them all about my cat."]]},
	{"when": &"running", "kind": &"stage", "set": &"heels", "say": [[&"warden", "Stay close! Watch the sky!"]]},

	# --- The town around it -------------------------------------------------------------------------------------------------------------------------------
	{"when": &"known", "kind": &"react", "say": [[&"stranger", "A god and spies. In one town."], [&"stranger2", "Which one is worse?"]]},
	{"when": &"known", "kind": &"react", "say": [[&"suspect", "Somebody will have to report this.", {"mood": &"fear"}], [&"suspect2", "Not me.", {"mood": &"fear"}]]},

	# --- After the win ----------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"won", "kind": &"stage", "say": [[&"stranger", "Can we stop whispering now?"], [&"stranger2", "What?"], [&"stranger", "Can we stop whispering?"]]},
	{"when": &"won", "kind": &"stage", "say": [[&"stranger", "Did they ever find their spies?"], [&"stranger2", "Somebody did."]]},
	{"when": &"won", "kind": &"stage", "set": &"after", "say": [[&"stranger", "I miss them a little. They listened."]]},

	# --- The last line of a lost day ------------------------------------------------------------------------------------------------------------------------------
	{"when": &"end_report", "kind": &"last", "say": [[&"eye", "I have it all here. Every name."]]},
	{"when": &"end_report", "kind": &"last", "say": [[&"witness", "So they did write it all down.", {"mood": &"fear"}]], "anywhere": true},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"stranger", "And I still trust nobody."]]},
	{"when": &"end_dawn", "kind": &"last", "say": [[&"witness", "I still don't know who to trust.", {"mood": &"worry"}]], "anywhere": true},

	# --- Between the moments --------------------------------------------------------------------------------------------------------------------------------------------
	{"when": &"chat", "kind": &"quiet", "say": [[&"suspect", "Smile. Somebody is looking."]]},
	{"when": &"chat", "kind": &"quiet", "say": [[&"suspect", "Who is that over there?"], [&"suspect2", "Who's asking?"]]},
	{"when": &"chat", "kind": &"quiet", "say": [[&"suspect", "I said nothing. Remember that."]]},
	{"when": &"chat", "kind": &"quiet", "say": [[&"suspect", "Was that a wink?"], [&"suspect2", "Something in my eye."]]},
	{"when": &"chat", "kind": &"quiet", "say": [[&"stranger", "I hear with my left ear only."]]},
	{"when": &"chat", "kind": &"quiet", "say": [[&"stranger", "Nothing to see. I'm not looking."]]},
	{"when": &"walk", "kind": &"quiet", "say": [[&"suspect", "Hands out of your pockets."]]},
	{"when": &"walk", "kind": &"quiet", "say": [[&"suspect", "Who told them we were coming?"]]},
]
