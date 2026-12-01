extends RefCounted

const WORLDS := [
	["Alpine Pass", "b5d3ef", "809cbd", "354965", "e7f6ff", "Ice and steep ridges"],
	["Redstone Canyon", "efb383", "ac654a", "62423a", "ffd090", "Rockfalls and gap jumps"],
	["Jungle Ascent", "91d6bc", "467759", "374a3b", "8ced79", "Mud and collapsing bridges"],
	["Volcano Ridge", "cb8a86", "654750", "412e3b", "ff7652", "Heat vents and moving debris"],
	["Coastal Cliffs", "6dc9db", "7a9296", "385162", "9cf5eb", "Wind and wave wash"],
	["Skyway Summit", "a6aeea", "6c76b0", "424673", "dfb4ff", "Narrow platforms and precision jumps"],
]
# Route vertices are in driving order. Features use zero-based segment indices.
# Checkpoints use point indices. Shortcuts bypass one unmarked point.
const ROUTES := [
	[
		["Rime Runway", "Snow banks mark the first patches of ice.", 8.8, 27, 43, [[0,0,-20],[0,2,-43],[9,4,-64],[15,6,-87],[6,9,-111],[6,9,-135]], [2,4], {2:"ice",4:"ice"}],
		["Glacier Switch", "Brake on dry stone before the icy S-bends.", 8.0, 35, 53, [[0,0,-20],[-15,3,-39],[-24,6,-59],[-21,8,-79],[-4,11,-101],[10,15,-116],[9,15,-140]], [2,4,6], {2:"ice",3:"ice",5:"ice"}],
		["Icefall Span", "Cross a suspended snow bridge and climb the far shelf.", 7.8, 39, 59, [[0,0,-19],[13,3,-37],[24,7,-56],[22,7,-80],[22,11,-103],[7,16,-126],[-7,18,-147],[-7,18,-170]], [2,3,5,7], {2:"ice",3:"bridge",5:"ice"}],
		["Cairn Traverse", "A marked inside line cuts across the ridge between icy corners.", 7.2, 49, 70, [[0,0,-20],[0,4,-42],[16,8,-64],[32,13,-84],[39,15,-104],[33,18,-125],[13,22,-147],[-5,24,-169],[-5,24,-193]], [2,4,6,8], {1:"ice",3:"ice",5:"ice",7:"ice"}, [4,6]],
		["Whiteout Crown", "Carry momentum up the iced final ridge without sliding wide.", 6.9, 55, 78, [[0,0,-21],[-13,3,-40],[-24,8,-62],[-19,12,-84],[-7,16,-103],[7,19,-127],[11,19,-147],[2,23,-169],[-16,28,-194],[-19,29,-220]], [2,4,6,8], {2:"ice",3:"ice",5:"ice",6:"bridge",7:"ice",8:"ice"}],
	],
	[
		["Ochre Shelf", "Read the rockfall markers and pick a clean line around boulders.", 8.6, 32, 48, [[0,0,-19],[12,2,-39],[26,5,-59],[25,7,-82],[7,10,-105],[-5,12,-130],[-5,12,-152]], [2,4,6], {2:"rockfall",4:"rockfall"}],
		["Dust Arch", "Stay centered across your first canyon jump.", 8.2, 36, 54, [[0,0,-24],[0,2,-46],[0,3,-63],[0,1,-66],[0,2,-90],[-13,5,-109],[-23,8,-132],[-23,8,-153]], [2,5,7], {3:"gap",6:"rockfall"}],
		["Serrated Ledge", "Thread a narrow ledge while rockfalls cross the road.", 7.3, 44, 64, [[0,0,-18],[-14,4,-38],[-27,7,-63],[-21,10,-84],[-6,10,-101],[12,14,-119],[24,17,-143],[25,17,-167]], [2,4,6], {2:"rockfall",3:"ledge",4:"rockfall",6:"ledge"}],
		["Sirocco Cut", "Take the long way around or commit to the inside canyon cut.", 7.5, 46, 67, [[0,0,-20],[17,2,-40],[36,6,-57],[45,9,-77],[37,11,-97],[17,13,-115],[3,15,-136],[3,16,-156],[3,14,-160],[3,15,-188]], [2,4,6,9], {2:"rockfall",4:"ledge",7:"runway",8:"gap"}, [2,4]],
		["Redstone Leap", "Clear two gaps and time the rockfall on the final ascent.", 7.3, 49, 72, [[0,0,-24],[0,1,-48],[0,3,-67],[0,1,-71],[0,1,-97],[-17,5,-118],[-30,8,-140],[-30,9,-161],[-30,5,-167],[-30,6,-189],[-15,12,-212],[-12,13,-233]], [2,5,7,10], {3:"gap",5:"rockfall",6:"ledge",8:"gap",10:"rockfall"}],
	],
	[
		["Fern Steps", "Keep the tires turning through shallow mud and roots.", 8.7, 35, 52, [[0,0,-20],[-9,2,-39],[-15,6,-61],[-4,9,-82],[14,11,-104],[27,14,-127],[27,14,-148]], [2,4,6], {2:"mud",3:"roots",5:"mud"}],
		["Rainwood Crossing", "Keep moving once the timber starts to creak.", 8.0, 39, 58, [[0,0,-21],[15,4,-42],[28,6,-62],[28,6,-86],[18,9,-107],[-1,12,-125],[-13,16,-148],[-13,16,-170]], [2,3,5,7], {2:"mud",3:"collapse",5:"roots",6:"mud"}],
		["Cascade Loop", "Pass under the falls, then climb a mud-lined dogleg.", 7.6, 46, 67, [[0,0,-19],[-16,3,-39],[-28,6,-61],[-25,8,-83],[-9,11,-103],[7,15,-122],[15,15,-140],[6,19,-162],[-11,22,-187]], [2,4,6,8], {2:"mud",4:"roots",5:"collapse",7:"mud"}],
		["Canopy Cut", "A sloping shortcut trades a creaking bridge for a tighter turn.", 7.4, 48, 70, [[0,0,-19],[14,3,-40],[24,6,-61],[41,8,-80],[40,10,-100],[24,12,-121],[6,15,-141],[-8,19,-164],[-8,19,-184]], [2,4,6,8], {2:"roots",3:"collapse",4:"mud",6:"roots",7:"mud"}, [2,4]],
		["Monsoon Ladder", "Climb wet switchbacks between two fragile bridge decks.", 7.0, 59, 84, [[0,0,-22],[0,3,-44],[-14,7,-64],[-25,10,-87],[-25,10,-110],[-11,14,-130],[8,18,-149],[20,21,-170],[20,21,-192],[8,25,-215],[-6,29,-241]], [2,3,4,6,7,8,9], {2:"mud",4:"collapse",5:"roots",6:"mud",8:"collapse",9:"mud",10:"roots"}],
	],
	[
		["Basalt Watch", "Heat vents pulse off and on across the old inspection road.", 8.5, 35, 54, [[0,0,-20],[12,3,-42],[23,6,-64],[23,8,-87],[9,10,-108],[-8,13,-129],[-10,15,-153]], [2,4,6], {2:"vent",4:"vent",5:"ash"}],
		["Cinder Sluice", "Control downhill speed while ash reduces grip.", 8.1, 41, 60, [[0,0,-20],[-13,4,-42],[-26,8,-63],[-24,5,-86],[-7,3,-109],[10,6,-133],[24,10,-154],[25,13,-176]], [2,4,6], {2:"ash",3:"vent",4:"ash",6:"vent"}],
		["Fumarole Fork", "Choose an inside cut and watch the moving slag blocks.", 7.6, 48, 68, [[0,0,-21],[13,4,-42],[32,7,-60],[43,9,-80],[35,10,-101],[16,13,-120],[3,17,-141],[3,19,-164],[3,19,-188]], [2,4,6,8], {2:"slag",3:"vent",4:"ash",6:"slag",7:"vent"}, [2,4]],
		["Obsidian Notch", "A hot ledge feeds a jump over a glowing fissure.", 7.4, 48, 72, [[0,0,-20],[-14,3,-42],[-27,7,-64],[-27,9,-89],[-27,10,-108],[-27,8,-112],[-27,9,-137],[-12,13,-160],[6,17,-183],[10,17,-206]], [2,4,6,8], {2:"vent",3:"ledge",5:"gap",7:"slag",8:"ash"}],
		["Caldera Circuit", "Chain ash corners, timed vents, and a mid-ridge jump.", 7.1, 60, 87, [[0,0,-20],[15,4,-41],[25,8,-64],[19,7,-86],[3,9,-105],[-12,12,-125],[-12,14,-150],[-12,12,-154],[-12,12,-177],[-27,16,-198],[-40,20,-222],[-39,21,-245]], [2,4,6,8,10], {2:"ash",3:"vent",4:"slag",6:"runway",7:"gap",9:"vent",10:"slag"}],
	],
	[
		["Salt Lantern", "Cross a wide causeway in the first coastal gusts.", 8.8, 33, 50, [[0,0,-22],[0,1,-46],[10,3,-67],[23,5,-88],[29,7,-109],[19,9,-132],[19,9,-153]], [2,4,6], {2:"wind",4:"wash"}],
		["Foam Steps", "Time the wave wash on the low shelf before climbing away.", 8.0, 40, 60, [[0,0,-20],[-14,2,-40],[-29,1,-61],[-30,-1,-84],[-16,1,-105],[2,4,-127],[18,8,-151],[18,8,-173]], [2,4,6], {2:"wash",3:"wash",5:"wind",6:"ledge"}],
		["Gannet Viaduct", "Counter crosswind across an exposed bridge.", 7.6, 47, 68, [[0,0,-21],[13,4,-43],[25,7,-66],[25,7,-91],[25,8,-117],[11,11,-139],[-7,15,-163],[-14,16,-187]], [2,3,4,6], {3:"wind",4:"wind",5:"ledge",6:"wash"}],
		["Breaker Cut", "An inside spur avoids wave wash but leaves less steering room.", 7.4, 49, 71, [[0,0,-20],[-14,3,-42],[-29,6,-64],[-46,6,-83],[-40,7,-105],[-23,11,-126],[-8,14,-148],[6,15,-171],[6,15,-194]], [2,4,6,8], {2:"wash",3:"wash",5:"wind",6:"ledge",7:"wind"}, [2,4]],
		["Stormglass Causeway", "Read the breakers, then land straight into the crosswind.", 7.2, 56, 81, [[0,0,-21],[0,1,-45],[14,3,-65],[29,3,-87],[29,2,-105],[29,4,-126],[29,2,-130],[29,3,-154],[14,8,-179],[-6,12,-203],[-6,12,-228]], [2,4,5,7,9], {2:"wash",3:"wind",4:"wash",6:"gap",7:"wind",9:"wind",10:"ledge"}],
	],
	[
		["Cloud Dock", "Practice keeping all four wheels on platforms above the clouds.", 8.0, 39, 58, [[0,0,-20],[16,3,-43],[27,7,-67],[27,8,-88],[15,11,-112],[-1,14,-136],[-2,14,-160]], [2,4,6], {2:"ledge",3:"bridge",5:"ledge"}],
		["Antenna Hop", "Build speed before a square-edged landing platform.", 7.5, 43, 65, [[0,0,-22],[0,2,-45],[0,4,-69],[0,2,-73],[0,3,-97],[14,7,-119],[25,11,-143],[25,12,-169]], [2,4,6], {3:"gap",4:"ledge",6:"wind"}],
		["Stratos Stair", "Climb staggered ledges with gusts on the connecting spans.", 6.9, 54, 77, [[0,0,-22],[-16,4,-43],[-30,9,-65],[-29,12,-88],[-13,15,-108],[6,20,-129],[17,22,-151],[17,25,-174],[4,29,-199]], [2,4,6,8], {2:"ledge",3:"wind",5:"ledge",6:"wind",8:"ledge"}],
		["Vapor Shortcut", "Take the narrower center spur or stay on the stepped outer route.", 6.8, 55, 80, [[0,0,-21],[14,4,-42],[29,8,-64],[44,12,-84],[34,14,-105],[15,17,-127],[0,19,-148],[0,21,-170],[0,19,-174],[0,20,-201]], [2,4,6,9], {2:"wind",3:"ledge",4:"wind",6:"ledge",8:"gap"}, [2,4]],
		["Summit Signal", "Land two precision jumps, then cross the summit gust line.", 6.5, 64, 91, [[0,0,-22],[0,2,-46],[0,4,-68],[0,2,-72],[0,3,-95],[-15,7,-118],[-27,12,-140],[-27,14,-162],[-27,12,-166],[-27,13,-190],[-13,18,-213],[5,23,-237],[5,24,-264]], [2,4,6,7,9,11], {3:"gap",5:"wind",6:"ledge",8:"gap",9:"ledge",10:"wind",11:"ledge"}],
	],
]

const SKIES := [
	["b5d3ef","839fc6","b3dbe5","e0cadb","d6deed"],
	["efb383","df9b6e","f7c994","bd8190","e88c65"],
	["91d6bc","7dadb1","accac7","c7dca0","8faab6"],
	["cb8a86","e0a292","b08ba7","da7d77","aa697a"],
	["6dc9db","9bd7dc","7da7c8","dfb2a6","8bafc8"],
	["a6aeea","b8b4ef","a8c8ec","d1a9df","eabdc8"],
]

static func expand() -> Array:
	var stages := []
	for world in range(WORLDS.size()):
		var theme: Array = WORLDS[world]
		for level in range(ROUTES[world].size()):
			var entry: Array = ROUTES[world][level]
			var points := [Vector3(0, 0, 4)]
			for p in entry[5]:
				points.append(Vector3(p[0], p[1], p[2]))
			stages.append({
				"id": "campaign-%d-%d" % [world + 1, level + 1], "name": entry[0],
				"brief": entry[1], "width": entry[2], "gold": entry[3], "silver": entry[4],
				"points": points, "gates": entry[6], "features": entry[7],
				"shortcut": entry[8] if entry.size() > 8 else [],
				"world": world, "level": level, "difficulty": mini(10, 1 + world + level),
				"sky": SKIES[world][level], "ground": theme[2], "road": theme[3], "accent": theme[4],
				"gap": -1, "bridge": -1,
			})
	return stages

