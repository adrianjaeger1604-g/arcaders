extends Control

const POINTS_TO_WIN: int = 2
const MAX_LIVES: int = 2
const CARD_WIDTH: int = 104
const CARD_HEIGHT: int = 176
const CARD_IMG_SIZE: int = 84
const CARD_LABEL_OVERRIDES: Dictionary = {
	"Tischtennisball": "Tisch-\ntennisball",
	"Bowlingkugel": "Bowling-\nkugel",
	"Waschmaschine": "Wasch-\nmaschine",
	"Konzertflügel": "Konzert-\nflügel",
	"Afrikanischer Elefant": "Afrikani-\nscher\nElefant",
	"Afrikanischer Strauß": "Afrikani-\nscher\nStrauß",
	"Freiheitsstatue (o. Sockel)": "Freiheits-\nstatue\n(o. Sockel)",
	"Freiheitsstatue (m. Sockel)": "Freiheits-\nstatue\n(m. Sockel)",
	"Weinbergschnecke": "Weinberg-\nschnecke",
	"ICE 3 (Regelbetrieb)": "ICE 3\n(Regel-\nbetrieb)",
	"Passagierflugzeug (Reiseflug)": "Passagier-\nflugzeug\n(Reiseflug)",
	"Schallgeschwindigkeit (Luft)": "Schall-\ngeschwin-\ndigkeit\n(Luft)",
	"Feldberg (Schwarzwald)": "Feldberg\n(Schwarz-\nwald)",
	"Kilimandscharo": "Kiliman-\ndscharo",
	"Vaduz (Liechtenstein)": "Vaduz\n(Liechten-\nstein)",
	"Eintagsfliege (erwachsen)": "Eintags-\nfliege\n(erwachsen)",
	"Fruchtfliege": "Frucht-\nfliege",
	"Galápagos Riesenschildkröte": "Galápagos\nRiesen-\nschildkröte",
	"Islandmuschel (Ming)": "Island-\nmuschel\n(Ming)",
	"Vatikanstadt": "Vatikan-\nstadt",
	"Liechtenstein": "Liechten-\nstein",
	"Großbritannien (UK)": "Groß-\nbritannien\n(UK)",
	"Mensch (Sprint Weltrekord)": "Mensch\n(Sprint\nWeltrekord)",
	"Bugatti Chiron Super Sport": "Bugatti\nChiron\nSuper Sport",
	"Rothenburg ob der Tauber": "Rothenburg\nob der\nTauber",
	"Wolfgang Amadeus Mozart": "Wolfgang\nAmadeus\nMozart",
	"One World Trade Center": "One World\nTrade Center",
	"Schiefer Turm von Pisa": "Schiefer\nTurm von\nPisa",
	"Grand Theft Auto III": "Grand Theft\nAuto III",
	"The Legend of Zelda": "The Legend\nof Zelda",
	"Fortnite Battle Royale": "Fortnite\nBattle\nRoyale",
	"Sonic the Hedgehog": "Sonic the\nHedgehog",
	"Empire State Building": "Empire State\nBuilding",
	"Wanderfalke (Sturzflug)": "Wanderfalke\n(Sturzflug)",
	"Concorde (Überschall)": "Concorde\n(Überschall)",
	"Hund (Mittelwert)": "Hund\n(Mittelwert)",
	"Berliner Fernsehturm": "Berliner\nFernsehturm",
	"Koi Karpfen (Rekord)": "Koi Karpfen\n(Rekord)",
	"Pokémon Rot & Grün": "Pokémon\nRot & Grün",
	"Olympus Mons (Mars)": "Olympus\nMons (Mars)"
}
const ITEMS_BASE_DIR: String = "res://assets/minigames/in_reih_und_glied/items"
const HEART_ICON: Texture2D = preload("res://assets/ui/icons/pixel/heart.svg")
const PLACEHOLDER_ICON: Texture2D = preload("res://assets/ui/icons/pixel/question.svg")
const IMAGE_EXTENSIONS: Array[String] = ["png", "jpg", "jpeg", "webp"]

# Jede Kategorie enthält einen Bilderordner und genau 17 aufsteigend sortierte Einträge (Index 8 = Mitte)
const CATEGORY_POOL: Array[Dictionary] = [
	{
		"folder": "01_gewicht",
		"title": "Gewicht von Dingen",
		"low_label": "LEICHT",
		"high_label": "SCHWER",
		"items": [
			{"name": "Büroklammer", "image": "bueroklammer", "value": 0.001, "display": "1 g"},
			{"name": "Tischtennisball", "image": "tischtennisball", "value": 0.0027, "display": "2,7 g"},
			{"name": "Smartphone", "image": "smartphone", "value": 0.18, "display": "180 g"},
			{"name": "Fußball", "image": "fussball", "value": 0.43, "display": "430 g"},
			{"name": "Hauskatze", "image": "hauskatze", "value": 4.2, "display": "4,2 kg"},
			{"name": "Bowlingkugel", "image": "bowlingkugel", "value": 7.2, "display": "7,2 kg"},
			{"name": "Fahrrad", "image": "fahrrad", "value": 14.0, "display": "14 kg"},
			{"name": "Waschmaschine", "image": "waschmaschine", "value": 72.0, "display": "72 kg"},
			{"name": "Konzertflügel", "image": "konzertfluegel", "value": 420.0, "display": "420 kg"},
			{"name": "Eisbär", "image": "eisbaer", "value": 550.0, "display": "550 kg"},
			{"name": "Kleinwagen", "image": "kleinwagen", "value": 1150.0, "display": "1.150 kg"},
			{"name": "Flusspferd", "image": "flusspferd", "value": 1800.0, "display": "1.800 kg"},
			{"name": "Afrikanischer Elefant", "image": "afrikanischer_elefant", "value": 5800.0, "display": "5,8 t"},
			{"name": "Schulbus", "image": "schulbus", "value": 12000.0, "display": "12 t"},
			{"name": "Blauwal", "image": "blauwal", "value": 140000.0, "display": "140 t"},
			{"name": "Freiheitsstatue (o. Sockel)", "image": "freiheitsstatue_ohne_sockel", "value": 204000.0, "display": "204 t"},
			{"name": "Eiffelturm", "image": "eiffelturm", "value": 10100000.0, "display": "10.100 t"}
		]
	},
	{
		"folder": "02_harry_potter_bildschirmzeit",
		"title": "Bildschirmzeit in Harry Potter (alle 8 Filme)",
		"low_label": "WENIG BILDSCHIRMZEIT",
		"high_label": "VIEL BILDSCHIRMZEIT",
		"items": [
			{"name": "Lucius Malfoy", "image": "lucius_malfoy", "value": 11.0, "display": "11 Min."},
			{"name": "Molly Weasley", "image": "molly_weasley", "value": 14.0, "display": "14 Min."},
			{"name": "Dobby", "image": "dobby", "value": 15.5, "display": "15,5 Min."},
			{"name": "Bellatrix Lestrange", "image": "bellatrix_lestrange", "value": 17.0, "display": "17 Min."},
			{"name": "Luna Lovegood", "image": "luna_lovegood", "value": 19.0, "display": "19 Min."},
			{"name": "Dolores Umbridge", "image": "dolores_umbridge", "value": 22.0, "display": "22 Min."},
			{"name": "Sirius Black", "image": "sirius_black", "value": 25.0, "display": "25 Min."},
			{"name": "Neville Longbottom", "image": "neville_longbottom", "value": 28.0, "display": "28 Min."},
			{"name": "Ginny Weasley", "image": "ginny_weasley", "value": 30.0, "display": "30 Min."},
			{"name": "Draco Malfoy", "image": "draco_malfoy", "value": 32.0, "display": "32 Min."},
			{"name": "Lord Voldemort", "image": "lord_voldemort", "value": 37.0, "display": "37 Min."},
			{"name": "Severus Snape", "image": "severus_snape", "value": 43.0, "display": "43 Min."},
			{"name": "Rubeus Hagrid", "image": "rubeus_hagrid", "value": 46.0, "display": "46 Min."},
			{"name": "Albus Dumbledore", "image": "albus_dumbledore", "value": 77.0, "display": "77 Min."},
			{"name": "Hermine Granger", "image": "hermine_granger", "value": 205.0, "display": "205 Min."},
			{"name": "Ron Weasley", "image": "ron_weasley", "value": 212.0, "display": "212 Min."},
			{"name": "Harry Potter", "image": "harry_potter", "value": 539.0, "display": "539 Min."}
		]
	},
	{
		"folder": "03_spotify_hoerer",
		"title": "Spotify monatliche Hörer (weltweit)",
		"low_label": "WENIGER HÖRER",
		"high_label": "MEHR HÖRER",
		"items": [
			{"name": "Helene Fischer", "image": "helene_fischer", "value": 2.2, "display": "2,2 Mio."},
			{"name": "Apache 207", "image": "apache_207", "value": 4.6, "display": "4,6 Mio."},
			{"name": "Wolfgang Amadeus Mozart", "image": "mozart", "value": 6.8, "display": "6,8 Mio."},
			{"name": "Rammstein", "image": "rammstein", "value": 12.5, "display": "12,5 Mio."},
			{"name": "Hans Zimmer", "image": "hans_zimmer", "value": 17.5, "display": "17,5 Mio."},
			{"name": "Elvis Presley", "image": "elvis_presley", "value": 22.0, "display": "22 Mio."},
			{"name": "ABBA", "image": "abba", "value": 29.0, "display": "29 Mio."},
			{"name": "Nirvana", "image": "nirvana", "value": 36.0, "display": "36 Mio."},
			{"name": "Michael Jackson", "image": "michael_jackson", "value": 45.0, "display": "45 Mio."},
			{"name": "Queen", "image": "queen", "value": 51.0, "display": "51 Mio."},
			{"name": "Sia", "image": "sia", "value": 60.0, "display": "60 Mio."},
			{"name": "Ed Sheeran", "image": "ed_sheeran", "value": 76.0, "display": "76 Mio."},
			{"name": "Coldplay", "image": "coldplay", "value": 86.0, "display": "86 Mio."},
			{"name": "Taylor Swift", "image": "taylor_swift", "value": 94.0, "display": "94 Mio."},
			{"name": "Billie Eilish", "image": "billie_eilish", "value": 102.0, "display": "102 Mio."},
			{"name": "The Weeknd", "image": "the_weeknd", "value": 118.0, "display": "118 Mio."},
			{"name": "Bruno Mars", "image": "bruno_mars", "value": 136.0, "display": "136 Mio."}
		]
	},
	{
		"folder": "05_hoechstgeschwindigkeit",
		"title": "Höchstgeschwindigkeit von Tieren und Fahrzeugen",
		"low_label": "LANGSAM",
		"high_label": "SCHNELL",
		"items": [
			{"name": "Weinbergschnecke", "image": "weinbergschnecke", "value": 0.05, "display": "0,05 km/h"},
			{"name": "Faultier", "image": "faultier", "value": 0.27, "display": "0,27 km/h"},
			{"name": "Mensch (Gehtempo)", "image": "mensch_gehtempo", "value": 5.0, "display": "5 km/h"},
			{"name": "Fahrrad (gemütlich)", "image": "fahrrad_gemuetlich", "value": 18.0, "display": "18 km/h"},
			{"name": "Mensch (Sprint Weltrekord)", "image": "mensch_sprint", "value": 44.7, "display": "44,7 km/h"},
			{"name": "Afrikanischer Strauß", "image": "afrikanischer_strauss", "value": 70.0, "display": "70 km/h"},
			{"name": "Gepard", "image": "gepard", "value": 115.0, "display": "115 km/h"},
			{"name": "ICE 3 (Regelbetrieb)", "image": "ice_3", "value": 300.0, "display": "300 km/h"},
			{"name": "Wanderfalke (Sturzflug)", "image": "wanderfalke", "value": 322.0, "display": "322 km/h"},
			{"name": "Formel 1 Rennwagen", "image": "formel_1_rennwagen", "value": 372.0, "display": "372 km/h"},
			{"name": "Bugatti Chiron Super Sport", "image": "bugatti_chiron", "value": 490.0, "display": "490 km/h"},
			{"name": "Passagierflugzeug (Reiseflug)", "image": "passagierflugzeug", "value": 900.0, "display": "900 km/h"},
			{"name": "Schallgeschwindigkeit (Luft)", "image": "schallgeschwindigkeit", "value": 1235.0, "display": "1.235 km/h"},
			{"name": "Concorde (Überschall)", "image": "concorde", "value": 2179.0, "display": "2.179 km/h"},
			{"name": "Gewehrkugel", "image": "gewehrkugel", "value": 3200.0, "display": "3.200 km/h"},
			{"name": "ISS Raumstation", "image": "iss_raumstation", "value": 27600.0, "display": "27.600 km/h"},
			{"name": "Erde um die Sonne", "image": "erde_um_die_sonne", "value": 107000.0, "display": "107.000 km/h"}
		]
	},
	{
		"folder": "06_videospiele_jahr",
		"title": "Erscheinungsjahr berühmter Videospiele",
		"low_label": "FRÜHER",
		"high_label": "SPÄTER",
		"items": [
			{"name": "Pong", "image": "pong", "value": 1972.0, "display": "1972"},
			{"name": "Space Invaders", "image": "space_invaders", "value": 1978.0, "display": "1978"},
			{"name": "Pac Man", "image": "pac_man", "value": 1980.0, "display": "1980"},
			{"name": "Tetris", "image": "tetris", "value": 1984.0, "display": "1984"},
			{"name": "Super Mario Bros.", "image": "super_mario_bros", "value": 1985.0, "display": "1985"},
			{"name": "The Legend of Zelda", "image": "legend_of_zelda", "value": 1986.0, "display": "1986"},
			{"name": "Sonic the Hedgehog", "image": "sonic", "value": 1991.0, "display": "1991"},
			{"name": "Super Mario Kart", "image": "super_mario_kart", "value": 1992.0, "display": "1992"},
			{"name": "Pokémon Rot & Grün", "image": "pokemon_rot_gruen", "value": 1996.0, "display": "1996"},
			{"name": "Grand Theft Auto III", "image": "gta_3", "value": 2001.0, "display": "2001"},
			{"name": "World of Warcraft", "image": "world_of_warcraft", "value": 2004.0, "display": "2004"},
			{"name": "Minecraft", "image": "minecraft", "value": 2009.0, "display": "2009"},
			{"name": "GTA V", "image": "gta_5", "value": 2013.0, "display": "2013"},
			{"name": "The Witcher 3", "image": "the_witcher_3", "value": 2015.0, "display": "2015"},
			{"name": "Fortnite Battle Royale", "image": "fortnite", "value": 2017.0, "display": "2017"},
			{"name": "Among Us", "image": "among_us", "value": 2018.0, "display": "2018"},
			{"name": "Elden Ring", "image": "elden_ring", "value": 2022.0, "display": "2022"}
		]
	},
	{
		"folder": "07_bauwerke_und_berge",
		"title": "Höhe berühmter Bauwerke und Berge",
		"low_label": "NIEDRIG",
		"high_label": "HOCH",
		"items": [
			{"name": "Schiefer Turm von Pisa", "image": "schiefer_turm_pisa", "value": 56.0, "display": "56 m"},
			{"name": "Freiheitsstatue (m. Sockel)", "image": "freiheitsstatue_mit_sockel", "value": 93.0, "display": "93 m"},
			{"name": "Big Ben", "image": "big_ben", "value": 96.0, "display": "96 m"},
			{"name": "Kölner Dom", "image": "koelner_dom", "value": 157.0, "display": "157 m"},
			{"name": "Ulmer Münster", "image": "ulmer_muenster", "value": 161.5, "display": "161,5 m"},
			{"name": "Eiffelturm", "image": "eiffelturm", "value": 330.0, "display": "330 m"},
			{"name": "Berliner Fernsehturm", "image": "berliner_fernsehturm", "value": 368.0, "display": "368 m"},
			{"name": "Empire State Building", "image": "empire_state_building", "value": 443.0, "display": "443 m"},
			{"name": "One World Trade Center", "image": "one_world_trade_center", "value": 541.0, "display": "541 m"},
			{"name": "Burj Khalifa", "image": "burj_khalifa", "value": 828.0, "display": "828 m"},
			{"name": "Brocken (Harz)", "image": "brocken", "value": 1141.0, "display": "1.141 m"},
			{"name": "Feldberg (Schwarzwald)", "image": "feldberg", "value": 1493.0, "display": "1.493 m"},
			{"name": "Zugspitze", "image": "zugspitze", "value": 2962.0, "display": "2.962 m"},
			{"name": "Mont Blanc", "image": "mont_blanc", "value": 4808.0, "display": "4.808 m"},
			{"name": "Kilimandscharo", "image": "kilimandscharo", "value": 5895.0, "display": "5.895 m"},
			{"name": "Mount Everest", "image": "mount_everest", "value": 8848.0, "display": "8.848 m"},
			{"name": "Olympus Mons (Mars)", "image": "olympus_mons", "value": 21900.0, "display": "21.900 m"}
		]
	},
	{
		"folder": "08_staedte_einwohner",
		"title": "Einwohnerzahl bekannter Städte",
		"low_label": "WENIGER EINWOHNER",
		"high_label": "MEHR EINWOHNER",
		"items": [
			{"name": "Vaduz (Liechtenstein)", "image": "vaduz", "value": 5800.0, "display": "5.800"},
			{"name": "Rothenburg ob der Tauber", "image": "rothenburg_ob_der_tauber", "value": 11500.0, "display": "11.500"},
			{"name": "Monaco", "image": "monaco", "value": 38000.0, "display": "38.000"},
			{"name": "Trier", "image": "trier", "value": 112000.0, "display": "112.000"},
			{"name": "Zürich", "image": "zuerich", "value": 430000.0, "display": "430.000"},
			{"name": "Dresden", "image": "dresden", "value": 565000.0, "display": "565.000"},
			{"name": "Frankfurt am Main", "image": "frankfurt_am_main", "value": 775000.0, "display": "775.000"},
			{"name": "Köln", "image": "koeln", "value": 1090000.0, "display": "1,09 Mio."},
			{"name": "München", "image": "muenchen", "value": 1510000.0, "display": "1,51 Mio."},
			{"name": "Barcelona", "image": "barcelona", "value": 1660000.0, "display": "1,66 Mio."},
			{"name": "Wien", "image": "wien", "value": 2010000.0, "display": "2,01 Mio."},
			{"name": "Rom", "image": "rom", "value": 2750000.0, "display": "2,75 Mio."},
			{"name": "Berlin", "image": "berlin", "value": 3780000.0, "display": "3,78 Mio."},
			{"name": "New York City", "image": "new_york_city", "value": 8300000.0, "display": "8,3 Mio."},
			{"name": "London", "image": "london", "value": 8900000.0, "display": "8,9 Mio."},
			{"name": "Tokio (Präfektur)", "image": "tokio", "value": 14100000.0, "display": "14,1 Mio."},
			{"name": "Shanghai", "image": "shanghai", "value": 24900000.0, "display": "24,9 Mio."}
		]
	},
	{
		"folder": "09_tiere_lebenserwartung",
		"title": "Durchschnittliche Lebenserwartung von Tieren",
		"low_label": "KURZ",
		"high_label": "LANG",
		"items": [
			{"name": "Eintagsfliege (erwachsen)", "image": "eintagsfliege", "value": 0.003, "display": "1 Tag"},
			{"name": "Fruchtfliege", "image": "fruchtfliege", "value": 0.12, "display": "45 Tage"},
			{"name": "Hausmaus (wild)", "image": "hausmaus", "value": 1.5, "display": "1,5 Jahre"},
			{"name": "Goldhamster", "image": "goldhamster", "value": 2.5, "display": "2,5 Jahre"},
			{"name": "Kaninchen", "image": "kaninchen", "value": 9.0, "display": "9 Jahre"},
			{"name": "Hund (Mittelwert)", "image": "hund", "value": 12.0, "display": "12 Jahre"},
			{"name": "Hauskatze", "image": "hauskatze", "value": 15.0, "display": "15 Jahre"},
			{"name": "Pferd", "image": "pferd", "value": 27.0, "display": "27 Jahre"},
			{"name": "Schimpanse", "image": "schimpanse", "value": 45.0, "display": "45 Jahre"},
			{"name": "Afrikanischer Elefant", "image": "afrikanischer_elefant", "value": 65.0, "display": "65 Jahre"},
			{"name": "Alligator", "image": "alligator", "value": 72.0, "display": "72 Jahre"},
			{"name": "Blauwal", "image": "blauwal", "value": 85.0, "display": "85 Jahre"},
			{"name": "Galápagos Riesenschildkröte", "image": "galapagos_riesenschildkroete", "value": 150.0, "display": "150 Jahre"},
			{"name": "Grönlandwal", "image": "groenlandwal", "value": 200.0, "display": "200 Jahre"},
			{"name": "Koi Karpfen (Rekord)", "image": "koi_karpfen", "value": 226.0, "display": "226 Jahre"},
			{"name": "Grönlandhai", "image": "groenlandhai", "value": 390.0, "display": "390 Jahre"},
			{"name": "Islandmuschel (Ming)", "image": "islandmuschel", "value": 507.0, "display": "507 Jahre"}
		]
	},
	{
		"folder": "10_laender_flaeche",
		"title": "Fläche von Ländern",
		"low_label": "KLEIN",
		"high_label": "GROSS",
		"items": [
			{"name": "Vatikanstadt", "image": "vatikanstadt", "value": 0.49, "display": "0,49 km²"},
			{"name": "Monaco", "image": "monaco", "value": 2.02, "display": "2,02 km²"},
			{"name": "San Marino", "image": "san_marino", "value": 61.0, "display": "61 km²"},
			{"name": "Liechtenstein", "image": "liechtenstein", "value": 160.0, "display": "160 km²"},
			{"name": "Malta", "image": "malta", "value": 316.0, "display": "316 km²"},
			{"name": "Luxemburg", "image": "luxemburg", "value": 2586.0, "display": "2.586 km²"},
			{"name": "Schweiz", "image": "schweiz", "value": 41285.0, "display": "41.285 km²"},
			{"name": "Österreich", "image": "oesterreich", "value": 83879.0, "display": "83.879 km²"},
			{"name": "Island", "image": "island", "value": 103000.0, "display": "103.000 km²"},
			{"name": "Großbritannien (UK)", "image": "grossbritannien", "value": 243610.0, "display": "243.610 km²"},
			{"name": "Deutschland", "image": "deutschland", "value": 357592.0, "display": "357.592 km²"},
			{"name": "Spanien", "image": "spanien", "value": 505990.0, "display": "505.990 km²"},
			{"name": "Frankreich (Europa)", "image": "frankreich", "value": 551695.0, "display": "551.695 km²"},
			{"name": "Indien", "image": "indien", "value": 3287263.0, "display": "3,29 Mio. km²"},
			{"name": "Australien", "image": "australien", "value": 7692024.0, "display": "7,69 Mio. km²"},
			{"name": "USA", "image": "usa", "value": 9833517.0, "display": "9,83 Mio. km²"},
			{"name": "Russland", "image": "russland", "value": 17098242.0, "display": "17,1 Mio. km²"}
		]
	}
]

class PoolItemCard extends PanelContainer:
	var item_name: String = ""
	var on_select: Callable
	var preview_builder: Callable

	func _gui_input(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if on_select.is_valid():
				on_select.call(item_name)

	func _get_drag_data(_at_position: Vector2):
		if item_name == "":
			return null
		if preview_builder.is_valid():
			var preview = preview_builder.call(item_name)
			if preview is Control:
				set_drag_preview(preview)
		return {"type": "in_reih_item", "name": item_name}

class TimelineSlotButton extends Button:
	var slot_idx: int = 0
	var on_place: Callable
	var normal_style: StyleBoxFlat
	var hover_style: StyleBoxFlat
	var drag_hover_style: StyleBoxFlat
	var _drag_hovered: bool = false

	func _ready():
		pressed.connect(func():
			AudioManager.play_sfx("button_press")
			if on_place.is_valid():
				on_place.call(slot_idx, "")
		)

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		var ok: bool = (data is Dictionary and data.get("type") == "in_reih_item")
		if ok and not _drag_hovered:
			_drag_hovered = true
			if drag_hover_style:
				add_theme_stylebox_override("normal", drag_hover_style)
				add_theme_stylebox_override("hover", drag_hover_style)
		return ok

	func _drop_data(_at_position: Vector2, data: Variant):
		_reset_drag_hover()
		if data is Dictionary and data.get("type") == "in_reih_item":
			if on_place.is_valid():
				AudioManager.play_sfx("button_press")
				on_place.call(slot_idx, str(data.get("name", "")))

	func _notification(what: int):
		if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			_reset_drag_hover()

	func _reset_drag_hover():
		if _drag_hovered:
			_drag_hovered = false
			if normal_style:
				add_theme_stylebox_override("normal", normal_style)
			if hover_style:
				add_theme_stylebox_override("hover", hover_style)

class TimelineItemCard extends PanelContainer:
	var card_idx: int = 0
	var allow_drop: bool = false
	var on_place: Callable

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		if not allow_drop:
			return false
		return data is Dictionary and data.get("type") == "in_reih_item"

	func _drop_data(at_position: Vector2, data: Variant):
		if not allow_drop:
			return
		if data is Dictionary and data.get("type") == "in_reih_item":
			var target_slot: int = card_idx if at_position.x < size.x * 0.5 else card_idx + 1
			if on_place.is_valid():
				AudioManager.play_sfx("button_press")
				on_place.call(target_slot, str(data.get("name", "")))

enum GamePhase {
	INTRO,
	PLAYING,
	ROUND_REVEAL,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_round: int = 0
var is_deathmatch: bool = false
var deathmatch_round: int = 0

var available_categories: Array[Dictionary] = []
var current_category: Dictionary = {}

var team_order: Array[String] = []
var team_states: Dictionary = {} # { team_name: { "team", "score", "lives", "in_deathmatch" } }

var placed_cards: Array[Dictionary] = [] # Sortiert nach value; { "name", "image", "value", "display", "status", "team_name", "team_color" }
var remaining_pool: Array[Dictionary] = [] # Bis zu 16 noch nicht eingeordnete Dinge (gemischt)
var discarded_names: Dictionary = {} # { item_name: team_name }
var selected_pool_name: String = ""
var active_team_idx: int = 0
var last_placed_name: String = ""
var round_summary: String = ""
var pending_next_action: String = "next_round" # "next_round", "deathmatch", "victory"

var _item_texture_cache: Dictionary = {} # { "folder/key": Texture2D or null }
var _pool_card_nodes: Dictionary = {} # { item_name: PoolItemCard }
var _scroll_tween: Tween = null
var _scroll_target_x: float = 0.0

@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainMargin/MainVBox/TopHeader/ScoreContainer

@onready var low_end_label = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/HeaderRow/LowEndLabel
@onready var category_title_label = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/HeaderRow/CategoryTitleLabel
@onready var high_end_label = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/HeaderRow/RightHeaderBox/HighEndLabel
@onready var feedback_label = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/FeedbackLabel
@onready var btn_scroll_left = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/ScrollRow/BtnScrollLeft
@onready var timeline_scroll = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/ScrollRow/TimelineScroll
@onready var timeline_track = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/ScrollRow/TimelineScroll/TimelineTrack
@onready var btn_scroll_right = $GameplayContainer/MainMargin/MainVBox/TimelinePanel/VBox/ScrollRow/BtnScrollRight

@onready var pool_header_label = $GameplayContainer/MainMargin/MainVBox/PoolPanel/VBox/PoolHeaderLabel
@onready var pool_center = $GameplayContainer/MainMargin/MainVBox/PoolPanel/VBox/PoolCenter
@onready var pool_grid = $GameplayContainer/MainMargin/MainVBox/PoolPanel/VBox/PoolCenter/PoolGrid
@onready var reveal_info_box = $GameplayContainer/MainMargin/MainVBox/PoolPanel/VBox/RevealInfoBox
@onready var reveal_info_label = $GameplayContainer/MainMargin/MainVBox/PoolPanel/VBox/RevealInfoBox/RevealInfoLabel
@onready var btn_continue = $GameplayContainer/MainMargin/MainVBox/PoolPanel/VBox/BtnContinue

@onready var teams_container = $GameplayContainer/MainMargin/MainVBox/TeamsContainer
@onready var winner_overlay = $MinigameWinnerOverlay

func _ready():
	AudioManager.play_music("in_reih_und_glied")
	NetworkManager.client_connected.connect(_on_client_connected)

	_init_teams()
	_load_gameplay_background()
	_connect_signals()
	_connect_buttons_sfx(self)

	current_phase = GamePhase.INTRO
	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
	if gameplay_dim:
		gameplay_dim.visible = false
	intro_container.visible = true
	gameplay_container.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_setup_intro_scroll()
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "In Reih und Glied",
		"message": "Erkläre die Regeln... Warten auf Start."
	})

func _exit_tree():
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _input(event: InputEvent):
	if current_phase != GamePhase.PLAYING and current_phase != GamePhase.ROUND_REVEAL:
		return
	if not is_instance_valid(timeline_scroll) or not gameplay_container.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if timeline_scroll.get_global_rect().has_point(get_global_mouse_position()):
				var step: float = -240.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 240.0
				_scroll_timeline_by(step)
				get_viewport().set_input_as_handled()

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _load_image_from_bytes(path: String, bytes: PackedByteArray) -> Texture2D:
	if bytes.is_empty():
		return null
	var ext: String = path.get_extension().to_lower()
	var img = Image.new()
	var err: int = ERR_INVALID_DATA
	if ext == "png":
		err = img.load_png_from_buffer(bytes)
	elif ext == "jpg" or ext == "jpeg":
		err = img.load_jpg_from_buffer(bytes)
	elif ext == "webp":
		err = img.load_webp_from_buffer(bytes)
	if err == OK:
		return ImageTexture.create_from_image(img)
	return null

func _load_texture_safe(res_path: String) -> Texture2D:
	if FileAccess.file_exists(res_path):
		var bytes = FileAccess.get_file_as_bytes(res_path)
		var tex = _load_image_from_bytes(res_path, bytes)
		if tex != null:
			return tex
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	return null

func _get_item_texture(folder: String, image_key: String) -> Texture2D:
	if folder == "" or image_key == "":
		return null
	var cache_key: String = "%s/%s" % [folder, image_key]
	if _item_texture_cache.has(cache_key):
		return _item_texture_cache[cache_key]

	var found: Texture2D = null
	for ext in IMAGE_EXTENSIONS:
		var path: String = "%s/%s/%s.%s" % [ITEMS_BASE_DIR, folder, image_key, ext]
		found = _load_texture_safe(path)
		if found != null:
			break

	_item_texture_cache[cache_key] = found
	return found

func _load_gameplay_background():
	if not gameplay_bg:
		return
	var tex = _load_texture_safe("res://assets/minigames/in_reih_und_glied/in_reih_und_glied_bg.png")
	if tex == null:
		tex = _load_texture_safe("res://assets/minigames/in_reih_und_glied/in_reih_und_glied_bg.jpg")
	if tex != null:
		gameplay_bg.texture = tex

func _init_teams():
	var raw_teams: Array = NetworkManager.computed_teams.duplicate(true)
	if raw_teams.is_empty():
		raw_teams = [
			{"name": "Team Rot", "color": Color(0.95, 0.3, 0.3), "players": [{"name": "Spieler 1", "id": 1, "character": "Cedric"}]},
			{"name": "Team Blau", "color": Color(0.3, 0.6, 1.0), "players": [{"name": "Spieler 2", "id": 2, "character": "Luca"}]},
			{"name": "Team Grün", "color": Color(0.3, 0.85, 0.45), "players": [{"name": "Spieler 3", "id": 3, "character": "Anna"}]}
		]

	team_order.clear()
	team_states.clear()
	for t in raw_teams:
		var t_name: String = t.get("name", "Team")
		team_order.append(t_name)
		team_states[t_name] = {
			"team": t,
			"score": 0,
			"lives": MAX_LIVES,
			"in_deathmatch": false
		}

func _connect_signals():
	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_continue:
		btn_continue.pressed.connect(_on_continue_pressed)
	if btn_scroll_left:
		btn_scroll_left.pressed.connect(func(): _scroll_timeline_by(-360.0))
	if btn_scroll_right:
		btn_scroll_right.pressed.connect(func(): _scroll_timeline_by(360.0))

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)

# ==============================================================================
# SPIELSTART & RUNDENABLAUF
# ==============================================================================

func _on_start_game_pressed():
	intro_container.visible = false
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	gameplay_container.visible = true
	available_categories = CATEGORY_POOL.duplicate(true)
	available_categories.shuffle()

	current_round = 0
	is_deathmatch = false
	deathmatch_round = 0
	_start_new_round()

func _start_new_round():
	current_round += 1
	if is_deathmatch:
		deathmatch_round += 1

	if available_categories.is_empty():
		available_categories = CATEGORY_POOL.duplicate(true)
		available_categories.shuffle()
	current_category = available_categories.pop_front()

	# Leben zurücksetzen
	var active_indices: Array[int] = []
	for i in range(team_order.size()):
		var t_name: String = team_order[i]
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not st["in_deathmatch"]:
			st["lives"] = 0
		else:
			st["lives"] = MAX_LIVES
			active_indices.append(i)

	if active_indices.is_empty():
		_finish_minigame()
		return

	# Mittleres Element (Index 8 von 17) als sichtbare Startkarte in den Strahl legen
	var items: Array = current_category.get("items", [])
	placed_cards.clear()
	remaining_pool.clear()
	discarded_names.clear()
	selected_pool_name = ""
	last_placed_name = ""

	var anchor_raw: Dictionary = items[8]
	placed_cards.append({
		"name": str(anchor_raw["name"]),
		"image": str(anchor_raw.get("image", "")),
		"value": float(anchor_raw["value"]),
		"display": str(anchor_raw["display"]),
		"status": "anchor",
		"team_name": "Mitte",
		"team_color": Color(1.0, 0.85, 0.25)
	})

	for idx in range(items.size()):
		if idx != 8:
			remaining_pool.append(items[idx].duplicate(true))
	remaining_pool.shuffle()

	active_team_idx = active_indices[(current_round - 1) % active_indices.size()]
	current_phase = GamePhase.PLAYING

	var start_team: String = team_order[active_team_idx]
	feedback_label.text = "%s beginnt! Wählt eines der 16 Dinge aus und ordnet es im Strahl ein." % start_team
	feedback_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))

	_scroll_target_x = 0.0
	if timeline_scroll:
		timeline_scroll.scroll_horizontal = 0

	_update_all_ui()
	_sync_all_phones()

func _get_alive_team_indices() -> Array[int]:
	var res: Array[int] = []
	for i in range(team_order.size()):
		var st: Dictionary = team_states[team_order[i]]
		if is_deathmatch and not st["in_deathmatch"]:
			continue
		if int(st["lives"]) > 0:
			res.append(i)
	return res

func _advance_to_next_alive_team():
	var n: int = team_order.size()
	for offset in range(1, n + 1):
		var idx: int = (active_team_idx + offset) % n
		var st: Dictionary = team_states[team_order[idx]]
		if is_deathmatch and not st["in_deathmatch"]:
			continue
		if int(st["lives"]) > 0:
			active_team_idx = idx
			return

func _on_pool_item_selected(item_name: String):
	if current_phase != GamePhase.PLAYING:
		return
	selected_pool_name = item_name
	_refresh_pool_card_styles()
	var active_name: String = team_order[active_team_idx]
	feedback_label.text = "%s wählt '%s': Klicke auf ein + im Strahl (oder ziehe das Ding dorthin)." % [active_name, item_name]
	feedback_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))

func _attempt_place_item(slot_idx: int, forced_item_name: String = ""):
	if current_phase != GamePhase.PLAYING:
		return

	var target_name: String = forced_item_name if forced_item_name != "" else selected_pool_name
	if target_name == "":
		feedback_label.text = "Bitte zuerst unten eines der Dinge anklicken oder direkt in den Strahl ziehen!"
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
		return

	var chosen_idx: int = -1
	for i in range(remaining_pool.size()):
		if str(remaining_pool[i].get("name", "")) == target_name:
			chosen_idx = i
			break
	if chosen_idx == -1:
		return

	var chosen_item: Dictionary = remaining_pool[chosen_idx]
	selected_pool_name = ""

	var active_name: String = team_order[active_team_idx]
	var active_st: Dictionary = team_states[active_name]
	var active_col: Color = active_st["team"].get("color", Color.WHITE)
	var card_name: String = str(chosen_item.get("name", ""))
	var card_img: String = str(chosen_item.get("image", ""))
	var card_val: float = float(chosen_item.get("value", 0.0))
	var card_disp: String = str(chosen_item.get("display", ""))

	var left_ok: bool = (slot_idx == 0) or (float(placed_cards[slot_idx - 1]["value"]) <= card_val)
	var right_ok: bool = (slot_idx == placed_cards.size()) or (card_val <= float(placed_cards[slot_idx]["value"]))
	var is_correct: bool = left_ok and right_ok

	var outcome_msg: String = ""
	if is_correct:
		remaining_pool.remove_at(chosen_idx)
		discarded_names.erase(card_name)
		placed_cards.insert(slot_idx, {
			"name": card_name,
			"image": card_img,
			"value": card_val,
			"display": card_disp,
			"status": "correct",
			"team_name": active_name,
			"team_color": active_col
		})
		last_placed_name = card_name
		AudioManager.play_sfx("transformation")
		outcome_msg = "RICHTIG! %s ordnet '%s' passend ein." % [active_name, card_name]
		feedback_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	else:
		active_st["lives"] = maxi(0, int(active_st["lives"]) - 1)
		discarded_names[card_name] = active_name
		last_placed_name = ""
		if int(active_st["lives"]) <= 0:
			AudioManager.play_sfx("bye_bye")
			outcome_msg = "FALSCH! '%s' bleibt in der Auswahl (%s hat keine Leben mehr)." % [card_name, active_name]
		else:
			AudioManager.play_sfx("missed_punch")
			outcome_msg = "FALSCH! '%s' bleibt in der Auswahl (%s verliert 1 Leben)." % [card_name, active_name]
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))

	# Prüfen, ob die Runde endet
	var alive: Array[int] = _get_alive_team_indices()
	if alive.size() <= 1:
		var win_names: Array[String] = []
		for idx in alive:
			var w_name: String = team_order[idx]
			team_states[w_name]["score"] += 1
			win_names.append(w_name)
		var win_text: String = "%s überlebt als einziges Team (+1 Punkt)!" % win_names[0] if not win_names.is_empty() else "Kein Team überlebt!"
		var end_summary: String = win_text
		if not is_correct:
			end_summary = "'%s' war falsch (%s scheidet aus). %s" % [card_name, active_name, win_text]
		_enter_round_reveal(end_summary)
		return

	if remaining_pool.is_empty():
		var max_lives: int = -1
		for idx in alive:
			max_lives = maxi(max_lives, int(team_states[team_order[idx]]["lives"]))
		var winners: Array[String] = []
		for idx in alive:
			var w_name: String = team_order[idx]
			if int(team_states[w_name]["lives"]) == max_lives:
				team_states[w_name]["score"] += 1
				winners.append(w_name)
		var win_line: String = ""
		if winners.size() == 1:
			win_line = "%s hat die meisten Leben (%d) und erhält +1 Punkt!" % [winners[0], max_lives]
		else:
			win_line = "Gleichstand mit %d Leben: %s erhalten je +1 Punkt!" % [max_lives, ", ".join(winners)]
		_enter_round_reveal("%s %s" % [outcome_msg, win_line])
		return

	# Nächstes noch lebendes Team ist dran
	_advance_to_next_alive_team()
	var next_name: String = team_order[active_team_idx]
	feedback_label.text = "%s Jetzt wählt %s das nächste Ding." % [outcome_msg, next_name]

	_update_all_ui()
	_sync_all_phones()
	if is_correct:
		_focus_timeline_card_delayed(card_name)

func _enter_round_reveal(summary_text: String):
	current_phase = GamePhase.ROUND_REVEAL
	round_summary = summary_text
	selected_pool_name = ""
	AudioManager.play_sfx("confetti_pop")

	var leaders: Array[String] = _get_leading_teams_for_victory()
	var top_score: int = _get_highest_score()

	if is_deathmatch:
		if leaders.size() == 1:
			pending_next_action = "victory"
		else:
			pending_next_action = "deathmatch"
	else:
		if top_score >= POINTS_TO_WIN:
			if leaders.size() == 1:
				pending_next_action = "victory"
			else:
				pending_next_action = "deathmatch"
		else:
			pending_next_action = "next_round"

	feedback_label.text = "Alle 17 Werte im Strahl aufgedeckt!"
	feedback_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))

	_scroll_target_x = 0.0
	_update_all_ui()
	_sync_all_phones()

func _on_continue_pressed():
	if current_phase != GamePhase.ROUND_REVEAL:
		return
	if pending_next_action == "victory":
		_finish_minigame()
	elif pending_next_action == "deathmatch":
		var leaders: Array[String] = _get_leading_teams_for_victory()
		is_deathmatch = true
		for t_name in team_order:
			team_states[t_name]["in_deathmatch"] = (t_name in leaders)
		AudioManager.play_sfx("warning")
		_start_new_round()
	else:
		_start_new_round()

func _get_highest_score() -> int:
	var best: int = -1
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not st["in_deathmatch"]:
			continue
		best = maxi(best, int(st["score"]))
	return best

func _get_leading_teams_for_victory() -> Array[String]:
	var best: int = _get_highest_score()
	var res: Array[String] = []
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not st["in_deathmatch"]:
			continue
		if int(st["score"]) == best:
			res.append(t_name)
	return res

func _finish_minigame():
	current_phase = GamePhase.VICTORY
	var leaders: Array[String] = _get_leading_teams_for_victory()
	var win_name: String = leaders[0] if not leaders.is_empty() else team_order[0]
	var win_st: Dictionary = team_states[win_name]
	var win_team: Dictionary = win_st["team"]

	var points: int = 2
	if NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == win_team.get("color"):
			points = 3

		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": win_team.get("color"),
			"points": points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}

		for p in win_team.get("players", []):
			var pid: int = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points

	if winner_overlay:
		var sub: String = "%s gewinnt mit %d Punkten! (+%d Punkte für das Spielbrett)" % [win_name, int(win_st["score"]), points]
		winner_overlay.setup_winner(win_team, points, sub)

# ==============================================================================
# UI AUFBAU: SCOREBOARD OBEN, HORIZONTALER STRAHL, 16er POOL, TEAM-CARDS UNTEN
# ==============================================================================

func _update_all_ui():
	_update_scoreboard_ui()
	_update_timeline_header_ui()
	_rebuild_timeline_ui()
	_rebuild_pool_ui()
	_update_teams_bar_ui()

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)
		var score: int = int(st["score"])

		var badge = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", style)

		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)

		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = col
		hbox.add_child(dot)

		var lbl_name = Label.new()
		lbl_name.text = t_name
		lbl_name.add_theme_color_override("font_color", col)
		lbl_name.add_theme_font_size_override("font_size", 19)
		lbl_name.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.96))
		lbl_name.add_theme_constant_override("outline_size", 4)
		hbox.add_child(lbl_name)

		var sep = ColorRect.new()
		sep.custom_minimum_size = Vector2(2, 18)
		sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sep.color = Color(1, 1, 1, 0.25)
		hbox.add_child(sep)

		var lbl_pts = Label.new()
		lbl_pts.text = "%d / %d Pkt" % [score, POINTS_TO_WIN]
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 19)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 4)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		if is_deathmatch and not st["in_deathmatch"]:
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)
		score_container.add_child(badge)

func _update_timeline_header_ui():
	var cat_title: String = str(current_category.get("title", "Kategorie"))
	var low_lbl: String = str(current_category.get("low_label", "WENIG"))
	var high_lbl: String = str(current_category.get("high_label", "VIEL"))

	if is_deathmatch:
		category_title_label.text = "DEATHMATCH (%d): %s" % [deathmatch_round, cat_title]
		category_title_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
	else:
		category_title_label.text = "RUNDE %d: %s" % [current_round, cat_title]
		category_title_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))

	low_end_label.text = "LINKS: %s" % low_lbl
	high_end_label.text = "RECHTS: %s" % high_lbl

	if current_phase == GamePhase.ROUND_REVEAL:
		if pending_next_action == "victory":
			btn_continue.text = "SIEGEREHRUNG"
		elif pending_next_action == "deathmatch":
			btn_continue.text = "DEATHMATCH"
		else:
			btn_continue.text = "NÄCHSTE RUNDE"
		btn_continue.visible = true
	else:
		btn_continue.visible = false

func _rebuild_timeline_ui():
	for child in timeline_track.get_children():
		child.queue_free()

	var folder: String = str(current_category.get("folder", ""))

	if current_phase == GamePhase.ROUND_REVEAL:
		if _scroll_tween and _scroll_tween.is_valid():
			_scroll_tween.kill()
		if is_instance_valid(btn_scroll_left):
			btn_scroll_left.visible = false
		if is_instance_valid(btn_scroll_right):
			btn_scroll_right.visible = false
		if is_instance_valid(timeline_scroll):
			timeline_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			timeline_scroll.scroll_horizontal = 0
		timeline_track.add_theme_constant_override("separation", 3)
		var all_items: Array = current_category.get("items", [])
		var placed_map: Dictionary = {}
		for pc in placed_cards:
			placed_map[pc["name"]] = pc

		for idx in range(all_items.size()):
			var raw: Dictionary = all_items[idx]
			var item_name: String = str(raw["name"])
			var info: Dictionary = {
				"rank": idx + 1,
				"name": item_name,
				"image": str(raw.get("image", "")),
				"display": str(raw["display"]),
				"status": "unplayed",
				"team_name": "Rest",
				"team_color": Color(0.45, 0.5, 0.6)
			}
			if placed_map.has(item_name):
				var pc: Dictionary = placed_map[item_name]
				info["status"] = pc["status"]
				info["team_name"] = pc["team_name"]
				info["team_color"] = pc["team_color"]
			elif discarded_names.has(item_name):
				info["status"] = "discarded"
				info["team_name"] = "Falsch: %s" % str(discarded_names[item_name])
				info["team_color"] = Color(0.95, 0.35, 0.35)

			var reveal_card = _create_timeline_card(info, folder, idx, true, false)
			reveal_card.name = "Card_%d" % idx
			reveal_card.set_meta("item_name", item_name)
			timeline_track.add_child(reveal_card)
		return

	if is_instance_valid(timeline_scroll):
		timeline_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO

	# Laufende Runde: Einheitliche Kartengröße, kompakte + Slots dazwischen
	var k: int = placed_cards.size()
	var slot_w: int = 26 if k <= 10 else 22
	var sep: int = 4 if k <= 10 else 3
	timeline_track.add_theme_constant_override("separation", sep)

	for slot_idx in range(k + 1):
		timeline_track.add_child(_create_insert_button(slot_idx, slot_w, CARD_IMG_SIZE))
		if slot_idx < k:
			var card_node = _create_timeline_card(placed_cards[slot_idx], folder, slot_idx, false, true)
			card_node.set_meta("item_name", str(placed_cards[slot_idx].get("name", "")))
			timeline_track.add_child(card_node)
	_update_scroll_buttons_visibility_delayed()

func _create_insert_button(slot_idx: int, slot_w: int, slot_h: int) -> TimelineSlotButton:
	var btn = TimelineSlotButton.new()
	btn.slot_idx = slot_idx
	btn.on_place = _attempt_place_item
	btn.text = "+"
	btn.custom_minimum_size = Vector2(slot_w, slot_h)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.theme_type_variation = &"SmallPrimaryButton"
	btn.add_theme_font_size_override("font_size", 16 if slot_w <= 20 else 18)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal_s = StyleBoxFlat.new()
	normal_s.bg_color = Color(0.8666, 0.349, 0.09, 1)
	normal_s.border_color = Color(1, 0.9215, 0.6823, 1)
	normal_s.set_border_width_all(2)
	normal_s.set_corner_radius_all(4)
	normal_s.content_margin_left = 2.0
	normal_s.content_margin_right = 2.0
	normal_s.content_margin_top = 4.0
	normal_s.content_margin_bottom = 4.0
	normal_s.anti_aliasing = false

	var hover_s = normal_s.duplicate()
	hover_s.bg_color = Color(0.7666, 0.249, 0, 1)

	var pressed_s = normal_s.duplicate()
	pressed_s.bg_color = Color(0.7, 0.2, 0, 1)

	var drag_style = StyleBoxFlat.new()
	drag_style.bg_color = Color(0.98, 0.68, 0.14, 1.0)
	drag_style.border_color = Color(1.0, 0.96, 0.72, 1.0)
	drag_style.set_border_width_all(3)
	drag_style.set_corner_radius_all(5)
	drag_style.content_margin_left = 2.0
	drag_style.content_margin_right = 2.0
	drag_style.content_margin_top = 4.0
	drag_style.content_margin_bottom = 4.0
	drag_style.anti_aliasing = false

	btn.normal_style = normal_s
	btn.hover_style = hover_s
	btn.drag_hover_style = drag_style
	btn.add_theme_stylebox_override("normal", normal_s)
	btn.add_theme_stylebox_override("hover", hover_s)
	btn.add_theme_stylebox_override("pressed", pressed_s)

	return btn

func _format_card_item_name(raw_name: String) -> String:
	if CARD_LABEL_OVERRIDES.has(raw_name):
		return str(CARD_LABEL_OVERRIDES[raw_name])
	return raw_name

func _create_item_visual_vbox(item_name: String, folder: String, image_key: String, value_text: String, value_color: Color, name_font_size: int = 15, val_font_size: int = 13) -> VBoxContainer:
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var img_panel = PanelContainer.new()
	img_panel.custom_minimum_size = Vector2(CARD_IMG_SIZE, CARD_IMG_SIZE)
	img_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	img_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	img_panel.clip_contents = true
	img_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var img_style = StyleBoxFlat.new()
	img_style.bg_color = Color(0.04, 0.05, 0.09, 0.75)
	img_style.set_corner_radius_all(5)
	img_style.content_margin_left = 2.0
	img_style.content_margin_right = 2.0
	img_style.content_margin_top = 2.0
	img_style.content_margin_bottom = 2.0
	img_style.anti_aliasing = false
	img_panel.add_theme_stylebox_override("panel", img_style)

	var custom_tex: Texture2D = _get_item_texture(folder, image_key)
	var tex_rect = TextureRect.new()
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_tex != null:
		tex_rect.texture = custom_tex
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.clip_contents = true
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tex_rect.modulate = Color.WHITE
		img_panel.add_child(tex_rect)
	else:
		var icon_margin = MarginContainer.new()
		icon_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		icon_margin.add_theme_constant_override("margin_left", 12)
		icon_margin.add_theme_constant_override("margin_right", 12)
		icon_margin.add_theme_constant_override("margin_top", 12)
		icon_margin.add_theme_constant_override("margin_bottom", 12)
		icon_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.texture = PLACEHOLDER_ICON
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex_rect.modulate = Color(0.88, 0.92, 1.0, 0.85)
		icon_margin.add_child(tex_rect)
		img_panel.add_child(icon_margin)

	vbox.add_child(img_panel)

	var display_name: String = _format_card_item_name(item_name)
	var line_cnt: int = display_name.count("\n") + 1
	var eff_name_font: int = 12 if line_cnt >= 4 else (13 if (line_cnt >= 3 or display_name.length() > 16) else mini(name_font_size, 14))

	var name_lbl = Label.new()
	name_lbl.text = display_name
	name_lbl.custom_minimum_size = Vector2(0, 62)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.max_lines_visible = 4
	name_lbl.clip_text = false
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	name_lbl.add_theme_constant_override("line_spacing", -2)
	name_lbl.add_theme_font_size_override("font_size", eff_name_font)
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.98))
	name_lbl.add_theme_constant_override("outline_size", 3)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_lbl)

	var val_lbl = Label.new()
	val_lbl.text = value_text
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.clip_text = true
	val_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	val_lbl.add_theme_font_size_override("font_size", val_font_size)
	val_lbl.add_theme_color_override("font_color", value_color)
	val_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.98))
	val_lbl.add_theme_constant_override("outline_size", 3)
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(val_lbl)

	return vbox

func _create_timeline_card(card_data: Dictionary, folder: String, card_idx: int, reveal_all: bool, allow_drop: bool) -> TimelineItemCard:
	var status: String = str(card_data.get("status", "correct"))
	var item_name: String = str(card_data.get("name", ""))
	var image_key: String = str(card_data.get("image", ""))
	var is_new_highlight: bool = (not reveal_all and item_name == last_placed_name and status == "correct")

	var panel = TimelineItemCard.new()
	panel.card_idx = card_idx
	panel.allow_drop = allow_drop
	panel.on_place = _attempt_place_item
	panel.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_PASS if allow_drop else Control.MOUSE_FILTER_IGNORE

	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(7)
	style.content_margin_left = 3.0
	style.content_margin_right = 3.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	style.anti_aliasing = false

	if status == "anchor":
		style.bg_color = Color(0.16, 0.13, 0.05, 0.96)
		style.border_color = Color(1.0, 0.85, 0.25)
		style.set_border_width_all(3)
	elif is_new_highlight:
		style.bg_color = Color(0.08, 0.2, 0.11, 0.96)
		style.border_color = Color(0.45, 1.0, 0.55)
		style.set_border_width_all(4)
	else:
		style.bg_color = Color(0.09, 0.1, 0.13, 0.92)
		style.border_color = Color(0.48, 0.52, 0.6, 0.95)
		style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)

	var value_text: String = "???"
	var value_color: Color = Color(0.48, 0.82, 0.96, 0.8)
	if status == "anchor":
		value_text = str(card_data.get("display", ""))
		value_color = Color(1.0, 0.86, 0.28)
	elif reveal_all:
		value_text = str(card_data.get("display", ""))
		value_color = Color(0.42, 0.95, 1.0)

	var vbox = _create_item_visual_vbox(
		item_name,
		folder,
		image_key,
		value_text,
		value_color,
		15,
		13
	)
	panel.add_child(vbox)
	return panel

func _rebuild_pool_ui():
	for child in pool_grid.get_children():
		child.queue_free()
	_pool_card_nodes.clear()

	if current_phase == GamePhase.ROUND_REVEAL:
		pool_header_label.text = "Auflösung der Runde"
		pool_center.visible = false
		reveal_info_box.visible = true
		reveal_info_label.text = round_summary
		return

	pool_center.visible = true
	reveal_info_box.visible = false
	pool_header_label.text = "Noch nicht eingeordnete Dinge (%d übrig): Anklicken oder in den Strahl ziehen" % remaining_pool.size()

	var folder: String = str(current_category.get("folder", ""))
	for item in remaining_pool:
		var item_name: String = str(item.get("name", ""))
		var image_key: String = str(item.get("image", ""))
		var card = PoolItemCard.new()
		card.item_name = item_name
		card.on_select = _on_pool_item_selected
		card.preview_builder = _build_drag_preview
		card.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.mouse_filter = Control.MOUSE_FILTER_STOP

		var vbox = _create_item_visual_vbox(
			item_name,
			folder,
			image_key,
			"???",
			Color(0.48, 0.82, 0.96, 0.78),
			15,
			13
		)
		card.add_child(vbox)
		pool_grid.add_child(card)
		_pool_card_nodes[item_name] = card

	_refresh_pool_card_styles()

func _refresh_pool_card_styles():
	for item_name in _pool_card_nodes.keys():
		var card: PanelContainer = _pool_card_nodes[item_name]
		if not is_instance_valid(card):
			continue
		var is_sel: bool = (item_name == selected_pool_name)
		var style = StyleBoxFlat.new()
		style.set_corner_radius_all(7)
		style.content_margin_left = 4.0
		style.content_margin_right = 4.0
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
		style.anti_aliasing = false
		if is_sel:
			style.bg_color = Color(0.22, 0.18, 0.06, 0.98)
			style.border_color = Color(1.0, 0.86, 0.25)
			style.set_border_width_all(4)
		else:
			style.bg_color = Color(0.08, 0.1, 0.16, 0.92)
			style.border_color = Color(0.36, 0.44, 0.62, 0.9)
			style.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", style)

func _build_drag_preview(item_name: String) -> Control:
	var folder: String = str(current_category.get("folder", ""))
	var image_key: String = ""
	for item in remaining_pool:
		if str(item.get("name", "")) == item_name:
			image_key = str(item.get("image", ""))
			break

	var preview = PanelContainer.new()
	preview.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	preview.modulate = Color(1, 1, 1, 0.92)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.2, 0.16, 0.06, 0.96)
	style.border_color = Color(1.0, 0.88, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(7)
	style.content_margin_left = 3.0
	style.content_margin_right = 3.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	style.anti_aliasing = false
	preview.add_theme_stylebox_override("panel", style)
	preview.add_child(_create_item_visual_vbox(
		item_name,
		folder,
		image_key,
		"???",
		Color(0.48, 0.82, 0.96, 0.8),
		15,
		13
	))
	return preview

func _update_teams_bar_ui():
	for child in teams_container.get_children():
		child.queue_free()

	for i in range(team_order.size()):
		var t_name: String = team_order[i]
		var st: Dictionary = team_states[t_name]
		var team_dict: Dictionary = st["team"]
		var t_col: Color = team_dict.get("color", Color.WHITE)
		var lives: int = int(st["lives"])
		var excluded: bool = (is_deathmatch and not st["in_deathmatch"])
		var eliminated: bool = (lives <= 0)
		var is_active: bool = (current_phase == GamePhase.PLAYING and i == active_team_idx and not excluded and not eliminated)

		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(246, 152)
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var style = StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		style.content_margin_top = 10.0
		style.content_margin_bottom = 10.0
		style.anti_aliasing = false

		if is_active:
			style.bg_color = Color(lerpf(0.1, t_col.r, 0.28), lerpf(0.12, t_col.g, 0.28), lerpf(0.18, t_col.b, 0.28), 0.98)
			style.border_color = t_col
			style.set_border_width_all(5)
			style.shadow_color = Color(t_col.r, t_col.g, t_col.b, 0.55)
			style.shadow_size = 10
		else:
			style.bg_color = Color(0.08, 0.09, 0.14, 0.9)
			style.border_color = Color(t_col.r, t_col.g, t_col.b, 0.65)
			style.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", style)

		var vbox = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

		# Charakter-Porträts des Teams
		var chars_row = HBoxContainer.new()
		chars_row.add_theme_constant_override("separation", 6)
		chars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		chars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for p in team_dict.get("players", []):
			var char_name: String = p.get("character", "Cedric")
			var tex = NetworkManager.character_textures.get(char_name)
			if tex == null:
				tex = NetworkManager.character_textures.get("Cedi")
			if tex != null:
				var icon = TextureRect.new()
				icon.custom_minimum_size = Vector2(36, 36)
				icon.texture = tex
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				chars_row.add_child(icon)
		vbox.add_child(chars_row)

		var name_lbl = Label.new()
		name_lbl.text = t_name
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 21)
		name_lbl.add_theme_color_override("font_color", Color.WHITE if is_active else t_col)
		name_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.98))
		name_lbl.add_theme_constant_override("outline_size", 5)
		vbox.add_child(name_lbl)

		var hearts_row = HBoxContainer.new()
		hearts_row.add_theme_constant_override("separation", 10)
		hearts_row.alignment = BoxContainer.ALIGNMENT_CENTER
		hearts_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for h in range(MAX_LIVES):
			var heart = TextureRect.new()
			heart.custom_minimum_size = Vector2(28, 28)
			heart.texture = HEART_ICON
			heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
			heart.modulate = Color.WHITE if h < lives else Color(0.22, 0.24, 0.3, 0.35)
			hearts_row.add_child(heart)
		vbox.add_child(hearts_row)

		var status_lbl = Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 15)
		status_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.96))
		status_lbl.add_theme_constant_override("outline_size", 4)
		if excluded:
			status_lbl.text = "NICHT IM DEATHMATCH"
			status_lbl.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
		elif eliminated:
			status_lbl.text = "AUSGESCHIEDEN"
			status_lbl.add_theme_color_override("font_color", Color(0.95, 0.42, 0.42))
		elif is_active:
			status_lbl.text = "AM ZUG!"
			status_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
		else:
			status_lbl.text = "BEREIT"
			status_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.9, 0.85))
		vbox.add_child(status_lbl)

		card.add_child(vbox)
		if excluded or eliminated:
			card.modulate = Color(0.4, 0.4, 0.4, 0.45)
		teams_container.add_child(card)

# ==============================================================================
# WEICHES HORIZONTALES SCROLLEN DES STRAHLS
# ==============================================================================

func _update_scroll_buttons_visibility_delayed():
	if current_phase == GamePhase.ROUND_REVEAL:
		if is_instance_valid(btn_scroll_left):
			btn_scroll_left.visible = false
		if is_instance_valid(btn_scroll_right):
			btn_scroll_right.visible = false
		return
	var tree = get_tree()
	if not tree:
		return
	await tree.process_frame
	if not is_inside_tree() or not is_instance_valid(timeline_scroll):
		return
	if current_phase == GamePhase.ROUND_REVEAL:
		if is_instance_valid(btn_scroll_left):
			btn_scroll_left.visible = false
		if is_instance_valid(btn_scroll_right):
			btn_scroll_right.visible = false
		return
	var scroll_row: Control = timeline_scroll.get_parent() as Control
	var avail_w: float = scroll_row.size.x if scroll_row != null else timeline_scroll.size.x
	var track_w: float = timeline_track.get_combined_minimum_size().x if is_instance_valid(timeline_track) else 0.0
	var hbar: HScrollBar = timeline_scroll.get_h_scroll_bar()
	var needs_scroll: bool = (track_w > avail_w + 2.0) or (hbar != null and hbar.max_value > avail_w + 2.0)
	if is_instance_valid(btn_scroll_left):
		btn_scroll_left.visible = needs_scroll
	if is_instance_valid(btn_scroll_right):
		btn_scroll_right.visible = needs_scroll

func _scroll_timeline_by(delta_x: float):
	if current_phase == GamePhase.ROUND_REVEAL or not is_instance_valid(timeline_scroll):
		return
	var hbar: HScrollBar = timeline_scroll.get_h_scroll_bar()
	var max_scroll: float = maxf(0.0, hbar.max_value - timeline_scroll.size.x) if hbar else 0.0
	var base_x: float = _scroll_target_x if (_scroll_tween and _scroll_tween.is_valid() and _scroll_tween.is_running()) else float(timeline_scroll.scroll_horizontal)
	_scroll_target_x = clampf(base_x + delta_x, 0.0, max_scroll)
	_tween_timeline_scroll(_scroll_target_x)

func _focus_timeline_card_delayed(item_name: String):
	var tree = get_tree()
	if not tree:
		return
	await tree.process_frame
	if not is_inside_tree() or not is_instance_valid(timeline_scroll):
		return
	for child in timeline_track.get_children():
		if child is Control and str(child.get_meta("item_name", "")) == item_name:
			var hbar: HScrollBar = timeline_scroll.get_h_scroll_bar()
			var max_scroll: float = maxf(0.0, hbar.max_value - timeline_scroll.size.x) if hbar else 0.0
			var desired: float = child.position.x + child.size.x * 0.5 - timeline_scroll.size.x * 0.5
			_scroll_target_x = clampf(desired, 0.0, max_scroll)
			_tween_timeline_scroll(_scroll_target_x)
			break

func _tween_timeline_scroll(target_x: float):
	if _scroll_tween and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_tween = create_tween()
	_scroll_tween.set_trans(Tween.TRANS_CUBIC)
	_scroll_tween.set_ease(Tween.EASE_OUT)
	_scroll_tween.tween_property(timeline_scroll, "scroll_horizontal", int(roundf(target_x)), 0.25)

# ==============================================================================
# SMARTPHONE SYNCHRONISATION (INFO ANZEIGE)
# ==============================================================================

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == GamePhase.INTRO:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "In Reih und Glied",
			"message": "Erkläre die Regeln... Warten auf Start."
		})
	elif current_phase == GamePhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "SPIEL BEENDET",
			"message": "Schau auf den Hauptbildschirm!"
		})
	else:
		_sync_player_phone(player_id)

func _sync_all_phones():
	for pid in NetworkManager.player_sessions.keys():
		_sync_player_phone(pid)

func _sync_player_phone(player_id: int):
	var t_name: String = _get_team_name_for_player(player_id)
	if t_name != "" and team_states.has(t_name):
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not st["in_deathmatch"]:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "inactive",
				"title": "DEATHMATCH",
				"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
			})
			return

	var cat_title: String = str(current_category.get("title", "Sortieren"))
	if current_phase == GamePhase.ROUND_REVEAL:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Auflösung: %s" % cat_title,
			"message": "Alle 17 Werte werden auf dem Hauptbildschirm gezeigt!"
		})
	else:
		var active_name: String = team_order[active_team_idx]
		if t_name == active_name:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "waiting",
				"title": "IHR SEID AM ZUG!",
				"message": "%s: Wählt eines der übrigen Dinge aus und sagt dem Game Master, wo es in den Strahl gehört!" % cat_title
			})
		else:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "waiting",
				"title": cat_title,
				"message": "%s wählt gerade ein Ding zum Einordnen aus." % active_name
			})

# ==============================================================================
# HILFSFUNKTIONEN
# ==============================================================================

func _get_team_name_for_player(player_id: int) -> String:
	for t_name in team_order:
		var t_dict: Dictionary = team_states[t_name]["team"]
		for p in t_dict.get("players", []):
			if _get_player_id(p) == player_id:
				return t_name
	return team_order[0] if not team_order.is_empty() else ""

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		return int(player_dict["id"])
	if player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	for pid in NetworkManager.player_sessions.keys():
		if NetworkManager.player_sessions[pid].get("name") == player_dict.get("name"):
			return int(pid)
	return -1
