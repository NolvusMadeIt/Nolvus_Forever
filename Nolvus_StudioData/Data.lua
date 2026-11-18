local ns = Nolvus
if not ns then return end
local D = {}
D.iconGroups = {
	{ key = [=[quest]=], label = "Quest items", icons = [=[
132098	286202	Gordo's Report
132106	247001	Fel-Tainted Branch
132108	221345	Corrupted Blood of Eranikus / Acidic Goo / Astringent Spider Venom / ...
132121	3476	Gray Bear Tongue / Kamuro's Head
132136	251918	Scrawny Ursera Claw
132147	206344	Knife Set
132150	273771	Sentinel's Sight
132154	5736	Gerenzo's Mechanical Arm
132161	271779	Tallstrider Call
132164	15908	Taming Rod / Taming Rod / Taming Rod / ...
132179	3879	Paw of Sin'Dall / Small Furry Paw
132183	2713	Ol' Sooty's Head / Elmpaw's Head / Kuroma's Head
132192	21220	Head of Ossirian the Unscarred / Intact Owl Body
132193	11510	Lar'korwi's Head / Venomhide Hatchling
132225	16304	Shadumbra's Head
132267	268559	Leopard's Head
132272	271654	Expired Poison
132273	273015	Toxin Extractor
132274	4862	Scorpid Worker Tail / Stonelash Flayer Stinger
132288	206159	Venture Co Disguise
132318	5099	Hoof of Lakota'mani
132328	267223	Pawprint Tracing
132368	5086	Zhevra Hooves / Cloven Hoof / Felstalker Hoof
132377	274408	Ashen Crystal Vial
132381	2761	Deprecated Jkaplan TEST
132384	13850	Rumbleshot's Ammo
132385	5862	Seaforium Booster
132386	5026	Fire Tar / Grime-Encrusted Object / Super Sticky Tar / ...
132392	3014	Battleworn Axe / (DNT) Trophy Axe REUSE / Woodworker's Axe
132407	16742	Warsong Saw Blades
132410	277653	Abandoned Training Weapon
132415	275716	Raider's Battleaxe
132482	19722	Primal Hakkari Tabard
132483	14625	Symbol of Lost Honor / ALEX BUG TEST ITEM
132484	3337	Dragonmaw War Banner / Kadrak's Flag / Piece of Krom'zar's Banner / ...
132485	271425	Blademaster's Banner
132488	13892	Kodo Kombobulator
132494	4770	Bristleback Belt
132496	5204	Bloodfeather Belt / Primal Hakkari Sash
132501	19719	Primal Hakkari Girdle
132507	11286	Thorium Shackles
132518	276454	
132519	4871	Searing Collar / Example Collar
132526	19708	Blue Hakkari Bijou
132528	20880	Golden Token
132529	19711	Green Hakkari Bijou
132531	19712	Purple Hakkari Bijou
132532	234145	
132534	19709	Yellow Hakkari Bijou
132594	3932	Smotts' Chest / Cuergo's Hidden Treasure / Drawing Kit / ...
132595	5836	Mok'Morokk's Strongbox / Vaelan's Gift / Sealed Blood Container / ...
132596	1309	Oslow's Toolbox / Silver Dawning's Lockbox / Dawn's Gambit
132597	12192	Mist Veil's Lockbox / Stormwind Deputy Kit / Nathanos' Chest / ...
132599	12262	Empty Worg Pup Cage / Caged Worg Pup
132601	4628	Bracers of Rock Binding
132602	3218	Pyrewood Shackle
132604	3156	Glutton Shackle / Primal Hakkari Bindings
132606	3157	Darksoul Shackle / Deprecated Cracked Elemental Bracer / Deprecated Busted Elemental Bracer / ...
132607	5030	Centaur Bracers
132608	3923	Water Elemental Bracers / Blacklash's Bindings / Ambassador Infernus' Bracer / ...
132612	3715	Bracers of Earth Binding / Eldritch Shackles
132613	19718	Primal Hakkari Stanchion
132614	22138	Blackrock Bracer
132617	19717	Primal Hakkari Armsplint / Qiraji Glyphed Jewel / Qiraji Engraved Jewel / ...
132619	21983	Incomplete Banner of Provocation / Banner of Provocation
132620	1941	Cask of Merlot / Barrel of Barleybrew Scalder / Cask of Evershine / ...
132621	2666	Barrel of Thunder Ale / Keg of Shindigger Stout / Tainted Keg / ...
132622	5834	Mok'Morokk's Snuff / Encased Corrupt Ooze / Drum of Crude Oil
132623	4926	Chen's Empty Keg / Deprecated Keg of Chen's Stormstout / Fool's Stout
132634	19724	Primal Hakkari Aegis
132636	18258	Gordok Ogre Suit
132647	216617	Kurzen Fighter's Uniform
132739	12806	Unforged Rune Covered Breastplate
132761	1284	Crate of Horseshoes / Crate of Lightforge Ingots / Shipment of Iron / ...
132762	6253	Leftwitch's Package / Strangely Marked Box / Coldtooth Supplies / ...
132763	5800	Kravel's Parts / Shipment to Nethergarde / Ridgewell's Crate / ...
132764	9507	A Carefully-packed Crate / Crate of Foodstuffs / Felnok's Package / ...
132765	5849	Crate of Crash Helmets / Jaron's Supplies / Quartermaster's Crate / ...
132766	1349	Abercrombie's Crate / Crate of Power Stones / Scavenged Goods / ...
132767	3684	Perenolde Tiara / Crown of the Council
132768	3554	Crown of Will
132772	235899	Corrupted Core
132776	238385	Memory Crystal / Demonic Energy Crystal Shard
132788	12907	Corrupt Moonwell Water
132789	6844	Burning Blood
132791	10439	Durnan's Scalding Mornbrew / Nori's Mug
132792	2788	Black Claw Stout / Johaan's Special Drink / Frothing Mug
132794	1939	Skin of Sweet Rum / Deprecated Skin of Sweet Rum / Deprecated Empty Skin
132795	4755	Water Pitcher
132796	3900	Pupellyverbos Port / MacKreel's Moonshine / Mok'Morokk's Grog
132797	5334	99-Year-Old Port
132798	1942	Bottle of Moonshine / Flame in a Bottle / Case of Fallrook Varietal
132800	6089	Zraedus's Brew / Dark Iron Delight
132801	15826	Curative Animal Salve
132804	11516	Cenarion Plant Salve / Frostwhisper's Embalming Fluid
132805	11804	Spraggle's Canteen / Spraggle's Canteen
132814	221312	
132820	265773	Full Blue Waterskin
132821	265772	Unfilled Blue Waterskin
132823	284146	Essene's Waterskin
132824	265734	Full Brown Waterskin
132825	265732	Unfilled Brown Waterskin
132828	265748	Full Red Waterskin
132829	265747	Unfilled Red Waterskin
132832	20605	Rotten Eggs
132833	4890	Taillasher Egg / Webwood Egg / Unhatched Sprite Darter Egg / ...
132834	5058	Silithid Egg / Deepmoss Egg / Egg of Hakkar / ...
132836	8623	OOX-17/TN Distress Beacon / OOX-09/HL Distress Beacon / OOX-22/FE Distress Beacon / ...
132838	210668	Mote of Seismic Rage
132839	210667	Mote of Infernal Rage / Flame of Life
132844	210665	Mote of Torrential Rage
132845	212724	Whirling Essence
132846	212723	Rumbling Essence
132849	220510	Elemental Essence
132852	212726	Rushing Essence
132857	15208	Cenarion Moondust / Cenarion Lunardust
132875	209800	Orb Fragments
132878	11129	Essence of the Elements / Araj's Phylactery Shard / Vessel of Rebirth / ...
132879	266426	Filled Crystal Catalyst / Crystal Catalyst
132880	230018	Mannoroc Orb Fragments
132884	11515	Corrupted Soul Shard
132885	213572	
132889	231903	Scrap of Torn Cloth
132890	12293	Fine Gold Thread
132905	4870	Canvas Scraps
132906	12734	Enchanted Scarlet Thread
132910	239698	Dawnwoven Fabric
132914	3406	Black Feather Quill / Sunscale Feather / Pristine Owlbeast Quill
132915	281038	Feather of Jai'vhanel
132916	253341	Hyjal Owl Feather / Winterspring Owl Feather
132918	4740	Plainstrider Feather / Plains Buzzard Feather
132919	211293	Crimson Trophy Quill
132925	5117	Vibrant Plume / Blue-feathered Amulet / Grand Hippogryph Feather
132926	3411	Strigid Owl Feather / Azure Feather / Moontouched Feather / ...
132927	4753	Bronze Feather / Wildkin Feather / Pristine Shriekling Feather
132928	239225	Classy Quill
132935	5096	Prowler Claws
132937	14547	Hand of Iruxos
132938	5059	Digging Claw
132941	16303	Ursangous's Paw
132943	3613	Valdred's Hands / Hand of Dextren Ward
132960	17329	Hand of Lucifron
132963	12812	Unfired Plate Gauntlets
132995	5054	Samophlange / Remote Detonator (Red) / Remote Detonator (Blue) / ...
132996	5802	Delicate Car Parts / Gaffer Jack / Prototype Nitro Boosts / ...
132997	5798	Rocket Car Parts / Kim'Jael's Wizzlegoober / Busted Gizmo
133000	11319	Unloaded Zapper / Geologist's Transcription Kit
133001	11320	Bloodpetal Zapper / PX83-Enigmatron / Draco-Incarcinatrix 900 / ...
133002	12946	Hypercapacitor Gizmo / Syndicate Man Tracker (MURP) / Zinfizzlex's Portable Shredder Unit / ...
133003	12286	Eggscilloscope Prototype / Umi's Mechanical Yeti
133012	216634	GG12-082 Cartridge Fuse
133014	12287	Collectronic Module
133015	231996	
133016	240845	Prototype Magnet
133018	213735	Pristine G-7 C.O.R.E. Processor
133038	14613	Taelan's Hammer
133040	4618	Ornate Warhammer / Komuk's Warmaul
133041	215441	Broken Hammer
133046	267362	Pyrewood Blacksmith's Hammer / Skullbasher
133047	269351	Executioner's Mace
133060	10999	Ironfel
133074	13215	
133084	254392	Conqueror's Helm
133149	4491	Goggles of Gem Hunting / Narain's Scrying Goggles
133151	9978	Gahz'ridian Detector
133162	278403	Explorers' League Mining Helmet
133168	20519	Southsea Pirate Hat
133203	268824	The Friz Special
133213	206175	Pine Salve
133215	9279	White Punch Card
133218	2702	Lightforge Ingot
133232	279822	Khaz Modan Iron
133233	6534	Forged Steel Bars
133238	271894	Fiery Crystal
133243	250775	Frayed Wire
133244	271912	Moist Crystal
133247	210043	Symbol of the Second Owl / Elunar Relic
133248	271898	Charged Crystal
133254	211427	Soul Vessel / Neverending Soul Vessel
133260	271611	Cubic Draconia
133263	271902	Noxious Crystal
133264	221470	Dream Emerald / Dream Emerald
133276	6809	Elura's Medallion / Nekrum's Medallion / Unforged Seal of Ascension / ...
133277	1083	Glyph of Azora / Theramore Medal / Amulet of Grol / ...
133278	734	Deprecated Malakai's Medallion / Rolf and Malakai's Medallions / Thistlenettle's Badge / ...
133279	1125	Deprecated Amulet of the Nightmare / Amulet of Sevine
133280	527	Deprecated Gnoll War Beads / Bernice's Necklace / Bloodstone Pendant / ...
133281	3617	Pendant of Shadow / Stromgarde Badge / Twilight Pendant / ...
133282	10755	Amulet of Allistarj
133288	5825	Treshala's Pendant / Clarice's Pendant / Hatescreech's Amulet
133289	7666	Shattered Necklace
133290	6625	Dirt-caked Pendant / Dogran's Pendant / Tyranis' Pendant (old) / ...
133291	213737	Offering to the Wind Spirit
133292	4495	Bloodstone Amulet / Surena's Choker
133294	6479	Malem Pendant
133295	12845	Medallion of Faith / Essene's Necklace
133296	12384	Cache of Mau'ari / Iceclaw Bear Pendant
133298	3498	Taretha's Necklace / Hilary's Necklace / Blue-feathered Necklace / ...
133299	21508	Mark of Cenarius
133301	21515	Mark of Remulos
133302	266252	Damaged Locket
133303	20800	Cenarion Logistics Badge
133306	19880	Gurubashi Head Collection / Ogre Warbeads
133308	22139	Ysida's Locket
133309	280911	Spiked Collar
133313	217609	Talisman of Kazdor / Modified Talisman
133314	22048	Lord Valthalak's Amulet
133316	22047	Top Piece of Lord Valthalak's Amulet
133318	22046	Right Piece of Lord Valthalak's Amulet
133320	21984	Left Piece of Lord Valthalak's Amulet
133324	280834	Witchmother Arysa's Amulet
133326	278051	Monogrammed Silver Hair Clip
133328	268535	Bloodied Insignia / Bloodied Insignia
133329	223283	
133330	216914	
133333	280832	Windmistress Gaedress' Amulet
133343	3629	Mistmantle Family Ring
133344	3505	Alterac Signet Ring / Chucky's Huge Ring / Harpy Lieutenant Ring
133345	1006	Brass Collar / Sarah's Ring / The Collector's Ring / ...
133346	2875	Scarlet Insignia Ring
133348	20021	Gold Pirate Earring
133352	5445	Ring of Zoram
133356	11058	Sha'ni's Nose-Ring
133357	20466	Vyral's Signet Ring
133359	20451	Twilight Cultist Ring of Lordship
133364	273642	Ring of the Fallen Soldier / Ring of the Fallen Soldier / Thomas's Ring
133365	273164	Tarnished Highfeather Bangle
133377	22708	Fate of Ramaladni
133378	20514	Abyssal Signet
133388	20076	Zandalar Signet of Mojo
133403	220214	Infernal Chain Link
133434	3745	Rune of Opening / Sigil of Trollbane / Burning Blade Medallion / ...
133435	4467	Sigil of Ignaeus
133437	1075	Shadowhide Pendant / Faded Shadowhide Pendant / Symbol of Ragnaros / ...
133438	1962	Glowing Shadowhide Pendant / Rune-inscribed Pendant / Dalaran Pendant / ...
133439	5896	Theramore Guard Medallion UNUSED / Frostwolf Soldier's Medal / Cenarion Combat Badge / ...
133441	12844	Argent Dawn Valor Token / Deputization Authorization: Duskwood Mission I / Deputization Authorization: Duskwood Mission II / ...
133442	12721	Good Luck Half-Charm / Half Pendant of Aquatic Endurance / Ancient Memento
133443	12722	Good Luck Other-Half-Charm / Half Pendant of Aquatic Agility / Silverwing Sentinel Charm
133444	12723	Good Luck Charm / Pendant of the Sea Lion / Dull Drakefire Amulet
133445	12843	Corruptor's Scourgestone / Frostwolf Commander's Medal
133446	12841	Invader's Scourgestone
133447	12840	Minion's Scourgestone / Troll Charm
133448	216636	Charged Voidcore
133457	22945	A Careworn Note / A Careworn Note / Trevan's Weapon Notes
133458	2628	Senir's Report / Scarlet Crusade Documents / Johaan's Findings / ...
133459	2187	A Stack of Letters / Massive Pile of Forms / Massive Pile of Completed Forms / ...
133460	1293	The State of Lakeshire / Solomon's Plea to Westfall / Solomon's Plea to Darkshire / ...
133461	1294	The General's Response / Shaw's Report / Report on the Defias Brotherhood / ...
133463	6277	Musty Parchment
133464	910	An Undelivered Letter / Andron's Note / Jes'rimon's Note / ...
133465	5717	Venture Co. Letters
133466	1408	Stoutmantle's Response to Solomon / Seahorn's Sealed Letter / Defias Docket / ...
133467	5882	Captain's Documents
133468	1381	A Mysterious Message / Belgrom's Sealed Note / Sealed Note to Watcher Backus / ...
133469	1894	Miners' Union Card / Grelin's Report / Deathstalker Report / ...
133470	4482	Sealed Folder / Venture Co. Documents
133471	889	A Dusty Unsent Letter / Wiley's Note / A Letter to Grelin Whitebeard / ...
133472	3601	Syndicate Missive / Darthalia's Sealed Commendation / Zamah's Note / ...
133473	4992	Recruitment Letter / Signed Recruitment Letter / Note from Neeru / ...
133474	21155	Timbermaw Offering of Peace
133476	3924	Maury's Clubbed Foot
133479	281146	Grant's Mace
133486	16114	Foreman's Blackjack
133490	236631	Bloodmaw's Basher / Executor's Motivator
133509	216949	Heavy Dalaran Relic
133565	883	Deprecated Fire Eyed Skull / Jadefire Felbind / Frostwolf Muzzle
133570	262803	Burrow Beetle Bits
133571	22525	Crypt Fiend Parts
133573	22733	Staff Head of Atiesh
133580	239119	Holy Arrow
133587	5019	Sodium Nitrate
133594	268990	Pristine Fel-Slime Crystal / Pristine Fel-Slime Crystal
133595	216635	Spent Voidcore
133598	17124	Syndicate Emblem
133599	16001	SI:7 Insignia (Fredo) / SI:7 Insignia (Turyen) / SI:7 Insignia (Rutger)
133601	212546	
133603	8703	Signet of Expertise / Zandalar Signet of Might
133606	19698	Zulian Coin
133608	16787	Amulet of Draconic Subversion
133612	221321	
133613	221322	
133614	13350	Insignia of the Black Guard / Dark Iron Scraps
133622	1115	Deprecated Ragged Scalp / Miners' Gear / Bundle of Hay / ...
133623	265810	Treat for Snufflesnout
133624	3349	Sida's Bag / UNUSED Empowered Mojo Bundle
133625	21923	
133628	2806	Package for Stormpike / Undelivered Parcel / Feed Satchel / ...
133629	1922	Supplies for Sven / Stratholme Courier's Pouch
133630	268035	Satchel of Cursed Mementos
133633	2760	Thurman's Sewing Kit / Bag of Water Elemental Bracers / Witherbark Medicine Pouch / ...
133634	229415	Survival Supplies
133639	1014	Large Moneybag (old) / Sack of Murloc Heads / Sack of Supplies / ...
133640	3318	Alaric's Remains / Rendered Spores / Wizards' Reagents
133641	1923	Ambassador's Satchel
133644	6193	Bundle of Atal'ai Artifacts / Reagent Pouch / Bundle of Boar Meat
133645	9628	Neeru's Herb Pouch / Noggle's Satchel / Pouch of Reindeer Dust / ...
133646	12849	Demon Kissed Sack / Grom's Tribute / Diplomatic Satchel
133647	11617	Eridan's Supplies / Uther's Tribute / Suspicious Supplies / ...
133648	13725	Krastinov's Bag of Horrors / Saria's Knapsack
133650	21041	Bag of Gold
133651	11020	Evergreen Pouch / Tree Sprouting Kit
133652	12345	Bijou's Belongings / Krastinov's Bag of Horrors UNUSED
133653	11107	A Small Pack
133655	278515	Mus'hale's Stolen Supplies
133664	235852	Violet Satchel
133666	257685	Totem Tote
133667	273296	Bag of Ashen Warlock Bones / Bag of Ashen Warlock Bones
133668	277917	Stonetalon Supply Bundle
133672	19422	Darkmoon Faire Fortune / Nat's Measuring Tape
133674	18704	Mature Blue Dragon Sinew
133676	16743	Logging Rope
133677	2756	Green Hills of Stranglethorn - Chapter I / Green Hills of Stranglethorn - Chapter II / Green Hills of Stranglethorn - Chapter III / ...
133679	14362	
133680	938	Muddy Journal Pages
133682	16991	Triage Bandage / Sacred Cord
133686	19942	Hazza'rah's Dream Thread / Magical Book Binding
133688	916	A Torn Journal Page / A Faded Journal Page / A Bloodstained Journal Page
133693	782	Painted Gnoll Armband / Withered Scarf / Withered Scarf / ...
133694	752	Red Burlap Bandana / Red Leather Bandana / Red Silk Bandana / ...
133707	4966	Mazzranache's Head / Plainstrider Beak / Roc Gizzard / ...
133708	20385	Deathclasp's Pincer
133710	268505	Remote Explosive Charge
133711	206157	Seaforium Mining Charge
133713	5694	NG-5 Explosives (Red) / NG-5 Explosives (Blue) / Extra-Destructive Explosives
133714	5021	Explosive Stick of Gann / Stolen Explosives
133715	15736	Smokey's Special Compound
133718	2378	Skeleton Finger / Flatland Cougar Femur / Deprecated Iron Pummel / ...
133719	3162	Notched Rib / Steelsnap's Rib / Sea Creature Bones / ...
133720	16262	Nessa's Collection / Well Cursed Bone
133721	3631	Bellygrub's Tusk / Bristleback Quilboar Tusk / Satyr Horns / ...
133722	4503	Witherbark Tusk / Horn of Arra'chea / Savannah Lion Tusk / ...
133723	2669	Threshadon Claw / Deprecated Glade Bear Fang / Fang of Vagash / ...
133724	3915	Bloody Bone Necklace / Skeletal Fragments / Human Bone Chip / ...
133725	2536	Trogg Stone Tooth / Threshadon Tooth / Nightsaber Fang / ...
133727	2843	Dirty Knucklebones / Split Bone Necklace
133728	877	Deprecated Old Skull / Cracked Skull Mortar / Fetid Skull / ...
133729	2477	Ravager's Skull / Skull of Horgus / Bones of Tyaeha Darkoath
133730	1532	Shrunken Head / Gregor's Remains / Thurman's Remains / ...
133731	895	Worgen Skull / Ivar's Head / Ran Bloodtooth's Skull / ...
133732	5072	Lok's Skull / Nak's Skull / Kuz's Skull
133733	2833	The Lich's Spellbook / Gunther's Spellbook / Ilkrud Magthrull's Tome / ...
133734	18361	The Greatest Race of Hunters
133735	3255	Berard's Journal / Spirit of Silverpine Log / Control Console Operating Manual / ...
133736	3711	Belamoore's Research Journal / Samophlange Manual / Keepsake of Remembrance / ...
133737	5535	Compendium of the Fallen / Studies in Spirit Speaking / Augustus' Receipt Book / ...
133738	4647	Yagyin's Digest / Fel Tracker Owner's Manual / Incantations from the Nether / ...
133739	3659	Worn Leather Book / Tome of Divinity / Tome of Valor / ...
133740	2755	Green Hills of Stranglethorn / Hillsbrad Town Registry / Beginnings of the Undead Threat / ...
133741	2004	Grelin Whitebeard's Journal / Book from Sven's Farm / Jitters' Completed Journal / ...
133742	4651	Gazlowe's Ledger / Mythology of the Titans / Manual of Engineering Disciplines / ...
133743	3658	Recovered Tome / Book: The Powers Below / Tome of Righteousness / ...
133745	219519	Mad Keeper's Notes
133748	4747	Stormbull Well Water / Redhorn Well Water / Wildmane Well Water / ...
133749	742	A Sycamore Branch / Wind-Infused Bough / Enchanted Branch / ...
133750	772	Large Candle / Candle of Beckoning
133751	957	William's Shipment / Bundle of Candles
133784	213170	
133785	268506	Lamora's Loot / Stolen Funds
133786	17116	Squirrel Token
133787	5061	Stolen Silver
133788	213168	
133789	3922	Shaky's Payment
133790	19701	Gurubashi Coin
133791	19858	Zandalar Honor Token
133792	19700	Hakkari Coin
133793	19699	Razzashi Coin
133794	19706	Bloodscalp Coin
133795	19705	Skullsplitter Coin / Faintly Glowing Bone
133796	19702	Vilebranch Coin
133797	19703	Witherbark Coin
133798	19704	Sandfury Coin
133799	226404	Tarnished Undermine Real
133800	1453	Spectral Comb / Ghost Hair Comb
133814	253711	Goliath's Wristguards
133828	277153	Intricate Filigree
133841	9606	Treant Muisek Vessel / Wildkin Muisek Vessel / Hippogryph Muisek Vessel / ...
133848	773	Gold Dust / Fungal Spores / Glittering Dust
133849	2563	Strange Smelling Powder / Disarming Mixture / Dwarven Tinder / ...
133850	22229	Soul Ashes of the Banished
133851	209778	Summoner's Salt
133852	252678	Demon Dust / Prepared Incense
133854	3110	Tunnel Rat Ear / Ear of Balgaras / Cultist Ear
133855	6067	Centaur Ear
133858	21100	Coin of Ancestry
133860	20604	Stink Bomb Cleaner
133863	257215	Rusty Gadget
133864	219448	Dreamengine
133878	22115	Extra-Dimensional Ghost Revealer
133879	22014	Hallowed Brazier
133880	22057	Brazier of Invocation
133881	22049	Brazier of Beckoning / Brazier of Beckoning / Brazier of Beckoning / ...
133882	21946	Ectoplasmic Distiller / Hydraulic Truesilver Strut
133884	2935	Crocolisk Tear / Torn Fin Eye / Dizzy's Eye / ...
133888	1467	Spotted Sunfish
133890	13890	Raw Plated Armorfish
133891	19975	Zulian Mudskunk
133894	16969	Savage Coast Blue Sailfin
133900	13545	Shellfish
133907	16970	Misty Reed Mahi Mahi
133918	16968	Sar'theris Striker
133938	1325	Daffodil Bouquet / Wildflower
133939	2779	Tear of Tilloa
133941	11316	Bloodpetal / Plaguelands Bleeding Heart
133942	1924	Deprecated Hollowed Wooden Tube / Totem of Hawkwind / Flute of the Ancients / ...
133944	3418	Fel Cone / Ambercorn / Blackwood Nut Sample / ...
133950	2250	Dusky Crab Cakes
133952	962	Pork Belly Pie
133961	251641	Hyjal Venison Cut
133969	2476	Chilled Basilisk Haunch / Zargh's Meats
133970	2667	MacGrann's Dried Meats / Plainstrider Meat / Battleboar Flank / ...
133971	21027	Lakmaeran's Carcass / 500 Pound Chicken
133972	750	Tough Wolf Meat / Crudely Dried Meat / Piece of Threshadon Carcass / ...
133974	1324	Deprecated Parker's Lunch / Parker's Lunch
133975	11583	Cactus Apple / Juicy Apple / Fresh Apple
133976	15875	Rotten Apple
133977	5189	Glowing Fruit
133981	2846	Tirisfal Pumpkin / Laced Pumpkin
133983	20492	Stormwind Nougat / Orgrimmar Nougat
133984	20490	Ironforge Mint / Undercity Mint
133985	20496	Darnassus Marzipan / Thunder Bluff Marzipan
133998	12710	Glowing Hunk of the Beast's Flesh / Prickly Pear Fruit
133999	253591	Ripe Stormapple / Bear Berries
134001	11024	Evergreen Herb Casing / Bloodpetal Sprout
134004	277284	Migi's Lunch
134006	11141	Bait / Thicket Raptor Meat / Tender Nightsaber Haunch
134007	12237	Fine Crab Chunks / Slab of Carrion Worm Meat / Soft-shelled Clam Meat / ...
134008	17326	Stormpike Soldier's Flesh
134013	12341	Blackwood Fruit Sample
134014	11119	Milly's Harvest
134015	20462	Hallow's End Medallion
134028	17327	Stormpike Lieutenant's Flesh / Hybrid Haunch / Tender Strider Meat
134038	278159	Lean Worg Flank
134039	249695	Fel-Tainted Flesh
134047	238935	Gently Plagued Meat / Malignant Rotclaw Flesh
134049	274958	Especially Delicious Berries
134058	738	Sack of Barley / Deprecated End Spawn Ticket / Wheeler's Steed Feed / ...
134059	739	Sack of Corn / Sack of Rye / Handful of Oats / ...
134060	18145	Tauren Hoof / Namida's Hoof
134061	275723	Halikor's Hoof
134063	3084	Gyromechanic Gear / Cog #5 / Nugget Slug / ...
134064	3083	Restabilization Cog / Steamsaw
134065	6718	Electropeller
134066	7732	
134068	1013	Iron Rivet / Steelgrill's Tools / Felix's Bucket of Bolts
134070	2252	Miscellaneous Goblin Supplies / Scrap Metal / Broken Tools / ...
134071	11754	Black Diamond / Fragment of the Dragon's Eye
134072	18329	Arcanum of Rapidity / Arcanum of Focus / Arcanum of Protection
134073	11622	Lesser Arcanum of Rumination / Lesser Arcanum of Constitution / Lesser Arcanum of Tenacity / ...
134075	4843	Amethyst Runestone / Tear of the Moons
134076	3081	Nether Gem / Resonite Crystal
134080	230949	Depleted Essence of Frost
134083	230909	Depleted Essence of Fire
134084	3690	Bloodstone Shard / Gemstone of Bloodaxe / Faint Necrotic Crystal
134085	3689	Bloodstone Marble / Eye of Burning Shadow / Heart of Flame / ...
134086	3688	Bloodstone Oval
134087	12334	Frostmaul Shards / Tear of Theradras
134088	10714	Crystallized Azsharite
134089	10593	Imperfect Draenethyst Fragment / Fragment of Water / Pile of Pylon Parts
134090	256057	Draenethyst Crystal / Glowing Recall Crystal / Humming Recall Crystal
134094	4529	Enchanted Agate / Diamond Runestone / [PH] Greater Arcane Amalgamation (MANA/FR) / ...
134095	2607	Mo'grosh Crystal / Mind's Eye / Deprecated Resonant Gem / ...
134101	215443	Shattered Orb Fragment
134104	5097	Cats Eye Emerald / Imprisoned Infernal Spirit
134105	11185	Green Power Crystal / Infus Emerald
134106	21139	Green Scepter Shard
134108	219927	Emerald Chip
134112	269025	Ceremonial Mastic
134113	277936	Glittering Sunstone
134116	4502	Sample Elven Gem / Opal Runestone / Gemstone of Smolderthorn / ...
134117	4492	Elven Gem / Infused Burning Gem / Incendrites
134118	4493	Elven Gems / Fragment of Earth
134120	10446	Heart of Obsidion / Golem Oil / Tainted Vitriol
134121	21962	
134123	17322	Eye of the Emberseer / Gnomeregan Gumdrop / Darkspear Gumdrop / ...
134125	15877	Shrine Bauble / Storm Crystal
134128	3691	Bloodstone Wedge / Blood Shard / Draenethyst Shard / ...
134129	4532	Trelane's Ember Agate / Felhas Ruby
134130	11186	Red Power Crystal / Red Scepter Shard / Destroyed Red Scepter Shard / ...
134131	9528	Edana's Dark Heart / Heart of Anub'Rekhan / Depleted Crystal Heart / ...
134132	3407	Sapphire of Sky / Pulsing Blue Shard / Singing Blue Crystal / ...
134133	3918	Singing Crystal Shard / Deprecated Shard of Myzrael / Mote of Myzrael / ...
134134	9738	Gem of Cobrahn / Gem of Anacondra / Gem of Pythas / ...
134136	11188	Yellow Power Crystal / Crystalized Honey
134138	3929	Maury's Loot / Shiny Junk
134139	9589	Encrusted Minerals / Chromatic Mantle of the Dawn / Core of Elements
134140	14646	Northshire Gift Voucher / Coldridge Valley Gift Voucher / Shadowglen Gift Voucher / ...
134142	5857	Gnome Prize Box
134143	5076	Shipment of Boots / Goblin Prize Box
134144	12724	Janice's Parcel
134150	9629	A Shrunken Head
134151	5022	Kodobane's Head / Verog's Head / Hezrul's Head / ...
134153	16869	The Skull of Scryer / The Skull of Somnus / The Skull of Chronalis / ...
134154	19002	Head of Nefarian / Head of Nefarian
134159	3640	Head of Deepfury / Head of Lathoric the Black / Head of Argelmach / ...
134161	5686	Ordanus' Head / Head of Ramstein the Gorger / Commander Cyclas's Head / ...
134162	18142	Severed Night Elf Head
134163	265357	Snargl's Snout
134166	182	Garrick's Head / Head of Bazil Thredd / Lescovar's Head / ...
134167	5830	Kenata's Head
134169	3716	Murloc Head / Croaky's Head / Mudfin Murloc Head / ...
134170	1260	Tharil'zun's Head / Deprecated Ogre Head / Chok'sul's Head / ...
134172	10459	Chief Sharptusk Thornmantle's Head
134173	3316	Alaric's Head / A Talking Head / Sarilus Foulborne's Head / ...
134176	3880	Head of Bangalash
134177	6212	Head of Jammal'an / Vejrek's Head / The Hexxer's Head / ...
134178	15785	Zaeldarr's Head / Channeler's Head / Headhunter's Head
134179	13470	Head of Alexi Barov / Ambassador Malcin's Head / Rudolph Gelhardt's Head / ...
134181	265806	Riverweed / Mirkweed Pods / Blisterweed
134182	10641	Moonpetal Lily / Vibrant Flower
134184	1256	Crystal Kelp Frond / Venom Fern Extract / Shimmerweed / ...
134185	732	Okra / Deprecated Fistful of Hay / Bathran's Hair / ...
134186	3256	Lake Skulker Moss / Lake Creeper Moss / Fel Moss / ...
134187	1598	Rot Blossom / Musquash Root / Root Sample / ...
134188	1274	Hops / Timberling Seed
134192	22094	Bloodkelp
134193	11242	Evoroot / Mature Fel Moss
134196	12732	Incendia Agave / Wyrmtail
134200	15586	Fast-growing Flower
134202	220531	
134207	251983	Fel Infused Blossom
134217	212693	
134218	235470	Satyrweed
134219	286204	Tomb Weed
134222	239764	Crimson Bladeleaf
134227	6805	Horn of Vorlus / Charred Horn / Horn of Echeyakee
134228	6840	Galvanized Horn / Horn of Hatetalon / Severed Horn of the Defiler / ...
134229	10000	Margol's Horn / Margol's Gigantic Horn / Temporal Displacer / ...
134230	2636	Carved Stone Idol / Ancient Statuette / Pamela's Doll's Right Side
134231	6079	Crude Charm / Punctured Voodoo Doll / Punctured Voodoo Doll / ...
134232	884	Ghoul Rib / Skullsplitter Fetish / Maraudine Key Fragment / ...
134235	5691	Barrow Key / Dead-tooth's Key / Hexx's Key / ...
134236	5521	Velinde's Key / Claw Key
134237	5689	Sleepers' Key / Joseph's Key / Rackmore's Silver Key / ...
134238	11106	Lion-headed Key / Rackmore's Golden Key / Compound Cage Key
134240	12738	Dalson Outhouse Key
134241	12942	Panther Cage Key
134243	12186	Drakefire Amulet (OLD) (UNUSED)
134244	238345	Lady Sesspira's Key
134245	13194	Felstone Field Cauldron Key / Writhing Haunt Cauldron Key / Twilight Key / ...
134246	11818	Grimesilt Outhouse Key / Dalson Cabinet Key / Clearcutter Key
134247	13195	Dalson's Tears Cauldron Key / Gahrron's Withering Cauldron Key
134249	11511	Cenarion Beacon
134250	6249	Aged Kodo Hide
134251	1358	A Clue to Sander's Treasure / Aged Gorilla Sinew
134252	1362	Final Clue to Sander's Treasure / Kodo Skin Scroll
134253	6766	Flayed Demon Skin (old2) / Flayed Demon Skin
134254	238463	Mosshoof Hide
134257	1361	Another Clue to Sander's Treasure / Flayed Demon Skin (old) / Inscribed Kodo Leather / ...
134269	1357	Captain Sander's Treasure Map / Deprecated Stranglethorn Mine Map / Bloodsail Charts / ...
134294	2855	Putrid Claw / Hand of Dagun / Fizzle's Claw / ...
134295	1698	Deprecated Lashtail Claw / Grenka's Claw / Silithid Talon / ...
134296	3632	Fangore's Paw / Maggot Eye's Paw / Stalker Claws / ...
134297	725	Gnoll Paw / Huge Gnoll Claw / Mangy Claw / ...
134298	896	Worgen Fang / Deprecated Broken Venomweb Fang / Ghoul Fang / ...
134299	3618	Gobbler's Head / Hetaera's Bloodied Head
134300	5490	Wrathtail Head / Hetaera's Beaten Head
134302	5847	Mirefin Head / Hetaera's Bruised Head
134303	3509	Daggerspine Scale / Scale of Old Murk-Eye / Elder Crocolisk Skin / ...
134304	780	Torn Murloc Fin / Vile Fin Scale / Crocolisk Skin / ...
134305	1221	Underbelly Whelp Scale / Bundle of Crocolisk Skins / Giant Crocolisk Skin / ...
134306	275720	Rough Lizard Hide / Thicket Raptor Hide
134309	12460	Juju Might / Weathered Spine / Shed Dark Dragonscale
134311	12457	Juju Chill / Colossus of Zora's Husk
134312	12923	Awbee's Scale
134313	12451	Juju Power
134314	11831	Webbed Pterrordax Scale / Colossus of Ashi's Husk
134315	20384	Silithid Carapace Fragment / Flawless Black Dragonscale
134317	5840	Searing Tongue / Juju Ember / Pristine Hide of the Beast / ...
134318	11830	Webbed Diemetradon Scale
134319	11172	Silvery Claws / Juju Flurry / Juju Escape / ...
134321	5138	Harvester's Head / Pristine Crawler Leg / Solid Crystal Leg Shaft / ...
134322	274288	Oily Chimaera Hair
134323	4582	Soft Bushy Tail / Tuft of Gnome Hair / Wushoolay's Mane
134324	1596	Ghost Hair Thread / Twilight Whisker
134326	238831	Apple Rope / Sutara's Lasso
134327	4432	Sully Balloo's Letter / Lorgalis Manuscript / Scrap of Paper / ...
134328	5390	Fandral's Message / Proof of Deed / Nixx's Pledge of Secrecy / ...
134329	5799	Kravel's Parts Order / Lost Thunderbrew Recipe / Gryshka's Letter / ...
134330	5734	Super Reaper 6000 Blueprints / Bottom Half of Advanced Armorsmithing: Volume III / Top Half of Advanced Armorsmithing: Volume III / ...
134331	11446	A Crumpled Up Note / Tablet Transcript / Urgent Message / ...
134332	2725	Green Hills of Stranglethorn - Page 1 / Green Hills of Stranglethorn - Page 4 / Green Hills of Stranglethorn - Page 6 / ...
134333	4034	Stone of the Tides / Tor'gan's Orb / Trelane's Orb / ...
134334	3405	Raven Claw Talisman / Iron Pommel / Fel Orb / ...
134335	3913	Filled Soul Gem / Sigil of Arathor / Befouled Bloodstone Orb / ...
134336	1261	Midnight Orb / Ogre's Monocle / Soul Gem / ...
134337	210765	Orb of Des / Everburning Flame Core / The Eye of Az'olgothal
134338	2382	The Embalmer's Heart / Heart of Mokk / Grizzled Bear Heart / ...
134339	3164	Discolored Worg Heart / Hardened Tumor / Raptor Heart / ...
134340	5952	Corrupted Brain Stem / Felhound Brain / Gorishi Queen Brain / ...
134341	3919	Mistvale Giblets / Swoop Gizzard / Deprecated Scorched Heart / ...
134342	4894	Plainstrider Kidney / Beast Entrails
134343	1519	Bloodscalp Ear / Venomtail Poison Sac / Thunderhawk Saliva Gland / ...
134344	3619	Snellig's Snuffbox
134346	11512	Patch of Tainted Skin
134347	12366	Thick Yeti Fur
134349	15850	Patch of Duskwing's Fur / Soft Nightsaber Pelt
134350	15447	Living Rot
134352	229416	Warm Fur
134353	4742	Mountain Cougar Pelt / LeCraft Rabbit Pelt / Angerclaw Grizzly Hide
134354	4892	Durotar Tiger Fur / U'cha's Pelt / Prized Lion Hide
134355	2876	Duskbat Pelt
134356	5811	Frostmaw's Mane / Un'Goro Gorilla Pelt
134358	10650	Plague-Infested Quilboar Mane / Plagued Flesh Sample
134359	5051	Dig Rat / Grizzled Scalp
134360	3264	Duskbat Wing / Torn Bear Pelt
134361	5052	Unconscious Dig Rat / Shadowstalker Scalp / Bloodscalp Scalp / ...
134362	18969	Pristine Yeti Hide / Perfect Yeti Hide / Toughened Boar Hide
134364	11507	Spotted Hyena Pelt
134365	11479	Un'Goro Stomper Pelt / Frayed Abomination Stitching
134366	3720	Yeti Fur / Fine Moonstalker Pelt
134367	2671	Wendigo Mane / Un'Goro Thunderer Pelt / Chakuyak's Pelt / ...
134368	5810	Fresh Carcass / Fresh Zhevra Carcass
134370	6443	Deviate Hide / Tuft of Bloody Fur
134371	4839	Deprecated Demon Scarred Pelt / Echeyakee's Hide / Coyote Pelt / ...
134375	6064	Miniature Platinum Discs
134376	10717	Kim'Jael's Compass
134377	841	Furlbrow's Pocket Watch / A Simple Compass / Large Compass / ...
134384	273801	Marn's Warding Incense
134389	220167	Shimmering Grave Dust
134394	267413	Gnomeregan Archival Data
134400	1217	Unknown Reward / Pocked Black Box
134401	274795	Embroidered Scabbard
134411	20256	Warsong Gulch Ribbon of Sacrifice
134413	1699	Deprecated Jungle Stalker Tail / Inscribed Bark
134414	3408	Rune of Nesting / Worn Stone Token / Sigil of Strom / ...
134415	4094	Tablet Shard / Sigil of Thoradin / Tablet of Ryun'eh / ...
134416	4450	Sigil Fragment / Sigil of the Hammer
134417	10660	First Mosh'aru Tablet / Tablet of Kurniya / Third Mosh'aru Tablet / ...
134418	13815	Some Rune / Rune of Recall / Titanic Keystone
134419	9543	Simple Rune / Encrypted Rune / Hallowed Rune / ...
134420	10682	Belnistrasz's Oathstone / Marshal Windsor's Lost Information / Marshal Windsor's Lost Information / ...
134421	10589	Oathstone of Ysera's Dragonflight / Second Mosh'aru Tablet / Fourth Mosh'aru Tablet / ...
134422	280398	Heart of Neru
134427	247813	Waterlogged Saw / Saw Blade
134430	10466	Atal'ai Stone Circle / Stone Circle / Altered Black Dragonflight Molt / ...
134431	4654	Mysterious Fossil
134435	9466	Orwin's Shovel
134437	2609	Disarming Colloid / Nissa's Remains / Vicious Night Web Spider Venom / ...
134438	268812	Whispering Horror Residue / Seeping Slime Essence
134440	17224	Scrying Scope / Apple Scope
134441	3925	Jon-Jon's Golden Spyglass
134442	5077	Telescopic Lens / Kim'Jael's Scope
134450	280390	Carved Stone Trinket / Carved Stone Trinket
134452	239545	Weathered Night Elf Artifact
134455	6488	Simple Tablet / Encrypted Tablet / Hallowed Tablet / ...
134456	5797	Indurium Flake / Tablet of Sael'hai
134457	10538	Tablet of Beth'Amara / Signet of Beckoning: Fire / Signet of Beckoning: Thunder / ...
134458	6288	Atal'ai Tablet / Tablet of Verga / Tablet of Jin'yael / ...
134459	10458	Prayer to Elune
134460	279082	Gnarlpine Totem
134462	13352	Vosh'gajin's Snakestone / Fathom Core / Tablet of Manipulation
134464	238246	Tablet of Power / Fel-Tainted Rock
134486	19270	Three of Elementals / Four of Elementals / Five of Elementals / ...
134492	19276	Ace of Portals / Two of Portals / Three of Portals / ...
134493	19277	Portals Deck
134505	266251	Discarded Doll
134514	1987	Krazek's Fixed Pot / Krazek's Crock Pot / Carved Stone Urn / ...
134516	255875	Necromantic Garb / Gelkis Necromantic Garb
134517	22373	Wartorn Leather Scrap
134520	4863	Gnomish Tools
134522	15851	Lunar Fungus / Toxic Skullcap
134526	268664	Rotflesh Mushroom
134530	10639	Hyacinth Mushroom
134531	3502	Mudsnout Blossoms
134537	10444	Standard Issue Flare Gun
134544	231466	
134562	233368	
134563	228191	Shimmering Molten Mineral
134564	5493	Elune's Tear / Oracle Crystal
134566	4640	Sign of the Earth / Orthas' Favorite Gold Tooth
134568	240846	Magnetic Scrap
134572	2798	Rethban Ore / Atal'ai Tablet Fragment / [DNT] Fragment of Earth Essence REUSE / ...
134574	233364	
134575	5833	Indurium Ore / Sample of Indurium Ore
134576	1946	Mary's Looking Glass / [UNUSED] Abom Stoone
134577	3340	Incendicite Ore / Lesser Bloodstone Ore / Deepstrider Tumor / ...
134579	5733	Unidentified Ore
134707	4702	Prospector's Pick / Thazz'ril's Pick
134708	4617	Jaron's Pick / Mining Tools
134709	16311	Honorary Picks
134711	4613	Corroded Black Box / Gurubashi Mojo Madness / Essence of Xandivious / ...
134712	737	Holy Spring Water / Water of the Seers / Ritual Salve / ...
134713	274373	Barkskin Purification Tonic
134714	11412	Nagmara's Vial / [DNT] Fragment of Water Essence REUSE
134716	6624	Ken'zigla's Draught / Anthion's Holy Water
134717	2834	Embalming Ichor / Rot Hide Ichor / Sample Ichor / ...
134719	2858	Darkhound Blood / Nitroglycerin / Thunder Lizard Blood / ...
134720	248930	Quinn's Potion
134721	5460	Orendil's Cure / Lydon's Toxin / Jade Phial / ...
134731	226856	Guided Buoyancy Accelerant
134732	3251	Bethor's Potion / Vial of Innocent Blood / Murky Fire Sapta
134743	4904	Venomtail Antidote / Scorpashi Venom / Doomwarder Blood / ...
134748	238503	Wild Honey
134754	5186	Partially Filled Vessel / Filled Vessel / Filled Etched Phial / ...
134759	239005	Distilled Demonic Essence
134764	227768	Dreamjuice
134765	5621	Tourmaline Phial / Filled Tourmaline Phial
134771	242257	
134776	1257	Invisibility Liquor / Bottle of Zombie Juice / Crystal Phial / ...
134795	231452	Blood of the Lightbringer / Empty Reliquary
134797	5184	Filled Crystal Phial / Salty Scorpid Venom / Ketharas' Filled Vial / ...
134798	5623	Amethyst Phial
134799	1130	Vial of Spider Venom / Lurker Venom / Elixir of Suffering / ...
134800	21936	Frozen Ectoplasm / Squall-breakers Potion / Legashi Firewater
134801	13192	Filled Writhing Haunt Bottle
134802	12567	Filled Flasket / Filled Felstone Field Bottle / Unstable Potion
134804	13523	Blood of Innocents
134805	9523	Troll Temper / Vial of Dire Water
134806	19939	Gri'lek's Blood
134807	16663	Blood of the Black Dragon Champion
134809	11833	Gorishi Queen Lure / Stable Ectoplasm
134813	11243	Videre Elixir / Blood of Heroes / Scorched Ectoplasm
134814	3165	Minor Quinn's Potion / Iverron's Antidote
134815	10691	Filled Vial Labeled #1 / Filled Cursed Ooze Jar / Corrupted Felwood Sample
134817	12230	Felwood Slime Sample
134821	10610	Hetaera's Blood / Filled Dalson's Tears Bottle
134822	11131	Hive Wall Sample
134828	13193	Filled Gahrron's Withering Bottle
134830	17306	Stormpike Soldier's Blood
134836	10693	Filled Vial Labeled #3 / Filled Pure Sample Jar
134837	235509	Satyrweed Tincture / Hissing Serum
134844	12349	Cliffspring River Sample / Warsong Oil
134849	11752	Black Blood of the Tormented
134855	13180	Stratholme Holy Water
134856	5646	Vial of Blessed Water / Aspect of Neptulon / Aqual Quintessence
134857	10694	Filled Vial Labeled #4 / Filled Tainted Ooze Jar / Pure Un'Goro Sample / ...
134859	12235	Un'Goro Slime Sample
134862	18146	Darkspear Troll Mojo
134863	22754	Eternal Quintessence
134864	11132	Unused Scraping Vial
134865	12350	Empty Sampling Tube / Empty Firewater Flask / Empty Water Tube / ...
134867	279291	Drained Vessel
134868	16974	Empty Water Vial
134870	11682	Eridan's Vial / Hardened Flasket / Empty Felstone Field Bottle / ...
134871	14135	Unusual Ooze Vial
134880	20928	Qiraji Bindings of Command
134881	20932	Qiraji Bindings of Dominance
134882	20929	Carapace of the Old God
134883	20885	Qiraji Martial Drape
134885	20890	Qiraji Ornate Hilt
134886	20886	Qiraji Spiked Hilt
134887	20933	Husk of the Old God
134892	20927	Ouro's Intact Hide
134893	20888	Qiraji Ceremonial Ring
134894	20884	Qiraji Magisterial Ring
134895	20931	Skin of the Great Sandworm
134896	20873	Alabaster Idol
134897	20869	Amber Idol
134898	20866	Azure Idol
134899	20876	Idol of Death
134900	20870	Jasper Idol
134901	20868	Lambent Idol
134902	20879	Idol of Life / Wooden Figurine / Wooden Figurine
134903	20875	Idol of Night / Eldarath Relic
134904	20871	Obsidian Idol
134905	20867	Onyx Idol
134906	20878	Idol of Rebirth
134907	20877	Idol of the Sage
134909	20874	Idol of the Sun / Base of Atiesh
134910	20872	Vermillion Idol
134911	20882	Idol of War
134913	270300	
134918	220169	Symbol of Faith
134924	280686	Rod of Deep Dominion
134929	20864	Bone Scarab / Ivory Scarab
134930	20861	Bronze Scarab
134931	20863	Clay Scarab
134932	20862	Crystal Scarab
134933	20859	Gold Scarab
134935	20860	Silver Scarab
134936	20858	Stone Scarab
134937	1208	Maybell's Love Letter / Gramma Stonefield's Note / The First Troll Legend / ...
134938	3155	Remedy of Arugal / Ensorcelled Parchment / Nagaz Parchment / ...
134939	745	Marshal McBride's Documents / Stormwind Armor Marker / Deprecated Writ of Lakeshire / ...
134940	3512	Deprecated Contract for the Magistrate / Decrypted Letter / Stormpike Assault Orders / ...
134941	3504	Deprecated Encrypted Letterr / Gnome Race Ticket / Goblin Race Ticket / ...
134942	14679	Of Love and Family / Warsong Report / Blackthorne Documents
134943	5456	Divining Scroll / Gordunni Scroll / Raschal's Report / ...
134944	1971	Furlbrow's Deed / Fizsprocket's Clipboard / Neeka's Report / ...
134945	20455	Hive'Ashi Rubbing
134946	20454	Hive'Zora Rubbing / Twilight Page
134950	5919	Blackened Iron Shield
134951	5950	Reethe's Badge / Redpath's Shield
134953	275717	Raider's Shield
134955	5653	Deprecated Broken Razormane War Shield
134959	263993	Skybreaker Bulwark
134961	11179	Golden Flame / Ornate Mirror
134967	17346	Encrusted Silithid Object
135005	956	Deprecated Area Trigger Flag - Jasperlode mine / Deprecated Area Trigger Flag - Darkhollow Mine / Deprecated Area Trigger Flag - Fargodeep
135009	268805	Tazzik's Sweaty Shirt
135011	19723	Primal Hakkari Kossack
135019	13351	Crimson Hammersmith's Apron
135032	3909	Broken Armor of Ana'thek
135034	4884	Deprecated Small Scorpid Carapace / Cracked Silithid Carapace
135035	4885	Deprecated Large Scorpid Carapace / Intact Silithid Carapace
135050	17422	Armor Scraps / Primal Hakkari Shawl
135054	285872	Mantle of the Grand Crusader
135084	220570	
135125	22432	Devilsaur Barb
135127	286010	Broken Bone Trident
135128	2856	Iron Pike / Nimboya's Pike
135129	12847	Soul Stained Pike / Blood Stained Pike / Rot-Covered Harpoon
135138	5464	Iron Shaft / Shadowscythe
135139	5415	Thunderhorn Cleansing Totem / Wildmane Cleansing Totem / Reconstructed Rod / ...
135143	13370	Vitreous Focuser / Rudimentary Necromancy Staff / Enhanced Necromancy Staff / ...
135144	3515	Ataeric's Staff / Staff of Archmage Selwyn / Uthek's Draenethyst Staff / ...
135145	5652	Deprecated Cracked Razormane Wand
135146	210724	Hirzek's Staff
135147	256058	Uthek's Staff
135148	17323	Mulverick's Beacon / Guse's Beacon / Jeztor's Beacon / ...
135150	20515	Abyssal Scepter
135152	12896	First Relic Fragment / Second Relic Fragment / Third Relic Fragment / ...
135153	17191	Scepter of Celebras / Bough of Altek
135155	21939	Fel Elemental Rod
135159	18707	Ancient Rune Etched Stave / Ancient Rune Etched Stave / Makeshift Stickin' Spear / ...
135161	15750	Sceptre of Light
135162	271872	Broken Staff of Incinerator Gar'im
135163	10464	Staff of Command
135201	231722	Depleted Scythe of Chaos (Mischief) / Depleted Scythe of Chaos (Void) / Depleted Scythe of Chaos (Enthralling) / ...
135225	6753	Feather Charm
135227	6845	Burning Rock / Frostsaber E'ko / Winterfall E'ko / ...
135228	11266	Fractured Elemental Shard / Elemental Shard Sample / Cracked Necrotic Crystal
135229	10441	Glowing Shard / Essence of Eranikus / Nightmare Shard
135230	9326	Grime-Encrusted Ring
135231	3338	Deprecated Obsidian Stone / Smoldering Embers / Fel Iron / ...
135233	4524	Balloo's Memorial / Small Stone Shard
135234	4521	Alterac Granite / Large Stone Slab
135235	2658	Ados Fragment
135236	2660	Golm Fragment / Good Rock
135237	2659	Modr Fragment / Smooth Boulder
135238	2661	Neru Fragment / Well Stone
135239	5844	Fragments of Rok'Alim
135241	9592	Metallic Fragments / Irontree Heart
135242	2611	Crude Flint / Unrefined Ore Sample / Deprecated Rough Pebble
135253	268558	Trogg's Lucky Rock
135262	220168	Triple-Brewed Molten Lager / Quicklatch Sparker
135265	227819	Blessed Flame Mantle of the Dawn
135271	22228	Brilliant Sword of Zealotry
135272	4468	Sheathed Trol'kalar / Goodsteel's Balanced Flameberge
135276	3693	Humbert's Sword
135277	16024	Ashbringer Test 001 / Ashbringer Test 002
135279	228696	Heated Ancient Blade
135321	226201	Squire Cuthbert's Blade
135324	275635	Blade of House Perenolde / Jameson's Training Sword
135329	228697	Treated Ancient Blade / Unfinished Masterwork Sword / Phantasmal Blade / ...
135331	241654	
135335	268359	Ott's Masterwork
135349	11162	Linken's Superior Sword / Dormant Wind Kissed Blade DEPRECATED / Dormant Wind Kissed Blade
135357	11133	Linken's Training Sword / Shattered Sword of Marduk / A Dull and Flat Elven Blade
135422	247817	Waterlogged Axe
135432	6654	Torch of the Eternal Flame / Shadowforge Torch / Beacon Torch / ...
135434	6653	Torch of the Dormant Flame / Unlit Torch
135435	279821	Khaz Modan Timber
135437	743	Bundle of Charred Oak / Bundle of Akiris Reeds / Wood Pulp / ...
135444	241128	Pile of Portiporters
135454	281243	Hollee's Note
135461	277135	Forgotten Loa Idol
135463	3425	Woven Wand / Rod of Order / Dartol's Rod of Transformation / ...
135464	4525	Trelane's Wand of Invocation
135465	268581	Scoutmaster's Eye
135471	3708	Helcular's Rod / Rod of Helcular / Scepter of Vectus
135473	20447	Scepter of Beckoning: Fire / Scepter of Beckoning: Thunder / Scepter of Beckoning: Stone / ...
135474	6684	Snufflenose Command Stick
135482	227041	Scourge Shadow Scalpel
135495	275713	Raider's Bow
135530	258773	Broken Dart Trap
135610	238501	Pellet Gun / Coalbeard's Rifle / Sunhammer's Rifle / ...
135611	13256	Egan's Blaster
135614	13289	Egan's Blaster
135627	253258	The Hum Gun
135637	4027	Catelyn's Blade
135638	5651	Deprecated Dull Razormane Backstabber / Beguiler's Blade
135641	4523	Deprecated Shadow Hunter Knife
135643	284660	
135645	12663	Glyphed Oaken Branch / Petrified Bark
135650	10551	Thorium Plated Dagger
135652	232414	Dragontooth Blade
135657	12367	Pristine Yeti Horn / Unfinished Skeleton Key
135660	11462	Discarded Knife
135674	268052	Barnacle Encrusted Blade / A Curious Blade
135679	47196	
135705	220916	Thunderstomp Stegodon Horn
135725	12219	Unadorned Seal of Ascension
135775	270298	Unholy Icon
135799	220213	Fel Lifeblood / Fel Mote
135803	209779	Mote of Mannoroth
135805	21989	Cinder of Cynders
135813	18169	Flame Mantle of the Dawn / Flame of Orgrimmar / Flame of Stormwind
135817	17331	Hand of Gehennas
135819	11751	Burning Essence / Flame of the Undercity / Flame of Ironforge
135824	11230	Encased Fiery Essence / Duke's Seal / Flame of Thunder Bluff / ...
135825	274044	Twisted Fire Totem
135841	17409	Encrusted Crystal Fragment
135849	18170	Frost Mantle of the Dawn
135858	255662	Mana Sieve
135865	9595	Hippogryph Muisek
135894	18705	Mature Black Dragon Sinew / Enchanted Black Dragon Sinew
135896	2625	Menethil Statuette / Menethil Statuette / Menethil Statuette / ...
135923	276614	Zayus's Exorcism Censer
135933	238517	Mark of the Queen
135940	20078	Zandalar Signet of Serenity
135957	239197	
135987	18171	Arcane Mantle of the Dawn
135992	3863	Jungle Stalker Feather / Trophy Swoop Quill / Washte Pawne's Feather / ...
135996	10722	Kim'Jael's Stuffed Chicken
135997	4848	Battleboar Snout
136004	235518	Timbermaw War Banner
136006	13320	Arcane Quickener
136007	11514	Fel Creep
136008	276893	Blackmaw Ritual Totem
136018	9597	Mountain Giant Muisek
136030	220166	Fiery Infernal Core
136061	279225	Vilebranch Totem
136063	3877	Talon of Tethis / Raptor Talon Amulet / Windfury Talon / ...
136064	18708	Petrified Bark
136065	5169	Timberling Sprout / Branch of Cenarius / Heartswood
136067	20373	Stonelash Scorpid Stinger / Stonelash Pincer Stinger / Unruptured Stalker Gland
136072	246885	Soft Cow Doll
136074	9593	Treant Muisek / Packet of Tharlendris Seeds / Nature Mantle of the Dawn / ...
136085	18703	Ancient Petrified Leaf
136091	220216	Infernal Lasso
136092	14628	Imbued Skeletal Fragments
136098	20465	Crystal Unlocking Mechanism
136107	251279	[DNT] Fragment of Air Essence REUSE
136113	3412	Webwood Spider Silk / Surgical Spidersilk
136116	235788	Enthusiastic Wisp
136120	21146	Fragment of the Nightmare's Corruption / Fragment of the Nightmare's Corruption / Fragment of the Nightmare's Corruption / ...
136121	236325	
136129	13251	Head of Baron Rivendare
136133	11080	Gor'tesh's Lopped Off Head
136134	13356	Somatic Intensifier
136140	6487	Vile Familiar Head / Head of the Broodlord Lashlayer
136141	236324	
136143	236323	
136146	236326	
136152	13354	Ectoplasmic Resonator / Eye of C'Thun
136155	11753	Eye of Kajal / Saltwater Murloc Eye
136160	21152	The Nightmare's Corruption
136162	14610	Araj's Scarab
136163	20644	Nightmare Engulfed Object
136168	3496	Mountain Lion Blood / Winterspring Blood Sample / Blood of the Legion / ...
136183	13250	Head of Balnazzar
136185	18173	Shadow Mantle of the Dawn
136188	13357	Osseous Agitator
136193	272020	Felvine Seed
136206	17354	Master Ryson's All Seeing Eye
136210	236750	Amberhall's Soulstone
136217	5062	Raptor Head
136218	4866	Zalazane's Head
136220	5067	Serena's Head
136222	16408	Befouled Water Globe / Strange Water Globe / Clouded Water Globe
136232	5389	Corrupted Furbolg Totem
136242	210056	Tincture of Waking Death
136244	22227	Starbreeze Village Relic
136248	14523	Demon Pick / Pristine Mattock
236151	280502	Relic of the Fang / Relic of the Claw / Relic of the Silent Shadow
236211	258296	Vial of Earth Song Water
236222	242366	Enchanted Gyrozephyr
236263	239196	
236266	246721	Seal of the Warrior
236295	210713	Tortured Soul / Tortured Soul
236297	213579	Brimstone Carving
236301	227743	Obsidian Power Core
236407	223330	Pulsating Eye / Pulsating Eye / Vibrating Eye / ...
236436	238057	Krellian's Head
236439	10597	Head of Magus Rimtori
236489	236397	
236511	216945	Curious Dalaran Relic
236553	281240	Tom's Gift
236695	265750	Chogg's Head / Zac's Head
236697	277957	Primitive Key
236761	239223	House Prop
236868	235510	Bramblesnap's Panacea
236873	234818	Essence Bottle
236875	213554	Vial of Crystal Water
236878	213558	Elemental Salve
236879	216948	Odd Dalaran Relic
236902	239302	Scarlet Uniform Belt
236994	247818	Waterlogged Toolbox
236995	220917	Box of Scarlet Dye
236996	254545	Well Water Sample Kit / [UNUSED] Mine Water Sample Kit / Abandoned Belongings / ...
236997	219488	Star-Touched Dragonegg
236999	219406	Unhatched Green Dragon Egg
237001	220525	Glowing Fragment of Air
237002	221358	Glowing Fragment of Earth
237003	221356	Glowing Fragment of Fire
237004	275851	Necrotic Crystal Fragment
237006	221357	Glowing Fragment of Water
237007	238497	Air Elemental Core
237013	273852	Glowing Crystal
237018	221545	Deciphered Warlock Notes
237045	267137	Krol'dok Moulding / Krol'dok Moulding
237066	213527	Smuggler's Spice Blend
237070	221361	Zukk'ash Resin
237132	221360	Farraki Papyrus
237133	220775	Engineering Exchange Ticket
237134	239218	Stoneshaper's Notes
237178	210026	Symbol of the Third Owl
237179	272123	
237185	231814	Deadwood Tribal Beads
237190	227767	Flamestone Cluster
237193	212792	Eye of the Tempest
237204	230908	Imbued Essence of Fire
237205	230948	Imbued Essence of Frost
237233	210044	Symbol of the First Owl
237235	255656	Pylon Fragment
237236	255657	Pylon Shard
237244	216946	Glittering Dalaran Relic
237247	260466	A Blood Spattered Letter / Advisor Emerson's Instructions
237249	236002	List of Components
237268	242224	Basket of Hearts / Surplus Crops
237271	279937	Collecting Basket
237277	232312	Blood of the Lightbringer / Banner Scrap
237281	221366	Gold Slaughter Coin
237282	221365	
237283	221364	
237297	285808	Eye of Blackhand
237298	279279	Peerless Eye
237299	210953	Eye of Bhossca / Eye of Mugg
237309	216951	Slippery Dalaran Relic
237316	238899	Assorted Fish
237331	265066	Hearty Stew
237339	254548	Longshore Murloc Gill / Sand Crawler Meat
237345	251780	Rabbit Carcass
237349	238507	Mammoth Shark Steak
237371	219491	Dreampearl
237372	209693	
237377	210183	Horn of Xelthos
237379	274029	Ornate Shackle Key
237381	221314	Wanted Notice
237385	274268	Dark Iron Map
237386	271770	Explorers' League Cartographer's Kit
237388	211269	Primitive Drawing
237389	210053	Dire Wolf Paw
237398	235256	Severed Legashi Horn
237400	268422	Velvet of Kala'th's Horn
237412	268647	Big Ball o' Bait
237413	227914	
237414	274163	Vacant Heart
237415	240832	Venom-dripping Heart
237416	252670	Prideclaw Pelt
237418	267414	Pristine Leopard Pelt / Chillwind Chimaera Fur
237421	274586	Rustleaf Fox Tail
237424	210045	Shadeleaf / Dewy Lasher Frond
237425	247963	Herbal Soil Poultice
237426	282028	Broken Frond of Celastrus
237446	286104	Longwalker Malah's Report
237447	270309	The Second Tablet of I'lalai
237448	258774	Gimashi's Findings / Azore's Transcription / The Third Tablet of I'lalai
237449	270311	The Fourth Tablet of I'lalai
237451	213422	Illegible Recipe / The First Tablet of I'lalai
237477	231995	Watcher's Eye
237490	227685	Modified Shadow Scalpel
237510	213736	Corroded G-7 C.O.R.E. Processor
250624	238794	Unappetizing Leftovers
250627	241653	
251535	211426	Bundle of Dried Cedar Twigs
251962	219935	Kajind's Blade
252172	242256	
252178	271653	Goblin Degreaser
252996	231837	Shadow Carving
294473	219520	Moonglow Dragonegg
294479	277128	Bloodtalon Matriarch Eggs / Perfect Razormaw Egg
294481	270865	Titan Relic / Titan Relic / Titan Relic / ...
305162	216947	Whirring Dalaran Relic
310733	274045	Twisted Earth Totem
319458	269719	Trapped Game
338485	216950	Creepy Dalaran Relic
348282	213573	
348537	277140	An'she's Radiance
348548	279915	Nord'el / Nord'el
348767	233371	
366767	270305	Brinescale Trident
367602	285873	Shattered Pauldron of Rivendare
413571	275019	Supply Bundle
441146	246684	Highborne Treasure Fragment
441148	251520	Last Scrawlings of Edward Heartweaver
441150	268560	Troll's Pendant / Voodoo-Infused Artifact
443368	279415	Ash of Asharell
451164	276783	Spirit of Retribution
454040	268521	Swineherd's Staff
454050	272313	Ancient Hilt
454051	278402	Unstudied Artifact
454054	266434	Resaan's Heirloom
454482	265738	Sootfur's Pelt
458173	265105	Lady's Tear Moss
458235	269326	NOT USED
458243	278744	Mirage Mirror
458717	268580	Intact Limbs
461802	274966	Silvermoon Shimmerwine
463488	274289	Dwarven Heirloom
463516	278083	Ceremonial Flint and Tinder
463862	286215	Vial of Animal Blood
463877	253595	Flutterfly Dust
463878	276070	Chol'aruk's Head
464030	273323	Slimy Pinecone
464078	274949	Scrap of Horde Heraldry
464484	285960	Everfrost Sample
465841	254552	Remote Detonator Kit
465875	286415	Reliquary of Tyr
512902	271650	Crawler Spittle
514018	246780	Heart of Vek'zol
516666	276894	Ancient Gurubashi Idol
537444	246722	Seal of the Ranger
537768	253666	Flutterfly Swatter
538438	267361	Enchanted Silver Ingot
538439	259226	Spectral Iron Ore
538575	274046	Twisted Water Totem
538576	274047	Twisted Air Totem
611424	245983	Ursine Heirloom
613602	274979	Hyjal Silphium
614747	247892	Verdant Leaves
623960	266156	Fresh Manure
644376	270343	I'lalai Fetish
644435	277277	Olgra's Adornments
645112	257941	Windsong Crawler Meat
647735	252673	Shen'dar Village Offering Coffer / Indari's Offering / Taleen's Offering
650640	272004	Marsh Gas Vial
656442	266154	Lumber Tree Seed
656679	257128	Zephyrseed
656680	260176	Untainted Seed
797547	268633	Sea Monster's Head
838683	280330	Carnage's Head
839910	277267	Faladiel's Heart
840195	271880	Activated Brimstone Carving
840942	249692	Head of Varrox Bleakhoof
876366	270299	
959842	250773	Nordrassil Root Cap / Uninfected Root Sample
960696	286214	Duskweed Petal
961616	286012	Orcish Dagger
967886	262802	Moonveil Moss
970830	286205	Half-Eaten Fish
970833	271657	Fresh Chum
970852	258530	Lucky Lure
970887	265837	Kilgar's Head
975736	280369	Dragonmaw Armaments / Stolen Weapon
984842	259229	Vindael's Spectral Pickaxe / Excavation Tools / Excavation Tools
986484	254676	Suspicious Industrial Supplies
986485	268810	Ruzzgot's Shipment
1003586	269233	Ashen Infused Crystal
1003590	247805	Stolen Enchanting Supplies
1003594	286269	Glowing Crystal Fragment
1014021	272126	Makeshift Bandages
1020384	251924	Signet of Akir
1029749	249696	Tusks of the Unbroken
1033183	271771	Drained Crystal Fragment
1041860	278162	Pouch of Chipped Hearthstones
1063300	275636	Royal Aegis of Perenolde
1119937	286009	Aggor's Belt
1135365	274412	Fel-Slime Crystal
1341655	254695	Fel-Tainted Remains / Fel Ash Sample
1360040	267234	Twilight Bangle
1377394	246938	Tear of Mennar / Coalesced Mana Crystal
1379232	255658	Al'Aketh Windstone Charm
1387609	279379	Jar of Snow / Ceramic Jar
1391616	273883	Ca'zass's Head
1391617	280610	Lord Sarthiss' Head
1396983	268967	Token of the Wild King
1498849	266157	Jumbo Crawfish Shell
1500865	279048	Alexston's Reply
1500866	281014	Vine-Wrapped Scroll / Kristof's Report
1500874	279045	Thundris' Letter
1500917	285949	Blood of Immol'thar
1500940	269011	Ash-tainted Sap / Fel-Slime Ooze
1505931	282420	Folded Parchment
1505936	254871	Bloody Note
1505955	284151	Essene's Note
1505961	274396	Fel Ash Experimentation Notes
1505962	268705	Blood and Battle
1506449	257809	Parcel of Mail
1506461	267263	Bundle of Lion Pelts / Bundle of I'lalai Findings / Misplaced Package
1506463	279481	Package of Pristine Pelts
1508484	251781	Head Scratcher's Scratchers
1508495	268586	Trapclaw's Pincer
1508517	254378	Shriekling Talons
1516562	267225	Gnawed Horse Skull
1519421	272932	Parcel of Supplies
1519432	259268	Bag of Thorn Seeds
1535080	249698	Feathered Charm Necklace
1547468	253710	Bruuz's Dorsal Fin
1547473	286008	Naga Spinefin
2032171	267073	Twilight Finger Bone
2057577	269013	Altered Concoction of Cleansing
2057578	268675	Refined Concoction of Cleansing / Neutralizing Concoction
2065622	258772	Windstone Cluster
2066012	253597	Lowlands Galestrider Tenderloin
2066025	265808	Sweetberry
2103806	263493	Hippogryph Down
2103842	263415	Raani's Lucky Feather
2103874	278242	Duskbat Wing Membrane
2103905	277972	Mirrorscale's Wing
2175564	281331	Windshaper Ritual Dagger
2200994	246725	Seal of the Warden
2492254	268518	Head of the Baron
2576092	260880	Air Construct Core
2576094	262357	Wind Hollow Essence
3159928	285952	Stone Heart of the Watcher
3528296	276916	The Coldbringer's Eye
3549050	277269	Kuramaa's Mask
3586020	263931	Crudely Fashioned Report
3586022	278081	Sinew Thread
3610517	275958	Abandoned Supplies
3717598	273308	Disease Ward - Fel Ash Experimentation Notes
3717599	273002	Slime Ward - Fel Ash Experimentation Notes
3717601	273310	Alchemy Ward - Fel Ash Experimentation Notes
3717602	273309	Vessel Ward - Fel Ash Experimentation Notes
3736888	279591	Marek's Croc-Hunting Knife
4094821	254584	Index Esoteria
4218759	257942	Vulgara's Head
4272433	260244	Benevolent Bouquet
4279015	252948	Cleansed Felbloom
4497596	268825	Bottle of Whispers
4554439	286325	Avala's Core
4554440	260881	Crystallized Lightning
4554448	277129	Fragment of the Firelands
4559256	247877	Rough Wolf Pelt / Savannah Lion Hide
4620675	278079	Bundle of Herbs
4622283	265141	Bloody Heirloom
4624657	273168	Olvek's Guide to Tinctures, Tonics, and Toxins
4624734	273169	The Lost Magic of the Runemasters
4624793	276890	Zarla's Journal
4630415	285868	Eye of Drakkisath
4636981	273845	Faintly Glowing Staff
4638422	263418	Shadowsong Family Signet / Shadowsong Family Signet
4638528	249390	Seals of the Sin'dorei
4638724	233791	
4638725	235143	
4638726	235142	
4882765	253247	Banner of Ironforge
4901295	249694	Totem of Ursoc
4905324	249693	Totem of Ursol
5172975	257945	Pilfered Windstone
5221396	266884	Robbie's Hat
5351059	256528	
5536647	285963	Mote of Corruption
5764922	271776	Glade Viper Venom
5764924	273001	Gloomrise Toxin Sample
5764926	273181	Crystalline Silk
5768267	246683	Treasure Trowel 3000
5840609	252665	Head of Urs'anah
5904995	229911	
5906169	231901	Truthbearer
5931165	277199	Pouch of Smoldering Incense
5931199	251961	Arcane Mote
5931383	279601	Intact Raptor Hide
5931402	285953	Crown Jewels of Eldre'Thalas
5948147	277959	Putrescent Wolf Organs
5948193	285962	Gandling's Signet Ring
5976943	273304	Prickly Pinecone
5976945	248975	Seed of the Ancients
6119035	257107	Shriekling Matriarch's Head
7349175	281630	Scarlet Keyring
]=] },
	{ key = [=[armor]=], label = "Gear: armor", icons = [=[
132371	234002	
132389	23075	Death's Bargain
132390	23238	Stygian Buckler
132848	272429	Idol of Synthesis
132942	208689	Ferocious Idol
133734	278278	
133736	272435	Libram of Law
133743	272436	Libram of Economy
133744	272434	Sentinel's Libram
133745	209574	Tenets of the Silver Hand / Libram of Infusion
134153	15888	Deprecated Glorious Shield
134233	210534	Idol of the Wild / Idol of the Ursine Twins
134321	2021	Green Carapace Shield / Deprecated Shield of the Spider Princess / Black Husk Shield
134495	213351	
134532	209576	Mystic Mushroom
134903	208414	Lunar Idol / Unbalanced Idol
134912	22397	Idol of Ferocity / Idol of Brutality / Idol of the Heckler / ...
134913	22399	Idol of Health / Idol of Longevity
134914	22398	Idol of Rejuvenation / Idol of the Moon / Idol of Shifting Tides
134915	22402	Libram of Grace / Libram of Light / Steadfast Libram
134916	22401	Libram of Hope / Libram of Divinity / Libram of Discovery / ...
134917	22400	Libram of Truth / Libram of Fervor
134918	22396	Totem of Life / Totem of Flowing Water / Totem of Sustaining / ...
134919	22395	Totem of Rage / Totem of the Storm / Totem of Ancestral Protection / ...
134920	22345	Totem of Rebirth / Kajaric Icon / Totem of Thunder
134929	228180	
134947	1168	Skullflame Shield / Deadskull Shield
134948	1979	Wall of the Dead / Gold Lion Shield / Jouster's Crest / ...
134949	1193	Banded Buckler / Wall Shield / Warrior's Shield / ...
134950	1201	Dull Heater Shield / Monster - Shield, Kite Metal / Monster - Shield, Large Wooden / ...
134951	143	Monster - Shield, Stormwind Guard / Combat Shield / Dwarven Defender / ...
134952	1203	Aegis of Stormwind / The Green Tower / Kite Shield / ...
134953	4507	Pit Fighter's Shield / Phalanx Shield / Gothic Shield / ...
134954	11199	Engineer's Shield 1 / Engineer's Shield 2 / Engineer's Shield 3 / ...
134955	876	Worn Wooden Buckler / Dented Buckler / Small Targe / ...
134956	2441	Ringed Buckler / Reinforced Targe / Metal Buckler / ...
134957	2222	Tower Shield / Deflecting Tower / Salbac Shield / ...
134958	13254	Astral Guard / Saltstone Shield / Milli's Shield / ...
134959	9661	Earthclasp Barrier / Observer's Shield / Putridus Wall / ...
134960	7120	Ruga's Bulwark / Rhombeard Protector / Bloodspattered Shield / ...
134961	9706	Tharg's Disk / Mountainside Buckler / Symbolic Crest / ...
134962	2040	Troll Protector / Trickster's Protector / Driftmire Shield / ...
134963	10767	Savage Boar's Guard / Tyrant's Shield / Lofty Shield / ...
134964	13245	Kresh's Back / War Paint Shield / Petrified Bark Shield
134965	13375	Crest of Retribution / Warbringer's Shield / Ironhide Shield / ...
134966	12602	Draconian Deflector / Warstrike Buckler / High Chief's Shield / ...
134967	6447	Worn Turtle Shell Shield / Jade Deflector / Pathfinder Guard / ...
134968	19915	Zulian Defender / Buru's Skull Fragment / Jagged Obsidian Shield
134969	21269	Blessed Qiraji Bulwark
134970	21610	Wormscale Blocker
134971	23043	The Face of Death
134972	22818	The Plague Bearer
134973	22819	Shield of Condemnation
134984	241018	
134985	241017	
135461	274608	Maw of Min'loth
135464	22316	Test Relic
135741	18168	Force Reactive Disk
135829	263436	Firestorm Totem / Burning Totem
135832	206382	Tempest Icon
135835	19321	The Immovable Object
135839	232409	
135940	1547	Shield of the Faith / Ornate Shield / Hyperion Shield / ...
135964	10078	Lord's Crest
135971	9974	Overlord's Shield
136008	215436	
136019	278440	
136051	15889	Deprecated Jademir Scale Shield
136061	206954	Idol of Ursine Rage / Idol of the Raging Shambler
136063	249441	Talons of Wrath
136085	9888	Deprecated Elven Protector
136162	1169	Blackskull Shield / Dragonscale Buckler
136185	10366	Demon Guard
136243	213412	
236162	279250	Idol of Swiftness
236168	239103	
236307	213390	
237433	246378	
237508	233988	
310733	209575	Polished Driftwood Icon
463485	272430	Swarming Idol
514535	270270	Scale of the Tidebender
611424	263435	Mark of Urs'endris / Enraged Idol
1020304	272432	Totem of the Storm
4667424	272431	Tidal Totem
5210047	241015	
5904997	224280	
5906231	224279	
5927655	279249	Totem of Urgency
5934896	274477	
6653605	237851	
7793188	257255	Highlands Defender's Shield / Windshaped Shield / Defender's Aegis / ...
7869438	278658	
7956963	278216	Evergreen Shield
]=] },
	{ key = [=[weapon]=], label = "Gear: weapons", icons = [=[
132330	3463	Silver Star / Iron Star
132392	1386	Thistlewood Axe / Keen Throwing Knife / Large Throwing Knife / ...
132393	870	Fiery War Axe / Burning War Axe / Limb Cleaver
132394	2025	Bearded Axe / Thermaplugg's Left Arm / The Minotaur / ...
132395	1196	Tabar / Grinning Axe / Monster - Axe, 2H Large Double Bladed / ...
132397	2823	Mo'grosh Can Opener / Arced War Axe / Scythe Axe / ...
132400	9626	Dwarven Charge / Worn Battleaxe / Arcanite Reaper / ...
132401	2491	Large Axe / Barbaric Battle Axe / Bloodspiller / ...
132402	1311	Deprecated Oslow's Wood Cutter / Broad Axe / Wood Chopper / ...
132403	6975	Whirlwind Axe / Colossal Great Axe / Nightfall
132405	1220	Lupine Axe / Obsidian Cleaver
132406	2291	Kang the Decapitator
132407	274654	Sandfury Guillotine
132408	1680	Headchopper / Black Metal War Axe / Barbarian War Axe / ...
132409	1521	Lumbering Ogre Axe / Monstrous War Axe / Shiny War Axe / ...
132410	3111	Crude Throwing Axe
132414	1828	Stone War Axe / Belgrom's Revenge
132415	3325	Vile Fin Battle Axe / Bronze Battle Axe / Supercharger Battle Axe / ...
132416	11931	Dreadforge Retaliator / Severance / Old Guard Retaliator
132417	2203	Brashclaw's Chopper / Skullchipper
132418	12769	Bleakwood Hew / Hellslayer Battle Axe / Executioner's Cleaver / ...
132427	19900	Zulian Stone Axe
132447	228108	
132453	275824	Wardcleaver
132456	284257	Icesworn Decapitator
132636	228116	
132931	6367	Big Iron Fishing Pole / Nat Pagle's Extreme Angler FC-5000 / Arcanite Fishing Pole
132932	6256	Fishing Pole / Strong Fishing Pole / Darkwood Fishing Pole / ...
133025	213559	
133057	285279	Cracked Blacksmith Hammer / Mithril Blacksmith Hammer / Arcanite Blacksmith Hammer
133626	285275	Satchel of Copper Bombs
133629	285278	Satchel of Dark Iron Bombs
133635	285276	Satchel of Bronze Bombs
133640	285277	Satchel of Iron Bombs
133718	5239	Blackbone Wand
133723	284696	Carved Furbolg Tooth
133724	285100	Serrated Raptor Teeth
133729	12605	Serpentine Skuller / Skul's Ghastly Touch
133732	13938	Bonecreeper Stylus
134400	279871	
134427	285292	Dull Sawblade
134520	287066	Wizlo's Tuning Wrench
134536	9422	Shadowforge Bushmaster / Golemsight Long Gun
134537	1046	Deprecated Light Blunderbuss / Deprecated Heavy Blunderbuss
134707	1959	Cold Iron Pick
134708	756	Tunnel Pick / Rock Chipper
134709	1893	Miner's Revenge
135124	4900	Test Spear / Branding Rod
135128	5870	Monster - Throwing Spear / Skypierce Javelin
135129	5557	Fast Test Spear
135130	228165	
135131	12986	Monster - Spear, Broad Notched
135139	5069	Fire Wand / Charred Razormane Wand / Cookie's Stirring Rod / ...
135143	15283	Lunar Wand / Unstable Power Core / Moongazer's Wand
135144	5245	Summoner's Wand / Rod of Sorrow / Greater Magic Wand
135145	16789	Captain Rackmore's Tiller
135147	15281	Glowstar Rod
135150	11748	Pyric Caduceus / Crimson Shocker / Crimson Shocker
135154	9381	Earthen Rod
135279	6088	Monster - Torch, Ranged
135353	9376	Jang'thraze
135355	9377	Sang'thraze
135419	872	Rockslicer / Dwarven Tree Chopper / Sharp Throwing Axe / ...
135420	2483	Rough Broad Axe / Copper Battle Axe / Severing Axe / ...
135421	3131	Weighted Throwing Axe / Throwing Tomahawk / Quilrager Throwing Axe
135422	274643	Gutcutter Hatchet
135423	926	Battle Axe / Crude Battle Axe / Short-handled Battle Axe / ...
135424	1318	Night Reaver / Beaten Battle Axe / Slayer's Battle Axe / ...
135425	3107	Keen Throwing Knife / Darnassian Knife / Serrated Knife / ...
135426	2945	(OLD)Medium Throwing Knife / Small Throwing Knife / Boot Knife / ...
135427	3108	Heavy Throwing Dagger / Wicked Throwing Dagger / Dusksteel Throwing Knife / ...
135428	278260	
135429	278540	
135431	284587	Ankle Slicers
135432	9483	Flaming Incinerator / Torch of Light
135463	5214	Wand of Eventide / Monster - Wand, Basic / Monster - Wand, Jeweled - Green / ...
135464	4547	Gnomish Zapper / Deprecated Apprentice Wand / Test Wand JChow / ...
135465	6797	Eyepoker / Plaguerot Sprig / Smokey's Fireshooter / ...
135466	5252	Wand of Decay / Pestilent Wand / Dancing Flame / ...
135467	6677	Spellcrafter Wand / Icefury Wand / Gyromatic Icemaker / ...
135468	5208	Smoldering Wand / Scorching Wand / Umbral Wand / ...
135469	5207	Opaque Wand / Dusk Wand / Cairnstone Sliver / ...
135470	11860	Charged Lightning Rod
135471	7513	Ragefire Wand / Jaina's Firestarter / Wand of Allistarj / ...
135473	5215	Ember Wand / Firebelcher / Burning Sliver / ...
135474	18761	Oblivion's Touch / Nature's Breath / Sparkling Crystal Wand / ...
135475	249237	Greater Eternal Wand / Peacekeeper Wand
135480	238918	
135481	22820	Wand of Fates / Wand of the Whispering Dead
135482	22821	Doomfinger
135485	220604	
135486	241012	
135562	1455	Blackrock Champion's Axe / Heavy Ogre War Axe / Corpsemaker / ...
135572	5318	Zhovur Axe / Dark Iron Sunderer / Lord Alexander's Battle Axe
135575	7717	Ravager / Will of the Mountain Giant
135576	2523	Bullova / Reef Axe / Angerforge's Battle Axe
135578	9425	Pendulum of Doom
135579	13983	Gravestone War Axe
135580	1263	Brain Hacker / Flameslash Crescent
135581	12775	Huge Thorium Battleaxe / The Nicker
135610	2508	Old Blunderbuss / Dirty Blunderbuss / Shoddy Blunderbuss / ...
135611	2509	Ornate Blunderbuss / Shrapnel Blaster / Glass Shooter / ...
135612	2552	Monster - Gun / Rust-covered Blunderbuss / Cheap Blunderbuss / ...
135613	2511	Hunter's Boomstick / Privateer Musket / Blasting Hackbut / ...
135614	3041	"Mage-Eye" Blunderbuss / Sniper Rifle / Master Hunter's Rifle / ...
135615	2100	Precisely Calibrated Boomstick / Moonsight Rifle / Chesterfall Musket / ...
135616	2510	Solid Blunderbuss / Flash Rifle / Deadly Blunderbuss / ...
135617	2098	Double-barreled Shotgun / Explosive Shotgun / Lil Timmy's Peashooter / ...
135618	2099	Dwarven Hand Cannon / Blastershot Launcher / Blastershot Launcher
135619	19853	Gurubashi Dwarf Destroyer / Silithid Husked Launcher / Larvae of the Great Worm / ...
135620	21272	Blessed Qiraji Musket / Toxin Injector
135626	240843	
135627	240925	
135641	2946	Balanced Throwing Dagger / (OLD)Wicked Throwing Dagger / Monster - Throwing Knife / ...
135645	5071	Shadow Wand / Novice's Practice Wand / Dreadwhisper's Touch
135646	274292	Houndmaster Boomerang / Beastculler's Knife
135648	287077	Demonbane Knife
135650	287061	Cheese Knife / Bladewhisper's Namesake / Lard's Lunch Slicer
135653	287059	Footman's Pocketknife / Goblin Switchblade
135654	13534	Banshee Finger
135655	287068	Excavated Dagger
135662	285284	Balanced Knives / Noggle's Razorblade
136157	286743	Riptear's Spare Arm
236201	240993	Tim's Test Ranged Weapon
325907	227688	
1059116	274929	Hurley's Felling Axe
5502806	251960	Yngwe's Axe
6641771	237482	
7802125	263430	Windbough Wand
7816733	276469	Monster - 2H Mace, Barrow Deeps - Dark / Monster - 2H Mace, Barrow Deeps - Red
7816757	278667	
7816778	278669	
7956964	278226	
7957675	278217	Forest Defender's Axe
]=] },
	{ key = [=[consumable]=], label = "Consumables", icons = [=[
132089	5225	ggggfg
132098	217346	Numbing Poison
132100	217347	Atrophic Poison
132108	217345	Sebacious Poison
132161	284666	Wolf Whistle
132165	202251	Bag of Pet Treats
132189	15778	Mechanical Yeti / Mechanical Greench
132203	212568	Wolfshead Trophy
132273	6947	Instant Poison / Instant Poison II / Instant Poison III / ...
132274	3775	Crippling Poison / Crippling Poison II / Grilled King Crawler Legs / ...
132288	231914	
132290	2892	Deadly Poison / Deadly Poison II / Deadly Poison III / ...
132307	7969	Mithril Spurs
132369	10684	Colossal Parachute
132381	4842	test / Eric Test Item A
132383	1178	Explosive Rocket
132385	5859	Party Grenade
132386	6038	Giant Clam Scorcho
132387	17163	Eric Test Item B / Hardpacked Snowball
132392	19977	
132394	13294	dsds
132482	20365	
132483	21832	Mercer's Hat
132484	279972	Faction Banner / Faction Banner
132485	23701	[PH] Victorious Standard of the Horde [DEP]
132486	23700	[PH] Glorious Standard of the Alliance [DEP]
132488	10448	
132489	10452	Fizzy Energy Drink / 9-60 Battery Pack
132594	6812	Case of Elunite / Goblin "Boom" Box
132596	22118	Otherworldly Treasure
132597	21969	
132598	21922	Compact Critter Carrier
132608	23379	Cinder Bracers
132621	1262	Keg of Thunderbrew / Jug of Badlands Bourbon / Molasses Firewater
132636	227855	
132761	14542	Kravel's Crate / Promotion Test Item / Camp Chair
132763	246347	
132764	13761	Frozen Eggs
132765	5880	Crate With Holes
132767	206466	Prairie Crown / Glade Crown
132788	9260	Volatile Rum / Cuergo's Gold / Cuergo's Gold with Worm / ...
132789	1645	Moonberry Juice
132790	4600	Cherry Grog / Rumsey Rum / Darkmoon Special Reserve / ...
132791	4952	Stormstout / Raptor Punch / Bartleby's Mug / ...
132792	2594	Flagon of Dwarven Honeymead / Mug of Shimmer Stout / Dark Dwarven Lager / ...
132793	1119	Bottled Spirits / Conjured Water / Empty Vial Labeled #4 / ...
132794	159	Refreshing Spring Water / Deprecated Mountain Spring Water / Conjured Fresh Water / ...
132795	3703	Southshore Stout / Cheap Beer / Rumsey Rum Light
132796	1205	Melon Juice / Junglevine Wine
132797	2723	Bottle of Dalaran Noir / Conjured Spring Water / Holiday Spirits / ...
132798	1072	Full Moonshine / Conjured Sparkling Water / Steamwheedle Fizzy Spirits / ...
132799	1708	Sweet Nectar / Bubbly Beverage / Permanent Lung Juice Cocktail
132800	2686	Thunder Ale / Rhapsody Malt / Trogg Brew / ...
132801	11846	Wizbang's Special Brew / Hyjal Nectar / Powerful Anti-Venom
132802	10841	Goldthorn Tea / Tea with Sugar / Blended Bean Brew / ...
132803	13813	Blessed Sunfruit Juice / Winter Veil Eggnog
132804	12212	Jungle Stew / Dragonbreath Chili / Nightfin Soup / ...
132805	8079	Conjured Crystal Water / Bottled Winterspring Water
132806	12214	Mystery Stew / Heavy Kodo Stew
132808	249871	Venomous Smoothie
132815	1179	Ice Cold Milk
132816	2136	Conjured Purified Water / Skin of Dwarven Stout
132819	7676	Thistle Tea
132820	252031	Crisp Spring Water
132824	249815	
132830	231778	Mountain Spring Water
132832	278117	Hard Boiled Eggs
132834	6888	Herb Baked Egg
132835	3665	Curiously Tasty Omelet
132837	274040	
132842	223168	Worldcore Fragment
132871	191204	Lesser Deathstone
132875	242270	Brilliance of the Grand Arcanist
132877	18297	Thornling Seed
132882	242269	Brilliance of the Grand Sorcerer
132886	235372	
132893	19971	High Test Eternium Fishing Line
132934	21215	Graccu's Mince Meat Fruitcake
132997	233215	
133000	209057	Prototype Engine
133001	18209	Energized Sparkplug / Shredder Turbocharger
133016	238736	Tinkerbox: Magnetic Displacement
133033	233216	
133057	216483	Witherbark Mallet
133075	1187	Spiked Collar
133202	17305	Green Ribboned Holiday Gift
133203	17308	Purple Ribboned Holiday Gift
133204	17302	Blue Ribboned Holiday Gift
133205	17304	Green Ribboned Wrapping Paper
133206	17307	Purple Ribboned Wrapping Paper
133207	17303	Blue Ribboned Wrapping Paper
133213	206177	Pine Nut Butter
133214	235497	
133277	6782	Marshal Haggard's Badge
133279	279277	Mathystral Amulet
133345	12894	Joseph's Wedding Ring / Unbestowed Friendship Bracelet / Friendship Bracelet
133434	4479	Burning Charm / Fiery Blaze Enchantment / Test Enchant Chest Health / ...
133435	4480	Thundering Charm
133438	4481	Cresting Charm
133439	3438	Ankh of Resurrection
133457	6926	Furen's Notes
133573	276145	Explosive Runeshard
133581	1127	Flash Bundle / Bag of Marbles / Flash Bomb
133588	1176	Smelling Salts / Powerful Smelling Salts
133596	6042	Iron Shield Spike
133597	7967	Mithril Shield Spike
133600	18251	Core Armor Kit
133601	233802	
133602	8173	Thick Armor Kit / Mystic Thick Armor Kit / Forceful Thick Armor Kit
133604	15564	Rugged Armor Kit / Mystic Rugged Armor Kit / Forceful Rugged Armor Kit
133609	2313	Medium Armor Kit / Mystic Medium Armor Kit / Forceful Medium Armor Kit
133610	4265	Heavy Armor Kit / Mystic Heavy Armor Kit / Forceful Heavy Armor Kit
133611	2304	Light Armor Kit
133614	12645	Thorium Shield Spike
133625	19298	Minor Darkmoon Prize
133629	19297	Lesser Darkmoon Prize
133639	13562	Remains of Trey Lightforge / Bundle of Relics / Otherworldly Treasure / ...
133640	12439	Otherworldly Treasure / Dusty Bag
133642	12441	Bag of Smorc Ingredients
133644	221491	Shadowtooth Bag
133654	19296	Greater Darkmoon Prize
133666	217014	Supply Bag / Supply Bag
133667	224836	Otherworldly Treasure
133671	6450	Silk Bandage
133672	6451	Heavy Silk Bandage / Warsong Gulch Silk Bandage / Arathi Basin Silk Bandage / ...
133677	5951	Moist Towelette
133681	14529	Runecloth Bandage / First Aid Kit
133682	14530	Heavy Runecloth Bandage / Warsong Gulch Runecloth Bandage / Alterac Heavy Runecloth Bandage / ...
133684	3530	Wool Bandage
133685	1251	Linen Bandage
133686	23640	Crystal Infused Bandage
133687	3531	Heavy Wool Bandage
133688	2581	Heavy Linen Bandage
133689	8544	Mageweave Bandage
133690	8545	Heavy Mageweave Bandage / Warsong Gulch Mageweave Bandage / Arathi Basin Mageweave Bandage / ...
133692	232433	Dense Runecloth Bandage
133708	2682	Cooked Crab Claw
133709	4370	Large Copper Bomb / Big Iron Bomb / Demolition Explosives / ...
133710	10514	Mithril Frag Bomb / Dark Iron Ordinance / Tru-Trigger Frag Bomb
133711	4598	Goblin Fishing Pole / Ez-Thro Dynamite II
133712	10586	The Big One
133713	4380	Big Bronze Bomb / Dark Iron Bomb / EZ-Thro Dark Bomb
133714	4358	Rough Dynamite / Coarse Dynamite / Heavy Dynamite / ...
133715	10562	Hi-Explosive Bomb
133716	4390	Iron Grenade / M73 Frag Grenade / Thorium Grenade / ...
133717	4360	Rough Copper Bomb / Small Bronze Bomb / SAF-T Copper Bomb / ...
133720	1703	Crystal Basilisk Spine
133723	12440	Magic Knucklebone (DND)
133726	13703	Kodo Bone
133728	4945	Faintly Glowing Skull
133733	13153	Tome of Mal'cin Vorail / Grimoire of Portal of Summoning / World of Wardcraft
133735	216738	Field Guide
133736	13154	Jael'marin's Studies of the Arcane / Forgewright's Notes
133737	242267	From Arcanist to Archmage
133738	242363	Who, What, Where, When, and Die! Five Keys to a Good Inquisition
133739	13149	Eldarathian Tome of Summoning Vol. 1 / Timeless Wanderer's Insights
133741	216746	
133742	13152	The Story With No Conclusion / If You Give a Crusader an Enchant
133743	13151	The Mystic Studies of Hor'ank
133745	216768	
133747	216769	
133748	733	Westfall Stew / Redridge Goulash / Murloc Fin Soup / ...
133749	21212	Fresh Holly / DEPRECATED ITEM
133751	1399	Magic Candle / Incense Candle
133752	1434	Glowing Wax Stick / Ritual Candle
133841	211816	Warsong Battle Drum
133849	2091	Magic Dust / Slumber Sand / Super Snuff / ...
133854	6927	Big Will's Ear / PVP TEST Alliance Ear
133861	238735	Tinkerbox: Nitro Boosts
133870	210147	Shredder Autosalvage Unit
133871	279950	Reagent Bot
133874	238734	Tinkerbox: Teleport / SAF-T Teleport
133877	224851	Otherworldly Treasure
133879	212160	Chronoboon Displacer
133881	184938	Supercharged Chronoboon Displacer
133884	1704	Deprecated Cold Basilisk Eye / Eye of Arachnida
133887	6887	Spotted Yellowtail
133888	761	Deprecated Elwynn Trout / Deprecated Broiled Sunfish / Sauteed Sunfish / ...
133889	13929	Hot Smoked Bass
133890	4594	Rockscale Cod
133891	5476	Fillet of Frenzy
133892	13546	Bloodbelly Fish / Filet of Redgill
133893	6290	Brilliant Smallfish
133899	13755	Raw Winter Squid / Grilled Squid
133905	13932	Poached Sunscale Salmon / Harvest Fish
133906	13935	Baked Salmon / Smoked Sagefish
133907	21217	Sagefish Delight
133908	8957	Spinefin Halibut
133910	787	Slitherskin Mackerel
133912	12238	Darkshore Grouper
133913	5095	Rainbow Fin Albacore
133914	6299	Sickly Looking Fish
133916	4593	Bristle Whisker Catfish
133918	4592	Longjaw Mud Snapper
133919	19306	Crunchy Frog
133940	286405	Blooming Heart
133941	206469	Prairie Flower / Glade Flower
133943	1165	Test Food
133945	3927	Fine Aged Cheddar / Holiday Cheesewheel
133948	2070	Darnassian Bleu / Monster Omelet / Zaalanarr Sharp
133949	422	Dwarven Mild
133950	1487	Conjured Pumpernickel / Crab Cake / Moist Cornbread / ...
133951	1113	Conjured Bread / Deprecated Ham Sandwich / Soft Banana Bread / ...
133952	724	Goretusk Liver Pie / Gooey Spider Cake / Deprecated Creeper Cakes / ...
133954	252030	Pungent Skycheddar
133964	4540	Tough Hunk of Bread / Mulgore Spice Bread / Conjured Sourdough / ...
133965	232438	Smoked Redgill
133968	1114	Conjured Rye / Freshly Baked Bread / Winter Veil Loaf
133969	3771	Wild Hog Shank / Smoked Bear Meat / Deprecated Grim Guzzler Boar / ...
133970	3728	Tasty Lion Steak / Mutton Chop / Cured Ham Steak / ...
133971	8952	Roasted Quail / Roasted Quail
133972	117	Tough Jerky / Seasoned Wolf Kabob / Succulent Pork Ribs / ...
133973	5479	Crispy Lizard Tail
133974	2287	Haunch of Meat / Charred Wolf Meat / Roasted Boar Meat / ...
133975	4536	Shiny Red Apple / Cactus Apple Surprise / Bobbing Apple / ...
133976	4539	Goldenbark Apple
133977	249791	Shiny Green Apple
133978	4538	Snapvine Watermelon / Ripe Watermelon
133979	8953	Deep Fried Plantains / Tel'Abim Plantains
133980	4537	Tel'Abim Banana
133981	4602	Moon Harvest Pumpkin / Small Pumpkin
133982	7806	Lollipop / Styleen's Sour Suckerpop / Lollipop
133983	7807	Candy Bar / Scooby Snack / Deep Fried Candybar
133984	16167	Versicolor Treat / Tasty Summer Treat / Crystal Flake Throat Lozenge
133985	7808	Chocolate Square
133986	18632	Moonbrook Riot Taffy / Permanent Gizzard Gum
133987	7228	Tigule's Strawberry Ice Cream
133989	8076	Conjured Sweet Roll / Enriched Manna Biscuit / Warsong Gulch Enriched Ration / ...
133991	16169	Wild Ricecake / Friendship Bread / Sunrise Omelette
133993	8932	Alterac Swiss
133994	1707	Stormwind Brie
133995	414	Dalaran Sharp
133996	11415	Mixed Berries / Hyjal Berries
133997	13810	Blessed Sunfruit / Harvest Fruit / Flame Papaya
133998	12763	Un'Goro Etherfruit / Heaven Peach / Essence Mango / ...
133999	249793	Wayward Pomegranate
134001	11952	Night Dragon's Breath
134002	12224	Crispy Bat Wing / Red Hot Wings
134003	3662	Crocolisk Steak / Big Bear Steak / Lean Wolf Steak / ...
134004	2687	Dry Pork Ribs / Beer Basted Boar Ribs / Spiced Wolf Ribs / ...
134005	3220	Blood Sausage / Carrion Surprise / Spicy Beefstick
134006	12210	Roast Raptor / Winter Veil Roast
134007	16170	Steamed Mandu
134009	23326	Midsummer Sausage / Smoked Sausage
134011	11951	Whipper Root Tuber / Runn Tum Tuber
134014	11950	Windblossom Berries / Sweetsour Grapes
134016	5474	Roasted Kodo Meat / Harvest Boar
134017	17344	Candy Cane / Winter Veil Candy
134018	17197	Gingerbread Cookie / Winter Veil Cookie UNUSED / Winter Veil Cookie
134019	16171	Shinsollo / Cabbage Kimchi / Winter Kimchi / ...
134020	20074	Heavy Crocolisk Stew / Smoked Desert Dumplings / Radish Kimchi
134021	2680	Spiced Wolf Meat / Coyote Steak / Dirge's Kickin' Chimaerok Chops
134022	17222	Spider Sausage / Darkmoon Dog
134024	5472	Kaldorei Spider Kabob / Deeprun Rat Kabob / Tasty Raptor Bites
134028	5480	Lean Venison
134029	22895	Conjured Cinnamon Roll
134040	238637	Prowler Steak
134041	221444	
134044	238638	Filet o' Flank
134052	210499	Marshroom
134053	238506	
134056	21537	Festival Dumplings
134057	216619	Student Fodder
134058	11109	Special Chicken Feed
134060	12884	Arnak's Hoof
134061	19305	Pickled Kodo Foot
134068	191660	Thaddius' Lightning Bolts
134070	7147	
134072	21968	
134073	21961	
134074	6852	Eternal Eye
134095	13156	Mystic Crystal
134105	5513	Mana Jade
134109	242465	
134116	8007	Mana Citrine
134120	191268	Orb of Corruption
134121	21965	
134125	191249	Greater Deathstone
134128	8008	Mana Ruby
134131	277519	Nelanna's Enchanted Jewel
134134	5223	Empty Mana Gem / Empty Mana Jewel
134139	6532	Bright Baubles
134140	5043	Red Ribboned Gift / Summer Gift Package
134141	5046	Locked Gift
134142	5044	Blue Ribboned Gift
134143	5045	Skull Gift / Darkspear Basic Care Package / Darkspear Standard Care Package / ...
134144	285168	Theramore Basic Care Package / Theramore Standard Care Package / Theramore Advanced Care Package
134146	5042	Red Ribboned Wrapping Paper / Self-locking Ironpaper
134147	5047	Skull Wrapping Paper / Blue Ribboned Wrapping Paper
134151	12526	TEST Challenge to Urok
134164	12886	Pamela's Doll's Head
134181	961	Healing Herb
134182	14894	Lily Root
134184	5066	Fissure Plant / Sprouted Frond
134186	4607	Delicious Cave Mold
134187	3448	Senggin Root / Bogling Root / Razorlash Root
134188	5013	Fertile Bulb / Greenhouse
134190	1401	Green Tea Leaf
134197	10918	Wound Poison / Wound Poison II / Wound Poison III / ...
134229	4546	Call of the Raptor
134231	1533	Deprecated Bloodscalp Idol / Pamela's Doll
134232	1612	Deprecated Skullsplitter Idol
134237	15869	Silver Skeleton Key
134242	15872	Arcanite Skeleton Key
134245	15871	Truesilver Skeleton Key
134246	282285	Clearcutter Key
134247	15870	Golden Skeleton Key
134250	279978	Camp Tent
134252	16282	Bundle of Hides
134256	19304	Spiced Beef Jerky
134269	203750	Elwynn Treasure Map / Durotar Treasure Map / Tirisfal Treasure Map / ...
134296	1995	Deprecated Cat's Paw / Severed Voodoo Claw
134299	6522	Deviate Fish
134300	6458	Oil Covered Fish / Large Raw Mightfish
134301	13927	Cooked Glossy Mightfish
134302	6657	Savory Deviate Delight
134305	6486	Singed Scale
134321	282720	Spider Swarm
134323	275633	Foxtail Ward
134324	6530	Nightcrawlers / Flesh Eating Worm
134325	835	Large Rope Net / Deprecated Heavy Net
134326	233226	
134327	6842	Furen's Instructions / Bath'rah's Parchment / Top-Right Map Piece / ...
134328	248206	Sealed Craftsman's Writ / Sealed Apprentice's Writ / Sealed Journeyman's Writ / ...
134332	11148	Samophlange Manual Page / DEBUG Samophlange Manual Page
134333	6043	Iron Counterweight
134335	1199	Charged Soulstone / Shiny Bauble
134336	5232	Minor Soulstone / Lesser Soulstone / Soulstone / ...
134374	6074	War Horn Mouthpiece
134385	279948	Rock Garden
134400	249894	Currency Wallet
134414	1400	Swiftfeather Token
134415	1700	Deprecated Blood Totem
134416	13509	Clutch of Foresight
134418	191459	Rune of Fortune
134419	203726	Cutty's Rune / Rune of Mutilation / Rune of Quick Draw / ...
134420	20558	Warsong Gulch Mark of Honor
134421	191267	Rune of Teleportation: Antechamber
134422	191288	Rune of Teleportation: Frostwyrm's Lair
134429	224912	Portal Tuner Tuner
134431	5527	Goblin Deviled Clams
134432	5525	Boiled Clams
134433	16971	Clamlette Surprise
134437	6452	Anti-Venom / Strong Anti-Venom
134442	235529	
134455	204688	Monster Hunter's First Rune Fragment / Monster Hunter's Second Rune Fragment / Monster Hunter's Third Rune Fragment
134456	281589	
134481	19182	Darkmoon Faire Prize Ticket
134499	23194	Lesser Mark of the Dawn
134500	23195	Mark of the Dawn
134501	23196	Greater Mark of the Dawn
134514	1267	Deprecated Cask of Merlot / Small Seaforium Charge / Large Seaforium Charge
134519	275688	Power Recycler
134524	4608	Raw Black Truffle
134526	8948	Dried King Bolete / Galeswept Forestshroom
134527	5823	Poisonous Mushroom
134529	4606	Spongy Morel
134530	191280	Fungal Spore Cluster
134532	4605	Red-speckled Mushroom
134533	8543	Underwater Mushroom Cap
134534	4604	Forest Mushroom Cap
134536	21713	Elune's Candle
134580	11405	Giant Silver Vein
134711	20744	Minor Wizard Oil
134712	1970	Restoring Balm / Deprecated Potion of Lesser Invulnerability (Fix) / Draught of Detect Lesser Invisibility / ...
134713	2456	Minor Rejuvenation Potion
134714	11413	Nagmara's Filled Vial
134715	5634	Free Action Potion / Free Action Potion
134716	18294	Draught of Greater Water Breathing
134717	3383	Elixir of Wisdom / Nature Protection Potion
134718	20008	Living Action Potion / Greater Healing Potion
134719	1128	Deprecated [PH] Redridge Rye / Minor Magic Resistance Potion
134720	1450	Potion of Fervor / Deprecated Test Fishliver Oil / Deprecated Anti-magic Potion / ...
134721	6662	Elixir of Giant Growth / Elixir of Greater Intellect / Purification Potion / ...
134722	20748	Brilliant Mana Oil
134726	20750	Wizard Oil / UNUSED Flask of Merciless Pursuit
134727	20749	Brilliant Wizard Oil
134728	247754	Minor Arcane Elixir
134729	250342	Lesser Arcane Elixir
134730	217398	Lesser Arcane Elixir
134731	13454	Greater Arcane Elixir
134732	6636	Fire Sapta / Oil of Immolation
134733	233968	
134735	233977	Potion of Experience - Level 60
134736	250344	Elixir of Minor Spirit
134737	250345	Elixir of Lesser Spirit
134738	250346	Elixir of Spirit
134739	250347	Elixir of Greater Spirit
134742	274710	Potion of Experience - Level 38
134743	1177	Oil of Olaf / Fishliver Oil / Elixir of Tongues (NYI) / ...
134744	9036	Magic Resistance Potion
134750	250340	Lesser Mageblood Elixir
134752	250331	Lesser Cleric's Elixir
134754	1851	Cleansing Water / Deprecated Elemental Resistance Potion / Light of Elune / ...
134762	20007	Mageblood Elixir
134764	250332	Cleric's Elixir
134765	9197	Draught of Dream Vision / Restored Healing Potion
134776	8827	Draught of Water Walking / Potion of Winterspring Shrouding
134777	250333	Greater Cleric's Elixir
134787	6049	Fire Protection Potion
134788	250351	Elixir of the Grizzly
134789	250350	Elixir of Ferocity
134791	210712	Elixir of Insight / Elixir of the Whale
134792	250337	Elixir of the Owl
134793	250338	Elixir of Sages
134794	250328	Elixir of Cunning
134796	250341	Greater Mageblood Elixir
134797	4791	Enchanted Water / Draught of Water Breathing / Restored Mana Potion
134798	3823	Lesser Invisibility Potion
134799	3441	Deprecated Crippling Agent / Elixir of Coalesced Regret / Potion of Venomous Blood
134800	3829	Frost Oil / Warosh's Mojo / Greater Frost Protection Potion / ...
134801	5633	Great Rage Potion / Bloodkelp Elixir of Resistance
134802	13458	Greater Nature Protection Potion
134803	3824	Shadow Oil / Greater Shadow Protection Potion / Potion of Tradeskill Testing - Level 60 / ...
134804	5631	Rage Potion / Greater Fire Protection Potion
134805	9172	Invisibility Potion
134806	13506	Flask of Petrification / Blessed Wizard Oil
134807	9224	Potion of Demon Slaying
134808	9088	Gift of Arthas
134809	13447	Elixir of the Sages / Sheen of Zanza / [PH] Nature Resist Potion [DEP] / ...
134810	9155	Arcane Elixir / Spirit of Zanza / Permanent Spirit of Zanza
134811	13462	Purification Potion / Swiftness of Zanza / Permanent Swiftness of Zanza / ...
134812	13452	Elixir of the Mongoose / Permanent Cerebral Cortex Compound
134813	23696	[PH] Potion of Heightened Senses [DEP] / Dragonfire Potion
134814	9144	Wildvine Potion
134815	4596	Minor Discolored Healing Potion
134816	10592	Catseye Draught / Lesser Discolored Healing Potion / Elixir of Endless Opportunity
134817	247240	Discolored Healing Potion
134818	17348	Major Healing Draught / Greater Discolored Healing Potion
134819	17349	Superior Healing Draught / Combat Healing Potion / Superior Discolored Healing Potion
134820	13453	Elixir of Brute Force / Major Discolored Healing Potion / Mishandled Healing Potion / ...
134821	13442	Mighty Rage Potion / Flask of Supreme Power
134822	2458	Elixir of Minor Fortitude
134823	3825	Elixir of Lesser Fortitude / Elixir of Lesser Intellect / Elixir of Endless Intellect
134824	6048	Shadow Protection Potion / Elixir of Fortitude / Elixir of Intellect
134825	250335	Elixir of Greater Fortitude
134827	18253	Major Rejuvenation Potion
134828	9264	Elixir of Shadow Power / Flask of Chromatic Resistance
134829	118	Minor Healing Potion / Perishable Minor Healing Potion / Minor Healing Potion
134830	858	Lesser Healing Potion / Perishable Lesser Healing Potion / Lesser Healing Potion / ...
134831	929	Healing Potion / Perishable Healing Potion
134832	1710	Greater Healing Potion / Bloodkelp Elixir of Dodging / Greater Healing Potion
134833	3928	Superior Healing Potion / Draught of Detect Undead / Draught of Detect Demon / ...
134834	13446	Major Healing Potion / The McWeaksauce Classic
134835	6373	Elixir of Fire Power / Potion of Experience - Level 57
134836	2454	Elixir of Minor Strength
134837	3391	Elixir of Ogre Strength / Elixir of Endless Rapidity
134838	21834	Elixir of Strength
134839	9206	Elixir of Greater Strength
134841	9232	
134842	3387	Limited Invulnerability Potion / Flask of the Titans / Elixir of Holy Power
134843	5997	Elixir of Minor Defense
134844	3389	Elixir of Lesser Defense
134845	8951	Elixir of Defense
134846	13445	Elixir of Greater Defense
134847	4623	Lesser Stoneshield Potion
134849	13455	Greater Stoneshield Potion
134850	2455	Minor Mana Potion / Minor Mana Potion
134851	3385	Lesser Mana Potion / Lesser Mana Potion / Elixir of Endless Mana
134852	3827	Mana Potion
134853	6149	Greater Mana Potion
134854	13443	Superior Mana Potion / Superior Mana Potion
134856	13444	Major Mana Potion / Elixir of Frost Power / Diet McWeaksauce
134857	247755	Elixir of Minor Force
134858	3382	Minor Troll's Blood Elixir / Elixir of Endless Healing
134859	3388	Lesser Troll's Blood Elixir
134860	3826	Troll's Blood Elixir / Major Mana Draught
134861	17352	Superior Mana Draught / Combat Mana Potion
134862	20004	Major Troll's Blood Elixir
134863	8529	Noggenfogger Elixir / Dreamless Sleep Potion / Greater Arcane Protection Potion / ...
134864	11914	Empty Cursed Ooze Jar / Empty Tainted Ooze Jar / Empty Pure Sample Jar
134871	2457	Elixir of Minor Agility
134872	3390	Elixir of Lesser Agility / Winterfall Firewater / Distilled Firewater
134873	8949	Elixir of Agility
134874	9187	Elixir of Greater Agility
134875	2459	Swiftness Potion / Swiftness Potion / Swiftness Potion
134877	13511	Flask of Distilled Wisdom / Elixir of Nature Power / Potion of Experience - Level 23
134878	20745	Minor Mana Oil
134914	216764	
134920	208843	Battle Totem
134921	213426	Ogre Lightning Rod
134937	955	Scroll of Intellect / Scroll of Spirit / Scroll of Spirit II / ...
134938	954	Scroll of Strength / Scroll of Agility II / Scroll of Strength II / ...
134939	10621	Runed Scroll / Small Rocket Recipes / Spell Notes: Mass Regeneration / ...
134940	21742	Large Rocket Recipes
134941	4420	Deprecated Scroll of Spirit Armor V / Lunar Festival Invitation / Lunar Festival Invitation DEBUG / ...
134942	21743	Large Cluster Rocket Recipes
134943	1180	Scroll of Stamina / Scroll of Protection II / Scroll of Stamina II / ...
134944	231298	Scroll of Lesser Spatial Mending
134945	220792	Scroll of Spatial Mending
134954	4395	Goblin Land Mine
134961	12650	Attuned Dampener
135124	12533	Roughshod Pike
135129	208773	Fishing Harpoon / Gnarled Harpoon
135222	224806	Legion Portal Tuner
135224	224893	Overcharged Portal Tuner
135227	6851	Essence of the Exile
135228	18262	Elemental Sharpening Stone
135230	1402	Brimstone / Deprecated Empty Bloodstone / Empty Greater Bloodstone / ...
135231	231313	Grimy Rune
135233	6213	
135238	281472	
135241	23722	Permanent R.O.I.D.S.
135243	279944	Sharpening Wheel
135248	2862	Rough Sharpening Stone / Rough Sharpening Stone
135249	2863	Coarse Sharpening Stone / Consecrated Sharpening Stone
135250	2871	Heavy Sharpening Stone
135251	7964	Solid Sharpening Stone
135252	12404	Dense Sharpening Stone
135255	3239	Rough Weightstone
135256	3240	Coarse Weightstone
135257	3241	Heavy Weightstone
135258	7965	Solid Weightstone
135259	12643	Dense Weightstone
135262	23246	Fiery Festival Brew / Tunneler's Incense
135264	23245	[PH] Everburning Elixir
135265	23699	[PH] Light Consumable [DEP]
135267	23209	Toasted Smorc
135341	191292	Ritual Dagger
135367	191661	Monstrous Spider Fang
135434	6183	Unlit Poor Torch / Festival of Nian Firework
135437	216491	Shipment of Stranglethorn Lumber
135458	22238	Very Berry Cream
135459	22239	Sweet Surprise
135464	285104	Windle's Lighter
135468	23163	Performer's Wand
135474	191272	Rod of Necromancy
135724	20386	Dummy Mask
135725	7168	test thing
135736	12385	test / Dark Insight / Primal Insight
135738	279956	Mana Well
135791	205942	Chimaeric Epiphany / Reciprocal Epiphany / Anodyne Epiphany / ...
135808	5740	Red Fireworks Rocket / Red Firework / Red Firework
135815	9314	Red Streaks Firework / Red Streaks Firework
135822	224848	Otherworldly Treasure
135826	10646	Goblin Sapper Charge
135834	6041	Steel Weapon Chain
135898	236417	
135920	9315	Yellow Rose Firework / Snake Burst Firework / Yellow Rose Firework
135934	9317	Red, White and Blue Firework
135935	226374	Occult Poison I / Occult Poison II
135975	205932	Prophecy of a King's Demise / Prophecy of a Desecrated Citadel / Prophecy of a Desecrated Citadel / ...
135989	9312	Blue Firework / Blue Firework
135996	243198	
136006	9313	Green Firework / Green Firework
136008	210253	Rot Totem
136016	6464	Wailing Essence
136066	5237	Mind-numbing Poison / Mind-numbing Poison II / Mind-numbing Poison III
136071	4384	Explosive Sheep
136078	231843	First Sigil Fragment / Second Sigil Fragment / Third Sigil Fragment
136083	191414	Skeletal Artifact
136095	206985	Echo of the Alpha
136102	233213	
136108	17729	
136147	191313	Mask of Death
136152	18594	Powerful Seaforium Charge / Death's Essence
136173	16040	Arcane Bomb / EZ-Thro Mana Bomb / Holy Hand Grenade of Alterac
136207	13155	Resonating Skull
136222	205905	Memory of a Devout Champion / Memory of a Dark Purpose / Memory of an Imprisoned Savior / ...
136240	11182	gfdgdf / xdds
136243	238725	
236160	222962	Hyjal's Wisdom
236211	227813	Drinkable Stratholme Holy Water
236212	240945	Slice of Carrie's Apple Pie
236868	221199	Satyrweed Tincture
236870	215162	
236874	217693	Invisibility Potion
236875	221024	
236876	222952	
236877	233966	
236878	233964	
236879	233965	
236880	233962	
236882	221196	
236883	221311	
236885	223913	Major Healing Potion
236994	248682	Waylaid Crate: Apprentice Herbs / Waylaid Crate: Apprentice Ore / Waylaid Crate: Apprentice Textiles / ...
237014	242271	Brilliance of the Grand Crusader
237015	242362	Brilliance of the Grand Inquisitor
237052	211815	Silverwing Battle Hymn
237162	216744	
237191	221320	Hinterlands Leycryst
237245	279958	
237270	208855	Rainbow Fin Albacore Chum / Crab Treats
237277	241613	No Longer Used
237281	208823	Offering Coin
237282	286732	Shiny Silver Coin
237302	238504	
237313	238505	
237320	251525	Savory Whimsyfin Delight
237329	250067	Bat Hachee
237330	249804	
237331	232436	Darkclaw Bisque / Specklefin Feast
237335	250065	Savory Stag Sliders / Hippogryph Flank
237359	208833	Malevolent Pie / Truskis' Cheesecake Slice
237363	263507	
237388	281237	
237424	213407	
237425	237023	Pop-Up Shrub
237427	274895	Darkspear Islands Mark of Honor
237446	211780	Scroll: KWYJIBO / Scroll: WUBBA WUBBA / Scroll: CWAL / ...
237447	211956	Scroll of Arcane Protection - Frost I
237448	211957	Scroll of Arcane Power I
237449	211953	Scroll of Arcane Recovery I
237450	211954	Scroll of Arcane Accuracy I
237451	211955	Scroll of Arcane Protection - Fire I
237571	210589	Echo of the Ancestors
250624	238640	
254882	221028	
254884	217308	Enchanted Sigil: Innovation
350558	250071	Steaming Stag Steak
350564	250076	Raptor Rouladen
351504	262433	Ketharas' Hyjal Stew
413571	279963	
413581	260633	Sip of Lemonale
441146	279276	Mathystral Amulet Fragment
454047	252027	Gustberry Juice
461131	274971	Briny Seafood Stew
461801	249813	Slushberry Brandy
463531	273455	Template Vellum [DNT] / Enchant Bracer - Inferior Stamina / Enchant Chest - Inferior Stamina / ...
463545	250933	Lesser Spellblasting Potion
463547	250945	Lesser Mender's Potion
463548	250939	Lesser Frenzy Potion
463859	250936	Superior Spellblasting Potion
463860	250948	Superior Mender's Potion / Toxin Study
463863	250942	Superior Frenzy Potion
463898	274274	Flask of Natural Aggression
463900	274275	Flask of Natural Precision
463901	274276	Flask of Natural Swiftness
463902	274273	Flask of Natural Accuracy
463921	250934	Spellblasting Potion
463922	250940	Frenzy Potion
463925	250946	Mender's Potion
463927	250949	Major Mender's Potion
463929	250937	Major Spellblasting Potion
463931	250943	Major Frenzy Potion
464024	250941	Greater Frenzy Potion
464026	250947	Greater Mender's Potion
464027	250935	Greater Spellblasting Potion
538563	260800	Shafety Sheep
650006	260625	Garnished Rice Cake
650640	274922	Riverglades Marsh Gas
651570	250080	Breakfast Omelette / Skywall Souffle
895875	260623	Candied Fruit Sampler
967519	250339	Minor Mageblood Elixir
967524	250330	Minor Cleric's Elixir
967526	250336	Elixir of Wicked Regeneration
967529	250329	Elixir of the Phalanx
967548	250952	Disorienting Smog Potion
967550	250951	Caustic Smog Potion
967555	250327	Potion of Predatory Senses / Minor Frenzy Potion
967556	250944	Minor Mender's Potion
967557	250932	Minor Spellblasting Potion
967559	250326	
970852	279942	
986482	279985	Arcane Salvager
1016352	282006	Crumbling Hearthstone
1020356	279988	Anvil
1028988	274376	
1028989	274375	
1028990	274377	
1028991	274378	
1046255	252683	
1053359	279965	Fishing Rack
1336885	279949	Repair Bot
1387662	250077	Twice-Spiced Raptor Slice
1387664	250073	Raging Raptor Ribs
1500878	260236	Scribbled Directions to Sulfur Vents
1500892	279975	
1500939	278265	Nutritious Slime Sludge
1508493	263512	Pincer Bites
1769015	279971	
2057575	250954	Potion of Elemental Purging
2057578	250955	Potion of Beast Slaying
2066011	279957	Cookie's Feast
2066013	279953	
2066016	251917	Falorne's Homemade Tart
2143069	262767	
2466573	252028	Fresh Gustberry Bread
3566827	279970	Fermenter
3622205	279987	Arcane Forge
4520295	279946	
4549108	279986	
4549168	217495	Scroll of Cryoblast / Scroll of Imbue Chillknife / Scroll of Imbue Frost / ...
4549169	275069	Scroll of Rat Familiar / Scroll of Frog Familiar / Scroll of Cat Familiar
4549170	274947	Scroll of Imbue Lesser Flame / Scroll of Imbue Baleflame / Scroll of Imbue Spark / ...
4549171	213548	Scroll of Liminal Passage / Scroll of Minor Evocation / Scroll of Comprehension / ...
4549172	213550	Scroll of Polymorph: Odd Melon / Scroll of Confuse Beast / Scroll of Imbue Striking / ...
4549173	277490	Scroll of the Saber / Scroll of Wit
4554362	268880	"Secret" Bait
4559256	279941	Tanning Rack
4621575	249874	Calcified Smoothie
4621577	249872	Slimy Smoothie
4621581	247828	
4621583	249873	Mrrggl Smrrthle
4621586	249812	Spicy Smoothie / Arcane Wine
4624375	279977	
4624728	279989	Anarchist's Workbench
4624731	247841	Wild Harvest
4625105	247840	Mining for Dummies
4625106	247846	Pelt Collecting for Beginners
4626285	279951	Plague Doctor's Laboratory
4631367	279976	Enchanted Lute
4632799	279258	Wild Leather Armor Kit
4639575	281282	A Little Somethin'
4661456	279980	
4777763	279967	Fish Bowl
4777839	279943	Spinning Wheel
5172975	255663	Windstone
5740296	223485	
5931175	279954	
5948076	274918	Warding Candle
6641773	239445	
6725876	239694	
6893245	244231	Ensemble: Stillwater Fisher Attire
7711862	279182	Ensemble: Veteran Adventurer's Outdoor Wear
7751149	271731	Ensemble: Shen'dorei Magister's Garb / Ensemble: Shen'dorei Peacekeeper's Garb / Ensemble: Shen'dorei Skyseer's Garb / ...
7808148	279961	Journeyman Campfire Kit / Expert Campfire Kit / Basic Campfire Kit
8382586	287647	Ensemble: Gilded Blademaster's Armor
]=] },
	{ key = [=[container]=], label = "Bags and containers", icons = [=[
132594	1652	Sturdy Lunchbox / Zigris' Footlocker
132595	221498	Old Toolbox
132597	19291	Darkmoon Storage Box
132764	23162	A Very Large Bag / Account Bank Tab Bag (DNT) / Character Bank Tab Bag (DNT) / ...
132766	277332	Scuffed Shipping Crate
133622	184	Deprecated Small Brown Pouch / Gnoll Hide Sack / Deprecated Grizzled Bearskin Pouch / ...
133623	965	Deprecated Red Linen Sack / Red Leather Bag / Red Linen Bag
133624	5573	Green Leather Bag
133626	856	Blue Leather Bag / Murloc Skin Bag / Canvas Latchbag
133627	2115	Deprecated Small White Pouch / White Leather Bag
133628	1977	20-slot Bag / Deprecated Oslow's Toolbox / Librarian's Satchel
133629	930	Deprecated Deep Pocket Pouch / Journeyman's Backpack / Black Silk Pack
133631	5764	Green Silk Pack
133632	1724	Deprecated Jungle Trail Pack / Large Knapsack
133633	932	Fel Steed Saddlebags / Traveler's Backpack / Deprecated Brown Wayfarer's Knapsack
133634	806	Deprecated Brown Leather Satchel / Small Brown Pouch / Brown Leather Satchel / ...
133635	855	Deprecated White Leather Satchel / Agmond's Belt Pouch / Small Black Pouch / ...
133636	828	Small Blue Pouch
133637	5572	Small Green Pouch / Apprentice's Herb Pouch
133638	805	Small Red Pouch
133639	931	Deprecated Heavy Brown Sack / Old Blanchy's Feed Pouch / Captain Sander's Booty Bag / ...
133640	933	Large Rucksack / Mageweave Bag
133641	804	Large Blue Sack / Gunnysack of the Night Watch / Wizbang's Gunnysack / ...
133642	1623	Raptor Skin Pouch / Ooze-covered Bag / Green Woolen Bag / ...
133643	5763	Red Woolen Bag / Red Mageweave Bag
133644	1685	Troll-hide Bag
133645	6446	Snakeskin Bag
133646	10959	Demon Hide Sack / Bottomless Bag / D'Sak's Sack / ...
133647	14155	Mooncloth Bag / Panther Hide Sack
133650	9587	Thawpelt Sack / Supply Bag
133651	260307	Hyjal Postal Satchel
133652	10683	Explorer's Knapsack / Explorer's Knapsack / Runecloth Bag / ...
133653	11742	Wayfarer's Knapsack
133654	223162	Spidersilk Pouch
133655	17966	Onyxia Hide Backpack / Crusader's Knapsack
133659	227844	Leather-Reinforced Runecloth Bag / Crimson Dawnwoven Bag
133662	22249	Big Bag of Enchantment
133663	22251	Cenarion Herb Bag
133664	21342	Core Felcloth Bag / Felblood Soul Bag
133665	22246	Enchanted Mageweave Pouch
133666	22248	Enchanted Runecloth Bag
133667	21341	Felcloth Bag
133668	22250	Herb Pouch
133669	22252	Satchel of Cenarius
133670	21340	Soul Pouch / Test Herb Bag
133979	208195	
134012	13330	Dereks Radish Bag
134015	20400	Pumpkin Bag
134344	6756	Jewelry Box
134711	22244	Box of Souls
237271	279939	Collecting Basket
348520	253391	Test Reagent Bag
348522	267283	Test Gear Bag
5160585	256935	Simple Leather Satchel
]=] },
	{ key = [=[tradeskill]=], label = "Trade goods", icons = [=[
132090	232455	Emblem of Dishonor
132104	255715	Potent Anti-Venom
132106	234011	
132108	251650	
132119	232454	Emblem of the Wild Gods / Malleable Essence of Nature
132386	17012	Core Leather
132457	239013	Crystalline Axe
132488	10560	Unstable Trigger
132489	10558	Gold Power Core
132596	215385	Waylaid Supplies: Gold Bars / Waylaid Supplies: Mithril Bars / Waylaid Supplies: Heavy Hide / ...
132597	213371	Crate of Tainted Gniodine Solution / Waylaid Supplies: Sungrass / Waylaid Supplies: Truesilver Bars / ...
132621	9061	Goblin Rocket Fuel
132761	210771	Waylaid Supplies: Copper Bars / Waylaid Supplies: Light Leather / Waylaid Supplies: Peacebloom / ...
132762	235786	Karazhan Curio
132763	210772	Supply Shipment: Copper Bars / Supply Shipment / Supply Shipment / ...
132765	211819	Waylaid Supplies: Bronze Bars / Waylaid Supplies: Silver Bars / Waylaid Supplies: Medium Leather / ...
132794	814	Flask of Oil
132797	4340	Gray Dye
132799	2324	Bleach / Blackmouth Oil
132832	6889	Small Egg
132834	3685	Raptor Egg / Giant Egg
132841	247786	Mote of Magic
132842	232457	Emblem of the Worldcore
132847	227801	Firelands Ember
132855	11176	Dream Dust
132856	16204	Illusion Dust
132857	11083	Soul Dust
132858	10940	Strange Dust
132859	11137	Vision Dust
132860	239482	
132862	11082	Greater Astral Essence
132863	10998	Lesser Astral Essence
132864	16203	Greater Eternal Essence
132865	16202	Lesser Eternal Essence
132866	10939	Greater Magic Essence
132867	10938	Lesser Magic Essence
132868	11135	Greater Mystic Essence
132869	11134	Lesser Mystic Essence
132870	11175	Greater Nether Essence
132871	11174	Lesser Nether Essence
132873	14344	Large Brilliant Shard
132874	14343	Small Brilliant Shard
132876	11084	Large Glimmering Shard
132877	10978	Small Glimmering Shard
132878	11139	Large Glowing Shard
132879	11138	Small Glowing Shard
132880	20725	Nexus Crystal
132883	11178	Large Radiant Shard
132884	11177	Small Radiant Shard
132888	14256	Felcloth
132889	2589	Linen Cloth
132890	2996	Bolt of Linen Cloth
132891	2320	Coarse Thread
132892	4338	Mageweave Cloth
132894	4339	Bolt of Mageweave
132895	14342	Mooncloth
132901	221362	
132902	234009	
132903	14047	Runecloth
132904	14048	Bolt of Runecloth
132905	4306	Silk Cloth
132906	4291	Silken Thread / Heavy Silken Thread
132907	4305	Bolt of Silk Cloth
132911	2592	Wool Cloth
132912	2321	Fine Thread
132913	2997	Bolt of Woolen Cloth
132915	8168	Jet Black Feather
132916	5116	Long Tail Feather
132918	15420	Ironfeather
132996	4375	Whirring Bronze Gizmo
132997	4363	Copper Modulator
132998	15994	Thorium Widget
133001	16006	Delicate Arcanite Converter / Gnomish Weather Machine NYI
133003	213378	Unstable Microfilament
133006	4382	Bronze Framework
133009	215127	High-Yield Radiation Bomb / Ez-Thro Radiation Bomb
133015	238737	
133016	260813	SAF-T Tube
133021	10561	Mithril Casing
133022	213376	Low-Background Truesilver Plates / SAF-T Casing
133024	4371	Bronze Tube
133025	4361	Copper Tube
133027	16000	Thorium Tube
133210	239017	Exquisite Spices
133215	2050	Deprecated Silver Ingot / Silver Bar
133216	741	Deprecated Copper Ingot / Deprecated Pure Copper Ingot / Copper Bar
133217	1950	Deprecated Gold Ingot / Gold Bar
133218	807	Deprecated Iron Ingot / Deprecated Strangleslash Metal / Blacksteel Bar / ...
133219	3576	Tin Bar
133220	3860	Mithril Bar
133221	12359	Thorium Bar
133222	6037	Truesilver Bar
133227	2841	Bronze Bar
133229	12655	Enchanted Thorium Bar
133232	3575	Iron Bar
133233	11371	Dark Iron Bar
133234	3859	Steel Bar
133235	17771	Elementium Bar
133243	260801	EZ-Thro Fireproof Fuse
133248	239012	Splinter of Crystallized Light
133249	239011	Shard of Crystallized Light
133310	275724	Hexed Pendant
133436	785	Mageroyal
133486	4399	Wooden Stock / Heavy Stock
133587	3466	Strong Flux / Dense Blasting Powder
133588	2880	Weak Flux
133592	234005	
133607	7071	Iron Buckle
133675	255720	Woolen Tourniquet
133676	255721	Leather Tourniquet
133679	255722	Surgical Tourniquet
133706	260799	SAF-T Bell
133708	2675	Crawler Claw / Sandy Scorpid Claw
133721	5470	Thunder Lizard Tail
133724	1963	Deprecated Bone Chips
133725	5637	Large Fang
133741	258526	Flight Log
133752	1638	Deprecated Thornstone Chunk
133848	2929	Tomb Rot / Rough Blasting Powder / Refined Deeprock Salt
133849	3369	Grave Moss / Salt / Coarse Blasting Powder / ...
133853	4377	Heavy Blasting Powder
133884	730	Murloc Eye
133887	4603	Raw Spotted Yellowtail
133888	8365	Raw Mithril Head Trout
133889	6317	Raw Loch Frenzy / Raw Summer Bass
133890	5468	Soft Frenzy Flesh / Raw Rockscale Cod
133892	13758	Raw Redgill
133894	6291	Raw Brilliant Smallfish
133897	13422	Stonescale Eel
133898	13757	Lightning Eel
133900	13888	Darkclaw Lobster
133905	13760	Raw Sunscale Salmon
133906	13889	Raw Whitescale Salmon / Raw Sagefish
133907	21153	Raw Greater Sagefish
133908	8959	Raw Spinefin Halibut
133909	13759	Raw Nightfin Snapper
133910	6303	Raw Slitherskin Mackerel
133911	6361	Raw Rainbow Fin Albacore
133916	6308	Raw Bristle Whisker Catfish
133918	6289	Raw Longjaw Mud Snapper
133938	3355	Wild Steelbloom
133939	2447	Peacebloom
133940	3819	Wintersbite
133942	6217	Copper Rod
133963	249399	Frilled Lichen
133969	2060	Deprecated Chunk of Boar Meat
133970	769	Chunk of Boar Meat / Lean Wolf Flank / Stringy Wolf Meat / ...
133972	729	Stringy Vulture Meat / Boar Ribs / Crag Boar Rib / ...
134007	2674	Crawler Meat / Giant Clam Meat / Clam Meat / ...
134023	12037	Mystery Meat
134025	2673	Coyote Meat / Raptor Flesh
134026	3712	Turtle Meat / Heavy Kodo Meat / Chimaerok Tenderloin
134027	3173	Bear Meat / Lion Meat / Red Wolf Meat
134028	1080	Tough Condor Meat
134058	10284	Simple Flour
134059	2678	Mild Spices / OLD Stormwind Seasoning Salts
134065	7191	Fused Wiring / Rusty Thieves' Tools
134067	213381	Pile of Tarnished Gears
134068	4359	Handful of Copper Bolts
134071	19774	Souldarite
134074	1210	Shadowgem
134086	11382	Blood of the Mountain
134087	1705	Lesser Moonstone
134088	7909	Aquamarine
134094	12362	Azerothian Diamond
134104	12364	Huge Emerald
134105	1206	Moss Agate
134106	774	Malachite / Deprecated Malachite
134116	12799	Large Opal
134117	3864	Citrine
134118	818	Tigerseye
134120	7971	Black Pearl
134121	5500	Iridescent Pearl
134122	5498	Small Lustrous Pearl / Righteous Orb
134123	13926	Golden Pearl
134124	17204	Eye of Sulfuras
134129	7910	Star Ruby
134132	12361	Blue Sapphire
134133	9262	Black Vitriol
134134	1529	Jade
134135	12363	Arcane Crystal
134147	260794	EZ-Thro Wrap
134172	2296	Great Goretusk Snout
134181	2453	Bruiseweed
134183	3356	Kingsblood / Wildvine
134184	2452	Swiftthistle
134186	2932	Torment Vine
134187	2449	Earthroot
134188	3358	Khadgar's Whisker / Heart of the Wild
134189	19726	Bloodvine
134190	765	Silverleaf
134191	3820	Stranglekelp
134193	3818	Fadeleaf
134194	8836	Arthas' Tears
134195	8839	Blindweed
134196	3821	Goldthorn
134197	8846	Gromsblood
134198	8831	Purple Lotus
134199	8838	Sungrass
134200	4625	Firebloom
134202	13468	Black Lotus
134204	13463	Dreamfoil
134212	13467	Icecap
134215	13465	Mountain Silversage
134217	221021	
134219	13466	Plaguebloom
134221	13464	Golden Sansam
134222	249424	Rosecap
134250	15423	Chimera Leather
134251	8170	Rugged Leather
134252	2318	Light Leather
134254	2319	Medium Leather
134255	5082	Thin Kodo Leather
134256	4234	Heavy Leather
134257	4304	Thick Leather
134259	248825	Fel Leather
134260	234007	No Slip SAF-T Padding
134262	213370	Irradiated Leather Scraps / Fel Hide
134294	8146	Wicked Claw
134296	5635	Sharp Claw
134299	6359	Firefin Snapper
134301	13754	Raw Glossy Mightfish
134302	6358	Oily Blackmouth
134303	4461	Raptor Hide / Perfect Deviate Scale / Naga Scale
134304	1468	Murloc Fin / Buzzard Wing / Slimy Murloc Scale / ...
134305	5785	Thick Murloc Scale / Heavy Scorpid Scale
134307	20501	Heavy Silithid Carapace
134309	15410	Scale of Onyxia / Black Dragonscale / Refined Scale of Onyxia / ...
134310	7286	Black Whelp Scale
134311	15415	Blue Dragonscale / Pristine Scale
134313	8167	Turtle Scale / Green Dragonscale / Dreamscale
134314	7392	Green Whelp Scale
134315	20498	Silithid Chitin
134316	20500	Light Silithid Carapace
134317	15414	Red Dragonscale
134318	7287	Red Whelp Scale
134319	8165	Worn Dragonscale / Brilliant Chromatic Scale
134321	878	Fist-sized Spinneret / Crisp Spider Meat / Gooey Spider Leg / ...
134328	10648	Blank Parchment
134333	7079	Globe of Water
134337	23567	DEPRECATED ITEM
134338	1288	Large Venom Sac
134339	1475	Small Venom Sac / Discolored Beast Heart
134341	723	Goretusk Liver / Huge Venom Sac
134342	3172	Boar Intestines
134343	784	Deprecated Tiny Flame Sac / Small Flame Sac / Swollen Venom Sac
134345	7428	Shadowcat Hide / Primal Bat Leather
134346	8368	Thick Wolfhide
134347	15417	Devilsaur Leather
134348	19768	Primal Tiger Leather
134350	15422	Frostsaber Leather
134353	1689	Deprecated Medium Tiger Pelt / Cured Thick Hide
134354	4233	Cured Medium Hide
134355	15407	Cured Rugged Hide
134356	8169	Thick Hide
134357	8171	Rugged Hide
134360	2934	Ruined Leather Scraps / Meaty Bat Wing / Warbear Leather
134364	4232	Medium Hide
134366	2322	Deprecated Crag Boar Hide / Deprecated Longsnout Hide / Cured Light Hide
134367	1693	Deprecated Shadowmaw Pelt / Deprecated Lashtail Hide / Deprecated Jungle Stalker Pelt / ...
134369	783	Light Hide
134370	4235	Heavy Hide / Stag Meat
134377	4389	Gyrochronatom
134380	10505	Solid Blasting Powder
134383	215430	Gnomeregan Fallout
134389	239016	Holy Salts
134393	260784	SAF-T Tabs
134400	5497	
134412	2450	Briarthorn
134413	3357	Liferoot
134417	12662	Demonic Rune / Blackfathom Sharpening Stone
134418	12810	Enchanted Leather
134422	22682	Frozen Rune
134429	10498	Gyromatic Micro-Adjustor
134431	5523	Small Barnacled Clam
134432	5524	Thick-shelled Clam
134433	7973	Big-mouth Clam
134437	3174	Spider Ichor / Ichor of Undeath
134439	234012	Hive Thistle
134448	247883	Crude Wax Effigy
134455	22202	Small Obsidian Shard
134459	12360	Arcanite Bar
134461	12365	Dense Stone
134514	221325	EZ-Splode Blasting Charge
134518	213373	Reflective Scrapmetal
134529	8845	Ghost Mushroom
134535	9060	Inlaid Mithril Cylinder / Mithril Tube
134564	4611	Blue Pearl
134566	2770	Copper Ore
134571	2776	Gold Ore
134572	2772	Iron Ore / Elemental Earth
134575	11099	Dark Iron Ore / Dark Iron Ore
134576	3858	Mithril Ore
134578	10620	Thorium Ore
134579	2771	Tin Ore / Coal
134580	7911	Truesilver Ore
134711	9210	Ghost Dye
134713	4342	Purple Dye
134714	7070	Elemental Water
134719	18240	Ogre Tannin
134720	10290	Pink Dye
134725	20746	Lesser Wizard Oil / Lesser Wizard Oil
134732	2604	Red Dye
134743	2605	Green Dye / Yellow Dye / Flask of Big Mojo
134776	6260	Blue Dye / Flask of Mojo
134792	213372	
134802	18512	Larval Acid
134806	238234	
134815	6261	Orange Dye
134818	6371	Fire Oil
134843	2325	Black Dye
134845	10647	Engineer's Ink
134848	13423	Stonescale Oil
134864	3371	Empty Vial
134865	3372	Leaded Vial
134866	8925	Crystal Vial
134867	18256	Imbued Vial
134879	20747	Lesser Mana Oil
134882	260815	EZ-Thro Shell
134938	23055	Word of Thawing
135128	4387	Iron Strut
135131	286644	
135138	6338	Silver Rod / Runed Silver Rod
135147	11128	Golden Rod / Runed Golden Rod
135148	11144	Truesilver Rod / Runed Truesilver Rod
135155	18631	Truesilver Transformer
135156	16206	Arcanite Rod
135225	6218	Runed Copper Rod
135228	12809	Guardian Stone
135231	7075	Core of Earth
135232	2835	Rough Stone
135235	2836	Coarse Stone
135236	7912	Solid Stone
135237	4471	Flint and Tinder
135238	2838	Heavy Stone
135241	22203	Large Obsidian Shard
135242	2775	Silver Ore
135243	3470	Rough Grinding Stone
135244	3478	Coarse Grinding Stone
135245	3486	Heavy Grinding Stone
135246	7966	Solid Grinding Stone
135247	12644	Dense Grinding Stone
135248	18562	Elementium Ore
135249	238241	
135254	234004	
135435	4470	Simple Wood
135436	272940	
135437	11291	Star Wood / Thick Logs
135471	16207	Runed Arcanite Rod
135665	19727	Blood Scythe
135800	233985	
135805	7068	Elemental Fire
135812	17010	Fiery Core
135819	7077	Heart of Fire
135824	17203	Sulfuron Ingot
135830	7078	Essence of Fire
135839	18567	Elemental Flux
135992	4589	Long Elegant Feather
135997	731	Goretusk Snout
136006	12803	Living Essence
136007	7080	Essence of Water
136011	12804	Powerful Mojo
136018	7081	Breath of Wind
136022	7082	Essence of Air
136025	17011	Lava Core
136067	5466	Scorpid Stinger
136101	19943	Massive Mojo
136102	7076	Essence of Earth
136107	7069	Elemental Air
136113	3182	Spider's Silk / Thick Spider's Silk / Shadow Silk / ...
136120	14341	Rune Thread
136192	20520	Dark Rune
136195	12808	Essence of Undeath
136240	249410	Sulfuric Acid
236509	232456	Emblem of the Violet Eye
236870	221313	
236998	252945	
237031	251717	
237047	234003	
237062	249431	Viridian Dye
237132	249432	Sandpaper
237222	248820	Torbernite
237296	260811	Gnomish Army Knife
237319	251524	Whimsyfin
237414	234010	
237420	213369	Faintly Glowing Leather
237428	213379	Hyperconductive Arcano-Filament
252172	233986	
254118	233984	
305162	213383	Polished Truesilver Gears
311945	239117	
348540	251291	Heavy Thorium Bar
348547	248823	Marefoil
348551	249427	Pristine Leather
351501	273295	Seasonal Fish Steaks
458175	248821	Demonsage
463550	251718	
463889	248819	Fel Crystal
463893	251652	
612100	249726	Azerothium Bar
646176	3713	Soothing Spices
656443	268415	Commonplace Herb Seeds
656679	268418	Scarce Herb Seeds
656680	268417	Unusual Herb Seeds
656683	268416	Uncommon Herb Seeds
876366	251647	
876372	249425	Bauxite
961627	249391	Pyrite
1021860	249409	Cerulean Dye
1120357	251716	
1387617	249274	Stranglevine
1387643	2692	Hot Spices
1405812	260808	EZ-Thro Tru-Trigger
1416159	251290	Legionite Bar
1500915	247884	Luminous Residue
3586020	249428	Pristine Hide
3608331	248815	Heavy Thorium Ore
3749975	249426	Pitchblende
4548890	255007	Golem Isospring
4554324	249803	Tangy Fruit Pulp
4554326	249802	Grainy Fruit Pulp
4554327	247815	Crude Fruit Pulp
4554332	255719	Powerful Poultice
4554333	255716	Simple Poultice
4554334	255718	Superior Poultice
4554335	255717	Clever Poultice
4559251	251651	
5976935	248822	Death Lotus
]=] },
	{ key = [=[reagent]=], label = "Reagents", icons = [=[
132886	235407	
133209	209851	Fury of the Land
133439	17030	Ankh
133449	211422	
133733	209845	Bewitchments and Glamours / Demons and You / Scourge: Undead Menace or Misunderstood?
133735	228134	Northern Kalimdor - A Comprehensive Guide
133736	215815	Defensive Magics 101 / Conjurer's Codex / The Knight and the Lady
133737	208185	The Apothecary's Metaphysical Primer
133738	209849	Crimes Against Anatomy / Sanguine Sorcery / Necromancy 101
133740	215683	Geomancy: The Stone-Cold Truth / RwlRwlRwlRwl! / The Liminal and the Arcane / ...
133741	228132	Undead Potatoes
133742	215824	A Luddite's Guide to Caring for Your Demonic Pet / Magma or Lava?
133743	220349	Stonewrought Design / A Mind of Metal / Ka-Boom!
133744	203754	Archmage Antonidas: The Unabridged Autobiography / Archmage Theocritus' Research Journal / Baxtan: On Destructive Magics / ...
133745	228135	A Study of the Light
134087	213552	Tear of Theradras
134088	213553	Tear of Theradras
134331	215816	A Web of Lies: Debunking Myths and Legends
134509	209847	Arcanic Systems Manual
134917	209844	The Dalaran Digest, Vol. 23
134937	215820	Mummies: A Guide to the Unsavory Undead
134938	207972	The Lessons of Ta'zo / Runes of the Sorcerer-Kings
134941	220346	Legends of the Tidesages
134942	220350	Venomous Journeys
134945	209846	Secrets of the Dreamers
135084	220688	
135933	211779	Comprehension Charm
136008	213451	
136192	216645	Mote of Darkness
237162	213165	Basilisks: Should Petrification be Feared?
237447	209843	Nar'thalas Almanac, Vol. 74
237450	209848	Goaz Scrolls
321487	257348	Essence of Innovation
]=] },
	{ key = [=[recipe]=], label = "Recipes", icons = [=[
132089	5688	Test Language Item
133733	11733	Libram of Constitution
133734	6619	Manual: The Path of Defense / Manual: Path of the Berserker / Libram of Rapidity / ...
133735	6454	Manual: Strong Anti-Venom / Manual of Taunt / Manual: Heavy Silk Bandage / ...
133736	8046	Kearnen's Journal / Libram of Focus
133737	11736	Libram of Resilience
133738	1224	Grimoire of Sense Demons / Grimoire of Blood Boil / Grimoire of Create Soulstone / ...
133739	966	Tome of Frost Shield / Tome of Frost Ward / Tome of Fire Blast / ...
133740	1136	Libram: Divine Favor II / Libram: Divine Favor / Libram: Cleanse / ...
133741	1084	Codex of Renew / Codex of Mind Vision / Codex of Inner Fire / ...
133742	11737	Libram of Voracity / Handbook of Backstab IX / Handbook of Deadly Poison V / ...
133743	1328	Book of Faerie Fire / Book of Cure Poison / Book of Rejuvenation II / ...
134327	6222	Formula: Imbue Chest - Minor Spirit / Formula: Enchant Chest - Minor Intellect / Formula: Imbue Chest - Spirit / ...
134459	1029	Tablet of Serpent Totem / Tablet of Unyielding Will / Tablet of Molten Blast / ...
134465	21291	Tablet of Healing Wave X / Tablet of Strength of Earth Totem V / Tablet of Grace of Air Totem III
134939	728	Recipe: Westfall Stew / Deprecated [PH] Recipe: Broiled Sunfish / Deprecated Recipe: Murloc Fin Soup / ...
134940	1164	Sam's Tome / Pattern: Belt of the Archmage / Pattern: Chromatic Cloak / ...
134941	2554	Deprecated Recipe: Elixir of Fortitude / Pattern: Rich Purple Silk Shirt / Knowledge: Defias Disguise / ...
134942	2406	Pattern: Fine Leather Boots / Pattern: Fine Leather Gloves / Pattern: Dark Leather Tunic / ...
237020	274391	Formula: Enchant Off Hand - Superior Intellect / Formula: Enchant Off Hand - Excellent Spirit / Formula: Enchant Off Hand - Wisdom / ...
1001491	273085	Blueprint: Fermenter / Blueprint: Anvil / Blueprint: Journeyman Campfire / ...
]=] },
	{ key = [=[key]=], label = "Keys", icons = [=[
132161	232324	Bird Whistle / Thisalee's Whistle
132383	12973	Scarlet Cannonball
132621	237196	Suspicious Collection Equipment
132622	220639	
132762	237230	Suspicious Neutralizing Compound
132763	223161	
132875	231909	Crystallized Starlight
133003	12144	Eggscilloscope
133015	228189	Gift of Gob
133053	271721	Krol'dok Ogre Key
133267	282635	Ancient Switches Thrown
133276	10757	Ward of the Defiler
133288	238802	Druidic Amulet
133587	5397	Defias Gunpowder
133719	236661	
133720	236658	
133867	215449	
133873	215437	
133942	228502	
134065	1253	Deprecated Summoned Lockpick / Deprecated Bent Copper Lockpick / Deprecated Straight Copper Lockpick / ...
134075	5937	Goblin Camera Key
134206	223160	
134208	206966	Satyrweed Bulb
134232	22486	[UNUSED] Scourge Invasion Boss Summoner
134235	3580	Deprecated Iron Key / Rusted Iron Key / Burning Key / ...
134236	4485	Thundering Key / Gnome Camera Key / Gordok Courtyard Key / ...
134237	2363	Deprecated Skeleton Key / Dull Iron Key / Maury's Key / ...
134238	1918	Deprecated Lockpick / Intrepid Strongbox Key / Small Brass Key / ...
134239	5475	Wooden Key / Bamboo Cage Key / Old Key / ...
134240	4882	Benedict's Key / Ignition Key / Workshop Key / ...
134241	5851	Cozzle's Key / Silixiz's Tower Key / Shipwreck Cache Key / ...
134242	11000	Shadowforge Key / Scarab Coffer Key / Greater Scarab Coffer Key / ...
134243	210213	Sister's Half-Key
134244	11140	Prison Cell Key / Crescent Key / Brother's Half-Key
134245	7923	Defias Tower Key / Dark Keeper Key / Dragonspine Key / ...
134247	12382	Key to the City
134248	5089	Console Key / Key to Searing Gorge / Viewing Room Key
134331	9299	Thermaplugg's Safe Combination
134334	230008	Linkue Combatant Icon
134335	234143	
134378	235785	Deadwind Cage "Key" / Ancient Runestone
134433	15874	Soft-shelled Clam
134456	281359	Dormant Runestone
134458	281358	Stone Key
134519	233987	
134520	16308	Northridge Crowbar
134764	234142	
135242	220635	
135249	281350	Keystone Fragment
135465	236657	
135468	234447	
135470	232077	
135471	234467	
135477	234464	
135861	227925	
135862	227927	
136008	221484	
136124	10460	Hakkari Blood
136133	11079	Gor'tesh's Lopped Off Head
136189	220619	
136232	220638	
236300	232652	Zila Amanemodas
236364	211482	Shatterspear Offering
236697	236660	
237185	274093	Glowing Kaleidoscope
237281	216891	
237282	216892	
237290	243177	Ingenious Toy
237379	210209	Twin Key / Rusted Cage Key
237432	236659	
237560	216494	
254118	221191	Dreamstone
255344	234144	
317242	232373	
348284	277136	Brooch of the Wardens
348554	282406	Azsharan Key
]=] },
	{ key = [=[ammo]=], label = "Ammo and quivers", icons = [=[
132169	12654	Doomshot
132312	231806	
132381	2103	Test Arrow / Precision Arrow
132382	2512	Rough Arrow / Depricated Sharp Arrow / Sharp Arrow / ...
132383	10512	Hi-Impact Mithril Slugs / Mithril Gyro-Shot / Accurate Slugs
132384	2104	Deprecated Standard Shot / Deprecated Iron Shot / Light Shot / ...
132385	15997	Thorium Shells / Fast Test Ammo
133581	2102	Small Ammo Pouch / Ribbly's Bandolier / Hunting Ammo Sack / ...
133628	1281	Deprecated Quiver (TEST) / Deprecated Jordan's Quiver / Deprecated Big Quiver
133634	7372	Heavy Leather Ammo Pouch
133635	8218	Thick Leather Ammo Pouch
133636	3604	Bandolier of the Night Watch
133890	19285	Fast Test Ammo
134400	236948	
134401	7278	Light Leather Quiver
134402	7371	Heavy Quiver
134403	3573	Hunting Quiver / Ancient Sinew Wrapped Lamina
134404	3605	Quiver of the Night Watch
134405	236864	
134406	2662	Ribbly's Quiver / Harpy Hide Quiver
134407	8217	Quickdraw Quiver
134408	274926	Matriarch Quiver
134409	2101	Light Quiver / Small Quiver
134410	11362	Medium Quiver / Ban'ethil Quiver
135661	11285	Jagged Arrow
135844	19317	Ice Threaded Bullet
135855	19316	Ice Threaded Arrow
249173	274387	Swiftfeather Arrow
249174	231807	
249176	274388	Swiftstrike Shot
249177	236869	
]=] },
	{ key = [=[misc]=], label = "Miscellaneous items", icons = [=[
132093	20402	Agent of Nozdormu
132106	22444	Putrid Vine / Dreamroot
132107	20769	Disgusting Oozeling
132108	20770	Bubbling Green Ichor / Viscous Venom
132115	228433	
132119	221262	Wild Offering
132150	8500	Great Horned Owl / Hawk Owl / Eagle Owl
132161	10394	Prairie Dog Whistle / Orcish Orphan Whistle / Human Orphan Whistle / ...
132182	220358	
132189	21277	Tranquil Mechanical Yeti
132198	284176	Tallstrider Hatchling
132199	23720	Riding Turtle
132224	1041	Horn of the Black Wolf / Horn of the Timber Wolf / Horn of the Red Wolf / ...
132225	8627	Reins of the Night saber / Reins of the Striped Nightsaber / Reins of the Black War Tiger / ...
132238	239695	
132242	12325	Reins of the Primal Leopard / Reins of the Tawny Sabercat / Reins of the Golden Sabercat / ...
132243	15277	Gray Kodo / Great White Kodo / Great Gray Kodo / ...
132244	15292	Green Kodo / Teal Kodo
132245	15290	Brown Kodo / Black War Kodo / Great Brown Kodo / ...
132247	8563	Red Mechanostrider / Blue Mechanostrider / Green Mechanostrider / ...
132248	5864	Gray Ram / Brown Ram / White Ram / ...
132251	18241	Black War Steed Bridle
132252	13086	Reins of the Winterspring Frostsaber
132253	8586	Whistle of the Mottled Red Raptor / Whistle of the Emerald Raptor / Old Whistle of the Ivory Raptor / ...
132261	2411	Black Stallion Bridle / Palomino / Pinto Bridle / ...
132264	8583	Horn of the Skeletal Mount / Red Skeletal Horse / Blue Skeletal Horse / ...
132266	1133	Horn of the Winter Wolf / Horn of the Gray Wolf / Horn of the Dire Wolf / ...
132267	8631	Reins of the Striped Frostsaber / Reins of the Spotted Frostsaber / Reins of the Frostsaber / ...
132274	256045	Bloodfly Proboscis
132311	238780	
132319	21037	Crude Map / Bloody Map
132363	20763	Broken Weapon
132368	5871	Large Hoof
132381	3673	Broken Arrow / Stone Arrowhead / Steel Arrowhead
132382	22200	Silver Shafted Arrow / Truesilver Shafted Arrow
132386	4787	Burning Pitch
132387	17202	Snowball
132485	21438	Horde Commendation Signet
132493	239718	
132494	13583	Panda Collar / Panda Collar
132511	239756	
132514	23007	Piglet's Collar
132516	239760	
132522	11939	Shiny Bracelet
132535	3674	Decomposed Boot
132536	18225	Worn Running Shoes
132538	4876	Bloody Leather Boot
132540	11944	Dark Iron Baby Booties
132545	239726	
132547	227757	
132556	227765	
132565	239710	
132566	227536	
132575	231713	
132582	239706	
132585	279040	Corrupted Boots of the Warden / Corrupted Boots of the Sentinel / Corrupted Boots of the Harbinger
132594	6353	Small Chest / Sturdy Locked Chest / Battered Chest / ...
132595	9540	Box of Spells / Hoard of the Black Dragonflight / Hunting Gear / ...
132596	6354	Small Locked Chest / Iron Lotterybox / Heavy Iron Lotterybox / ...
132597	7869	Lucius's Lockbox / Mithril Lotterybox / Heavy Mithril Lotterybox / ...
132598	12529	Smolderweb Carrier
132599	8485	Cat Carrier (Bombay) / Cat Carrier (Cornish Rex) / Cat Carrier (Orange Tabby) / ...
132602	239759	
132606	5446	Broken Elemental Bracer / Damaged Elemental Bracer / Fractured Elemental Bracer / ...
132608	239722	
132609	6438	Dull Elemental Bracer / Broken Binding Bracer
132622	4558	Empty Barrel
132625	279024	Corrupted Chestguard of the Warden / Corrupted Chestguard of the Sentinel / Corrupted Chestguard of the Harbinger
132626	231723	
132628	239731	
132629	227758	
132635	227766	
132638	217008	
132643	227535	
132662	239715	
132734	231731	
132746	239761	
132761	4401	Mechanical Squirrel Box / Chest of Containment Coffers / Box of Woodcrafts / ...
132762	6827	Box of Supplies / Rabbit Crate (Snowshoe) / Tree Frog Box / ...
132763	6357	Sealed Crate / Package of Empty Ooze Containers / Heavy Crate / ...
132764	8484	Gadgetzan Water Co. Care Package / Case of Homebrew
132765	6351	Dented Crate / Thieven' Kit
132766	6352	Waterlogged Crate
132775	209838	Hypnotic Crystal
132787	13584	Diablo Stone / Uber Diablo Stone
132788	5431	Empty Hip Flask
132789	21267	Toasting Goblet
132791	21169	Empty Festive Mug / Empty Festive Mugg / Empty Festive Mug / ...
132792	21170	Filled Festive Mug / Filled Festive Mug / Aetherstill Spirits
132795	213528	Balmy Brew
132797	22173	Dwarven Homebrew
132799	6307	Message in a Bottle
132806	21168	Baby Shark
132819	17405	Green Garden Tea
132833	11110	Chicken Egg / Mysterious Unhatched Egg / Sprite Darter Egg / ...
132834	18963	Turtle Egg (Albino) / Turtle Egg (Hawksbill) / Turtle Egg (Leatherback) / ...
132835	4757	Cracked Egg Shells / Hatched Egg Sac / Cracked Pottery / ...
132839	221972	Dreampyre Fire
132841	213620	
132849	274964	Mote of Unstable Magic
132852	233201	
132853	270880	Enchanting Sign
132889	5122	Thick Kodo Hair
132905	5363	Folded Handkerchief
132911	5263	Pocket Lint / Padded Lining
132914	4776	Ruffled Feather / Elder Raptor Feathers
132915	3882	Buzzard Feather
132917	17056	Light Feather
132920	11420	Elegant Writing Tool
132921	3766	Gryphon Feather Quill
132922	251925	Tattered Ursera Feather
132923	5636	Delicate Feather
132925	8426	Large Ruffled Feather / Green Voodoo Feather
132927	20606	Amber Voodoo Feather
132928	234728	Hakkari Summoning Token
132929	7096	Plucked Feather
132934	23086	[UNUSED] Letter Cookie
132936	3300	Rabbit's Foot
132937	227756	
132940	239716	
132945	239730	
132953	227533	
132960	227759	
132961	279034	Corrupted Gloves of the Warden / Corrupted Gloves of the Sentinel / Corrupted Gloves of the Harbinger
132963	239762	
132970	231712	
132984	231729	
132995	247970	Kobold Tracking Kit
132997	16747	Broken Lock
132998	13366	Ingenious Toy
132999	18227	Nubless Pacifier
133025	9310	Gold-capped Troll Tusk
133030	7190	Scorched Rocket Boots
133040	273662	
133062	21175	The Scepter of the Shifting Sands
133070	269000	SI:7 Disguise Kit
133071	239707	
133074	231728	
133076	227764	
133101	209872	Dragonslayer's Helm
133118	239729	
133126	279031	Corrupted Helm of the Warden / Corrupted Helm of the Sentinel / Corrupted Helm of the Harbinger
133131	231711	
133132	239714	
133133	269760	
133136	227532	
133157	231719	
133202	17726	Smokywood Pastures Special Gift / Carefully Wrapped Present / Smokywood Pastures Extra-Special Gift / ...
133203	17685	Smokywood Pastures Sampler
133204	21301	Green Helper Box
133215	3249	Conjured test Item
133257	221978	Explorer's Soul
133267	282548	
133276	5331	OLDBlackfathom MAGIC Relic
133281	20421	
133289	213447	
133291	221974	Grimtotem Necklace
133296	9259	Troll Tribal Necklace
133298	11940	Sparkly Necklace
133308	259461	Partially Digested Collar
133343	3500	Deprecated Battered Lock
133349	9355	Hoop Earring
133372	237381	
133438	5113	Mark of the Syndicate
133457	22285	Stormwind Pledge Collection
133458	22286	Ironforge Pledge Collection
133459	22284	Bundle of Cards
133460	20805	Followup Logistics Assignment / Combat Assignment / Tactical Assignment / ...
133461	22294	Orgrimmar Pledge Collection
133462	22287	Parcel of Cards
133463	20461	Brann Bronzebeard's Lost Letter
133464	13362	Letter from the Front / Brann Bronzebeard's Lost Letter
133465	22289	Stack of Cards
133467	22293	Package of Cards
133468	22297	Thunder Bluff Pledge Collection
133469	210330	Hot Tip
133471	4100	Crumpled Note / Ripped Note / Torn Note
133472	4486	Deprecated Jorell's Head / Sheaf of Cards
133473	5863	Guild Charter / Undercity Pledge Collection / Haute Club Membership Card / ...
133476	9335	Broken Obsidian Club
133479	9356	A Wooden Leg
133483	21234	
133587	5530	Blinding Powder / Dust of Deterioration
133594	219515	Greater Moonstone
133601	5373	Lucky Charm / Ancient Armor Fragment
133611	5368	Empty Wallet
133622	11955	Bag of Empty Ooze Containers / Smokywood Satchel
133624	273050	Blackmaw Pouch
133626	7209	Tazan's Satchel
133628	3746	Deprecated Test Strongbox / Deprecated Pat's Test Strongbox / Level 23 Cloth Gear / ...
133629	10467	Trader's Satchel / Kovic's Trading Satchel / Satchel of Silver Slaughter Coins
133631	276471	Level 23 Hunter Supplies / Level 38 Hunter Supplies / Level 57 Hunter Supplies / ...
133632	235145	
133635	5738	Covert Ops Pack / Torwa's Pouch / A Dingy Fanny Pack / ...
133636	22152	Anthion's Pouch / Pack of Expert Supplies
133637	273319	Pack of Apprentice Supplies
133638	235144	Pack of Artisan Supplies
133639	1915	Deprecated Bag of Teeth / A Sack of Coins / Fat Sack of Coins / ...
133640	17964	Gray Sack of Gems / Coin Pouch / Coin Pouch / ...
133641	10456	A Bulging Coin Purse / Blue Sack of Gems / Sack of Homemade Bread
133642	17963	Green Sack of Gems / Slimy Bag / Scum Covered Bag
133643	11938	Sack of Gems / Red Sack of Gems
133644	17194	Holiday Spices / Treat Bag / Sack of Spoils
133645	12122	Kum'isha's Junk / Oozing Bag / Mux's Quality Goods / ...
133646	21156	Scarab Bag
133649	19775	Sealed Azure Bag
133650	21309	Snowman Kit
133652	22295	Satchel of Cards
133653	11887	Cenarion Circle Cache / Decoded True Believer Clippings
133654	20603	Bag of Spoils
133655	21042	Narain's Special Kit
133657	231644	Warden's Enchanting Bag
133669	231642	Warden's Herb Bag
133676	4813	Small Leather Collar / A Frayed Knot
133678	9332	Crusted Bandages / Tear Stained Handkerchief
133693	2591	Dirty Trogg Cloth
133694	9358	A Head Rag
133706	21308	Jingling Bell
133707	556	Buzzard Beak / Cracked Bill / Razor-sharp Beak
133708	4590	Curved Yellow Bill / Severed Pincer
133710	5418	Weapon of Mass Destruction (test)
133712	5417	Weapon of Massive Destruction (test) / Essence of Anarchy
133713	21747	Festival Firecracker / Breaching Charge
133718	3670	Large Slimy Bone / Slimy Bone / Gnawed Bone / ...
133719	4874	Clean Fishbones / A Parrot Skeleton / Delicate Ribcage
133720	1702	Intact Basilisk Spine
133721	771	Chipped Boar Tusk / Large Boar Tusk / Ivory Boar Tusk / ...
133722	3171	Broken Boar Tusk / Familiar Horn / Splintered Tusk
133723	3177	Tiny Fang / Familiar Claw / Discolored Fang / ...
133724	11384	Broken Basilisk Teeth / Chipped Ogre Teeth / Dreamhunter Fang
133725	770	Pointy Crocolisk Tooth / Broken Tooth / Keen Raptor Tooth / ...
133726	11408	Bear Jaw / A Chewed Bone / Mastiff Jawbone
133727	4459	Brittle Dragon Bone / Broken Wishbone / Empty Dew Gland / ...
133728	6301	Old Teamster's Skull / Dwarven Skull / Gnome Skull
133730	3671	Lifeless Skull
133731	6297	Old Skull / Small Bat Skull / Ancient Hero's Skull
133732	4588	Pristine Raptor Skull / Trophy Raptor Skull
133733	228693	Narassin's Tome
133734	18229	Nat Pagle's Guide to Extreme Anglin'
133735	5428	An Exotic Cookbook
133736	3899	Legends of the Gurubashi, Volume 3 / Bloodstained Journal / The Frostwolf Artichoke / ...
133738	18474	The War of the Shifting Sands
133739	17735	The Feast of Winter Veil / Peeling the Onion
133740	267256	Field Marshal's Log / Tome of Tremayne Family Blacksmithing Techniques
133741	2154	The Story of Morgan Ladimore / Book of Romantic Poems / Brazier of Invocation: User's Manual / ...
133742	4475	Deprecated The Southern Kingdoms / Diary of Weavil
133743	11116	A Mangled Journal / The Walks of Shaman / Memories of Valor / ...
133745	233197	Argent Training Manual
133749	5375	Scratching Stick / Wild Berries / Fake Mistletoe / ...
133750	755	Melted Candle / Scented Candle
133751	17029	Sacred Candle
133752	17028	Holy Candle
133785	252264	"Gold"
133797	233211	
133799	274026	Extravagant Extravaganza Coin
133804	22370	Desecrated Belt
133805	236239	Once Used Shoe
133806	236245	
133807	22351	Desecrated Robe
133808	236243	
133809	22367	Desecrated Circlet
133810	236246	
133811	22368	Desecrated Shoulderpads
133820	22363	Desecrated Girdle
133821	22365	Desecrated Boots
133822	22362	Desecrated Wristguards
133823	22350	Desecrated Tunic
133824	22364	Desecrated Handguards
133825	22360	Desecrated Headpiece
133826	22359	Desecrated Legguards
133827	22361	Desecrated Spaulders
133828	22356	Desecrated Waistguard
133829	22358	Desecrated Sabatons
133830	22355	Desecrated Bracers
133831	22349	Desecrated Breastplate
133832	22357	Desecrated Gauntlets
133833	22353	Desecrated Helmet
133834	22352	Desecrated Legplates
133835	22354	Desecrated Pauldrons
133848	17020	Arcane Powder
133849	2928	Dust of Decay / Fine Sand / Lethargy Root / ...
133851	22218	Handful of Rose Petals / Fading Echo
133852	219399	Nightmare Moss
133854	5434	Deprecated Pickpocket Water 31-40 / Deprecated Pickpocket Undead 41-50 / Gordok Chew Toy
133856	11395	Bat Ear / Empty Venom Sac / Dried Scorpid Carapace / ...
133861	21570	Cluster Launcher
133864	213427	Grime-Encrusted Salvage / Dimensional Transporter - Mt. Hyjal
133865	18984	Dimensional Ripper - Everlook
133870	18986	Ultrasafe Transporter: Gadgetzan
133875	208838	Dark Iron Lockbox
133876	212553	
133877	211421	
133878	22728	Steam Tonk Controller
133884	4591	Eagle Eye / Dry Scorpid Eye / Bright Eyeball / ...
133888	8366	Bloated Mithril Head Trout / Fall/Winter Morning / Fall/Winter Afternoon / ...
133889	13342	Pet Fish
133890	21164	Bloated Rockscale Cod
133892	13876	40 Pound Yellowtail / 47 Pound Yellowtail / 53 Pound Yellowtail / ...
133894	6643	Bloated Brilliant Smallfish / Keefer's Angelfish
133895	19806	Dezian Queenfish
133896	19803	Brownell's Blue Striped Racer
133900	13907	7 Pound Lobster / 9 Pound Lobster / 12 Pound Lobster / ...
133906	13891	Bloated Whitescale Salmon
133907	19807	Speckled Tastyfish
133910	6644	Bloated Mackerel
133913	6646	Bloated Albacore
133916	6309	17 Pound Catfish / 19 Pound Catfish / 22 Pound Catfish / ...
133917	6645	Bloated Mud Snapper / Pale Ghoulfish
133919	6292	10 Pound Mud Snapper / 12 Pound Mud Snapper / 15 Pound Mud Snapper
133938	22296	Basket of Flowers
133940	5173	Deathweed / Freshly Picked Flowers
133944	17034	Maple Seed / Stranglethorn Seed / Ashwood Seed / ...
133952	22175	Freshly Baked Pie
133969	11409	Bear Flank
133970	887	Pound of Flesh / Partially Digested Meat
133971	270879	Cooking Sign
133972	2085	Chunk of Flesh
133981	275893	Searing Gourd
133989	22176	Homemade Bread
134010	284664	Packmule Treat
134014	278029	Dark Purple Berries
134015	33154	Sinister Squashling
134063	813	Broken Cog
134064	3501	Deprecated Rusted Lock / Rusted Engineering Parts / Ruined Gyrostabilizer / ...
134065	5060	Thieves' Tools
134075	6265	Soul Shard
134085	205019	Tainted Soul Shard
134088	276160	Mana Fragment
134095	18285	Crystallized Mana Shard / Pure Soul Shard / Depleted Windstone / ...
134096	18286	Condensed Mana Fragment / Arcane Fragment / Condensed Elemental Fragment
134123	21536	Elune Stone
134128	22130	Symbol of Love
134133	1706	Azuredeep Shards
134134	1255	Deprecated Conjured Mana Gem / Deprecated Conjured Mana Jewel
134137	20085	Arcane Shard
134140	9363	Sparklematic-Wrapped Box / Neatly Wrapped Box / Smokywood Pastures Gift Pack / ...
134141	22133	Darnassus Gift Collection
134142	22131	Stormwind Gift Collection / Customer Service Care Package
134143	11422	Goblin Engineer's Renewal Gift / Undercity Gift Collection
134144	11423	Gnome Engineer's Renewal Gift / Small Brown-wrapped Package / Wrappered Gift / ...
134146	21830	Empty Wrapper
134153	8499	Tiny Crimson Whelpling
134154	10822	Dark Whelpling / Fabled Steed
134155	268503	Tiny Azure Whelpling
134156	268502	Tiny Bronze Whelpling
134157	8498	Tiny Emerald Whelpling
134166	270332	Fredd's Head
134176	5329	Cat Figurine / Glowing Cat Figurine
134183	2931	Maiden's Anguish
134184	18223	Serrated Petal
134185	256037	Grass Clippings
134186	5569	Seaweed / Moonroot
134187	19911	Whipweed Heart
134196	18222	Thorny Vine
134200	6986	Crimson Lotus
134205	233200	Songflower Seed
134207	219454	Star Lotus
134227	19029	Horn of the Frostwolf Howler
134228	12789	Horn of Uber Buffing (test)
134229	233198	Horn of the Dawn
134231	5433	Rag Doll
134239	5517	Tiny Bronze Key
134240	5518	Tiny Iron Key
134242	20022	Azure Key
134245	18250	Gordok Shackle Key
134246	8147	Tiny Copper Key
134248	8148	Tiny Silver Key
134249	1630	Broken Electro-lantern / Elune's Lantern
134257	11391	Spined Bat Wing
134270	21589	Large Blue Rocket
134271	21590	Large Green Rocket
134272	21591	Large Purple Rocket
134273	21592	Large Red Rocket
134274	21593	Large White Rocket
134275	21595	Large Yellow Rocket
134276	21714	Large Blue Rocket Cluster
134277	21716	Large Green Rocket Cluster
134278	21717	Large Purple Rocket Cluster
134279	21718	Large Red Rocket Cluster
134280	21719	Large White Rocket Cluster
134281	21720	Large Yellow Rocket Cluster
134282	21558	Small Blue Rocket
134283	21559	Small Green Rocket
134284	21560	Small Purple Rocket
134285	21557	Small Red Rocket
134286	21561	Small White Rocket
134287	21562	Small Yellow Rocket
134288	21571	Blue Rocket Cluster
134289	21574	Green Rocket Cluster
134290	21575	Purple Rocket Cluster
134291	21576	Red Rocket Cluster
134292	21577	White Rocket Cluster
134293	21578	Yellow Rocket Cluster
134294	1464	Buzzard Talon / Small Claw / Vulture Talon / ...
134295	1696	Curved Raptor Talon / Curved Basilisk Claw
134296	1687	Retractable Claw / Deprecated Ebony Panther Claw / Savage Bear Claw
134297	894	Deprecated Ravager Claw / Bloody Bear Paw / Large Trophy Paw
134298	777	Prowler Teeth / Dire Wolf Fang / Large Bear Tooth / ...
134299	21163	Bloated Firefin Snapper
134300	13914	70 Pound Mightfish / 85 Pound Mightfish / 92 Pound Mightfish / ...
134301	15996	Lifelike Mechanical Toad / Bloated Glossy Mightfish
134302	21162	Bloated Oily Blackmouth
134303	3180	Flecked Raptor Scale / Prismatic Basilisk Scale / Glistening Frenzy Scale / ...
134304	537	Dull Frenzy Scale / Chipped Scale / Rough Crocolisk Scale / ...
134305	4460	Ripped Wing Webbing / Dirty Kodo Scale / Shed Lizard Skin / ...
134306	3179	Cracked Dragon Molting / Thick Scaly Tail / Dream-Infused Dragonscale
134308	11389	Shimmering Basilisk Skin
134309	4556	Speckled Shell Fragment
134310	17057	Shiny Fish Scales
134312	211419	Handful of Shifting Scales / Moondragon Scale
134313	11385	Basilisk Scale
134314	20087	Wavethrasher Scales / Dream-Touched Dragonscale
134321	1016	Deprecated Lurker Leg / Hard Spider Leg Tip / Snapped Spider Limb / ...
134322	1688	Long Soft Tail / Tuft of Fox Fur
134323	5119	Fine Loose Hair / Tuft of Hair
134324	1686	Bristly Whisker / Coarse Gorilla Hair / Long Tail Hair
134325	1690	Deprecated Fine Panther Whisker / Deprecated Nightmare Bridle / Deprecate Snare Kit / ...
134327	5839	Journal Page / Plain Letter / False Documents / ...
134328	7907	Certificate of Thievery / Deed to Thandol Span / From the Desk of Lord Victor Nefarius
134329	22119	Pledge of Loyalty: Ironforge / Shredded Work Order / Waylaid Herbs / ...
134330	22117	Pledge of Loyalty: Stormwind
134331	18226	A Sealed Pact / Fishing Tournament! / Pledge of Loyalty: Undercity / ...
134332	6304	Damp Diary Page (Day 4) / Damp Diary Page (Day 87) / Damp Diary Page (Day 512) / ...
134333	19055	Green Dragon Orb / Cleansed Water Globe
134334	5562	Voidstone (Deprecated) / Succubi Stone (Deprecated) / Felstone (Deprecated)
134335	5430	Intricate Bauble / Broken I.W.I.N. Button
134337	16583	Demonic Figurine / Red Dragon Orb / Singed Corestone
134338	11387	Basilisk Heart
134339	3702	Bear Gall Bladder
134343	5133	Seeping Gizzard / Bat Heart / Heavy Scorpid Leg
134344	4632	Ornate Bronze Lockbox / Heavy Bronze Lockbox / Iron Lockbox / ...
134347	4099	Tuft of Gorilla Hair / Sleek Bat Pelt
134353	4581	Patch of Fine Fur / Thick Furry Mane / Grizzled Mane
134356	8427	Mutilated Rat Carcass
134357	11406	Rotting Bear Carcass
134358	4756	Ruined Cat Pelt
134360	3402	Soft Patch of Fur / Torn Furry Ear / Patch of Bat Hair
134363	2890	Ruined Boar Pelt
134366	4579	Deprecated Spotted Panther Skin
134367	3722	Familiar Hide
134368	4879	Squashed Rabbit Carcass / Deprecated Pickpocket
134369	2887	Ruined Wolf Pelt
134370	3175	Ruined Dragonhide / Ruined Bat Hide
134371	4865	Ruined Pelt / Bloody Tuft of Fur
134374	5432	Hickory Pipe
134377	5374	Small Pocket Watch
134378	5427	Crude Pocket Watch
134387	5140	Flash Powder
134389	276468	Consecrated Holy Salts
134395	21324	Yellow Qiraji Resonating Crystal
134396	21321	Red Qiraji Resonating Crystal
134397	21323	Green Qiraji Resonating Crystal
134398	21218	Blue Qiraji Resonating Crystal
134399	21176	Black Qiraji Resonating Crystal
134412	17026	Wild Thornroot / Lasher Root
134413	4093	Large Basilisk Tail / Deprecated Long Panther Tail / Wild Root / ...
134414	6948	Hearthstone / Stormwind Medallion
134416	10839	Crystallized Note / Crystallized Note
134419	17031	Rune of Teleportation
134421	17032	Rune of Portals
134430	10575	Black Dragonflight Molt / Frenzied Dragonflight Molt
134431	779	Shiny Seashell / Scallop Shell
134434	10457	Empty Sea Snail Shell
134435	5370	Bent Spoon
134436	5435	Shiny Dinglehopper
134437	1212	Gnoll Spittle / Threshadon Ambergris / Gelatinous Goo / ...
134442	5376	Broken Mirror
134457	9242	Ancient Tablet / Draconic for Dummies / Draconic for Dummies / ...
134471	21177	Symbol of Kings
134501	236374	Knight's Seal of the Dawn / Squire's Seal of the Dawn / Initiate's Seal of the Dawn / ...
134503	237020	Scarlet Banner
134514	22520	The Phylactery of Kel'Thuzad
134516	275894	Ghastly Cloth
134528	22434	Bloodcap
134538	21569	Firework Launcher
134566	1175	A Gold Tooth / A Pretty Rock
134571	272016	Gold Nugget
134575	219401	Cold Iron Ore
134579	9261	Lead Ore
134581	239721	
134602	231710	
134608	227534	
134614	217009	
134646	231718	
134655	227763	
134659	239757	
134675	231727	
134678	227754	
134692	239709	
134693	279037	Corrupted Leggings of the Warden / Corrupted Leggings of the Sentinel / Corrupted Leggings of the Harbinger
134711	8087	Sample of Zanzil's Altered Mixture
134720	22258	Love Potion
134743	2930	Essence of Pain
134754	5024	Frost Vial
134776	1520	Troll Sweat
134799	2895	Creeping Pain / Creeping Anguish / Creeping Torment / ...
134813	23083	Captured Flame
134844	17058	Fish Oil
134846	227924	Unusual Flask
134849	279023	Inert Potion
134868	273765	
134877	11582	Fel Salve
134882	259893	Corpsefeeder's Carapace
134888	22726	Splinter of Atiesh
134895	286604	
134918	228130	Altruist Ward / Altruist Ward
134922	272011	Activated Ogre Lightning Rod
134937	823	Deprecated Horse Summoning (Mount) / Deprecated Nightmare Summoning (Mount) / Deptecated White Stallion Summoning (Mount) / ...
134938	842	Deprecated Wolf Summoning (Mount) / Deprecated Summon Winter Wolf (Mount) / Deprecated Summon Redwolf (Mount) / ...
134939	3503	Deprecated Forboding Document / Municipal Proclamation / Small Scroll / ...
134943	213634	Partial Spell Notes
134944	875	Brown Horse Summoning / Fine Parchment / Ezra Grimm's Advertisement / ...
134945	225941	Torn Spell Notes
134946	13365	Town Meeting Notice / Autographed Picture of Tigule
134948	209873	Dragonslayer's Shield
134949	281147	Grant's Shield
134955	6455	Old Wagonwheel
134964	21233	Starshell
134967	12871	Chromatic Carapace
135016	18231	Sleeveless T-Shirt
135035	21222	Armored Chitin
135037	1500	Deprecated Calico Shoulderpads
135040	239712	
135042	227752	
135043	231717	
135052	227762	
135053	279028	Corrupted Pauldrons of the Warden / Corrupted Pauldrons of the Sentinel / Corrupted Pauldrons of the Harbinger
135054	227537	
135058	231726	
135060	239708	
135128	4880	Broken Spear
135130	209874	Dragonslayer's Lance
135138	4451	Deprecated Stasis Totem
135139	221975	Broken Woodpaw Staff
135153	221976	Diseased Nature Staff
135157	235045	
135161	235046	
135206	230984	
135225	20609	Voodoo Feathers
135228	22484	Necrotic Rune
135231	5565	Infernal Stone
135232	4780	Kodo Horn Fragment / Dry Hardened Barnacle
135233	5118	Large Flat Tooth / Primitive Rock Tool / Keystone Fragment
135234	5364	Dry Salt Lick / Pet Rock
135236	4552	Smooth Stone Chip / Lifeless Stone / Rock Chip / ...
135239	4553	Jagged Piece of Stone
135240	4554	Shiny Polished Stone / Dull Kodo Tooth / Piece of Coral / ...
135241	20620	Holy Mightstone
135242	271870	Lump of Coal
135257	20612	Inert Scourgestone
135258	284093	Keystone Fragment
135259	17033	Symbol of Divinity
135260	213448	
135280	9719	Broken Blade of Heroes / Quest Reward Placeholder
135311	21231	
135321	281145	Silvia's Sword
135331	239696	
135353	21239	
135432	280612	Night Watchman's Torch
135433	235517	Torch
135434	3675	Burnt Out Torch / Extinguished Torch / Festival of Nian Firework
135437	20613	Rotting Wood / Wood Bundle
135446	21833	Cologne Bottle
135447	21829	Perfume Bottle
135449	22159	Pledge of Friendship: Darnassus / Pledge of Friendship: Ironforge / Pledge of Friendship: Orgrimmar / ...
135450	21980	Gift of Adoration: Ironforge / Gift of Adoration: Stormwind / Pledge of Adoration: Ironforge / ...
135451	21816	Heart Candy / Heart Candy / Heart Candy / ...
135452	21813	Bag of Candies
135453	22058	Valentine's Day Stationery
135454	21920	Creased Letter / Immaculate Letter / Sentinel's Card / ...
135463	276242	Replica Dartol's Rod of Transformation
135464	3769	Broken Wand / Wand of Holiday Cheer
135493	4878	Broken Bloodstained Bow / Merrick's Bow
135510	242367	
135630	276236	Holstered Replica Ironforge Air Rifle / Replica Ironforge Air Rifle
135641	281143	Ira's Dagger
135723	21229	Qiraji Lord's Insignia
135809	5105	Explosive Shell
135813	4557	Fiery Gland
135816	20742	Winterfall Ritual Totem
135831	253259	Cool Heat
135849	22636	Ice Guard
135850	17712	Winter Veil Disguise Kit
135864	282291	
135923	19789	Prophetic Aura
135942	19783	Syncretist's Sigil
135946	251523	The Friends We Made Along the Way
135971	19782	Presence of Might / Proxy of Nozdormu
135974	273131	Bottled Screams
135988	18563	Bindings of the Windseeker / Bindings of the Windseeker
135992	555	Rough Vulture Feathers / Tribal Raptor Feathers
136036	8492	Parrot Cage (Green Wing Macaw) / Parrot Cage (Hyacinth Macaw) / Parrot Cage (Senegal) / ...
136040	6444	Forked Tongue / Black Kingsnake / Brown Snake / ...
136067	22435	Gorishi Sting
136075	231371	
136080	19790	Animist's Caress
136094	22635	Savage Guard
136113	5602	Sticky Spider Webbing
136121	22638	Shadow Guard
136128	10393	Cockroach / Plagued Cockroach / Undercity Cockroach
136153	19787	Presence of Sight
136164	19788	Hoodoo Hex
136168	6293	Dried Bat Blood / Glowing Scorpid Blood
136191	231368	
136192	20464	Glyphs of Calling
136210	5172	Death Capsule
136217	13582	Zergling Leash
136219	284214	Minfernal
136222	282337	Befouled Water Globe
136232	5175	Earth Totem / Fire Totem / Water Totem / ...
136240	270877	Alchemy Sign
136241	233206	Blacksmithing Sign
136243	270881	Engineering Sign
136245	5567	Silver Hook
136247	270882	Leatherworking Sign
136249	270883	Tailoring Sign
236195	233358	
236197	276275	Bitter Baitling
236362	269900	Centaur Banner Deployment Device
236409	279471	
236689	236386	Knight's Seal of the Dawn / Squire's Seal of the Dawn / Initiate's Seal of the Dawn / ...
236690	236354	Aspirant's Seal of the Dawn / Initiate's Seal of the Dawn / Squire's Seal of the Dawn / ...
236704	74610	Lunar Lantern / Festival Lantern
236895	227751	
236900	227761	
236901	231716	
236914	231708	
236921	227530	
236935	231725	
236946	220620	
236958	231715	
236962	227760	
236967	231724	
236972	227750	
236990	231707	
236991	227531	
236996	248771	Sealed Journeyman Crate / Sealed Expert Crate / Sealed Artisan Crate / ...
237003	259357	Burning Keystone
237004	209841	Wild Magic Essence
237016	273128	Maker's Spark
237048	239216	
237144	280456	Weevil K. Neevil
237178	275985	Unsullied Owl Statuette
237179	272044	
237193	233352	
237207	233351	
237208	233356	
237211	233357	
237212	233353	
237246	254982	
237274	239215	
237276	260825	Ultralight Goblin Glider
237281	286279	Anduin Wrynn's Gold Coin / Uther Lightbringer's Gold Coin / Arthas' Gold Coin / ...
237282	286263	Muradin Bronzebeard's Silver Coin / Aegwynn's Silver Coin / Alleria's Silver Coin / ...
237283	286304	A Footman's Copper Coin / Vargoth's Copper Coin / Ansirem's Copper Coin / ...
237377	226122	
237396	221971	Dreamsworn Horn
237399	242365	
237436	219486	Starsilver Ore
237447	270313	Tale of I'lalai in Zandali
237449	281348	Parchment of Chaos
237450	270312	Translated Tale of I'lalai / Alchemy Certification / Blacksmithing Certification / ...
237451	273764	Seal of Armorcrafting
237477	257224	Cracked Windstone
237489	209840	Gnarled Wand of Wild Magic
237535	236624	
237545	242364	
252185	241629	
252996	269247	Inert Phylactery
254305	281349	Parchment of Darkness
294471	277714	Spectral Bear Cub
298591	234465	Reins of the Swift Spectral Tiger
298647	236662	
307701	231714	
309798	231720	
340332	231721	
340548	231709	
348521	271994	Undermine Satchel
351059	231730	
399040	251723	Charged Stone
441148	270870	Orcish Tradeskill Signpost
442743	254432	Carved Centaur Totem
443370	272976	Bent Wire
451164	284163	
454039	273770	
454050	282315	Ancient Hilt
458236	268815	Bone Fragments
461806	274974	Message in a Bottle
463485	275842	Fossilized Insect
463516	281044	Ceremonial Flint and Tinder
463554	281356	Burnt Page
463565	251930	Minor Essence of the Four Winds / Lesser Essence of the Four Winds
514316	260247	Forlorn Necklace
538444	277533	Fel Tainted Journal
538518	286573	
611650	277154	Corrupted Gemstone
646586	280615	Galestrider Chick
655994	271648	Ogre Tooth Cleaner
656439	249900	Regurgitated Seed Pod
656440	274379	Rousing Seed Pod
656513	10398	Mechanical Chicken
656555	282047	Baby Crocolisk
656556	285354	Azurky
874857	98550	Blossoming Ancient
893777	281371	Elemental Attractor
893778	282547	Abyssal Mote
960686	286411	Plant Stem
962047	273127	Golem Heart
971283	275730	Arcane Censer
986490	260812	Loot-A-Rang
1001623	272942	
1020349	282431	Tears of Anguish
1413153	273130	Undeath Engine
1418621	287965	
1500940	268814	Sludgy Bits
1505958	270887	Advertising License Application
1505959	270888	Advertising License Application
1509636	252671	Hoarder's Foot
1518088	263183	Sharp Ursera Tooth
1531517	276909	Corrupted Cat Figurine
1542844	274041	Document Box
1928595	253378	Tenn's Road-Worn Flute
2027860	11023	Ancona Chicken
2103794	262896	Forger's Quill
2103857	251928	Torn Insect Wing
2399243	268109	Musical Gustjumper
2459413	279537	Rotheap Innards
2492254	280438	Abominable Head
2965290	275892	Short Stout
3459153	275682	Excitable Slime
3586022	281043	Sinew Thread
3753812	277718	Reins of the Spectral Bear
4504543	268579	Crest of Lordaeron / Crest of Lordaeron
4528721	280347	Shadowgale Squirrel
4549173	262902	Forged Delivery Receipt
4554350	249895	Frosty Lashling Bud
4554351	249896	Viridian Lashling Bud
4554352	249898	Wilted Lashling Bud
4554353	249897	Flowery Lashling Bud
4571434	243229	
4624631	288185	Adventurer's Tent
4882765	270868	Dwarven Tradeskill Signpost
5735003	279046	Cracked Crab Pincer
5834819	229368	Gill'el
5929564	256044	Iridescent Insect Carapace
5931149	289439	Pouch of Violet Dust
7741132	280614	Pachimari
7754708	269683	Stormy Galestrider
7754709	269682	Regal Galestrider
7754724	269681	Empyrean Galestrider
7813747	274930	Umber Galestrider
7831521	281166	Panda Collar
7831522	281167	Zergling Leash
7831523	281168	Diablo Stone
7889090	275818	Pinky
7929458	280671	
7929459	280672	
7929460	280673	
7929461	280674	
7929462	280675	
7929463	280676	
7931167	280611	Veteran Adventurer's Loyal Companion
7949967	280600	
7949968	280601	
7949969	280602	
7949972	280603	
7959843	280618	
7959844	280619	
7959845	280620	
7959846	280621	
7959847	280622	
7962715	280583	
7962716	280584	
7962717	280585	
7962718	280586	
7962719	280587	
7967612	280577	
7967613	280578	
7967614	280579	
7967615	280580	
]=] },
}
D.quests = [=[
1	The "Chow" Quest (123)aa			
2	Sharptalon's Claw			
5	Jitters' Growling Gut			
6	Bounty on Garrick Padfoot			
7	Kobold Camp Cleanup			
8	A Rogue's Deal			
9	The Killing Fields			
10	The Scrimshank Redemption			
11	Riverpaw Gnoll Bounty			
12	The People's Militia			
13	The People's Militia			
14	The People's Militia			
15	Investigate Echo Ridge			
16	Give Gerard a Drink			
17	Uldaman Reagent Run			
18	Brotherhood of Thieves			
19	Tharil'zun			
20	Blackrock Menace			
21	Skirmish at Echo Ridge			
22	Goretusk Liver Pie			
23	Ursangous's Paw			
24	Shadumbra's Head			
25	Stonetalon Standstill			
26	A Lesson to Learn	16	16	
27	A Lesson to Learn	16	16	
28	Trial of the Lake	16	16	
29	Trial of the Lake	16	16	
30	Trial of the Sea Lion	16	16	
31	Aquatic Form	16	16	
32	Rise of the Silithid			
33	Wolves Across the Border			
34	An Unwelcome Guest			
35	Further Concerns			
36	Westfall Stew			
37	Find the Lost Guards			
38	Westfall Stew			
39	Deliver Thomas' Report			
40	A Fishy Peril			
45	Discover Rolf's Fate			
46	Bounty on Murlocs			
47	Gold Dust Exchange			
48	Sweet Amber			
49	Sweet Amber			
50	Sweet Amber			
51	Sweet Amber			
52	Protect the Frontier			
53	Sweet Amber			
54	Report to Goldshire			
55	Morbent Fel			
56	The Night Watch			
57	The Night Watch			
58	The Night Watch			
59	Cloth and Leather Armor			
60	Kobold Candles			
61	Shipment to Stormwind			
62	The Fargodeep Mine			
63	Call of Water	23	20	
64	The Forgotten Heirloom			
65	The Defias Brotherhood			
66	The Legend of Stalvan			
67	The Legend of Stalvan			
68	The Legend of Stalvan			
69	The Legend of Stalvan			
70	The Legend of Stalvan			
71	Report to Thomas			
72	The Legend of Stalvan			
73	<TXT> No Reward	1	1	
74	The Legend of Stalvan			
75	The Legend of Stalvan			
76	The Jasperlode Mine			
77	A Sticky Situation			
78	The Legend of Stalvan			
79	The Legend of Stalvan			
80	The Legend of Stalvan			
81	Ripple Delivery			
82	Noxious Lair Investigation			
83	Red Linen Goods			
84	Back to Billy			
85	Lost Necklace			
86	Pie for Billy			
87	Goldtooth			
88	Princess Must Die!			
89	The Everstill Bridge			
90	Seasoned Wolf Kabobs			
91	Solomon's Law			
92	Redridge Goulash			
93	Dusky Crab Cakes			
94	A Watchful Eye			
95	Sven's Revenge			
96	Call of Water	23	20	
97	The Legend of Stalvan			
98	The Legend of Stalvan			
99	Arugal's Folly			
100	Call of Water	23	20	
101	The Totem of Infliction			
102	Patrolling Westfall			
103	Keeper of the Flame			
104	The Coastal Menace			
105	Alas, Andorhal			
106	Young Lovers			
107	Note to William			
108	<TXT> Mystery Reward	1	1	
109	Report to Gryan Stoutmantle			
110	Insect Part Analysis			
111	Speak with Gramma			
112	Collecting Kelp			
113	Insect Part Analysis			
114	The Escape			
115	Shadow Magic			
116	Dry Times			
117	Thunderbrew			
118	The Price of Shoes			
119	Return to Verner			
120	Messenger to Stormwind			
121	Messenger to Stormwind			
122	Underbelly Scales			
123	The Collector			
124	A Baying of Gnolls			
125	The Lost Tools			
126	Howling in the Hills			
127	Selling Fish			
128	Blackrock Bounty			
129	A Free Lunch			
130	Visit the Herbalist			
131	Delivering Daffodils			
132	The Defias Brotherhood			
133	Ghoulish Effigy			
134	Ogre Thieves			
135	The Defias Brotherhood			
136	Captain Sander's Hidden Treasure			
137	<NYI> <TXT> Stormwind Commendation			
138	Captain Sander's Hidden Treasure			
139	Captain Sander's Hidden Treasure			
140	Captain Sander's Hidden Treasure			
141	The Defias Brotherhood			
142	The Defias Brotherhood			
143	Messenger to Westfall			
144	Messenger to Westfall			
145	Messenger to Darkshire			
146	Messenger to Darkshire			
147	Manhunt			
148	Supplies from Darkshire			
149	Ghost Hair Thread			
150	Murloc Poachers			
151	Poor Old Blanchy			
152	The Coast Isn't Clear			
153	Red Leather Bandanas			
154	Return the Comb			
155	The Defias Brotherhood			
156	Gather Rot Blossoms			
157	Deliver the Thread			
158	Zombie Juice			
159	Juice Delivery			
160	Note to the Mayor			
161	A Dark Threat Looms			
162	Rise of the Silithid			
163	Raven Hill			
164	Deliveries to Sven			
165	The Hermit			
166	The Defias Brotherhood			
167	Oh Brother...			
168	Collecting Memories			
169	WANTED: Gath'Ilzogg			
170	A New Threat			
171	A Warden of the Alliance			
172	Children's Week	60	10	
173	Worgen in the Woods			
174	Look to the Stars			
175	Look to the Stars			
176	WANTED: "Hogger"			
177	Look to the Stars			
178	Theocritus' Retrieval			
179	Dwarven Outfitters			
180	WANTED: Lieutenant Fangore			
181	Look to the Stars			
182	The Troll Cave			
183	The Boar Hunter			
184	Furlbrow's Deed			
185	Tiger Mastery			
186	Tiger Mastery			
187	Tiger Mastery			
188	Tiger Mastery			
189	Bloodscalp Ears			
190	Panther Mastery			
191	Panther Mastery			
192	Panther Mastery			
193	Panther Mastery			
194	Raptor Mastery			
195	Raptor Mastery			
196	Raptor Mastery			
197	Raptor Mastery			
198	Supplies to Private Thorsen			
199	A Dark Threat Looms			
200	Bookie Herod			
201	Investigate the Camp			
202	Colonel Kurzen			
203	The Second Rebellion			
204	Bad Medicine			
205	Troll Witchery			
206	Mai'Zoth			
207	Kurzen's Mystery			
208	Big Game Hunter			
209	Skullsplitter Tusks			
210	Krazek's Cookery			
211	Alas, Andorhal			
212	A Meal Served Cold			
213	Hostile Takeover			
214	Red Silk Bandanas			
215	Jungle Secrets			
216	Between a Rock and a Thistlefur			
217	In Defense of the King's Lands			
218	The Stolen Journal			
219	Missing In Action			
220	Call of Water	23	20	
221	Worgen in the Woods			
222	Worgen in the Woods			
223	Worgen in the Woods			
224	In Defense of the King's Lands			
225	The Weathered Grave			
226	Wolves at Our Heels			
227	Morgan Ladimore			
228	Mor'Ladim			
229	The Daughter Who Lived			
230	Sven's Camp			
231	A Daughter's Love			
232	Errand for Apothecary Zinge			
233	Coldridge Valley Mail Delivery			
234	Coldridge Valley Mail Delivery			
235	The Ashenvale Hunt			
236	Awaiting Word			
237	In Defense of the King's Lands			
238	Errand for Apothecary Zinge			
239	Westbrook Garrison Needs Help!			
240	Return to Jitters			
241	<TEST> HEY MISTER WILSON!	1	1	
242	<UNUSED>	30	25	
243	Into the Field			
244	Encroaching Gnolls			
245	Eight-Legged Menaces			
246	Assessing the Threat			
247	The Hunt Completed			
248	Looking Further			
249	Morganth			
250	A Dark Threat Looms			
251	Translate Abercrombie's Note			
252	Translation to Ello			
253	Bride of the Embalmer			
254	Digging Through the Dirt			
255	Mercenaries			
256	WANTED: Chok'sul			
257	A Hunter's Boast			
258	A Hunter's Challenge			
259	<UNUSED>	0	0	
260	<UNUSED>			
261	Down the Scarlet Path			
262	The Shadowy Figure			
263	In Defense of the King's Lands			
264	Until Death Do Us Part			
265	The Shadowy Search Continues			
266	Inquire at the Inn			
267	The Trogg Threat			
268	Return to Sven			
269	Seeking Wisdom			
270	The Doomed Fleet			
271	Vyrin's Revenge			
272	Trial of the Sea Lion	16	16	
273	Resupplying the Excavation			
274	A Dark Threat Looms			
275	Blisters on the Land			
276	Tramping Paws			
277	Fire Taboo			
278	A Dark Threat Looms			
279	Claws from the Deep			
280	A Dark Threat Looms			
281	Reclaiming Goods			
282	Senir's Observations			
283	A Dark Threat Looms			
284	The Search Continues			
285	Search More Hovels			
286	Return the Statuette			
287	Frostmane Hold			
288	The Third Fleet			
289	The Cursed Crew			
290	Lifting the Curse			
291	The Reports			
292	The Eye of Paleth			
293	Cleansing the Eye			
294	Ormer's Revenge			
295	Ormer's Revenge			
296	Ormer's Revenge			
297	Gathering Idols			
298	Excavation Progress Report			
299	Uncovering the Past			
301	Report to Ironforge			
302	Powder to Ironband			
303	The Dark Iron War			
304	A Grim Task			
305	In Search of the Excavation Team			
306	In Search of the Excavation Team			
307	Filthy Paws			
308	Distracting Jarven			
309	Protecting the Shipment			
310	Bitter Rivals			
311	Return to Marleth			
312	Tundra MacGrann's Stolen Stash			
313	The Grizzled Den			
314	Protecting the Herd			
315	The Perfect Stout			
316	<UNUSED>	1	1	
317	Stocking Jetsteam			
318	Evershine			
319	A Favor for Evershine			
320	Return to Bellowfiz			
321	Lightforge Iron			
322	Blessed Arm			
323	Proving Your Worth			
324	The Lost Ingots			
325	Armed and Ready			
328	The Hidden Key			
329	The Spy Revealed!			
330	Patrol Schedules			
331	Report to Doren			
332	Wine Shop Advert			
333	Harlan Needs a Resupply			
334	Package for Thurman			
335	A Noble Brew			
336	A Noble Brew			
337	An Old History Book			
338	The Green Hills of Stranglethorn			
339	Chapter I			
340	Chapter II			
341	Chapter III			
342	Chapter IV			
343	Speaking of Fortitude			
344	Brother Paxton			
345	Ink Supplies			
346	Return to Kristoff			
347	Rethban Ore			
348	Stranglethorn Fever			
349	Stranglethorn Fever			
350	Look to an Old Friend			
351	Find OOX-17/TN!			
352	<UNUSED>	1	1	
353	Stormpike's Delivery			
354	Deaths in the Family			
355	Speak with Sevren			
356	Rear Guard Patrol			
357	The Lich's Identity			
358	Graverobbers			
359	Forsaken Duties			
360	Return to the Magistrate			
361	A Letter Undelivered			
362	The Haunted Mills			
363	Rude Awakening			
364	The Mindless Ones			
365	Fields of Grief			
366	Return the Book			
367	A New Plague			
368	A New Plague			
369	A New Plague			
370	At War With The Scarlet Crusade			
371	At War With The Scarlet Crusade			
372	At War With The Scarlet Crusade			
373	The Unsent Letter			
374	Proof of Demise			
375	The Chill of Death			
376	The Damned			
377	Crime and Punishment			
378	The Fury Runs Deep			
379	Slake That Thirst			
380	Night Web's Hollow			
381	The Scarlet Crusade			
382	The Red Messenger			
383	Vital Intelligence			
384	Beer Basted Boar Ribs	7	5	
385	Crocolisk Hunting			
386	What Comes Around...			
387	Quell the Uprising			
388	The Color of Blood			
389	Bazil Thredd			
390	<UNUSED>	1	1	
391	The Stockade Riots			
392	The Curious Visitor			
393	Shadow of the Past			
394	The Head of the Beast			
395	Brotherhood's End			
396	An Audience with the King			
397	You Have Served Us Well			
398	WANTED: Maggot Eye			
399	Humble Beginnings			
400	Tools for Steelgrill			
401	Wait for Sirra to Finish			
403	Guarded Thunderbrew Barrel			
404	A Putrid Task			
405	The Prodigal Lich			
406	<UNUSED>	1	1	
407	Fields of Grief			
408	The Family Crypt			
409	Proving Allegiance			
410	The Dormant Shade			
411	The Prodigal Lich Returns			
412	Operation Recombobulation			
413	Shimmer Stout			
414	Stout to Kadrell			
415	Rejold's New Brew			
416	Rat Catching			
417	A Pilot's Revenge			
418	Thelsamar Blood Sausages			
419	The Lost Pilot			
420	Senir's Observations			
421	Prove Your Worth			
422	Arugal's Folly			
423	Arugal's Folly			
424	Arugal's Folly			
425	Ivar the Foul			
426	The Mills Overrun			
427	At War With The Scarlet Crusade			
428	Lost Deathstalkers			
429	Wild Hearts			
430	Return to Quinn			
431	Candles of Beckoning			
432	Those Blasted Troggs!			
433	The Public Servant			
434	The Attack!			
435	Escorting Erland			
436	Ironband's Excavation			
437	The Dead Fields			
438	The Decrepit Ferry			
439	Rot Hide Clues			
440	The Engraved Ring			
441	Raleigh and the Undercity			
442	Assault on Fenris Isle			
443	Rot Hide Ichor			
444	Rot Hide Origins			
445	Delivery to Silverpine Forest			
446	Thule Ravenclaw			
447	A Recipe For Death			
448	Report to Hadrec			
449	The Deathstalkers' Report			
450	A Recipe For Death			
451	A Recipe For Death			
452	Pyrewood Ambush			
453	Finding the Shadowy Figure			
454	After the Ambush			
455	The Algaz Gauntlet			
456	The Balance of Nature			
457	The Balance of Nature			
458	The Woodland Protector			
459	The Woodland Protector			
460	Resting in Pieces			
461	The Hidden Niche			
462	<UNUSED>			
463	The Greenwarden			
464	War Banners			
465	Nek'rosh's Gambit			
466	Search for Incendicite			
467	Stonegear's Search			
468	Report to Mountaineer Rockgar			
469	Daily Delivery			
470	Digging Through the Ooze			
471	Apprentice's Duties			
472	Fall of Dun Modr			
473	Report to Captain Stoutfist			
474	Defeat Nek'rosh			
475	A Troubling Breeze			
476	Gnarlpine Corruption			
477	Border Crossings			
478	Maps and Runes			
479	Ambermill Investigations			
480	The Weaver			
481	Dalar's Analysis			
482	Dalaran's Intentions			
483	The Relics of Wakening			
484	Young Crocolisk Skins			
485	Find OOX-09/HL!			
486	Ursal the Mauler			
487	The Road to Darnassus			
488	Zenn's Bidding			
489	Seek Redemption!			
490	Bounty: Gnarlpine Furbolg			
491	Wand to Bethor			
492	A New Plague			
493	Journey to Hillsbrad Foothills			
494	Time To Strike			
495	The Crown of Will			
496	Elixir of Suffering			
497	<UNUSED>	22	19	
498	The Rescue			
499	Elixir of Suffering			
500	Crushridge Bounty			
501	Elixir of Pain			
502	Elixir of Pain			
503	Gol'dir			
504	Crushridge Warmongers			
505	Syndicate Assassins			
506	Blackmoore's Legacy			
507	Lord Aliden Perenolde			
508	Taretha's Gift			
509	Elixir of Agony			
510	Foreboding Plans			
511	Encrypted Letter			
512	Noble Deaths			
513	Elixir of Agony			
514	Letter to Stormpike			
515	Elixir of Agony			
516	Beren's Peril			
517	Elixir of Agony			
518	The Crown of Will			
519	The Crown of Will			
520	The Crown of Will			
521	The Crown of Will			
522	Assassin's Contract			
523	Baron's Demise			
524	Elixir of Agony			
525	Further Mysteries			
526	Lightforge Ingots			
527	Battle of Hillsbrad			
528	Battle of Hillsbrad			
529	Battle of Hillsbrad			
530	A Husband's Revenge			
531	Vyrin's Revenge			
532	Battle of Hillsbrad			
533	Infiltration			
534	<UNUSED>	34	29	
535	Valik			
536	Down the Coast			
537	Dark Council			
538	Southshore			
539	Battle of Hillsbrad			
540	Preserving Knowledge			
541	Battle of Hillsbrad			
542	Return to Milton			
543	The Perenolde Tiara			
544	Prison Break In			
545	Dalaran Patrols			
546	Souvenirs of Death			
547	Humbert's Sword			
548	<NYI> <TXT> Bloodstone Pendant	35	20	
549	WANTED: Syndicate Personnel			
550	Battle of Hillsbrad			
551	The Ensorcelled Parchment			
552	Helcular's Revenge			
553	Helcular's Revenge			
554	Stormpike's Deciphering			
555	Soothing Turtle Bisque			
556	Stone Tokens			
557	Bracers of Binding			
558	Jaina's Autograph			
559	Farren's Proof			
560	Farren's Proof			
561	Farren's Proof			
562	Stormwind Ho!			
563	Reassignment			
564	Costly Menace			
565	Bartolo's Yeti Fur Cloak			
566	WANTED: Baron Vardus			
567	Dangerous!			
568	The Defense of Grom'gol			
569	The Defense of Grom'gol			
570	Mok'thardin's Enchantment			
571	Mok'thardin's Enchantment			
572	Mok'thardin's Enchantment			
573	Mok'thardin's Enchantment			
574	Special Forces			
575	Supply and Demand			
576	Keep An Eye Out			
577	Some Assembly Required			
578	The Stone of the Tides			
579	Stormwind Library			
580	Whiskey Slim's Lost Grog			
581	Hunt for Yenniku			
582	Headhunting			
583	Welcome to the Jungle			
584	Bloodscalp Clan Heads			
585	Speaking with Nezzliok			
586	Speaking with Gan'zulah			
587	Up to Snuff			
588	The Fate of Yenniku			
589	The Singing Crystals			
590	A Rogue's Deal			
591	The Mind's Eye			
592	Saving Yenniku			
593	Filling the Soul Gem			
594	Message in a Bottle			
595	The Bloodsail Buccaneers			
596	Bloody Bone Necklaces			
597	The Bloodsail Buccaneers			
598	Split Bone Necklace			
599	The Bloodsail Buccaneers			
600	Venture Company Mining			
601	Water Elementals			
602	Magical Analysis			
603	Ansirem's Key			
604	The Bloodsail Buccaneers			
605	Singing Blue Shards			
606	Scaring Shaky			
607	Return to MacKinley			
608	The Bloodsail Buccaneers			
609	Voodoo Dues			
610	"Pretty Boy" Duncan			
611	The Curse of the Tides			
613	Cracking Maury's Foot			
614	The Captain's Chest			
615	The Captain's Cutlass			
616	The Haunted Isle			
617	Akiris by the Bundle			
618	Facing Negolash			
619	Enticing Negolash			
620	The Monogrammed Sash			
621	Zanzil's Secret			
622	Return to Corporal Kaleb			
623	Akiris by the Bundle			
624	Cortello's Riddle			
625	Cortello's Riddle			
626	Cortello's Riddle			
627	Favor for Krazek			
628	Excelsior			
629	The Vile Reef			
630	Message in a Bottle			
631	The Thandol Span			
632	The Thandol Span			
633	The Thandol Span			
634	Plea to the Alliance			
635	Crystal in the Mountains			
636	Legends of the Earth			
637	Sully Balloo's Letter			
638	Trollbane			
639	Sigil of Strom			
640	The Broken Sigil			
641	Sigil of Thoradin			
642	The Princess Trapped			
643	Sigil of Arathor			
644	Sigil of Trollbane			
645	Trol'kalar			
646	Trol'kalar			
647	MacKreel's Moonshine			
648	Rescue OOX-17/TN!			
649	Ripple Recovery			
650	Ripple Recovery			
651	Stones of Binding			
652	Breaking the Keystone			
653	Myzrael's Allies			
654	Tanaris Field Sampling			
655	Hammerfall			
656	Summoning the Princess			
657	Hints of a New Plague?			
658	Hints of a New Plague?			
659	Hints of a New Plague?			
660	Hints of a New Plague?			
661	Hints of a New Plague?			
662	Deep Sea Salvage			
663	Land Ho!			
664	Drowned Sorrows			
665	Sunken Treasure			
666	Sunken Treasure			
667	Death From Below			
668	Sunken Treasure			
669	Sunken Treasure			
670	Sunken Treasure			
671	Foul Magics			
672	Raising Spirits			
673	Foul Magics			
674	Raising Spirits			
675	Raising Spirits			
676	The Hammer May Fall			
677	Call to Arms			
678	Call to Arms			
679	Call to Arms			
680	The Real Threat			
681	Northfold Manor			
682	Stromgarde Badges			
683	Sara Balloo's Plea			
684	WANTED: Marez Cowl			
685	WANTED: Otto and Falconcrest			
686	A King's Tribute			
687	Theldurin the Lost			
688	Myzrael's Allies			
689	A King's Tribute			
690	Malin's Request			
691	Worth Its Weight in Gold			
692	The Lost Fragments			
693	Wand over Fist			
694	Trelane's Defenses			
695	An Apprentice's Enchantment			
696	Attack on the Tower			
697	Malin's Request			
698	Lack of Surplus			
699	Lack of Surplus			
700	A King's Tribute			
701	Guile of the Raptor			
702	Guile of the Raptor			
703	Barbecued Buzzard Wings			
704	Agmond's Fate			
705	Pearl Diving			
706	Fiery Blaze Enchantments			
707	Ironband Wants You!			
708	The Black Box			
709	Solution to Doom			
710	Study of the Elements: Rock			
711	Study of the Elements: Rock			
712	Study of the Elements: Rock			
713	Coolant Heads Prevail			
714	Gyro... What?			
715	Liquid Stone			
716	Stone Is Better than Cloth			
717	Tremors of the Earth			
718	Mirages			
719	A Dwarf and His Tools			
720	A Sign of Hope			
721	A Sign of Hope			
722	Amulet of Secrets			
723	Prospect of Faith			
724	Prospect of Faith			
725	Passing Word of a Threat			
726	Passing Word of a Threat			
727	To Ironforge for Yagyin's Digest			
728	To the Undercity for Yagyin's Digest			
729	The Absent Minded Prospector			
730	Trouble In Darkshore?			
731	The Absent Minded Prospector			
732	Tremors of the Earth			
733	Scrounging			
734	This Is Going to Be Hard			
735	The Star, the Hand and the Heart			
736	The Star, the Hand and the Heart			
737	Forbidden Knowledge			
738	Find Agmond			
739	Murdaloc			
741	The Absent Minded Prospector			
742	The Ashenvale Hunt			
743	Dangers of the Windfury			
744	Preparation for Ceremony			
745	Sharing the Land			
746	Dwarven Digging			
747	The Hunt Begins			
748	Poison Water			
749	The Ravaged Caravan			
750	The Hunt Continues			
751	The Ravaged Caravan			
752	A Humble Task			
753	A Humble Task			
754	Winterhoof Cleansing			
755	Rites of the Earthmother			
756	Thunderhorn Totem			
757	Rite of Strength			
758	Thunderhorn Cleansing			
759	Wildmane Totem			
760	Wildmane Cleansing			
761	Swoop Hunting			
762	An Ambassador of Evil			
763	Rites of the Earthmother			
764	The Venture Co.			
765	Supervisor Fizsprocket			
766	Mazzranache			
767	Rite of Vision			
768	Gathering Leather			
769	Kodo Hide Bag			
770	The Demon Scarred Cloak			
771	Rite of Vision			
772	Rite of Vision			
773	Rite of Wisdom			
774	<UNUSED>			
775	Journey into Thunder Bluff			
776	Rites of the Earthmother			
777	This Is Going to Be Hard			
778	This Is Going to Be Hard			
779	Seal of the Earth			
780	The Battleboars			
781	Attack on Camp Narache			
782	Broken Alliances			
783	A Threat Within			
784	Vanquish the Betrayers			
785	A Strategic Alliance			
786	Thwarting Kolkar Aggression			
787	The New Horde			
788	Cutting Teeth			
789	Sting of the Scorpid			
790	Sarkoth			
791	Carry Your Weight			
792	Vile Familiars			
793	Broken Alliances			
794	Burning Blade Medallion			
795	Seal of the Earth			
796	<UNUSED>			
797	<UNUSED>			
798	<UNUSED>			
799	<UNUSED>			
800	<UNUSED>	1	1	
801	<UNUSED>	1	1	
802	<UNUSED>			
803	<UNUSED>			
804	Sarkoth			
805	Report to Sen'jin Village			
806	Dark Storms			
808	Minshina's Skull			
809	Ak'Zeloth			
810	<UNUSED>			
811	<UNUSED>			
812	Need for a Cure			
813	Finding the Antidote			
814	<UNUSED>			
815	Break a Few Eggs			
816	Lost But Not Forgotten			
817	Practical Prey			
818	A Solvent Spirit			
819	Chen's Empty Keg			
821	Chen's Empty Keg			
822	Chen's Empty Keg			
823	Report to Orgnil			
824	Je'neu of the Earthen Ring			
825	From The Wreckage....			
826	Zalazane			
827	Skull Rock			
828	Margoz			
829	Neeru Fireblade			
830	The Admiral's Orders			
831	The Admiral's Orders			
832	Burning Shadows			
833	A Sacred Burial			
834	Winds in the Desert			
835	Securing the Lines			
836	Rescue OOX-09/HL!			
837	Encroachment			
838	Scholomance			
839	<UNUSED>	1	1	
840	Conscript of the Horde			
841	Another Power Source?			
842	Crossroads Conscription			
843	Gann's Reclamation			
844	Plainstrider Menace			
845	The Zhevra			
846	Revenge of Gann			
847	Guile of the Raptor			
848	Fungal Spores			
849	Revenge of Gann			
850	Kolkar Leaders			
851	Verog the Dervish			
852	Hezrul Bloodmark			
853	Apothecary Zamah			
854	Journey to the Crossroads			
855	Centaur Bracers			
856	<UNUSED>	12	9	
857	The Tear of the Moons			
858	Ignition			
860	Sergra Darkthorn			
861	The Hunter's Way			
862	Dig Rat Stew	23	15	
863	The Escape			
864	Return to Apothecary Zinge			
865	Raptor Horns			
866	Root Samples	16	9	
867	Harpy Raiders			
868	Egg Hunt			
869	Raptor Thieves			
870	The Forgotten Pools			
871	Disrupt the Attacks			
872	The Disruption Ends			
873	Isha Awak			
874	Mahren Skyseer			
875	Harpy Lieutenants			
876	Serena Bloodfeather			
877	The Stagnant Oasis			
878	Tribes at War			
879	Betrayal from Within			
880	Altered Beings			
881	Echeyakee			
882	Ishamuhale			
883	Lakota'mani			
884	Owatanka			
885	Washte Pawne			
886	The Barrens Oases			
887	Southsea Freebooters			
888	Stolen Booty			
889	Spirit of the Wind			
890	The Missing Shipment			
891	The Guns of Northwatch			
892	The Missing Shipment			
893	Weapons of Choice			
894	Samophlange			
895	WANTED: Baron Longshore			
896	Miner's Fortune			
897	The Harvester			
898	Free From the Hold			
899	Consumed by Hatred			
900	Samophlange			
901	Samophlange			
902	Samophlange			
903	Prowlers of the Barrens			
904	<UNUSED>			
905	The Angry Scytheclaws			
906	Betrayal from Within			
907	Enraged Thunder Lizards			
908	Amongst the Ruins			
909	Baron Aquanis			
910	Down at the Docks			
911	Gateway to the Frontier			
912	Stonesplinter Trogg Disguise			
913	Cry of the Thunderhawk			
914	Leaders of the Fang			
915	You Scream, I Scream...			
916	Webwood Venom			
917	Webwood Egg			
918	Timberling Seeds			
919	Timberling Sprouts			
920	Tenaron's Summons			
921	Crown of the Earth			
922	Rellian Greenspyre			
923	Tumors			
924	The Demon Seed			
925	Cairne's Hoofprint			
926	Flawed Power Stone			
927	The Moss-twined Heart			
928	Crown of the Earth			
929	Crown of the Earth			
930	The Glowing Fruit			
931	The Shimmering Frond			
932	Twisted Hatred			
933	Crown of the Earth			
934	Crown of the Earth			
935	Crown of the Earth			
936	Assisting Arch Druid Runetotem			
937	The Enchanted Glade			
938	Mist			
939	Flute of Xavaric			
940	Teldrassil			
941	Planting the Heart			
942	The Absent Minded Prospector			
943	The Absent Minded Prospector			
944	The Master's Glaive			
945	Therylune's Escape			
946	<UNUSED>	0	0	
947	Cave Mushrooms			
948	Onu			
949	The Twilight Camp			
950	Return to Onu			
951	Mathystra Relics			
952	Grove of the Ancients			
953	The Fall of Ameth'Aran			
954	Bashal'Aran			
955	Bashal'Aran			
956	Bashal'Aran			
957	Bashal'Aran			
958	Tools of the Highborne			
959	Trouble at the Docks			
960	Onu is Meditating			
961	Onu is Meditating			
962	Serpentbloom			
963	For Love Eternal			
964	Skeletal Fragments			
965	The Tower of Althalaxx			
966	The Tower of Althalaxx			
967	The Tower of Althalaxx			
968	The Powers Below			
969	Luck Be With You			
970	The Tower of Althalaxx			
971	Knowledge in the Deeps			
972	Water Sapta	20	20	
973	The Tower of Althalaxx			
974	Finding the Source			
975	Cache of Mau'ari			
976	Supplies to Auberdine			
977	Are We There, Yeti?			
978	Moontouched Wildkin			
979	Find Ranshalla			
980	The New Springs			
981	The Tower of Althalaxx			
982	Deep Ocean, Vast Sea			
983	Buzzbox 827			
984	How Big a Threat?			
985	How Big a Threat?			
986	A Lost Master			
987	<UNUSED>			
990	Trek to Ashenvale			
991	Raene's Cleansing			
992	Gadgetzan Water Survey			
993	A Lost Master			
994	Escape Through Force			
995	Escape Through Stealth			
996	Corrupted Windblossom			
997	Denalan's Earth			
998	Corrupted Windblossom			
999	When Dreams Turn to Nightmares			
1000	The New Frontier			
1001	Buzzbox 411			
1002	Buzzbox 323			
1003	Buzzbox 525			
1004	The New Frontier			
1005	What Lurks Beyond			
1006	What Lies Beyond			
1007	The Ancient Statuette			
1008	The Zoram Strand			
1009	Ruuzel			
1010	Bathran's Hair			
1011	Forsaken Diseases			
1012	Insane Druids			
1013	The Book of Ur			
1014	Arugal Must Die			
1015	The New Frontier			
1016	Elemental Bracers			
1017	Mage Summoner			
1018	The New Frontier			
1019	The New Frontier			
1020	Orendil's Cure			
1021	Vile Satyr! Dryads in Danger!			
1022	The Howling Vale			
1023	Raene's Cleansing			
1024	Raene's Cleansing			
1025	An Aggressive Defense			
1026	Raene's Cleansing			
1027	Raene's Cleansing			
1028	Raene's Cleansing			
1029	Raene's Cleansing			
1030	Raene's Cleansing			
1031	The Branch of Cenarius			
1032	Satyr Slaying!			
1033	Elune's Tear			
1034	The Ruins of Stardust			
1035	Fallen Sky Lake			
1036	Avast Ye, Scallywag			
1037	Velinde Starsong			
1038	Velinde's Effects			
1039	The Barrens Port			
1040	Passage to Booty Bay			
1041	The Caravan Road			
1042	The Carevin Family			
1043	The Scythe of Elune			
1044	Answered Questions			
1045	Raene's Cleansing			
1046	Raene's Cleansing			
1047	The New Frontier			
1048	Into The Scarlet Monastery			
1049	Compendium of the Fallen			
1050	Mythology of the Titans			
1051	Vorrel's Revenge			
1052	Down the Scarlet Path			
1053	In the Name of the Light			
1054	Culling the Threat			
1055	Raene's Cleansing			
1056	Journey to Stonetalon Peak			
1057	Reclaiming the Charred Vale			
1058	Jin'Zil's Forest Magic			
1059	Reclaiming the Charred Vale			
1060	Letter to Jin'Zil			
1061	The Spirits of Stonetalon			
1062	Goblin Invaders			
1063	The Elder Crone			
1064	Forsaken Aid			
1065	Journey to Tarren Mill			
1066	Blood of Innocents			
1067	Return to Thunder Bluff			
1068	Shredding Machines			
1069	Deepmoss Spider Eggs			
1070	On Guard in Stonetalon			
1071	A Gnome's Respite			
1072	An Old Colleague			
1073	Ineptitude + Chemicals = Fun			
1074	Ineptitude + Chemicals = Fun			
1075	A Scroll from Mauren			
1076	Devils in Westfall			
1077	Special Delivery for Gaxim			
1078	Retrieval for Mauren			
1079	Covert Ops - Alpha			
1080	Covert Ops - Beta			
1081	Reception from Tyrande			
1082	Update for Sentinel Thenysil			
1083	Enraged Spirits			
1084	Wounded Ancients			
1085	On Guard in Stonetalon			
1086	The Flying Machine Airport			
1087	Cenarius' Legacy			
1088	Ordanus			
1089	The Den			
1090	Gerenzo's Orders			
1091	Kaela's Update			
1092	Gerenzo's Orders			
1093	Super Reaper 6000			
1094	Further Instructions			
1095	Further Instructions			
1096	Gerenzo Wrenchwhistle			
1097	Elmore's Task			
1098	Deathstalkers in Shadowfang			
1099	Goblins Win!			
1100	Lonebrow's Journal			
1101	The Crone of the Kraul			
1102	A Vengeful Fate			
1103	Call of Water	23	20	
1104	Salt Flat Venom			
1105	Hardened Shells			
1106	Martek the Exiled			
1107	Encrusted Tail Fins			
1108	Indurium			
1109	Going, Going, Guano!			
1110	Rocket Car Parts			
1111	Wharfmaster Dizzywig			
1112	Parts for Kravel			
1113	Hearts of Zeal			
1114	Delivery to the Gnomes			
1115	The Rumormonger			
1116	Dream Dust in the Swamp			
1117	Rumors for Kravel			
1118	Back to Booty Bay			
1119	Zanzil's Mixture and a Fool's Stout			
1120	Get the Gnomes Drunk			
1121	Get the Goblins Drunk			
1122	Report Back to Fizzlebub			
1123	Rabine Saturna			
1124	Wasteland			
1125	The Spirits of Southwind			
1126	Hive in the Tower			
1127	Fool's Stout			
1130	Melor Sends Word			
1131	Steelsnap			
1132	Fiora Longears			
1133	Journey to Astranaar			
1134	Pridewings of Stonetalon			
1135	Highperch Venom			
1136	Frostmaw			
1137	News for Fizzle			
1138	Fruit of the Sea			
1139	The Lost Tablets of Will			
1140	The Tower of Althalaxx			
1141	The Family and the Fishing Pole			
1142	Mortality Wanes			
1143	The Tower of Althalaxx			
1144	Willix the Importer			
1145	The Swarm Grows			
1146	The Swarm Grows			
1147	The Swarm Grows			
1148	Parts of the Swarm			
1149	Test of Faith			
1150	Test of Endurance			
1151	Test of Strength			
1152	Test of Lore			
1153	A New Ore Sample			
1154	Test of Lore			
1155	<NYI> <TXT> bug crystal side quest			
1156	<NYI> <TXT> speak to alchemist pestlezugg			
1157	<NYI> <TXT> pestlezugg needs items			
1158	<NYI> <TXT> speak to rabine saturna			
1159	Test of Lore			
1160	Test of Lore			
1161	<NYI> <TXT> gossip shade of ambermoon			
1162	<NYI> <TXT> speak to hamuul runetotem			
1163	<NYI> <TXT> speak to tyrande whisperwind			
1164	To Steal From Thieves			
1166	Overlord Mok'Morokk's Concern			
1167	The Tower of Althalaxx			
1168	Army of the Black Dragon			
1169	Identifying the Brood			
1170	The Brood of Onyxia			
1171	The Brood of Onyxia			
1172	The Brood of Onyxia			
1173	Challenge Overlord Mok'Morokk			
1174	Gnomes Win!			
1175	A Bump in the Road			
1176	Load Lightening			
1177	Hungry!			
1178	Goblin Sponsorship			
1179	The Brassbolts Brothers			
1180	Goblin Sponsorship			
1181	Goblin Sponsorship			
1182	Goblin Sponsorship			
1183	Goblin Sponsorship			
1184	Parts of the Swarm			
1185	Under the Chitin Was...			
1186	The Eighteenth Pilot			
1187	Razzeric's Tweaking			
1188	Safety First			
1189	Safety First			
1190	Keeping Pace			
1191	Zamek's Distraction			
1192	Indurium Ore			
1193	A Broken Trap			
1194	Rizzle's Schematics			
1195	The Sacred Flame			
1196	The Sacred Flame			
1197	The Sacred Flame			
1198	In Search of Thaelrid			
1199	Twilight Falls			
1200	Blackfathom Villainy			
1201	Theramore Spies			
1202	The Theramore Docks			
1203	Jarl Needs a Blade			
1204	Mudrock Soup and Bugs			
1205	Deadmire			
1206	Jarl Needs Eyes			
1218	Soothing Spices			
1219	The Orc Report			
1220	Captain Vimes			
1221	Blueleaf Tubers			
1222	Stinky's Escape			
1238	The Lost Report			
1239	The Severed Head			
1240	The Troll Witchdoctor			
1241	The Missing Diplomat			
1242	The Missing Diplomat			
1243	The Missing Diplomat			
1244	The Missing Diplomat			
1245	The Missing Diplomat			
1246	The Missing Diplomat			
1247	The Missing Diplomat			
1248	The Missing Diplomat			
1249	The Missing Diplomat			
1250	The Missing Diplomat			
1251	The Black Shield			
1252	Lieutenant Paval Reethe			
1253	The Black Shield			
1258	... and Bugs			
1259	Lieutenant Paval Reethe			
1260	Morgan Stern			
1261	Marg Speaks			
1262	Report to Zor			
1263	The Burning Inn <CHANGE TO GOSSIP>			
1264	The Missing Diplomat			
1265	The Missing Diplomat			
1266	The Missing Diplomat			
1267	The Missing Diplomat			
1268	Suspicious Hoofprints			
1269	Lieutenant Paval Reethe			
1270	Stinky's Escape			
1271	Feast at the Blue Recluse			
1273	Questioning Reethe			
1274	The Missing Diplomat			
1275	Researching the Corruption			
1276	The Black Shield			
1277	<nyi> <TXT> The Centaur Hoofprints			
1278	<nyi> <TXT> The Grim Totem Clan	45	30	
1279	<nyi> <TXT>The Centaur Hoofprints	0	0	
1280	<nyi> <TXT>The Centaur Hoofprints			
1281	Jim's Song <CHANGE TO GOSSIP>			
1282	They Call Him Smiling Jim			
1283	Fire at the Shady Rest <CHANGE TO GOSSIP>			
1284	Suspicious Hoofprints			
1285	Daelin's Men			
1286	The Deserters			
1287	The Deserters			
1288	Vimes's Report			
1289	Vimes's Report			
1291	<nyi> <TXT> Centaur Hoofprints	0	0	
1293	<nyi> <TXT> Centaur Hoofprints			
1294	<nyi> <TXT>Centaur Sympathies			
1295	<nyi> <TXT> Course of Action			
1296	<nyi> <TXT> Course of Action			
1297	<nyi> <TXT> Course of Action			
1298	<nyi> <TXT> Thrall's Dirty Work	0	0	
1299	<nyi> <TXT> Thrall's Dirty Work	0	0	
1300	<nyi> <TXT> Lorn Grim Totem	0	0	
1301	James Hyal			
1302	James Hyal			
1318	Unfinished Gordok Business			
1319	The Black Shield			
1320	The Black Shield			
1321	The Black Shield			
1322	The Black Shield			
1323	The Black Shield			
1324	The Missing Diplomat			
1338	Stormpike's Order			
1339	Mountaineer Stormpike's Task			
1358	Sample for Helbrim			
1359	Zinge's Delivery			
1360	Reclaimed Treasures			
1361	Regthar Deathgate			
1362	The Kolkar of Desolace			
1363	Mazen's Behest			
1364	Mazen's Behest			
1365	Khan Dez'hepah			
1366	Centaur Bounty			
1367	Magram Alliance			
1368	Gelkis Alliance			
1369	Broken Tears			
1370	Stealing Supplies			
1371	Gizmo for Warug			
1372	Nothing But The Truth			
1373	Ongeku			
1374	Khan Jehn			
1375	Khan Shaka			
1380	Khan Hratha			
1381	Khan Hratha			
1382	Strange Alliance			
1383	Nothing But The Truth			
1384	Raid on the Kolkar			
1385	Brutal Politics			
1386	Assault on the Kolkar			
1387	Centaur Bounty			
1388	Nothing But The Truth			
1389	Draenethyst Crystals			
1390	Oops, We Killed Them Again.			
1391	Nothing But The Truth			
1392	Noboru the Cudgel			
1393	Galen's Escape			
1394	Final Passage			
1395	Supplies for Nethergarde			
1396	Encroaching Wildlife			
1398	Driftwood			
1418	Neeka Bloodscar			
1419	Coyote Thieves			
1420	Report to Helgrum			
1421	The Lost Caravan			
1422	Threat From the Sea			
1423	The Lost Supplies			
1424	Pool of Tears			
1425	Deliver the Shipment			
1426	Threat From the Sea			
1427	Threat From the Sea			
1428	Continued Threat			
1429	The Atal'ai Exile			
1430	Fresh Meat			
1431	Alliance Relations			
1432	Alliance Relations			
1433	Alliance Relations			
1434	Befouled by Satyr			
1435	The Burning of Spirits			
1436	Alliance Relations			
1437	Vahlarriel's Search			
1438	Vahlarriel's Search			
1439	Search for Tyranis			
1440	Return to Vahlarriel			
1441	<UNUSED>			
1442	Seeking the Kor Gem	22	20	
1444	Return to Fel'Zerul			
1445	The Temple of Atal'Hakkar			
1446	Jammal'an the Prophet			
1447	The Missing Diplomat			
1448	In Search of The Temple			
1449	To The Hinterlands			
1450	Gryphon Master Talonaxe			
1451	Rhapsody Shindigger			
1452	Rhapsody's Kalimdor Kocktail			
1453	Reclaimers' Business in Desolace			
1454	The Karnitol Shipwreck			
1455	The Karnitol Shipwreck			
1456	The Karnitol Shipwreck			
1457	The Karnitol Shipwreck			
1458	Reagents for Reclaimers Inc.			
1459	Reagents for Reclaimers Inc.			
1460	<UNUSED>			
1461	<UNUSED>			
1462	Earth Sapta	4	4	
1463	Earth Sapta	4	4	
1464	Fire Sapta	13	10	
1465	Vahlarriel's Search			
1466	Reagents for Reclaimers Inc.			
1467	Reagents for Reclaimers Inc.			
1468	Children's Week	60	10	
1469	Rhapsody's Tale			
1470	Piercing the Veil	3	1	
1471	The Binding	10	10	
1472	Devourer of Souls	20	20	
1473	Creature of the Void	10	10	
1474	The Binding	20	20	
1475	Into The Temple of Atal'Hakkar			
1476	Hearts of the Pure	20	20	
1477	Vital Supplies			
1478	Halgar's Summons	10	10	
1479	The Bough of the Eternals			
1480	The Corrupter			
1481	The Corrupter			
1482	The Corrupter			
1483	Ziz Fizziks			
1484	The Corrupter			
1485	Vile Familiars	4	1	
1486	Deviate Hides			
1487	Deviate Eradication			
1488	The Corrupter			
1489	Hamuul Runetotem			
1490	Nara Wildmane			
1491	Smart Drinks			
1492	Wharfmaster Dizzywig			
1498	Path of Defense	10	10	
1499	Vile Familiars	4	1	
1500	Waking Naralex			
1501	Creature of the Void	11	10	
1502	Thun'grim Firegaze	10	10	
1503	Forged Steel	10	10	
1504	The Binding	11	10	
1505	Veteran Uzzek	10	10	
1506	Gan'rul's Summons	10	10	
1507	Devourer of Souls	20	20	
1508	Blind Cazul	20	20	
1509	News of Dogran	20	20	
1510	News of Dogran	20	20	
1511	Ken'zigla's Draught	20	20	
1512	Love's Gift	20	20	
1513	The Binding	20	20	
1514	Corrupted Windblossom			
1515	Dogran's Captivity	20	20	
1516	Call of Earth	4	4	
1517	Call of Earth	4	4	
1518	Call of Earth	4	4	
1519	Call of Earth	4	4	
1520	Call of Earth	4	4	
1521	Call of Earth	4	4	
1522	Call of Fire	10	10	
1523	Call of Fire	10	10	
1524	Call of Fire	11	10	
1525	Call of Fire	12	10	
1526	Call of Fire	13	10	
1527	Call of Fire	13	10	
1528	Call of Water	20	20	
1529	Call of Water	20	20	
1530	Call of Water	22	20	
1531	Call of Air	30	30	
1532	Call of Air	30	30	
1534	Call of Water	23	20	
1535	Call of Water	22	20	
1536	Call of Water	22	20	
1558	The Stonewrought Dam			
1559	Flash Bomb Recipe	37	30	
1560	Tooga's Quest			
1578	Supplying the Front	12	1	
1579	Gaffer Jacks	12	10	
1580	Electropellers	12	10	
1581	Elixirs for the Bladeleafs	8	4	
1582	Moonglow Vest	18	8	
1598	The Stolen Tome	4	1	
1599	Beginnings	4	1	
1618	Gearing Redridge	16	1	
1638	A Warrior's Training	10	10	
1639	Bartleby the Drunk	10	10	
1640	Beat Bartleby	10	10	
1641	The Tome of Divinity	12	12	
1642	The Tome of Divinity	12	12	
1643	The Tome of Divinity	12	12	
1644	The Tome of Divinity	13	12	
1645	The Tome of Divinity	12	12	
1646	The Tome of Divinity	12	12	
1647	The Tome of Divinity	12	12	
1648	The Tome of Divinity	13	12	
1649	The Tome of Valor	20	20	
1650	The Tome of Valor	23	20	
1651	The Tome of Valor	25	20	
1652	The Tome of Valor	25	20	
1653	The Test of Righteousness	21	20	
1654	The Test of Righteousness	22	20	
1655	Bailor's Ore Shipment	22	20	
1656	A Task Unfinished			
1657	Stinking Up Southshore	60	25	
1658	Crashing the Wickerman Festival	60	25	
1659	<UNUSED>	30	30	
1660	<UNUSED>	30	30	
1661	The Tome of Nobility	40	40	
1665	Bartleby's Mug	10	10	
1666	Marshal Haggard	10	10	
1667	Dead-tooth Jack	10	10	
1678	Vejrek	11	10	
1679	Muren Stormpike	10	10	
1680	Tormus Deepforge	11	10	
1681	Ironband's Compound	11	10	
1682	Grey Iron Weapons	10	10	
1683	Vorlus Vilehoof	10	10	
1684	Elanaria	10	10	
1685	Gakin's Summons	10	10	
1686	The Shade of Elura	10	10	
1687	Spooky Lighthouse			
1688	Surena Caledon	10	10	
1689	The Binding	10	10	
1690	Wastewander Justice			
1691	More Wastewander Justice			
1692	Smith Mathiel	10	10	
1693	Weapons of Elunite	10	10	
1698	Yorus Barleybrew	20	20	
1699	The Rethban Gauntlet	22	20	
1700	Grimand Elmore	28	20	
1701	Fire Hardened Mail	28	20	
1702	The Shieldsmith	22	20	
1703	Mathiel	28	20	
1704	Klockmort Spannerspan	28	20	
1705	Burning Blood	28	20	
1706	Grimand's Armor	30	20	
1707	Water Pouch Bounty			
1708	Iron Coral	29	20	
1709	Klockmort's Creation	30	20	
1710	Sunscorched Shells	30	20	
1711	Mathiel's Armor	30	20	
1712	Cyclonian	40	30	
1713	The Summoning	40	30	
1714	Essence of the Exile	37	30	
1715	The Slaughtered Lamb	10	10	
1716	Devourer of Souls	20	20	
1717	Gakin's Summons	20	20	
1718	The Islander	30	30	
1719	The Affray	30	30	
1738	Heartswood	20	20	
1739	The Binding	20	20	
1740	The Orb of Soran'ruk	25	20	
1758	Tome of the Cabal	30	30	
1778	The Tome of Divinity	13	12	
1779	The Tome of Divinity	13	12	
1780	The Tome of Divinity	13	12	
1781	The Tome of Divinity	13	12	
1782	Furen's Armor	28	20	
1783	The Tome of Divinity	13	12	
1784	The Tome of Divinity	13	12	
1785	The Tome of Divinity	13	12	
1786	The Tome of Divinity	13	12	
1787	The Tome of Divinity	13	12	
1788	The Tome of Divinity	13	12	
1789	The Symbol of Life	12	12	
1790	The Symbol of Life	12	12	
1791	The Windwatcher	30	30	
1792	Whirlwind Weapon	40	30	
1793	The Tome of Valor	20	20	
1794	The Tome of Valor	20	20	
1795	The Binding	30	30	
1796	Components for the Enchanted Gold Bloodrobe	31	31	
1798	Seeking Strahad	30	30	
1799	Fragments of the Orb of Orahil	40	35	
1800	Lordaeron Throne Room			
1801	Tome of the Cabal	30	30	
1802	Tome of the Cabal	30	30	
1803	Tome of the Cabal	30	30	
1804	Tome of the Cabal	30	30	
1805	Tome of the Cabal	30	30	
1806	The Test of Righteousness	22	20	
1818	Speak with Dillinger	10	10	
1819	Ulag the Cleaver	10	10	
1820	Speak with Coleman	10	10	
1821	Agamand Heirlooms	11	10	
1822	Heirloom Weapon	11	10	
1823	Speak with Ruga	20	20	
1824	Trial at the Field of Giants	20	20	
1825	Speak with Thun'grim	20	20	
1838	Brutal Armor	30	20	
1839	Ula'elek and the Brutal Gauntlets	30	20	
1840	Orm Stonehoof and the Brutal Helm	30	20	
1841	Velora Nitely and the Brutal Legguards	30	20	
1842	Satyr Hooves	30	20	
1843	Brutal Gauntlets	30	20	
1844	Chimaeric Horn	30	20	
1845	Brutal Helm	30	20	
1846	Dragonmaw Shinbones	30	20	
1847	Brutal Legguards	30	20	
1848	Brutal Hauberk	30	20	
1858	The Shattered Hand	13	10	
1859	Therzok	10	10	
1860	Speak with Jennea	10	10	
1861	Mirror Lake	10	10	
1878	Water Pouch Bounty			
1879	Speak with Bink	10	10	
1880	Mage-tastic Gizmonitor	10	10	
1881	Speak with Anastasia	10	10	
1882	The Balnir Farmstead	10	10	
1883	Speak with Un'thuwa	10	10	
1884	Ju-Ju Heaps	10	10	
1885	Mennet Carkad	10	10	
1886	The Deathstalkers	13	10	
1898	The Deathstalkers	13	10	
1899	The Deathstalkers	13	10	
1918	The Befouled Element			
1919	Report to Jennea	15	15	
1920	Investigate the Blue Recluse	16	15	
1921	Gathering Materials	15	15	
1938	Ur's Treatise on Shadow Magic	28	26	
1939	High Sorcerer Andromath	26	26	
1940	Pristine Spider Silk	26	26	
1941	Manaweave Robe	15	15	
1942	Astral Knot Garment	26	26	
1943	Speak with Deino	26	26	
1944	Waters of Xavian	26	26	
1945	Laughing Sisters	26	26	
1946	Nether-lace Garment	26	26	
1947	Journey to the Marsh	38	30	
1948	Items of Power	40	30	
1949	Hidden Secrets	38	30	
1950	Get the Scoop	30	30	
1951	Rituals of Power	40	30	
1952	Mage's Wand	40	30	
1953	Return to the Marsh	40	35	
1954	The Infernal Orb	40	35	
1955	The Exorcism	40	35	
1956	Power in Uldaman	40	35	
1957	Mana Surges	40	35	
1958	Celestial Power	40	35	
1959	Report to Anastasia	15	15	
1960	Investigate the Alchemist Shop	16	15	
1961	Gathering Materials	15	15	
1962	Spellfire Robes	15	15	
1963	The Shattered Hand	13	10	
1978	The Deathstalkers	13	10	
1998	Fenwick Thatros	16	16	
1999	Tools of the Trade	20	16	
2038	Bingles' Missing Supplies			
2039	Find Bingles			
2040	Underground Assault			
2041	Speak with Shoni			
2058	<UNUSED>	1	1	
2078	Gyromast's Revenge			
2098	Gyromast's Retrieval			
2118	Plagued Lands			
2138	Cleansing of the Infected			
2139	Tharnariun's Hope			
2158	Rest and Relaxation			
2159	Dolanaar Delivery			
2160	Supplies to Tannok			
2161	A Peon's Burden			
2178	Easy Strider Living	12	9	
2198	The Shattered Necklace			
2199	Lore for a Price			
2200	Back to Uldaman			
2201	Find the Gems			
2202	Uldaman Reagent Run			
2203	Badlands Reagent Run II			
2204	Restoring the Necklace			
2205	Seek out SI: 7	10	10	
2206	Snatch and Grab	10	10	
2218	Road to Salvation	10	10	
2238	Simple Subterfugin'	10	10	
2239	Onin's Report	10	10	
2240	The Hidden Chamber			
2241	The Apple Falls	10	10	
2242	Destiny Calls	10	10	
2258	Badlands Reagent Run			
2259	Erion Shadewhisper	16	16	
2260	Erion's Behest	16	16	
2278	The Platinum Discs			
2279	The Platinum Discs			
2280	The Platinum Discs			
2281	Redridge Rendezvous	16	16	
2282	Alther's Mill	20	16	
2283	Necklace Recovery			
2284	Necklace Recovery, Take 2			
2298	Kingly Shakedown	16	16	
2299	To Hulfdan!	16	16	
2300	SI:7	16	16	
2318	Translating the Journal			
2338	Translating the Journal			
2339	Find the Gems and Power Source			
2340	Deliver the Gems			
2341	Necklace Recovery, Take 3			
2342	Reclaimed Treasures			
2359	Klaven's Tower	24	20	
2360	Mathias and the Defias	20	20	
2361	Restoring the Necklace			
2378	Find the Shattered Hand	16	16	
2379	Zando'zan	16	16	
2380	To Orgrimmar!	16	16	
2381	Plundering the Plunderers	18	16	
2382	Wrenix of Ratchet	16	16	
2383	Simple Parchment	1	1	
2398	The Lost Dwarves			
2399	The Sprouted Fronds			
2418	Power Stones			
2438	The Emerald Dreamcatcher			
2439	The Platinum Discs			
2440	The Platinum Discs			
2458	Deep Cover	20	20	
2459	Ferocitas the Dream Eater			
2460	The Shattered Salute	20	20	
2478	Mission: Possible But Not Probable	24	20	
2479	Hinott's Assistance	26	20	
2480	Hinott's Assistance	20	20	
2498	Return to Denalan			
2499	Oakenscowl			
2500	Badlands Reagent Run			
2501	Badlands Reagent Run II			
2518	Tears of the Moon			
2519	The Temple of the Moon			
2520	Sathrah's Sacrifice			
2521	To Serve Kum'isha			
2522	Kum'isha's Endeavors			
2523	Corrupted Songflower			
2541	The Sleeping Druid			
2561	Druid of the Claw			
2581	Snickerfang Jowls			
2582	Rage of Ages			
2583	A Boar's Vitality			
2584	Spirit of the Boar			
2585	The Decisive Striker			
2586	Salt of the Scorpok			
2601	The Basilisk's Bite			
2602	Infallible Mind			
2603	Vulture's Vigor			
2604	Spiritual Domination			
2605	The Thirsty Goblin			
2606	In Good Taste			
2607	The Touch of Zanzil	20	20	
2608	The Touch of Zanzil	20	20	
2609	The Touch of Zanzil	20	20	
2621	The Disgraced One			
2622	The Missing Orders			
2623	The Swamp Talker			
2641	Sprinkle's Secret Ingredient			
2661	Delivery for Marin			
2662	Noggenfogger Elixir			
2681	The Stones That Bind Us			
2701	Heroes of Old			
2702	Heroes of Old			
2721	Kirith			
2741	The Super Egg-O-Matic			
2742	Rin'ji is Trapped!			
2743	The Cover of Darkness			
2744	The Demon Hunter			
2745	Infiltrating the Castle			
2746	Items of Some Consequence			
2747	An Extraordinary Egg			
2748	A Fine Egg			
2749	An Ordinary Egg			
2750	A Bad Egg			
2751	Barbaric Battlements	32	32	
2752	On Iron Pauldrons	32	32	
2753	Trampled Under Foot	36	32	
2754	Horns of Frenzy	36	32	
2755	Joys of Omosh	36	32	
2756	The Old Ways	40	40	
2757	Booty Bay or Bust!	40	40	
2758	The Origins of Smithing	40	40	
2759	In Search of Galvan	40	40	
2760	The Mithril Order	40	40	
2761	Smelt On, Smelt Off	45	40	
2762	The Great Silver Deceiver	45	40	
2763	The Art of the Imbue	45	40	
2764	Galvan's Finest Pupil	45	40	
2765	Expert Blacksmith!	45	40	
2766	Find OOX-22/FE!			
2767	Rescue OOX-22/FE!			
2768	Divino-matic Rod			
2769	The Brassbolts Brothers			
2770	Gahz'rilla			
2771	A Good Head On Your Shoulders			
2772	The World At Your Feet			
2773	The Mithril Kid			
2781	WANTED: Caliph Scorpidsting			
2782	Rin'ji's Secret			
2783	Petty Squabbles			
2784	Fall From Grace			
2801	A Tale of Sorrow			
2821	The Mark of Quality			
2822	The Mark of Quality			
2841	Rig Wars			
2842	Chief Engineer Scooty			
2843	Gnomer-gooooone!			
2844	The Giant Guardian			
2845	Wandering Shay			
2846	Tiara of the Deep			
2847	Wild Leather Armor	45	30	
2848	Wild Leather Shoulders	45	30	
2849	Wild Leather Vest	45	30	
2850	Wild Leather Helmet	45	30	
2851	Wild Leather Boots	45	30	
2852	Wild Leather Leggings	45	30	
2853	Master of the Wild Leather	45	30	
2854	Wild Leather Armor	45	30	
2855	Wild Leather Shoulders	45	30	
2856	Wild Leather Vest	45	30	
2857	Wild Leather Helmet	45	30	
2858	Wild Leather Boots	45	30	
2859	Wild Leather Leggings	45	30	
2860	Master of the Wild Leather	45	30	
2861	Tabetha's Task			
2862	War on the Woodpaw			
2863	Alpha Strike			
2864	Tran'rek			
2865	Scarab Shells			
2866	The Ruins of Solarsal			
2867	Return to Feathermoon Stronghold			
2868	<TXT> The Shriveled Heart			
2869	Against the Hatecrest			
2870	Against Lord Shalzaru			
2871	Delivering the Relic			
2872	Stoley's Debt			
2873	Stoley's Shipment			
2874	Deliver to MacKinley			
2875	WANTED: Andre Firebeard			
2876	Ship Schedules			
2877	Skulk Rock Clean-up			
2878	Corrupted Songflower			
2879	The Stave of Equinex			
2880	Troll Necklace Bounty			
2881	Troll Necklace Bounty			
2882	Cuergo's Gold	45	40	
2902	Woodpaw Investigation			
2903	The Battle Plans			
2904	A Fine Mess			
2922	Save Techbot's Brain!			
2923	Tinkmaster Overspark			
2924	Essential Artificials			
2925	Klockmort's Essentials			
2926	Gnogaine			
2927	The Day After			
2928	Gyrodrillmatic Excavationators			
2929	The Grand Betrayal			
2930	Data Rescue			
2931	Castpipe's Task			
2932	Grim Message			
2933	Venom Bottles			
2934	Undamaged Venom Sac			
2935	Consult Master Gadrin			
2936	The Spider God			
2937	Summoning Shadra			
2938	Venom to the Undercity			
2939	In Search of Knowledge			
2940	Feralas: A History			
2941	The Borrower			
2942	The Morrow Stone			
2943	Return to Troyas			
2944	The Super Snapper FX			
2945	Grime-Encrusted Ring			
2946	Seeing What Happens			
2947	Return of the Ring			
2948	Gnome Improvement			
2949	Return of the Ring			
2950	Nogg's Ring Redo			
2951	The Sparklematic 5200!			
2952	The Sparklematic 5200!			
2953	More Sparklematic Action			
2954	The Stone Watcher			
2962	The Only Cure is More Green Glow			
2963	Portents of Uldum			
2964	A Future Task			
2965	Portents of Uldum			
2966	Seeing What Happens			
2967	Return to Thunder Bluff			
2968	A Future Task			
2969	Freedom for All Creatures			
2970	Doling Justice			
2971	<UNUSED>			
2972	Doling Justice			
2973	A New Cloak's Sheen			
2974	A Grim Discovery			
2975	The Ogres of Feralas			
2976	A Grim Discovery			
2977	Return to Ironforge			
2978	The Gordunni Scroll			
2979	Dark Ceremony			
2980	The Ogres of Feralas			
2981	A Threat in Feralas			
2982	The High Wilderness			
2983	Call of Fire	10	10	
2984	Call of Fire	10	10	
2985	Call of Water	20	20	
2986	Call of Water	20	20	
2987	Gordunni Cobalt			
2988	Witherbark Cages			
2989	The Altar of Zul			
2990	Thadius Grimshade			
2991	Nekrum's Medallion			
2992	The Divination			
2993	Return to the Hinterlands			
2994	Saving Sharpbeak			
2995	Lines of Communication			
2996	Seeking Strahad	30	30	
2997	Tome of Divinity	12	12	
2998	Tome of Divinity	12	12	
2999	Tome of Divinity	12	12	
3000	Tome of Divinity	12	12	
3001	Seeking Strahad	30	30	
3002	The Gordunni Orb			
3022	Handle With Care			
3023	<UNUSED>	30	30	
3042	Troll Temper			
3062	Dark Heart			
3063	Vengeance on the Northspring			
3064	<NYI> <TXT> Pirate Hats			
3065	Simple Tablet	1	1	
3082	Etched Tablet	1	1	
3083	Encrypted Tablet	1	1	
3084	Rune-Inscribed Tablet	1	1	
3085	Hallowed Tablet	1	1	
3086	Glyphic Tablet	1	1	
3087	Etched Parchment	1	1	
3088	Encrypted Parchment	1	1	
3089	Rune-Inscribed Parchment	1	1	
3090	Tainted Parchment	1	1	
3091	Simple Note	1	1	
3092	Etched Note	1	1	
3093	Rune-Inscribed Note	1	1	
3094	Verdant Note	1	1	
3095	Simple Scroll	1	1	
3096	Encrypted Scroll	1	1	
3097	Hallowed Scroll	1	1	
3098	Glyphic Scroll	1	1	
3099	Tainted Scroll	1	1	
3100	Simple Letter	1	1	
3101	Consecrated Letter	1	1	
3102	Encrypted Letter	1	1	
3103	Hallowed Letter	1	1	
3104	Glyphic Letter	1	1	
3105	Tainted Letter	1	1	
3106	Simple Rune	1	1	
3107	Consecrated Rune	1	1	
3108	Etched Rune	1	1	
3109	Encrypted Rune	1	1	
3110	Hallowed Rune	1	1	
3111	Glyphic Rune			
3112	Simple Memorandum	1	1	
3113	Encrypted Memorandum	1	1	
3114	Glyphic Memorandum	1	1	
3115	Tainted Memorandum	1	1	
3116	Simple Sigil	1	1	
3117	Etched Sigil	1	1	
3118	Encrypted Sigil	1	1	
3119	Hallowed Sigil	1	1	
3120	Verdant Sigil	1	1	
3121	A Strange Request			
3122	Return to Witch Doctor Uzer'i			
3123	Testing the Vessel			
3124	Hippogryph Muisek			
3125	Faerie Dragon Muisek			
3126	Treant Muisek			
3127	Mountain Giant Muisek			
3128	Natural Materials			
3129	Weapons of Spirit			
3130	Against the Hatecrest			
3141	Loramus			
3161	Gahz'ridian			
3181	The Horn of the Beast			
3182	Proof of Deed			
3201	At Last!			
3221	Speak with Renferrel			
3241	<NYI> <TXT><redux> Dreadmist Peak	11	8	
3261	Jorn Skyseer			
3281	Stolen Silver			
3301	Mura Runetotem			
3321	Did You Lose This?			
3341	Bring the End			
3361	A Refugee's Quandary			
3362	Thistleshrub Valley			
3363	Corrupted Songflower			
3364	Scalding Mornbrew Delivery			
3365	Bring Back the Mug			
3366	The Glowing Shard			
3367	Suntara Stones			
3368	Suntara Stones			
3369	In Nightmares			
3370	In Nightmares			
3371	Dwarven Justice			
3372	Release Them			
3373	The Essence of Eranikus			
3374	The Essence of Eranikus			
3375	Replacement Phial			
3376	Break Sharptusk!			
3377	Prayer to Elune			
3378	Prayer to Elune			
3379	Shadoweaver	50	40	
3380	The Sunken Temple			
3381	A Meeting with the Master			
3382	A Crew Under Fire			
3383	<UNUSED>			
3384	<UNUSED>			
3385	The Undermarket	50	40	
3401	<UNUSED>			
3402	The Undermarket	50	40	
3403	<UNUSED>			
3404	<UNUSED>			
3405	<UNUSED>			
3421	Return Trip			
3422	<UNUSED>			
3423	<UNUSED>			
3424	<UNUSED>			
3425	<UNUSED>			
3441	Divine Retribution			
3442	The Flawless Flame			
3443	Forging the Shaft			
3444	The Stone Circle			
3445	The Sunken Temple			
3446	Into the Depths			
3447	Secret of the Circle			
3448	Passing the Burden			
3449	Arcane Runes			
3450	An Easy Pickup			
3451	Signal for Pickup			
3452	The Flame's Casing			
3453	The Torch of Retribution			
3454	The Torch of Retribution			
3461	Return to Tymor			
3462	Squire Maltrake			
3463	Set Them Ablaze!			
3481	Trinkets...			
3482	<NYI> <TXT> The Pocked Black Box			
3483	Signal for Pickup			
3501	Everything Counts In Large Amounts			
3502	One Draenei's Junk...			
3503	Meeting with the Master			
3504	Betrayed			
3505	Betrayed			
3506	Betrayed			
3507	Betrayed			
3508	Breaking the Ward			
3509	The Name of the Beast			
3510	The Name of the Beast			
3511	The Name of the Beast			
3512	In Eranikus' Own Words			
3513	The Runed Scroll			
3514	Horde Presence			
3515	<UNUSED>			
3516	<UNUSED>			
3517	Stealing Knowledge			
3518	Delivery to Magatha			
3519	A Friend in Need			
3520	Screecher Spirits			
3521	Iverron's Antidote			
3522	Iverron's Antidote			
3523	Scourge of the Downs			
3524	Washed Ashore			
3525	Extinguishing the Idol			
3526	Goblin Engineering	47	30	
3527	The Prophecy of Mosh'aru			
3528	The God Hakkar			
3529	<UNUSED>			
3541	Delivery to Jes'rimon			
3542	Delivery to Andron Gant			
3561	Delivery to Archmage Xylem			
3562	Magatha's Payment to Jediga			
3563	Jes'rimon's Payment to Jediga			
3564	Andron's Payment to Jediga			
3565	Xylem's Payment to Jediga			
3566	Rise, Obsidion!			
3567	To the Top			
3568	Seeping Corruption			
3569	Seeping Corruption			
3570	Seeping Corruption			
3581	Plainsrunning			
3601	Kim'jael Indeed!			
3602	Azsharite			
3621	The Formation of Felbane			
3622	<UNUSED>			
3625	Enchanted Azsharite Fel Weaponry			
3626	Return to the Blasted Lands			
3627	Uniting the Shattered Amulet			
3628	You Are Rakh'likh, Demon			
3629	Goblin Engineering	47	30	
3630	Gnome Engineering	47	30	
3631	Summon Felsteed	40	40	
3632	Gnome Engineering	47	30	
3633	Goblin Engineering	47	30	
3634	Gnome Engineering	47	30	
3635	Gnome Engineering	47	30	
3636	Bring the Light			
3637	Gnome Engineering	47	30	
3638	The Pledge of Secrecy	47	30	
3639	Show Your Work	47	30	
3640	The Pledge of Secrecy	47	30	
3641	Show Your Work	47	30	
3642	The Pledge of Secrecy	47	30	
3643	Show Your Work	47	30	
3644	Membership Card Renewal	47	30	
3645	Membership Card Renewal	47	30	
3646	Membership Card Renewal	47	30	
3647	Membership Card Renewal	47	30	
3661	Favored of Elune?			
3681	Tome of Divinity	12	12	
3701	The Smoldering Ruins of Thaurissan			
3702	The Smoldering Ruins of Thaurissan			
3721	An OOX of Your Own			
3741	Hilary's Necklace			
3761	Un'Goro Soil			
3762	Assisting Arch Druid Runetotem			
3763	Assisting Arch Druid Staghelm			
3764	Un'Goro Soil			
3765	The Corruption Abroad			
3781	Morrowgrain Research			
3782	Morrowgrain Research			
3783	Are We There, Yeti?			
3784	Assisting Arch Druid Runetotem			
3785	Morrowgrain Research			
3786	Morrowgrain Research			
3787	Jonespyre's Request			
3788	Jonespyre's Request			
3789	Assisting Arch Druid Staghelm			
3790	Assisting Arch Druid Staghelm			
3791	The Mystery of Morrowgrain			
3792	Morrowgrain to Feathermoon Stronghold			
3801	Dark Iron Legacy			
3802	Dark Iron Legacy			
3803	Morrowgrain to Darnassus			
3804	Morrowgrain to Thunder Bluff			
3821	Dreadmaul Rock			
3822	Krom'Grul			
3823	Extinguish the Firegut			
3824	Gor'tesh the Brute Lord			
3825	Ogre Head On A Stick = Party			
3841	An Orphan Looking For a Home			
3842	A Short Incubation			
3843	The Newest Member of the Family			
3844	It's a Secret to Everybody			
3845	It's a Secret to Everybody			
3861	CLUCK!	1	1	
3881	Expedition Salvation			
3882	Roll the Bones			
3883	Alien Ecology			
3884	Williden's Journal			
3885	<NYI> <TXT> The Gadgetzan Run			
3901	Rattling the Rattlecages			
3902	Scavenging Deathknell			
3903	Milly Osworth			
3904	Milly's Harvest			
3905	Grape Manifest			
3906	Disharmony of Flame			
3907	Disharmony of Fire			
3908	It's a Secret to Everybody			
3909	The Videre Elixir			
3911	The Last Element			
3912	Meet at the Grave			
3913	A Grave Situation			
3914	Linken's Sword			
3921	Wenikee Boltbucket			
3922	Nugget Slugs			
3923	Rilli Greasygob			
3924	Samophlange Manual			
3941	A Gnome's Assistance			
3942	Linken's Memory			
3961	Linken's Adventure			
3962	It's Dangerous to Go Alone			
3981	Commander Gor'shak			
3982	What Is Going On?			
4001	What Is Going On?			
4002	The Eastern Kingdoms			
4003	The Royal Rescue			
4004	The Princess Saved?			
4005	Aquementas			
4021	Counterattack!			
4022	A Taste of Flame			
4023	A Taste of Flame			
4024	A Taste of Flame			
4041	The Videre Elixir			
4061	The Rise of the Machines			
4062	The Rise of the Machines			
4063	The Rise of the Machines			
4081	KILL ON SIGHT: Dark Iron Dwarves			
4082	KILL ON SIGHT: High Ranking Dark Iron Officials			
4083	The Spectral Chalice			
4084	Silver Heart			
4101	Cleansing Felwood			
4102	Cleansing Felwood			
4103	Salve via Hunting			
4104	Salve via Mining			
4105	Salve via Gathering			
4106	Salve via Skinning			
4107	Salve via Disenchanting			
4108	Salve via Hunting			
4109	Salve via Mining			
4110	Salve via Gathering			
4111	Salve via Skinning			
4112	Salve via Disenchanting			
4113	Corrupted Songflower			
4114	Corrupted Songflower			
4115	Corrupted Windblossom			
4116	Corrupted Songflower			
4117	Corrupted Whipper Root			
4118	Corrupted Songflower			
4119	Corrupted Night Dragon			
4120	The Strength of Corruption			
4121	Precarious Predicament			
4122	Grark Lorkrub			
4123	The Heart of the Mountain			
4124	The Missing Courier			
4125	The Missing Courier			
4126	Hurley Blackbreath			
4127	Boat Wreckage			
4128	Ragnar Thunderbrew			
4129	The Knife Revealed			
4130	Psychometric Reading			
4131	The Woodpaw Gnolls			
4132	Operation: Death to Angerforge			
4133	Vivian Lagrave			
4134	Lost Thunderbrew Recipe			
4135	The Writhing Deep			
4136	Ribbly Screwspigot			
4141	Muigin and Larion			
4142	A Visit to Gregan			
4143	Haze of Evil			
4144	Bloodpetal Sprouts			
4145	Larion and Muigin			
4146	Zapper Fuel			
4147	Marvon's Workshop			
4148	Bloodpetal Zapper			
4161	Recipe of the Kaldorei	7	1	
4181	Goblin Engineering	47	30	
4182	Dragonkin Menace			
4183	The True Masters			
4184	The True Masters			
4185	The True Masters			
4186	The True Masters			
4201	The Love Potion			
4221	Corrupted Windblossom			
4222	Corrupted Windblossom			
4223	The True Masters			
4224	The True Masters			
4241	Marshal Windsor			
4242	Abandoned Hope			
4243	Chasing A-Me 01			
4244	Chasing A-Me 01			
4245	Chasing A-Me 01			
4261	Ancient Spirit			
4262	Overmaster Pyron			
4263	Incendius!			
4264	A Crumpled Up Note			
4265	Freed from the Hive			
4266	A Hero's Welcome			
4267	Rise of the Silithid			
4281	Thalanaar Delivery			
4282	A Shred of Hope			
4283	FIFTY! YEP!			
4284	Crystals of Power			
4285	The Northern Pylon			
4286	The Good Stuff			
4287	The Eastern Pylon			
4288	The Western Pylon			
4289	The Apes of Un'Goro			
4290	The Fare of Lar'korwi			
4291	The Scent of Lar'korwi			
4292	The Bait for Lar'korwi			
4293	A Sample of Slime...			
4294	... and a Batch of Ooze			
4295	Rocknot's Ale			
4296	Tablet of the Seven			
4297	Food for Baby			
4298	Becoming a Parent			
4299	<NYI> <TXT>The Tomb of the Seven			
4300	Bone-Bladed Weapons			
4301	The Mighty U'cha			
4321	Making Sense of It			
4322	Jail Break!			
4323	<NYI> <TXT> Get those Hyenas!!!			
4324	Yuka Screwspigot			
4341	Kharan Mighthammer			
4342	Kharan's Tale			
4343	Corrupted Windblossom			
4361	The Bearer of Bad News			
4362	The Fate of the Kingdom			
4363	The Princess's Surprise			
4381	Crystal Restore			
4382	Crystal Force			
4383	Crystal Ward			
4384	Crystal Yield			
4385	Crystal Charge			
4386	Crystal Spire			
4401	Corrupted Songflower			
4402	Galgar's Cactus Apple Surprise			
4403	Corrupted Windblossom			
4421	The Corruption of the Jadefire			
4441	Felbound Ancients			
4442	Purified!			
4443	Corrupted Whipper Root			
4444	Corrupted Whipper Root			
4445	Corrupted Whipper Root			
4446	Corrupted Whipper Root			
4447	Corrupted Night Dragon			
4448	Corrupted Night Dragon			
4449	Caught!			
4450	Ledger from Tanaris			
4451	The Key to Freedom			
4461	Corrupted Whipper Root			
4462	Corrupted Night Dragon			
4463	Libram of Rumination			
4464	Corrupted Songflower			
4465	Corrupted Songflower			
4466	Corrupted Windblossom			
4467	Corrupted Windblossom			
4481	Libram of Constitution			
4482	Libram of Tenacity			
4483	Libram of Resilience			
4484	Libram of Voracity			
4485	The Tome of Nobility	40	40	
4486	The Tome of Nobility	40	40	
4487	Summon Felsteed	40	40	
4488	Summon Felsteed	40	40	
4489	Summon Felsteed	40	40	
4490	Summon Felsteed	40	40	
4491	A Little Help From My Friends			
4492	Lost!			
4493	March of the Silithid			
4494	March of the Silithid			
4495	A Good Friend			
4496	Bungle in the Jungle			
4501	Beware of Pterrordax			
4502	Volcanic Activity			
4503	Shizzle's Flyer			
4504	Super Sticky			
4505	Well of Corruption			
4506	Corrupted Sabers			
4507	Pawn Captures Queen			
4508	Calm Before the Storm			
4509	Calm Before the Storm			
4510	Calm Before the Storm			
4511	Calm Before the Storm			
4512	A Little Slime Goes a Long Way			
4513	A Little Slime Goes a Long Way			
4521	Wild Guardians			
4541	<NYI> <TXT>	0	0	
4542	Message to Freewind Post			
4561	Testing for Impurities - Un'Goro Crater			
4581	Kayneth Stillwind			
4601	The Sparklematic 5200!			
4602	The Sparklematic 5200!			
4603	More Sparklematic Action			
4604	More Sparklematic Action			
4605	The Sparklematic 5200!			
4606	The Sparklematic 5200!			
4621	Avast Ye, Admiral!			
4641	Your Place in the World			
4642	Melding of Influences			
4661	Testing for Corruption - Felwood			
4681	Washed Ashore			
4701	Put Her Down			
4721	Wild Guardians			
4722	Beached Sea Turtle			
4723	Beached Sea Creature			
4724	The Pack Mistress			
4725	Beached Sea Turtle			
4726	Broodling Essence			
4727	Beached Sea Turtle			
4728	Beached Sea Creature			
4729	Kibler's Exotic Pets			
4730	Beached Sea Creature			
4731	Beached Sea Turtle			
4732	Beached Sea Turtle			
4733	Beached Sea Creature			
4734	Egg Freezing			
4735	Egg Collection			
4736	In Search of Menara Voidrender	31	31	
4737	In Search of Menara Voidrender	31	31	
4738	In Search of Menara Voidrender	31	31	
4739	In Search of Menara Voidrender	31	31	
4740	WANTED: Murkdeep!			
4741	Wild Guardians			
4742	Seal of Ascension			
4743	Seal of Ascension			
4761	Thundris Windweaver			
4762	The Cliffspring River			
4763	The Blackwood Corrupted			
4764	Doomrigger's Clasp			
4765	Delivery to Ridgewell			
4766	Mayara Brightwing			
4767	Wind Rider			
4768	The Darkstone Tablet			
4769	Vivian Lagrave and the Darkstone Tablet			
4770	Homeward Bound			
4771	Dawn's Gambit			
4781	Components for the Enchanted Gold Bloodrobe	34	31	
4782	Components for the Enchanted Gold Bloodrobe	34	31	
4783	Components for the Enchanted Gold Bloodrobe	37	31	
4784	Components for the Enchanted Gold Bloodrobe	37	31	
4785	Fine Gold Thread	37	31	
4786	The Completed Robe	38	31	
4787	The Ancient Egg			
4788	The Final Tablets			
4801	Frostsaber E'ko			
4802	Winterfall E'ko			
4803	Shardtooth E'ko			
4804	Chillwind E'ko			
4805	Ice Thistle E'ko			
4806	Frostmaul E'ko			
4807	Wildkin E'ko			
4808	Felnok Steelspring			
4809	Chillwind Horns			
4810	Return to Tinkee			
4811	The Red Crystal			
4812	As Water Cascades			
4813	The Fragments Within			
4821	Alien Egg			
4822	You Scream, I Scream...			
4841	Pacify the Centaur			
4842	Strange Sources			
4861	Enraged Wildkin			
4862	En-Ay-Es-Tee-Why			
4863	Enraged Wildkin			
4864	Enraged Wildkin			
4865	Serpent Wild			
4866	Mother's Milk			
4867	Urok Doomhowl			
4881	Assassination Plot			
4882	Guarding Secrets			
4883	Guarding Secrets			
4901	Guardians of the Altar			
4902	Wildkin of Elune			
4903	Warlord's Command			
4904	Free at Last			
4905	<UNUSED>	0	0	
4906	Further Corruption			
4907	Tinkee Steamboil			
4921	Lost in Battle			
4941	Eitrigg's Wisdom			
4961	Cleansing of the Orb of Orahil	40	35	
4962	Shard of a Felhound	40	35	
4963	Shard of an Infernal	40	35	
4964	The Completed Orb of Dar'Orahil	40	35	
4965	Knowledge of the Orb of Orahil	35	35	
4966	Protect Kanati Greycloud			
4967	Knowledge of the Orb of Orahil	35	35	
4968	Knowledge of the Orb of Orahil	35	35	
4969	Knowledge of the Orb of Orahil	35	35	
4970	Frostsaber Provisions			
4971	A Matter of Time			
4972	Counting Out Time			
4973	Counting Out Time			
4974	For The Horde!			
4975	The Completed Orb of Noh'Orahil	40	35	
4976	Returning the Cleansed Orb	40	35	
4981	Operative Bijou			
4982	Bijou's Belongings			
4983	Bijou's Reconnaissance Report			
4984	The Wildlife Suffers Too			
4985	The Wildlife Suffers Too			
4986	Glyphed Oaken Branch			
4987	Glyphed Oaken Branch			
5001	Bijou's Belongings			
5002	Message to Maxwell			
5021	Better Late Than Never			
5022	Better Late Than Never			
5023	Better Late Than Never			
5041	Supplies for the Crossroads			
5042	Agamaggan's Strength			
5043	Agamaggan's Agility			
5044	Wisdom of Agamaggan			
5045	Rising Spirit			
5046	Razorhide			
5047	Finkle Einhorn, At Your Service!			
5048	Good Natured Emma			
5049	The Jeremiah Blues			
5050	Good Luck Charm			
5051	Two Halves Become One			
5052	Blood Shards of Agamaggan			
5053	<UNUSED>			
5054	Ursius of the Shardtooth			
5055	Brumeran of the Chillwind			
5056	Shy-Rotam			
5057	Past Endeavors			
5058	Mrs. Dalson's Diary			
5059	Locked Away			
5060	Locked Away			
5061	Aquatic Form	16	16	
5062	Sacred Fire			
5063	Cap of the Scarlet Savant			
5064	Grimtotem Spying			
5065	The Lost Tablets of Mosh'aru			
5066	A Call to Arms: The Plaguelands!			
5067	Leggings of Arcana			
5068	Breastplate of Bloodthirst			
5081	Maxwell's Mission			
5082	Threat of the Winterfall			
5083	Winterfall Firewater			
5084	Falling to Corruption			
5085	Mystery Goo			
5086	Toxic Horrors			
5087	Winterfall Runners			
5088	Arikara			
5089	General Drakkisath's Command			
5090	A Call to Arms: The Plaguelands!			
5091	A Call to Arms: The Plaguelands!			
5092	Clear the Way			
5093	A Call to Arms: The Plaguelands!			
5094	A Call to Arms: The Plaguelands!			
5095	A Call to Arms: The Plaguelands!			
5096	Scarlet Diversions			
5097	All Along the Watchtowers			
5098	All Along the Watchtowers			
5101	Lee's Ultimate Test Quest... of Doom!	5	1	
5102	General Drakkisath's Demise			
5103	Hot Fiery Death			
5121	High Chief Winterfall			
5122	The Medallion of Faith			
5123	The Final Piece			
5124	Fiery Plate Gauntlets			
5125	Aurius' Reckoning			
5126	Lorax's Tale			
5127	The Demon Forge			
5128	Words of the High Chief			
5141	Dragonscale Leatherworking			
5142	Little Pamela			
5143	Tribal Leatherworking			
5144	Elemental Leatherworking			
5145	Dragonscale Leatherworking	55	40	
5146	Elemental Leatherworking	55	40	
5147	WANTED: Arnak Grimtotem			
5148	Tribal Leatherworking			
5149	Pamela's Doll			
5150	Dadanga is Hungry!			
5151	Hypercapacitor Gizmo			
5152	Auntie Marlene			
5153	A Strange Historian			
5154	The Annals of Darrowshire			
5155	Forces of Jaedenar			
5156	Verifying the Corruption			
5157	Collection of the Corrupt Water			
5158	Seeking Spiritual Aid			
5159	Cleansed Water Returns to Felwood			
5160	The Matron Protectorate			
5161	Wrath of the Blue Flight			
5162	Wrath of the Blue Flight			
5163	Are We There, Yeti?			
5164	Catalogue of the Wayward			
5165	Dousing the Flames of Protection			
5166	Breastplate of the Chromatic Flight			
5167	Legplates of the Chromatic Defier			
5168	Heroes of Darrowshire			
5181	Villains of Darrowshire			
5201	Winterfall Intrusion			
5202	A Strange Red Key			
5203	Rescue From Jaedenar			
5204	Retribution of the Light			
5205	<UNUSED>			
5206	Marauders of Darrowshire			
5207	<NYI> <TXT> The True Summoner			
5208	<NYI> <TXT> The Blessing of Evil			
5209	<UNUSED>			
5210	Brother Carlin			
5211	Defenders of Darrowshire			
5212	The Flesh Does Not Lie			
5213	The Active Agent			
5214	The Great Fras Siabi			
5215	The Scourge Cauldrons			
5216	Target: Felstone Field			
5217	Return to Chillwind Camp			
5218	Felstone Field Cauldron			
5219	Target: Dalson's Tears			
5220	Return to Chillwind Camp			
5221	Dalson's Tears Cauldron			
5222	Target: Writhing Haunt			
5223	Return to Chillwind Camp			
5224	Writhing Haunt Cauldron			
5225	Target: Gahrron's Withering			
5226	Return to Chillwind Camp			
5227	Gahrron's Withering Cauldron			
5228	The Scourge Cauldrons			
5229	Target: Felstone Field			
5230	Return to the Bulwark			
5231	Target: Dalson's Tears			
5232	Return to the Bulwark			
5233	Target: Writhing Haunt			
5234	Return to the Bulwark			
5235	Target: Gahrron's Withering			
5236	Return to the Bulwark			
5237	Mission Accomplished!			
5238	Mission Accomplished!			
5241	Uncle Carlin			
5242	A Final Blow			
5243	Houses of the Holy			
5244	The Ruins of Kel'Theril			
5245	Troubled Spirits of Kel'Theril			
5246	Fragments of the Past			
5247	Fragments of the Past			
5248	Tormented By the Past			
5249	To Winterspring!			
5250	Starfall			
5251	The Archivist			
5252	Remorseful Highborne			
5253	The Crystal of Zin-Malor			
5261	Eagan Peltskinner			
5262	The Truth Comes Crashing Down			
5263	Above and Beyond			
5264	Lord Maxwell Tyrosus			
5265	The Argent Hold			
5281	The Restless Souls			
5282	The Restless Souls			
5283	The Art of the Armorsmith	40	40	
5284	The Way of the Weaponsmith	40	40	
5301	The Art of the Armorsmith	40	40	
5302	The Way of the Weaponsmith	40	40	
5305	Sweet Serenity			
5306	Snakestone of the Shadow Huntress			
5307	Corruption			
5321	The Sleeper Has Awakened			
5341	Barov Family Fortune			
5342	The Last Barov			
5343	Barov Family Fortune			
5344	The Last Barov			
5361	Family Tree			
5381	Hand of Iruxos			
5382	Doctor Theolen Krastinov, the Butcher			
5383	Krastinov's Bag of Horrors			
5384	Kirtonos the Herald			
5385	The Remains of Trey Lightforge			
5386	Catch of the Day			
5401	Argent Dawn Commission			
5402	Minion's Scourgestones			
5403	Invader's Scourgestones			
5404	Corruptor's Scourgestones			
5405	Argent Dawn Commission			
5406	Corruptor's Scourgestones			
5407	Invader's Scourgestones			
5408	Minion's Scourgestones			
5421	Fish in a Bucket			
5441	Lazy Peons			
5461	The Human, Ras Frostwhisper			
5462	The Dying, Ras Frostwhisper			
5463	Menethil's Gift			
5464	Menethil's Gift			
5465	Soulbound Keepsake			
5466	The Lich, Ras Frostwhisper			
5481	Gordo's Task			
5482	Doom Weed			
5501	Bone Collector			
5502	A Warden of the Horde			
5503	Argent Dawn Commission			
5504	Mantles of the Dawn			
5505	The Key to Scholomance			
5506	<UNUSED>			
5507	Mantles of the Dawn			
5508	Corruptor's Scourgestones			
5509	Invader's Scourgestones			
5510	Minion's Scourgestones			
5511	The Key to Scholomance			
5512	<UNUSED>			
5513	Mantles of the Dawn			
5514	Mold Rhymes With...			
5515	Krastinov's Bag of Horrors			
5516	<UNUSED>			
5517	Chromatic Mantle of the Dawn			
5518	The Gordok Ogre Suit			
5519	The Gordok Ogre Suit			
5520	<UNUSED>			
5521	Chromatic Mantle of the Dawn			
5522	Leonid Barthalomew			
5523	<UNUSED>			
5524	Chromatic Mantle of the Dawn			
5525	Free Knot!			
5526	Shards of the Felvine			
5527	A Reliquary of Purity			
5528	The Gordok Taste Test			
5529	Plagued Hatchlings			
5530	<NYI> <TXT> Necklace of the Dawn			
5531	Betina Bigglezink			
5532	<NYI> <TXT> Ring of the Dawn			
5533	Scholomance			
5534	Kim'jael's "Missing" Equipment			
5535	Spiritual Unrest			
5536	A Land Filled with Hatred			
5537	Skeletal Fragments			
5538	Mold Rhymes With...			
5541	Ammo for Rumbleshot			
5542	Demon Dogs			
5543	Blood Tinged Skies			
5544	Carrion Grubbage			
5545	A Bundle of Trouble			
5561	Kodo Roundup			
5581	Portals of the Legion			
5582	Healthy Dragon Scale			
5601	Sister Pamela			
5621	Garments of the Moon	4	5	
5622	In Favor of Elune	4	5	
5623	In Favor of the Light	4	5	
5624	Garments of the Light	4	5	
5625	Garments of the Light	4	5	
5626	In Favor of the Light	4	5	
5627	Stars of Elune	10	10	
5628	Returning Home	10	10	
5629	Returning Home	10	10	
5630	Returning Home	10	10	
5631	Returning Home	10	10	
5632	Returning Home	10	10	
5633	Returning Home	10	10	
5634	Desperate Prayer	10	10	
5635	Desperate Prayer	10	10	
5636	Desperate Prayer	10	10	
5637	Desperate Prayer	10	10	
5638	Desperate Prayer	10	10	
5639	Desperate Prayer	10	10	
5640	Desperate Prayer	10	10	
5641	Chastise	20	20	
5642	Shadowguard	20	20	
5643	Shadowguard	20	20	
5644	Dark Sacrifice	20	20	
5645	Chastise	20	20	
5646	Dark Sacrifice	20	20	
5647	Chastise	20	20	
5648	Garments of Spirituality	4	5	
5649	In Favor of Spirituality	4	5	
5650	Garments of Darkness	4	5	
5651	In Favor of Darkness	4	5	
5652	Hex of Weakness	10	10	
5653	<NYI> Hex of Weakness	10	10	
5654	Hex of Weakness	10	10	
5655	Hex of Weakness	10	10	
5656	Hex of Weakness	10	10	
5657	Hex of Weakness	10	10	
5658	Touch of Weakness	10	10	
5659	Touch of Weakness	10	10	
5660	Touch of Weakness	10	10	
5661	Touch of Weakness	10	10	
5662	Touch of Weakness	10	10	
5663	Touch of Weakness	10	10	
5664	<UNUSED>	15	15	
5665	<UNUSED>	15	15	
5666	<UNUSED>	15	15	
5667	<UNUSED>	15	15	
5668	<NYI> A Blessing of Light	15	15	
5669	<NYI> A Blessing of Light	15	15	
5670	<NYI> A Blessing of Light	15	15	
5671	<NYI> A Blessing of Light	15	15	
5672	Elune's Grace	20	20	
5673	Elune's Grace	20	20	
5674	Elune's Grace	20	20	
5675	Elune's Grace	20	20	
5676	Arcane Feedback	20	20	
5677	Arcane Feedback	20	20	
5678	Arcane Feedback	20	20	
5679	Dark Sacrifice	20	20	
5680	Shadowguard	20	20	
5686	<NYI> The Light Protects You	25	25	
5687	<NYI> The Light Protects You	25	25	
5691	<NYI> <TXT> In the Dark it was Created	15	15	
5692	<NYI> In the Dark It was Created	15	15	
5693	<NYI> In the Dark It was Created	15	15	
5704	<NYI> <TXT> Undead Priest Robe	25	25	
5705	<NYI> No Longer a Shadow	25	25	
5706	<NYI> No Longer a Shadow	25	25	
5713	One Shot.  One Kill.			
5721	The Battle of Darrowshire			
5722	Searching for the Lost Satchel			
5723	Testing an Enemy's Strength			
5724	Returning the Lost Satchel			
5725	The Power to Destroy...			
5726	Hidden Enemies			
5727	Hidden Enemies			
5728	Hidden Enemies			
5729	Hidden Enemies			
5730	Hidden Enemies			
5741	Sceptre of Light			
5742	Redemption			
5761	Slaying the Beast			
5762	Hemet Nesingwary			
5763	Hunting in Stranglethorn			
5781	Of Forgotten Memories			
5801	Fire Plume Forged			
5802	Fire Plume Forged			
5803	Araj's Scarab			
5804	Araj's Scarab			
5805	Welcome!			
5821	Bodyguard for Hire			
5841	Welcome!			
5842	Welcome!			
5843	Welcome!			
5844	Welcome!			
5845	Of Lost Honor			
5846	Of Love and Family			
5847	Welcome!			
5848	Of Love and Family			
5861	Find Myranda			
5862	Scarlet Subterfuge			
5863	The Dunemaul Compound			
5881	Calling in the Reserves			
5882	Salve via Hunting			
5883	Salve via Mining			
5884	Salve via Gathering			
5885	Salve via Skinning			
5886	Salve via Disenchanting			
5887	Salve via Hunting			
5888	Salve via Mining			
5889	Salve via Gathering			
5890	Salve via Skinning			
5891	Salve via Disenchanting			
5892	Irondeep Supplies			
5893	Coldtooth Supplies			
5901	A Plague Upon Thee			
5902	A Plague Upon Thee			
5903	A Plague Upon Thee			
5904	A Plague Upon Thee			
5921	Moonglade	10	10	
5922	Moonglade	10	10	
5923	Heeding the Call	10	10	
5924	Heeding the Call	10	10	
5925	Heeding the Call	10	10	
5926	Heeding the Call	10	10	
5927	Heeding the Call	10	10	
5928	Heeding the Call	10	10	
5929	Great Bear Spirit	10	10	
5930	Great Bear Spirit	10	10	
5931	Back to Darnassus	10	10	
5932	Back to Thunder Bluff	10	10	
5941	Return to Chromie			
5942	Hidden Treasures			
5943	Gizelton Caravan			
5944	In Dreams			
5961	The Champion of the Banshee Queen			
5981	Rampaging Giants			
6000	Swearing to Gakin			
6001	Body and Heart	10	10	
6002	Body and Heart	10	10	
6004	Unfinished Business			
6021	Zaeldarr the Outcast			
6022	To Kill With Purpose			
6023	Unfinished Business			
6024	Hameya's Plea			
6025	Unfinished Business			
6026	That's Asking A Lot			
6027	Book of the Ancients			
6028	The Everlook Report			
6029	The Everlook Report			
6030	Duke Nicholas Zverenhoff			
6031	Runecloth			
6032	Sacred Cloth			
6041	When Smokey Sings, I Get Violent			
6042	Un-Life's Little Annoyances			
6061	Taming the Beast	10	10	
6062	Taming the Beast	10	10	
6063	Taming the Beast	10	10	
6064	Taming the Beast	10	10	
6065	The Hunter's Path	10	10	
6066	The Hunter's Path	10	10	
6067	The Hunter's Path	10	10	
6068	The Hunter's Path	10	10	
6069	The Hunter's Path	10	10	
6070	The Hunter's Path	10	10	
6071	The Hunter's Path	10	10	
6072	The Hunter's Path	10	10	
6073	The Hunter's Path	10	10	
6074	The Hunter's Path	10	10	
6075	The Hunter's Path	10	10	
6076	The Hunter's Path	10	10	
6081	Training the Beast	10	10	
6082	Taming the Beast	10	10	
6083	Taming the Beast	10	10	
6084	Taming the Beast	10	10	
6085	Taming the Beast	10	10	
6086	Training the Beast	10	10	
6087	Taming the Beast	10	10	
6088	Taming the Beast	10	10	
6089	Training the Beast	10	10	
6101	Taming the Beast	10	10	
6102	Taming the Beast	10	10	
6103	Training the Beast	10	10	
6121	Lessons Anew	14	14	
6122	The Principal Source	14	14	
6123	Gathering the Cure	14	14	
6124	Curing the Sick	14	14	
6125	Power over Poison	14	14	
6126	Lessons Anew	14	14	
6127	The Principal Source	14	14	
6128	Gathering the Cure	14	14	
6129	Curing the Sick	14	14	
6130	Power over Poison	14	14	
6131	Timbermaw Ally			
6132	Get Me Out of Here!			
6133	The Ranger Lord's Behest			
6134	Ghost-o-plasm Round Up			
6135	Duskwing, Oh How I Hate Thee...			
6136	The Corpulent One			
6141	Brother Anton			
6142	Clam Bait			
6143	Other Fish to Fry			
6144	The Call to Command			
6145	The Crimson Courier			
6146	Nathanos' Ruse			
6147	Return to Nathanos			
6148	The Scarlet Oracle, Demetria			
6161	Claim Rackmore's Treasure!			
6162	A Husband's Last Battle			
6163	Ramstein			
6164	Augustus' Receipt Book			
6165	<NYI> <TXT> Archmage Timolain's Remains			
6181	A Swift Message			
6182	The First and the Last			
6183	Honor the Dead			
6184	Flint Shadowmore			
6185	The Eastern Plagues			
6186	The Blightcaller Cometh			
6187	Order Must Be Restored			
6201	<UNUSED> The Legacy of the Ashbringer			
6221	Deadwood of the North			
6241	Winterfall Activity			
6261	Dungar Longdrink			
6281	Continue to Stormwind			
6282	Harpies Threaten			
6283	Bloodfury Bloodline			
6284	Arachnophobia			
6285	Return to Lewis			
6301	Cycle of Rebirth			
6321	Supplying the Sepulcher			
6322	Michael Garrett			
6323	Ride to the Undercity			
6324	Return to Podrig			
6341	The Bounty of Teldrassil			
6342	Flight to Auberdine			
6343	Return to Nessa			
6344	Nessa Shadowsong			
6361	A Bundle of Hides			
6362	Ride to Thunder Bluff			
6363	Tal the Wind Rider Master			
6364	Return to Jahan			
6365	Meats to Orgrimmar			
6381	New Life			
6382	The Ashenvale Hunt			
6383	The Ashenvale Hunt			
6384	Ride to Orgrimmar			
6385	Doras the Wind Rider Master			
6386	Return to the Crossroads			
6387	Honor Students			
6388	Gryth Thurden			
6389	A Plague Upon Thee			
6390	A Plague Upon Thee			
6391	Ride to Ironforge			
6392	Return to Brock			
6393	Elemental War			
6394	Thazz'ril's Pick			
6395	Marla's Last Wish			
6401	Kaya's Alive			
6402	Stormwind Rendezvous			
6403	The Great Masquerade			
6421	Boulderslide Ravine			
6441	Satyr Horns			
6442	Naga at the Zoram Strand			
6461	Blood Feeders			
6462	Troll Charm			
6481	Earthen Arise			
6482	Freedom to Ruul			
6501	The Dragon's Eye			
6502	Drakefire Amulet			
6503	Ashenvale Outrunners			
6504	The Lost Pages			
6521	An Unholy Alliance			
6522	An Unholy Alliance			
6523	Protect Kaya			
6541	Report to Kadrak			
6542	Report to Kadrak			
6543	The Warsong Reports			
6544	Torek's Assault			
6545	Warsong Runner Update			
6546	Warsong Outrider Update			
6547	Warsong Scout Update			
6548	Avenge My Village			
6561	Blackfathom Villainy			
6562	Trouble in the Deeps			
6563	The Essence of Aku'Mai			
6564	Allegiance to the Old Gods			
6565	Allegiance to the Old Gods			
6566	What the Wind Carries			
6567	The Champion of the Horde			
6568	The Testament of Rexxar			
6569	Oculus Illusions			
6570	Emberstrife			
6571	Warsong Supplies			
6581	Warsong Saw Blades			
6582	The Test of Skulls, Scryer			
6583	The Test of Skulls, Somnus			
6584	The Test of Skulls, Chronalis			
6585	The Test of Skulls, Axtroz			
6601	Ascension...			
6602	Blood of the Black Dragon Champion			
6603	Trouble in Winterspring!			
6604	Enraged Wildkin			
6605	A Strange One			
6606	A Little Luck			
6607	Nat Pagle, Angler Extreme	45	35	
6608	You Too Good.	45	35	
6609	I Got Nothin' Left!	45	35	
6610	Clamlette Surprise	45	35	
6611	To Gadgetzan You Go!	45	35	
6612	I Know A Guy...	45	35	
6621	King of the Foulweald			
6622	Triage	45	35	
6623	Horde Trauma	45	35	
6624	Triage	45	35	
6625	Alliance Trauma	45	35	
6626	A Host of Evil			
6627	Test of Lore			
6628	Test of Lore			
6629	Kill Grundig Darkcloud			
6641	Vorsha the Lasher			
6642	Favor Amongst the Brotherhood, Dark Iron Ore			
6643	Favor Amongst the Brotherhood, Fiery Core			
6644	Favor Amongst the Brotherhood, Lava Core			
6645	Favor Amongst the Brotherhood, Core Leather			
6646	Favor Amongst the Brotherhood, Blood of the Mountain			
6661	Deeprun Rat Roundup			
6662	Me Brother, Nipsy			
6681	The Manor, Ravenholdt	24	24	
6701	Syndicate Emblems	60	24	
6721	The Hunter's Path			
6722	The Hunter's Path			
6741	More Booty!			
6761	The New Frontier			
6762	Rabine Saturna			
6781	More Armor Scraps			
6801	Lokholar the Ice Lord			
6804	Poisoned Water			
6805	Stormers and Rumblers			
6821	Eye of the Emberseer			
6822	The Molten Core			
6823	Agent of Hydraxis			
6824	Hands of the Enemy			
6825	Call of Air - Guse's Fleet			
6826	Call of Air - Jeztor's Fleet			
6827	Call of Air - Mulverick's Fleet			
6841	<UNUSED>			
6842	<UNUSED>			
6843	Da Foo	0	0	
6844	Umber, Archivist			
6845	Uncovering Past Secrets			
6846	Begin the Attack!			
6847	Master Ryson's All Seeing Eye			
6848	Master Ryson's All Seeing Eye			
6861	Zinfizzlex's Portable Shredder Unit			
6862	Zinfizzlex's Portable Shredder Unit			
6881	Ivus the Forest Lord			
6901	Launch the Attack!			
6921	Amongst the Ruins			
6922	Baron Aquanis			
6941	Call of Air - Vipore's Fleet			
6942	Call of Air - Slidore's Fleet			
6943	Call of Air - Ichman's Fleet			
6961	Great-father Winter is Here!	60	10	
6962	Treats for Great-father Winter	60	10	
6963	Stolen Winter Veil Treats	60	30	
6964	The Reason for the Season	60	10	
6981	The Glowing Shard			
6982	Coldtooth Supplies			
6983	You're a Mean One...			
6984	A Smokywood Pastures' Thank You!			
6985	Irondeep Supplies			
7001	Empty Stables			
7002	Ram Hide Harnesses			
7003	Zapped Giants			
7021	Great-father Winter is Here!	60	10	
7022	Greatfather Winter is Here!	60	10	
7023	Greatfather Winter is Here!	60	10	
7024	Great-father Winter is Here!	60	10	
7025	Treats for Greatfather Winter	60	10	
7026	Ram Riding Harnesses			
7027	Empty Stables			
7028	Twisted Evils			
7029	Vyletongue Corruption			
7041	Vyletongue Corruption			
7042	Stolen Winter Veil Treats	60	30	
7043	You're a Mean One...			
7044	Legends of Maraudon			
7045	A Smokywood Pastures' Thank You!			
7046	The Scepter of Celebras			
7061	The Feast of Winter Veil			
7062	The Reason for the Season	60	10	
7063	The Feast of Winter Veil			
7064	Corruption of Earth and Seed			
7065	Corruption of Earth and Seed			
7066	Seed of Life			
7067	The Pariah's Instructions			
7068	Shadowshard Fragments			
7069	<UNUSED>	0	0	
7070	Shadowshard Fragments			
7081	Alterac Valley Graveyards			
7082	The Graveyards of Alterac			
7101	Towers and Bunkers			
7102	Towers and Bunkers			
7121	The Quartermaster			
7122	Capture a Mine			
7123	Speak with our Quartermaster			
7124	Capture a Mine			
7141	The Battle of Alterac			
7142	The Battle for Alterac			
7161	Proving Grounds			
7162	Proving Grounds			
7163	Rise and Be Recognized			
7164	Honored Amongst the Clan			
7165	Earned Reverence			
7166	Legendary Heroes			
7167	The Eye of Command			
7168	Rise and Be Recognized			
7169	Honored Amongst the Guard			
7170	Earned Reverence			
7171	Legendary Heroes			
7172	The Eye of Command			
7181	The Legend of Korrak			
7201	The Last Element			
7202	Korrak the Bloodrager			
7221	Speak with Prospector Stonehewer			
7222	Speak with Voggah Deathgrip			
7223	Armor Scraps			
7224	Enemy Booty			
7241	In Defense of Frostwolf			
7261	The Sovereign Imperative			
7281	Brotherly Love			
7282	Brotherly Love			
7301	Fallen Sky Lords			
7302	Fallen Sky Lords			
7321	Soothing Turtle Bisque	31	28	
7341	A Fair Trade			
7342	Arrows Are For Sissies			
7361	Favor Amongst the Darkspear			
7362	Ally of the Tauren			
7363	The Human Condition			
7364	Gnomeregan Bounty			
7365	Staghelm's Requiem			
7366	The Archbishop's Mercy			
7367	Defusing the Threat			
7368	Defusing the Threat			
7381	The Return of Korrak			
7382	Korrak the Everliving			
7383	Crown of the Earth			
7385	A Gallon of Blood			
7386	Crystal Cluster			
7401	Wanted: DWARVES!			
7402	Wanted: ORCS!			
7421	Darkspear Defense			
7422	Tuft it Out			
7423	I've Got A Fever For More Bone Chips			
7424	What the Hoof?			
7425	Staghelm's Mojo Jamboree			
7426	One Man's Love			
7427	Wanted: MORE DWARVES!			
7428	Wanted: MORE ORCS!			
7429	Free Knot!			
7441	Pusillin and the Elder Azj'Tordin			
7461	The Madness Within			
7462	The Treasure of the Shen'dralar			
7463	Arcane Refreshment			
7478	Libram of Rapidity			
7479	Libram of Focus			
7480	Libram of Protection			
7481	Elven Legends			
7482	Elven Legends			
7483	Libram of Rapidity			
7484	Libram of Focus			
7485	Libram of Protection			
7486	A Hero's Reward			
7487	Attunement to the Core			
7488	Lethtendris's Web			
7489	Lethtendris's Web			
7490	Victory for the Horde			
7491	For All To See			
7492	Camp Mojache			
7493	The Journey Has Just Begun			
7494	Feathermoon Stronghold			
7495	Victory for the Alliance			
7496	Celebrating Good Times			
7497	The Journey Has Just Begun			
7498	Garona: A Study on Stealth and Treachery			
7499	Codex of Defense			
7500	The Arcanist's Cookbook			
7501	The Light and How To Swing It			
7502	Harnessing Shadows			
7503	The Greatest Race of Hunters			
7504	Holy Bologna: What the Light Won't Tell You			
7505	Frost Shock and You			
7506	The Emerald Dream...			
7507	Foror's Compendium			
7508	The Forging of Quel'Serrar			
7509	The Forging of Quel'Serrar			
7521	Thunderaan the Windseeker			
7541	Service to the Horde			
7562	Mor'zul Bloodbringer	58	60	
7563	Rage of Blood			
7564	Wildeyes			
7581	The Prison's Bindings			
7582	The Prison's Casing			
7583	Suppression			
7601	What Niby Commands	50	50	
7602	Flawless Fel Essence	55	50	
7603	Kroshius' Infernal Core			
7604	A Binding Contract			
7621	A Warning			
7622	The Balance of Light and Shadow			
7623	Lord Banehollow			
7624	Ulathek the Traitor			
7625	Xorothian Stardust			
7626	Bell of Dethmoora			
7627	Wheel of the Black March			
7628	Doomsday Candle			
7629	Imp Delivery			
7630	Arcanite			
7631	Dreadsteed of Xoroth			
7632	The Ancient Leaf			
7633	An Introduction			
7634	Ancient Sinew Wrapped Lamina			
7635	A Proper String			
7636	Stave of the Ancients			
7637	Emphasis on Sacrifice			
7638	Lord Grayson Shadowbreaker			
7639	To Show Due Judgment			
7640	Exorcising Terrordale			
7641	The Work of Grimand Elmore			
7642	Collection of Goods			
7643	Ancient Equine Spirit			
7644	Blessed Arcanite Barding			
7645	Manna-Enriched Horse Feed			
7646	The Divination Scryer			
7647	Judgment and Redemption			
7648	Grimand's Finest Work			
7649	Enchanted Thorium Platemail: Volume I			
7650	Enchanted Thorium Platemail: Volume II			
7651	Enchanted Thorium Platemail: Volume III			
7652	A Blue Light Bargain			
7653	Imperial Plate Belt			
7654	Imperial Plate Boots			
7655	Imperial Plate Bracer			
7656	Imperial Plate Chest			
7657	Imperial Plate Helm			
7658	Imperial Plate Leggings			
7659	Imperial Plate Shoulders			
7660	Wolf Swapping - Arctic Wolf			
7661	Wolf Swapping - Red Wolf			
7662	New Kodo - Teal			
7663	New Kodo - Green			
7664	Ivory Raptor Replacement			
7665	Red Raptor Replacement			
7666	Again Into the Great Ossuary			
7667	Material Assistance	60	58	
7668	The Darkreaver Menace			
7669	Again Into the Great Ossuary			
7670	Lord Grayson Shadowbreaker			
7671	Frostsaber Replacement			
7672	Nightsaber Replacement			
7673	Frost Ram Exchange			
7674	Black Ram Exchange			
7675	Icy Blue Mechanostrider Replacement			
7676	White Mechanostrider Replacement			
7677	White Stallion Exchange			
7678	Palomino Exchange			
7681	Hunter test quest	10	10	
7682	Hunter test quest2	10	10	
7701	WANTED: Overseer Maltorius			
7703	Unfinished Gordok Business			
7704	Look at the Size of It!			
7721	Fuel for the Zapping			
7722	What the Flux?			
7723	Curse These Fat Fingers			
7724	Fiery Menace!			
7725	Again With the Zapped Giants			
7726	Refuel for the Zapping			
7727	Incendosaurs? Whateverosaur is More Like It			
7728	STOLEN: Smithing Tuyere and Lookout's Spyglass			
7729	JOB OPPORTUNITY: Culling the Competition			
7730	Zukk'ash Infestation			
7731	Stinglasher			
7732	Zukk'ash Report			
7733	Improved Quality			
7734	Improved Quality			
7735	Pristine Yeti Hide			
7736	Restoring Fiery Flux Supplies via Kingsblood			
7737	Gaining Acceptance			
7738	Perfect Yeti Hide			
7761	Blackhand's Command			
7781	The Lord of Blackrock			
7782	The Lord of Blackrock			
7783	The Lord of Blackrock			
7784	The Lord of Blackrock			
7785	Examine the Vessel			
7786	Thunderaan the Windseeker			
7787	Rise, Thunderfury!			
7788	Vanquish the Invaders!			
7789	Quell the Silverwing Usurpers			
7790	REUSE			
7791	A Donation of Wool			
7792	A Donation of Wool			
7793	A Donation of Silk			
7794	A Donation of Mageweave			
7795	A Donation of Runecloth			
7796	Additional Runecloth			
7797	Dimensional Ripper - Everlook			
7798	A Donation of Silk			
7799	A Donation of Mageweave			
7800	A Donation of Runecloth			
7801	Additional Runecloth			
7802	A Donation of Wool			
7803	A Donation of Silk			
7804	A Donation of Mageweave			
7805	A Donation of Runecloth			
7806	Additional Runecloth			
7807	A Donation of Wool			
7808	A Donation of Silk			
7809	A Donation of Mageweave			
7810	Arena Master			
7811	A Donation of Runecloth			
7812	Additional Runecloth			
7813	A Donation of Wool			
7814	A Donation of Silk			
7815	Snapjaws, Mon!			
7816	Gammerita, Mon!			
7817	A Donation of Mageweave			
7818	A Donation of Runecloth			
7819	Additional Runecloth			
7820	A Donation of Wool			
7821	A Donation of Silk			
7822	A Donation of Mageweave			
7823	A Donation of Runecloth			
7824	A Donation of Runecloth			
7825	Additional Runecloth			
7826	A Donation of Wool			
7827	A Donation of Silk			
7828	Stalking the Stalkers			
7829	Hunt the Savages			
7830	Avenging the Fallen			
7831	A Donation of Mageweave			
7832	Additional Runecloth			
7833	A Donation of Wool			
7834	A Donation of Silk			
7835	A Donation of Mageweave			
7836	A Donation of Runecloth			
7837	Additional Runecloth			
7838	Arena Grandmaster	55	0	
7839	Vilebranch Hooligans			
7840	Lard Lost His Lunch			
7841	Message to the Wildhammer			
7842	Another Message to the Wildhammer			
7843	The Final Message to the Wildhammer			
7844	Cannibalistic Cousins			
7845	Kidnapped Elder Torntusk!			
7846	Recover the Key!			
7847	Return to Primal Torntusk			
7848	Attunement to the Core			
7849	Separation Anxiety			
7850	Dark Vessels			
7861	Wanted: Vile Priestess Hexx and Her Minions			
7862	Job Opening: Guard Captain of Revantusk Village			
7863	Sentinel Basic Care Package			
7864	Sentinel Standard Care Package			
7865	Sentinel Advanced Care Package			
7866	Outrider Basic Care Package			
7867	Outrider Standard Care Package			
7868	Outrider Advanced Care Package			
7869	test quest - do not use	0	0	
7870	test quest2 - do not use	0	0	
7871	Vanquish the Invaders!			
7872	Vanquish the Invaders!			
7873	Vanquish the Invaders!			
7874	Quell the Silverwing Usurpers			
7875	Quell the Silverwing Usurpers			
7876	Quell the Silverwing Usurpers			
7877	The Treasure of the Shen'dralar			
7881	Carnival Boots	60	1	
7882	Carnival Jerkins	60	10	
7883	The World's Largest Gnome!	60	20	
7884	Crocolisk Boy and the Bearded Murloc	60	30	
7885	Armor Kits			
7886	Talismans of Merit			
7887	Talismans of Merit			
7888	Talismans of Merit			
7889	Coarse Weightstone	60	1	
7890	Heavy Grinding Stone	60	10	
7891	Green Iron Bracers	60	20	
7892	Big Black Mace	60	30	
7893	Rituals of Strength			
7894	Copper Modulator	60	1	
7895	Whirring Bronze Gizmo	60	10	
7896	Green Fireworks	60	20	
7897	Mechanical Repair Kits	60	30	
7898	Thorium Widget			
7899	Small Furry Paws	60	1	
7900	Torn Bear Pelts	60	10	
7901	Soft Bushy Tails	60	20	
7902	Vibrant Plumes	60	30	
7903	Evil Bat Eyes			
7904	<UNUSED>	60	6	
7905	The Darkmoon Faire			
7906	Darkmoon Cards - Beasts	0	0	
7907	Darkmoon Beast Deck	55	1	
7908	Arena Master			
7921	Talismans of Merit			
7922	Mark of Honor			
7923	Mark of Honor			
7924	Mark of Honor			
7925	Mark of Honor			
7926	The Darkmoon Faire			
7927	Darkmoon Portals Deck	55	1	
7928	Darkmoon Warlords Deck	55	1	
7929	Darkmoon Elementals Deck	55	1	
7930	5 Tickets - Darkmoon Flower			
7931	5 Tickets - Minor Darkmoon Prize			
7932	12 Tickets - Lesser Darkmoon Prize			
7933	40 Tickets - Greater Darkmoon Prize			
7934	50 Tickets - Darkmoon Storage Box			
7935	10 Tickets - Last Month's Mutton			
7936	50 Tickets - Last Year's Mutton			
7937	Your Fortune Awaits You...	60	10	
7938	Your Fortune Awaits You...	60	10	
7939	More Dense Grinding Stones			
7940	1200 Tickets - Orb of the Darkmoon			
7941	More Armor Kits			
7942	More Thorium Widgets			
7943	More Bat Eyes			
7944	Your Fortune Awaits You...	60	10	
7945	Your Fortune Awaits You...	60	10	
7946	Spawn of Jubjub	1	1	
7961	Waskily Wabbits!			
7962	Wabbit Pelts			
7981	1200 Tickets - Amulet of the Darkmoon			
8001	Zombie Cleansing			
8021	Redeem iCoke Prize Voucher	60	1	
8022	Redeem iCoke Prize Voucher	60	1	
8023	Redeem iCoke Prize Voucher	60	1	
8024	Redeem iCoke Prize Voucher	60	1	
8025	Redeem iCoke Prize Voucher	60	1	
8026	Redeem iCoke Prize Voucher	60	1	
8041	Strength of Mount Mugamba			
8042	Strength of Mount Mugamba			
8043	Strength of Mount Mugamba			
8044	The Rage of Mugamba			
8045	The Heathen's Brand			
8046	The Heathen's Brand			
8047	The Heathen's Brand			
8048	The Hero's Brand			
8049	The Eye of Zuldazar			
8050	The Eye of Zuldazar			
8051	The Eye of Zuldazar			
8052	The All-Seeing Eye of Zuldazar			
8053	Paragons of Power: The Freethinker's Armguards			
8054	Paragons of Power: The Freethinker's Belt			
8055	Paragons of Power: The Freethinker's Breastplate			
8056	Paragons of Power: The Augur's Bracers			
8057	Paragons of Power: The Haruspex's Bracers			
8058	Paragons of Power: The Vindicator's Armguards			
8059	Paragons of Power: The Demoniac's Wraps			
8060	Paragons of Power: The Illusionist's Wraps			
8061	Paragons of Power: The Confessor's Wraps			
8062	Paragons of Power: The Predator's Bracers			
8063	Paragons of Power: The Madcap's Bracers			
8064	Paragons of Power: The Haruspex's Belt			
8065	Paragons of Power: The Haruspex's Tunic			
8066	Paragons of Power: The Predator's Belt			
8067	Paragons of Power: The Predator's Mantle			
8068	Paragons of Power: The Illusionist's Mantle			
8069	Paragons of Power: The Illusionist's Robes			
8070	Paragons of Power: The Confessor's Bindings			
8071	Paragons of Power: The Confessor's Mantle			
8072	Paragons of Power: The Madcap's Mantle			
8073	Paragons of Power: The Madcap's Tunic			
8074	Paragons of Power: The Augur's Belt			
8075	Paragons of Power: The Augur's Hauberk			
8076	Paragons of Power: The Demoniac's Mantle			
8077	Paragons of Power: The Demoniac's Robes			
8078	Paragons of Power: The Vindicator's Belt			
8079	Paragons of Power: The Vindicator's Breastplate			
8080	Arathi Basin Resources!			
8081	More Resource Crates			
8101	The Pebble of Kajaro			
8102	The Pebble of Kajaro			
8103	The Pebble of Kajaro			
8104	The Jewel of Kajaro			
8105	The Battle for Arathi Basin!			
8106	Kezan's Taint			
8107	Kezan's Taint			
8108	Kezan's Taint			
8109	Kezan's Unstoppable Taint			
8110	Enchanted South Seas Kelp			
8111	Enchanted South Seas Kelp			
8112	Enchanted South Seas Kelp			
8113	Pristine Enchanted South Seas Kelp			
8114	Control Four Bases			
8115	Control Five Bases			
8116	Vision of Voodress			
8117	Vision of Voodress			
8118	Vision of Voodress			
8119	The Unmarred Vision of Voodress			
8120	The Battle for Arathi Basin!			
8121	Take Four Bases			
8122	Take Five Bases			
8123	Cut Arathor Supply Lines			
8124	More Resource Crates			
8141	Zandalarian Shadow Talisman			
8142	Zandalarian Shadow Talisman			
8143	Zandalarian Shadow Talisman			
8144	Zandalarian Shadow Mastery Talisman			
8145	The Maelstrom's Tendril			
8146	The Maelstrom's Tendril			
8147	The Maelstrom's Tendril			
8148	Maelstrom's Wrath			
8149	Honoring a Hero	60	30	
8150	Honoring a Hero	60	30	
8151	The Hunter's Charm	52	50	
8153	Courser Antlers	52	50	
8154	Arathi Basin Resources!			
8155	Arathi Basin Resources!			
8156	Arathi Basin Resources!			
8157	More Resource Crates			
8158	More Resource Crates			
8159	More Resource Crates			
8160	Cut Arathor Supply Lines			
8161	Cut Arathor Supply Lines			
8162	Cut Arathor Supply Lines			
8163	More Resource Crates			
8164	More Resource Crates			
8165	More Resource Crates			
8166	The Battle for Arathi Basin!			
8167	The Battle for Arathi Basin!			
8168	The Battle for Arathi Basin!			
8169	The Battle for Arathi Basin!			
8170	The Battle for Arathi Basin!			
8171	The Battle for Arathi Basin!			
8181	Confront Yeh'kinya			
8182	The Hand of Rastakhan			
8183	The Heart of Hakkar			
8184	Presence of Might			
8185	Syncretist's Sigil			
8186	Death's Embrace			
8187	Falcon's Call			
8188	Vodouisant's Vigilant Embrace			
8189	Presence of Sight			
8190	Hoodoo Hex			
8191	Prophetic Aura			
8192	Animist's Caress			
8193	Master Angler	60	1	
8194	Apprentice Angler			
8195	Zulian, Razzashi, and Hakkari Coins			
8196	Essence Mangoes			
8201	A Collection of Heads			
8221	Rare Fish - Keefer's Angelfish	60	1	
8222	Glowing Scorpid Blood			
8223	More Glowing Scorpid Blood			
8224	Rare Fish - Dezian Queenfish	60	1	
8225	Rare Fish - Brownell's Blue Striped Racer	60	1	
8227	Nat's Measuring Tape			
8228	Could I get a Fishing Flier?	60	35	
8229	Could I get a Fishing Flier?	60	35	
8230	Collin's Test Quest	0	0	
8231	Wavethrashing	52	50	
8232	The Green Drake	52	50	
8233	A Simple Request	52	50	
8234	Sealed Azure Bag	52	50	
8235	Encoded Fragments	52	50	
8236	The Azure Key	52	50	
8237	REUSE			
8238	Gurubashi, Vilebranch, and Witherbark Coins			
8239	Sandfury, Skullsplitter, and Bloodscalp Coins			
8240	A Bijou for Zanza			
8241	Restoring Fiery Flux Supplies via Iron			
8242	Restoring Fiery Flux Supplies via Heavy Leather			
8243	Zanza's Potent Potables			
8246	Signets of the Zandalar			
8247	<UNUSED>	0	0	
8248	<UNUSED>	0	0	
8249	Junkboxes Needed	60	50	
8250	Magecraft	52	50	
8251	Magic Dust	52	50	
8252	The Siren's Coral	52	50	
8253	Destroy Morphaz	52	50	
8254	Cenarion Aid	52	50	
8255	Of Coursers We Know	52	50	
8256	The Ichor of Undeath	52	50	
8257	Blood of Morphaz	52	50	
8258	The Darkreaver Menace			
8259	A More Fitting Reward			
8260	Arathor Basic Care Package			
8261	Arathor Standard Care Package			
8262	Arathor Advanced Care Package			
8263	Defiler's Basic Care Package			
8264	Defiler's Standard Care Package			
8265	Defiler's Advanced Care Package			
8266	Ribbons of Sacrifice			
8267	Ribbons of Sacrifice			
8268	Ribbons of Sacrifice			
8269	Ribbons of Sacrifice			
8270	test copy quest	0	0	
8271	Hero of the Stormpike			
8272	Hero of the Frostwolf			
8273	Oran's Gratitude			
8274	Test Kill Quest	5	1	
8275	Taking Back Silithus			
8276	Taking Back Silithus			
8277	Deadly Desert Venom			
8278	Noggle's Last Hope			
8279	The Twilight Lexicon			
8280	Securing the Supply Lines			
8281	Stepping Up Security			
8282	Noggle's Lost Satchel			
8283	Wanted - Deathclasp, Terror of the Sands			
8284	The Twilight Mystery			
8285	The Deserter			
8286	What Tomorrow Brings			
8287	A Terrible Purpose			
8288	Only One May Rise			
8289	Talismans of Merit			
8290	Vanquish the Invaders			
8291	Vanquish the Invaders!			
8292	Talismans of Merit			
8293	Mark of Honor			
8294	Quell the Silverwing Usurpers			
8295	Quell the Silverwing Usurpers			
8296	Mark of Honor			
8297	Arathi Basin Resources!			
8298	More Resource Crates			
8299	Cut Arathor Supply Lines			
8300	More Resource Crates			
8301	The Path of the Righteous			
8302	The Hand of the Righteous			
8303	Anachronos			
8304	Dearest Natalia			
8305	Long Forgotten Memories			
8306	Into The Maw of Madness			
8307	Desert Recipe	57	54	
8308	Brann Bronzebeard's Lost Letter			
8309	Glyph Chasing			
8310	Breaking the Code			
8311	Hallow's End Treats for Jesper!	60	10	
8312	Hallow's End Treats for Spoops!	60	10	
8313	Sharing the Knowledge			
8314	Unraveling the Mystery			
8315	The Calling			
8316	Armaments of War			
8317	Kitchen Assistance			
8318	Secret Communication			
8319	Encrypted Twilight Texts			
8320	Twilight Geolords			
8321	Vyral the Vile			
8322	Rotten Eggs	60	30	
8323	True Believers			
8324	Still Believing			
8331	Aurel Goldleaf			
8332	Dukes of the Council			
8333	Medallion of Station			
8341	Lords of the Council			
8342	Twilight Ring of Lordship			
8343	Goldleaf's Discovery			
8348	Signet of the Dukes			
8349	Bor Wildmane			
8351	Bor Wishes to Speak			
8352	Scepter of the Council			
8353	Chicken Clucking for a Mint	60	10	
8354	Chicken Clucking for a Mint	60	10	
8355	Incoming Gumdrop	60	10	
8356	Flexing for Nougat	60	10	
8357	Dancing for Marzipan	60	10	
8358	Incoming Gumdrop	60	10	
8359	Flexing for Nougat	60	10	
8360	Dancing for Marzipan	60	10	
8361	Abyssal Contacts			
8362	Abyssal Crests			
8363	Abyssal Signets			
8364	Abyssal Scepters			
8365	Pirate Hats Ahoy!			
8366	Southsea Shakedown			
8367	For Great Honor			
8368	Battle of Warsong Gulch			
8369	Invaders of Alterac Valley			
8370	Conquering Arathi Basin			
8371	Concerted Efforts			
8372	Fight for Warsong Gulch			
8373	The Power of Pine	60	25	
8374	Claiming Arathi Basin			
8375	Remember Alterac Valley!			
8376	Armaments of War			
8377	Armaments of War			
8378	Armaments of War			
8379	Armaments of War			
8380	Armaments of War			
8381	Armaments of War			
8382	Armaments of War			
8383	Remember Alterac Valley!			
8384	Claiming Arathi Basin			
8385	Concerted Efforts			
8386	Fight for Warsong Gulch			
8387	Invaders of Alterac Valley			
8388	For Great Honor			
8389	Battle of Warsong Gulch			
8390	Conquering Arathi Basin			
8391	Claiming Arathi Basin			
8392	Claiming Arathi Basin			
8393	Claiming Arathi Basin			
8394	Claiming Arathi Basin			
8395	Claiming Arathi Basin			
8396	Claiming Arathi Basin			
8397	Claiming Arathi Basin			
8398	Claiming Arathi Basin			
8399	Fight for Warsong Gulch			
8400	Fight for Warsong Gulch			
8401	Fight for Warsong Gulch			
8402	Fight for Warsong Gulch			
8403	Fight for Warsong Gulch			
8404	Fight for Warsong Gulch	29	20	
8405	Fight for Warsong Gulch	39	30	
8406	Fight for Warsong Gulch	49	40	
8407	Fight for Warsong Gulch			
8408	Fight for Warsong Gulch			
8409	Ruined Kegs			
8410	Elemental Mastery	52	50	
8411	Mastering the Elements	52	50	
8412	Spirit Totem	52	50	
8413	Da Voodoo	52	50	
8414	Dispelling Evil	52	50	
8415	Chillwind Point	52	50	
8416	Inert Scourgestones	52	50	
8417	A Troubled Spirit	52	50	
8418	Forging the Mightstone	52	50	
8419	An Imp's Request	52	50	
8420	Hot and Itchy	52	50	
8421	The Wrong Stuff	52	50	
8422	Trolls of a Feather	52	50	
8423	Warrior Kinship	52	50	
8424	War on the Shadowsworn	52	50	
8425	Voodoo Feathers	52	50	
8426	Battle of Warsong Gulch			
8427	Battle of Warsong Gulch			
8428	Battle of Warsong Gulch			
8429	Battle of Warsong Gulch			
8430	Battle of Warsong Gulch			
8431	Battle of Warsong Gulch			
8432	Battle of Warsong Gulch			
8433	Battle of Warsong Gulch			
8434	Battle of Warsong Gulch			
8435	Battle of Warsong Gulch			
8436	Conquering Arathi Basin			
8437	Conquering Arathi Basin			
8438	Conquering Arathi Basin			
8439	Conquering Arathi Basin			
8440	Conquering Arathi Basin			
8441	Conquering Arathi Basin			
8442	Conquering Arathi Basin			
8443	Conquering Arathi Basin			
8444	<NYI> <TXT> gossip shade of ambermoon			
8445	<NYI> <TXT> gossip shade of ambermoon			
8446	Shrouded in Nightmare			
8447	Waking Legends			
8458	<UNUSED>			
8459	<UNUSED>	1	1	
8460	Timbermaw Ally			
8461	Deadwood of the North			
8462	Speak to Nafien			
8464	Winterfall Activity			
8465	Speak to Salfa			
8466	Feathers for Grazle			
8467	Feathers for Nafien			
8469	Beads for Salfa			
8470	Deadwood Ritual Totem			
8471	Winterfall Ritual Totem			
8481	The Root of All Evil			
8484	The Brokering of Peace			
8485	The Brokering of Peace			
8492	The Alliance Needs Copper Bars!	60	1	
8493	The Alliance Needs More Copper Bars!			
8494	The Alliance Needs Iron Bars!	60	1	
8495	The Alliance Needs More Iron Bars!			
8496	Bandages for the Field			
8497	Desert Survival Kits			
8498	Twilight Battle Orders			
8499	The Alliance Needs Thorium Bars!	60	1	
8500	The Alliance Needs More Thorium Bars!			
8501	Target: Hive'Ashi Stingers			
8502	Target: Hive'Ashi Workers			
8503	The Alliance Needs Stranglekelp!	60	1	
8504	The Alliance Needs More Stranglekelp!			
8505	The Alliance Needs Purple Lotus!	60	1	
8506	The Alliance Needs More Purple Lotus!			
8507	Field Duty			
8508	Field Duty Papers			
8509	The Alliance Needs Arthas' Tears!	60	1	
8510	The Alliance Needs More Arthas' Tears!			
8511	The Alliance Needs Light Leather!	60	1	
8512	The Alliance Needs More Light Leather!			
8513	The Alliance Needs Medium Leather!	60	1	
8514	The Alliance Needs More Medium Leather!			
8515	The Alliance Needs Thick Leather!	60	1	
8516	The Alliance Needs More Thick Leather!			
8517	The Alliance Needs Linen Bandages!	60	1	
8518	The Alliance Needs More Linen Bandages!			
8519	A Pawn on the Eternal Board			
8520	The Alliance Needs Silk Bandages!	60	1	
8521	The Alliance Needs More Silk Bandages!			
8522	The Alliance Needs Runecloth Bandages!	60	1	
8523	The Alliance Needs More Runecloth Bandages!			
8524	The Alliance Needs Rainbow Fin Albacore!	60	1	
8525	The Alliance Needs More Rainbow Fin Albacore!			
8526	The Alliance Needs Roast Raptor!	60	1	
8527	The Alliance Needs More Roast Raptor!			
8528	The Alliance Needs Spotted Yellowtail!	60	1	
8529	The Alliance Needs More Spotted Yellowtail!			
8530	The Alliance Needs Singed Corestones!	60	1	
8532	The Horde Needs Copper Bars!	60	1	
8533	The Horde Needs More Copper Bars!			
8534	Hive'Zora Scout Report			
8535	Hoary Templar			
8536	Earthen Templar			
8537	Crimson Templar			
8538	The Four Dukes			
8539	Target: Hive'Zora Hive Sisters			
8540	Boots for the Guard			
8541	Grinding Stones for the Guard			
8542	The Horde Needs Tin Bars!	60	1	
8543	The Horde Needs More Tin Bars!			
8544	Conqueror's Spaulders			
8545	The Horde Needs Mithril Bars!	60	1	
8546	The Horde Needs More Mithril Bars!			
8548	Volunteer's Battlegear			
8549	The Horde Needs Peacebloom!	60	1	
8550	The Horde Needs More Peacebloom!			
8551	The Captain's Chest			
8552	The Monogrammed Sash			
8553	The Captain's Cutlass			
8554	Facing Negolash			
8555	The Charge of the Dragonflights			
8556	Signet of Unyielding Strength			
8557	Drape of Unyielding Strength			
8558	Sickle of Unyielding Strength			
8559	Conqueror's Greaves			
8560	Conqueror's Legguards			
8561	Conqueror's Crown			
8562	Conqueror's Breastplate			
8565	Past Victories in Arathi	1	1	
8566	Past Victories in Arathi	1	1	
8567	Past Victories in Warsong Gulch	1	1	
8568	Past Victories in Warsong Gulch	1	1	
8569	Past Efforts in Warsong Gulch	1	1	
8570	Past Efforts in Warsong Gulch	1	1	
8572	Veteran's Battlegear			
8573	Champion's Battlegear			
8574	Stalwart's Battlegear			
8575	Azuregos's Magical Ledger			
8576	Translating the Ledger			
8577	Stewvul, Ex-B.F.F.			
8578	Scrying Goggles? No Problem!			
8579	Mortal Champions			
8580	The Horde Needs Firebloom!	60	1	
8581	The Horde Needs More Firebloom!			
8582	The Horde Needs Purple Lotus!	60	1	
8583	The Horde Needs More Purple Lotus!			
8584	Never Ask Me About My Business			
8585	The Isle of Dread!			
8586	Dirge's Kickin' Chimaerok Chops			
8587	Return to Narain			
8588	The Horde Needs Heavy Leather!	60	1	
8589	The Horde Needs More Heavy Leather!			
8590	The Horde Needs Thick Leather!	60	1	
8591	The Horde Needs More Thick Leather!			
8592	Tiara of the Oracle			
8593	Trousers of the Oracle			
8594	Mantle of the Oracle			
8595	Mortal Champions			
8596	Footwraps of the Oracle			
8597	Draconic for Dummies			
8598	rAnS0m			
8599	Love Song for Narain			
8600	The Horde Needs Rugged Leather!	60	1	
8601	The Horde Needs More Rugged Leather!			
8602	Stormcaller's Pauldrons			
8603	Vestments of the Oracle			
8604	The Horde Needs Wool Bandages!	60	1	
8605	The Horde Needs More Wool Bandages!			
8606	Decoy!			
8607	The Horde Needs Mageweave Bandages!	60	1	
8608	The Horde Needs More Mageweave Bandages!			
8609	The Horde Needs Runecloth Bandages!	60	1	
8610	The Horde Needs More Runecloth Bandages!			
8611	The Horde Needs Lean Wolf Steaks!	60	1	
8612	The Horde Needs More Lean Wolf Steaks!			
8613	The Horde Needs Spotted Yellowtail!	60	1	
8614	The Horde Needs More Spotted Yellowtail!			
8615	The Horde Needs Baked Salmon!	60	1	
8616	The Horde Needs More Baked Salmon!			
8617	The Horde Needs Singed Corestones!	60	1	
8619	Morndeep the Elder	60	1	
8620	The Only Prescription			
8621	Stormcaller's Footguards			
8622	Stormcaller's Hauberk			
8623	Stormcaller's Diadem			
8624	Stormcaller's Leggings			
8625	Enigma Shoulderpads			
8626	Striker's Footguards			
8627	Avenger's Breastplate			
8628	Avenger's Crown			
8629	Avenger's Legguards			
8630	Avenger's Pauldrons			
8631	Enigma Leggings			
8632	Enigma Circlet			
8633	Enigma Robes			
8634	Enigma Boots			
8635	Splitrock the Elder	60	1	
8636	Rumblerock the Elder	60	1	
8637	Deathdealer's Boots			
8638	Deathdealer's Vest			
8639	Deathdealer's Helm			
8640	Deathdealer's Leggings			
8641	Deathdealer's Spaulders			
8642	Silvervein the Elder	60	1	
8643	Highpeak the Elder	60	1	
8644	Stonefort the Elder	60	1	
8645	Obsidian the Elder	60	1	
8646	Hammershout the Elder	60	1	
8647	Bellowrage the Elder	60	1	
8648	Darkcore the Elder	60	1	
8649	Stormbrow the Elder	60	1	
8650	Snowcrown the Elder	60	1	
8651	Ironband the Elder	60	1	
8652	Graveborn the Elder	60	1	
8653	Goldwell the Elder	60	1	
8654	Primestone the Elder	60	1	
8655	Avenger's Greaves			
8656	Striker's Hauberk			
8657	Striker's Diadem			
8658	Striker's Leggings			
8659	Striker's Pauldrons			
8660	Doomcaller's Footwraps			
8661	Doomcaller's Robes			
8662	Doomcaller's Circlet			
8663	Doomcaller's Trousers			
8664	Doomcaller's Mantle			
8665	Genesis Boots			
8666	Genesis Vest			
8667	Genesis Helm			
8668	Genesis Trousers			
8669	Genesis Shoulderpads			
8670	Runetotem the Elder	60	1	
8671	Ragetotem the Elder	60	1	
8672	Stonespire the Elder	60	1	
8673	Bloodhoof the Elder	60	1	
8674	Winterhoof the Elder	60	1	
8675	Skychaser the Elder	60	1	
8676	Wildmane the Elder	60	1	
8677	Darkhorn the Elder	60	1	
8678	Proudhorn the Elder	60	1	
8679	Grimtotem the Elder	60	1	
8680	Windtotem the Elder	60	1	
8681	Thunderhorn the Elder	60	1	
8682	Skyseer the Elder	60	1	
8683	Dawnstrider the Elder	60	1	
8684	Dreamseer the Elder	60	1	
8685	Mistwalker the Elder	60	1	
8686	High Mountain the Elder	60	1	
8687	Target: Hive'Zora Tunnelers			
8688	Windrun the Elder	60	1	
8689	Shroud of Infinite Wisdom			
8690	Cloak of the Gathering Storm			
8691	Drape of Vaulted Secrets			
8692	Cloak of Unending Life			
8693	Cloak of Veiled Shadows			
8694	Shroud of Unspoken Names			
8695	Cape of Eternal Justice			
8696	Cloak of the Unseen Path			
8697	Ring of Infinite Wisdom			
8698	Ring of the Gathering Storm			
8699	Band of Vaulted Secrets			
8700	Band of Unending Life			
8701	Band of Veiled Shadows			
8702	Ring of Unspoken Names			
8703	Ring of Eternal Justice			
8704	Signet of the Unseen Path			
8705	Gavel of Infinite Wisdom			
8706	Hammer of the Gathering Storm			
8707	Blade of Vaulted Secrets			
8708	Mace of Unending Life			
8709	Dagger of Veiled Shadows			
8710	Kris of Unspoken Names			
8711	Blade of Eternal Justice			
8712	Scythe of the Unseen Path			
8713	Starsong the Elder	60	1	
8714	Moonstrike the Elder	60	1	
8715	Bladeleaf the Elder	60	1	
8716	Starglade the Elder	60	1	
8717	Moonwarden the Elder	60	1	
8718	Bladeswift the Elder	60	1	
8719	Bladesing the Elder	60	1	
8720	Skygleam the Elder	60	1	
8721	Starweave the Elder	60	1	
8722	Meadowrun the Elder	60	1	
8723	Nightwind the Elder	60	1	
8724	Morningdew the Elder	60	1	
8725	Riversong the Elder	60	1	
8726	Brightspear the Elder	60	1	
8727	Farwhisper the Elder	60	1	
8728	The Good News and The Bad News			
8729	The Wrath of Neptulon			
8730	Nefarius's Corruption			
8731	Field Duty			
8732	Field Duty Papers			
8733	Eranikus, Tyrant of the Dream			
8734	Tyrande and Remulos			
8735	The Nightmare's Corruption			
8736	The Nightmare Manifests			
8737	Azure Templar			
8738	Hive'Regal Scout Report			
8739	Hive'Ashi Scout Report			
8740	Twilight Marauders			
8741	The Champion Returns			
8742	The Might of Kalimdor			
8743	Bang a Gong!			
8744	A Carefully Wrapped Present	1	1	
8745	Treasure of the Timeless One			
8746	Metzen the Reindeer			
8747	The Path of the Protector			
8748	The Path of the Protector			
8749	The Path of the Protector			
8750	The Path of the Protector			
8751	The Protector of Kalimdor			
8752	The Path of the Conqueror			
8753	The Path of the Conqueror			
8754	The Path of the Conqueror			
8755	The Path of the Conqueror			
8756	The Qiraji Conqueror			
8757	The Path of the Invoker			
8758	The Path of the Invoker			
8759	The Path of the Invoker			
8760	The Path of the Invoker			
8761	The Grand Invoker			
8762	Metzen the Reindeer			
8763	The Hero of the Day			
8764	The Changing of Paths - Protector No More			
8765	The Changing of Paths - Invoker No More			
8766	The Changing of Paths - Conqueror No More			
8767	A Gently Shaken Gift	1	1	
8768	A Gaily Wrapped Present	20	20	
8769	A Ticking Present			
8770	Target: Hive'Ashi Defenders			
8771	Target: Hive'Ashi Sandstalkers			
8772	Target: Hive'Zora Waywatchers			
8773	Target: Hive'Zora Reavers			
8774	Target: Hive'Regal Ambushers			
8775	Target: Hive'Regal Spitfires			
8776	Target: Hive'Regal Slavemakers			
8777	Target: Hive'Regal Burrowers			
8778	The Ironforge Brigade Needs Explosives!			
8779	Scrying Materials			
8780	Armor Kits for the Field			
8781	Arms for the Field			
8782	Uniform Supplies			
8783	Extraordinary Materials			
8784	Secrets of the Qiraji			
8785	The Orgrimmar Legion Needs Mojo!			
8786	Arms for the Field			
8787	Armor Kits for the Field			
8788	A Gently Shaken Gift			
8789	Imperial Qiraji Armaments			
8790	Imperial Qiraji Regalia			
8791	The Fall of Ossirian			
8792	The Horde Needs Your Help!	60	1	
8793	The Horde Needs Your Help!	60	1	
8794	The Horde Needs Your Help!	60	1	
8795	The Alliance Needs Your Help!	60	1	
8796	The Alliance Needs Your Help!	60	1	
8797	The Alliance Needs Your Help!	60	1	
8798	A Yeti of Your Own			
8799	The Hero of the Day			
8800	Cenarion Battlegear			
8801	C'Thun's Legacy			
8802	The Savior of Kalimdor			
8803	A Festive Gift	10	10	
8804	Desert Survival Kits			
8805	Boots for the Guard			
8806	Grinding Stones for the Guard			
8807	Scrying Materials			
8808	Uniform Supplies			
8809	Extraordinary Materials			
8810	Bandages for the Field			
8811	One Commendation Signet	60	1	
8812	One Commendation Signet	60	1	
8813	One Commendation Signet	60	1	
8814	One Commendation Signet	60	1	
8815	One Commendation Signet	60	1	
8816	One Commendation Signet	60	1	
8817	One Commendation Signet	60	1	
8818	One Commendation Signet	60	1	
8819	Ten Commendation Signets	60	1	
8820	Ten Commendation Signets	60	1	
8821	Ten Commendation Signets	60	1	
8822	Ten Commendation Signets	60	1	
8823	Ten Commendation Signets	60	1	
8824	Ten Commendation Signets	60	1	
8825	Ten Commendation Signets	60	1	
8826	Ten Commendation Signets	60	1	
8827	Winter's Presents	1	1	
8828	Winter's Presents	1	1	
8829	The Ultimate Deception			
8830	One Commendation Signet	60	1	
8831	Ten Commendation Signets	60	1	
8832	One Commendation Signet	60	1	
8833	Ten Commendation Signets	60	1	
8834	One Commendation Signet	60	1	
8835	Ten Commendation Signets	60	1	
8836	One Commendation Signet	60	1	
8837	Ten Commendation Signets	60	1	
8838	One Commendation Signet	60	1	
8839	Ten Commendation Signets	60	1	
8840	One Commendation Signet	60	1	
8841	Ten Commendation Signets	60	1	
8842	One Commendation Signet	60	1	
8843	Ten Commendation Signets	60	1	
8844	One Commendation Signet	60	1	
8845	Ten Commendation Signets	60	1	
8846	Five Signets for War Supplies	19	10	
8847	Ten Signets for War Supplies	29	20	
8848	Fifteen Signets for War Supplies	39	30	
8849	Twenty Signets for War Supplies			
8850	Thirty Signets for War Supplies			
8851	Five Signets for War Supplies	19	10	
8852	Ten Signets for War Supplies	29	20	
8853	Fifteen Signets for War Supplies	39	30	
8854	Twenty Signets for War Supplies	49	40	
8855	Thirty Signets for War Supplies			
8856	Desert Survival Kits			
8857	Secrets of the Colossus - Ashi			
8858	Secrets of the Colossus - Regal			
8859	Secrets of the Colossus - Zora			
8860	New Year Celebrations!	60	1	
8861	New Year Celebrations!	60	1	
8862	Elune's Candle	60	10	
8863	Festival Dumplings			
8864	Festive Lunar Dresses			
8865	Festive Lunar Pant Suits			
8866	Bronzebeard the Elder	60	1	
8867	Lunar Fireworks	60	1	
8868	Elune's Blessing			
8869	Sweet Serenity			
8870	The Lunar Festival	60	1	
8871	The Lunar Festival	60	1	
8872	The Lunar Festival	60	1	
8873	The Lunar Festival	60	1	
8874	The Lunar Festival	60	1	
8875	The Lunar Festival	60	1	
8876	Small Rockets			
8877	Firework Launcher			
8878	Festive Recipes			
8879	Large Rockets			
8880	Cluster Rockets			
8881	Large Cluster Rockets			
8882	Cluster Launcher			
8883	Valadar Starsong			
8893	The Super Egg-O-Matic			
8897	Dearest Colara,	60	1	
8898	Dearest Colara,	60	1	
8899	Dearest Colara,	60	1	
8900	Dearest Elenia,	60	1	
8901	Dearest Elenia,	60	1	
8902	Dearest Elenia,	60	1	
8903	Dangerous Love	60	1	
8904	Dangerous Love	60	1	
8905	An Earnest Proposition			
8906	An Earnest Proposition			
8907	An Earnest Proposition			
8908	An Earnest Proposition			
8909	An Earnest Proposition			
8910	An Earnest Proposition			
8911	An Earnest Proposition			
8912	An Earnest Proposition			
8913	An Earnest Proposition			
8914	An Earnest Proposition			
8915	An Earnest Proposition			
8916	An Earnest Proposition			
8917	An Earnest Proposition			
8918	An Earnest Proposition			
8919	An Earnest Proposition			
8920	An Earnest Proposition			
8921	The Ectoplasmic Distiller			
8922	A Supernatural Device			
8923	A Supernatural Device			
8924	Hunting for Ectoplasm			
8925	A Portable Power Source			
8926	Just Compensation			
8927	Just Compensation			
8928	A Shifty Merchant			
8929	In Search of Anthion			
8930	In Search of Anthion			
8931	Just Compensation			
8932	Just Compensation			
8933	Just Compensation			
8934	Just Compensation			
8935	Just Compensation			
8936	Just Compensation			
8937	Just Compensation			
8938	Just Compensation			
8939	Just Compensation			
8940	Just Compensation			
8941	Just Compensation			
8942	Just Compensation			
8943	Just Compensation			
8944	Just Compensation			
8945	Dead Man's Plea			
8946	Proof of Life			
8947	Anthion's Strange Request			
8948	Anthion's Old Friend			
8949	Falrin's Vendetta			
8950	The Instigator's Enchantment			
8951	Anthion's Parting Words			
8952	Anthion's Parting Words			
8953	Anthion's Parting Words			
8954	Anthion's Parting Words			
8955	Anthion's Parting Words			
8956	Anthion's Parting Words			
8957	Anthion's Parting Words			
8958	Anthion's Parting Words			
8959	Anthion's Parting Words			
8960	Bodley's Unfortunate Fate			
8961	Three Kings of Flame			
8962	Components of Importance			
8963	Components of Importance			
8964	Components of Importance			
8965	Components of Importance			
8966	The Left Piece of Lord Valthalak's Amulet			
8967	The Left Piece of Lord Valthalak's Amulet			
8968	The Left Piece of Lord Valthalak's Amulet			
8969	The Left Piece of Lord Valthalak's Amulet			
8970	I See Alcaz Island In Your Future...			
8971	REUSE	10	1	
8972	REUSE	10	1	
8973	REUSE	10	1	
8974	REUSE	10	1	
8975	REUSE	10	1	
8976	REUSE	10	1	
8977	Return to Deliana			
8978	Return to Mokvar			
8979	Fenstad's Hunch			
8980	Zinge's Assessment			
8981	Gift Giving	60	1	
8982	Tracing the Source			
8983	Tracing the Source			
8984	The Source Revealed			
8985	More Components of Importance			
8986	More Components of Importance			
8987	More Components of Importance			
8988	More Components of Importance			
8989	The Right Piece of Lord Valthalak's Amulet			
8990	The Right Piece of Lord Valthalak's Amulet			
8991	The Right Piece of Lord Valthalak's Amulet			
8992	The Right Piece of Lord Valthalak's Amulet			
8993	Gift Giving	60	1	
8994	Final Preparations			
8995	Mea Culpa, Lord Valthalak			
8996	Return to Bodley			
8997	Back to the Beginning			
8998	Back to the Beginning			
8999	Saving the Best for Last			
9000	Saving the Best for Last			
9001	Saving the Best for Last			
9002	Saving the Best for Last			
9003	Saving the Best for Last			
9004	Saving the Best for Last			
9005	Saving the Best for Last			
9006	Saving the Best for Last			
9007	Saving the Best for Last			
9008	Saving the Best for Last			
9009	Saving the Best for Last			
9010	Saving the Best for Last			
9011	Saving the Best for Last			
9012	Saving the Best for Last			
9013	Saving the Best for Last			
9014	Saving the Best for Last			
9015	The Challenge			
9016	Anthion's Parting Words			
9017	Anthion's Parting Words			
9018	Anthion's Parting Words			
9019	Anthion's Parting Words			
9020	Anthion's Parting Words			
9021	Anthion's Parting Words			
9022	Anthion's Parting Words			
9023	The Perfect Poison			
9024	Aristan's Hunch			
9025	Morgan's Discovery			
9026	Tracing the Source			
9027	Tracing the Source			
9028	The Source Revealed			
9029	A Bubbling Cauldron			
9030	Anthion's Parting Words			
9032	Bodley's Unfortunate Fate			
9033	Echoes of War			
9034	Dreadnaught Breastplate			
9036	Dreadnaught Legplates			
9037	Dreadnaught Helmet			
9038	Dreadnaught Pauldrons			
9039	Dreadnaught Sabatons			
9040	Dreadnaught Gauntlets			
9041	Dreadnaught Waistguard			
9042	Dreadnaught Bracers			
9043	Redemption Tunic			
9044	Redemption Legguards			
9045	Redemption Headpiece			
9046	Redemption Spaulders			
9047	Redemption Boots			
9048	Redemption Handguards			
9049	Redemption Girdle			
9050	Redemption Wristguards			
9051	Toxic Test	52	50	
9052	Bloodpetal Poison	52	50	
9053	A Better Ingredient	52	50	
9054	Cryptstalker Tunic			
9055	Cryptstalker Legguards			
9056	Cryptstalker Headpiece			
9057	Cryptstalker Spaulders			
9058	Cryptstalker Boots			
9059	Cryptstalker Handguards			
9060	Cryptstalker Girdle			
9061	Cryptstalker Wristguards			
9063	Torwa Pathfinder	52	50	
9065	The "Chow" Quest (123)aa			
9068	Earthshatter Tunic			
9069	Earthshatter Legguards			
9070	Earthshatter Headpiece			
9071	Earthshatter Spaulders			
9072	Earthshatter Boots			
9073	Earthshatter Handguards			
9074	Earthshatter Girdle			
9075	Earthshatter Wristguards			
9077	Bonescythe Breastplate			
9078	Bonescythe Legplates			
9079	Bonescythe Helmet			
9080	Bonescythe Pauldrons			
9081	Bonescythe Sabatons			
9082	Bonescythe Gauntlets			
9083	Bonescythe Waistguard			
9084	Bonescythe Bracers			
9085	Shadows of Doom	60	50	
9086	Dreamwalker Tunic			
9087	Dreamwalker Legguards			
9088	Dreamwalker Headpiece			
9089	Dreamwalker Spaulders			
9090	Dreamwalker Boots			
9091	Dreamwalker Handguards			
9092	Dreamwalker Girdle			
9093	Dreamwalker Wristguards			
9094	Argent Dawn Gloves			
9095	Frostfire Robe			
9096	Frostfire Leggings			
9097	Frostfire Circlet			
9098	Frostfire Shoulderpads			
9099	Frostfire Sandals			
9100	Frostfire Gloves			
9101	Frostfire Belt			
9102	Frostfire Bindings			
9103	Plagueheart Robe			
9104	Plagueheart Leggings			
9105	Plagueheart Circlet			
9106	Plagueheart Shoulderpads			
9107	Plagueheart Sandals			
9108	Plagueheart Gloves			
9109	Plagueheart Belt			
9110	Plagueheart Bindings			
9111	Robe of Faith			
9112	Leggings of Faith			
9113	Circlet of Faith			
9114	Shoulderpads of Faith			
9115	Sandals of Faith			
9116	Gloves of Faith			
9117	Belt of Faith			
9118	Bindings of Faith			
9120	The Fall of Kel'Thuzad			
9121	The Dread Citadel - Naxxramas			
9122	The Dread Citadel - Naxxramas			
9123	The Dread Citadel - Naxxramas			
9124	Cryptstalker Armor Doesn't Make Itself...			
9125	Crypt Fiend Parts			
9126	Bonescythe Digs			
9127	Bone Fragments			
9128	The Elemental Equation			
9129	Core of Elements			
9131	Binding the Dreadnaught			
9132	Dark Iron Scraps			
9136	Savage Flora			
9137	Savage Fronds			
9141	They Call Me "The Rooster"			
9142	Craftsman's Writ			
9153	Under the Shadow	60	50	
9154	Light's Hope Chapel	60	50	
9165	Writ of Safe Passage			
9178	Craftsman's Writ - Dense Weightstone			
9179	Craftsman's Writ - Imperial Plate Chest			
9181	Craftsman's Writ - Volcanic Hammer			
9182	Craftsman's Writ - Huge Thorium Battleaxe			
9183	Craftsman's Writ - Radiant Circlet			
9184	Craftsman's Writ - Wicked Leather Headband			
9185	Craftsman's Writ - Rugged Armor Kit			
9186	Craftsman's Writ - Wicked Leather Belt			
9187	Craftsman's Writ - Runic Leather Pants			
9188	Craftsman's Writ - Brightcloth Pants			
9190	Craftsman's Writ - Runecloth Boots			
9191	Craftsman's Writ - Runecloth Bag			
9194	Craftsman's Writ - Runecloth Robe			
9195	Craftsman's Writ - Goblin Sapper Charge			
9196	Craftsman's Writ - Thorium Grenade			
9197	Craftsman's Writ - Gnomish Battle Chicken			
9198	Craftsman's Writ - Thorium Tube			
9200	Craftsman's Writ - Major Mana Potion			
9201	Craftsman's Writ - Greater Arcane Protection Potion			
9202	Craftsman's Writ - Major Healing Potion			
9203	Craftsman's Writ - Flask of Petrification			
9204	Craftsman's Writ - Stonescale Eel			
9205	Craftsman's Writ - Plated Armorfish			
9206	Craftsman's Writ - Lightning Eel			
9208	The Savage Guard - Arcanum of Protection			
9209	The Savage Guard - Arcanum of Rapidity			
9210	The Savage Guard - Arcanum of Focus			
9211	The Ice Guard			
9213	The Shadow Guard			
9221	Superior Armaments of Battle - Friend of the Dawn			
9222	Epic Armaments of Battle - Friend of the Dawn			
9223	Superior Armaments of Battle - Honored Amongst the Dawn			
9224	Epic Armaments of Battle - Honored Amongst the Dawn			
9225	Epic Armaments of Battle - Revered Amongst the Dawn			
9226	Superior Armaments of Battle - Revered Amongst the Dawn			
9227	Superior Armaments of Battle - Exalted Amongst the Dawn			
9228	Epic Armaments of Battle - Exalted Amongst the Dawn			
9229	The Fate of Ramaladni			
9230	Ramaladni's Icy Grasp			
9232	The Only Song I Know...			
9233	Omarion's Handbook			
9234	Icebane Gauntlets			
9235	Icebane Bracers			
9236	Icebane Breastplate			
9237	Glacial Cloak			
9238	Glacial Wrists			
9239	Glacial Gloves			
9240	Glacial Vest			
9241	Polar Bracers			
9242	Polar Gloves			
9243	Polar Tunic			
9244	Icy Scale Bracers			
9245	Icy Scale Gauntlets			
9246	Icy Scale Breastplate			
9247	The Keeper's Call	60	1	
9248	A Humble Offering			
9249	40 Tickets - Schematic: Steam Tonk Controller			
9250	Frame of Atiesh			
9251	Atiesh, the Befouled Greatstaff			
9257	Atiesh, Greatstaff of the Guardian			
9259	Traitor to the Bloodsail			
9260	Investigate the Scourge of Stormwind	6	1	
9261	Investigate the Scourge of Ironforge	10	1	
9262	Investigate the Scourge of Darnassus	10	1	
9263	Investigate the Scourge of Orgrimmar	10	1	
9264	Investigate the Scourge of Thunder Bluff	10	1	
9265	Investigate the Scourge of the Undercity	8	1	
9266	Making Amends			
9267	Mending Old Wounds			
9268	War at Sea			
9269	Atiesh, Greatstaff of the Guardian			
9270	Atiesh, Greatstaff of the Guardian			
9271	Atiesh, Greatstaff of the Guardian			
9272	Dressing the Part			
9273	Redeem iCoke Prize Voucher	60	1	
9292	Cracked Necrotic Crystal	60	1	
9295	Letter from the Front			
9296	reuse	60	1	
9297	reuse	60	1	
9298	reuse	60	1	
9299	Note from the Front			
9300	Page from the Front			
9301	Envelope from the Front			
9302	Missive from the Front			
9304	Document from the Front			
9310	Faint Necrotic Crystal	60	1	
9317	Consecrated Sharpening Stones			
9318	Blessed Wizard Oil			
9319	A Light in Dark Places			
9320	Major Mana Potion			
9321	Major Healing Potion			
9322	Wild Fires in Kalimdor	60	1	
9323	Wild Fires in the Eastern Kingdoms	60	1	
9324	Stealing Orgrimmar's Flame			
9325	Stealing Thunder Bluff's Flame			
9326	Stealing the Undercity's Flame			
9330	Stealing Stormwind's Flame			
9331	Stealing Ironforge's Flame			
9332	Stealing Darnassus's Flame			
9333	Argent Dawn Gloves			
9334	Blessed Wizard Oil			
9335	Consecrated Sharpening Stones			
9336	Major Healing Potion			
9337	Major Mana Potion			
9338	Allegiance to Cenarion Circle			
9339	A Thief's Reward			
9341	Tabard of the Argent Dawn			
9343	Tabard of the Argent Dawn			
9353	Redeem iCoke Gift Box Voucher	60	1	
9362	Warlord Krellian			
9364	Fragmented Magic			
9365	A Thief's Reward			
9367	The Festival of Fire	60	1	
9368	The Festival of Fire	60	1	
9378	DND FLAG The Dread Citadel - Naxxramas			
9386	A Light in Dark Places			
9388	Flickering Flames in Kalimdor	25	1	
9389	Flickering Flames in the Eastern Kingdoms	25	1	
9411	<UNUSED>Infused Bandages	60	1	
9412	<UNUSED>Crystal Flake Throat Lozenge	60	1	
9413	<UNUSED>Crystal Flake Throat Lozenge	60	1	
9414	<UNUSED>Infused Bandages	60	1	
9415	Report to Marshal Bluewall			
9416	Report to General Kirika			
9419	Scouring the Desert			
9422	Scouring the Desert			
9458	<UNUSED>Potion of Heightened Senses	60	1	
9459	<UNUSED>Anti-crit Potion	60	1	
9477	<UNUSED>Potion of Nature's Armor	60	1	
9478	<UNUSED>Portable Healing Font	60	1	
9479	<UNUSED>Glorious Standard of the Alliance	60	1	
9480	<UNUSED>Debuff Banner	60	1	
9481	<UNUSED>Light Consumable	60	1	
9482	<UNUSED>Nature Resist Potion	60	1	
9556	To The Victor...			
9664	Establishing New Outposts			
9665	Bolstering Our Defenses			
60863	[Never used]	1	1	
60864	[Never used]	1	1	
60865	[Never used]	1	1	
60866	[Never used]	1	1	
60868	[Never used]	1	1	
63769	[DNT] Holiday Quests Tracker	0	0	
65593	Hearts of the Lovers	20	20	
65597	The Binding	20	20	
65601	Love Hurts	20	20	
65602	What Is Love?	20	20	
65603	The Binding	20	20	
65604	The Binding	20	20	
65610	Wish You Were Here	27	20	
76156	Stalk With The Earthmother			
76160	Stalk With The Earthmother			
76240	Stalk With The Earthmother			
78088	A Strange Artifact	30	22	
78089	Advice From Stormwind	30	22	
78090	A Second Opinion	30	22	
78091	Earning Your Salt	30	22	
78092	It Must Be Destroyed	30	22	
78093	Return to Delgren	30	22	
78124	Nar'thalas Almanac	20	1	
78127	The Dalaran Digest	20	1	
78132	Dragonslayer's Helm	25	15	
78133	Dragonslayer's Shield	25	15	
78134	Dragonslayer's Lance	25	15	
78142	Bewitchments and Glamours	20	1	
78143	Secrets of the Dreamers	20	1	
78145	Arcanic Systems Manual	20	1	
78146	Goaz Scrolls	20	1	
78147	Crimes Against Anatomy	20	1	
78148	Runes of the Sorcerer-Kings	20	1	
78149	Fury of the Land	20	1	
78150	Friend of the Library	20	1	
78261	The Horn of Xelthos	23	1	
78270	Goblin Lockpicks	23	1	
78307	The Horn of Xelthos	23	1	
78676	The Eye of Bhossca	35	25	
78699	The Eye of Bhossca	35	25	
78823	Terror of the Desert Skies			
79007	... and that note you found			
79008	... and that note you found			
79091	Archmage Antonidas: The Unabridged Autobiography	20	1	
79092	Archmage Theocritus' Research Journal	20	1	
79093	Rumi of Gnomeregan: The Collected Works	20	1	
79094	The Lessons of Ta'zo	20	1	
79095	The Apothecary's Metaphysical Primer	20	1	
79096	Ataeric: On Arcane Curiosities	20	1	
79097	Baxtan: On Destructive Magics	20	1	
79192	Stepping Stones			
79229	Highway Robbery			
79358	Storm, Earth, and Fire	43	30	
79360	Elemental Aid	33	30	
79361	Storm, Earth, and Fire	43	30	
79362	Grant's Shield			
79363	Silvia's Sword			
79364	Eyes on the Sky	33	30	
79365	With Wind Beneath Your Wings	40	30	
79366	Heed My Call	40	30	
79442	The Tempest's Weapons	40	30	
79482	Stolen Winter Veil Treats	60	25	
79483	Stolen Winter Veil Treats	60	25	
79492	Metzen the Reindeer	60	25	
79495	Metzen the Reindeer	60	25	
79535	Basilisks: Should Petrification be Feared?	35	1	
79536	Greater Friend of the Library	35	20	
79624	Anyone Can Cook			
79637	A Ticking Present	40	20	
79731	The Troll Scroll	35	1	
79939	The Broken Hammer	40	35	
79940	A Lost Brother	40	35	
79945	Orders from the Grand Crusader	40	35	
79946	A Brother In Need	40	35	
79947	Geomancy: The Stone-Cold Truth	35	1	
79948	Defensive Magics 101	35	1	
79949	A Web of Lies: Debunking Myths and Legends	35	1	
79950	Demons and You	35	1	
79951	Mummies: A Guide to the Unsavory Undead	35	1	
79952	RwlRwlRwlRwl!	35	1	
79953	A Ludite's Guide to Caring for Your Demonic Pet			
79970	Aeonas the Vindicated	40	35	
79974	Wet Job			
79975	Eagle's Fist			
79976	This Must Be The Place			
79980	Scramble			
80001	Rekindle			
80411	The Talisman of Kazdor	50	45	
80526	Fool Me Twice	50	45	
81762	Some Good News	50	45	
81764	The Mysterious Merchant	50	45	
81924	Wisdom of the Guardians	50	40	
81947	Sanguine Sorcery	45	1	
81949	Legends of the Tidesages	45	1	
81951	The Liminal and the Arcane			
81952	Everyday Etiquette	45	1	
81953	Stonewrought Design	45	1	
81954	Venomous Journeys	45	1	
81955	A Mind of Metal	45	1	
81956	Conjurer's Codex	45	1	
82084	A Lesson in Literacy	45	42	
82208	Greater Friend of the Library	45	35	
84318	Oi!	57	54	
84395	Undead Potatoes	60	1	
84396	Magma or Lava?	60	1	
84397	Northern Kalimdor - A Comprehensive Guide	60	1	
84398	A Study of the Light	60	1	
84399	Ka-Boom!	60	1	
84400	The Knight and the Lady	60	1	
84401	Scourge: Undead Menace or Misunderstood?	60	1	
84402	Necromancy 101	60	1	
86574	Stonetalon Supply Run			
86576	Bloodfury Trinkets			
86585	Banner of the Fallen			
86613	Excavation Tools			
86614	Silver of the Waves			
86667	Snowbound			
86757	Slowing the Orc Advance			
86758	Twisting the Knife			
86776	Ingredients for the Forge			
86784	Sticks and Bones			
87288	Soft Saber Pelts			
87318	Hearts of the Lost			
87491	Spark of Freedom			
87760	Holy Diver			
88756	Bring Back a Bang			
88757	Accessories of the Lost			
88758	Sentiments of the Lost			
90902	Rediscovering the Light	2	2	
91208	Coming to Terms	4	4	
91209	Continue Your Training	4	4	
91282	A Second Home	11	8	
91285	Murlocs at the Gates	11	7	
91294	Touring the Grounds	11	8	
91316	Making Repairs	11	8	
91317	The Tarnished	12	9	
91723	Delicate Instruments			
91724	Delicate Instruments			
91725	Stolen Enchanting Supplies			
91732	Good Steel			
91733	Downstream			
91736	Applejack Still			
91738	An Apple Treat			
91740	Croaky's Head			
91741	Nibbled-On Book			
91743	Rascally Rodents			
91745	Mining Consultant			
91746	Elmpaw's Head			
91751	Rough Wolf Pelts			
91752	The Big Picture			
91753	An Enchanting Lesson			
91758	Follow That Kobold!			
91772	Shhh! We're Hunting Kobolds			
91775	Book Return			
91777	Rare Books			
91858	Diplomatic Incident	22	18	
91859	A Curious Pair	22	18	
91860	A Grim Fate	22	18	
91861	Into Fenris Keep	22	18	
91862	Lumina Windsinger	22	18	
91899	A Sealed Crate	60	1	
91900	A Sealed Crate	60	1	
91901	A Sealed Crate	60	1	
91904	A Sealed Crate	60	0	
91905	A Sealed Crate	60	0	
91906	A Sealed Crate	60	0	
91920	Wild Eyes			
91921	Return to Quinn (Again)			
92109	My First Alchemy Set			
92110	My First Real Potion			
92124	Book Inventory			
92401	A Frightened Request			
92415	Remember That I Love You			
92421	Light's Justice			
92422	The Wrath of Rath'mael			
92432	An Alarming Request			
92434	Blood in the Streets			
92456	A Green Sample			
92457	Starving Arcane			
92458	Heart of Disruption			
92459	Friend of the Kirin Tor			
92460	Coming of Age			
92461	Harmony in Balance			
92462	Infestation Investigation			
92463	The Cirrusfly Queen			
92464	Elemental Unrest			
92465	Agitators			
92466	Call of Earth			
92467	Call of Earth			
92468	Call of Earth			
92469	Return to Rorian			
92470	Foul Matriarch			
92471	Aetheen of the Gales			
92472	The Next Step			
92473	Aggressive Encroachment			
92474	Falling With Style			
92479	A Scribbled Letter	1	1	
92481	A Student of the Arcane	2	2	
92482	The Way of the Hunter	2	2	
92483	At Home in the Shadows	2	2	
92484	Embracing the Elements	2	2	
92485	A Student of Nature	2	2	
92489	Power Overwhelming			
92514	Welcome to Shen'dar Village			
92515	The Problem With Prideclaws			
92516	Hippogryph Harassment			
92517	The Criminal Element			
92519	Ward Restocking			
92528	Among the Faithful			
92529	Falaath Village			
92532	The Warrior's Path	2	2	
92534	jktestquest1a	0	0	
92544	Al'Aketh Thugs			
92550	Havoc in the Highlands			
92551	Stolen Supplies			
92553	Restocking the Larders			
92579	To Valanaar			
92595	The Windshapers			
92596	The High Order			
92597	Reading the Ley Lines			
92598	The Gift of Skysight			
92640	Desperate Times			
92642	Disrupting Logistics			
92643	The Turncoat			
92644	Unfortunate News			
92645	Breaking the Breaker			
92646	Confront Lorthuna			
92679	Blood Tithe			
92682	Make Yourself Useful			
92683	Flutterfly Dust			
92684	Ornery Ornery Galestriders			
92685	The Hills Have Eyes			
92693	Standing Our Ground			
92698	What Is My Purpose?			
92699	The Supreme Magister			
92700	The Grand Skyseer			
92701	To Valanaar			
92703	Deliver the News			
92706	WANTED: Bruuz			
92707	The Giant in the Den			
92708	A Grand Adventure			
92709	A Grand Adventure			
92727	The Missing Scholar			
92741	Unwelcome Visitors			
92742	Testing the Wells			
92743	A Conqueror's Crown			
92744	Murloc Gills			
92745	The State of the Mines			
92747	Moonbrook Espionage			
92748	Explosive Consultation			
92749	A Dynamite Plan			
92750	Detonation at a Distance			
92751	Detonation at a Distance			
92752	Explosive Consultation			
92753	Destruction in Deadmines			
92754	A New Need for Shadow Protection			
92755	Mysterious Mysticism			
92811	Economic Warfare			
92812	Economic Warfare			
92814	I Need a Tailor			
92817	Leather Technique			
92818	Big, No, MASSIVE Iron Axes			
92819	Destruction in Deadmines			
92834	Avenged Tenfold			
92840	Catching Wind			
92841	Valley of Bones			
92844	Mountain of Bones			
92846	Outcast Necromancers			
92847	Corrupting Tears			
92849	The Missing Scholar			
92850	The Missing Scholar			
92860	In Service of Zephras			
92867	Ground to Keep			
92871	In Service of Zephras			
92872	Dutiful Steps			
92873	Proof of Concept			
92880	Return to Valanaar			
92881	The High Elder's Request			
92893	No Mercy for the Weak			
92894	Bone Raising			
92909	Harvesting the Harvesters			
92910	Harvesting the Harvesters			
92911	Harvesting the Harvesters			
92947	Making Our Move			
93034	Valley of Bones			
93035	Ravaging Ravagers			
93036	Infiltrating the Cult			
93037	Outing Outcasts			
93041	Facing the Truth			
93044	A Cleansing Cry			
93058	Saving Our Own			
93062	Bone Burying			
93065	Prepare for Battle			
93066	Bristleback Retreat			
93072	Long-Term Solutions			
93089	What Comes Next			
93090	What Comes Next			
93122	Checking Things Out			
93125	Going Home			
93128	Khan Jehn			
93129	Threat of Starvation			
93159	The Strange Hermit			
93160	The Forest's Bounty			
93165	Mercy Falls on Deaf Ears			
93172	Free the Hollows			
93176	My Little Friends			
93188	Return to Orgrul			
93196	Khan Jehn			
93224	Carved Centaur Totems			
93225	Carved Centaur Totems			
93226	Buying Friendship: Magram			
93227	Buying Friendship: Gelkis			
93317	Crab Season			
93318	WANTED: Vulgara the Insatiable			
93319	Pilfered Windstones			
93320	Tower Defense			
93429	Blood of My Blood			
93430	Taking the Bait Back			
93459	More Al'Aketh Ears			
93461	Welcome to Shen'dar Village			
93464	The Visiting Mage			
93465	Notes on Draenethyst			
93552	Harvesting Windstones			
93585	This Light of Mine			
93663	Lost in Transit			
93678	Abridged Notes on Draenethyst			
93680	Key to the City			
93735	The Broken Construct			
93736	Unwelcome Spirits			
93737	The Broken Construct			
93738	The Broken Construct			
93739	Exploring the Horde			
93740	Blood for Blood			
93746	A Firm Response			
93791	Speak with Belann	10	10	
93797	Boughs in the Wind	10	10	
93835	Confront Lorthuna			
93836	The Fate of Zephras			
93862	Crate Return	60	1	
93926	The Western Watch			
93927	A Last Request			
93928	Of Mice and Milk			
93948	Deliver the Signet			
93949	Bugged			
93951	A Little Beauty			
93958	The Inner Sanctum			
93963	Exploring the Alliance			
94003	The Skybreaker Bulwark	10	10	
94004	Craftsman's Writ: Elixir of Ogre's Strength			
94006	The Great Ursera Spirit	10	10	
94007	Taming the Beast	10	10	
94013	Taming the Beast	10	10	
94049	zzOLD Training the Beast	10	10	
94050	Training the Beast	10	10	
94212	Craftsman's Writ: Elixir of Wisdom			
94213	Craftsman's Writ: Lesser Mana Potion			
94214	Craftsman's Writ: Shadow Protection Potion			
94215	Craftsman's Writ: Free Action Potion			
94216	Craftsman's Writ: Elixir of Lesser Agility			
94217	Craftsman's Writ: Lesser Troll's Blood Elixir			
94218	Craftsman's Writ: Elixir of Defense			
94219	Craftsman's Writ: Draught of Water Breathing			
94220	Craftsman's Writ: Pearl-Handled Dagger			
94221	Craftsman's Writ: Golden Rod			
94222	Craftsman's Writ: Iridescent Hammer			
94223	Craftsman's Writ: Silver Skeleton Key			
94224	Craftsman's Writ: Heavy Bronze Mace			
94225	Craftsman's Writ: Rough Bronze Leggings			
94226	Craftsman's Writ: Green Iron Gauntlets			
94227	Craftsman's Writ: Big Bronze Knife			
94228	Craftsman's Writ: Green Iron Boots			
94229	Craftsman's Writ: Ornate Spyglass			
94230	Craftsman's Writ: Explosive Sheep			
94231	Craftsman's Writ: Moonsight Rifle			
94232	Craftsman's Writ: Minor Recombobulator			
94233	Craftsman's Writ: Practice Lock			
94234	Craftsman's Writ: Shadow Goggles			
94235	Craftsman's Writ: Gnomish Universal Remote			
94236	Craftsman's Writ: Big Bronze Bomb			
94237	Craftsman's Writ: Crafted Solid Shot			
94238	Craftsman's Writ: Heavy Leather Ball			
94239	Craftsman's Writ: Fine Leather Pants			
94240	Craftsman's Writ: Herbalist's Gloves			
94241	Craftsman's Writ: Dark Leather Tunic			
94242	Craftsman's Writ: Pilferer's Gloves			
94243	Craftsman's Writ: Heavy Quiver			
94244	Craftsman's Writ: Dark Leather Shoulders			
94245	Craftsman's Writ: Barbaric Gloves			
94246	Craftsman's Writ: Red Whelp Gloves			
94247	Craftsman's Writ: Lesser Wizard's Robe			
94248	Craftsman's Writ: Blue Overalls			
94249	Craftsman's Writ: Azure Silk Hood			
94250	Craftsman's Writ: Small Silk Pack			
94251	Craftsman's Writ: Phoenix Pants			
94252	Craftsman's Writ: Red Woolen Boots			
94253	Craftsman's Writ: Colorful Kilt			
94254	Craftsman's Writ: Greater Adept's Robe			
94255	Craftsman's Writ: Spider Silk Slippers			
94256	Craftsman's Writ: Frost Protection Potion			
94257	Craftsman's Writ: Lesser Invisibility Potion			
94258	Craftsman's Writ: Lesser Stoneshield Potion			
94259	Craftsman's Writ: Nature Protection Potion			
94260	Craftsman's Writ: Catseye Draught			
94261	Craftsman's Writ: Great Rage Potion			
94262	Craftsman's Writ: Mana Potion			
94263	Craftsman's Writ: Fire Protection Potion			
94264	Craftsman's Writ: Shadow Oil			
94265	Craftsman's Writ: Goblin Rocket Fuel			
94266	Craftsman's Writ: Elixir of Agility			
94267	Craftsman's Writ: Wildvine Potion			
94268	Craftsman's Writ: Steel Plate Helm			
94269	Craftsman's Writ: Inlaid Mithril Cylinder			
94270	Craftsman's Writ: Steel Weapon Chain			
94271	Craftsman's Writ: Ornate Mithril Shoulders			
94272	Craftsman's Writ: Blue Glittering Axe			
94273	Craftsman's Writ: Moonsteel Broadsword			
94274	Craftsman's Writ: Golden Scale Coif			
94275	Craftsman's Writ: Solid Sharpening Stone			
94276	Craftsman's Writ: Wicked Mithril Blade			
94277	Craftsman's Writ: Truesilver Rod			
94278	Craftsman's Writ: Golden Scale Gauntlets			
94279	Craftsman's Writ: Heavy Mithril Axe			
94280	Craftsman's Writ: Mechanical Dragonling			
94281	Craftsman's Writ: Advanced Target Dummy			
94282	Craftsman's Writ: Craftsman's Monocle			
94283	Craftsman's Writ: Goblin Land Mine			
94284	Craftsman's Writ: Catseye Ultra Goggles			
94285	Craftsman's Writ: Unstable Trigger			
94286	Craftsman's Writ: Flash Bomb			
94287	Craftsman's Writ: Fire Goggles			
94288	Craftsman's Writ: Mithril Frag Bomb			
94289	Craftsman's Writ: Gyromatic Micro-Adjuster			
94290	Craftsman's Writ: Mechanical Repair Kit			
94291	Craftsman's Writ: Dark Iron Bomb			
94292	Craftsman's Writ: Comfortable Leather Hat			
94293	Craftsman's Writ: Guardian Cloak			
94294	Craftsman's Writ: Dusky Bracers			
94295	Craftsman's Writ: Wild Leather Helmet			
94296	Craftsman's Writ: Wild Leather Shoulders			
94297	Craftsman's Writ: Quickdraw Quiver			
94298	Craftsman's Writ: Swift Boots			
94299	Craftsman's Writ: Nightscape Shoulders			
94300	Craftsman's Writ: Big Voodoo Mask			
94301	Craftsman's Writ: Big Voodoo Robe			
94302	Craftsman's Writ: Turtle Scale Breastplate			
94303	Craftsman's Writ: Thick Leather Ammo Pouch			
94304	Craftsman's Writ: Mageweave Bag			
94305	Craftsman's Writ: Shadoweave Gloves			
94306	Craftsman's Writ: Crimson Silk Robe			
94307	Craftsman's Writ: Shadoweave Robe			
94308	Craftsman's Writ: Enchanted Mageweave Pouch			
94309	Craftsman's Writ: Star Belt			
94310	Craftsman's Writ: Black Mageweave Vest			
94311	Craftsman's Writ: Red Mageweave Pants			
94312	Craftsman's Writ: Orange Martial Shirt			
94313	Craftsman's Writ: White Bandit Mask			
94314	Craftsman's Writ: Cindercloth Robe			
94315	Craftsman's Writ: Earthen Silk Belt			
94316	Craftsman's Writ: Potion of Demonslaying			
94317	Craftsman's Writ: Dreamless Sleep Potion			
94318	Craftsman's Writ: Greater Fire Protection Potion			
94319	Craftsman's Writ: Draught of Detect Demon			
94320	Craftsman's Writ: Gift of Arthas			
94321	Craftsman's Writ: Flask of Chromatic Resistance			
94322	Craftsman's Writ: Limited Invulnerability Potion			
94323	Craftsman's Writ: Major Rejuvenation Potion			
94324	Craftsman's Writ: Distilled Firewater			
94325	Craftsman's Writ: Radiant Circlet			
94326	Craftsman's Writ: Radiant Belt			
94327	Craftsman's Writ: Orcish War Leggings			
94328	Craftsman's Writ: Mithril Spurs			
94329	Craftsman's Writ: Imperial Plate Chest			
94330	Craftsman's Writ: Darkrune Gauntlets			
94331	Craftsman's Writ: Huge Thorium Battleaxe			
94332	Craftsman's Writ: Arcanite Skeleton Key			
94333	Craftsman's Writ: Ebon Shiv			
94334	Craftsman's Writ: Masterwork Target Dummy			
94335	Craftsman's Writ: Green Lens			
94336	Craftsman's Writ: Lifelike Mechanical Toad			
94337	Craftsman's Writ: Gnomish Alarm-O-Bot			
94338	Craftsman's Writ: Goblin Jumper Cables XL			
94339	Craftsman's Writ: Field Repair Bot 74A			
94340	Craftsman's Writ: Truesilver Transformer			
94341	Craftsman's Writ: Sniper Scope			
94342	Craftsman's Writ: Tranquil Mechanical Yeti			
94343	Craftsman's Writ: Wicked Leather Pants			
94344	Craftsman's Writ: Gordok Ogre Suit			
94345	Craftsman's Writ: Volcanic Breastplate			
94346	Craftsman's Writ: Runic Leather Headband			
94347	Craftsman's Writ: Wicked Leather Bracers			
94348	Craftsman's Writ: Chimeric Vest			
94349	Craftsman's Writ: Heavy Scorpid Helm			
94350	Craftsman's Writ: Runic Leather Bracers			
94351	Craftsman's Writ: Frostsaber Boots			
94352	Craftsman's Writ: Wizardweave Turban			
94353	Craftsman's Writ: Runecloth Bag			
94354	Craftsman's Writ: Runecloth Boots			
94355	Craftsman's Writ: Tuxedo Jacket			
94356	Craftsman's Writ: Felcloth Boots			
94357	Craftsman's Writ: Cenarion Herb Bag			
94358	Craftsman's Writ: Shadoweave Mask			
94359	Craftsman's Writ: Ghostweave Vest			
94360	Craftsman's Writ: Soul Pouch			
94369	The Fate of Zephras			
94373	Call of Earth	4	4	
94374	Call of Earth	4	4	
94375	Call of Earth	4	4	
94411	Meddlesome Mages			
94413	A Magical Affront			
94414	The Anchors of Zephras			
94427	A Lesson in Divinity	12	12	
94434	A Lesson in Divinity	12	12	
94435	A Lesson in Divinity	12	12	
94436	A Lesson in Divinity	12	12	
94438	A Lesson in Divinity	12	12	
94440	A Lesson in Divinity	12	12	
94441	A Lesson in Divinity	12	12	
94449	Call of Fire	10	10	
94465	Call of Fire	11	10	
94466	Call of Fire	14	10	
94467	Call of Fire	14	10	
94468	Call of Fire	14	10	
94472	Earth Sapta	4	4	
94473	Fire Sapta	13	10	
94484	Unnerving Silence			
94485	Tears of the Lady			
94486	Feathers for Binding			
94487	Unwanted and Unworthy			
94488	The Ties That Bind			
94489	The Wounds of Betrayal			
94490	Ripped Missive			
94491	The Fate of the Den			
94493	A Sacrifice in Vain			
94494	Call of Water	20	20	
94495	Call of Water	22	20	
94497	Call of Water	22	20	
94499	Call of Water	22	20	
94500	Call of Water	23	20	
94501	Call of Water	23	20	
94502	Call of Water	23	20	
94503	Call of Water	23	20	
94505	Call of Water	23	20	
94568	The Cult's True Plans			
94616	Water Sapta	20	20	
94638	Strength and Mercy	10	10	
94773	Divine Grace	10	10	
94774	Divine Grace	10	10	
94775	Divine Grace	10	10	
94776	Divine Grace	10	10	
94777	Divine Grace	10	10	
94778	Divine Grace	10	10	
94779	Divine Grace	10	10	
94789	Call of Air	30	30	
94792	Taming the Beast	10	10	
94793	Training the Beast	10	10	
94817	Confounding Flash	10	10	
94818	Contingency Plan	20	20	
94819	Contingency Plan	20	20	
94820	Contingency Plan	20	20	
94821	Confounding Flash	10	10	
94822	Confounding Flash	10	10	
94823	Confounding Flash	10	10	
94824	Confounding Flash	10	10	
94825	Confounding Flash	10	10	
94826	Confounding Flash	10	10	
94863	Taming the Beast	10	10	
94864	Taming the Beast	10	10	
94872	Buying Friendship: Magram			
94873	Buying Friendship: Gelkis			
94896	Aid For The Refugees			
94897	The Fate of a Loved One			
94911	Child of Nature	10	10	
94912	Child of Nature	10	10	
94913	Moonglade	10	10	
94914	Moonglade	10	10	
94946	The Magical City of Dalaran			
94947	Welcome to Azeroth			
94971	A Paladin's Steed	40	40	
94978	Taming the Beast	10	10	
94979	Taming the Beast	10	10	
95034	The Debt	24	18	
95036	A Moon-Kissed Blade	25	20	
95041	Data Hoarders			
95042	Seeking the Kor Gem	25	20	
95065	Fishin' Time			
95111	An Underrated Talent	25	20	
95125	Ott's Masterwork	25	20	
95126	The Moonsilver Blade	25	20	
95140	Old Fire-Eye	26	20	
95161	Remember That I Love You			
95189	Crest of Lordaeron			
95195	Bloodied Insignia			
95204	Crest of Lordaeron			
95212	Never Saddle on Quality			
95213	Stolen Blasting Powder			
95214	Stolen Blasting Powder			
95216	The New Plague			
95217	The Quarry's Smith			
95250	Abominable Creatures			
95314	That Shadowvale Green Elixir			
95328	Whispering Horror Residue			
95349	The Earthen Ring			
95350	Welcome to Azeroth			
95384	Partial Mystical Notes			
95494	Bruised Pride and Lion Hides			
95495	The Hermit Tanner			
95507	Vrang's Game			
95508	Unwelcome Guests			
95534	Strahnbrad Mystery			
95621	Trouble in the Valley			
95646	Horrors in the Highland			
95647	Lost in the Thicket Things			
95663	Dragonmaw Rumors			
95664	Elder Knowledge			
95682	Open the Maw			
95697	Changing Tastes			
95737	Seeking Caitlin			
95748	The Gurubashi Legends of Old			
95751	Odd Totems	50	45	
95753	Challenge of the Desert Wolf	45	37	
95770	Locating the Lost City			
95772	Songblade Search			
95773	Enemies in the Water			
95774	Her Name Is Olgra			
95775	The Drowned City			
95776	The Only Good Brinescale...			
95795	Fallen in the Fen			
95803	A Token of Good Faith	12	9	
95805	Grace of An'she and Mu'sha			
95809	Heartwoven			
95810	Lost Relic Carry			
95816	Sign Me Up!			
95817	Rotgath Stonebeard			
95819	Sign Me Up!			
95883	The Tortured Soul			
95884	The Offering Stone			
95885	The Offering of Blood			
95981	Watching the Roads			
95998	The Great Outdoors	6	4	
95999	WANTED: Incinerator Gar'im			
96016	The Tempest's Weapons	40	30	
96020	Playing with Fire	35	29	
96031	Camping 101: Leatherworking	6	4	
96044	Camping 101: Blacksmithing	6	4	
96045	Camping 101: Alchemy	6	4	
96046	Camping 101: Mining	6	4	
96047	Camping 101: First Aid	6	4	
96050	Camping 101: Fishing	6	4	
96055	Camping 101: Herbalism	6	4	
96056	Camping 101: Skinning	6	4	
96057	Camping 101: Tailoring	6	4	
96058	Camping 101: Engineering	6	4	
96059	Camping 101: Enchanting	6	4	
96101	The Great Outdoors	6	4	
96102	Camping 101: Tailoring	6	4	
96130	Chakuyak			
96135	Heed My Call	40	30	
96136	Call of Air	35	30	
96137	Ira's Dagger			
96138	Merrick's Bow			
96139	The Valor Family			
96204	The Windshaper's Wrath	22	18	
96222	Khan Hratha			
96241	Talkin' bout Toxins, Mon			
96243	Call of Earth	4	4	
96259	Defending the Dead			
96260	Stronger than Steel			
96261	The Broodmother			
96264	Elemental Aid	33	30	
96294	A Darker Truth			
96339	Legacy Reward: Replica Ironforge Air Rifle			
96383	Legacy Reward: Spectral Bear Cub			
96390	Nip 'Em in the Bud			
96391	Underground Map			
96392	Farsen's Watch			
96393	Old Ironforge Incursion			
96394	The Restless Dead			
96395	An Ancient Grudge			
96403	Important Heirlooms			
96408	A Visitor to Dun Morogh			
96438	Battle at the Mannoroc Coven	40	35	
96449	Aeonas's Secret Refuge	40	35	
96476	In Search of Aeonas	53	45	
96604	The Great Outdoors	6	4	
96605	The Great Outdoors	6	4	
96606	The Great Outdoors	6	4	
96607	The Great Outdoors	6	4	
96608	The Great Outdoors	6	4	
96626	Camping 101: Cooking	6	4	
96627	The Adventurer	6	4	
96628	The Adventurer	6	4	
96629	Camping 101: Cooking	6	4	
96630	The Adventurer	6	4	
96634	Camping 101: Cooking	6	4	
96638	The Adventurer	6	4	
96646	Camping 101: Cooking	6	4	
96652	The Adventurer	6	4	
96655	Camping 101: Cooking	6	4	
96656	The Adventurer	6	4	
96658	Camping 101: Cooking	6	4	
96659	The Adventurer	6	4	
96661	Camping 101: Cooking	6	4	
96735	Toast!?	0	0	
96774	Ancient Gurubashi Idol			
96779	Syndicate Sabotage	24	24	
96781	What's the Big Idea?	36	24	
96782	Covert Extraction	36	24	
96783	A Way In	36	24	
96784	Master of Disguise	36	24	
96785	Ain't No Telling	36	24	
96786	The Syndicate Sting	36	24	
96800	Past Due			
96821	Legging It			
96822	For Honor			
96825	This Fruit Could Bite Back			
96873	A Pain in the Neck			
96874	This Is Spinal Axe			
96875	Beasts of Thunder Ridge			
96876	Ukor's Lost Pack			
96877	Halikor's Hoof			
96895	The Argent Emissary			
96896	A Righteous Cause			
96897	The Cult of the Damned			
96898	Remnants of War			
96899	Bandarion Keep			
96984	Heart of Disruption			
96986	The Grave Knight			
96987	Opportunistic Education			
96988	Source of Power			
97003	Chol'aruk the Ravener			
97005	Chol'aruk the Ravener			
97022	Report to Danitha	40	40	
97047	The Cook in the Cage			
97048	Returning to Port			
97065	Tip the Scales - Keefer's Angelfish	60	1	
97066	Tip the Scales - Brownell's Blue Striped Racer	60	1	
97067	Tip the Scales - Dezian Queenfish	60	1	
97168	Material Assistance	60	58	
97174	A Worthy Endeavor	60	60	
97175	Due Sacrifice	60	60	
97178	Ott of Tarren Mill	60	60	
97179	Collection of Goods	60	60	
97220	Philmor's Favor			
97222	Gatehouse Goods			
97223	Bloodtalon Matriarch			
97225	Forgotten Loa Idols			
97234	Reading Room			
97236	Fang of Githyiss			
97237	Shelf Picked			
97242	Yelmak's Medley			
97243	Call of Fire	10	10	
97244	Call of Fire	10	10	
97245	Call of Fire	10	10	
97246	Meal Appeal			
97249	Favorite Food			
97250	Wrongly Blamed, Justly Corrected			
97253	Parts and Pieces			
97257	Call of Fire	10	10	
97263	Your Package Has Arrived			
97265	Hate the Hatefury			
97275	Whuut's the Rush			
97277	Grund and Gozwin			
97279	Wayward Weapons			
97281	A Simmering Storm			
97282	Stormy Potential			
97284	Vahlarriel's Vengeance			
97286	Research Access	20	1	
97287	Shrewd Negotiations			
97288	Unending Torment			
97289	Unending Torment			
97290	Unending Torment			
97291	Unending Torment			
97292	Unending Torment			
97326	Rocks to Rests			
97328	Anything of Value			
97329	Where's the Key?			
97331	Zimmix's Great Escape			
97420	Reduce, Reuse, Reconcile			
97485	Traditions of the Bluff			
97538	Pigments for Paints			
97539	Silky Sutures			
97558	Hides for the Forsaken			
97583	WRIGGLE.	1	1	
97891	Prompt Potion Runner			
97894	Business in Auberdine			
97899	Camping 101: Alchemy	6	4	
97900	Camping 101: Blacksmithing	6	4	
97901	Camping 101: Enchanting	6	4	
97902	Camping 101: Engineering	6	4	
97903	Camping 101: First Aid	6	4	
97904	Camping 101: Fishing	6	4	
97905	Camping 101: Herbalism	6	4	
97906	Camping 101: Leatherworking	6	4	
97907	Camping 101: Mining	6	4	
97908	Camping 101: Skinning	6	4	
97914	Expanding Horizons			
97915	Camping 101: Alchemy	6	4	
97916	Camping 101: Blacksmithing	6	4	
97917	Camping 101: Enchanting	6	4	
97918	Camping 101: Engineering	6	4	
97919	Camping 101: First Aid	6	4	
97920	Camping 101: Fishing	6	4	
97921	Camping 101: Herbalism	6	4	
97922	Camping 101: Leatherworking	6	4	
97923	Camping 101: Mining	6	4	
97924	Camping 101: Skinning	6	4	
97925	Camping 101: Tailoring	6	4	
97926	Making Do			
97927	Camping 101: Alchemy	6	4	
97928	Camping 101: Blacksmithing	6	4	
97929	Camping 101: Enchanting	6	4	
97930	Camping 101: Engineering	6	4	
97931	Camping 101: First Aid	6	4	
97932	Camping 101: Fishing	6	4	
97933	Camping 101: Herbalism	6	4	
97934	Camping 101: Leatherworking	6	4	
97935	Camping 101: Mining	6	4	
97936	Camping 101: Skinning	6	4	
97937	Camping 101: Tailoring	6	4	
97938	Camping 101: Alchemy	6	4	
97939	Camping 101: Blacksmithing	6	4	
97940	Camping 101: Enchanting	6	4	
97941	Camping 101: Engineering	6	4	
97942	Camping 101: First Aid	6	4	
97943	Camping 101: Fishing	6	4	
97944	Camping 101: Herbalism	6	4	
97946	Camping 101: Leatherworking	6	4	
97948	Camping 101: Mining	6	4	
97949	Camping 101: Skinning	6	4	
97950	Camping 101: Tailoring	6	4	
97951	Camping 101: Alchemy	6	4	
97952	Camping 101: Blacksmithing	6	4	
97953	Camping 101: Enchanting	6	4	
97954	Camping 101: Engineering	6	4	
97955	Camping 101: First Aid	6	4	
97956	Camping 101: Fishing	6	4	
97957	Camping 101: Herbalism	6	4	
97958	Camping 101: Leatherworking	6	4	
97959	Camping 101: Mining	6	4	
97960	Camping 101: Skinning	6	4	
97961	Camping 101: Tailoring	6	4	
97963	Camping 101: Alchemy	6	4	
97964	Camping 101: Blacksmithing	6	4	
97965	Camping 101: First Aid	6	4	
97967	Camping 101: Fishing	6	4	
97968	Camping 101: Herbalism	6	4	
97969	Camping 101: Leatherworking	6	4	
97970	Camping 101: Mining	6	4	
97971	Camping 101: Skinning	6	4	
97972	Camping 101: Tailoring	6	4	
97973	Camping 101: Tailoring	6	4	
97977	Nature's Call			
97979	The Goddess Provides	1	1	
97985	Thundering Hearts			
98013	Swelling Forces			
98021	Journey to Sentinel Hill			
98024	Journey to the Crossroads			
98025	WANTED: Jai'vhanel			
98027	Gleaming Crescent Necklace			
98028	Baron Marinous			
98042	It's All Fun and Games Until...			
98046	Crown of the Earth			
98059	Hillsbrad's Hoard			
98065	Crown of the Earth			
98067	Eyes of the Sentinels			
98069	Stolen Freewind Supplies			
98070	Stop the Screeching			
98071	Brewer's Trade			
98072	Crocs of the Sky			
98093	Field to Clear			
98094	Scout Support			
98095	Valuable Vantages			
98155	Pristine Pesterhide Pelts			
98156	Packaged Pristine Pelts			
98189	Return the Statuette			
98190	A Friend of the Family			
98191	A Friend of the Family			
98197	Spoils of War			
98208	Bloom of the Heavens			
98209	Bloom of the Heavens			
98216	Understanding Our Present			
98219	The Shamed Lieutenant			
98221	From the Ashes			
98223	Old Habits			
98230	This Land Was Their Land			
98240	Crimson Crate Delivery			
98245	Razormaw Needling			
98246	Trying Times			
98247	Shipping Label			
98248	Shipping Label			
98251	Never Coming Back			
98252	A Void Path			
98282	Alchemical Hazards			
98283	Carnage			
98284	Camping 101: Enchanting	6	4	
98285	Camping 101: Engineering	6	4	
98286	Camping 101: Enchanting	6	4	
98287	Camping 101: Engineering	6	4	
98291	Death to the Dragonmaw			
98293	Forced Disarmament			
98297	Stopping the Cycle			
98298	Arugal's Folly			
98299	Stop the Spread			
98300	Word to Ironforge			
98310	Gleaning Our Future			
98313	For Further Study			
98319	Secure the Mountain			
98321	Flintfire's Shipment			
98322	Secure the Mountain			
98323	Secure the Mountain			
98326	Frosthowl			
98338	REUSE ME	33	30	
98340	The Great Cat Spirit	20	20	
98341	The Great Windborne Cat Spirit	20	20	
98342	The Great Cat Spirit	20	20	
98362	To Thunder Bluff	20	20	
98372	An Unfortunate End	60	1	
98386	Alther's Mill			
98387	Blackrock Blockade			
98389	A Light in the Darkness			
98391	The Sisterhood of Elune			
98392	Darkness in the Glade			
98393	The Great Cat Spirit	20	20	
98394	The Great Cat Spirit	20	20	
98396	The Great Cat Spirit	20	20	
98397	To Darnassus	20	20	
98398	The Oracle Tree			
98403	Twisted Hatred			
98404	The Great Windborne Cat Spirit	20	20	
98405	The Great Cat Spirit	20	20	
98407	Show of Force			
98417	Vengeful Trail			
98418	Shared Fury			
98423	The Treaty of Understanding			
98424	Fizsprocket's Notes			
98427	Ceasing Operations			
98430	The Longwalkers			
98435	Thunderhorn's Report			
98459	A Lack of Virtue			
98461	Unrequited Love			
98463	Talk of the Town			
98471	Message from the Supreme Magister	35	30	
98512	Al'Aketh Assassins			
98517	Call of Fire	10	10	
98545	Leonid's Letter			
98574	Hallowed Memorandum	1	1	
98575	Tainted Tablet	1	1	
98576	Glyphic Parchment	1	1	
98581	Archaic Rune	1	1	
98601	A Difficult Path	1	1	
98731	Blessings of the Great Cat Spirit	20	20	
98738	Blessings of the Great Windborne Cat Spirit	20	20	
98739	Blessings of the Great Cat Spirit	20	20	
98815	Highland Hides			
98823	Earthen Echo			
98824	Prehistoric Prism			
98887	Conflict at Darkspear Islands			
98888	Conflict at Darkspear Islands			
98889	Conflict at Darkspear Islands			
98891	Conflict at Darkspear Islands			
98893	Conflict at Darkspear Islands			
98895	Darkspear Islands Clash			
98896	Darkspear Islands Clash			
98897	Darkspear Islands Clash			
98899	Darkspear Islands Clash			
98901	Darkspear Islands Clash			
98903	The Battle for Darkspear Islands!			
98904	The Battle for Darkspear Islands!			
98905	The Battle for Darkspear Islands!			
98906	The Battle for Darkspear Islands!			
98907	The Battle for Darkspear Islands!			
98908	The Battle for Darkspear Islands!			
98910	Darkspear's Basic Care Package			
98913	Theramore Basic Care Package			
98977	Mossheart the Elder	60	1	
98983	Frostleaf the Elder	60	1	
99046	The Lost Runner			
99047	Not Dead Yet			
99048	A Missing Hand			
99049	Threat from Below			
99050	The Great Tree Provides			
99051	Threat from Below			
99052	Threat from Below			
99053	Escaping Ban'ethil			
99073	Easing Suffering			
99079	Longwalker Malah			
99080	Drive Them Out			
99081	Grim Tidings			
99082	The High Chieftain			
99101	Our Ancient Enemy			
99108	Sparring Match			
99123	Lost in the Shadows			
99127	A Net Disaster			
99128	Slimy Menace			
99129	A Man About a Murloc			
99130	An Enticing Offer			
99131	Baited for Success			
99134	Discipline			
99141	Patience			
99142	Tomb Weed			
99143	Bottles and Baubles			
99144	Seeking Refuge			
99145	A Winter Veil Gift	1	1	
99152	As Above, So Below			
99153	The One That Got Away			
99156	Rear Guard Patrol			
99158	Dawn in the Mountains			
99159	Finding Warmth			
99160	Rime's Wrath			
99161	Rime's Wrath			
99162	Treacherous Cold			
99191	A Donation of Wool			
99192	A Donation of Silk			
99196	A Donation of Wool			
99197	A Donation of Silk			
99260	Fillion's Mission			
99267	An Unfortunate End	60	1	
99411	Kyle's Gone Missing!			
]=]
D.npcs = [=[
3	Flesh Eater	Undead
6	Kobold Vermin	Humanoid
19	Benny Questgiver	Humanoid
29	Dragon Spawn	Dragonkin
30	Forest Spider	Beast
36	Harvest Golem	Mechanical
38	Defias Thug	Humanoid
40	Kobold Miner	Humanoid
43	Mine Spider	Beast
46	Murloc Forager	Humanoid
48	Skeletal Warrior	Undead
49	Lesser Succubus	Demon
54	Corina Steele	Humanoid
55	Mean Ed the Blacksmith	Humanoid
60	Ruklar the Trapper	Humanoid
61	Thuros Lightfingers	Humanoid
62	Gug Fatcandle	Humanoid
65	Peasant Woman	Humanoid
66	Tharynn Bouden	Humanoid
67	Marlon Darnik	Humanoid
68	Stormwind City Guard	Humanoid
69	Timber Wolf	Beast
70	[UNUSED] Lower Class Citizen	Humanoid
72	Antaris the Trader	Humanoid
73	Veraina the Apothecary	Humanoid
74	Kurran Steele	Humanoid
75	Vasha Iceveil	Humanoid
78	Janos Hammerknuckle	Humanoid
79	Narg the Taskmaster	Humanoid
80	Kobold Laborer	Humanoid
81	[UNUSED] Luglar the Clogger	Humanoid
82	Crazy Leonetti	Humanoid
87	Forest Troll Berserker	Humanoid
89	Infernal	Demon
90	Sea Giant	Giant
92	Rock Elemental	Elemental
94	Defias Cutpurse	Humanoid
95	Defias Smuggler	Humanoid
97	Riverpaw Runt	Humanoid
98	Riverpaw Taskmaster	Humanoid
99	Morgaine the Sly	Humanoid
100	Gruff Swiftbite	Humanoid
103	Garrick Padfoot	Humanoid
106	Kodo Beast	Beast
107	Raptor	Beast
111	Priest	Humanoid
112	Priestess	Humanoid
113	Stonetusk Boar	Beast
114	Harvest Watcher	Mechanical
115	Harvest Reaper	Mechanical
116	Defias Bandit	Humanoid
117	Riverpaw Gnoll	Humanoid
118	Prowler	Beast
119	Longsnout	Beast
120	Forest Stalker	Beast
121	Defias Pathstalker	Humanoid
122	Defias Highwayman	Humanoid
123	Riverpaw Mongrel	Humanoid
124	Riverpaw Brute	Humanoid
125	Riverpaw Overseer	Humanoid
126	Murloc Coastrunner	Humanoid
127	Murloc Tidehunter	Humanoid
128	Angry Programmer Tweedle Dee	Not specified
129	Angry Programmer Tweedle Dum	Not specified
130	Programmer Vendor	Humanoid
149	[UNUSED] Small Black Dragon Whelp	Dragonkin
150	Brother Milius	Humanoid
151	Brog Hamfist	Humanoid
152	Brother Danil	Humanoid
153	Bethina	Humanoid
154	Greater Fleshripper	Beast
157	Goretusk	Beast
161	[UNUSED] Ander the Monk	Humanoid
163	Mishal Addison	Humanoid
165	[UNUSED] Small Child	Humanoid
167	Morhan Coppertongue	Humanoid
171	Murloc Warrior	Humanoid
190	Dermot Johns	Humanoid
192	Ice Troll	Humanoid
193	Blue Dragonspawn	Dragonkin
196	Eagan Peltskinner	Humanoid
197	Marshal McBride	Humanoid
198	Khelden Bremen	Humanoid
199	Young Fleshripper	Beast
200	Shambling Skeleton UNUSED	Undead
201	Brittlebones Skeleton UNUSED	Undead
202	Skeletal Horror	Undead
203	Skeletal Mage	Undead
204	[UNUSED] Cackle Flamebone	Undead
205	Nightbane Dark Runner	Humanoid
206	Nightbane Vile Fang	Humanoid
207	Narasim Aluswynd	Humanoid
208	[UNUSED] Riverpaw Pack Warder	Humanoid
209	[UNUSED] Riverpaw Bone Chanter	Humanoid
210	Bone Chewer	Undead
211	Ogre	Humanoid
212	Splinter Fist Warrior	Humanoid
213	Starving Dire Wolf	Beast
215	Defias Night Runner	Humanoid
217	Venom Web Spider	Beast
218	Grave Robber	Humanoid
219	Groundskeeper Lomar	Humanoid
220	[UNUSED] Khebil Steelsmith	Humanoid
221	Dannus	Humanoid
222	Nillen Andemar	Humanoid
223	Dan Golthas	Humanoid
224	Zek Marston	Humanoid
225	Gavin Gnarltree	Humanoid
226	Morg Gnarltree	Humanoid
227	Mabel Solaj	Humanoid
228	Avette Fellwood	Humanoid
229	Vaious	Humanoid
230	Thornton Fellwood	Humanoid
232	Farmer Ray	Humanoid
233	Farmer Saldean	Humanoid
234	Gryan Stoutmantle	Humanoid
235	Salma Saldean	Humanoid
237	Farmer Furlbrow	Humanoid
238	Verna Furlbrow	Humanoid
239	Grimbooze Thunderbrew	Humanoid
240	Marshal Dughan	Humanoid
241	Remy "Two Times"	Humanoid
242	Horras Brackwell	Humanoid
243	[UNUSED] Greeby Mudwhisker TEST	Humanoid
244	Ma Stonefield	Humanoid
246	"Auntie" Bernice Stonefield	Humanoid
247	Billy Maclure	Humanoid
248	Gramma Stonefield	Humanoid
250	Pa Maclure	Humanoid
251	Maybell Maclure	Humanoid
252	Tommy Joe Stonefield	Humanoid
253	William Pestle	Humanoid
255	Gerard Tiller	Humanoid
257	Kobold Worker	Humanoid
258	Joshua Maclure	Humanoid
260	[UNUSED] Elwynn Tower Guard	Humanoid
261	Guard Thomas	Humanoid
262	Half-eaten body	Demon
263	Lord Ello Ebonlocke	Humanoid
264	Commander Althea Ebonlocke	Humanoid
265	Madame Eva	Humanoid
266	Wiley the Black	Humanoid
267	Clerk Daltry	Humanoid
268	Sirra Von'Indi	Humanoid
269	Role Dreuger	Humanoid
270	Councilman Millstipe	Humanoid
271	Ambassador Berrybuck	Humanoid
272	Chef Grual	Humanoid
273	Tavernkeep Smitts	Humanoid
274	Barkeep Hann	Humanoid
275	Whit Wantmal	Humanoid
276	Viktori Prism'Antras	Humanoid
277	Roberto Pupellyverbos	Humanoid
278	Sara Timberlain	Humanoid
279	Morgan Pestle	Humanoid
280	Placeholder - Jasperlode Mine	Demon
281	Kobold Tank	Humanoid
282	Kobold Spellcaster	Humanoid
283	Kobold Healer	Humanoid
284	Brown Horse	Beast
285	Murloc	Humanoid
286	Old Rotten Gill	Humanoid
287	Placeholder - Darkhollow Mine	Demon
288	Jitters	Humanoid
289	Abercrombie	Humanoid
290	Placeholder - Fargodeep Mine	Demon
291	Placeholder Chest of Drawers	Demon
294	Marshal Haggard	Humanoid
295	Innkeeper Farley	Humanoid
296	[UNUSED] Goodmother Jans	Humanoid
297	Caretaker Folsom	Humanoid
298	[UNUSED] Aunt Bethda	Humanoid
299	Young Wolf	Beast
300	Zzarc' Vul	Humanoid
301	[UNUSED] Brog'Mud	Humanoid
302	Blind Mary	Undead
303	Placeholder Interactive Doodad - jk	Beast
304	Riding Horse (Felsteed)	Demon
305	Riding Horse (White Stallion)	Beast
306	Riding Horse (Palomino)	Beast
307	Pinto	Beast
308	Black Stallion	Beast
309	Rolf's corpse	Demon
311	Sven Yorgen	Humanoid
313	Theocritus	Humanoid
314	Eliza	Undead
315	Stalvan Mistmantle	Undead
318	[UNUSED] Brother Akil	Humanoid
319	[UNUSED] Brother Benthas	Humanoid
320	[UNUSED] Brother Cryus	Humanoid
321	[UNUSED] Brother Deros	Humanoid
322	[UNUSED] Brother Enoch	Humanoid
323	[UNUSED] Brother Farthing	Humanoid
324	[UNUSED] Brother Greishan	Humanoid
325	Hogan Ference	Humanoid
326	[UNUSED] Brother Ictharin	Humanoid
327	Goldtooth	Humanoid
328	Zaldimar Wefhellt	Humanoid
329	Earth Elemental	Elemental
330	Princess	Beast
331	Maginor Dumas	Humanoid
332	Master Mathias Shaw	Humanoid
333	[UNUSED] Edwardo the Jester	Humanoid
334	Gath'Ilzogg	Humanoid
335	Singe	Dragonkin
336	[UNUSED] Rin Tal'Vara	Humanoid
338	Mazen Mac'Nadir	Humanoid
339	[UNUSED] Helgor the Pugilist	Humanoid
340	Kendor Kabonka	Humanoid
341	Foreman Oslow	Humanoid
342	Martie Jainrose	Humanoid
343	Chef Breanna	Humanoid
344	Magistrate Solomon	Humanoid
345	Bellygrub	Beast
346	Barkeep Daniels	Humanoid
347	Grizzle Halfmane	Humanoid
348	Zem Leeward	Humanoid
349	Corporal Keeshan	Humanoid
351	Peasant	Humanoid
352	Dungar Longdrink	Humanoid
353	Antonia Dart	Humanoid
354	[UNUSED] Grall Twomoons	Humanoid
356	Black Wolf	Beast
358	Timber Wolf	Beast
359	Riding Wolf (Winter)	Beast
364	Slime	Not specified
365	Scott's Flying Mount	Not specified
370	Boy	Humanoid
371	Girl	Humanoid
372	Karm Ironquill	Humanoid
373	Murak Winterborn	Humanoid
374	Cog Glitzspinner	Humanoid
375	Priestess Anetta	Humanoid
376	High Priestess Laurena	Humanoid
377	Priestess Josetta	Humanoid
379	Darcy	Humanoid
380	[UNUSED] Waldin Thorbatt	Humanoid
381	Dockmaster Baren	Humanoid
382	Marshal Marris	Humanoid
383	Jason Mathers	Humanoid
384	Katie Hunter	Humanoid
385	Horse	Critter
386	[UNUSED] Ulric the Grim	Humanoid
387	Lord Sammuel	Humanoid
388	Bromos Murphy	Humanoid
389	Lord Lantinga	Humanoid
390	Porcine Entourage	Beast
391	Old Murk-Eye	Humanoid
392	Captain Grayson	Undead
393	Tame Wolf	Beast
395	Markus	Humanoid
397	Morganth	Humanoid
412	Stitches	Undead
415	Verner Osgood	Humanoid
416	Imp	Demon
417	Felhunter	Demon
418	Lesser Voidwalker	Demon
420	Shagu	
422	Murloc Flesheater	Humanoid
423	Redridge Mongrel	Humanoid
424	Redridge Poacher	Humanoid
426	Redridge Brute	Humanoid
428	Dire Condor	Beast
429	Shadowhide Darkweaver	Humanoid
430	Redridge Mystic	Humanoid
431	Shadowhide Slayer	Humanoid
432	Shadowhide Brute	Humanoid
433	Shadowhide Gnoll	Humanoid
434	Rabid Shadowhide Gnoll	Humanoid
435	Blackrock Champion	Humanoid
436	Blackrock Shadowcaster	Humanoid
437	Blackrock Renegade	Humanoid
440	Blackrock Grunt	Humanoid
441	Black Dragon Whelp	Dragonkin
442	Tarantula	Beast
444	[UNUSED] Goreripper	Beast
445	Redridge Alpha	Humanoid
446	Redridge Basher	Humanoid
448	Hogger	Humanoid
449	Defias Knuckleduster	Humanoid
450	Defias Renegade Mage	Humanoid
452	Riverpaw Bandit	Humanoid
453	Riverpaw Mystic	Humanoid
454	Young Goretusk	Beast
456	Murloc Minor Oracle	Humanoid
458	Murloc Hunter	Humanoid
459	Drusilla La Salle	Humanoid
460	Alamar Grimm	Humanoid
461	Demisette Cloyce	Humanoid
462	Vultros	Beast
464	Guard Parker	Humanoid
465	Barkeep Dobbins	Humanoid
466	General Marcus Jonathan	Humanoid
467	The Defias Traitor	Humanoid
468	Town Crier	Humanoid
469	Lieutenant Doren	Humanoid
470	[UNUSED] Scribe Colburg	Humanoid
471	Mother Fang	Beast
472	Fedfennel	Humanoid
473	Morgan the Collector	Humanoid
474	Defias Rogue Wizard	Humanoid
475	Kobold Tunneler	Humanoid
476	Kobold Geomancer	Humanoid
478	Riverpaw Outrunner	Humanoid
480	Rusty Harvest Golem	Mechanical
481	Defias Footpad	Humanoid
482	Elling Trias	Humanoid
483	Elaine Trias	Humanoid
485	Blackrock Outrunner	Humanoid
486	Tharil'zun	Humanoid
487	Protector Bialon	Humanoid
488	Protector Weaver	Humanoid
489	Protector Dutfield	Humanoid
490	Protector Gariel	Humanoid
491	Quartermaster Lewis	Humanoid
494	Watcher Bukouris	Humanoid
495	Watcher Keefer	Humanoid
496	[UNUSED] Watcher Kleeman	Humanoid
497	[UNUSED] Watcher Benjamin	Humanoid
498	[UNUSED] Watcher Larsen	Humanoid
499	Watcher Paige	Humanoid
500	Riverpaw Scout	Humanoid
501	Riverpaw Herbalist	Humanoid
502	Benny Blaanco	Humanoid
503	Lord Malathrom	Undead
504	Defias Trapper	Humanoid
505	Greater Tarantula	Beast
506	Sergeant Brashclaw	Humanoid
507	Fenros	Humanoid
509	[UNUSED] Long Fang	Humanoid
510	Water Elemental	Elemental
511	Insane Ghoul	Undead
513	Murloc Netter	Humanoid
514	Smith Argus	Humanoid
515	Murloc Raider	Humanoid
516	[UNUSED] Riverpaw Hunter	Humanoid
517	Murloc Oracle	Humanoid
518	Yowler	Humanoid
519	Slark	Humanoid
520	Brack	Humanoid
521	Lupos	Beast
522	Mor'Ladim	Undead
523	Thor	Humanoid
524	Rockhide Boar	Beast
525	Mangy Wolf	Beast
531	Skeletal Fiend	Undead
533	Nightbane Shadow Weaver	Humanoid
534	Nefaru	Humanoid
535	[UNUSED] Savar	Humanoid
536	[UNUSED] Rhal'Del	Humanoid
538	[UNUSED] Buk'Cha	Humanoid
539	Pygmy Venom Web Spider	Beast
541	Riding Gryphon	Beast
542	Califex of the Deep Wood	Humanoid
543	Nalesette Wildbringer	Humanoid
544	Murloc Nightcrawler	Humanoid
545	Murloc Tidecaller	Humanoid
547	Great Goretusk	Beast
548	Murloc Minor Tidecaller	Humanoid
550	Defias Messenger	Humanoid
564	Kobold Slave	Humanoid
565	Rabid Dire Wolf	Beast
566	V'rex	Humanoid
567	Blacknails	Humanoid
568	Shadowhide Warrior	Humanoid
569	Green Recluse	Beast
570	Brain Eater	Undead
572	Leprithus	Undead
573	Foe Reaper 4000	Mechanical
574	Naraxis	Beast
575	Fire Elemental	Elemental
576	Watcher Ladimore	Humanoid
578	Murloc Scout	Humanoid
579	Shadowhide Assassin	Humanoid
580	Redridge Drudger	Humanoid
582	Old Blanchy	Critter
583	Defias Ambusher	Humanoid
584	Kazon	Humanoid
586	[UNUSED] Watcher Kern	Humanoid
587	Bloodscalp Warrior	Humanoid
588	Bloodscalp Scout	Humanoid
589	Defias Pillager	Humanoid
590	Defias Looter	Humanoid
592	[UNUSED] Defias Arsonist	Humanoid
594	Defias Henchman	Humanoid
595	Bloodscalp Hunter	Humanoid
596	Brainwashed Noble	Humanoid
597	Bloodscalp Berserker	Humanoid
598	Defias Miner	Humanoid
599	Marisa du'Paige	Humanoid
601	Capo the Mean	Humanoid
603	Grimtooth	Humanoid
604	Plague Spreader	Undead
605	[UNUSED] Mr. Whipple	Humanoid
606	[UNUSED] Mrs. Whipple	Humanoid
607	[UNUSED] Johnny Whipple	Humanoid
609	[UNUSED] Grandpa Whipple	Humanoid
610	[UNUSED] Rabid Gina Whipple	Humanoid
611	[UNUSED] Rabid Mr. Whipple	Humanoid
612	[UNUSED] Rabid Mrs. Whipple	Humanoid
613	[UNUSED] Rabid Johnny Whipple	Humanoid
614	[UNUSED] Rabid Grandpa Whipple	Humanoid
615	Blackrock Tracker	Humanoid
616	Chatter	Beast
619	Defias Conjurer	Humanoid
620	Chicken	Critter
622	Goblin Engineer	Humanoid
623	Skeletal Miner	Undead
624	Undead Excavator	Undead
625	Undead Dynamiter	Undead
626	Foreman Thistlenettle	Undead
628	Black Ravager	Beast
631	pnagle's test dude	Humanoid
633	Elaine Carevin	Humanoid
634	Defias Overseer	Humanoid
636	Defias Blackguard	Humanoid
638	Goblin Mercenary	Humanoid
639	Edwin VanCleef	Humanoid
641	Goblin Woodcarver	Humanoid
642	Sneed's Shredder	Mechanical
643	Sneed	Humanoid
644	Rhahk'Zor	Humanoid
645	Cookie	Humanoid
646	Mr. Smite	Humanoid
647	Captain Greenskin	Humanoid
648	Bridge Worker Trent	Humanoid
649	Bridge Worker Dmitri	Humanoid
650	Bridge Worker Jess	Humanoid
651	Bridge Worker Daniel	Humanoid
652	Bridge Worker Matthew	Humanoid
653	Bridge Worker Alex	Humanoid
656	Wilder Thistlenettle	Humanoid
657	Defias Pirate	Humanoid
658	Sten Stoutarm	Humanoid
659	El Pollo Grande	Beast
660	Bloodscalp Witch Doctor	Humanoid
661	Jonathan Carevin	Humanoid
663	Calor	Humanoid
664	Benjamin Carevin	Humanoid
667	Skullsplitter Warrior	Humanoid
669	Skullsplitter Hunter	Humanoid
670	Skullsplitter Witch Doctor	Humanoid
671	Bloodscalp Headhunter	Humanoid
672	Skullsplitter Spiritchaser	Humanoid
674	Venture Co. Strip Miner	Humanoid
675	Venture Co. Foreman	Humanoid
676	Venture Co. Surveyor	Humanoid
677	Venture Co. Tinkerer	Humanoid
678	Mosh'Ogg Mauler	Humanoid
679	Mosh'Ogg Shaman	Humanoid
680	Mosh'Ogg Lord	Humanoid
681	Young Stranglethorn Tiger	Beast
682	Stranglethorn Tiger	Beast
683	Young Panther	Beast
684	Shadowmaw Panther	Beast
685	Stranglethorn Raptor	Beast
686	Lashtail Raptor	Beast
687	Jungle Stalker	Beast
688	Stone Maw Basilisk	Beast
689	Crystal Spine Basilisk	Beast
690	Cold Eye Basilisk	Beast
691	Lesser Water Elemental	Elemental
693	Secondary Skill Trainer	Humanoid
694	Bloodscalp Axe Thrower	Humanoid
696	Skullsplitter Axe Thrower	Humanoid
697	Bloodscalp Shaman	Humanoid
698	Bloodscalp Tiger	Beast
699	Bloodscalp Beastmaster	Humanoid
700	Bloodscalp Panther	Beast
701	Bloodscalp Mystic	Humanoid
702	Bloodscalp Scavenger	Humanoid
703	Lieutenant Fangore	Humanoid
704	Ragged Timber Wolf	Beast
705	Ragged Young Wolf	Beast
706	Frostmane Troll Whelp	Humanoid
707	Rockjaw Trogg	Humanoid
708	Small Crag Boar	Beast
709	Mosh'Ogg Warmonger	Humanoid
710	Mosh'Ogg Spellcrafter	Humanoid
711	Ardo Dirtpaw	Humanoid
712	Redridge Thrasher	Humanoid
713	Balir Frosthammer	Humanoid
714	Talin Keeneye	Humanoid
715	Hemet Nesingwary	Humanoid
716	Barnil Stonepot	Humanoid
717	Ajeck Rouack	Humanoid
718	Sir S. J. Erlgadin	Humanoid
721	Rabbit	Critter
723	Mosh'Ogg Butcher	Humanoid
724	Burly Rockjaw Trogg	Humanoid
725	[UNUSED] Skeletal Enforcer	Undead
727	Ironforge Mountaineer	Humanoid
728	Bhag'thera	Beast
729	Sin'Dall	Beast
730	Tethis	Beast
731	King Bangalash	Beast
732	Murloc Lurker	Humanoid
733	Sergeant Yohwa	Humanoid
734	Corporal Bluth	Humanoid
735	Murloc Streamrunner	Humanoid
736	Panther	Beast
737	Kebok	Humanoid
738	Private Thorsen	Humanoid
739	Brother Nimetz	Humanoid
740	Adolescent Whelp	Dragonkin
741	Dreaming Whelp	Dragonkin
742	Green Wyrmkin	Dragonkin
743	Wyrmkin Dreamwalker	Dragonkin
744	Green Scalebane	Dragonkin
745	Scalebane Captain	Dragonkin
746	Elder Dragonkin	Dragonkin
747	Marsh Murloc	Humanoid
749	Marsh Murkdweller	Humanoid
750	Marsh Inkspewer	Humanoid
751	Marsh Flesheater	Humanoid
752	Marsh Oracle	Humanoid
753	[UNUSED] Rebel Soldier	Humanoid
754	Rebel Watchman	Humanoid
755	Lost One Mudlurker	Humanoid
756	Skullsplitter Panther	Beast
757	Lost One Fisherman	Humanoid
758	Skullsplitter Tiger	Beast
759	Lost One Hunter	Humanoid
760	Lost One Muckdweller	Humanoid
761	Lost One Seer	Humanoid
762	Lost One Riftseeker	Humanoid
763	Lost One Chieftain	Humanoid
764	Swampwalker	Elemental
765	Swampwalker Elder	Elemental
766	Tangled Horror	Elemental
767	Swamp Jaguar	Beast
768	Shadow Panther	Beast
769	Deathstrike Tarantula	Beast
770	Corporal Kaleb	Humanoid
771	Commander Felstrom	Undead
772	Stranglethorn Tigress	Beast
773	Krazek	Humanoid
775	Kurzen's Agent	Humanoid
777	Amy Davenport	Humanoid
780	Skullsplitter Mystic	Humanoid
781	Skullsplitter Headhunter	Humanoid
782	Skullsplitter Scout	Humanoid
783	Skullsplitter Berserker	Humanoid
784	Skullsplitter Beastmaster	Humanoid
785	Skeletal Warder	Undead
786	Grelin Whitebeard	Humanoid
787	Skeletal Healer	Undead
789	Kimberly Hiett	Humanoid
790	Karen Taylor	Humanoid
791	Lindsay Ashlock	Humanoid
793	Kara Adams	Humanoid
794	Matt	Humanoid
795	Mark	Humanoid
796	Joshua	Humanoid
797	Bo	Humanoid
798	Solomon	Humanoid
799	Kevin	Humanoid
800	Kyle	Humanoid
801	Eric	Humanoid
802	Jay	Humanoid
804	Dana	Humanoid
805	Cameron	Humanoid
806	John	Humanoid
807	Lisa	Humanoid
808	Grik'nir the Cold	Humanoid
809	[UNUSED] Smith Theo	Humanoid
810	Aaron	Humanoid
811	Jose	Humanoid
812	Alma Jainrose	Humanoid
813	Colonel Kurzen	Humanoid
814	Sergeant Malthus	Humanoid
815	Bookie Herod	Humanoid
818	Mai'Zoth	Humanoid
819	Servant of Ilgalar	Demon
820	Scout Riell	Humanoid
821	Captain Danuvin	Humanoid
822	Young Forest Bear	Beast
823	Deputy Willem	Humanoid
824	Defias Digger	Humanoid
826	Watcher Jan	Humanoid
827	Watcher Mocarski	Humanoid
828	Watcher Petras	Humanoid
829	Adlin Pridedrift	Humanoid
830	Sand Crawler	Beast
831	Sea Crawler	Beast
832	Dust Devil	Elemental
833	Coyote Packleader	Beast
834	Coyote	Beast
836	Durnan Furcutter	Humanoid
837	Branstock Khalder	Humanoid
840	Watcher Backus	Humanoid
841	Harl Cutter	Humanoid
842	Lumberjack	Humanoid
843	Gina MacGregor	Humanoid
844	Antonio Perelli	Humanoid
846	Ghoul	Undead
847	Nathan	Humanoid
848	Madison	Humanoid
849	Rachel	Humanoid
850	Erin	Humanoid
851	Hannah	Humanoid
852	Feral Spirit	Not specified
853	Coldridge Mountaineer	Humanoid
854	Young Jungle Stalker	Beast
855	Young Stranglethorn Raptor	Beast
856	Young Lashtail Raptor	Beast
857	Donal Osgood	Humanoid
858	Sorrow Spinner	Beast
859	Guard Berton	Humanoid
860	Pet Wolf	Humanoid
861	Stonard Scout	Humanoid
862	Stonard Explorer	Humanoid
863	Stonard Hunter	Humanoid
864	Stonard Orc	Humanoid
865	Stonard Wayfinder	Humanoid
866	Stonard Grunt	Humanoid
867	Stonard Cartographer	Humanoid
868	Stonard Shaman	Humanoid
869	Protector Dorana	Humanoid
870	Protector Deni	Humanoid
871	Saltscale Warrior	Humanoid
873	Saltscale Oracle	Humanoid
874	Protector Korelor	Humanoid
875	Saltscale Tide Lord	Humanoid
876	Protector Leick	Humanoid
877	Saltscale Forager	Humanoid
878	Scout Galiaan	Humanoid
879	Saltscale Hunter	Humanoid
880	Erlan Drudgemoor	Humanoid
881	Surena Caledon	Humanoid
882	Bone Caster	Undead
883	Deer	Critter
885	Watcher Keller	Humanoid
886	Watcher Hartin	Humanoid
887	Watcher Jordan	Humanoid
888	Watcher Dodds	Humanoid
889	Splinter Fist Ogre	Humanoid
890	Fawn	Critter
891	Splinter Fist Fire Weaver	Humanoid
892	Splinter Fist Taskmaster	Humanoid
893	Lars	Humanoid
894	Homer Stonefield	Humanoid
895	Thorgas Grimson	Humanoid
896	Veldan Lightfoot	Humanoid
897	[UNUSED] Brannon Aybara (TEMP)	Humanoid
898	Nightbane Worgen	Humanoid
900	Bailiff Conacher	Humanoid
903	Guard Howe	Humanoid
904	[UNUSED] Regna Khurn	Humanoid
905	Sharptooth Frenzy	Beast
906	Maximillian Crowe	Humanoid
907	Keras Wolfheart	Humanoid
908	Flora Silverwind	Humanoid
909	Defias Night Blade	Humanoid
910	Defias Enchanter	Humanoid
911	Llane Beshere	Humanoid
912	Thran Khorman	Humanoid
913	Lyria Du Lac	Humanoid
914	Ander Germaine	Humanoid
915	Jorik Kerridan	Humanoid
916	Solm Hargrin	Humanoid
917	Keryn Sylvius	Humanoid
918	Osborne the Night Man	Humanoid
919	[UNUSED] [PH] Berail Spiritwhisper	Humanoid
920	Nightbane Tainted One	Humanoid
921	Venture Co. Lumberjack	Humanoid
922	Silt Crawler	Beast
923	Young Black Ravager	Beast
924	[UNUSED] Lesser Arachnid	Beast
925	Brother Sammuel	Humanoid
926	Bromos Grummner	Humanoid
927	Brother Wilhelm	Humanoid
928	Lord Grayson Shadowbreaker	Humanoid
929	Dreadlord Malganis	Demon
930	Black Widow Hatchling	Beast
931	Ariena Stormfeather	Humanoid
932	Guard Ashlock	Humanoid
933	Guard Hiett	Humanoid
934	Guard Clarke	Humanoid
935	Guard Pearce	Humanoid
936	Guard Adams	Humanoid
937	Kurzen Jungle Fighter	Humanoid
938	Kurzen Commando	Humanoid
939	Kurzen Elite	Humanoid
940	Kurzen Medicine Man	Humanoid
941	Kurzen Headshrinker	Humanoid
942	Kurzen Witch Doctor	Humanoid
943	Kurzen Wrangler	Humanoid
944	Marryk Nurribit	Humanoid
945	Rybrad Coldbank	Humanoid
946	Frostmane Novice	Humanoid
947	Rohh the Silent	Humanoid
948	Rotted One	Undead
949	Carrion Recluse	Beast
950	Swamp Talker	Humanoid
951	Brother Paxton	Humanoid
952	Brother Neals	Humanoid
953	Spawn Test One	Humanoid
954	Kat Sampson	Humanoid
955	Sergeant De Vries	Humanoid
956	Dorin Songblade	Humanoid
957	Dane Lindgren	Humanoid
958	Dawn Brightstar	Humanoid
959	Morley Eberlein	Humanoid
960	Gunder Thornbush	Humanoid
963	Deputy Rainer	Humanoid
976	Kurzen War Tiger	Beast
977	Kurzen War Panther	Beast
978	Kurzen Subchief	Humanoid
979	Kurzen Shadow Hunter	Humanoid
980	Grimnal	Humanoid
981	Hartash	Humanoid
982	Thultash	Humanoid
983	Thultazor	Humanoid
984	Thralosh	Humanoid
985	Malosh	Humanoid
986	Haromm	Humanoid
987	Ogromm	Humanoid
988	Kartosh	Humanoid
989	Banalash	Humanoid
994	Nahr'ek da Howler	Humanoid
995	Nahr'ek's Pack	Beast
996	Master Tailor	Humanoid
999	Watcher Royce	Humanoid
1000	Watcher Blomberg	Humanoid
1001	Watcher Hutchins	Humanoid
1007	Mosshide Gnoll	Humanoid
1008	Mosshide Mongrel	Humanoid
1009	Mosshide Mistweaver	Humanoid
1010	Mosshide Fenrunner	Humanoid
1011	Mosshide Trapper	Humanoid
1012	Mosshide Brute	Humanoid
1013	Mosshide Mystic	Humanoid
1014	Mosshide Alpha	Humanoid
1015	Highland Raptor	Beast
1016	Highland Lashtail	Beast
1017	Highland Scytheclaw	Beast
1018	Highland Razormaw	Beast
1019	Elder Razormaw	Beast
1020	Mottled Raptor	Beast
1021	Mottled Screecher	Beast
1022	Mottled Scytheclaw	Beast
1023	Mottled Razormaw	Beast
1024	Bluegill Murloc	Humanoid
1025	Bluegill Puddlejumper	Humanoid
1026	Bluegill Forager	Humanoid
1027	Bluegill Warrior	Humanoid
1028	Bluegill Muckdweller	Humanoid
1029	Bluegill Oracle	Humanoid
1030	Black Slime	Not specified
1031	Crimson Ooze	Not specified
1032	Black Ooze	Not specified
1033	Monstrous Ooze	Not specified
1034	Dragonmaw Raider	Humanoid
1035	Dragonmaw Swamprunner	Humanoid
1036	Dragonmaw Centurion	Humanoid
1037	Dragonmaw Battlemaster	Humanoid
1038	Dragonmaw Shadowwarder	Humanoid
1039	Fen Dweller	Elemental
1040	Fen Creeper	Elemental
1041	Fen Lord	Elemental
1042	Red Whelp	Dragonkin
1043	Lost Whelp	Dragonkin
1044	Flamesnorting Whelp	Dragonkin
1045	Red Dragonspawn	Dragonkin
1046	Red Wyrmkin	Dragonkin
1047	Red Scalebane	Dragonkin
1048	Scalebane Lieutenant	Dragonkin
1049	Wyrmkin Firebrand	Dragonkin
1050	Scalebane Royal Guard	Dragonkin
1051	Dark Iron Dwarf	Humanoid
1052	Dark Iron Saboteur	Humanoid
1053	Dark Iron Tunneler	Humanoid
1054	Dark Iron Demolitionist	Humanoid
1055	Dreamhunter	Dragonkin
1056	Emerald Sentinel	Dragonkin
1057	Dragonmaw Bonewarder	Humanoid
1058	[UNUSED] Truek	Humanoid
1059	Ana'thek the Cruel	Humanoid
1060	Mogh the Undying	Humanoid
1061	Gan'zulah	Humanoid
1062	Nezzliok the Dire	Humanoid
1063	Jade	Dragonkin
1064	Grom'gol Grunt	Humanoid
1065	Riverpaw Shaman	Humanoid
1066	Mottled Riptooth	Beast
1067	Riverpaw Scavenger	Humanoid
1068	Gorn	Humanoid
1069	Crimson Whelp	Dragonkin
1070	Deputy Feldon	Humanoid
1071	Longbraid the Grim	Humanoid
1072	Roggo Harlbarrow	Humanoid
1073	Ashlan Stonesmirk	Humanoid
1074	Motley Garmason	Humanoid
1075	Rhag Garmason	Humanoid
1076	Merrin Rockweaver	Humanoid
1077	Prospector Whelgar	Humanoid
1078	Ormer Ironbraid	Humanoid
1081	Mire Lord	Elemental
1082	Sawtooth Crocolisk	Beast
1083	Murloc Shorestriker	Humanoid
1084	Young Sawtooth Crocolisk	Beast
1085	Elder Stranglethorn Tiger	Beast
1087	Sawtooth Snapper	Beast
1088	Monstrous Crawler	Beast
1089	Mountaineer Cobbleflint	Humanoid
1090	Mountaineer Wallbang	Humanoid
1091	Mountaineer Gravelgaw	Humanoid
1092	Captain Rugelfuss	Humanoid
1093	Chief Engineer Hinderweir VII	Humanoid
1094	Venture Co. Miner	Humanoid
1095	Venture Co. Workboss	Humanoid
1096	Venture Co. Geologist	Humanoid
1097	Venture Co. Mechanic	Humanoid
1098	Watcher Merant	Humanoid
1099	Watcher Gelwin	Humanoid
1100	Watcher Selkin	Humanoid
1101	Watcher Thayer	Humanoid
1103	Eldrin	Humanoid
1104	Grundel Harkin	Humanoid
1105	Jern Hornhelm	Humanoid
1106	Lost One Cook	Humanoid
1108	Mistvale Gorilla	Beast
1109	Fleshripper	Beast
1110	Skeletal Raider	Undead
1111	Leech Stalker	Beast
1112	Leech Widow	Beast
1114	Jungle Thunderer	Beast
1115	Rockjaw Skullthumper	Humanoid
1116	Rockjaw Ambusher	Humanoid
1117	Rockjaw Bonesnapper	Humanoid
1118	Rockjaw Backbreaker	Humanoid
1119	Hammerspine	Humanoid
1120	Frostmane Troll	Humanoid
1121	Frostmane Snowstrider	Humanoid
1122	Frostmane Hideskinner	Humanoid
1123	Frostmane Headhunter	Humanoid
1124	Frostmane Shadowcaster	Humanoid
1125	Crag Boar	Beast
1126	Large Crag Boar	Beast
1127	Elder Crag Boar	Beast
1128	Young Black Bear	Beast
1129	Black Bear	Beast
1130	Bjarn	Beast
1131	Winter Wolf	Beast
1132	Timber	Beast
1133	Starving Winter Wolf	Beast
1134	Young Wendigo	Humanoid
1135	Wendigo	Humanoid
1137	Edan the Howler	Humanoid
1138	Snow Tracker Wolf	Beast
1139	Magistrate Bluntnose	Humanoid
1140	Razormaw Matriarch	Beast
1141	Angus Stern	Humanoid
1142	Mosh'Ogg Brute	Humanoid
1144	Mosh'Ogg Witch Doctor	Humanoid
1146	Vharr	Humanoid
1147	Hragran	Humanoid
1148	Nerrist	Humanoid
1149	Uthok	Humanoid
1150	River Crocolisk	Beast
1151	Saltwater Crocolisk	Beast
1152	Snapjaw Crocolisk	Beast
1153	Torren Squarejaw	Humanoid
1154	Marek Ironheart	Humanoid
1155	Kelt Thomasin	Humanoid
1156	Vyrin Swiftwind	Humanoid
1157	Cursed Sailor	Undead
1158	Cursed Marine	Undead
1159	First Mate Snellig	Undead
1160	Captain Halyndor	Undead
1161	Stonesplinter Trogg	Humanoid
1162	Stonesplinter Scout	Humanoid
1163	Stonesplinter Skullthumper	Humanoid
1164	Stonesplinter Bonesnapper	Humanoid
1165	Stonesplinter Geomancer	Humanoid
1166	Stonesplinter Seer	Humanoid
1167	Stonesplinter Digger	Humanoid
1169	Dark Iron Insurgent	Humanoid
1171	Dark Iron Guerrilla	Humanoid
1172	Tunnel Rat Vermin	Humanoid
1173	Tunnel Rat Scout	Humanoid
1174	Tunnel Rat Geomancer	Humanoid
1175	Tunnel Rat Digger	Humanoid
1176	Tunnel Rat Forager	Humanoid
1177	Tunnel Rat Surveyor	Humanoid
1178	Mo'grosh Ogre	Humanoid
1179	Mo'grosh Enforcer	Humanoid
1180	Mo'grosh Brute	Humanoid
1181	Mo'grosh Shaman	Humanoid
1182	Brother Anton	Humanoid
1183	Mo'grosh Mystic	Humanoid
1184	Cliff Lurker	Beast
1185	Wood Lurker	Beast
1186	Elder Black Bear	Beast
1187	Daryl the Youngling	Humanoid
1188	Grizzled Black Bear	Beast
1189	Black Bear Patriarch	Beast
1190	Mountain Boar	Beast
1191	Mangy Mountain Boar	Beast
1192	Elder Mountain Boar	Beast
1193	Loch Frenzy	Beast
1194	Mountain Buzzard	Beast
1195	Forest Lurker	Beast
1196	Ice Claw Bear	Beast
1197	Stonesplinter Shaman	Humanoid
1198	Rallic Finn	Humanoid
1199	Juvenile Snow Leopard	Beast
1200	Morbent Fel	Humanoid
1201	Snow Leopard	Beast
1202	Tunnel Rat Kobold	Humanoid
1203	Watcher Sarys	Humanoid
1204	Watcher Corwin	Humanoid
1205	Grawmug	Humanoid
1206	Gnasher	Humanoid
1207	Brawler	Humanoid
1210	Chok'sul	Humanoid
1211	Leper Gnome	Humanoid
1212	Bishop Farthing	Humanoid
1213	Godric Rothgar	Humanoid
1214	Aldren Cordon	Humanoid
1215	Alchemist Mallory	Humanoid
1216	Shore Crawler	Beast
1217	Glorin Steelbrow	Humanoid
1218	Herbalist Pomeroy	Humanoid
1222	Dark Iron Sapper	Humanoid
1224	Young Threshadon	Beast
1225	Ol' Sooty	Beast
1226	Maxan Anvol	Humanoid
1227	Rygal Rocknell	Humanoid
1228	Magis Sparkmantle	Humanoid
1229	Granis Swiftaxe	Humanoid
1230	[UNUSED] Lexin Haze	Humanoid
1231	Grif Wildheart	Humanoid
1232	Azar Stronghammer	Humanoid
1233	Shaethis Darkoak	Humanoid
1234	Hogral Bakkan	Humanoid
1235	Maryann Grapefoot	Humanoid
1236	Kobold Digger	Humanoid
1237	Kazan Mogosh	Humanoid
1238	Gamili Frosthide	Humanoid
1239	First Mate Fitzsimmons	Humanoid
1240	Boran Ironclink	Humanoid
1241	Tognus Flintfire	Humanoid
1242	Karl Boran	Humanoid
1243	Hegnar Rumbleshot	Humanoid
1244	Rethiel the Greenwarden	Elemental
1245	Kogan Forgestone	Humanoid
1246	Vosur Brakthel	Humanoid
1247	Innkeeper Belm	Humanoid
1249	Quartermaster Hudson	Humanoid
1250	Drake Lindgren	Humanoid
1251	Splinter Fist Firemonger	Humanoid
1252	Senir Whitebeard	Humanoid
1253	Father Gavin	Humanoid
1254	Foreman Stonebrow	Humanoid
1255	Prospector Gehn	Humanoid
1256	Quarrymaster Thesten	Humanoid
1257	Keldric Boucher	Humanoid
1258	Black Ravager Mastiff	Beast
1259	Gobbler	Humanoid
1260	Great Father Arctikus	Humanoid
1261	Veron Amberstill	Humanoid
1262	White Ram	Critter
1263	Yarlyn Amberstill	Humanoid
1265	Rudra Amberstill	Humanoid
1266	Tundra MacGrann	Humanoid
1267	Ragnar Thunderbrew	Humanoid
1268	Ozzie Togglevolt	Humanoid
1269	Razzle Sprysprocket	Humanoid
1270	Fetid Corpse	Undead
1271	Old Icebeard	Humanoid
1273	Grawn Thromwyn	Humanoid
1274	Senator Barin Redstone	Humanoid
1275	Kyra Boucher	Humanoid
1276	Mountaineer Brokk	Humanoid
1277	Mountaineer Ganin	Humanoid
1278	Mountaineer Stenn	Humanoid
1279	Mountaineer Flint	Humanoid
1280	Mountaineer Droken	Humanoid
1281	Mountaineer Zaren	Humanoid
1282	Mountaineer Veek	Humanoid
1283	Mountaineer Kalmir	Humanoid
1284	Archbishop Benedictus	Humanoid
1285	Thurman Mullby	Humanoid
1286	Edna Mullby	Humanoid
1287	Marda Weller	Humanoid
1288	[UNUSED] Hevram Bristol	Humanoid
1289	Gunther Weller	Humanoid
1290	[UNUSED] Winston Bagley	Humanoid
1291	Carla Granger	Humanoid
1292	Maris Granger	Humanoid
1293	[UNUSED] Gerard Granger	Humanoid
1294	Aldric Moore	Humanoid
1295	Lara Moore	Humanoid
1296	Felder Stover	Humanoid
1297	Lina Stover	Humanoid
1298	Frederick Stover	Humanoid
1299	Lisbeth Schneider	Humanoid
1300	Lawrence Schneider	Humanoid
1301	Julia Gallina	Humanoid
1302	Bernard Gump	Humanoid
1303	Felicia Gump	Humanoid
1304	Darian Singh	Humanoid
1305	Jarel Moor	Humanoid
1306	[UNUSED] Melechan Damodred	Humanoid
1307	Charys Yserian	Humanoid
1308	Owen Vaughn	Humanoid
1309	Wynne Larson	Humanoid
1310	Evan Larson	Humanoid
1311	Joachim Brenlow	Humanoid
1312	Ardwyn Cailen	Humanoid
1313	Maria Lumere	Humanoid
1314	Duncan Cullen	Humanoid
1315	Allan Hafgan	Humanoid
1316	Adair Gilroy	Humanoid
1317	Lucan Cordell	Humanoid
1318	Jessara Cordell	Humanoid
1319	Bryan Cross	Humanoid
1320	Seoman Griffith	Humanoid
1321	Alyssa Griffith	Humanoid
1322	Maxton Strang	Humanoid
1323	Osric Strang	Humanoid
1324	Heinrich Stone	Humanoid
1325	Jasper Fel	Humanoid
1326	Sloan McCoy	Humanoid
1327	Reese Langston	Humanoid
1328	Elly Langston	Humanoid
1329	Mountaineer Naarh	Humanoid
1330	Mountaineer Tyraw	Humanoid
1331	Mountaineer Luxst	Humanoid
1332	Mountaineer Morran	Humanoid
1333	Gerik Koen	Humanoid
1334	Mountaineer Hammerfall	Humanoid
1335	Mountaineer Yuttha	Humanoid
1336	Mountaineer Zwarn	Humanoid
1337	Mountaineer Gwarth	Humanoid
1338	Mountaineer Dalk	Humanoid
1339	Mayda Thane	Humanoid
1340	Mountaineer Kadrell	Humanoid
1341	Wilhelm Strang	Humanoid
1342	Mountaineer Rockgar	Humanoid
1343	Mountaineer Stormpike	Humanoid
1344	Prospector Ironband	Humanoid
1345	Magmar Fellhew	Humanoid
1346	Georgio Bolero	Humanoid
1347	Alexandra Bolero	Humanoid
1348	Gregory Ardus	Humanoid
1349	Agustus Moulaine	Humanoid
1350	Theresa Moulaine	Humanoid
1351	Brother Cassius	Humanoid
1352	Fluffy	Critter
1353	Sarltooth	Beast
1354	Apprentice Soren	Humanoid
1355	Cook Ghilm	Humanoid
1356	Prospector Stormpike	Humanoid
1358	Miner Grothor	Humanoid
1360	Miner Grumnal	Humanoid
1361	[UNUSED] Kern the Enforcer	Humanoid
1362	Gothor Brumn	Humanoid
1364	Balgaras the Foul	Humanoid
1365	Goli Krumn	Humanoid
1366	Adam	Humanoid
1367	Billy	Humanoid
1368	Justin	Humanoid
1370	Brandon	Humanoid
1371	Roman	Humanoid
1373	Jarven Thunderbrew	Humanoid
1374	Rejold Barleybrew	Humanoid
1375	Marleth Barleybrew	Humanoid
1376	Beldin Steelgrill	Humanoid
1377	Pilot Stonegear	Humanoid
1378	Pilot Bellowfiz	Humanoid
1379	Miran	Humanoid
1380	Saean	Humanoid
1381	Krakk	Humanoid
1382	Mudduk	Humanoid
1383	Snarl	Humanoid
1384	Z'tark	Humanoid
1385	Brawn	Humanoid
1386	Rogvar	Humanoid
1387	Thysta	Humanoid
1388	Vagash	Humanoid
1392	Xon	Beast
1393	Berserk Trogg	Humanoid
1395	Ol' Beasley	Humanoid
1397	Frostmane Seer	Humanoid
1398	Boss Galgosh	Humanoid
1399	Magosh	Humanoid
1400	Wetlands Crocolisk	Beast
1401	Test Squirrel	Beast
1402	Topper McNabb	Humanoid
1403	Mogwah	Humanoid
1404	Kragg	Humanoid
1405	Morris Lawry	Humanoid
1406	Ghok	Humanoid
1407	Sranda	Humanoid
1408	Thragg	Humanoid
1409	Moorah Stormhoof	Humanoid
1410	Loranna Dawnfyre UNUSED (Reuse me)	Humanoid
1411	Ian Strom	Humanoid
1412	Squirrel	Critter
1413	Janey Anship	Humanoid
1414	Lisan Pierce	Humanoid
1415	Suzanne	Humanoid
1416	Grimand Elmore	Humanoid
1417	Young Wetlands Crocolisk	Beast
1418	Bluegill Raider	Humanoid
1419	Fizzles	Beast
1420	Toad	Critter
1421	Private Merle	Humanoid
1422	Corporal Sethman	Humanoid
1423	Stormwind Guard	Humanoid
1424	Master Digger	Humanoid
1425	Grizlak	Humanoid
1426	Riverpaw Miner	Humanoid
1427	Harlan Bagley	Humanoid
1428	Rema Schneider	Humanoid
1429	Thurman Schneider	Humanoid
1430	Tomas	Humanoid
1431	Suzetta Gallina	Humanoid
1432	Renato Gallina	Humanoid
1433	Corbett Schneider	Humanoid
1434	Menethil Sentry	Humanoid
1435	Zardeth of the Black Claw	Humanoid
1436	Watcher Cutford	Humanoid
1437	Thomas Booker	Humanoid
1439	Lord Baurles K. Wishock	Humanoid
1440	Milton Sheaf	Humanoid
1441	Brak Durnad	Humanoid
1442	Helgrum the Swift	Humanoid
1443	Fel'zerul	Humanoid
1444	Brother Kristoff	Humanoid
1445	Jesse Halloran	Humanoid
1446	Regina Halloran	Humanoid
1447	Gimlok Rumdnul	Humanoid
1448	Neal Allen	Humanoid
1449	Witch Doctor Unbagwa	Humanoid
1450	Brahnmar	Humanoid
1451	Camerick Jongleur	Humanoid
1452	Gruham Rumdnul	Humanoid
1453	Dewin Shimmerdawn	Humanoid
1454	Jennabink Powerseam	Humanoid
1455	[UNUSED] Grummar Thunk	Humanoid
1456	Kersok Prond	Humanoid
1457	Samor Festivus	Humanoid
1458	Telurinon Moonshadow	Humanoid
1459	Naela Trance	Humanoid
1460	Unger Statforth	Humanoid
1461	Murndan Derth	Humanoid
1462	Edwina Monzor	Humanoid
1463	Falkan Armonis	Humanoid
1464	Innkeeper Helbrek	Humanoid
1465	Drac Roughcut	Humanoid
1466	Gretta Finespindle	Humanoid
1467	[UNUSED] [PH] Brawl Thunderpunch	Humanoid
1468	Kargh Steelspine	Humanoid
1469	Vrok Blunderblast	Humanoid
1470	Ghak Healtouch	Humanoid
1471	Jannos Ironwill	Humanoid
1472	Morgg Stormshot	Humanoid
1473	Kali Healtouch	Humanoid
1474	Rann Flamespinner	Humanoid
1475	Menethil Guard	Humanoid
1476	Hargin Mundar	Humanoid
1477	Christoph Faral	Humanoid
1478	Aedis Brom	Humanoid
1479	Timothy Clark	Humanoid
1480	Caitlin Grassman	Humanoid
1481	Bart Tidewater	Humanoid
1482	Andrea Halloran	Humanoid
1483	Murphy West	Humanoid
1484	Derina Rumdnul	Humanoid
1485	[UNUSED] Bazaar Merchant TEST	Humanoid
1487	Splinter Fist Enslaver	Humanoid
1488	Zanzil Zombie	Undead
1489	Zanzil Hunter	Undead
1490	Zanzil Witch Doctor	Humanoid
1491	Zanzil Naga	Undead
1492	Gorlash	Giant
1493	Mok'rash	Giant
1494	Negolash	Giant
1495	Deathguard Linnea	Humanoid
1496	Deathguard Dillinger	Humanoid
1497	Gunther Arcanus	Humanoid
1498	Bethor Iceshard	Humanoid
1499	Magistrate Sevren	Humanoid
1500	Coleman Farthing	Humanoid
1501	Mindless Zombie	Undead
1502	Wretched Zombie	Undead
1504	Young Night Web Spider	Beast
1505	Night Web Spider	Beast
1506	Scarlet Convert	Humanoid
1507	Scarlet Initiate	Humanoid
1508	Young Scavenger	Beast
1509	Ragged Scavenger	Beast
1511	Enraged Silverback Gorilla	Beast
1512	Duskbat	Beast
1513	Mangy Duskbat	Beast
1514	Mokk the Savage	Beast
1515	Executor Zygand	Humanoid
1516	Konda	Beast
1518	Apothecary Johaan	Humanoid
1519	Deathguard Simmer	Humanoid
1520	Rattlecage Soldier	Undead
1521	Gretchen Dedmar	Humanoid
1522	Darkeye Bonecaster	Undead
1523	Cracked Skull Soldier	Undead
1525	Rotting Dead	Undead
1526	Ravaged Corpse	Undead
1527	Hungering Dead	Undead
1528	Shambling Horror	Undead
1529	Bleeding Horror	Undead
1530	Rotting Ancestor	Undead
1531	Lost Soul	Undead
1532	Wandering Spirit	Undead
1533	Tormented Spirit	Undead
1534	Wailing Ancestor	Undead
1535	Scarlet Warrior	Humanoid
1536	Scarlet Missionary	Humanoid
1537	Scarlet Zealot	Humanoid
1538	Scarlet Friar	Humanoid
1539	Scarlet Neophyte	Humanoid
1540	Scarlet Vanguard	Humanoid
1541	Vile Fin Murloc	Humanoid
1543	Vile Fin Puddlejumper	Humanoid
1544	Vile Fin Minor Oracle	Humanoid
1545	Vile Fin Muckdweller	Humanoid
1546	[UNUSED] Kegnar Thraln	Humanoid
1547	Decrepit Darkhound	Demon
1548	Cursed Darkhound	Demon
1549	Ravenous Darkhound	Demon
1550	Thrashtail Basilisk	Beast
1551	Ironjaw Basilisk	Beast
1552	Scale Belly	Beast
1553	Greater Duskbat	Beast
1554	Vampiric Duskbat	Beast
1555	Vicious Night Web Spider	Beast
1557	Elder Mistvale Gorilla	Beast
1558	Silverback Patriarch	Beast
1559	King Mukla	Beast
1560	Yvette Farthing	Humanoid
1561	Bloodsail Raider	Humanoid
1562	Bloodsail Mage	Humanoid
1563	Bloodsail Swashbuckler	Humanoid
1564	Bloodsail Warlock	Humanoid
1565	Bloodsail Sea Dog	Humanoid
1567	[UNUSED] Anson Phelps	Humanoid
1568	Undertaker Mordo	Humanoid
1569	Shadow Priest Sarvis	Humanoid
1570	Executor Arren	Humanoid
1571	Shellei Brondir	Humanoid
1572	Thorgrum Borrelson	Humanoid
1573	Gryth Thurden	Humanoid
1574	Mage 1	Humanoid
1575	Mage 5	Humanoid
1576	Mage 10	Humanoid
1577	Mage 15	Humanoid
1578	Mage 20	Humanoid
1579	Mage 30	Humanoid
1580	Mage 40	Humanoid
1581	Warlock 1	Humanoid
1582	Warlock 5	Humanoid
1583	Warlock 10	Humanoid
1584	Warlock 15	Humanoid
1585	Warlock 20	Humanoid
1586	Warlock 30	Humanoid
1587	Warlock 40	Humanoid
1588	Shaman 1	Humanoid
1589	Shaman 5	Humanoid
1590	Shaman 10	Humanoid
1591	Shaman 15	Humanoid
1592	Shaman 20	Humanoid
1593	Shaman 30	Humanoid
1594	Shaman 40	Humanoid
1595	Rogue 1	Humanoid
1596	Rogue 5	Humanoid
1597	Rogue 10	Humanoid
1598	Rogue 15	Humanoid
1599	Rogue 20	Humanoid
1600	Rogue 30	Humanoid
1601	Rogue 40	Humanoid
1602	Paladin 1	Humanoid
1603	Paladin 5	Humanoid
1604	Druid 1	Demon
1605	Paladin 10	Humanoid
1606	Paladin 15	Humanoid
1607	Druid 5	Demon
1608	Druid 10	Demon
1609	Druid 15	Demon
1613	Paladin 20	Humanoid
1614	Paladin 30	Humanoid
1615	Paladin 40	Humanoid
1616	Druid 20	Demon
1617	Druid 30	Demon
1618	Hunter 1	Humanoid
1619	Druid 40	Demon
1620	Hunter 5	Humanoid
1621	Hunter 10	Humanoid
1622	Priest 1	Humanoid
1623	Hunter 15	Humanoid
1624	Priest 5	Humanoid
1625	Hunter 20	Humanoid
1626	Priest 10	Humanoid
1627	Priest 15	Humanoid
1628	Hunter 30	Humanoid
1629	Priest 20	Humanoid
1631	Hunter 40	Humanoid
1632	Adele Fielder	Humanoid
1633	Priest 30	Humanoid
1634	Priest 40	Humanoid
1635	Warrior 1	Dragonkin
1636	Warrior 5	Dragonkin
1637	Warrior 10	Dragonkin
1638	Warrior 15	Dragonkin
1639	Warrior 20	Dragonkin
1640	Warrior 30	Dragonkin
1641	Warrior 40	Dragonkin
1642	Northshire Guard	Humanoid
1643	[UNUSED] Elwynn Guard	Humanoid
1644	[UNUSED] Redridge Guard	Humanoid
1645	Quartermaster Hicks	Humanoid
1646	Baros Alexston	Humanoid
1649	UNUSED Jordan Croft	Humanoid
1650	Terry Palin	Humanoid
1651	Lee Brown	Humanoid
1652	Deathguard Burgess	Humanoid
1653	Bloodsail Elder Magus	Humanoid
1654	Gregor Agamand	Undead
1655	Nissa Agamand	Undead
1656	Thurman Agamand	Undead
1657	Devlin Agamand	Undead
1658	Captain Dargol	Undead
1659	[UNUSED] Coleman Mills	Humanoid
1660	Scarlet Bodyguard	Humanoid
1661	Novice Elreth	Humanoid
1662	Captain Perrine	Humanoid
1663	Dextren Ward	Humanoid
1664	Captain Vachon	Humanoid
1665	Captain Melrache	Humanoid
1666	Kam Deepfury	Humanoid
1667	Meven Korgal	Humanoid
1668	William MacGregor	Humanoid
1669	Defias Profiteer	Humanoid
1670	Mike Miller	Humanoid
1671	Lamar Veisilli	Humanoid
1672	Lohgan Eva	Humanoid
1673	Alyssa Eva	Humanoid
1674	Rot Hide Gnoll	Undead
1675	Rot Hide Mongrel	Undead
1676	Finbus Geargrind	Humanoid
1677	[UNUSED] Curtis Ashlock	Humanoid
1678	Vernon Hale	Humanoid
1679	Avarus Kharag	Humanoid
1680	Matthew Hooper	Humanoid
1681	Brock Stoneseeker	Humanoid
1682	Yanni Stoutheart	Humanoid
1683	Warg Deepwater	Humanoid
1684	Khara Deepwater	Humanoid
1685	Xandar Goodbeard	Humanoid
1686	Irene Sureshot	Humanoid
1687	Cliff Hadin	Humanoid
1688	Night Web Matriarch	Beast
1689	Scarred Crag Boar	Beast
1690	Thrawn Boltar	Humanoid
1691	Kreg Bilmn	Humanoid
1692	Golorn Frostbeard	Humanoid
1693	Loch Crocolisk	Beast
1694	Loslor Rudge	Humanoid
1695	Rendow	Humanoid
1696	Targorr the Dread	Humanoid
1697	Keeg Gibn	Humanoid
1698	Frast Dokner	Humanoid
1699	Gremlock Pilsnor	Humanoid
1700	Paxton Ganter	Humanoid
1701	Dank Drizzlecut	Humanoid
1702	Bronk Guzzlegear	Humanoid
1703	Uthrar Threx	Humanoid
1706	Defias Prisoner	Humanoid
1707	Defias Captive	Humanoid
1708	Defias Inmate	Humanoid
1711	Defias Convict	Humanoid
1713	Elder Shadowmaw Panther	Beast
1714	SAVE Defias Lifer	Humanoid
1715	Defias Insurgent	Humanoid
1716	Bazil Thredd	Humanoid
1717	Hamhock	Humanoid
1718	Rockjaw Raider	Humanoid
1719	Warden Thelwater	Humanoid
1720	Bruegal Ironknuckle	Humanoid
1721	Nikova Raskol	Humanoid
1723	Stormwind Citizen	Humanoid
1724	Stormwind Citizen Masculine	Humanoid
1725	Defias Watchman	Humanoid
1726	Defias Magician	Humanoid
1727	Defias Worker	Humanoid
1729	Defias Evoker	Humanoid
1730	Goblin Buzzcutter	Humanoid
1731	Goblin Craftsman	Humanoid
1732	Defias Squallshaper	Humanoid
1733	Zggi	Demon
1735	Deathguard Abraham	Humanoid
1736	Deathguard Randolph	Humanoid
1737	Deathguard Oliver	Humanoid
1738	Deathguard Terrence	Humanoid
1739	Deathguard Phillip	Humanoid
1740	Deathguard Saltain	Humanoid
1741	Deathguard Bartrand	Humanoid
1742	Deathguard Bartholomew	Humanoid
1743	Deathguard Lawrence	Humanoid
1744	Deathguard Mort	Humanoid
1745	Deathguard Morris	Humanoid
1746	Deathguard Cyrus	Humanoid
1747	Anduin Wrynn	Humanoid
1748	Highlord Bolvar Fordragon	Humanoid
1749	Lady Katrana Prestor	Dragonkin
1750	Grand Admiral Jes-Tereth	Humanoid
1751	Mithras Ironhill	Humanoid
1752	Caledra Dawnbreeze	Humanoid
1753	Maggot Eye	Undead
1754	Lord Gregor Lescovar	Humanoid
1755	Marzon the Silent Blade	Humanoid
1756	Stormwind Royal Guard	Humanoid
1757	Mega Rabbit	Beast
1758	Warlock (TEST)	Humanoid
1759	Mage (TEST)	Humanoid
1760	Warrior (TEST)	Humanoid
1761	Priest (TEST)	Humanoid
1762	Rogue (TEST)	Humanoid
1763	Gilnid	Humanoid
1764	Greater Feral Spirit	Not specified
1765	Worg	Beast
1766	Mottled Worg	Beast
1767	Vile Fin Shredder	Humanoid
1768	Vile Fin Tidehunter	Humanoid
1769	Moonrage Whitescalp	Humanoid
1770	Moonrage Darkrunner	Humanoid
1772	Rot Hide Gladerunner	Undead
1773	Rot Hide Mystic	Undead
1775	Zun'dartha	Humanoid
1776	Magtoor	Humanoid
1777	Dakk Blunderblast	Humanoid
1778	Ferocious Grizzled Bear	Beast
1779	Moonrage Glutton	Humanoid
1780	Moss Stalker	Beast
1781	Mist Creeper	Beast
1782	Moonrage Darksoul	Humanoid
1783	Skeletal Flayer	Undead
1784	Skeletal Sorcerer	Undead
1785	Skeletal Terror	Undead
1787	Skeletal Executioner	Undead
1788	Skeletal Warlord	Undead
1789	Skeletal Acolyte	Undead
1791	Slavering Ghoul	Undead
1793	Rotting Ghoul	Undead
1794	Soulless Ghoul	Undead
1795	Searing Ghoul	Undead
1796	Freezing Ghoul	Undead
1797	Giant Grizzled Bear	Beast
1798	Tortured Soul	Undead
1800	Cold Wraith	Undead
1801	Blood Wraith	Undead
1802	Hungering Wraith	Undead
1804	Wailing Death	Undead
1805	Flesh Golem	Undead
1806	Vile Slime	Not specified
1808	Devouring Ooze	Not specified
1809	Carrion Vulture	Beast
1810	Rotting Condor	Beast
1811	Plaguewing Vulture	Beast
1812	Rotting Behemoth	Elemental
1813	Decaying Horror	Elemental
1815	Diseased Black Bear	Beast
1816	Diseased Grizzly	Beast
1817	Diseased Wolf	Beast
1819	Foulmaw Hydra	Not specified
1820	Elder Foulmaw Hydra	Not specified
1821	Carrion Lurker	Beast
1822	Venom Mist Lurker	Beast
1824	Plague Lurker	Beast
1826	Scarlet Mage	Humanoid
1827	Scarlet Sentinel	Humanoid
1831	Scarlet Hunter	Humanoid
1832	Scarlet Magus	Humanoid
1833	Scarlet Knight	Humanoid
1834	Scarlet Paladin	Humanoid
1835	Scarlet Invoker	Humanoid
1836	Scarlet Cavalier	Humanoid
1837	Scarlet Judge	Humanoid
1838	Scarlet Interrogator	Humanoid
1839	Scarlet High Clerist	Humanoid
1840	Grand Inquisitor Isillien	Humanoid
1841	Scarlet Executioner	Humanoid
1842	Highlord Taelan Fordring	Humanoid
1843	Foreman Jerris	Humanoid
1844	Foreman Marcrid	Humanoid
1845	High Protector Tarsen	Humanoid
1846	High Protector Lorik	Humanoid
1847	Foulmane	Undead
1848	Lord Maldazzar	Humanoid
1849	Dreadwhisper	Undead
1850	Putridius	Undead
1851	The Husk	Elemental
1852	Araj the Summoner	Undead
1853	Darkmaster Gandling	Humanoid
1854	High Priest Thel'danis	Humanoid
1855	Tirion Fordring	Humanoid
1857	Pissed Vendor	Humanoid
1858	Pissed not a Vendor	Humanoid
1859	[UNUSED] Nyein Longwind	Humanoid
1860	Voidwalker	Demon
1861	Greater Voidwalker	Demon
1862	Lesser Netherwalker	Demon
1863	Succubus	Demon
1864	Greater Succubus	Demon
1865	Ravenclaw Raider	Undead
1866	Ravenclaw Slave	Undead
1867	Dalaran Apprentice	Humanoid
1868	Ravenclaw Servant	Undead
1869	Ravenclaw Champion	Undead
1870	Hand of Ravenclaw	Undead
1871	Eliza's Guard	Undead
1872	Tharek Blackstone	Humanoid
1879	Noma Bluntnose	Humanoid
1880	Berte	Humanoid
1881	Evalyn	Humanoid
1883	Scarlet Worker	Humanoid
1884	Scarlet Lumberjack	Humanoid
1885	Scarlet Smith	Humanoid
1888	Dalaran Watcher	Humanoid
1889	Dalaran Wizard	Humanoid
1890	Rattlecage Skeleton	Undead
1891	Pyrewood Watcher	Humanoid
1892	Moonrage Watcher	Humanoid
1893	Moonrage Sentry	Humanoid
1894	Pyrewood Sentry	Humanoid
1895	Pyrewood Elder	Humanoid
1896	Moonrage Elder	Humanoid
1901	Kelstrum Stonebreaker	Humanoid
1907	Naga Explorer	Humanoid
1908	Vile Fin Oracle	Humanoid
1909	Vile Fin Lakestalker	Humanoid
1910	Muad	Humanoid
1911	Deeb	Humanoid
1912	Dalaran Protector	Humanoid
1913	Dalaran Warder	Humanoid
1914	Dalaran Mage	Humanoid
1915	Dalaran Conjuror	Humanoid
1916	Stephen Bhartec	Undead
1917	Daniel Ulfman	Undead
1918	Karrel Grayves	Undead
1919	Samuel Fipps	Undead
1920	Dalaran Spellscribe	Humanoid
1921	Combat Dummy	Mechanical
1922	Gray Forest Wolf	Beast
1923	Bloodsnout Worg	Beast
1924	Moonrage Bloodhowler	Humanoid
1925	Heat Miser	Dragonkin
1926	Snow Miser	Dragonkin
1927	Good Miser	Dragonkin
1928	Bad Miser	Dragonkin
1929	Earth Miser	Dragonkin
1930	Steel Miser	Dragonkin
1931	Captured Scarlet Zealot	Humanoid
1932	Black Sheep	Critter
1933	Sheep	Critter
1934	Tirisfal Farmer	Humanoid
1935	Tirisfal Farmhand	Humanoid
1936	Farmer Solliden	Humanoid
1937	Apothecary Renferrel	Humanoid
1938	Dalar Dawnweaver	Humanoid
1939	Rot Hide Brute	Undead
1940	Rot Hide Plague Weaver	Undead
1941	Rot Hide Graverobber	Undead
1942	Rot Hide Savage	Undead
1943	Raging Rot Hide	Undead
1944	Rot Hide Bruiser	Undead
1945	Tree Form 0.33	Elemental
1946	Lillith Nefara	Undead
1947	Thule Ravenclaw	Humanoid
1948	Snarlmane	Undead
1949	Servant of Azora	Humanoid
1950	Rane Yorick	Humanoid
1951	Quinn Yorick	Humanoid
1952	High Executor Hadrec	Humanoid
1953	Lake Skulker	Elemental
1954	Elder Lake Skulker	Elemental
1955	Lake Creeper	Elemental
1956	Elder Lake Creeper	Elemental
1957	Vile Fin Shorecreeper	Humanoid
1958	Vile Fin Tidecaller	Humanoid
1959	Mountaineer Barleybrew	Humanoid
1960	Pilot Hammerfoot	Humanoid
1961	Mangeclaw	Beast
1963	Vidra Hearthstove	Humanoid
1964	Treant	Elemental
1965	Mountaineer Thalos	Humanoid
1971	Ivar the Foul	Undead
1972	Grimson the Pale	Humanoid
1973	Ravenclaw Guardian	Undead
1974	Ravenclaw Drudger	Undead
1975	Eastvale Lumberjack	Humanoid
1976	Stormwind City Patroller	Humanoid
1977	Senator Mehr Stonehallow	Humanoid
1978	Deathstalker Erland	Humanoid
1979	TEST WOLF (ALPHA FIRST)	Beast
1980	TEST WOLF (ALPHA SECOND)	Beast
1981	Dark Iron Ambusher	Humanoid
1983	Nightlash	Undead
1984	Young Thistle Boar	Beast
1985	Thistle Boar	Beast
1986	Webwood Spider	Beast
1987	Webwood Creeper UNUSED	Beast
1988	Grell	Demon
1989	Grellkin	Demon
1990	Gremlin	Humanoid
1991	Jaxil Rye	Humanoid
1992	Tarindrella	Humanoid
1993	Greenpaw	Humanoid
1994	Githyiss the Vile	Beast
1995	Strigid Owl	Beast
1996	Strigid Screecher	Beast
1997	Strigid Hunter	Beast
1998	Webwood Lurker	Beast
1999	Webwood Venomfang	Beast
2000	Webwood Silkspinner	Beast
2001	Giant Webwood Spider	Beast
2002	Rascal Sprite	Demon
2003	Shadow Sprite	Demon
2004	Dark Sprite	Demon
2005	Vicious Grell	Demon
2006	Gnarlpine Ursa	Humanoid
2007	Gnarlpine Gardener	Humanoid
2008	Gnarlpine Warrior	Humanoid
2009	Gnarlpine Shaman	Humanoid
2010	Gnarlpine Defender	Humanoid
2011	Gnarlpine Augur	Humanoid
2012	Gnarlpine Pathfinder	Humanoid
2013	Gnarlpine Avenger	Humanoid
2014	Gnarlpine Totemic	Humanoid
2015	Bloodfeather Harpy	Humanoid
2017	Bloodfeather Rogue	Humanoid
2018	Bloodfeather Sorceress	Humanoid
2019	Bloodfeather Fury	Humanoid
2020	Bloodfeather Wind Witch	Humanoid
2021	Bloodfeather Matriarch	Humanoid
2022	Timberling	Elemental
2025	Timberling Bark Ripper	Elemental
2027	Timberling Trampler	Elemental
2029	Timberling Mire Beast	Elemental
2030	Elder Timberling	Elemental
2031	Young Nightsaber	Beast
2032	Mangy Nightsaber	Beast
2033	Elder Nightsaber	Beast
2034	Feral Nightsaber	Beast
2038	Lord Melenas	Demon
2039	Ursal the Mauler	Humanoid
2040	Haggatha the Crone	Humanoid
2041	Ancient Protector	Giant
2042	Nightsaber	Beast
2043	Nightsaber Stalker	Beast
2044	Forlorn Spirit	Undead
2045	Gunther's Minion	Undead
2046	Andrew Krighton	Humanoid
2050	Raleigh Andrean	Humanoid
2051	Twain The Tester FOO	Humanoid
2052	Nag	Beast
2053	Haggard Refugee	Humanoid
2054	Sickly Refugee	Humanoid
2055	Master Apothecary Faranell	Humanoid
2056	Ravenclaw Apparition	Undead
2057	Huldar	Humanoid
2058	Deathstalker Faerleia	Humanoid
2060	Councilman Smithers	Humanoid
2061	Councilman Thatcher	Humanoid
2062	Councilman Hendricks	Humanoid
2063	Councilman Wilhelm	Humanoid
2064	Councilman Hartin	Humanoid
2065	Councilman Cooper	Humanoid
2066	Councilman Higarth	Humanoid
2067	Councilman Brunswick	Humanoid
2068	Lord Mayor Morrison	Humanoid
2069	Moonstalker	Beast
2070	Moonstalker Runt	Beast
2071	Moonstalker Matriarch	Beast
2077	Melithar Staghelm	Humanoid
2078	Athridas Bearmantle	Humanoid
2079	Conservator Ilthalaine	Humanoid
2080	Denalan	Humanoid
2081	Sentinel Kyra Starsong	Humanoid
2082	Gilshalan Windwalker	Humanoid
2083	Syral Bladeleaf	Humanoid
2084	Natheril Raincaller	Humanoid
2086	Valstag Ironjaw	Humanoid
2087	[UNUSED] Ambermill Citizen	Humanoid
2089	Giant Wetlands Crocolisk	Beast
2090	Ma'ruk Wyrmscale	Humanoid
2091	Chieftain Nek'rosh	Humanoid
2092	Pilot Longbeard	Humanoid
2093	Einar Stonegrip	Humanoid
2094	James Halloran	Humanoid
2095	Billy the Street Urchin	Humanoid
2096	Tarrel Rockweaver	Humanoid
2097	Harlo Barnaby	Humanoid
2098	Ram	Critter
2099	Maiden's Virtue Crewman	Humanoid
2102	Dragonmaw Grunt	Humanoid
2103	Dragonmaw Scout	Humanoid
2104	Captain Stoutfist	Humanoid
2105	Mountaineer Dokkin	Humanoid
2106	Apothecary Berard	Humanoid
2107	Gaerolas Talvethren	Humanoid
2108	Garneg Charskull	Humanoid
2109	Steam Tank	Mechanical
2110	Black Rat	Critter
2111	Sida	Humanoid
2112	Farrin Daris	Humanoid
2113	Archibald Kava	Humanoid
2114	Faruza	Humanoid
2115	Joshua Kien	Humanoid
2116	Blacksmith Rand	Humanoid
2117	Harold Raims	Humanoid
2118	Abigail Shiel	Humanoid
2119	Dannal Stern	Humanoid
2120	Archmage Ataeric	Humanoid
2121	Shadow Priest Allister	Humanoid
2122	David Trias	Humanoid
2123	Dark Cleric Duesten	Humanoid
2124	Isabella	Humanoid
2126	Maximillion	Humanoid
2127	Rupert Boch	Humanoid
2128	Cain Firesong	Humanoid
2129	Dark Cleric Beryl	Humanoid
2130	Marion Call	Humanoid
2131	Austil de Mon	Humanoid
2132	Carolai Anise	Humanoid
2133	[UNUSED] Theo Reshan	Humanoid
2134	Mrs. Winters	Humanoid
2135	Abe Winters	Humanoid
2136	Oliver Dwor	Humanoid
2137	Eliza Callen	Humanoid
2138	Warrior 25	Dragonkin
2140	Edwin Harly	Humanoid
2142	Watcher Callahan	Humanoid
2149	Dark Iron Raider	Humanoid
2150	Zenn Foulhoof	Humanoid
2151	Moon Priestess Amara	Humanoid
2152	Gnarlpine Ambusher	Humanoid
2153	Terl Arakor	Humanoid
2154	Jesse The Tester	Humanoid
2155	Sentinel Shayla Nightbreeze	Humanoid
2156	Cracked Golem	Elemental
2157	Stone Behemoth	Elemental
2158	Gravelflint Scout	Humanoid
2159	Gravelflint Bonesnapper	Humanoid
2160	Gravelflint Geomancer	Humanoid
2162	Agal	Humanoid
2163	Thistle Bear	Beast
2164	Rabid Thistle Bear	Beast
2165	Grizzled Thistle Bear	Beast
2166	Oakenscowl	Elemental
2167	Blackwood Pathfinder	Humanoid
2168	Blackwood Warrior	Humanoid
2169	Blackwood Totemic	Humanoid
2170	Blackwood Ursa	Humanoid
2171	Blackwood Shaman	Humanoid
2172	Strider Clutchmother	Beast
2173	Reef Frenzy	Beast
2174	Coastal Frenzy	Beast
2175	Shadowclaw	Beast
2176	Cursed Highborne	Undead
2177	Writhing Highborne	Undead
2178	Wailing Highborne	Undead
2179	Stormscale Wave Rider	Humanoid
2180	Stormscale Siren	Humanoid
2181	Stormscale Myrmidon	Humanoid
2182	Stormscale Sorceress	Humanoid
2183	Stormscale Warrior	Humanoid
2184	Lady Moongazer	Undead
2185	Darkshore Thresher	Beast
2186	Carnivous the Breaker	Humanoid
2187	Elder Darkshore Thresher	Beast
2188	Deep Sea Threshadon	Beast
2189	Vile Sprite	Humanoid
2190	Wild Grell	Humanoid
2191	Licillin	Demon
2192	Firecaller Radison	Humanoid
2197	[UNUSED] Crier Kirton	Humanoid
2198	Crier Goodman	Humanoid
2199	[UNUSED] Crier Backus	Humanoid
2200	[UNUSED] Crier Pierce	Humanoid
2201	Greymist Raider	Humanoid
2202	Greymist Coastrunner	Humanoid
2203	Greymist Seer	Humanoid
2204	Greymist Netter	Humanoid
2205	Greymist Warrior	Humanoid
2206	Greymist Hunter	Humanoid
2207	Greymist Oracle	Humanoid
2208	Greymist Tidehunter	Humanoid
2209	Deathguard Gavin	Humanoid
2210	Deathguard Royann	Humanoid
2211	Captured Mountaineer	Humanoid
2212	Deth'ryll Satyr	Demon
2213	Deth'ryll Shadowstalker	Demon
2214	Deathstalker Lesh	Humanoid
2215	High Executor Darthalia	Humanoid
2216	Apothecary Lydon	Humanoid
2217	Undead Druid Trainer	Undead
2218	Undead Hunter Trainer	Undead
2219	Undead Shaman Trainer	Undead
2220	[UNUSED] Undead Blacksmith Trainer	Undead
2221	Undead Tailor Trainer	Undead
2222	Undead Mining Trainer	Undead
2223	[UNUSED] Undead Cooking Trainer	Humanoid
2224	Wind Rider	Beast
2225	Zora Guthrek	Humanoid
2226	Karos Razok	Humanoid
2227	Sharlindra	Undead
2228	Lieutenant Farren Orinelle	Humanoid
2229	Krusk	Humanoid
2230	Umpi	Beast
2231	Pygmy Tide Crawler	Beast
2232	Tide Crawler	Beast
2233	Encrusted Tide Crawler	Beast
2234	Young Reef Crawler	Beast
2235	Reef Crawler	Beast
2236	Raging Reef Crawler	Beast
2237	Moonstalker Sire	Beast
2238	Tog'thar	Humanoid
2239	Drull	Humanoid
2240	Syndicate Footpad	Humanoid
2241	Syndicate Thief	Humanoid
2242	Syndicate Spy	Humanoid
2243	Syndicate Sentry	Humanoid
2244	Syndicate Shadow Mage	Humanoid
2245	Syndicate Saboteur	Humanoid
2246	Syndicate Assassin	Humanoid
2247	Syndicate Enforcer	Humanoid
2248	Cave Yeti	Humanoid
2249	Ferocious Yeti	Humanoid
2250	Mountain Yeti	Humanoid
2251	Giant Yeti	Humanoid
2252	Crushridge Ogre	Humanoid
2253	Crushridge Brute	Humanoid
2254	Crushridge Mauler	Humanoid
2255	Crushridge Mage	Humanoid
2256	Crushridge Enforcer	Humanoid
2257	Mug'thol	Humanoid
2258	Stone Fury	Elemental
2260	Syndicate Rogue	Humanoid
2261	Syndicate Watchman	Humanoid
2263	Marshal Redpath	Humanoid
2264	Hillsbrad Tailor	Humanoid
2265	Hillsbrad Apprentice Blacksmith	Humanoid
2266	Hillsbrad Farmer	Humanoid
2267	Hillsbrad Peasant	Humanoid
2268	Hillsbrad Footman	Humanoid
2269	Hillsbrad Miner	Humanoid
2270	Hillsbrad Sentry	Humanoid
2271	Dalaran Shield Guard	Humanoid
2272	Dalaran Theurgist	Humanoid
2274	Stanley	Beast
2275	Enraged Stanley	Beast
2276	Magistrate Henry Maleb	Humanoid
2277	Loremaster Dibbs	Humanoid
2278	Melisara	Undead
2279	Alliance Battleguard	Humanoid
2280	Horde Battleguard	Humanoid
2281	Baelish Frostbane	Humanoid
2282	[PH] Orgrun Iceflow	Humanoid
2283	Ravenclaw Regent	Undead
2284	Captured Farmer	Humanoid
2285	Count Remington Ridgewell	Humanoid
2286	Bow Guy	Humanoid
2287	Crushridge Warmonger	Humanoid
2288	Skracher Mudmuzzle	Undead
2289	Connor McCoy	Humanoid
2290	Bertran Keldrake	Humanoid
2291	Corbin Halman	Humanoid
2292	Reginald Berry	Humanoid
2293	[UNUSED] Sherra Vayne	Humanoid
2294	Jaynice Sillestan	Humanoid
2295	[UNUSED] Bartok Steelgrip	Humanoid
2296	[UNUSED] Fulgar Iceforge	Humanoid
2297	[UNUSED] Kerrik Firebeard	Humanoid
2298	Dolthar Stonefoot	Humanoid
2299	Borgus Stoutarm	Humanoid
2300	[UNUSED] Seoman Verilas	Humanoid
2301	[UNUSED] Nerrik Shoyul	Humanoid
2302	Aethalas	Humanoid
2303	Lyranne Feathersong	Humanoid
2304	Captain Ironhill	Humanoid
2305	Foreman Bonds	Humanoid
2306	Baron Vardus	Humanoid
2307	Caretaker Caice	Humanoid
2308	Andrew Brownell	Humanoid
2309	Thomas Arlento	Humanoid
2310	Jamie Nore	Humanoid
2311	Doreen Beltis	Humanoid
2312	[UNUSED] Thesule Klaven	Humanoid
2313	[UNUSED] Kir'Nazz	Humanoid
2314	Sahvan Bloodshadow	Humanoid
2315	Maquell Ebonwood	Humanoid
2316	Gol'dir	Humanoid
2317	Elysa	Humanoid
2318	Argus Shadow Mage	Humanoid
2319	Syndicate Wizard	Humanoid
2320	Nagaz	Humanoid
2321	Foreststrider Fledgling	Beast
2322	Foreststrider	Beast
2323	Giant Foreststrider	Beast
2324	Blackwood Windtalker	Humanoid
2325	Undead First Aid Trainer	Undead
2326	Thamner Pol	Humanoid
2327	Shaina Fuller	Humanoid
2329	Michelle Belle	Humanoid
2330	Karlee Chaddis	Humanoid
2331	Paige Chaddis	Humanoid
2332	Valdred Moray	Humanoid
2333	Henchman Valik	Humanoid
2334	Event Generator 001	Not specified
2335	Magistrate Burnside	Humanoid
2336	Dark Strand Fanatic	Humanoid
2337	Dark Strand Voidcaller	Humanoid
2338	Twilight Disciple	Humanoid
2339	Twilight Thug	Humanoid
2344	Dun Garok Mountaineer	Humanoid
2345	Dun Garok Rifleman	Humanoid
2346	Dun Garok Priest	Humanoid
2347	Wild Gryphon	Beast
2348	Elder Moss Creeper	Beast
2349	Giant Moss Creeper	Beast
2350	Forest Moss Creeper	Beast
2351	Gray Bear	Beast
2352	Innkeeper Anderson	Humanoid
2354	Vicious Gray Bear	Beast
2356	Elder Gray Bear	Beast
2357	Merideth Carlson	Humanoid
2358	Dalaran Summoner	Humanoid
2359	Elemental Slave	Elemental
2360	Hillsbrad Farmhand	Humanoid
2361	Tamara Armstrong	Humanoid
2362	Hemmit Armstrong	Humanoid
2363	Apprentice Honeywell	Humanoid
2364	Neema	Humanoid
2365	Bront Coldcleave	Humanoid
2366	Barkeep Kelly	Humanoid
2367	Donald Rabonne	Humanoid
2368	Daggerspine Shorestalker	Humanoid
2369	Daggerspine Shorehunter	Humanoid
2370	Daggerspine Screamer	Humanoid
2371	Daggerspine Siren	Humanoid
2372	Mudsnout Gnoll	Humanoid
2373	Mudsnout Shaman	Humanoid
2374	Torn Fin Muckdweller	Humanoid
2375	Torn Fin Coastrunner	Humanoid
2376	Torn Fin Oracle	Humanoid
2377	Torn Fin Tidehunter	Humanoid
2378	Kundric Zanden	Humanoid
2379	Caretaker Smithers	Humanoid
2380	Nandar Branson	Humanoid
2381	Micha Yance	Humanoid
2382	Darren Malvew	Humanoid
2383	Lindea Rabonne	Humanoid
2384	Starving Mountain Lion	Beast
2385	Feral Mountain Lion	Beast
2386	Southshore Guard	Humanoid
2387	Hillsbrad Councilman	Humanoid
2388	Innkeeper Shay	Humanoid
2389	Zarise	Humanoid
2390	Aranae Venomblood	Humanoid
2391	Serge Hinott	Humanoid
2392	Delia Verana	Humanoid
2393	Christoph Jeffcoat	Humanoid
2394	Mallen Swain	Humanoid
2395	Vinna Wayne	Humanoid
2396	Hans Zandin	Humanoid
2397	Derak Nightfall	Humanoid
2398	Tara Coldgaze	Humanoid
2399	Daryl Stack	Humanoid
2400	Craig Hewitt	Humanoid
2401	Kayren Soothallow	Humanoid
2402	Shara Blazen	Humanoid
2403	Farmer Getz	Humanoid
2404	Blacksmith Verringtan	Humanoid
2405	Tarren Mill Deathguard	Humanoid
2406	Mountain Lion	Beast
2407	Hulking Mountain Lion	Beast
2408	Snapjaw	Beast
2409	Felicia Maline	Humanoid
2410	Magus Wordeen Voidglare	Humanoid
2411	Ricter	Humanoid
2412	Alina	Humanoid
2413	Dermot	Humanoid
2414	Kegan Darkmar	Humanoid
2415	Warden Belamoore	Humanoid
2416	Crushridge Plunderer	Humanoid
2417	Grel'borg the Miser	Humanoid
2418	Deathguard Samsa	Humanoid
2419	Deathguard Humbert	Humanoid
2420	Targ	Humanoid
2421	Muckrake	Humanoid
2422	Glommus	Humanoid
2423	Lord Aliden Perenolde	Humanoid
2424	Test Banker	Humanoid
2425	Varimathras	Demon
2427	Jailor Eston	Humanoid
2428	Jailor Marlgen	Humanoid
2429	Novice Thaivand	Humanoid
2430	Chef Jessen	Humanoid
2431	Jailor Borhuin	Humanoid
2432	Darla Harris	Humanoid
2433	Helcular's Remains	Undead
2434	Shadowy Assassin	Humanoid
2435	Southshore Crier	Humanoid
2436	Farmer Kent	Humanoid
2437	Keeper Bel'varil	Humanoid
2438	Bartolo Ginsetti	Humanoid
2439	Major Samuelson	Humanoid
2440	Drunken Footpad	Humanoid
2441	[UNUSED] Southshore Citizen	Humanoid
2442	Cow	Critter
2447	Narillasanz	Dragonkin
2448	Clerk Horrace Whitesteed	Humanoid
2449	Citizen Wilkes	Humanoid
2450	Miner Hackett	Humanoid
2451	Farmer Kalaba	Humanoid
2452	Skhowl	Humanoid
2453	Lo'Grosh	Humanoid
2454	Skeletal Fiend (Enraged Form)	Undead
2455	Olivia Burnside	Humanoid
2456	Newton Burnside	Humanoid
2457	John Burnside	Humanoid
2458	Randolph Montague	Humanoid
2459	Mortimer Montague	Humanoid
2460	Barnum Stonemantle	Humanoid
2461	Bailey Stonemantle	Humanoid
2462	Flesh Eating Worm	Not specified
2464	Commander Aggro'gosh	Humanoid
2465	Far Seer Mok'thardin	Humanoid
2466	Mountaineer Grugelm	Humanoid
2468	Mountaineer Thar	Humanoid
2469	Mountaineer Rharen	Humanoid
2470	Watcher Fraizer	Humanoid
2472	Flamescale Drake	Dragonkin
2473	Granistad	Beast
2474	Kurdros	Beast
2475	Sloth	Undead
2476	Large Loch Crocolisk	Beast
2477	Gradok	Humanoid
2478	Haren Swifthoof	Humanoid
2479	Sludge	Undead
2480	Bro'kin	Humanoid
2481	Bliztik	Humanoid
2482	Zarena Cromwind	Humanoid
2483	Jaquilina Dramet	Humanoid
2485	Larimaine Purdue	Humanoid
2486	Fin Fizracket	Humanoid
2487	Fleet Master Seahorn	Humanoid
2488	Deeg	Humanoid
2489	Milstaff Stormeye	Humanoid
2490	First Mate Crazz	Humanoid
2491	Whiskey Slim	Humanoid
2492	Lexington Mortaim	Humanoid
2493	Dizzy One-Eye	Humanoid
2494	Privateer Bloads	Humanoid
2495	Drizzlik	Humanoid
2496	Baron Revilgaz	Humanoid
2497	Nimboya	Humanoid
2498	Crank Fizzlebub	Humanoid
2499	Markel Smythe	Humanoid
2500	Captain Hecklebury Smotts	Humanoid
2501	"Sea Wolf" MacKinley	Humanoid
2502	"Shaky" Phillipe	Humanoid
2503	Hillsbrad Foreman	Humanoid
2504	Donyal Tovald	Humanoid
2505	Saltwater Snapjaw	Beast
2506	Mountaineer Harn	Humanoid
2507	Mountaineer Uthan	Humanoid
2508	Mountaineer Wuar	Humanoid
2509	Mountaineer Cragg	Humanoid
2510	Mountaineer Ozmok	Humanoid
2511	Mountaineer Bludd	Humanoid
2512	Mountaineer Roghan	Humanoid
2513	Mountaineer Janha	Humanoid
2514	Mountaineer Modax	Humanoid
2515	Mountaineer Fazgard	Humanoid
2516	Mountaineer Kamdar	Humanoid
2517	Mountaineer Langarr	Humanoid
2518	Mountaineer Swarth	Humanoid
2519	Kin'weelay	Humanoid
2520	Remote-Controlled Golem	Mechanical
2521	Skymane Gorilla	Beast
2522	Jaguero Stalker	Beast
2523	Searing Totem	Totem
2524	Mountaineer Haggis	Humanoid
2525	Mountaineer Barn	Humanoid
2526	Mountaineer Morlic	Humanoid
2527	Mountaineer Angst	Humanoid
2528	Mountaineer Haggil	Humanoid
2529	Son of Arugal	Humanoid
2530	Yenniku	Humanoid
2531	Minion of Morganth	Undead
2532	Donna	Humanoid
2533	William	Humanoid
2534	Zanzil the Outcast	Humanoid
2535	Maury "Club Foot" Wilkins	Undead
2536	Jon-Jon the Crow	Undead
2537	Chucky "Ten Thumbs"	Undead
2540	Dalaran Serpent	Not specified
2541	Lord Sakrasis	Humanoid
2542	Catelyn the Blade	Humanoid
2543	Archmage Ansirem Runeweaver	Humanoid
2544	Southern Sand Crawler	Beast
2545	"Pretty Boy" Duncan	Humanoid
2546	Fleet Master Firallon	Humanoid
2547	Ironpatch	Humanoid
2548	Captain Keelhaul	Humanoid
2549	Garr Salthoof	Humanoid
2550	Captain Stillwater	Humanoid
2551	Brutus	Elemental
2552	Witherbark Troll	Humanoid
2553	Witherbark Shadowcaster	Humanoid
2554	Witherbark Axe Thrower	Humanoid
2555	Witherbark Witch Doctor	Humanoid
2556	Witherbark Headhunter	Humanoid
2557	Witherbark Shadow Hunter	Humanoid
2558	Witherbark Berserker	Humanoid
2559	Highland Strider	Beast
2560	Highland Thrasher	Beast
2561	Highland Fleshstalker	Beast
2562	Boulderfist Ogre	Humanoid
2563	Plains Creeper	Beast
2564	Boulderfist Enforcer	Humanoid
2565	Giant Plains Creeper	Beast
2566	Boulderfist Brute	Humanoid
2567	Boulderfist Magus	Humanoid
2569	Boulderfist Mauler	Humanoid
2570	Boulderfist Shaman	Humanoid
2571	Boulderfist Lord	Humanoid
2572	Drywhisker Kobold	Humanoid
2573	Drywhisker Surveyor	Humanoid
2574	Drywhisker Digger	Humanoid
2575	Dark Iron Supplier	Humanoid
2577	Dark Iron Shadowcaster	Humanoid
2578	Young Mesa Buzzard	Beast
2579	Mesa Buzzard	Beast
2580	Elder Mesa Buzzard	Beast
2581	Dabyrie Militia	Humanoid
2582	Dabyrie Laborer	Humanoid
2583	Stromgarde Troll Hunter	Humanoid
2584	Stromgarde Defender	Humanoid
2585	Stromgarde Vindicator	Humanoid
2586	Syndicate Highwayman	Humanoid
2587	Syndicate Pathstalker	Humanoid
2588	Syndicate Prowler	Humanoid
2589	Syndicate Mercenary	Humanoid
2590	Syndicate Conjuror	Humanoid
2591	Syndicate Magus	Humanoid
2592	Rumbling Exile	Elemental
2593	Rough Stone Elemental	Elemental
2594	Sprogger	Humanoid
2595	Daggerspine Raider	Humanoid
2596	Daggerspine Sorceress	Humanoid
2597	Lord Falconcrest	Humanoid
2598	Darbel Montrose	Humanoid
2599	Otto	Humanoid
2600	Singer	Humanoid
2601	Foulbelly	Humanoid
2602	Ruul Onestone	Humanoid
2603	Kovork	Humanoid
2604	Molok the Crusher	Humanoid
2605	Zalas Witherbark	Humanoid
2606	Nimar the Slayer	Humanoid
2607	Prince Galen Trollbane	Humanoid
2608	Commander Amaren	Humanoid
2609	Geomancer Flintdagger	Humanoid
2610	Shakes O'Breen	Humanoid
2611	Fozruk	Giant
2612	Lieutenant Valorcall	Humanoid
2614	Argent Medic	Humanoid
2615	Stromgarde Roughrider	Humanoid
2616	Privateer Groy	Humanoid
2617	[UNUSED] Archmage Detrae	Humanoid
2618	Hammerfall Peon	Humanoid
2619	Hammerfall Grunt	Humanoid
2620	Prairie Dog	Critter
2621	Hammerfall Guardian	Humanoid
2622	Sly Garrett	Humanoid
2623	Spirit of Old	Undead
2624	Gazban	Humanoid
2625	Viznik Goldgrubber	Humanoid
2626	Old Man Heming	Humanoid
2627	Grarnik Goodstitch	Humanoid
2628	Dalaran Worker	Humanoid
2630	Earthbind Totem	Totem
2634	Princess Poobah	Humanoid
2635	Elder Saltwater Crocolisk	Beast
2636	Blackwater Deckhand	Humanoid
2637	Syndicate Bomb	Not specified
2638	Syndicate Spectre	Undead
2639	Vilebranch Axe Thrower	Humanoid
2640	Vilebranch Witch Doctor	Humanoid
2641	Vilebranch Headhunter	Humanoid
2642	Vilebranch Shadowcaster	Humanoid
2643	Vilebranch Berserker	Humanoid
2644	Vilebranch Hideskinner	Humanoid
2645	Vilebranch Shadow Hunter	Humanoid
2646	Vilebranch Blood Drinker	Humanoid
2647	Vilebranch Soul Eater	Humanoid
2648	Vilebranch Aman'zasi Guard	Humanoid
2649	Witherbark Scalper	Humanoid
2650	Witherbark Zealot	Humanoid
2651	Witherbark Hideskinner	Humanoid
2652	Witherbark Venomblood	Humanoid
2653	Witherbark Sadist	Humanoid
2654	Witherbark Caller	Humanoid
2655	Green Sludge	Not specified
2656	Jade Ooze	Not specified
2657	Trained Razorbeak	Beast
2658	Razorbeak Gryphon	Beast
2659	Razorbeak Skylord	Beast
2662	Port Master Szik	Humanoid
2663	Narkk	Humanoid
2664	Kelsey Yance	Humanoid
2665	Proximity Bomb	Not specified
2667	Ward of Laze	Mechanical
2668	Danielle Zipstitch	Humanoid
2669	Sheri Zipstitch	Humanoid
2670	Xizk Goodstitch	Humanoid
2671	Mechanical Squirrel	Beast
2672	Cowardly Crosby	Humanoid
2673	Target Dummy	Mechanical
2674	Advanced Target Dummy	Mechanical
2675	Explosive Sheep	Humanoid
2676	Compact Harvest Reaper	Mechanical
2678	Mechanical Dragonling	Mechanical
2679	Wenna Silkbeard	Humanoid
2680	Vilebranch Wolf Pup	Beast
2681	Vilebranch Raiding Wolf	Beast
2682	Fradd Swiftgear	Humanoid
2683	Namdo Bizzfizzle	Humanoid
2684	Rizz Loosebolt	Humanoid
2685	Mazk Snipeshot	Humanoid
2686	Witherbark Broodguard	Beast
2687	Gnaz Blunderflame	Humanoid
2688	Ruppo Zipcoil	Humanoid
2689	Hill Giant	Giant
2690	Hill Giant Warden	Giant
2691	Highvale Outrunner	Humanoid
2692	Highvale Scout	Humanoid
2693	Highvale Marksman	Humanoid
2694	Highvale Ranger	Humanoid
2695	Sara Balloo	Humanoid
2696	Foggy MacKreel	Humanoid
2697	Clyde Ranthal	Humanoid
2698	George Candarte	Humanoid
2699	Rikqiz	Humanoid
2700	Captain Nials	Humanoid
2701	Dustbelcher Ogre	Humanoid
2702	Felhunter Trainer	Humanoid
2703	Zengu	Humanoid
2704	Hanashi	Humanoid
2705	Brewmeister Bilger	Humanoid
2706	Tor'gan	Humanoid
2707	Shadra	Beast
2708	Archmage Malin	Humanoid
2709	Imp Trainer	Humanoid
2710	Voidwalker Trainer	Humanoid
2711	Phin Odelic	Humanoid
2712	Quae	Humanoid
2713	Kinelory	Humanoid
2714	Forsaken Courier	Humanoid
2715	Dustbelcher Brute	Humanoid
2716	Dustbelcher Wyrmhunter	Humanoid
2717	Dustbelcher Mauler	Humanoid
2718	Dustbelcher Shaman	Humanoid
2719	Dustbelcher Lord	Humanoid
2720	Dustbelcher Ogre Mage	Humanoid
2721	Forsaken Bodyguard	Humanoid
2723	Stone Golem	Elemental
2725	Scalding Whelp	Dragonkin
2726	Scorched Guardian	Dragonkin
2727	Crag Coyote	Beast
2728	Feral Crag Coyote	Beast
2729	Elder Crag Coyote	Beast
2730	Rabid Crag Coyote	Beast
2731	Ridge Stalker	Beast
2732	Ridge Huntress	Beast
2733	Apothecary Jorell	Humanoid
2734	Ridge Stalker Patriarch	Beast
2735	Lesser Rock Elemental	Elemental
2736	Greater Rock Elemental	Elemental
2737	Durtham Greldon	Humanoid
2738	Stromgarde Cavalryman	Humanoid
2739	Shadowforge Tunneler	Humanoid
2740	Shadowforge Darkweaver	Humanoid
2741	Shadowforge Excavator	Humanoid
2742	Shadowforge Chanter	Humanoid
2743	Shadowforge Warrior	Humanoid
2744	Shadowforge Commander	Humanoid
2745	Ambassador Infernus	Elemental
2746	Stonevault Warden	Giant
2748	Archaedas	Giant
2749	Siege Golem	Elemental
2751	War Golem	Elemental
2752	Rumbler	Elemental
2753	Barnabus	Beast
2754	Anathemus	Giant
2755	Myzrael	Elemental
2756	Grund Drokda	Humanoid
2757	Blacklash	Dragonkin
2759	Hematus	Dragonkin
2760	Burning Exile	Elemental
2761	Cresting Exile	Elemental
2762	Thundering Exile	Elemental
2763	Thenan	Giant
2764	Sleeby	Humanoid
2765	Znort	Humanoid
2766	Lolo the Lookout	Humanoid
2767	First Mate Nilzlix	Humanoid
2768	Professor Phizzlethorpe	Humanoid
2769	Captain Steelgut	Humanoid
2770	Tallow	Humanoid
2771	Drum Fel	Humanoid
2772	Korin Fel	Humanoid
2773	Or'Kalar	Humanoid
2774	Doctor Draxlegauge	Humanoid
2775	Daggerspine Marauder	Humanoid
2776	Vengeful Surge	Elemental
2778	Deckhand Moishe	Humanoid
2779	Prince Nazjak	Humanoid
2780	Caretaker Nevlin	Humanoid
2781	Caretaker Weston	Humanoid
2782	Caretaker Alaric	Humanoid
2783	Marez Cowl	Humanoid
2784	King Magni Bronzebeard	Humanoid
2785	Theldurin the Lost	Humanoid
2786	Gerrig Bonegrip	Humanoid
2787	Zaruk	Humanoid
2788	Apprentice Kryten	Humanoid
2789	Skuerto	Humanoid
2790	Grand Mason Marblesten	Humanoid
2791	Enraged Rock Elemental	Elemental
2792	Gor'mul	Humanoid
2793	Kor'gresh Coldrage	Humanoid
2794	Summoned Guardian	Elemental
2795	Lenny "Fingers" McCoy	Humanoid
2796	Faelyssa	Humanoid
2797	Hovrak Gutrender	Humanoid
2798	Pand Stonebinder	Humanoid
2799	Lucian Fenner	Humanoid
2801	Tresa MacGregor	Humanoid
2802	Susan Tillinghast	Humanoid
2803	Malygen	Humanoid
2804	Kurden Bloodclaw	Humanoid
2805	Deneb Walker	Humanoid
2806	Bale	Humanoid
2807	Daggerspine Wavecaller	Humanoid
2808	Vikki Lonsav	Humanoid
2809	Boar	Beast
2810	Hammon Karwn	Humanoid
2812	Drovnar Strongbrew	Humanoid
2813	[UNUSED] Thurgas	Humanoid
2814	Narj Deepslice	Humanoid
2815	[UNUSED] Teresa Shore	Humanoid
2816	Androd Fadran	Humanoid
2817	Rigglefuzz	Humanoid
2818	Slagg	Humanoid
2819	Tunkk	Humanoid
2820	Graud	Humanoid
2821	Keena	Humanoid
2829	Starving Buzzard	Beast
2830	Buzzard	Beast
2831	Giant Buzzard	Beast
2832	Nixxrax Fillamug	Humanoid
2833	DEBUG - Gossip Gryphon Master	Humanoid
2834	Myizz Luckycatch	Humanoid
2835	Cedrik Prose	Humanoid
2836	Brikk Keencraft	Humanoid
2837	Jaxin Chong	Humanoid
2838	Crazk Sparks	Humanoid
2839	Haren Kanmae	Humanoid
2840	Kizz Bluntstrike	Humanoid
2842	Wigcik	Humanoid
2843	Jutak	Humanoid
2844	Hurklor	Humanoid
2845	Fargon Mortalak	Humanoid
2846	Blixrez Goodstitch	Humanoid
2847	Jansen Underwood	Humanoid
2848	Glyx Brewright	Critter
2849	Qixdi Goodstitch	Humanoid
2850	Broken Tooth	Beast
2851	Urda	Humanoid
2852	Enslaved Druid of the Talon	Humanoid
2853	Freed Druid of the Talon	Humanoid
2855	Snang	Humanoid
2856	Angrun	Humanoid
2857	Thund	Humanoid
2858	Gringer	Humanoid
2859	Gyll	Humanoid
2860	Sigrun Ironhew	Humanoid
2861	Gorrik	Humanoid
2862	Warrior 21	Dragonkin
2863	Warrior 22	Dragonkin
2864	Warrior 23	Dragonkin
2865	Warrior 24	Dragonkin
2866	Warrior 26	Dragonkin
2867	Warrior 27	Dragonkin
2868	Warrior 28	Dragonkin
2869	Warrior 29	Dragonkin
2870	[UNUSED] Henria Derth	Humanoid
2871	[PH] Tallstrider Trainer	Humanoid
2872	[UNUSED] Whaldak Darbenk	Humanoid
2873	[PH] Raptor Trainer	Humanoid
2874	[PH] Horse Trainer	Humanoid
2875	[PH] Gorilla Trainer	Humanoid
2876	Grunenstur Balindom	Humanoid
2877	[PH] Crawler Trainer	Humanoid
2878	Peria Lamenur	Humanoid
2879	Karrina Mekenda	Humanoid
2880	[UNUSED] Hurom Juggendolf	Humanoid
2881	[UNUSED] Durdek Karrin	Humanoid
2883	[UNUSED] [PH] Monster Slayer Trainer	Humanoid
2885	[UNUSED] [PH] Magic Skills Trainer	Humanoid
2886	Ranged Skills Trainer	Humanoid
2887	Prismatic Exile	Elemental
2888	Garek	Humanoid
2889	Stonevault Trogg	Humanoid
2890	Stonevault Scout	Humanoid
2891	Stonevault Skullthumper	Humanoid
2892	Stonevault Seer	Humanoid
2893	Stonevault Bonesnapper	Humanoid
2894	Stonevault Shaman	Humanoid
2896	[PH] Alliance Magic Skills Trainer	Humanoid
2899	[PH] Alliance Toughness/Resist Trainer	Humanoid
2906	Dustbelcher Warrior	Humanoid
2907	Dustbelcher Mystic	Humanoid
2908	Grawl	Humanoid
2909	Hammertoe Grez	Humanoid
2910	Prospector Ryedol	Humanoid
2911	Archaeologist Flagongut	Humanoid
2912	Chief Archaeologist Greywhisker	Humanoid
2913	Archaeologist Hollee	Humanoid
2914	Snake	Critter
2915	Hammertoe's Spirit	Humanoid
2916	Historian Karnik	Humanoid
2917	Prospector Remtravel	Humanoid
2918	Advisor Belgrum	Humanoid
2919	Fam'retor Guardian	Elemental
2920	Lucien Tosselwrench	Humanoid
2921	Lotwil Veriatus	Humanoid
2922	Servo	Mechanical
2923	Mangy Silvermane	Beast
2924	Silvermane Wolf	Beast
2925	Silvermane Howler	Beast
2926	Silvermane Stalker	Beast
2927	Vicious Owlbeast	Humanoid
2928	Primitive Owlbeast	Humanoid
2929	Savage Owlbeast	Humanoid
2930	Sentinel Glynda Nal'Shea	Humanoid
2931	Zaricotl	Beast
2932	Magregan Deepshadow	Humanoid
2934	Keeper Bel'dugur	Humanoid
2935	[PH] Demon Master	Demon
2937	Dagun the Ravenous	Humanoid
2938	Aldric Hunter	Humanoid
2939	Jackson Bayne	Humanoid
2940	[UNUSED] Frank Ward	Humanoid
2941	Lanie Reed	Humanoid
2942	Dylan Bissel	Humanoid
2943	Ransin Donner	Humanoid
2944	Boss Tho'grun	Humanoid
2945	Murdaloc	Humanoid
2946	Puppet of Helcular	Undead
2947	Harken Windtotem	Humanoid
2948	Mull Thunderhorn	Humanoid
2949	Palemane Tanner	Humanoid
2950	Palemane Skinner	Humanoid
2951	Palemane Poacher	Humanoid
2952	Bristleback Quilboar	Humanoid
2953	Bristleback Shaman	Humanoid
2954	Bristleback Battleboar	Beast
2955	Plainstrider	Beast
2956	Adult Plainstrider	Beast
2957	Elder Plainstrider	Beast
2958	Prairie Wolf	Beast
2959	Prairie Stalker	Beast
2960	Prairie Wolf Alpha	Beast
2961	Mountain Cougar	Beast
2962	Windfury Harpy	Humanoid
2963	Windfury Wind Witch	Humanoid
2964	Windfury Sorceress	Humanoid
2965	Windfury Matriarch	Humanoid
2966	Battleboar	Beast
2967	Galak Centaur	Humanoid
2968	Galak Outrunner	Humanoid
2969	Wiry Swoop	Beast
2970	Swoop	Beast
2971	Taloned Swoop	Beast
2972	Kodo Calf	Beast
2973	Kodo Bull	Beast
2974	Kodo Matriarch	Beast
2975	Venture Co. Hireling	Humanoid
2976	Venture Co. Laborer	Humanoid
2977	Venture Co. Taskmaster	Humanoid
2978	Venture Co. Worker	Humanoid
2979	Venture Co. Supervisor	Humanoid
2980	Grull Hawkwind	Humanoid
2981	Chief Hawkwind	Humanoid
2982	Seer Graytongue	Humanoid
2983	The Plains Vision	Beast
2984	Seer Wiserunner	Humanoid
2985	Ruul Eagletalon	Humanoid
2986	Dorn Plainstalker	Humanoid
2987	Eyahn Eagletalon	Humanoid
2988	Morin Cloudstalker	Humanoid
2989	Bael'dun Digger	Humanoid
2990	Bael'dun Appraiser	Humanoid
2991	Greatmother Hawkwind	Humanoid
2992	Healing Ward V	Not specified
2993	Baine Bloodhoof	Humanoid
2994	Ancestral Spirit	Humanoid
2995	Tal	Humanoid
2996	Torn	Humanoid
2997	Jyn Stonehoof	Humanoid
2998	Karn Stonehoof	Humanoid
2999	Taur Stonehoof	Humanoid
3000	Gibbert	Humanoid
3001	Brek Stonehoof	Humanoid
3002	Kurm Stonehoof	Humanoid
3003	Fyr Mistrunner	Humanoid
3004	Tepa	Humanoid
3005	Mahu	Humanoid
3007	Una	Humanoid
3008	Mak	Humanoid
3009	Bena Winterhoof	Humanoid
3010	Mani Winterhoof	Humanoid
3011	Teg Dawnstrider	Humanoid
3012	Nata Dawnstrider	Humanoid
3013	Komin Winterhoof	Humanoid
3014	Nida Winterhoof	Humanoid
3015	Kuna Thunderhorn	Humanoid
3016	Tand	Humanoid
3017	Nan Mistrunner	Humanoid
3018	Hogor Thunderhoof	Humanoid
3019	Delgo Ragetotem	Humanoid
3020	Etu Ragetotem	Humanoid
3021	Kard Ragetotem	Humanoid
3022	Sunn Ragetotem	Humanoid
3023	Sura Wildmane	Humanoid
3024	Tah Winterhoof	Humanoid
3025	Kaga Mistrunner	Humanoid
3026	Aska Mistrunner	Humanoid
3027	Naal Mistrunner	Humanoid
3028	Kah Mistrunner	Humanoid
3029	Sewa Mistrunner	Humanoid
3030	Siln Skychaser	Humanoid
3031	Tigor Skychaser	Humanoid
3032	Beram Skychaser	Humanoid
3033	Turak Runetotem	Humanoid
3034	Sheal Runetotem	Humanoid
3035	Flatland Cougar	Beast
3036	Kym Wildmane	Humanoid
3037	Sheza Wildmane	Humanoid
3038	Kary Thunderhorn	Humanoid
3039	Holt Thunderhorn	Humanoid
3040	Urek Thunderhorn	Humanoid
3041	Torm Ragetotem	Humanoid
3042	Sark Ragetotem	Humanoid
3043	Ker Ragetotem	Humanoid
3044	Miles Welsh	Humanoid
3045	Malakai Cross	Humanoid
3046	Father Cobb	Humanoid
3047	Archmage Shymm	Humanoid
3048	Ursyn Ghull	Humanoid
3049	Thurston Xane	Humanoid
3050	Veren Tallstrider	Humanoid
3051	Supervisor Fizsprocket	Humanoid
3052	Skorn Whitecloud	Humanoid
3053	Synge	Humanoid
3054	Zarlman Two-Moons	Humanoid
3055	Maur Raincaller	Humanoid
3056	Ghost Howl	Beast
3057	Cairne Bloodhoof	Humanoid
3058	Arra'chea	Beast
3059	Harutt Thunderhorn	Humanoid
3060	Gart Mistrunner	Humanoid
3061	Lanka Farshot	Humanoid
3062	Meela Dawnstrider	Humanoid
3063	Krang Stonehoof	Humanoid
3064	Gennia Runetotem	Humanoid
3065	Yaw Sharpmane	Humanoid
3066	Narm Skychaser	Humanoid
3067	Pyall Silentstride	Humanoid
3068	Mazzranache	Beast
3069	Chaw Stronghide	Humanoid
3070	[UNUSED] [PH] Mulgore Alchemy Trainer	Humanoid
3071	[UNUSED] [PH] Mulgore Herbalism Trainer	Humanoid
3072	Kawnie Softbreeze	Humanoid
3073	Marjak Keenblade	Humanoid
3074	Varia Hardhide	Humanoid
3075	Bronk Steelrage	Humanoid
3076	Moorat Longstride	Humanoid
3077	Mahnott Roughwound	Humanoid
3078	Kennah Hawkseye	Humanoid
3079	Varg Windwhisper	Humanoid
3080	Harant Ironbrace	Humanoid
3081	Wunna Darkmane	Humanoid
3082	[UNUSED] Narache Guard	Humanoid
3083	Honor Guard	Humanoid
3084	Bluffwatcher	Humanoid
3085	Gloria Femmel	Humanoid
3086	Gretchen Vogel	Humanoid
3087	Crystal Boughman	Humanoid
3088	Henry Chapal	Humanoid
3089	Sherman Femmel	Humanoid
3090	Gerald Crawley	Humanoid
3091	Franklin Hamar	Humanoid
3092	Tagain	Humanoid
3093	Grod	Humanoid
3094	Unseen	Undead
3095	Fela	Humanoid
3096	Captured Servant of Azora	Humanoid
3097	Bernard Brubaker	Humanoid
3098	Mottled Boar	Beast
3099	Dire Mottled Boar	Beast
3100	Elder Mottled Boar	Beast
3101	Vile Familiar	Humanoid
3102	Felstalker	Demon
3103	Makrura Clacker	Humanoid
3104	Makrura Shellhide	Humanoid
3105	Makrura Snapclaw	Humanoid
3106	Pygmy Surf Crawler	Beast
3107	Surf Crawler	Beast
3108	Encrusted Surf Crawler	Beast
3110	Dreadmaw Crocolisk	Beast
3111	Razormane Quilboar	Humanoid
3112	Razormane Scout	Humanoid
3113	Razormane Dustrunner	Humanoid
3114	Razormane Battleguard	Humanoid
3115	Dustwind Harpy	Humanoid
3116	Dustwind Pillager	Humanoid
3117	Dustwind Savage	Humanoid
3118	Dustwind Storm Witch	Humanoid
3119	Kolkar Drudge	Humanoid
3120	Kolkar Outrunner	Humanoid
3121	Durotar Tiger	Beast
3122	Bloodtalon Taillasher	Beast
3123	Bloodtalon Scythemaw	Beast
3124	Scorpid Worker	Beast
3125	Clattering Scorpid	Beast
3126	Armored Scorpid	Beast
3127	Venomtail Scorpid	Beast
3128	Kul Tiras Sailor	Humanoid
3129	Kul Tiras Marine	Humanoid
3130	Thunder Lizard	Beast
3131	Lightning Hide	Beast
3133	Herble Baubbletump	Humanoid
3134	Kzixx	Humanoid
3135	Malissa	Humanoid
3136	Clarise Gnarltree	Humanoid
3137	Matt Johnson	Humanoid
3138	Scott Carevin	Humanoid
3139	Gar'Thok	Humanoid
3140	Lar Prowltusk	Humanoid
3141	Makrura Elder	Humanoid
3142	Orgnil Soulscar	Humanoid
3143	Gornek	Humanoid
3144	Eitrigg	Humanoid
3145	Zureetha Fargaze	Humanoid
3146	Gurek	Humanoid
3147	Furl Scornbrow	Humanoid
3148	[UNUSED] Torc the Orc	Humanoid
3149	Nez'raz	Humanoid
3150	Hin Denburg	Humanoid
3151	Captain Obvious	Humanoid
3152	Cap'n Copyright	Humanoid
3153	Frang	Humanoid
3154	Jen'shan	Humanoid
3155	Rwag	Humanoid
3156	Nartok	Humanoid
3157	Shikrik	Humanoid
3158	Duokna	Humanoid
3159	Kzan Thornslash	Humanoid
3160	Huklah	Humanoid
3161	Rarc	Humanoid
3162	Burdrak Harglhelm	Humanoid
3163	Uhgar	Humanoid
3164	Jark	Humanoid
3165	Ghrawt	Humanoid
3166	Cutac	Humanoid
3167	Wuark	Humanoid
3168	Flakk	Humanoid
3169	Tarshaw Jaggedscar	Humanoid
3170	Kaplak	Humanoid
3171	Thotar	Humanoid
3172	Dhugru Gorelust	Humanoid
3173	Swart	Humanoid
3174	Dwukk	Humanoid
3175	Krunn	Humanoid
3176	[UNUSED] [PH] Durotar Engineering Trainer	Humanoid
3177	Turuk Amberstill	Humanoid
3178	Stuart Fleming	Humanoid
3179	Harold Riggs	Humanoid
3180	Dark Iron Entrepreneur	Humanoid
3181	Fremal Doohickey	Humanoid
3182	Junder Brokk	Humanoid
3183	Yarrog Baneshadow	Humanoid
3184	Miao'zan	Humanoid
3185	Mishiki	Humanoid
3186	K'waii	Humanoid
3187	Tai'tasi	Humanoid
3188	Master Gadrin	Humanoid
3189	Kor'ghan	Humanoid
3190	Rhinag	Humanoid
3191	Cook Torka	Humanoid
3192	Lieutenant Benedict	Humanoid
3193	Misha Tor'kren	Humanoid
3194	Vel'rin Fang	Humanoid
3195	Burning Blade Thug	Humanoid
3196	Burning Blade Neophyte	Humanoid
3197	Burning Blade Fanatic	Humanoid
3198	Burning Blade Apprentice	Humanoid
3199	Burning Blade Cultist	Humanoid
3200	Eric's AAA Special Vendor	Humanoid
3201	SM Test Mob	Humanoid
3202	[UNUSED] Josh Test	Humanoid
3203	Fizzle Darkstorm	Humanoid
3204	Gazz'uz	Humanoid
3205	Zalazane	Humanoid
3206	Voodoo Troll	Humanoid
3207	Hexed Troll	Humanoid
3208	Margoz	Humanoid
3209	Brave Windfeather	Humanoid
3210	Brave Proudsnout	Humanoid
3211	Brave Lightninghorn	Humanoid
3212	Brave Ironhorn	Humanoid
3213	Brave Running Wolf	Humanoid
3214	Brave Greathoof	Humanoid
3215	Brave Strongbash	Humanoid
3216	Neeru Fireblade	Humanoid
3217	Brave Dawneagle	Humanoid
3218	Brave Swiftwind	Humanoid
3219	Brave Leaping Deer	Humanoid
3220	Brave Darksky	Humanoid
3221	Brave Rockhorn	Humanoid
3222	Brave Wildrunner	Humanoid
3223	Brave Rainchaser	Humanoid
3224	Brave Cloudmane	Humanoid
3225	Corrupted Mottled Boar	Beast
3226	Corrupted Scorpid	Beast
3227	Corrupted Bloodtalon Scythemaw	Beast
3228	Corrupted Surf Crawler	Beast
3229	"Squealer" Thornmantle	Humanoid
3230	Nazgrel	Humanoid
3231	Corrupted Dreadmaw Crocolisk	Beast
3232	Bristleback Interloper	Humanoid
3233	Lorekeeper Raintotem	Humanoid
3234	Lost Barrens Kodo	Beast
3235	Greater Barrens Kodo	Beast
3236	Barrens Kodo	Beast
3237	Wooly Kodo	Beast
3238	Stormhide	Beast
3239	Thunderhead	Beast
3240	Stormsnout	Beast
3241	Savannah Patriarch	Beast
3242	Zhevra Runner	Beast
3243	Savannah Highmane	Beast
3244	Greater Plainstrider	Beast
3245	Ornery Plainstrider	Beast
3246	Fleeting Plainstrider	Beast
3247	Thunderhawk Hatchling	Beast
3248	Barrens Giraffe	Beast
3249	Greater Thunderhawk	Beast
3250	Silithid Creeper	Beast
3251	Silithid Grub	Beast
3252	Silithid Swarmer	Beast
3253	Silithid Harvester	Not specified
3254	Sunscale Lashtail	Beast
3255	Sunscale Screecher	Beast
3256	Sunscale Scytheclaw	Beast
3257	Ishamuhale	Beast
3258	Bristleback Hunter	Humanoid
3259	Bristleback Defender	Humanoid
3260	Bristleback Water Seeker	Humanoid
3261	Bristleback Thornweaver	Humanoid
3262	Bristleback Mystic	Humanoid
3263	Bristleback Geomancer	Humanoid
3265	Razormane Hunter	Humanoid
3266	Razormane Defender	Humanoid
3267	Razormane Water Seeker	Humanoid
3268	Razormane Thornweaver	Humanoid
3269	Razormane Geomancer	Humanoid
3270	Elder Mystic Razorsnout	Humanoid
3271	Razormane Mystic	Humanoid
3272	Kolkar Wrangler	Humanoid
3273	Kolkar Stormer	Humanoid
3274	Kolkar Pack Runner	Humanoid
3275	Kolkar Marauder	Humanoid
3276	Witchwing Harpy	Humanoid
3277	Witchwing Roguefeather	Humanoid
3278	Witchwing Slayer	Humanoid
3279	Witchwing Ambusher	Humanoid
3280	Witchwing Windcaller	Humanoid
3281	Sarkoth	Beast
3282	Venture Co. Mercenary	Humanoid
3283	Venture Co. Enforcer	Humanoid
3284	Venture Co. Drudger	Humanoid
3285	Venture Co. Peon	Humanoid
3286	Venture Co. Overseer	Humanoid
3287	Hana'zua	Humanoid
3289	Spirit of Minshina	Humanoid
3290	Deek Fizzlebizz	Humanoid
3291	Greishan Ironstove	Humanoid
3292	Brewmaster Drohn	Humanoid
3293	Rezlak	Humanoid
3294	Ophek	Humanoid
3295	Sludge Beast	Not specified
3296	Orgrimmar Grunt	Humanoid
3297	Sen'jin Watcher	Humanoid
3298	Gabrielle Chase	Humanoid
3299	[UNUSED] Antione LeMarca	Humanoid
3300	Adder	Critter
3301	Morgan Ladimore	Undead
3302	[UNUSED] Korl	Humanoid
3303	[UNUSED] Marna	Humanoid
3304	Master Vornal	Humanoid
3305	Grisha	Humanoid
3306	Keldas	Humanoid
3307	[UNUSED] Orgrun Blacktusk	Humanoid
3309	Karus	Humanoid
3310	Doras	Humanoid
3312	Olvia	Humanoid
3313	Trak'gen	Humanoid
3314	Urtharo	Humanoid
3315	Tor'phan	Humanoid
3316	Handor	Humanoid
3317	Ollanus	Humanoid
3318	Koma	Humanoid
3319	Sana	Humanoid
3320	Soran	Humanoid
3321	Morgum	Humanoid
3322	Kaja	Humanoid
3323	Horthus	Humanoid
3324	Grol'dar	Humanoid
3325	Mirket	Humanoid
3326	Zevrost	Humanoid
3327	Gest	Humanoid
3328	Ormok	Humanoid
3329	Kor'jus	Humanoid
3330	Muragus	Humanoid
3331	Kareth	Humanoid
3332	Lumak	Humanoid
3333	Shankys	Humanoid
3334	Rekkul	Humanoid
3335	Hagrus	Humanoid
3336	Takrin Pathseeker	Humanoid
3337	Kargal Battlescar	Humanoid
3338	Sergra Darkthorn	Humanoid
3339	Captain Thalo'thas Brightsun	Humanoid
3341	Gann Stonespire	Humanoid
3342	Shan'ti	Humanoid
3343	Grelkor	Humanoid
3344	Kardris Dreamseeker	Humanoid
3345	Godan	Humanoid
3346	Kithas	Humanoid
3347	Yelmak	Humanoid
3348	Kor'geld	Humanoid
3349	Ukra'nor	Humanoid
3350	Asoran	Humanoid
3351	Magenius	Humanoid
3352	Ormak Grimshot	Humanoid
3353	Grezz Ragefist	Humanoid
3354	Sorek	Humanoid
3355	Saru Steelfury	Humanoid
3356	Sumi	Humanoid
3357	Makaru	Humanoid
3358	Gorina	Humanoid
3359	Kiro	Humanoid
3360	Koru	Humanoid
3361	Shoma	Humanoid
3362	Ogunaro Wolfrunner	Humanoid
3363	Magar	Humanoid
3364	Borya	Humanoid
3365	Karolek	Humanoid
3366	Tamar	Humanoid
3367	Felika	Humanoid
3368	Borstan	Humanoid
3369	Gotri	Humanoid
3370	Urtrun Clanbringer	Humanoid
3371	Tamaro	Humanoid
3372	Sarlek	Humanoid
3373	Arnok	Humanoid
3374	Bael'dun Excavator	Humanoid
3375	Bael'dun Foreman	Humanoid
3376	Bael'dun Soldier	Humanoid
3377	Bael'dun Rifleman	Humanoid
3378	Bael'dun Officer	Humanoid
3379	Burning Blade Bruiser	Humanoid
3380	Burning Blade Acolyte	Humanoid
3381	Southsea Brigand	Humanoid
3382	Southsea Cannoneer	Humanoid
3383	Southsea Cutthroat	Humanoid
3384	Southsea Privateer	Humanoid
3385	Theramore Marine	Humanoid
3386	Theramore Preserver	Humanoid
3387	Jorn Skyseer	Humanoid
3388	Mahren Skyseer	Humanoid
3389	Regthar Deathgate	Humanoid
3390	Apothecary Helbrim	Humanoid
3391	Gazlowe	Humanoid
3392	Prospector Khazgorm	Humanoid
3393	Captain Fairmount	Humanoid
3394	Barak Kodobane	Humanoid
3395	Verog the Dervish	Humanoid
3396	Hezrul Bloodmark	Humanoid
3397	Kolkar Bloodcharger	Humanoid
3398	Gesharahan	Not specified
3399	Zamja	Humanoid
3400	Xen'to	Humanoid
3401	Shenthul	Humanoid
3402	Zando'zan	Humanoid
3403	Sian'tsu	Humanoid
3404	Jandi	Humanoid
3405	Zeal'aya	Humanoid
3406	Xor'juul	Humanoid
3407	Sian'dur	Humanoid
3408	Zel'mak	Humanoid
3409	Zendo'jian	Humanoid
3410	Jin'sora	Humanoid
3411	Denni'ka	Humanoid
3412	Nogg	Humanoid
3413	Sovik	Humanoid
3414	General Twinbraid	Humanoid
3415	Savannah Huntress	Beast
3416	Savannah Matriarch	Beast
3417	Living Flame	Elemental
3418	Kirge Sternhorn	Humanoid
3419	Apothecary Zamah	Humanoid
3420	[UNUSED] Ancestral Watcher	Humanoid
3421	Feegly the Exiled	Humanoid
3424	Thunderhawk Cloudscraper	Beast
3425	Savannah Prowler	Beast
3426	Zhevra Charger	Beast
3427	[UNUSED] Kendur	Humanoid
3428	Korran	Humanoid
3429	Thork	Humanoid
3430	Mangletooth	Humanoid
3431	Grenthar	Humanoid
3432	Mankrik	Humanoid
3433	Tatternack Steelforge	Humanoid
3434	Nak	Humanoid
3435	Lok Orcbane	Humanoid
3436	Kuz	Humanoid
3437	Crekori Mudwater	Humanoid
3438	Kreenig Snarlsnout	Humanoid
3439	Wizzlecrank's Shredder	Humanoid
3440	[UNUSED] Ancestral Sage	Humanoid
3441	Melor Stonehoof	Humanoid
3442	Sputtervalve	Humanoid
3443	Grub	Humanoid
3444	Dig Rat	Critter
3445	Supervisor Lugwizzle	Humanoid
3446	Mebok Mizzyrix	Humanoid
3447	Pawe Mistrunner	Humanoid
3448	Tonga Runetotem	Humanoid
3449	Darsok Swiftdagger	Humanoid
3450	Defias Companion	Beast
3451	Pilot Wizzlecrank	Humanoid
3452	Serena Bloodfeather	Humanoid
3453	Wharfmaster Dizzywig	Humanoid
3454	Cannoneer Smythe	Humanoid
3455	Cannoneer Whessan	Humanoid
3456	Razormane Pathfinder	Humanoid
3457	Razormane Stalker	Humanoid
3458	Razormane Seer	Humanoid
3459	Razormane Warfrenzy	Humanoid
3460	Mud Crawler	Beast
3461	Oasis Snapjaw	Beast
3462	Elder Barrens Giraffe	Beast
3463	Wandering Barrens Giraffe	Beast
3464	Gazrog	Humanoid
3465	Gilthares Firebough	Humanoid
3466	Zhevra Courser	Beast
3467	Baron Longshore	Humanoid
3468	Ancient of Lore	Humanoid
3469	Ancient of War	Humanoid
3470	Rathorian	Demon
3471	Tinkerer Sniggles	Humanoid
3472	Washte Pawne	Beast
3473	Owatanka	Beast
3474	Lakota'mani	Beast
3475	Echeyakee	Beast
3476	Isha Awak	Beast
3477	Hraq	Humanoid
3478	Traugh	Humanoid
3479	Nargal Deatheye	Humanoid
3480	Moorane Hearthgrain	Humanoid
3481	Barg	Humanoid
3482	Tari'qa	Humanoid
3483	Jahan Hawkwing	Humanoid
3484	Kil'hala	Humanoid
3485	Wrahk	Humanoid
3486	Halija Whitestrider	Humanoid
3487	Kalyimah Stormcloud	Humanoid
3488	Uthrok	Humanoid
3489	Zargh	Humanoid
3490	Hula'mahi	Humanoid
3491	Ironzar	Humanoid
3492	Vexspindle	Humanoid
3493	Grazlix	Humanoid
3494	Tinkerwiz	Humanoid
3495	Gagsprocket	Humanoid
3496	Fuzruckle	Humanoid
3497	Kilxx	Humanoid
3498	Jazzik	Humanoid
3499	Ranik	Humanoid
3500	Tarhus	Humanoid
3501	Horde Guard	Humanoid
3502	Ratchet Bruiser	Humanoid
3503	Silithid Protector	Beast
3504	Gil	Humanoid
3505	Pat	Humanoid
3507	Andi	Humanoid
3508	Mikey	Humanoid
3509	Geoff	Humanoid
3510	Twain	Humanoid
3511	Steven	Humanoid
3512	Jimmy	Humanoid
3513	Miss Danna	Humanoid
3514	Tenaron Stormgrip	Humanoid
3515	Corithras Moonrage	Humanoid
3516	Arch Druid Fandral Staghelm	Humanoid
3517	Rellian Greenspyre	Humanoid
3518	Thomas Miller	Humanoid
3519	Sentinel Arynia Cloudsbreak	Humanoid
3520	Ol' Emma	Humanoid
3521	Ak'Zeloth	Humanoid
3522	Constance Brisboise	Humanoid
3523	Bowen Brisboise	Humanoid
3524	Spirit Wolf	Beast
3525	[UNUSED] Turtle Trainer	Humanoid
3527	Healing Stream Totem	Totem
3528	Pyrewood Armorer	Humanoid
3529	Moonrage Armorer	Humanoid
3530	Pyrewood Tailor	Humanoid
3531	Moonrage Tailor	Humanoid
3532	Pyrewood Leatherworker	Humanoid
3533	Moonrage Leatherworker	Humanoid
3534	Wallace the Blind	Humanoid
3535	Blackmoss the Fetid	Elemental
3536	Kris Legace	Humanoid
3537	Zixil	Humanoid
3538	Overwatch Mark I	Mechanical
3539	Ott	Humanoid
3540	Hal McAllister	Humanoid
3541	Sarah Raycroft	Humanoid
3542	Jaysin Lanyda	Humanoid
3543	Robert Aebischer	Humanoid
3544	Jason Lemieux	Humanoid
3545	Claude Erksine	Humanoid
3546	Bernie Heisten	Humanoid
3547	Hamlin Atkins	Humanoid
3548	Selina Weston	Humanoid
3549	Shelene Rhobart	Humanoid
3550	Martine Tramblay	Humanoid
3551	Patrice Dwyer	Humanoid
3552	Alexandre Lefevre	Humanoid
3553	Sebastian Meloche	Humanoid
3554	Andrea Boynton	Humanoid
3555	Johan Focht	Humanoid
3556	Andrew Hilbert	Humanoid
3557	Guillaume Sorouy	Humanoid
3558	[UNUSED] Temp Poisoning Vendor Undead	Undead
3559	Temp Poisoning Vendor Dwarf	Humanoid
3560	Healing Ward	Not specified
3561	Kyrai	Humanoid
3562	Alaindia	Humanoid
3564	Temp Reagent Vendor Dwarf	Humanoid
3565	[UNUSED] Temp Reagent Vendor Undead	Undead
3566	Flatland Prowler	Beast
3567	Tallonkai Swiftroot	Humanoid
3568	Mist	Beast
3569	Bogling	Elemental
3570	Cleansed Timberling	Elemental
3571	Teldrassil Sentinel	Humanoid
3572	Zizzek	Humanoid
3573	Mana Spring Totem	Totem
3574	Riding Bat	Beast
3575	Praenus Raxxeus	Humanoid
3577	Dalaran Brewmaster	Humanoid
3578	Dalaran Miner	Humanoid
3579	Stoneclaw Totem	Totem
3580	Invisibility Totem	Totem
3581	Sewer Beast	Beast
3582	Aman	Giant
3583	Barithras Moonshade	Humanoid
3584	Therylune	Humanoid
3585	Therysil	Humanoid
3586	Miner Johnson	Humanoid
3587	Lyrai	Humanoid
3588	Khardan Proudblade	Humanoid
3589	Keina	Humanoid
3590	Janna Brightmoon	Humanoid
3591	Freja Nightwing	Humanoid
3592	Andiss	Humanoid
3593	Alyissia	Humanoid
3594	Frahun Shadewhisper	Humanoid
3595	Shanda	Humanoid
3596	Ayanna Everstride	Humanoid
3597	Mardant Strongoak	Humanoid
3598	Kyra Windblade	Humanoid
3599	Jannok Breezesong	Humanoid
3600	Laurna Morninglight	Humanoid
3601	Dazalar	Humanoid
3602	Kal	Humanoid
3603	Cyndra Kindwhisper	Humanoid
3604	Malorne Bladeleaf	Humanoid
3605	Nadyia Maneweaver	Humanoid
3606	Alanna Raveneye	Humanoid
3607	Androl Oakhand	Humanoid
3608	Aldia	Humanoid
3609	Shalomon	Humanoid
3610	Jeena Featherbow	Humanoid
3611	Brannol Eaglemoon	Humanoid
3612	Sinda	Humanoid
3613	Meri Ironweave	Humanoid
3614	Narret Shadowgrove	Humanoid
3615	Devrak	Humanoid
3616	Onu	Not specified
3617	Lordaeron Citizen	Undead
3619	Ghost Saber	Beast
3620	Harruk	Humanoid
3621	Kurll	Humanoid
3622	Grokor	Humanoid
3623	[UNUSED] Tursk	Humanoid
3624	Zudd	Humanoid
3625	Rarck	Humanoid
3626	Jenn Langston	Humanoid
3627	Erich Lohan	Humanoid
3628	Steven Lohan	Humanoid
3629	David Langston	Humanoid
3630	Deviate Coiler	Beast
3631	Deviate Stinglash	Beast
3632	Deviate Creeper	Beast
3633	Deviate Slayer	Beast
3634	Deviate Stalker	Beast
3636	Deviate Ravager	Beast
3637	Deviate Guardian	Beast
3638	Devouring Ectoplasm	Not specified
3639	Sentinel Tysha Moonblade	Humanoid
3640	Evolving Ectoplasm	Not specified
3641	Deviate Lurker	Beast
3642	Deviate Horror	Beast
3644	Cerellean Whiteclaw	Humanoid
3649	Thundris Windweaver	Humanoid
3650	Asterion	Humanoid
3651	[UNUSED] Kolkar Observer	Humanoid
3652	Trigore the Lasher	Not specified
3653	Kresh	Beast
3654	Mutanus the Devourer	Humanoid
3655	Mad Magglish	Humanoid
3657	Sentinel Elissa Starbreeze	Humanoid
3658	Lizzarik	Humanoid
3659	Jorb	Humanoid
3660	Athrikus Narassin	Humanoid
3661	Balthule Shadowstrike	Humanoid
3662	Delmanis the Hated	Demon
3663	Delgren the Purifier	Humanoid
3664	Ilkrud Magthrull	Humanoid
3665	Crane Operator Bigglefuzz	Humanoid
3666	Wizbang Cranktoggle	Humanoid
3667	Anaya Dawnrunner	Undead
3668	Tortured Highborne Soul	Humanoid
3669	Lord Cobrahn	Humanoid
3670	Lord Pythas	Humanoid
3671	Lady Anacondra	Humanoid
3672	Boahn	Humanoid
3673	Lord Serpentis	Humanoid
3674	Skum	Beast
3678	Disciple of Naralex	Humanoid
3679	Naralex	Humanoid
3680	Serpentbloom Snake	Beast
3681	Wisp	Critter
3682	Vrang Wildgore	Humanoid
3683	Kiknikle	Humanoid
3684	Pizznukle	Humanoid
3685	Harb Clawhoof	Humanoid
3688	Reban Freerunner	Humanoid
3689	Laer Stepperunner	Humanoid
3690	Kar Stormsinger	Humanoid
3691	Raene Wolfrunner	Humanoid
3692	Volcor	Humanoid
3693	Terenthis	Humanoid
3694	Sentinel Selarin	Humanoid
3695	Grimclaw	Beast
3696	Ran Bloodtooth	Humanoid
3697	Kyln Longclaw	Humanoid
3698	Bolyun	Humanoid
3699	Nerra	Humanoid
3700	Jadenvis Seawatcher	Humanoid
3701	Tharnariun Treetender	Humanoid
3702	Alanndarian Nightsong	Humanoid
3703	Krulmoo Fullmoon	Humanoid
3704	Mahani	Humanoid
3705	Gahroot	Humanoid
3706	Tai'jin	Humanoid
3707	Ken'jai	Humanoid
3708	Gruna	Humanoid
3711	Wrathtail Myrmidon	Humanoid
3712	Wrathtail Razortail	Humanoid
3713	Wrathtail Wave Rider	Humanoid
3715	Wrathtail Sea Witch	Humanoid
3717	Wrathtail Sorceress	Humanoid
3718	[UNUSED] Wrathtail Tide Princess	Humanoid
3721	Mystlash Hydra	Not specified
3722	Mystlash Flayer	Not specified
3725	Dark Strand Cultist	Humanoid
3727	Dark Strand Enforcer	Humanoid
3728	Dark Strand Adept	Humanoid
3730	Dark Strand Excavator	Humanoid
3732	Forsaken Seeker	Humanoid
3733	Forsaken Herbalist	Humanoid
3734	Forsaken Thug	Humanoid
3735	Apothecary Falthis	Humanoid
3736	Darkslayer Mordenthal	Humanoid
3737	Saltspittle Puddlejumper	Humanoid
3739	Saltspittle Warrior	Humanoid
3740	Saltspittle Muckdweller	Humanoid
3742	Saltspittle Oracle	Humanoid
3743	Foulweald Warrior	Humanoid
3745	Foulweald Pathfinder	Humanoid
3746	Foulweald Den Watcher	Humanoid
3748	Foulweald Shaman	Humanoid
3749	Foulweald Ursa	Humanoid
3750	Foulweald Totemic	Humanoid
3752	Xavian Rogue	Demon
3754	Xavian Betrayer	Demon
3755	Xavian Felsworn	Demon
3757	Xavian Hellcaller	Demon
3758	Felmusk Satyr	Demon
3759	Felmusk Rogue	Demon
3762	Felmusk Felsworn	Demon
3763	Felmusk Shadowstalker	Demon
3765	Bleakheart Satyr	Demon
3767	Bleakheart Trickster	Demon
3770	Bleakheart Shadowstalker	Demon
3771	Bleakheart Hellcaller	Demon
3772	Lesser Felguard	Demon
3773	Akkrilus	Demon
3774	Felslayer	Demon
3777	Aelyssa	Humanoid
3778	Myielea Starwhisper	Humanoid
3779	Syurana	Humanoid
3780	Shadethicket Moss Eater	Elemental
3781	Shadethicket Wood Shaper	Elemental
3782	Shadethicket Stone Mover	Elemental
3783	Shadethicket Raincaller	Elemental
3784	Shadethicket Bark Ripper	Elemental
3789	Terrowulf Fleshripper	Humanoid
3791	Terrowulf Shadow Weaver	Humanoid
3792	Terrowulf Packlord	Humanoid
3793	Initiate Druid	Humanoid
3794	Druid of the Talon	Humanoid
3795	Druid of the Claw	Humanoid
3796	Druid of the Wild	Humanoid
3797	Cenarion Protector	Humanoid
3799	Severed Druid	Undead
3801	Severed Sleeper	Undead
3802	Severed Dreamer	Undead
3803	Severed Keeper	Undead
3804	Forsaken Intruder	Humanoid
3806	Forsaken Infiltrator	Humanoid
3807	Forsaken Assassin	Humanoid
3808	Forsaken Dark Stalker	Humanoid
3809	Ashenvale Bear	Beast
3810	Elder Ashenvale Bear	Beast
3811	Giant Ashenvale Bear	Beast
3812	Clattering Crawler	Beast
3814	Spined Crawler	Beast
3815	Blink Dragon	Dragonkin
3816	Wild Buck	Beast
3817	Shadowhorn Stag	Beast
3818	Elder Shadowhorn Stag	Beast
3819	Wildthorn Stalker	Beast
3820	Wildthorn Venomspitter	Beast
3821	Wildthorn Lurker	Beast
3823	Ghostpaw Runner	Beast
3824	Ghostpaw Howler	Beast
3825	Ghostpaw Alpha	Beast
3826	Rabid Ghostpaw	Beast
3831	[UNUSED] Ancient Guardian	Giant
3832	Cenarion Steward	Humanoid
3833	Cenarion Vindicator	Humanoid
3834	Crazed Ancient	Elemental
3835	Biletoad	Critter
3836	Mountaineer Pebblebitty	Humanoid
3837	Riding Hippogryph	Beast
3838	Vesprystus	Humanoid
3839	Voidlasher	Elemental
3840	Druid of the Fang	Humanoid
3841	Caylais Moonfeather	Humanoid
3842	Brombar Higgleby	Humanoid
3843	Anaya	Humanoid
3844	Healing Ward IV	Not specified
3845	Shindrell Swiftfire	Humanoid
3846	Talen	Humanoid
3847	Orendil Broadleaf	Humanoid
3848	Kayneth Stillwind	Humanoid
3849	Deathstalker Adamant	Humanoid
3850	Sorcerer Ashcrombe	Humanoid
3851	Shadowfang Whitescalp	Humanoid
3852	Shadowfang Bloodhowler	Humanoid
3853	Shadowfang Moonwalker	Humanoid
3854	Shadowfang Wolfguard	Humanoid
3855	Shadowfang Darksoul	Humanoid
3857	Shadowfang Glutton	Humanoid
3859	Shadowfang Ragetooth	Humanoid
3860	Shadowfang Tainted One	Humanoid
3861	Bleak Worg	Beast
3862	Slavering Worg	Beast
3863	Lupine Horror	Undead
3864	Fel Steed	Beast
3865	Shadow Charger	Beast
3866	Vile Bat	Beast
3868	Blood Seeker	Beast
3869	Lesser Gargoyle	Undead
3870	Stone Sleeper	Undead
3872	Deathsworn Captain	Undead
3873	Tormented Officer	Undead
3875	Haunted Servitor	Undead
3876	Traumatized Spirit	Undead
3877	Wailing Guardsman	Undead
3878	Magthrull's Doomguard	Demon
3879	Dark Strand Assassin	Humanoid
3880	Sentinel Melyria Frostshadow	Humanoid
3881	Grimtak	Humanoid
3882	Zlagk	Humanoid
3883	Moodan Sungrain	Humanoid
3884	Jhawna Oatwind	Humanoid
3885	Sentinel Velene Starstrike	Humanoid
3886	Razorclaw the Butcher	Humanoid
3887	Baron Silverlaine	Undead
3888	Korra	Beast
3890	Brakgul Deathbringer	Humanoid
3891	Teronis' Corpse	Humanoid
3892	Relara Whitemoon	Humanoid
3893	Forsaken Scout	Humanoid
3894	Pelturas Whitemoon	Humanoid
3895	Captain Noteo	Humanoid
3896	Captain Hart	Humanoid
3897	Krolg	Humanoid
3898	Aligar the Tormentor	Demon
3899	Balizar the Umbrage	Demon
3900	Caedakar the Vicious	Demon
3901	Illiyana	Humanoid
3902	Searing Totem II	Totem
3903	Searing Totem III	Totem
3904	Searing Totem IV	Totem
3906	Healing Stream Totem II	Totem
3907	Healing Stream Totem III	Totem
3908	Healing Stream Totem IV	Totem
3909	Healing Stream Totem V	Totem
3911	Stoneclaw Totem II	Totem
3912	Stoneclaw Totem III	Totem
3913	Stoneclaw Totem IV	Totem
3914	Rethilgore	Humanoid
3915	Dagri	Beast
3916	Shael'dryn	Humanoid
3917	Befouled Water Elemental	Elemental
3919	Withered Ancient	Elemental
3920	Anilia	Humanoid
3921	Thistlefur Ursa	Humanoid
3922	Thistlefur Totemic	Humanoid
3923	Thistlefur Den Watcher	Humanoid
3924	Thistlefur Shaman	Humanoid
3925	Thistlefur Avenger	Humanoid
3926	Thistlefur Pathfinder	Humanoid
3927	Wolf Master Nandos	Humanoid
3928	Rotting Slime	Not specified
3931	Shadethicket Oracle	Elemental
3932	Bloodtooth Guard	Humanoid
3933	Hai'zan	Humanoid
3934	Innkeeper Boorand Plainswind	Humanoid
3935	Toddrick	Humanoid
3936	Shandris Feathermoon	Humanoid
3937	Kira Songshine	Humanoid
3938	Roth Bluntblade	Humanoid
3939	Razormane Wolf	Beast
3940	Taneel Darkwood	Undead
3941	Uthil Mooncall	Undead
3942	Mavoris Cloudsbreak	Undead
3943	Ruuzel	Humanoid
3944	Wrathtail Priestess	Humanoid
3945	Caravaneer Ruzzgot	Humanoid
3946	Velinde Starsong	Humanoid
3947	Goblin Shipbuilder	Humanoid
3948	Honni Goldenoat	Humanoid
3950	Minor Water Guardian	Elemental
3951	Bhaldaran Ravenshade	Humanoid
3952	Aeolynn	Humanoid
3953	Tandaan Lightmane	Humanoid
3954	Dalria	Humanoid
3955	Shandrina	Humanoid
3956	Harklan Moongrove	Humanoid
3957	Jainay Featherbreeze	Humanoid
3958	Lardan	Humanoid
3959	Nantar	Humanoid
3960	Ulthaan	Humanoid
3961	Maliynn	Humanoid
3962	Haljan Oakheart	Humanoid
3963	Danlaar Nightstride	Humanoid
3964	Kylanna	Humanoid
3965	Cylania Rootstalker	Humanoid
3966	Kaleem	Humanoid
3967	Aayndia Floralwind	Humanoid
3968	Sentry Totem	Totem
3969	Fahran Silentblade	Humanoid
3970	Llana	Humanoid
3971	Agro 5	Not specified
3972	Agro 7	Not specified
3973	Agro 10	Not specified
3974	Houndmaster Loksey	Humanoid
3975	Herod	Humanoid
3976	Scarlet Commander Mograine	Humanoid
3977	High Inquisitor Whitemane	Humanoid
3978	Sage Truthseeker	Humanoid
3979	Librarian Mae Paledust	Humanoid
3980	Raleigh the Devout	Humanoid
3981	Vorrel Sengutz	Humanoid
3982	Monika Sengutz	Humanoid
3983	Interrogator Vishas	Humanoid
3984	Nancy Vishas	Humanoid
3985	Grandpa Vishas	Humanoid
3986	Sarilus Foulborne	Humanoid
3987	Dal Bloodclaw	Humanoid
3988	Venture Co. Operator	Humanoid
3989	Venture Co. Logger	Humanoid
3990	Venture Co. Cutter	Humanoid
3991	Venture Co. Deforester	Humanoid
3992	Venture Co. Engineer	Humanoid
3993	Venture Co. Machine Smith	Humanoid
3994	Keeper Albagorm	Humanoid
3995	Witch Doctor Jin'Zil	Humanoid
3996	Faldreas Goeth'Shael	Humanoid
3997	Venture Co. Overboss	Humanoid
3998	Windshear Vermin	Humanoid
3999	Windshear Digger	Humanoid
4001	Windshear Tunnel Rat	Humanoid
4002	Windshear Stonecutter	Humanoid
4003	Windshear Geomancer	Humanoid
4004	Windshear Overlord	Humanoid
4005	Deepmoss Creeper	Beast
4006	Deepmoss Webspinner	Beast
4007	Deepmoss Venomspitter	Beast
4008	Cliff Stormer	Beast
4009	Raging Cliff Stormer	Beast
4011	Young Pridewing	Beast
4012	Pridewing Wyvern	Beast
4013	Pridewing Skyhunter	Beast
4014	Pridewing Consort	Beast
4015	Pridewing Patriarch	Beast
4016	Fey Dragon	Dragonkin
4017	Wily Fey Dragon	Dragonkin
4018	Antlered Courser	Beast
4019	Great Courser	Beast
4020	Sap Beast	Not specified
4021	Corrosive Sap Beast	Not specified
4022	Bloodfury Harpy	Humanoid
4023	Bloodfury Roguefeather	Humanoid
4024	Bloodfury Slayer	Humanoid
4025	Bloodfury Ambusher	Humanoid
4026	Bloodfury Windcaller	Humanoid
4027	Bloodfury Storm Witch	Humanoid
4028	Charred Ancient	Elemental
4029	Blackened Ancient	Elemental
4030	Vengeful Ancient	Elemental
4031	Fledgling Chimaera	Beast
4032	Young Chimaera	Beast
4033	Charred Stone Spirit	Elemental
4034	Enraged Stone Spirit	Elemental
4035	Furious Stone Spirit	Elemental
4036	Rogue Flame Spirit	Elemental
4037	Burning Ravager	Elemental
4038	Burning Destroyer	Elemental
4039	Dinnis	Humanoid
4040	Cave Stalker	Beast
4041	Scorched Basilisk	Beast
4042	Singed Basilisk	Beast
4043	Galthuk	Humanoid
4044	Blackened Basilisk	Beast
4045	[UNUSED] JEFF CHOW TEST	Humanoid
4046	Magatha Grimtotem	Humanoid
4047	Zor Lonetree	Humanoid
4048	Falfindel Waywarder	Humanoid
4049	Seereth Stonebreak	Humanoid
4050	Cenarion Caretaker	Humanoid
4051	Cenarion Botanist	Humanoid
4052	Cenarion Druid	Humanoid
4053	Daughter of Cenarius	Humanoid
4054	Laughing Sister	Humanoid
4055	Mirkfallon Glade Strider	Humanoid
4056	Mirkfallon Keeper	Humanoid
4057	Son of Cenarius	Humanoid
4059	Forest Spirit	Not specified
4061	Mirkfallon Dryad	Humanoid
4062	Dark Iron Bombardier	Humanoid
4063	Feeboz	Humanoid
4064	Blackrock Scout	Humanoid
4065	Blackrock Sentry	Humanoid
4066	Nal'taszar	Dragonkin
4067	Twilight Runner	Beast
4068	Serpent Messenger	Beast
4069	Venture Co. Planner	Humanoid
4070	Venture Co. Builder	Humanoid
4071	Venture Co. Grinder	Humanoid
4072	Prisoner of Jin'Zil	Humanoid
4073	XT:4	Mechanical
4074	XT:9	Mechanical
4075	Rat	Critter
4076	Roach	Critter
4077	Gaxim Rustfizzle	Humanoid
4078	Collin Mauren	Humanoid
4079	Sentinel Thenysil	Humanoid
4080	Kaela Shadowspear	Humanoid
4081	Lomac Gearstrip	Humanoid
4082	Grawnal	Humanoid
4083	Jeeda	Humanoid
4084	Chylina	Humanoid
4085	Nizzik	Humanoid
4086	Veenix	Humanoid
4087	Arias'ta Bladesinger	Humanoid
4088	Elanaria	Humanoid
4089	Sildanair	Humanoid
4090	Astarii Starseeker	Humanoid
4091	Jandria	Humanoid
4092	Lariia	Humanoid
4093	Galak Wrangler	Humanoid
4094	Galak Scout	Humanoid
4095	Galak Mauler	Humanoid
4096	Galak Windchaser	Humanoid
4097	Galak Stormer	Humanoid
4098	Galak Pack Runner	Humanoid
4099	Galak Marauder	Humanoid
4100	Screeching Harpy	Humanoid
4101	Screeching Roguefeather	Humanoid
4104	Screeching Windcaller	Humanoid
4107	Highperch Wyvern	Beast
4109	Highperch Consort	Beast
4110	Highperch Patriarch	Beast
4111	Gravelsnout Kobold	Humanoid
4112	Gravelsnout Vermin	Humanoid
4113	Gravelsnout Digger	Humanoid
4114	Gravelsnout Forager	Humanoid
4115	[UNUSED] Gravelsnout Ambusher	Humanoid
4116	Gravelsnout Surveyor	Humanoid
4117	Cloud Serpent	Beast
4118	Venomous Cloud Serpent	Beast
4119	Elder Cloud Serpent	Beast
4120	Thundering Boulderkin	Elemental
4121	Wandering Boulderkin	Elemental
4124	Needles Cougar	Beast
4126	Crag Stalker	Beast
4127	Hecklefang Hyena	Beast
4128	Hecklefang Stalker	Beast
4129	Hecklefang Snarler	Beast
4130	Silithid Searcher	Not specified
4131	Silithid Invader	Not specified
4132	Silithid Ravager	Not specified
4133	Silithid Hive Drone	Not specified
4138	Jeen'ra Nightrunner	Humanoid
4139	Scorpid Terror	Beast
4140	Scorpid Reaver	Beast
4142	Sparkleshell Tortoise	Beast
4143	Sparkleshell Snapper	Beast
4144	Sparkleshell Borer	Beast
4146	Jocaste	Humanoid
4147	Saltstone Basilisk	Beast
4149	Kesteryth	Humanoid
4150	Saltstone Gazer	Beast
4151	Saltstone Crystalhide	Beast
4153	Kysandia	Humanoid
4154	Salt Flats Scavenger	Beast
4155	Idriana	Humanoid
4156	Astaia	Humanoid
4157	Kitari Farseeker	Humanoid
4158	Salt Flats Vulture	Beast
4159	Me'lynn	Humanoid
4160	Ainethil	Humanoid
4161	Lysheana	Humanoid
4163	Syurna	Humanoid
4164	Cylania	Humanoid
4165	Elissa Dumas	Humanoid
4166	Gazelle	Critter
4167	Dendrythis	Humanoid
4168	Elynna	Humanoid
4169	Jaeana	Humanoid
4170	Ellandrieth	Humanoid
4171	Merelyssa	Humanoid
4172	Anadyia	Humanoid
4173	Landria	Humanoid
4174	Siannai	Humanoid
4175	Vinasia	Humanoid
4176	Ki'rasia	Humanoid
4177	Melea	Humanoid
4178	Shaia	Humanoid
4179	Freillania	Humanoid
4180	Ealyshia Dewwhisper	Humanoid
4181	Fyrenna	Humanoid
4182	Dalmond	Humanoid
4183	Naram Longclaw	Humanoid
4184	Geenia Sunshadow	Humanoid
4185	Shaldyn	Humanoid
4186	Mavralyn	Humanoid
4187	Harlon Thornguard	Humanoid
4188	Illyanie	Humanoid
4189	Valdaron	Humanoid
4190	Kyndri	Humanoid
4191	Allyndia	Humanoid
4192	Taldan	Humanoid
4193	Grondal Moonbreeze	Humanoid
4194	Ullanna	Humanoid
4195	Tiyani	Humanoid
4196	Silithid Swarm	Not specified
4197	Ken'zigla	Humanoid
4198	Braelyn Firehand	Humanoid
4200	Laird	Humanoid
4201	Ziz Fizziks	Humanoid
4202	Gerenzo Wrenchwhistle	Humanoid
4203	Ariyell Skyshadow	Humanoid
4204	Firodren Mooncaller	Humanoid
4205	Dorion	Humanoid
4206	Talar	Humanoid
4207	Valyen Wolfsong	Humanoid
4208	Lairn	Humanoid
4209	Garryeth	Humanoid
4210	Alegorn	Humanoid
4211	Dannelor	Humanoid
4212	Telonis	Humanoid
4213	Taladan	Humanoid
4214	Erion Shadewhisper	Humanoid
4215	Anishar	Humanoid
4216	Chardryn	Humanoid
4217	Mathrengyl Bearwalker	Humanoid
4218	Denatharion	Humanoid
4219	Fylerian Nightwing	Humanoid
4220	Cyroen	Humanoid
4221	Talaelar	Humanoid
4222	Voloren	Humanoid
4223	Fyldan	Humanoid
4224	Talegon	Humanoid
4225	Saenorion	Humanoid
4226	Ulthir	Humanoid
4228	Vaean	Humanoid
4229	Mythrin'dir	Humanoid
4230	Yldan	Humanoid
4231	Kieran	Humanoid
4232	Glorandiir	Humanoid
4233	Mythidan	Humanoid
4234	Andrus	Humanoid
4235	Turian	Humanoid
4236	Cyridan	Humanoid
4237	Urthoniir	Humanoid
4239	Lewin Starfeather	Humanoid
4240	Caynrus	Humanoid
4241	Mydrannul	Humanoid
4242	Frostsaber Companion	Beast
4243	Nightshade	Beast
4244	Shadow	Beast
4245	Mistrunner	Beast
4246	Moonprowler	Beast
4247	Stonepaw	Beast
4248	Pesterhide Hyena	Beast
4249	Pesterhide Snarler	Beast
4250	Galak Packhound	Beast
4251	Goblin Racer	Mechanical
4252	Gnome Racer	Mechanical
4253	Bear Form (Night Elf Druid)	Beast
4254	Geofram Bouldertoe	Humanoid
4255	Brogus Thunderbrew	Humanoid
4256	Golnir Bouldertoe	Humanoid
4257	Lana Thunderbrew	Humanoid
4258	Bengus Deepforge	Humanoid
4259	Thurgrum Deepforge	Humanoid
4260	Venture Co. Shredder	Mechanical
4261	Bear Form (Tauren Druid)	Beast
4262	Darnassus Sentinel	Humanoid
4263	Deepmoss Hatchling	Beast
4264	Deepmoss Matriarch	Beast
4265	Nyoma	Humanoid
4266	Danlyia	Humanoid
4267	Daelyshia	Humanoid
4268	Riding Wolf (Gray)	Beast
4269	Chestnut Mare	Beast
4270	Riding Wolf (Red)	Beast
4271	Riding Wolf (DarkGray)	Beast
4272	Brown Wolf	Beast
4273	Keeper Ordanus	Humanoid
4274	Fenrus the Devourer	Beast
4275	Archmage Arugal	Humanoid
4276	Piznik	Humanoid
4277	Eye of Kilrogg	Demon
4278	Commander Springvale	Undead
4279	Odo the Blindwatcher	Humanoid
4280	Scarlet Preserver	Humanoid
4281	Scarlet Scout	Humanoid
4282	Scarlet Magician	Humanoid
4283	Scarlet Sentry	Humanoid
4284	Scarlet Augur	Humanoid
4285	Scarlet Disciple	Humanoid
4286	Scarlet Soldier	Humanoid
4287	Scarlet Gallant	Humanoid
4288	Scarlet Beastmaster	Humanoid
4289	Scarlet Evoker	Humanoid
4290	Scarlet Guardsman	Humanoid
4291	Scarlet Diviner	Humanoid
4292	Scarlet Protector	Humanoid
4293	Scarlet Scryer	Humanoid
4294	Scarlet Sorcerer	Humanoid
4295	Scarlet Myrmidon	Humanoid
4296	Scarlet Adept	Humanoid
4297	Scarlet Conjuror	Humanoid
4298	Scarlet Defender	Humanoid
4299	Scarlet Chaplain	Humanoid
4300	Scarlet Wizard	Humanoid
4301	Scarlet Centurion	Humanoid
4302	Scarlet Champion	Humanoid
4303	Scarlet Abbot	Humanoid
4304	Scarlet Tracking Hound	Beast
4305	Kriggon Talsone	Humanoid
4306	Scarlet Torturer	Humanoid
4307	Heldan Galesong	Humanoid
4308	Unfettered Spirit	Undead
4309	Gorm Grimtotem	Humanoid
4310	Cor Grimtotem	Humanoid
4311	Holgar Stormaxe	Humanoid
4312	Tharm	Humanoid
4313	[UNUSED] [PH] Ambassador Saylaton Gravehoof	Humanoid
4314	Gorkas	Humanoid
4315	[UNUSED] Guthrin Gravehoof	Humanoid
4316	Kolkar Packhound	Beast
4317	Nyse	Humanoid
4318	[UNUSED] Delyka	Humanoid
4319	Thyssiana	Humanoid
4320	Caelyb	Humanoid
4321	Baldruc	Humanoid
4322	Corthryn	Humanoid
4323	Searing Hatchling	Dragonkin
4324	Searing Whelp	Dragonkin
4328	Firemane Scalebane	Dragonkin
4329	Firemane Scout	Dragonkin
4331	Firemane Ash Tail	Dragonkin
4333	Firemane Devourer	Dragonkin
4334	Firemane Flamecaller	Dragonkin
4339	Brimgore	Dragonkin
4340	Mirallia	Humanoid
4341	Drywallow Crocolisk	Beast
4342	Drywallow Vicejaw	Beast
4343	Drywallow Snapper	Beast
4344	Mottled Drywallow Crocolisk	Beast
4345	Drywallow Daggermaw	Beast
4346	Noxious Flayer	Beast
4347	Noxious Reaver	Beast
4348	Noxious Shredder	Beast
4351	Bloodfen Raptor	Beast
4352	Bloodfen Screecher	Beast
4355	Bloodfen Scytheclaw	Beast
4356	Bloodfen Razormaw	Beast
4357	Bloodfen Lashtail	Beast
4358	Mirefin Puddlejumper	Humanoid
4359	Mirefin Murloc	Humanoid
4360	Mirefin Warrior	Humanoid
4361	Mirefin Muckdweller	Humanoid
4362	Mirefin Coastrunner	Humanoid
4363	Mirefin Oracle	Humanoid
4364	Strashaz Warrior	Humanoid
4366	Strashaz Serpent Guard	Humanoid
4368	Strashaz Myrmidon	Humanoid
4370	Strashaz Sorceress	Humanoid
4371	Strashaz Siren	Humanoid
4374	Strashaz Hydra	Beast
4376	Darkmist Spider	Beast
4377	Darkmist Lurker	Beast
4378	Darkmist Recluse	Beast
4379	Darkmist Silkspinner	Beast
4380	Darkmist Widow	Beast
4382	Withervine Creeper	Elemental
4385	Withervine Rager	Elemental
4386	Withervine Bark Ripper	Elemental
4387	Withervine Mire Beast	Elemental
4388	Young Murk Thresher	Beast
4389	Murk Thresher	Beast
4390	Elder Murk Thresher	Beast
4391	Swamp Ooze	Not specified
4392	Corrosive Swamp Ooze	Not specified
4393	Acidic Swamp Ooze	Not specified
4394	Bubbling Swamp Ooze	Not specified
4395	Blistering Swamp Ooze	Not specified
4396	Mudrock Tortoise	Beast
4397	Mudrock Spikeshell	Beast
4398	Mudrock Burrower	Beast
4399	Mudrock Borer	Beast
4400	Mudrock Snapjaw	Beast
4401	Muckshell Clacker	Humanoid
4402	Muckshell Snapclaw	Humanoid
4403	Muckshell Pincer	Humanoid
4404	Muckshell Scrabbler	Humanoid
4405	Muckshell Razorclaw	Humanoid
4407	Teloren	Humanoid
4408	Aquatic Form (Night Elf Druid)	Beast
4409	Gatekeeper Kordurus	Humanoid
4410	Aquatic Form (Tauren Druid)	Beast
4411	Darkfang Lurker	Beast
4412	Darkfang Creeper	Beast
4413	Darkfang Spider	Beast
4414	Darkfang Venomspitter	Beast
4415	Giant Darkfang Spider	Beast
4416	Defias Strip Miner	Humanoid
4417	Defias Taskmaster	Humanoid
4418	Defias Wizard	Humanoid
4419	Race Master Kronkrider	Humanoid
4420	Overlord Ramtusk	Humanoid
4421	Charlga Razorflank	Humanoid
4422	Agathelos the Raging	Beast
4423	Darnassian Protector	Elemental
4424	Aggem Thorncurse	Humanoid
4425	Blind Hunter	Beast
4427	Ward Guardian	Humanoid
4428	Death Speaker Jargba	Humanoid
4429	Goblin Pit Crewman	Humanoid
4430	Gnome Pit Crewman	Humanoid
4435	Razorfen Warrior	Humanoid
4436	Razorfen Quilguard	Humanoid
4437	Razorfen Warden	Humanoid
4438	Razorfen Spearhide	Humanoid
4439	[UNUSED] Charlga's Bodyguard	Humanoid
4440	Razorfen Totemic	Humanoid
4442	Razorfen Defender	Humanoid
4443	Wazza	Humanoid
4444	Deathstalker Vincent	Humanoid
4445	Griznak	Humanoid
4446	Mazzer Stripscrew	Humanoid
4449	Crazzle Sprysprocket	Humanoid
4450	Rugfizzle	Humanoid
4451	Auld Stonespire	Humanoid
4452	Kravel Koalbeard	Humanoid
4453	Wizzle Brassbolts	Humanoid
4454	Fizzle Brassbolts	Humanoid
4455	Red Jack Flint	Humanoid
4456	Fiora Longears	Humanoid
4457	Murkgill Forager	Humanoid
4458	Murkgill Hunter	Humanoid
4459	Murkgill Oracle	Humanoid
4460	Murkgill Lord	Humanoid
4461	Murkgill Warrior	Humanoid
4462	Blackrock Hunter	Humanoid
4463	Blackrock Summoner	Humanoid
4464	Blackrock Gladiator	Humanoid
4465	Vilebranch Warrior	Humanoid
4466	Vilebranch Scalper	Humanoid
4467	Vilebranch Soothsayer	Humanoid
4468	Jade Sludge	Not specified
4469	Emerald Ooze	Not specified
4472	Haunting Vision	Undead
4474	Rotting Cadaver	Undead
4475	Blighted Zombie	Undead
4476	Screaming Haunt	Undead
4479	Fardel Dabyrie	Humanoid
4480	Kenata Dabyrie	Humanoid
4481	Marcel Dabyrie	Humanoid
4482	Vilebranch Wolf	Beast
4483	Moktar Krin	Humanoid
4484	Feero Ironhand	Humanoid
4485	Belgrom Rockmaul	Humanoid
4486	Genavie Callow	Humanoid
4487	Kodiak	Humanoid
4488	Parqual Fintallas	Humanoid
4489	Braug Dimspirit	Humanoid
4490	Grenka Bloodscreech	Humanoid
4491	Woof	Beast
4493	Scarlet Avenger	Humanoid
4494	Scarlet Spellbinder	Humanoid
4495	Gnome Pit Boss	Humanoid
4496	Goblin Pit Boss	Humanoid
4497	Captain Quirk	Humanoid
4498	Maurin Bonesplitter	Humanoid
4499	Rok'Alim the Pounder	Elemental
4500	Overlord Mok'Morokk	Humanoid
4501	Draz'Zilb	Humanoid
4502	Tharg	Humanoid
4503	Mudcrush Durtfeet	Humanoid
4504	Frostmaw	Humanoid
4505	Bloodsail Deckhand	Humanoid
4506	Bloodsail Swabby	Humanoid
4507	Daisy	Humanoid
4508	Willix the Importer	Humanoid
4509	Sargath	Humanoid
4510	Heralath Fallowbrook	Humanoid
4511	Agam'ar	Beast
4512	Rotting Agam'ar	Beast
4514	Raging Agam'ar	Beast
4515	Death's Head Acolyte	Humanoid
4516	Death's Head Adept	Humanoid
4517	Death's Head Priest	Humanoid
4518	Death's Head Sage	Humanoid
4519	Death's Head Seer	Humanoid
4520	Razorfen Geomancer	Humanoid
4521	Treshala Fallowbrook	Humanoid
4522	Razorfen Dustweaver	Humanoid
4523	Razorfen Groundshaker	Humanoid
4525	Razorfen Earthbreaker	Humanoid
4526	Wind Howler	Elemental
4528	Stone Rumbler	Elemental
4530	Razorfen Handler	Humanoid
4531	Razorfen Beast Trainer	Humanoid
4532	Razorfen Beastmaster	Humanoid
4534	Tamed Hyena	Beast
4535	Tamed Battleboar	Beast
4538	Kraul Bat	Beast
4539	Greater Kraul Bat	Beast
4540	Scarlet Monk	Humanoid
4541	Blood of Agamaggan	Not specified
4542	High Inquisitor Fairbanks	Undead
4543	Bloodmage Thalnos	Undead
4544	Krueg Skullsplitter	Humanoid
4545	Nag'zehn	Humanoid
4546	Bor'zehn	Humanoid
4547	Tarkreu Shadowstalker	Humanoid
4548	Steelsnap	Beast
4549	William Montague	Humanoid
4550	Ophelia Montague	Undead
4551	Michael Garrett	Humanoid
4552	Eunice Burch	Humanoid
4553	Ronald Burch	Humanoid
4554	Tawny Grisette	Humanoid
4555	Eleanor Rusk	Humanoid
4556	Gordon Wendham	Humanoid
4557	Louis Warren	Humanoid
4558	Lauren Newcomb	Humanoid
4559	Timothy Weldon	Humanoid
4560	Walter Ellingson	Humanoid
4561	Daniel Bartlett	Humanoid
4562	Thomas Mordan	Humanoid
4563	Kaal Soulreaper	Humanoid
4564	Luther Pickman	Humanoid
4565	Richard Kerwin	Humanoid
4566	Kaelystia Hatebringer	Undead
4567	Pierce Shackleton	Humanoid
4568	Anastasia Hartwell	Humanoid
4569	Charles Seaton	Humanoid
4570	Sydney Upton	Humanoid
4571	Morley Bates	Humanoid
4572	Silas Zimmer	Humanoid
4573	Armand Cromwell	Humanoid
4574	Lizbeth Cromwell	Humanoid
4575	Hannah Akeley	Humanoid
4576	Josef Gregorian	Humanoid
4577	Millie Gregorian	Humanoid
4578	Josephine Lister	Humanoid
4579	[UNUSED] Alexander Lister	Humanoid
4580	Lucille Castleton	Humanoid
4581	Salazar Bloch	Humanoid
4582	Carolyn Ward	Humanoid
4583	Miles Dexter	Humanoid
4584	Gregory Charles	Humanoid
4585	Ezekiel Graves	Humanoid
4586	Graham Van Talen	Humanoid
4587	Elizabeth Van Talen	Humanoid
4588	Arthur Moore	Humanoid
4589	Joseph Moore	Humanoid
4590	Jonathan Chambers	Humanoid
4591	Mary Edras	Humanoid
4592	Nathaniel Steenwick	Humanoid
4593	Christoph Walker	Humanoid
4594	Angela Curthas	Humanoid
4595	Baltus Fowler	Humanoid
4596	James Van Brunt	Humanoid
4597	Samuel Van Brunt	Humanoid
4598	Brom Killian	Humanoid
4599	Sarah Killian	Humanoid
4600	Geoffrey Hartwell	Humanoid
4601	Francis Eliot	Humanoid
4602	Benijah Fenner	Humanoid
4603	Nicholas Atwood	Humanoid
4604	Abigail Sawyer	Humanoid
4605	Basil Frye	Humanoid
4606	Aelthalyste	Undead
4607	Father Lankester	Humanoid
4608	Father Lazarus	Humanoid
4609	Doctor Marsh	Humanoid
4610	Algernon	Undead
4611	Doctor Herbert Halsey	Humanoid
4612	Boyle	Undead
4613	Christopher Drakul	Humanoid
4614	Martha Alliestar	Humanoid
4615	Katrina Alliestar	Humanoid
4616	Lavinia Crowe	Humanoid
4617	Thaddeus Webb	Humanoid
4618	Martek the Exiled	Humanoid
4619	Geltharis	Demon
4620	Fobeed	Humanoid
4621	Rebald Yorglun	Humanoid
4623	Quilguard Champion	Humanoid
4624	Booty Bay Bruiser	Humanoid
4625	Death's Head Ward Keeper	Humanoid
4626	CHOW Guard	Humanoid
4627	Arugal's Voidwalker	Demon
4629	Trackmaster Zherin	Humanoid
4630	Pozzik	Humanoid
4631	Wharfmaster Lozgil	Humanoid
4632	Kolkar Centaur	Humanoid
4633	Kolkar Scout	Humanoid
4634	Kolkar Mauler	Humanoid
4635	Kolkar Windchaser	Humanoid
4636	Kolkar Battle Lord	Humanoid
4637	Kolkar Destroyer	Humanoid
4638	Magram Scout	Humanoid
4639	Magram Outrunner	Humanoid
4640	Magram Wrangler	Humanoid
4641	Magram Windchaser	Humanoid
4642	Magram Stormer	Humanoid
4643	Magram Pack Runner	Humanoid
4644	Magram Marauder	Humanoid
4645	Magram Mauler	Humanoid
4646	Gelkis Outrunner	Humanoid
4647	Gelkis Scout	Humanoid
4648	Gelkis Stamper	Humanoid
4649	Gelkis Windchaser	Humanoid
4651	Gelkis Earthcaller	Humanoid
4652	Gelkis Mauler	Humanoid
4653	Gelkis Marauder	Humanoid
4654	Maraudine Scout	Humanoid
4655	Maraudine Wrangler	Humanoid
4656	Maraudine Mauler	Humanoid
4657	Maraudine Windchaser	Humanoid
4658	Maraudine Stormer	Humanoid
4659	Maraudine Marauder	Humanoid
4660	Maraudine Bonepaw	Beast
4661	Gelkis Rumbler	Elemental
4662	Magram Bonepaw	Beast
4663	Burning Blade Augur	Humanoid
4664	Burning Blade Reaver	Humanoid
4665	Burning Blade Adept	Humanoid
4666	Burning Blade Felsworn	Humanoid
4667	Burning Blade Shadowmage	Humanoid
4668	Burning Blade Summoner	Humanoid
4669	Burning Blade Conjuror	Humanoid
4670	Hatefury Rogue	Demon
4671	Hatefury Trickster	Demon
4672	Hatefury Felsworn	Demon
4673	Hatefury Betrayer	Demon
4674	Hatefury Shadowstalker	Demon
4675	Hatefury Hellcaller	Demon
4676	Lesser Infernal	Demon
4677	Doomwarder	Demon
4678	Mana Eater	Demon
4679	Nether Maiden	Demon
4680	Doomwarder Captain	Demon
4681	Mage Hunter	Demon
4682	Nether Sister	Demon
4683	Doomwarder Lord	Demon
4684	Nether Sorceress	Demon
4685	Ley Hunter	Demon
4686	Deepstrider Giant	Giant
4687	Deepstrider Searcher	Giant
4688	Bonepaw Hyena	Beast
4689	Starving Bonepaw	Beast
4690	Rabid Bonepaw	Beast
4691	Murderous Bonepaw	Beast
4692	Dread Swoop	Beast
4693	Dread Flyer	Beast
4694	Dread Ripper	Beast
4695	Carrion Horror	Beast
4696	Scorpashi Snapper	Beast
4697	Scorpashi Lasher	Beast
4699	Scorpashi Venomlash	Beast
4700	Aged Kodo	Beast
4701	Dying Kodo	Beast
4702	Ancient Kodo	Beast
4703	Raging Kodo	Beast
4704	Maraudine Pack Runner	Humanoid
4705	Burning Blade Invoker	Humanoid
4706	Razzeric	Humanoid
4707	Zuzubee	Humanoid
4708	Shreev	Humanoid
4709	Zamek	Humanoid
4710	Riding Ram (Gray)	Beast
4711	Slitherblade Naga	Humanoid
4712	Slitherblade Sorceress	Humanoid
4713	Slitherblade Warrior	Humanoid
4714	Slitherblade Myrmidon	Humanoid
4715	Slitherblade Razortail	Humanoid
4716	Slitherblade Tidehunter	Humanoid
4717	Slitherblade Tide Priestess	Humanoid
4718	Slitherblade Oracle	Humanoid
4719	Slitherblade Sea Witch	Humanoid
4720	Rizzle Brassbolts	Humanoid
4721	Zangen Stonehoof	Humanoid
4722	Rau Cliffrunner	Humanoid
4723	Foreman Cozzle	Humanoid
4724	Sandstrider	Beast
4725	Crazed Sandstrider	Beast
4726	Raging Thunder Lizard	Beast
4727	Elder Thunder Lizard	Beast
4728	Gritjaw Basilisk	Beast
4729	Hulking Gritjaw Basilisk	Beast
4730	Lelanai	Humanoid
4731	Zachariah Post	Humanoid
4732	Randal Hunter	Humanoid
4752	Kildar	Humanoid
4753	Jartsam	Humanoid
4772	Ultham Ironhorn	Humanoid
4773	Velma Warnam	Humanoid
4775	Felicia Doan	Humanoid
4777	Riding Ram (White)	Beast
4778	Riding Ram (Blue)	Beast
4779	Riding Ram (Brown)	Beast
4780	Riding Ram (Black)	Beast
4781	Snufflenose Gopher	Beast
4782	Truk Wildbeard	Humanoid
4783	Dawnwatcher Selgorm	Humanoid
4784	Argent Guard Manados	Humanoid
4785	Illusionary Nightmare	Not specified
4786	Dawnwatcher Shaedlass	Humanoid
4787	Argent Guard Thaelrid	Humanoid
4788	Fallenroot Satyr	Demon
4789	Fallenroot Rogue	Demon
4791	Nazeer Bloodpike	Humanoid
4792	"Swamp Eye" Jarl	Humanoid
4794	Morgan Stern	Humanoid
4795	Force of Nature	Not specified
4798	Fallenroot Shadowstalker	Demon
4799	Fallenroot Hellcaller	Demon
4802	Blackfathom Tide Priestess	Humanoid
4803	Blackfathom Oracle	Humanoid
4805	Blackfathom Sea Witch	Humanoid
4807	Blackfathom Myrmidon	Humanoid
4809	Twilight Acolyte	Humanoid
4810	Twilight Reaver	Humanoid
4811	Twilight Aquamancer	Humanoid
4812	Twilight Loreseeker	Humanoid
4813	Twilight Shadowmage	Humanoid
4814	Twilight Elementalist	Humanoid
4815	Murkshallow Snapclaw	Humanoid
4816	Murkshallow Shellhide	Humanoid
4818	Blindlight Murloc	Humanoid
4819	Blindlight Muckdweller	Humanoid
4820	Blindlight Oracle	Humanoid
4821	Skittering Crustacean	Beast
4822	Snapping Crustacean	Beast
4823	Barbed Crustacean	Beast
4824	Aku'mai Fisher	Beast
4825	Aku'mai Snapjaw	Beast
4827	Deep Pool Threshfin	Beast
4829	Aku'mai	Not specified
4830	Old Serra'kis	Beast
4831	Lady Sarevess	Humanoid
4832	Twilight Lord Kelris	Humanoid
4834	Theramore Infiltrator	Humanoid
4841	Deadmire	Beast
4842	Earthcaller Halmgar	Humanoid
4844	Shadowforge Surveyor	Humanoid
4845	Shadowforge Ruffian	Humanoid
4846	Shadowforge Digger	Humanoid
4847	Shadowforge Relic Hunter	Humanoid
4848	Shadowforge Darkcaster	Humanoid
4849	Shadowforge Archaeologist	Humanoid
4850	Stonevault Cave Lurker	Humanoid
4851	Stonevault Rockchewer	Humanoid
4852	Stonevault Oracle	Humanoid
4853	Stonevault Geomancer	Humanoid
4854	Grimlok	Humanoid
4855	Stonevault Brawler	Humanoid
4856	Stonevault Cave Hunter	Humanoid
4857	Stone Keeper	Elemental
4860	Stone Steward	Elemental
4861	Shrike Bat	Beast
4862	Rabid Shrike Bat	Beast
4863	Jadespine Basilisk	Beast
4872	Obsidian Golem	Mechanical
4875	Turhaw	Humanoid
4876	Jawn Highmesa	Humanoid
4877	Jandia	Humanoid
4878	Montarr	Humanoid
4879	Ogg'marr	Humanoid
4880	"Stinky" Ignatz	Humanoid
4881	Varng	Humanoid
4882	[UNUSED] Om'kan	Humanoid
4883	Krak	Humanoid
4884	Zulrg	Humanoid
4885	Gregor MacVince	Humanoid
4886	Hans Weston	Humanoid
4887	Ghamoo-ra	Beast
4888	Marie Holdston	Humanoid
4889	Torq Ironblast	Humanoid
4890	Piter Verance	Humanoid
4891	Dwane Wertle	Humanoid
4892	Jensen Farran	Humanoid
4893	Bartender Lillian	Humanoid
4894	Craig Nollward	Humanoid
4895	Smiling Jim	Humanoid
4896	Charity Mipsy	Humanoid
4897	Helenia Olden	Humanoid
4898	Brant Jasperbloom	Humanoid
4899	Uma Bartulm	Humanoid
4900	Alchemist Narett	Humanoid
4901	Sara Pierce	Humanoid
4902	Mikal Pierce	Humanoid
4921	Guard Byron	Humanoid
4922	Guard Edward	Humanoid
4923	Guard Jarad	Humanoid
4924	Combat Master Criton	Humanoid
4926	Krog	Humanoid
4941	Caz Twosprocket	Humanoid
4942	Test Petition Giver	Humanoid
4943	Mosarn	Humanoid
4944	Captain Garran Vimes	Humanoid
4945	Goblin Drag Car	Mechanical
4946	Gnome Drag Car	Mechanical
4947	Theramore Lieutenant	Humanoid
4948	Adjutant Tesoran	Humanoid
4949	Thrall	Humanoid
4950	Spot	Beast
4951	Theramore Practicing Guard	Humanoid
4952	Theramore Combat Dummy	Mechanical
4953	Moccasin	Critter
4954	Uttnar	Humanoid
4955	Theramore Archery Target 1	Mechanical
4957	Theramore Combat Dummy 4	Mechanical
4958	Haunting Spirit	Undead
4959	Jorgen	Humanoid
4960	Bishop DeLavey	Humanoid
4961	Dashel Stonefist	Humanoid
4962	Tapoke "Slim" Jahn	Humanoid
4963	Mikhail	Humanoid
4964	Commander Samaul	Humanoid
4965	Pained	Humanoid
4966	Private Hendel	Humanoid
4967	Archmage Tervosh	Humanoid
4968	Lady Jaina Proudmoore	Humanoid
4969	Old Town Thug	Humanoid
4970	Defias Agent	Humanoid
4971	Slim's Friend	Humanoid
4972	Kagoro	Humanoid
4973	Guard Lasiter	Humanoid
4974	Aldwin Laughlin	Humanoid
4975	Theramore Archery Target 2	Mechanical
4976	Elise Laughlin	Humanoid
4977	Murkshallow Softshell	Humanoid
4978	Aku'mai Servant	Elemental
4979	Theramore Guard	Humanoid
4980	Paval Reethe	Humanoid
4981	Ben Trias	Humanoid
4982	Thomas	Humanoid
4983	Ogron	Humanoid
4984	Argos Nightwhisper	Humanoid
4985	World Druid Trainer	Humanoid
4986	World Hunter Trainer	Humanoid
4987	World Mage Trainer	Humanoid
4988	World Paladin Trainer	Humanoid
4989	World Priest Trainer	Humanoid
4990	World Rogue Trainer	Humanoid
4991	World Shaman Trainer	Humanoid
4992	World Warrior Trainer	Humanoid
4993	World Warlock Trainer	Humanoid
4994	World Wolf Trainer	Humanoid
4995	Stockade Guard	Humanoid
4996	Injured Stockade Guard	Humanoid
4997	World Fishing Trainer	Humanoid
4998	World Herbalism Trainer	Humanoid
4999	World Mining Trainer	Humanoid
5000	World Hunter Beast Trainer	Humanoid
5001	World Bird Trainer	Humanoid
5002	World Boar Trainer	Humanoid
5003	World Cat Trainer	Humanoid
5004	World Crawler Trainer	Humanoid
5005	World Crocodile Trainer	Humanoid
5006	World Demon Trainer	Humanoid
5007	World Felhunter Trainer	Humanoid
5008	World Gorilla Trainer	Humanoid
5009	World Horse Trainer	Humanoid
5010	World Imp Trainer	Humanoid
5011	World Raptor Trainer	Humanoid
5012	World Scorpid Trainer	Humanoid
5013	World Spider Trainer	Humanoid
5014	World Succubus Trainer	Humanoid
5015	World Tallstrider Trainer	Humanoid
5016	World Voidwalker Trainer	Humanoid
5017	World Turtle Trainer	Humanoid
5018	World Portal: Darnassus Trainer	Humanoid
5019	World Portal: Ironforge Trainer	Humanoid
5020	World Portal: Orgrimmar Trainer	Humanoid
5021	World Portal: Stormwind Trainer	Humanoid
5022	World Portal: Thunder Bluff Trainer	Humanoid
5023	World Portal: Undercity Trainer	Humanoid
5024	World First Aid Trainer	Humanoid
5026	World Horse Riding Trainer	Humanoid
5027	World Lockpicking Trainer	Humanoid
5028	World Ram Riding Trainer	Humanoid
5029	World Survival Trainer	Humanoid
5030	World Tiger Riding Trainer	Humanoid
5031	World Wolf Riding Trainer	Humanoid
5032	World Alchemy Trainer	Humanoid
5033	World Blacksmith Trainer	Humanoid
5034	World Brewing Trainer	Humanoid
5035	World Cartography Trainer	Humanoid
5036	World Cooking Trainer	Humanoid
5037	World Engineering Trainer	Humanoid
5038	World Enchanting Trainer	Humanoid
5039	World Tracking Trainer	Humanoid
5040	World Leatherworking Trainer	Humanoid
5041	World Tailoring Trainer	Humanoid
5042	Nurse Lillian	Humanoid
5043	Defias Rioter	Humanoid
5044	Theramore Skirmisher	Humanoid
5045	Private Hallan	Humanoid
5046	Lieutenant Caldwell	Humanoid
5047	Ellaercia	Humanoid
5048	Deviate Adder	Beast
5049	Lyesa Steelbrow	Humanoid
5050	[UNUSED] Rallus	Humanoid
5051	[UNUSED] Frewa	Humanoid
5052	Edward Remington	Humanoid
5053	Deviate Crocolisk	Beast
5054	Krumn	Humanoid
5055	Deviate Lasher	Not specified
5056	Deviate Dreadfang	Beast
5057	Theramore Deserter	Humanoid
5058	Wolfguard Worg	Beast
5059	Galthogran the Callous	Humanoid
5060	World Banker	Humanoid
5061	World Guild Tabbard Vendor	Humanoid
5062	World Reagent Vendor	Humanoid
5063	Pat's Test Kobold	Humanoid
5064	World Trade Supplies	Humanoid
5081	Connor Rivers	Humanoid
5082	Vincent Hyal	Humanoid
5083	Clerk Lendry	Humanoid
5084	Ironforge Zinn	Humanoid
5085	Sentry Point Guard	Humanoid
5086	Sentry Point Captain	Humanoid
5087	Do'gol	Humanoid
5088	Falgran Hastil	Humanoid
5089	Balos Jacken	Humanoid
5090	Combat Master Szigeti	Humanoid
5091	Guard Kahil	Humanoid
5092	Guard Lana	Humanoid
5093	Guard Narrisha	Humanoid
5094	Guard Tark	Humanoid
5095	Captain Andrews	Humanoid
5096	Captain Thomas	Humanoid
5097	Lupine Delusion	Undead
5098	[UNUSED] Guffren Boulderbeard	Humanoid
5099	Soleil Stonemantle	Humanoid
5100	Fillius Fizzlespinner	Humanoid
5101	Bryllia Ironbrand	Humanoid
5102	Dolman Steelfury	Humanoid
5103	Grenil Steelfury	Humanoid
5104	Laene Thundershot	Humanoid
5105	Gilbin	Humanoid
5106	Bromiir Ormsen	Humanoid
5107	Mangorn Flinthammer	Humanoid
5108	Raena Flinthammer	Humanoid
5109	Myra Tyrngaarde	Humanoid
5110	Barim Jurgenstaad	Humanoid
5111	Innkeeper Firebrew	Humanoid
5112	Gwenna Firebrew	Humanoid
5113	Kelv Sternhammer	Humanoid
5114	Bilban Tosslespanner	Humanoid
5115	Daera Brightspear	Humanoid
5116	Olmin Burningbeard	Humanoid
5117	Regnus Thundergranite	Humanoid
5118	Brogun Stoneshield	Humanoid
5119	Hegnar Swiftaxe	Humanoid
5120	Brenwyn Wintersteel	Humanoid
5121	Kelomir Ironhand	Humanoid
5122	Skolmin Goldfury	Humanoid
5123	Bretta Goldfury	Humanoid
5124	Sognar Cliffbeard	Humanoid
5125	Dolkin Craghelm	Humanoid
5126	Olthran Craghelm	Humanoid
5127	Fimble Finespindle	Humanoid
5128	Bombus Finespindle	Humanoid
5129	Lissyphus Finespindle	Humanoid
5130	Jondor Steelbrow	Humanoid
5131	[UNUSED] Kiren Tyrngaarde	Humanoid
5132	Pithwick	Humanoid
5133	Harick Boulderdrum	Humanoid
5134	Jonivera Farmountain	Humanoid
5135	Svalbrad Farmountain	Humanoid
5137	Reyna Stonebranch	Humanoid
5138	Gwina Stonebranch	Humanoid
5139	Kurdrum Barleybeard	Humanoid
5140	Edris Barleybeard	Humanoid
5141	Theodrus Frostbeard	Humanoid
5142	Braenna Flintcrag	Humanoid
5143	Toldren Deepiron	Humanoid
5144	Bink	Humanoid
5145	Juli Stormkettle	Humanoid
5146	Nittlebur Sparkfizzle	Humanoid
5147	Valgar Highforge	Humanoid
5148	Beldruk Doombrow	Humanoid
5149	Brandur Ironhammer	Humanoid
5150	Nissa Firestone	Humanoid
5151	Ginny Longberry	Humanoid
5152	Bingus	Humanoid
5153	Jormund Stonebrow	Humanoid
5154	Poranna Snowbraid	Humanoid
5155	Ingrys Stonebrow	Humanoid
5156	Maeva Snowbraid	Humanoid
5157	Gimble Thistlefuzz	Humanoid
5158	Tilli Thistlefuzz	Humanoid
5159	Daryl Riknussun	Humanoid
5160	Emrul Riknussun	Humanoid
5161	Grimnur Stonebrand	Humanoid
5162	Tansy Puddlefizz	Humanoid
5163	Burbik Gearspanner	Humanoid
5164	Grumnus Steelshaper	Humanoid
5165	Hulfdan Blackbeard	Humanoid
5166	Ormyr Flinteye	Humanoid
5167	Fenthwick	Humanoid
5169	Tynnus Venomsprout	Humanoid
5170	Hjoldir Stoneblade	Humanoid
5171	Thistleheart	Humanoid
5172	Briarthorn	Humanoid
5173	Alexander Calder	Humanoid
5174	Springspindle Fizzlegear	Humanoid
5175	Gearcutter Cogspinner	Humanoid
5177	Tally Berryfizz	Humanoid
5178	Soolie Berryfizz	Humanoid
5184	Theramore Sentry	Humanoid
5185	Hammerhead Shark	Beast
5186	Basking Shark	Beast
5187	Southsea Cannon	Mechanical
5188	Garyl	Humanoid
5189	Thrumn	Humanoid
5190	Merill Pleasance	Humanoid
5191	Shalumon	Humanoid
5192	[UNUSED] Nils Stonebrow	Humanoid
5193	Rebecca Laughlin	Humanoid
5194	Black Riding Wolf	Beast
5195	Brown Riding Wolf	Beast
5196	Gray Riding Wolf	Beast
5197	Red Riding Wolf	Beast
5198	Arctic Riding Wolf	Beast
5199	Medic Tamberlyn	Humanoid
5200	Medic Helaina	Humanoid
5201	Pat's Test Human	Humanoid
5202	Archery Target	Mechanical
5204	Apothecary Zinge	Humanoid
5224	Murk Slitherer	Beast
5225	Murk Spitter	Beast
5226	Murk Worm	Beast
5228	Saturated Ooze	Not specified
5229	Gordunni Ogre	Humanoid
5231	Gordunni Enforcer	Humanoid
5232	Gordunni Brute	Humanoid
5234	Gordunni Mauler	Humanoid
5235	Fungal Ooze	Not specified
5236	Gordunni Shaman	Humanoid
5237	Gordunni Ogre Mage	Humanoid
5238	Gordunni Battlemaster	Humanoid
5239	Gordunni Mage-Lord	Humanoid
5240	Gordunni Warlock	Humanoid
5241	Gordunni Warlord	Humanoid
5243	Cursed Atal'ai	Humanoid
5244	Zukk'ash Stinger	Not specified
5245	Zukk'ash Wasp	Not specified
5246	Zukk'ash Worker	Not specified
5247	Zukk'ash Tunneler	Not specified
5249	Woodpaw Mongrel	Humanoid
5251	Woodpaw Trapper	Humanoid
5253	Woodpaw Brute	Humanoid
5254	Woodpaw Mystic	Humanoid
5255	Woodpaw Reaver	Humanoid
5256	Atal'ai Warrior	Humanoid
5258	Woodpaw Alpha	Humanoid
5259	Atal'ai Witch Doctor	Humanoid
5260	Groddoc Ape	Beast
5261	Enthralled Atal'ai	Humanoid
5262	Groddoc Thunderer	Beast
5263	Mummified Atal'ai	Undead
5264	Groddoc Chestpounder	Beast
5267	Unliving Atal'ai	Undead
5268	Ironfur Bear	Beast
5269	Atal'ai Priest	Humanoid
5270	Atal'ai Corpse Eater	Undead
5271	Atal'ai Deathwalker	Undead
5272	Grizzled Ironfur Bear	Beast
5273	Atal'ai High Priest	Humanoid
5274	Ironfur Patriarch	Beast
5276	Sprite Dragon	Dragonkin
5277	Nightmare Scalebane	Dragonkin
5278	Sprite Darter	Dragonkin
5280	Nightmare Wyrmkin	Dragonkin
5283	Nightmare Wanderer	Dragonkin
5286	Longtooth Runner	Beast
5287	Longtooth Howler	Beast
5288	Rabid Longtooth	Beast
5291	Hakkari Frostwing	Beast
5292	Feral Scar Yeti	Humanoid
5293	Hulking Feral Scar	Humanoid
5295	Enraged Feral Scar	Humanoid
5296	Rage Scar Yeti	Humanoid
5297	Elder Rage Scar	Humanoid
5299	Ferocious Rage Scar	Humanoid
5300	Frayfeather Hippogryph	Beast
5304	Frayfeather Stagwing	Beast
5305	Frayfeather Skystormer	Beast
5306	Frayfeather Patriarch	Beast
5307	Vale Screecher	Beast
5308	Rogue Vale Screecher	Beast
5312	Lethlas	Dragonkin
5314	Phantim	Dragonkin
5315	Jademir Dragonspawn	Dragonkin
5317	Jademir Oracle	Dragonkin
5319	Jademir Tree Warder	Dragonkin
5320	Jademir Boughguard	Dragonkin
5326	Coast Crawl Clacker	Humanoid
5327	Coast Crawl Snapclaw	Humanoid
5328	Coast Crawl Deepseer	Humanoid
5331	Hatecrest Warrior	Humanoid
5332	Hatecrest Wave Rider	Humanoid
5333	Hatecrest Serpent Guard	Humanoid
5334	Hatecrest Myrmidon	Humanoid
5335	Hatecrest Screamer	Humanoid
5336	Hatecrest Sorceress	Humanoid
5337	Hatecrest Siren	Humanoid
5343	Lady Szallah	Humanoid
5345	Diamond Head	Humanoid
5346	Bloodroar the Stalker	Humanoid
5347	Antilus the Soarer	Beast
5348	Dreamwatcher Forktongue	Dragonkin
5349	Arash-ethis	Beast
5350	Qirot	Not specified
5352	Old Grizzlegut	Beast
5353	Itharius	Humanoid
5354	Gnarl Leafbrother	Elemental
5355	Blink (Reuse)	Dragonkin
5356	Snarler	Beast
5357	Land Walker	Giant
5358	Cliff Giant	Giant
5359	Shore Strider	Giant
5360	Deep Strider	Giant
5361	Wave Strider	Giant
5362	Northspring Harpy	Humanoid
5363	Northspring Roguefeather	Humanoid
5364	Northspring Slayer	Humanoid
5366	Northspring Windcaller	Humanoid
5367	Scillia Daggerquil	Humanoid
5384	Brohann Caskbelly	Humanoid
5385	Watcher Mahar Ba	Humanoid
5386	Acolyte Dellis	Humanoid
5387	High Explorer Magellas	Humanoid
5388	Ingo Woolybush	Humanoid
5389	Prospector Gunstan	Humanoid
5390	Sage Palerunner	Humanoid
5391	Galen Goodward	Humanoid
5392	Yarr Hammerstone	Humanoid
5393	Quartermaster Lungertz	Humanoid
5394	Neeka Bloodscar	Humanoid
5395	Felgur Twocuts	Humanoid
5396	Captain Pentigast	Humanoid
5397	Uthek the Wise	Humanoid
5398	Warug	Humanoid
5399	Veyzhak the Cannibal	Humanoid
5400	Zekkis	Undead
5401	Kazkaz the Unholy	Humanoid
5402	Khan Hratha	Humanoid
5403	White Stallion	Beast
5404	Black Stallion	Beast
5405	Pinto	Beast
5406	Palomino	Beast
5407	Nightmare	Demon
5409	Harvester Swarm	Beast
5411	Krinkle Goodsteel	Humanoid
5412	Gurda Wildmane	Humanoid
5413	Furen Longbeard	Humanoid
5414	Apothecary Faustin	Humanoid
5415	Centaur Outrunner	Humanoid
5416	Infiltrator Marksen	Humanoid
5418	Deathstalker Zraedus	Humanoid
5419	Glasshide Basilisk	Beast
5420	Glasshide Gazer	Beast
5421	Glasshide Petrifier	Beast
5422	Scorpid Hunter	Beast
5423	Scorpid Tail Lasher	Beast
5424	Scorpid Dunestalker	Beast
5425	Starving Blisterpaw	Beast
5426	Blisterpaw Hyena	Beast
5427	Rabid Blisterpaw	Beast
5428	Roc	Beast
5429	Fire Roc	Beast
5430	Searing Roc	Beast
5431	Surf Glider	Beast
5432	Giant Surf Glider	Beast
5433	Tamed Bear	Beast
5434	Coral Shark	Beast
5435	Sand Shark	Beast
5436	Tamed Bird	Beast
5437	Tamed Boar	Beast
5438	Tamed Cat	Beast
5439	Tamed Crawler	Beast
5440	Tamed Crocolisk	Beast
5441	Hazzali Wasp	Not specified
5442	Tamed Gorilla	Beast
5443	Tamed Zhevra	Beast
5444	Tamed Raptor	Beast
5445	Tamed Scorpid	Beast
5446	Tamed Spider	Beast
5447	Tamed Tallstrider	Beast
5448	Tamed Turtle	Beast
5449	Tamed Wolf	Beast
5450	Hazzali Stinger	Not specified
5451	Hazzali Swarmer	Not specified
5452	Hazzali Worker	Not specified
5453	Hazzali Tunneler	Not specified
5454	Hazzali Sandreaver	Not specified
5455	Centipaar Wasp	Not specified
5456	Centipaar Stinger	Not specified
5457	Centipaar Swarmer	Not specified
5458	Centipaar Worker	Not specified
5459	Centipaar Tunneler	Not specified
5460	Centipaar Sandreaver	Not specified
5461	Sea Elemental	Elemental
5462	Sea Spray	Elemental
5464	Watchmaster Sorigal	Humanoid
5465	Land Rager	Elemental
5466	Coast Strider	Giant
5467	Deep Dweller	Giant
5468	Wandering Dune Smasher	Giant
5469	Dune Smasher	Giant
5470	Raging Dune Smasher	Giant
5471	Dunemaul Ogre	Humanoid
5472	Dunemaul Enforcer	Humanoid
5473	Dunemaul Ogre Mage	Humanoid
5474	Dunemaul Brute	Humanoid
5475	Dunemaul Warlock	Humanoid
5476	Watcher Biggs	Humanoid
5477	Noboru the Cudgel	Humanoid
5479	Wu Shen	Humanoid
5480	Ilsa Corbin	Humanoid
5481	Thistleshrub Dew Collector	Elemental
5482	Stephen Ryback	Humanoid
5483	Erika Tate	Humanoid
5484	Brother Benjamin	Humanoid
5485	Thistleshrub Rootshaper	Elemental
5489	Brother Joshua	Humanoid
5490	Gnarled Thistleshrub	Elemental
5491	Arthur the Faithful	Humanoid
5492	Katherine the Pure	Humanoid
5493	Arnold Leland	Humanoid
5494	Catherine Leland	Humanoid
5495	Ursula Deline	Humanoid
5496	Sandahl	Humanoid
5497	Jennea Cannon	Humanoid
5498	Elsharin	Humanoid
5499	Lilyssia Nightbreeze	Humanoid
5500	Tel'Athir	Humanoid
5501	Kaerbrus	Humanoid
5502	Shylamiir	Humanoid
5503	Eldraeith	Humanoid
5504	Sheldras Moontree	Humanoid
5505	Theridran	Humanoid
5506	Maldryn	Humanoid
5507	Celmoridan	Humanoid
5508	Strumner Flintheel	Humanoid
5509	Kathrum Axehand	Humanoid
5510	Thulman Flintcrag	Humanoid
5511	Therum Deepforge	Humanoid
5512	Kaita Deepforge	Humanoid
5513	Gelman Stonehand	Humanoid
5514	Brooke Stonebraid	Humanoid
5515	Einris Brightspear	Humanoid
5516	Ulfir Ironbeard	Humanoid
5517	Thorfin Stoneshield	Humanoid
5518	Lilliam Sparkspindle	Humanoid
5519	Billibub Cogspinner	Humanoid
5520	Spackle Thornberry	Humanoid
5521	Glenrunner	Beast
5522	Ironclaw	Beast
5523	War Party Kodo	Beast
5524	Caravan Watcher	Humanoid
5525	Caravan Packhorse	Beast
5526	Caravan Merchant	Humanoid
5542	Stormwind Traveling Merchant	Humanoid
5543	Clarice Foster	Humanoid
5544	[UNUSED] Yuriv Adhem	Humanoid
5546	Grunt Zuul	Humanoid
5547	Grunt Tharlak	Humanoid
5548	[PH] Mine Boss	Humanoid
5549	[PH] Mine Guard	Humanoid
5550	[PH] PVP Peasent	Humanoid
5551	[PH] Caravan Guard	Humanoid
5552	[PH] PVP Peon	Humanoid
5553	[PH] Caravan Scout	Humanoid
5554	[PH] PVP Wildlife	Beast
5555	[PH] Ogre Caravan Packhorse	Beast
5556	[PH] Alliance Commander	Humanoid
5557	[PH] Horde Commander	Humanoid
5558	[PH] Alliance Guard	Humanoid
5559	[PH] Horde Guard	Humanoid
5560	[PH] Alliance Raider	Humanoid
5561	[PH] Horde Raider	Humanoid
5562	[PH] Alliance Archer	Humanoid
5563	[PH] Horde Archer	Humanoid
5564	Simon Tanner	Humanoid
5565	Jillian Tanner	Humanoid
5566	Tannysa	Humanoid
5567	Sellandus	Humanoid
5568	Captured Leper Gnome	Humanoid
5569	Fizzlebang Booms	Humanoid
5570	Bruuk Barleybeard	Humanoid
5587	[PH] Alliance Mine Boss	Humanoid
5588	[PH] Alliance Mine Guard	Humanoid
5589	[PH] Horde Mine Boss	Humanoid
5590	[PH] Horde Mine Guard	Humanoid
5591	Dar	Humanoid
5592	Tok'Kar	Humanoid
5593	Katar	Humanoid
5594	Alchemist Pestlezugg	Humanoid
5595	Ironforge Guard	Humanoid
5596	Twain Test Prop	Beast
5597	Grunt Komak	Humanoid
5598	Atal'ai Exile	Humanoid
5599	Kon Yelloweyes	Humanoid
5600	Khan Dez'hepah	Humanoid
5601	Khan Jehn	Humanoid
5602	Khan Shaka	Humanoid
5603	Grunt Mojka	Humanoid
5604	[UNUSED] [PH] Orcish Barfly	Humanoid
5605	Tisa Martine	Humanoid
5606	Goma	Humanoid
5607	Roger	Humanoid
5608	Jamin	Humanoid
5609	Zazo	Humanoid
5610	Kozish	Humanoid
5611	Barkeep Morag	Humanoid
5612	Gimrizz Shadowcog	Humanoid
5613	Doyo'da	Humanoid
5614	Sarok	Humanoid
5615	Wastewander Rogue	Humanoid
5616	Wastewander Thief	Humanoid
5617	Wastewander Shadow Mage	Humanoid
5618	Wastewander Bandit	Humanoid
5620	Bartender Wental	Humanoid
5621	Timmy	Undead
5622	Ongeku	Humanoid
5623	Wastewander Assassin	Humanoid
5624	Undercity Guardian	Undead
5625	Theramore Transport	Mechanical
5626	Joey	Undead
5627	Johnny	Undead
5628	Lieutenant Beech	Humanoid
5629	Theramore Commando	Humanoid
5630	Theramore Mage	Humanoid
5631	Theramore Medic	Humanoid
5632	Theramore Incursion Master Control Program	Not specified
5633	Lieutenant Baxter	Humanoid
5634	Rhapsody Shindigger	Humanoid
5635	Falstad Wildhammer	Humanoid
5636	Gryphon Master Talonaxe	Humanoid
5637	Roetten Stonehammer	Humanoid
5638	Kreldig Ungor	Humanoid
5639	Craven Drok	Humanoid
5640	Keldran	Humanoid
5641	Takata Steelblade	Humanoid
5642	Vahlarriel Demonslayer	Humanoid
5643	Tyranis Malem	Humanoid
5644	Dalinda Malem	Humanoid
5645	Sandfury Hideskinner	Humanoid
5646	Sandfury Axe Thrower	Humanoid
5647	Sandfury Firecaller	Humanoid
5648	Sandfury Shadowcaster	Humanoid
5649	Sandfury Blood Drinker	Humanoid
5650	Sandfury Witch Doctor	Humanoid
5651	Patrick Garrett	Humanoid
5652	Practice Dummy	Mechanical
5653	Tyler	Humanoid
5654	Edward	Humanoid
5655	Robert Gossom	Humanoid
5656	Richard Van Brunt	Humanoid
5657	Marla Fowler	Humanoid
5658	Chloe Curthas	Humanoid
5659	Andrew Hartwell	Humanoid
5660	Riley Walker	Humanoid
5661	Brother Malach	Humanoid
5662	Sergeant Houser	Humanoid
5663	Travist Bosk	Humanoid
5664	Eldin Partridge	Humanoid
5665	Alyssa Blaye	Humanoid
5666	Gunther's Visage	Humanoid
5667	Venya Marthand	Humanoid
5668	Mattie Alred	Humanoid
5669	Helena Atwood	Humanoid
5670	Edrick Killian	Humanoid
5671	[UNUSED] Lawrence Sawyer	Humanoid
5672	[UNUSED] Charles Brewton	Humanoid
5674	Practice Target	Mechanical
5675	Carendin Halgar	Humanoid
5676	Summoned Voidwalker	Demon
5677	Summoned Succubus	Demon
5678	[UNUSED] Deathstalker Vincent DEBUG	Humanoid
5679	Lysta Bancroft	Humanoid
5680	Male Human Captive	Humanoid
5681	Female Human Captive	Humanoid
5682	Dalin Forgewright	Humanoid
5683	Corma Villard	Humanoid
5685	Captive Ghoul	Undead
5686	Captive Zombie	Undead
5687	Captive Abomination	Undead
5688	Innkeeper Renee	Humanoid
5689	Steed	Critter
5690	Clyde Kellen	Humanoid
5691	Dalin Forgewright Projection	Humanoid
5692	Corma Villard Projection	Humanoid
5693	Godrick Farsan	Humanoid
5694	High Sorcerer Andromath	Humanoid
5695	Vance Undergloom	Humanoid
5696	Gerard Abernathy	Humanoid
5697	Theresa	Humanoid
5698	Joanna Whitehall	Humanoid
5699	Leona Tharpe	Humanoid
5700	Samantha Shackleton	Humanoid
5701	Selina Pickman	Humanoid
5702	Jezelle Pruitt	Humanoid
5703	Winifred Kerwin	Humanoid
5704	Adrian Bartlett	Humanoid
5705	Victor Bartholomew	Humanoid
5706	Davitt Hickson	Humanoid
5707	Reginald Grimsford	Humanoid
5708	Spawn of Hakkar	Beast
5709	Shade of Eranikus	Dragonkin
5710	Jammal'an the Prophet	Humanoid
5711	Ogom the Wretched	Undead
5712	Zolo	Undead
5713	Gasher	Undead
5714	Loro	Undead
5715	Hukku	Undead
5716	Zul'Lor	Undead
5717	Mijan	Undead
5718	Rothos	Dragonkin
5719	Morphaz	Dragonkin
5720	Weaver	Dragonkin
5721	Dreamscythe	Dragonkin
5722	Hazzas	Dragonkin
5723	Warug's Target Dummy	Mechanical
5724	Ageron Kargal	Humanoid
5725	Deathguard Lundmark	Humanoid
5726	Jezelle's Felhunter	Demon
5727	Jezelle's Felsteed	Demon
5728	Jezelle's Succubus	Demon
5729	Jezelle's Voidwalker	Demon
5730	Jezelle's Imp	Demon
5731	Apothecary Vallia	Humanoid
5732	Apothecary Katrina	Humanoid
5733	Apothecary Lycanus	Humanoid
5734	Apothecary Keever	Humanoid
5735	Caged Human Female	Humanoid
5736	Caged Human Male	Humanoid
5737	Caged Dwarf Female	Humanoid
5738	Caged Dwarf Male	Humanoid
5739	Caged Squirrel	Critter
5740	Caged Chicken	Critter
5741	Caged Rabbit	Critter
5742	Caged Toad	Critter
5743	Caged Sheep	Critter
5744	Cedric Stumpel	Humanoid
5745	Lazlow Ashby	Humanoid
5746	Appolonia Kimble	Humanoid
5747	Hepzibah Sedgewick	Humanoid
5748	Killian Sanatha	Humanoid
5749	Kayla Smithe	Humanoid
5750	Gina Lang	Humanoid
5752	Corporal Melkins	Humanoid
5753	Martha Strain	Humanoid
5754	Zane Bradford	Humanoid
5755	Deviate Viper	Beast
5756	Deviate Venomwing	Beast
5757	Lilly	Humanoid
5758	Leo Sarn	Humanoid
5759	Nurse Neela	Humanoid
5760	Lord Azrethoc	Demon
5761	Deviate Shambler	Elemental
5762	Deviate Moccasin	Beast
5763	Nightmare Ectoplasm	Not specified
5764	Guardian of Blizzard	Elemental
5765	Ruzan	Humanoid
5766	Savannah Cub	Beast
5767	Nalpak	Humanoid
5768	Ebru	Humanoid
5769	Arch Druid Hamuul Runetotem	Humanoid
5770	Nara Wildmane	Humanoid
5771	Jugkar Grim'rod	Humanoid
5772	Lord Azrethoc's Image	Demon
5773	Jugkar Grim'rod's Image	Humanoid
5774	Riding Wolf	Beast
5775	Verdan the Everliving	Elemental
5776	Evolving Ectoplasm (Red)	Not specified
5777	Evolving Ectoplasm (Green)	Not specified
5778	Evolving Ectoplasm (Black)	Not specified
5779	Summoned Viper	Humanoid
5780	Cloned Ectoplasm	Not specified
5781	Silithid Creeper Egg	Not specified
5782	Crildor	Humanoid
5783	Kalldan Felmoon	Humanoid
5784	Waldor	Humanoid
5785	Sister Hatelash	Humanoid
5786	Snagglespear	Humanoid
5787	Enforcer Emilgund	Humanoid
5788	Gelgann Direforge	Humanoid
5789	Serra Mountainhome	Humanoid
5790	Lizzle Sprysprocket	Humanoid
5791	Cobrahn Snake Form	Humanoid
5792	Drag Master Miglen	Humanoid
5793	Captain Armistice	Humanoid
5794	Thurmonde the Devout	Humanoid
5795	Grash Thunderbrew	Humanoid
5796	Ben	Beast
5797	Aean Swiftriver	Humanoid
5798	Thora Feathermoon	Humanoid
5799	Hannah Bladeleaf	Humanoid
5800	Marcus Bel	Humanoid
5801	[PH] Party Bot	Humanoid
5806	Treant Ally	Elemental
5807	The Rake	Beast
5808	Warlord Kolkanis	Humanoid
5809	Watch Commander Zalaphil	Humanoid
5810	Uzzek	Humanoid
5811	Kamari	Humanoid
5812	Tumi	Humanoid
5813	[UNUSED] Shikar	Humanoid
5814	Innkeeper Thulbek	Humanoid
5815	Kurgul	Humanoid
5816	Katis	Humanoid
5817	Shimra	Humanoid
5818	[UNUSED] Tren'Shan	Humanoid
5819	Mirelle Tremayne	Humanoid
5820	Gillian Moore	Humanoid
5821	Sheldon Von Croy	Humanoid
5822	Felweaver Scornn	Humanoid
5823	Death Flayer	Beast
5824	Captain Flat Tusk	Humanoid
5825	Corrupt Tyranis Malem	Demon
5826	Geolord Mottle	Humanoid
5827	Brontus	Beast
5828	Humar the Pridelord	Beast
5829	Snort the Heckler	Beast
5830	Sister Rathtalon	Humanoid
5831	Swiftmane	Beast
5832	Thunderstomp	Beast
5833	Margol the Rager	Beast
5834	Azzere the Skyblade	Beast
5835	Foreman Grills	Humanoid
5836	Engineer Whirleygig	Humanoid
5837	Stonearm	Humanoid
5838	Brokespear	Humanoid
5839	Dark Iron Geologist	Humanoid
5840	Dark Iron Steamsmith	Humanoid
5841	Rocklance	Humanoid
5842	Takk the Leaper	Beast
5843	Slave Worker	Humanoid
5844	Dark Iron Slaver	Humanoid
5846	Dark Iron Taskmaster	Humanoid
5847	Heggin Stonewhisker	Humanoid
5848	Malgin Barleybrew	Humanoid
5849	Digger Flameforge	Humanoid
5850	Blazing Elemental	Elemental
5851	Captain Gerogg Hammertoe	Humanoid
5852	Inferno Elemental	Elemental
5853	Tempered War Golem	Elemental
5854	Heavy War Golem	Elemental
5855	Magma Elemental	Elemental
5856	Glassweb Spider	Beast
5857	Searing Lava Spider	Beast
5858	Greater Lava Spider	Beast
5859	Hagg Taurenbane	Humanoid
5860	Twilight Dark Shaman	Humanoid
5861	Twilight Fire Guard	Humanoid
5862	Twilight Geomancer	Humanoid
5863	Geopriest Gukk'rok	Humanoid
5864	Swinegart Spearhide	Humanoid
5865	Dishu	Beast
5866	Equipment Squirrel	Critter
5867	Maximum Squirrel	Critter
5868	Evil Squirrel	Critter
5870	Krond	Humanoid
5871	Larhka	Humanoid
5872	Serpent Form	Beast
5873	Stoneskin Totem	Totem
5874	Strength of Earth Totem	Totem
5875	Gan'rul Bloodeye	Humanoid
5876	[UNUSED] Grumol	Humanoid
5877	[UNUSED] Yar'luk	Humanoid
5878	Thun'grim Firegaze	Humanoid
5879	Fire Nova Totem	Totem
5880	Un'Thuwa	Humanoid
5881	Cursed Sycamore	Elemental
5882	Pephredo	Humanoid
5883	Enyo	Humanoid
5884	Mai'ah	Humanoid
5885	Deino	Humanoid
5886	Gwyn Farrow	Humanoid
5887	Canaga Earthcaller	Humanoid
5888	Seer Ravenfeather	Humanoid
5889	Mesa Earth Spirit	Elemental
5890	Redrock Earth Spirit	Elemental
5891	Minor Manifestation of Earth	Elemental
5892	Searn Firewarder	Humanoid
5893	Minor Manifestation of Fire	Elemental
5894	Corrupt Minor Manifestation of Water	Elemental
5895	Minor Manifestation of Water	Elemental
5896	Fire Spirit	Elemental
5897	Corrupt Water Spirit	Elemental
5898	Air Spirit	Elemental
5899	Brine	Humanoid
5900	Telf Joolam	Humanoid
5901	Islen Waterseer	Humanoid
5902	Minor Manifestation of Air	Elemental
5903	Nyx Bloodrage	Humanoid
5904	[UNUSED] Hurll Kans	Humanoid
5905	Prate Cloudseer	Humanoid
5906	Xanis Flameweaver	Humanoid
5907	Kranal Fiss	Humanoid
5908	Grunt Dogran	Humanoid
5909	Cazul	Humanoid
5910	Zankaja	Humanoid
5911	Grunt Logmar	Humanoid
5912	Deviate Faerie Dragon	Dragonkin
5913	Tremor Totem	Totem
5914	Deviate Nightmare	Not specified
5915	Brother Ravenoak	Humanoid
5916	Sentinel Amarassan	Humanoid
5917	Clara Charles	Humanoid
5918	Owl Form	Beast
5919	Stoneskin Totem II	Totem
5920	Stoneskin Totem III	Totem
5921	Strength of Earth Totem II	Totem
5922	Strength of Earth Totem III	Totem
5923	Poison Cleansing Totem	Totem
5924	Disease Cleansing Totem	Totem
5925	Grounding Totem	Totem
5926	Frost Resistance Totem	Totem
5927	Fire Resistance Totem	Totem
5928	Sorrow Wing	Beast
5929	Magma Totem	Totem
5930	Sister Riven	Humanoid
5931	Foreman Rigger	Humanoid
5932	Taskmaster Whipfang	Humanoid
5933	Achellios the Banished	Humanoid
5934	Heartrazor	Beast
5935	Ironeye the Invincible	Beast
5936	Orca	Beast
5937	Vile Sting	Beast
5938	Uthan Stillwater	Humanoid
5939	Vira Younghoof	Humanoid
5940	Harn Longcast	Humanoid
5941	Lau'Tiki	Humanoid
5942	Zansoa	Humanoid
5943	Rawrk	Humanoid
5944	Yonada	Humanoid
5945	Owl Companion	Beast
5946	Male Dark Assassin	Humanoid
5947	Female Dark Assassin	Humanoid
5948	Female Pirate	Humanoid
5949	Male Pirate	Humanoid
5950	Flametongue Totem	Totem
5951	Hare	Critter
5952	Den Grunt	Humanoid
5953	Razor Hill Grunt	Humanoid
5954	Shade	Undead
5955	Tooga	Beast
5956	Graznab	Humanoid
5957	Birgitte Cranston	Humanoid
5958	Thuul	Humanoid
5959	World Dwarf Male Warrior Trainer	Humanoid
5960	World Human Male Rogue Trainer	Humanoid
5961	World Gnome Male Mage Trainer	Humanoid
5962	World Orc Male Warlock Trainer	Humanoid
5963	World Tauren Male Druid Trainer	Humanoid
5964	World Undead Male Priest Trainer	Humanoid
5965	World Troll Male Shaman Trainer	Humanoid
5966	World Night Elf Male Warrior Trainer	Humanoid
5967	World Dwarf Female Warrior Trainer	Humanoid
5968	World Human Female Rogue Trainer	Humanoid
5969	World Gnome Female Mage Trainer	Humanoid
5970	World Orc Female Warlock Trainer	Humanoid
5971	World Troll Female Shaman Trainer	Humanoid
5972	World Tauren Female Druid Trainer	Humanoid
5973	World Undead Female Priest Trainer	Humanoid
5974	Dreadmaul Ogre	Humanoid
5975	Dreadmaul Ogre Mage	Humanoid
5976	Dreadmaul Brute	Humanoid
5977	Dreadmaul Mauler	Humanoid
5978	Dreadmaul Warlock	Humanoid
5979	Wretched Lost One	Humanoid
5980	Broken One	Humanoid
5981	Portal Seeker	Humanoid
5982	Black Slayer	Beast
5983	Bonepicker	Beast
5984	Starving Snickerfang	Beast
5985	Snickerfang Hyena	Beast
5986	Rabid Snickerfang	Beast
5987	Scorpok Snapper	Beast
5988	Scorpok Stinger	Beast
5989	Scorpok Lasher	Beast
5990	Redstone Basilisk	Beast
5991	Redstone Crystalhide	Beast
5992	Ashmane Boar	Beast
5993	Helboar	Demon
5994	Zayus	Humanoid
5995	Nethergarde Worker	Humanoid
5996	Nethergarde Miner	Humanoid
5997	Nethergarde Engineer	Humanoid
5998	Nethergarde Foreman	Humanoid
5999	Nethergarde Soldier	Humanoid
6000	Nethergarde Cleric	Humanoid
6001	Nethergarde Analyst	Humanoid
6002	Nethergarde Riftwatcher	Humanoid
6003	Nethergarde Officer	Humanoid
6004	Shadowsworn Cultist	Humanoid
6005	Shadowsworn Thug	Humanoid
6006	Shadowsworn Adept	Humanoid
6007	Shadowsworn Enforcer	Humanoid
6008	Shadowsworn Warlock	Humanoid
6009	Shadowsworn Dreadweaver	Humanoid
6010	Felhound	Demon
6011	Felguard Sentry	Demon
6012	Flametongue Totem II	Totem
6013	Wayward Buzzard	Beast
6014	X'yera	Humanoid
6015	Torta	Beast
6016	Elemental Protection Totem	Totem
6017	Lava Spout Totem	Totem
6018	Ur'kyo	Humanoid
6019	Hornizz Brimbuzzle	Humanoid
6020	Slimeshell Makrura	Humanoid
6021	Boar Spirit	Beast
6022	Captain Drakoar	Humanoid
6023	Kernon Shadowclaw	Humanoid
6026	Breyk	Humanoid
6027	Kitha	Humanoid
6028	Burkrum	Humanoid
6030	Thorvald Deepforge	Humanoid
6031	Tormus Deepforge	Humanoid
6032	[UNUSED] Sharn	Humanoid
6033	Lake Frenzy	Not specified
6034	Lotherias	Humanoid
6035	Razorfen Stalker	Humanoid
6036	Guardian of Backus	Undead
6046	Gozwin Halfsprocket	Humanoid
6047	Aqua Guardian	Elemental
6066	Earthgrab Totem	Totem
6067	[UNUSED] Meritt Herrion	Humanoid
6068	Warug's Bodyguard	Humanoid
6069	Maraudine Khan Guard	Humanoid
6070	Maraudine Khan Advisor	Humanoid
6071	Legion Hound	Demon
6072	Diathorus the Seeker	Demon
6073	Searing Infernal	Demon
6074	Striped Frostsaber	Beast
6075	Riding Raptor (Emerald)	Beast
6076	Riding Tallstrider (Ivory)	Beast
6086	Auberdine Sentinel	Humanoid
6087	Astranaar Sentinel	Humanoid
6089	Harry Burlguard	Humanoid
6090	Bartleby	Humanoid
6091	Dellylah	Humanoid
6092	Minor Phantasm	Undead
6093	Dead-Tooth Jack	Humanoid
6094	Byancie	Humanoid
6106	Lesser Phantasm	Undead
6107	Phantasm	Undead
6108	Greater Phantasm	Undead
6109	Azuregos	Dragonkin
6110	Fire Nova Totem II	Totem
6111	Fire Nova Totem III	Totem
6112	Windfury Totem	Totem
6113	Vejrek	Humanoid
6114	Muren Stormpike	Humanoid
6115	Felguard	Demon
6116	Highborne Apparition	Undead
6117	Highborne Lichling	Undead
6118	Varo'then's Ghost	Undead
6119	Tog Rustsprocket	Humanoid
6120	Lago Blackwrench	Humanoid
6121	Remen Marcot	Humanoid
6122	Gakin the Darkbinder	Humanoid
6123	Dark Iron Spy	Humanoid
6124	Captain Beld	Humanoid
6125	Haldarr Satyr	Demon
6126	Haldarr Trickster	Demon
6127	Haldarr Felsworn	Demon
6128	Vorlus Vilehoof	Demon
6129	Draconic Magelord	Dragonkin
6130	Blue Scalebane	Dragonkin
6131	Draconic Mageweaver	Dragonkin
6132	Razorfen Servitor	Humanoid
6133	Shade of Elura	Undead
6134	Lord Arkkoroc	Giant
6135	Arkkoran Clacker	Humanoid
6136	Arkkoran Muckdweller	Humanoid
6137	Arkkoran Pincer	Humanoid
6138	Arkkoran Oracle	Humanoid
6139	Highperch Soarer	Beast
6140	Hetaera	Not specified
6141	Pridewing Soarer	Beast
6142	Mathiel	Humanoid
6143	Servant of Arkkoroc	Giant
6144	Son of Arkkoroc	Giant
6145	School of Fish	Critter
6146	Cliff Breaker	Giant
6147	Cliff Thunderer	Giant
6148	Cliff Walker	Giant
6166	Yorus Barleybrew	Humanoid
6167	Chimaera Matriarch	Beast
6168	Roogug	Humanoid
6169	Klockmort Spannerspan	Humanoid
6170	Gutspill	Humanoid
6171	Duthorian Rall	Humanoid
6172	Henze Faulk	Humanoid
6173	Gazin Tenorm	Humanoid
6174	Stephanie Turner	Humanoid
6175	John Turner	Humanoid
6176	Bath'rah the Windwatcher	Humanoid
6177	Narm Faulk	Humanoid
6178	Muiredon Battleforge	Humanoid
6179	Tiza Battleforge	Humanoid
6180	Defias Raider	Humanoid
6181	Jordan Stilwell	Humanoid
6182	Daphne Stilwell	Humanoid
6183	[UNUSED] Briton Kilras	Humanoid
6184	Timbermaw Pathfinder	Humanoid
6185	Timbermaw Warrior	Humanoid
6186	Timbermaw Totemic	Humanoid
6187	Timbermaw Den Watcher	Humanoid
6188	Timbermaw Shaman	Humanoid
6189	Timbermaw Ursa	Humanoid
6190	Spitelash Warrior	Humanoid
6193	Spitelash Screamer	Humanoid
6194	Spitelash Serpent Guard	Humanoid
6195	Spitelash Siren	Humanoid
6196	Spitelash Myrmidon	Humanoid
6197	Spitelash Sorceress	Humanoid
6198	Blood Elf Surveyor	Humanoid
6199	Blood Elf Reclaimer	Humanoid
6200	Legashi Satyr	Demon
6201	Legashi Rogue	Demon
6202	Legashi Hellcaller	Demon
6206	Caverndeep Burrower	Humanoid
6207	Caverndeep Ambusher	Humanoid
6208	Caverndeep Invader	Humanoid
6209	Caverndeep Looter	Humanoid
6210	Caverndeep Pillager	Humanoid
6211	Caverndeep Reaver	Humanoid
6212	Dark Iron Agent	Humanoid
6213	Irradiated Invader	Humanoid
6214	Irradiated Burrower	Humanoid
6215	Chomper	Beast
6218	Irradiated Slime	Not specified
6219	Corrosive Lurker	Not specified
6220	Irradiated Horror	Elemental
6221	Addled Leper	Humanoid
6222	Leprous Technician	Humanoid
6223	Leprous Defender	Humanoid
6224	Leprous Machinesmith	Humanoid
6225	Mechano-Tank	Mechanical
6226	Mechano-Flamewalker	Mechanical
6227	Mechano-Frostwalker	Mechanical
6228	Dark Iron Ambassador	Humanoid
6229	Crowd Pummeler 9-60	Mechanical
6230	Peacekeeper Security Suit	Mechanical
6231	Techbot	Mechanical
6232	Arcane Nullifier X-21	Mechanical
6233	Mechanized Sentry	Mechanical
6234	Mechanized Guardian	Mechanical
6235	Electrocutioner 6000	Mechanical
6236	Klannoc Macleod	Humanoid
6237	Stockade Archer	Humanoid
6238	Big Will	Humanoid
6239	Cyclonian	Elemental
6240	Affray Challenger	Humanoid
6241	Bailor Stonehand	Humanoid
6242	World Skinning Trainer	Humanoid
6243	Gelihast	Humanoid
6244	Takar the Seer	Humanoid
6245	Anathera	Humanoid
6246	Latherion	Humanoid
6247	Doan Karhan	Humanoid
6248	Twiggy Flathead	Humanoid
6249	Affray Spectator	Humanoid
6250	Crawler	Beast
6251	Strahad Farsan	Humanoid
6252	Acolyte Magaz	Humanoid
6253	Acolyte Fenrick	Humanoid
6254	Acolyte Wytula	Humanoid
6266	Menara Voidrender	Humanoid
6267	Acolyte Porena	Humanoid
6268	Summoned Felhunter	Demon
6269	Azgalaril	Demon
6270	Asjorah	Demon
6271	Mouse	Critter
6272	Innkeeper Janene	Humanoid
6286	Zarrin	Humanoid
6287	Radnaal Maneweaver	Humanoid
6288	Jayla	Humanoid
6289	Rand Rhobart	Humanoid
6290	Yonn Deepcut	Humanoid
6291	Balthus Stoneflayer	Humanoid
6292	Eladriel	Humanoid
6293	Jorah Annison	Humanoid
6294	Krom Stoutarm	Humanoid
6295	Wilma Ranthal	Humanoid
6296	Flame Elemental	Elemental
6297	Kurdram Stonehammer	Humanoid
6298	Thelgrum Stonehammer	Humanoid
6299	Delfrum Flintbeard	Humanoid
6300	Elisa Steelhand	Humanoid
6301	Gorbold Steelhand	Humanoid
6306	Helene Peltskinner	Humanoid
6326	Horde Wargryphoner	Humanoid
6327	Alliance Wargryphoner	Humanoid
6328	Dannie Fizzwizzle	Humanoid
6329	Irradiated Pillager	Humanoid
6346	Skeletal Horse	Undead
6347	Young Wavethrasher	Not specified
6348	Wavethrasher	Not specified
6349	Great Wavethrasher	Not specified
6350	Makrinni Razorclaw	Humanoid
6351	Storm Bay Oracle	Humanoid
6352	Coralshell Lurker	Beast
6366	Kurzen Mindslave	Humanoid
6367	Donni Anthania	Humanoid
6368	Cat	Critter
6369	Coralshell Tortoise	Beast
6370	Makrinni Scrabbler	Humanoid
6371	Storm Bay Warrior	Humanoid
6372	Makrinni Snapclaw	Humanoid
6373	Dane Winslow	Humanoid
6374	Cylina Darkheart	Humanoid
6375	Thunderhead Hippogryph	Beast
6376	Wren Darkspring	Humanoid
6377	Thunderhead Stagwing	Beast
6378	Thunderhead Skystormer	Beast
6379	Thunderhead Patriarch	Beast
6380	Thunderhead Consort	Beast
6382	Jubahl Corpseseeker	Humanoid
6386	Ward of Zanzil	Mechanical
6387	Dranh	Humanoid
6388	Zanzil Skeleton	Undead
6389	Deathguard Podrig	Humanoid
6390	Ulag the Cleaver	Humanoid
6391	Holdout Warrior	Humanoid
6392	Holdout Medic	Humanoid
6393	Henen Ragetotem	Humanoid
6394	Ruga Ragetotem	Humanoid
6395	Sergeant Rutger	Humanoid
6407	Holdout Technician	Humanoid
6408	Ula'elek	Humanoid
6410	Orm Stonehoof	Humanoid
6411	Velora Nitely	Humanoid
6412	Skeleton	Undead
6426	Anguished Dead	Undead
6427	Haunting Phantasm	Undead
6446	Therzok	Humanoid
6466	Gamon	Humanoid
6467	Mennet Carkad	Humanoid
6486	Black Skeletal Horse	Undead
6487	Arcanist Doan	Humanoid
6488	Fallen Champion	Undead
6489	Ironspine	Undead
6490	Azshir the Sleepless	Undead
6491	Spirit Healer	Humanoid
6492	Rift Spawn	Elemental
6493	Illusionary Phantasm	Undead
6494	Tazan	Humanoid
6495	Riznek	Humanoid
6496	Brivelthwerp	Humanoid
6497	Astor Hadren	Humanoid
6498	Devilsaur	Beast
6499	Ironhide Devilsaur	Beast
6500	Tyrant Devilsaur	Beast
6501	Stegodon	Beast
6502	Plated Stegodon	Beast
6503	Spiked Stegodon	Beast
6504	Thunderstomp Stegodon	Beast
6505	Ravasaur	Beast
6506	Ravasaur Runner	Beast
6507	Ravasaur Hunter	Beast
6508	Venomhide Ravasaur	Beast
6509	Bloodpetal Lasher	Not specified
6510	Bloodpetal Flayer	Not specified
6511	Bloodpetal Thresher	Not specified
6512	Bloodpetal Trapper	Not specified
6513	Un'Goro Stomper	Beast
6514	Un'Goro Gorilla	Beast
6516	Un'Goro Thunderer	Beast
6517	Tar Beast	Elemental
6518	Tar Lurker	Elemental
6519	Tar Lord	Elemental
6520	Scorching Elemental	Elemental
6521	Living Blaze	Elemental
6522	Andron Gant	Humanoid
6523	Dark Iron Rifleman	Humanoid
6526	GOSSIP TEST DUDE	Humanoid
6527	Tar Creeper	Elemental
6546	Tabetha	Humanoid
6547	Suffering Victim	Humanoid
6548	Magus Tirth	Humanoid
6549	Demon of the Orb	Demon
6550	Mana Surge	Elemental
6551	Gorishi Wasp	Not specified
6552	Gorishi Worker	Not specified
6553	Gorishi Reaver	Not specified
6554	Gorishi Stinger	Not specified
6555	Gorishi Tunneler	Not specified
6556	Muculent Ooze	Not specified
6557	Primal Ooze	Not specified
6559	Glutinous Ooze	Not specified
6560	Stone Guardian	Elemental
6561	Stone Warden	Elemental
6566	Estelle Gendry	Humanoid
6567	Ghok'kah	Humanoid
6568	Vizzklick	Humanoid
6569	Gnoarn	Humanoid
6570	Fenwick Thatros	Humanoid
6571	Cat Form (Night Elf Druid)	Beast
6572	Cat Form (Tauren Druid)	Beast
6573	Travel Form (Druid)	Beast
6574	Jun'ha	Humanoid
6575	Scarlet Trainee	Humanoid
6576	Brienna Starglow	Humanoid
6577	Bingles Blastenheimer	Humanoid
6578	Peasant (Wood)	Humanoid
6579	Shoni the Shilent	Humanoid
6581	Ravasaur Matriarch	Beast
6582	Clutchmother Zavas	Not specified
6583	Gruff	Beast
6584	King Mosh	Beast
6585	Uhk'loc	Beast
6586	Rokar Bladeshadow	Humanoid
6606	Overseer Glibby	Humanoid
6607	Harroc	Humanoid
6626	"Plucky" Johnson	Humanoid
6646	Monnos the Elder	Giant
6647	Magister Hawkhelm	Humanoid
6648	Antilos	Beast
6649	Lady Sesspira	Humanoid
6650	General Fangferror	Humanoid
6651	Gatekeeper Rageroar	Humanoid
6652	Master Feardred	Demon
6653	Huge Toad	Critter
6666	"Plucky" Johnson's Human Form	Humanoid
6667	Gelkak Gyromast	Humanoid
6668	Lord Cyrik Blackforge	Humanoid
6669	The Threshwackonator 4100	Mechanical
6670	Westfall Woodworker	Humanoid
6687	Druid 40 (faster)!	Humanoid
6688	Druid 40 (fastest!)	Humanoid
6706	Baritanas Skyriver	Humanoid
6707	Fahrad	Humanoid
6726	Thalon	Humanoid
6727	Innkeeper Brianna	Humanoid
6728	Narnie	Beast
6729	Morridune	Humanoid
6730	Jinky Twizzlefixxit	Humanoid
6731	Harlown Darkweave	Humanoid
6732	Amie Pierce	Humanoid
6733	Stonevault Basher	Humanoid
6734	Innkeeper Hearthstove	Humanoid
6735	Innkeeper Saelienne	Humanoid
6736	Innkeeper Keldamyr	Humanoid
6737	Innkeeper Shaussiy	Humanoid
6738	Innkeeper Kimlya	Humanoid
6739	Innkeeper Bates	Humanoid
6740	Innkeeper Allison	Humanoid
6741	Innkeeper Norman	Humanoid
6746	Innkeeper Pala	Humanoid
6747	Innkeeper Kauth	Humanoid
6748	Water Spirit	Elemental
6749	Erma	Humanoid
6766	Ravenholdt Guard	Humanoid
6767	Garona	Humanoid
6768	Lord Jorach Ravenholdt	Humanoid
6769	[UNUSED] Ravenholdt Falconer	Humanoid
6770	[UNUSED] Ravenholdt Houndmaster	Humanoid
6771	Ravenholdt Assassin	Humanoid
6772	Attack Hound	Beast
6773	Shadowhawk	Beast
6774	Falkhaan Isenstrider	Humanoid
6775	Antur Fallow	Humanoid
6776	Magrin Rivermane	Humanoid
6777	Zan Shivsproket	Humanoid
6778	Melika Isenstrider	Humanoid
6779	Smudge Thunderwood	Humanoid
6780	Porthannius	Humanoid
6781	Melarith	Humanoid
6782	Hands Springsprocket	Humanoid
6783	[UNUSED] Lorek Belm	Humanoid
6784	Calvin Montague	Humanoid
6785	Ratslin Maime	Humanoid
6786	Ukor	Humanoid
6787	Yelnagi Blackarm	Humanoid
6788	Den Mother	Beast
6789	Thistle Cub	Beast
6790	Innkeeper Trelayne	Humanoid
6791	Innkeeper Wiley	Humanoid
6806	Tannok Frosthammer	Humanoid
6807	Innkeeper Skindle	Humanoid
6826	Talvash del Kissel	Humanoid
6827	Crab	Critter
6846	Defias Dockmaster	Humanoid
6866	Defias Bodyguard	Humanoid
6867	Tracking Hound	Beast
6868	Jarkal Mossmeld	Humanoid
6886	Onin MacHammar	Humanoid
6887	Yalda	Humanoid
6906	Baelog	Humanoid
6907	Eric "The Swift"	Humanoid
6908	Olaf	Humanoid
6909	Sethir the Ancient	Demon
6910	Revelosh	Humanoid
6911	Minion of Sethir	Humanoid
6912	Remains of a Paladin	Humanoid
6913	Lost One Rift Traveler	Humanoid
6926	Test Satyr	Demon
6927	Defias Dockworker	Humanoid
6928	Innkeeper Grosk	Humanoid
6929	Innkeeper Gryshka	Humanoid
6930	Innkeeper Karakul	Humanoid
6931	Respawn Test Mob	Humanoid
6932	Swamp Spirit	Elemental
6946	Renzik "The Shiv"	Humanoid
6966	Lucius	Humanoid
6986	Dran Droffers	Humanoid
6987	Malton Droffers	Humanoid
7006	Blackrock Assassin	Humanoid
7007	Tiev Mordune	Humanoid
7008	Blackrock Reaver	Humanoid
7009	Arantir	Humanoid
7010	Zilzibin Drumlore	Humanoid
7011	Earthen Rocksmasher	Humanoid
7012	Earthen Sculptor	Humanoid
7013	Blackrock Rampager	Humanoid
7014	Commander Mazruk Dwarfsplitter	Humanoid
7015	Flagglemurk the Cruel	Humanoid
7016	Lady Vespira	Humanoid
7017	Lord Sinslayer	Humanoid
7022	Venomlash Scorpid	Beast
7023	Obsidian Sentinel	Mechanical
7024	Agent Kearnen	Humanoid
7025	Blackrock Soldier	Humanoid
7026	Blackrock Sorcerer	Humanoid
7027	Blackrock Slayer	Humanoid
7028	Blackrock Warlock	Humanoid
7029	Blackrock Battlemaster	Humanoid
7030	Shadowforge Geologist	Humanoid
7031	Obsidian Elemental	Elemental
7032	Greater Obsidian Elemental	Elemental
7033	Firegut Ogre	Humanoid
7034	Firegut Ogre Mage	Humanoid
7035	Firegut Brute	Humanoid
7036	Thaurissan Spy	Humanoid
7037	Thaurissan Firewalker	Humanoid
7038	Thaurissan Agent	Humanoid
7039	War Reaver	Elemental
7040	Black Dragonspawn	Dragonkin
7041	Black Wyrmkin	Dragonkin
7042	Flamescale Dragonspawn	Dragonkin
7043	Flamescale Wyrmkin	Dragonkin
7044	Black Drake	Dragonkin
7045	Scalding Drake	Dragonkin
7046	Searscale Drake	Dragonkin
7047	Black Broodling	Dragonkin
7048	Scalding Broodling	Dragonkin
7049	Flamescale Broodling	Dragonkin
7050	Defias Drone	Undead
7051	Malformed Defias Drone	Humanoid
7052	Defias Tower Patroller	Humanoid
7053	Klaven Mortwake	Humanoid
7055	Blackrock Worg	Beast
7056	Defias Tower Sentry	Humanoid
7057	Digmaster Shovelphlange	Humanoid
7067	Venture Co. Drone	Undead
7068	Condemned Acolyte	Undead
7069	Condemned Monk	Undead
7070	Condemned Cleric	Undead
7071	Cursed Paladin	Undead
7072	Cursed Justicar	Undead
7073	Arados the Damned	Undead
7074	Judge Thelgram	Undead
7075	Writhing Mage	Undead
7076	Earthen Guardian	Humanoid
7077	Earthen Hallshaper	Humanoid
7078	Cleft Scorpid	Beast
7079	Viscous Fallout	Elemental
7086	Cursed Ooze	Not specified
7087	Killian Hagey	Humanoid
7088	Thuwd	Humanoid
7089	Mooranta	Humanoid
7091	Shadowforge Ambusher	Humanoid
7092	Tainted Ooze	Not specified
7093	Vile Ooze	Not specified
7094	Crazed Stag	Beast
7095	Maddened Stag	Beast
7096	Corrupt Courser	Beast
7097	Ironbeak Owl	Beast
7098	Ironbeak Screecher	Beast
7099	Ironbeak Hunter	Beast
7100	Warpwood Moss Flayer	Elemental
7101	Warpwood Shredder	Elemental
7104	Dessecus	Elemental
7105	Jadefire Satyr	Demon
7106	Jadefire Rogue	Demon
7107	Jadefire Trickster	Demon
7108	Jadefire Betrayer	Demon
7109	Jadefire Felsworn	Demon
7110	Jadefire Shadowstalker	Demon
7111	Jadefire Hellcaller	Demon
7112	Jaedenar Cultist	Humanoid
7113	Jaedenar Guardian	Humanoid
7114	Jaedenar Enforcer	Humanoid
7115	Jaedenar Adept	Humanoid
7116	Jaedenar Dreadweaver	Humanoid
7117	Jaedenar Instigator	Humanoid
7118	Jaedenar Darkweaver	Humanoid
7119	Jaedenar Summoner	Humanoid
7120	Jaedenar Warlock	Humanoid
7121	Jaedenar Arch Warlock	Humanoid
7122	Shadow Council Champion	Humanoid
7123	Shadow Council Master	Humanoid
7124	Shadow Council Highlord	Humanoid
7125	Jaedenar Hound	Demon
7126	Jaedenar Hunter	Demon
7127	Jaedenar Stalker	Demon
7128	Jaedenar Mana Leech	Demon
7129	Enslaved Voidwalker	Demon
7130	Voidwalker Servant	Demon
7131	Voidwalker Guardian	Demon
7132	Toxic Horror	Elemental
7133	Noxious Horror	Elemental
7134	Poison Flayer	Elemental
7135	Infernal Bodyguard	Demon
7136	Infernal Sentry	Demon
7137	Immolatus	Demon
7138	Irontree Wanderer	Elemental
7139	Irontree Stomper	Elemental
7143	Decaying Treant	Elemental
7144	Withered Treant	Elemental
7146	Treant Protector	Elemental
7149	Withered Protector	Elemental
7150	Withered Guardian	Elemental
7151	Withered Watcher	Elemental
7152	Withered Forest Walker	Elemental
7153	Deadwood Warrior	Humanoid
7154	Deadwood Gardener	Humanoid
7155	Deadwood Pathfinder	Humanoid
7156	Deadwood Den Watcher	Humanoid
7157	Deadwood Avenger	Humanoid
7158	Deadwood Shaman	Humanoid
7161	Wrenix the Wretched	Humanoid
7166	Wrenix's Gizmotronic Apparatus	Mechanical
7167	Polly	Beast
7168	Polly	Beast
7170	Thragomm	Humanoid
7172	Lore Keeper of Norgannon	Giant
7173	World Weaponsmithing Trainer	Humanoid
7174	World Armorsmithing Trainer	Humanoid
7175	Stonevault Ambusher	Humanoid
7186	A	Critter
7206	Ancient Stone Keeper	Elemental
7207	Doc Mixilpixil	Humanoid
7208	Noarm	Critter
7209	Obsidian Shard	Mechanical
7226	Sand Storm	Elemental
7227	Cobaltine Dragonspawn	Dragonkin
7228	Ironaya	Giant
7229	Arantir's Shadow	Humanoid
7230	Shayis Steelfury	Humanoid
7231	Kelgruk Bloodaxe	Humanoid
7232	Borgus Steelhand	Humanoid
7233	Taskmaster Fizzule	Humanoid
7234	Ferocitas the Dream Eater	Humanoid
7235	Gnarlpine Mystic	Humanoid
7236	Test Anubisath	Not specified
7246	Sandfury Shadowhunter	Humanoid
7247	Sandfury Soul Eater	Humanoid
7266	Ember	Elemental
7267	Chief Ukorz Sandscalp	Humanoid
7268	Sandfury Guardian	Beast
7269	Scarab	Beast
7270	Sandfury Zombie	Undead
7271	Witch Doctor Zum'rah	Humanoid
7272	Theka the Martyr	Undead
7273	Gahz'rilla	Not specified
7274	Sandfury Executioner	Humanoid
7275	Shadowpriest Sezz'ziz	Humanoid
7276	Zul'Farrak Dead Hero	Undead
7286	Zul'Farrak Zombie	Undead
7287	Foreman Silixiz	Humanoid
7288	Grand Foreman Puzik Gallywix	Humanoid
7290	Shadowforge Sharpshooter	Humanoid
7291	Galgann Firehammer	Humanoid
7292	Dinita Stonemantle	Humanoid
7293	[UNUSED] Drayl	Humanoid
7294	Shim'la	Humanoid
7295	Shailiea	Humanoid
7296	Corand	Humanoid
7297	Gothard Winslow	Humanoid
7298	Demnul Farmountain	Humanoid
7307	Venture Co. Lookout	Humanoid
7308	Venture Co. Patroller	Humanoid
7309	Earthen Custodian	Humanoid
7310	Mutated Venture Co. Drone	Undead
7311	Uthel'nay	Humanoid
7312	Dink	Humanoid
7313	Priestess A'moora	Humanoid
7314	Test BattleMaster	Humanoid
7315	Darnath Bladesinger	Humanoid
7316	Sister Aquinne	Humanoid
7317	Oben Rageclaw	Humanoid
7318	Rageclaw	Humanoid
7319	Lady Sathrah	Beast
7320	Stonevault Mauler	Humanoid
7321	Stonevault Flameweaver	Humanoid
7322	Riding Tiger (Black)	Beast
7323	Winstone Wolfe	Humanoid
7324	Simone Cantrell	Humanoid
7325	Master Kang	Humanoid
7327	Withered Warrior	Undead
7328	Withered Reaver	Undead
7329	Withered Quilguard	Undead
7332	Withered Spearhide	Undead
7333	Withered Battle Boar	Undead
7334	Battle Boar Horror	Undead
7335	Death's Head Geomancer	Humanoid
7337	Death's Head Necromancer	Humanoid
7340	Skeletal Shadowcaster	Undead
7341	Skeletal Frostweaver	Undead
7342	Skeletal Summoner	Undead
7343	Splinterbone Skeleton	Undead
7344	Splinterbone Warrior	Undead
7345	Splinterbone Captain	Undead
7346	Splinterbone Centurion	Undead
7347	Boneflayer Ghoul	Undead
7348	Thorn Eater Ghoul	Undead
7349	Tomb Fiend	Undead
7351	Tomb Reaver	Undead
7352	Frozen Soul	Undead
7353	Freezing Spirit	Undead
7354	Ragglesnout	Humanoid
7355	Tuten'kash	Undead
7356	Plaguemaw the Rotting	Humanoid
7357	Mordresh Fire Eye	Undead
7358	Amnennar the Coldbringer	Undead
7360	Dun Garok Soldier	Humanoid
7361	Grubbis	Humanoid
7363	Kum'isha the Collector	Humanoid
7364	Flawless Draenethyst Sphere	Elemental
7365	Flawless Draenethyst Fragment	Elemental
7366	Stoneskin Totem IV	Totem
7367	Stoneskin Totem V	Totem
7368	Stoneskin Totem VI	Totem
7369	Deadwind Brute	Humanoid
7370	Restless Shade	Undead
7371	Deadwind Mauler	Humanoid
7372	Deadwind Warlock	Humanoid
7373	Deadwind Enforcer	Humanoid
7374	Vengeful Wraith	Undead
7375	Spirit of Wrath	Undead
7376	Sky Shadow	Beast
7377	Doomhound Ravager	Beast
7378	Doomhound Mastiff	Beast
7379	Deadwind Ogre Mage	Humanoid
7380	Siamese	Non-combat Pet
7381	Silver Tabby	Non-combat Pet
7382	Orange Tabby	Non-combat Pet
7383	Black Tabby	Non-combat Pet
7384	Cornish Rex	Non-combat Pet
7385	Bombay	Non-combat Pet
7386	White Kitten	Non-combat Pet
7387	Green Wing Macaw	Non-combat Pet
7388	Cockatoo	Non-combat Pet
7389	Senegal	Non-combat Pet
7390	Cockatiel	Non-combat Pet
7391	Hyacinth Macaw	Non-combat Pet
7392	Prairie Chicken	Non-combat Pet
7393	White Plymouth Rock	Beast
7394	Ancona Chicken	Non-combat Pet
7395	Cockroach	Non-combat Pet
7396	Earthen Stonebreaker	Humanoid
7397	Earthen Stonecarver	Humanoid
7398	Stoneclaw Totem V	Totem
7399	Stoneclaw Totem VI	Totem
7400	Searing Totem V	Totem
7401	Draenei Refugee	Humanoid
7402	Searing Totem VI	Totem
7403	Strength of Earth Totem IV	Totem
7404	Galak Flame Guard	Humanoid
7405	Deadly Cleft Scorpid	Beast
7406	Oglethorpe Obnoticus	Humanoid
7407	Chief Engineer Bilgewhizzle	Humanoid
7408	Spigot Operator Luglunket	Humanoid
7409	Faltering Draenethyst Sphere	Elemental
7410	Thelman Slatefist	Humanoid
7411	Spirit of Sathrah	Beast
7412	Frost Resistance Totem II	Totem
7413	Frost Resistance Totem III	Totem
7414	Mana Spring Totem II	Totem
7415	Mana Spring Totem III	Totem
7416	Mana Spring Totem IV	Totem
7423	Flametongue Totem III	Totem
7424	Fire Resistance Totem II	Totem
7425	Fire Resistance Totem III	Totem
7427	Taim Ragetotem	Humanoid
7428	Frostmaul Giant	Giant
7429	Frostmaul Preserver	Giant
7430	Frostsaber Cub	Beast
7431	Frostsaber	Beast
7432	Frostsaber Stalker	Beast
7433	Frostsaber Huntress	Beast
7434	Frostsaber Pride Watcher	Beast
7435	Cobalt Wyrmkin	Dragonkin
7436	Cobalt Scalebane	Dragonkin
7437	Cobalt Mageweaver	Dragonkin
7438	Winterfall Ursa	Humanoid
7439	Winterfall Shaman	Humanoid
7440	Winterfall Den Watcher	Humanoid
7441	Winterfall Totemic	Humanoid
7442	Winterfall Pathfinder	Humanoid
7443	Shardtooth Mauler	Beast
7444	Shardtooth Bear	Beast
7445	Elder Shardtooth	Beast
7446	Rabid Shardtooth	Beast
7447	Fledgling Chillwind	Beast
7448	Chillwind Chimaera	Beast
7449	Chillwind Ravager	Beast
7450	Ragged Owlbeast	Humanoid
7451	Raging Owlbeast	Humanoid
7452	Crazed Owlbeast	Humanoid
7453	Moontouched Owlbeast	Humanoid
7454	Berserk Owlbeast	Humanoid
7455	Winterspring Owl	Beast
7456	Winterspring Screecher	Beast
7457	Rogue Ice Thistle	Humanoid
7458	Ice Thistle Yeti	Humanoid
7459	Ice Thistle Matriarch	Humanoid
7460	Ice Thistle Patriarch	Humanoid
7461	Hederine Initiate	Demon
7462	Hederine Manastalker	Demon
7463	Hederine Slayer	Demon
7464	Magma Totem II	Totem
7465	Magma Totem III	Totem
7466	Magma Totem IV	Totem
7467	Nature Resistance Totem	Totem
7468	Nature Resistance Totem II	Totem
7469	Nature Resistance Totem III	Totem
7483	Windfury Totem II	Totem
7484	Windfury Totem III	Totem
7485	Nargatt	Humanoid
7486	Grace of Air Totem	Totem
7487	Grace of Air Totem II	Totem
7488	Haka'wani	Humanoid
7489	Silverpine Deathguard	Humanoid
7503	Curse of the Eye (Male)	Undead
7504	Curse of the Eye (Female)	Undead
7505	Bloodmage Drazial	Humanoid
7506	Bloodmage Lynnore	Humanoid
7523	Suffering Highborne	Undead
7524	Anguished Highborne	Undead
7525	World Leatherworking Dragonscale Trainer	Humanoid
7526	World Leatherworking Elemental Trainer	Humanoid
7527	Goblin Land Mine	Mechanical
7528	World Leatherworking Tribal Trainer	Humanoid
7543	Dark Whelpling	Non-combat Pet
7544	Crimson Whelpling	Non-combat Pet
7545	Emerald Whelpling	Non-combat Pet
7546	Bronze Whelpling	Non-combat Pet
7547	Azure Whelpling	Non-combat Pet
7548	Faeling	Non-combat Pet
7549	Tree Frog	Non-combat Pet
7550	Wood Frog	Non-combat Pet
7551	Dart Frog	Non-combat Pet
7552	Island Frog	Non-combat Pet
7553	Great Horned Owl	Non-combat Pet
7554	Snowy Owl	Non-combat Pet
7555	Hawk Owl	Non-combat Pet
7556	Eagle Owl	Non-combat Pet
7558	Cottontail Rabbit	Non-combat Pet
7559	Arctic Hare	Non-combat Pet
7560	Snowshoe Rabbit	Non-combat Pet
7561	Albino Snake	Non-combat Pet
7562	Brown Snake	Non-combat Pet
7563	Blue Racer	Non-combat Pet
7564	Marin Noggenfogger	Humanoid
7565	Black Kingsnake	Non-combat Pet
7566	Scarlet Snake	Non-combat Pet
7567	Crimson Snake	Non-combat Pet
7568	Ribbon Snake	Non-combat Pet
7569	Green Water Snake	Non-combat Pet
7570	Elven Wisp	Non-combat Pet
7572	Fallen Hero of the Horde	Humanoid
7583	Sprinkle	Humanoid
7584	Wandering Forest Walker	Elemental
7603	Leprous Assistant	Humanoid
7604	Sergeant Bly	Humanoid
7605	Raven	Humanoid
7606	Oro Eyegouge	Humanoid
7607	Weegli Blastfuse	Humanoid
7608	Murta Grimgut	Humanoid
7623	Dispatch Commander Ruag	Humanoid
7624	Test Death Knight	Undead
7643	Bengor	Humanoid
7663	Ashenvale Warrior	Humanoid
7664	Razelikh the Defiler	Demon
7665	Grol the Destroyer	Demon
7666	Archmage Allistarj	Demon
7667	Lady Sevine	Demon
7668	Servant of Razelikh	Humanoid
7669	Servant of Grol	Humanoid
7670	Servant of Allistarj	Humanoid
7671	Servant of Sevine	Humanoid
7683	Alessandro Luca	Humanoid
7684	Riding Tiger (Yellow)	Beast
7686	Riding Tiger (Red)	Beast
7687	Spotted Frostsaber	Beast
7689	Riding Tiger (BlackSpotted)	Beast
7690	Striped Nightsaber	Beast
7703	Riding Raptor (Obsidian)	Beast
7704	Riding Raptor (Crimson)	Beast
7706	Riding Raptor (Ivory)	Beast
7707	Riding Raptor (Turquoise)	Beast
7708	Riding Raptor (Violet)	Beast
7709	Riding Tallstrider (Brown)	Beast
7710	Riding Tallstrider (Gray)	Beast
7711	Riding Tallstrider (Pink)	Beast
7712	Riding Tallstrider (Purple)	Beast
7713	Riding Tallstrider (Turquoise)	Beast
7714	Innkeeper Byula	Humanoid
7724	Senior Surveyor Fizzledowser	Humanoid
7725	Grimtotem Raider	Humanoid
7726	Grimtotem Naturalist	Humanoid
7727	Grimtotem Shaman	Humanoid
7728	Kirith the Damned	Demon
7729	Spirit of Kirith	Humanoid
7730	Stonetalon Grunt	Humanoid
7731	Innkeeper Jayka	Humanoid
7732	Dupe Bug	Not specified
7733	Innkeeper Fizzgrimble	Humanoid
7734	Ilifar	Demon
7735	Felcular	Demon
7736	Innkeeper Shyria	Humanoid
7737	Innkeeper Greul	Humanoid
7738	Burning Servant	Elemental
7739	Red Mechanostrider	Mechanical
7740	Gracina Spiritmight	Humanoid
7743	World Undead Horse Riding Trainer	Humanoid
7744	Innkeeper Thulfram	Humanoid
7745	World Raptor Riding Trainer	Humanoid
7746	World Mechastrider Riding Trainer	Humanoid
7747	World Mount Vendor	Humanoid
7748	World Horse Vendor	Humanoid
7749	Blue Mechanostrider	Mechanical
7750	Corporal Thund Splithoof	Humanoid
7763	Curgle Cranklehop	Humanoid
7764	Troyas Moonbreeze	Humanoid
7765	Rockbiter	Giant
7766	Tyrion	Humanoid
7767	Witherbark Felhunter	Demon
7768	Witherbark Bloodling	Not specified
7769	Hazzali Parasite	Not specified
7770	Winkey	Humanoid
7771	Marvon Rivetseeker	Humanoid
7772	Kalin Windflight	Humanoid
7773	Marli Wishrunner	Humanoid
7774	Shay Leafrunner	Humanoid
7775	Gregan Brewspewer	Humanoid
7776	Talo Thornhoof	Humanoid
7777	Rok Orhan	Humanoid
7778	Doran Steelwing	Humanoid
7779	Priestess Tyriona	Humanoid
7780	Rin'ji	Humanoid
7783	Loramus Thalipedes	Humanoid
7784	Homing Robot OOX-17/TN	Mechanical
7785	Ward of Zum'rah	Not specified
7786	Skeleton of Zum'rah	Undead
7787	Sandfury Slave	Humanoid
7788	Sandfury Drudge	Humanoid
7789	Sandfury Cretin	Humanoid
7790	Orokk Omosh	Humanoid
7791	Theka the Martyr Shapeshift	Undead
7792	Aturk the Anvil	Humanoid
7793	Ox	Humanoid
7794	McGavan	Humanoid
7795	Hydromancer Velratha	Humanoid
7796	Nekrum Gutchewer	Undead
7797	Ruuzlu	Humanoid
7798	Hank the Hammer	Humanoid
7799	Gimblethorn	Humanoid
7800	Mekgineer Thermaplugg	Mechanical
7801	Gilveradin Sunchaser	Humanoid
7802	Galvan the Ancient	Humanoid
7803	Scorpid Duneburrower	Beast
7804	Trenton Lighthammer	Humanoid
7805	Wastewander Scofflaw	Humanoid
7806	Homing Robot OOX-09/HL	Mechanical
7807	Homing Robot OOX-22/FE	Mechanical
7808	Marauding Owlbeast	Humanoid
7809	Vilebranch Ambusher	Humanoid
7823	Bera Stonehammer	Humanoid
7824	Bulkrek Ragefist	Humanoid
7825	Oran Snakewrithe	Humanoid
7826	Ambassador Ardalan	Humanoid
7843	Gnomeregan Evacuee	Humanoid
7844	Fire Nova Totem IV	Totem
7845	Fire Nova Totem V	Totem
7846	Teremus the Devourer	Dragonkin
7847	Caliph Scorpidsting	Humanoid
7848	Lurking Feral Scar	Humanoid
7849	Mobile Alert System	Mechanical
7850	Kernobee	Humanoid
7851	Nethergarde Elite	Humanoid
7852	Pratt McGrubben	Humanoid
7853	Scooty	Humanoid
7854	Jangdor Swiftstrider	Humanoid
7855	Southsea Pirate	Humanoid
7856	Southsea Freebooter	Humanoid
7857	Southsea Dock Worker	Humanoid
7858	Southsea Swashbuckler	Humanoid
7863	Dream Vision	Not specified
7864	Lingering Highborne	Undead
7865	Wildhammer Sentry	Humanoid
7866	Peter Galen	Humanoid
7867	Thorkaf Dragoneye	Humanoid
7868	Sarah Tanner	Humanoid
7869	Brumn Winterhoof	Humanoid
7870	Caryssia Moonhunter	Humanoid
7871	Se'Jib	Humanoid
7872	Death's Head Cultist	Humanoid
7873	Razorfen Battleguard	Humanoid
7874	Razorfen Thornweaver	Humanoid
7875	Hadoken Swiftstrider	Humanoid
7876	Tran'rek	Humanoid
7877	Latronicus Moonspear	Humanoid
7878	Vestia Moonspear	Humanoid
7879	Quintis Jonespyre	Humanoid
7880	Ginro Hearthkindle	Humanoid
7881	Stoley	Humanoid
7882	Security Chief Bilgewhizzle	Humanoid
7883	Andre Firebeard	Humanoid
7884	Fraggar Thundermantle	Humanoid
7885	Spitelash Battlemaster	Humanoid
7886	Spitelash Enchantress	Humanoid
7895	Ambassador Bloodrage	Undead
7896	Southsea Buccaneer	Humanoid
7897	Alarm-a-bomb 2600	Mechanical
7898	Pirate treasure trigger mob	Critter
7899	Treasure Hunting Pirate	Humanoid
7900	Angelas Moonbreeze	Humanoid
7901	Treasure Hunting Swashbuckler	Humanoid
7902	Treasure Hunting Buccaneer	Humanoid
7903	Jewel	Beast
7904	Jacob	Beast
7906	Goldshire Guard	Humanoid
7907	Daryn Lightwind	Humanoid
7915	Walking Bomb	Mechanical
7916	Erelas Ambersky	Humanoid
7917	Brother Sarno	Humanoid
7918	Stone Watcher of Norgannon	Giant
7919	Gnomeregan - Matrix Punchograph 3005-A	Humanoid
7935	Irradiated Ozzie	Humanoid
7936	Lyon Mountainheart	Humanoid
7937	High Tinker Mekkatorque	Humanoid
7938	Test Auctioneer	Humanoid
7939	Feathermoon Sentinel	Humanoid
7940	Darnall	Humanoid
7941	Mardrack Greenwell	Humanoid
7942	Faralorn	Humanoid
7943	Harklane	Humanoid
7944	Tinkmaster Overspark	Humanoid
7945	Savanne	Humanoid
7946	Brannock	Humanoid
7947	Vivianna	Humanoid
7948	Kylanna Windwhisper	Humanoid
7949	Xylinnia Starshine	Humanoid
7950	Master Mechanic Castpipe	Humanoid
7951	Zas'Tysh	Humanoid
7952	Zjolnir	Humanoid
7953	Xar'Ti	Humanoid
7954	Binjy Featherwhistle	Humanoid
7955	Milli Featherwhistle	Humanoid
7956	Kindal Moonweaver	Humanoid
7957	Jer'kai Moonweaver	Humanoid
7975	Mulgore Protector	Humanoid
7976	Thalgus Thunderfist	Humanoid
7977	Gammerita	Beast
7978	Bimble Longberry	Humanoid
7980	Deathguard Elite	Humanoid
7995	Vile Priestess Hexx	Humanoid
7996	Qiaga the Keeper	Humanoid
7997	Captured Sprite Darter	Dragonkin
7998	Blastmaster Emi Shortfuse	Humanoid
7999	Tyrande Whisperwind	Humanoid
8015	Ashenvale Sentinel	Humanoid
8016	Barrens Guard	Humanoid
8017	Sen'jin Guardian	Humanoid
8018	Guthrum Thunderfist	Humanoid
8019	Fyldren Moonfeather	Humanoid
8020	Shyn	Humanoid
8021	Orwin Gizzmick	Humanoid
8022	Thadius Grimshade	Humanoid
8023	Sharpbeak	Beast
8024	Sharpbeak's Father	Beast
8025	Sharpbeak's Mother	Beast
8026	Thyn'tel Bladeweaver	Humanoid
8035	Dark Iron Land Mine	Mechanical
8055	Thelsamar Mountaineer	Humanoid
8075	Edana Hatetalon	Humanoid
8095	Sul'lithuz Sandcrawler	Beast
8096	Protector of the People	Humanoid
8115	Witch Doctor Uzer'i	Humanoid
8116	Ziggle Sparks	Humanoid
8117	Wizbang Booms	Humanoid
8118	Lillian Singh	Humanoid
8119	Zikkel	Humanoid
8120	Sul'lithuz Abomination	Beast
8121	Jaxxil Sparks	Humanoid
8122	Kizzak Sparks	Humanoid
8123	Rickle Goldgrubber	Humanoid
8124	Qizzik	Humanoid
8125	Dirge Quikcleave	Humanoid
8126	Nixx Sprocketspring	Humanoid
8127	Antu'sul	Humanoid
8128	Pikkle	Humanoid
8129	Wrinkle Goodsteel	Humanoid
8130	Sul'lithuz Hatchling	Not specified
8131	Blizrik Buckshot	Humanoid
8136	Lord Shalzaru	Humanoid
8137	Gikkix	Humanoid
8138	Sul'lithuz Broodling	Not specified
8139	Jabbey	Humanoid
8140	Brother Karman	Humanoid
8141	Captain Evencane	Humanoid
8142	Jannos Lighthoof	Humanoid
8143	Loorana	Humanoid
8144	Kulleg Stonehorn	Humanoid
8145	Sheendra Tallgrass	Humanoid
8146	Ruw	Humanoid
8147	Camp Mojache Brave	Humanoid
8148	Waurg	Humanoid
8149	Sul'lithuz Warder	Not specified
8150	Janet Hommers	Humanoid
8151	Nijel's Point Guard	Humanoid
8152	Harnor	Humanoid
8153	Narv Hidecrafter	Humanoid
8154	Ghost Walker Brave	Humanoid
8155	Kargath Grunt	Humanoid
8156	Servant of Antu'sul	Not specified
8157	Logannas	Humanoid
8158	Bronk	Humanoid
8159	Worb Strongstitch	Humanoid
8160	Nioma	Humanoid
8161	Harggan	Humanoid
8176	Gharash	Humanoid
8177	Rartar	Humanoid
8178	Nina Lightbrew	Humanoid
8179	Greater Healing Ward	Not specified
8196	Occulus	Dragonkin
8197	Chronalis	Dragonkin
8198	Tick	Dragonkin
8199	Warleader Krazzilak	Humanoid
8200	Jin'Zallah the Sandbringer	Humanoid
8201	Omgorn the Lost	Humanoid
8202	Cyclok the Mad	Humanoid
8203	Kregg Keelhaul	Humanoid
8204	Soriid the Devourer	Not specified
8205	Haarka the Ravenous	Not specified
8206	Soul of Tanaris	Elemental
8207	Greater Firebird	Beast
8208	Murderous Blisterpaw	Beast
8210	Razortalon	Humanoid
8211	Old Cliff Jumper	Beast
8212	The Reak	Not specified
8213	Ironback	Beast
8214	Jalinde Summerdrake	Humanoid
8215	Grimungous	Giant
8216	Retherokk the Berserker	Humanoid
8217	Mith'rethis the Enchanter	Humanoid
8218	Witherheart the Stalker	Humanoid
8219	Zul'arek Hatefowler	Humanoid
8236	Muck Frenzy	Beast
8256	Curator Thorius	Humanoid
8257	Oozeling	Not specified
8276	Soaring Razorbeak	Beast
8277	Rekk'tilac	Beast
8278	Smoldar	Elemental
8279	Faulty War Golem	Elemental
8280	Shleipnarr	Demon
8281	Scald	Elemental
8282	Highlord Mastrogonde	Humanoid
8283	Slave Master Blackheart	Humanoid
8284	Dorius Stonetender	Humanoid
8296	Mojo the Twisted	Humanoid
8297	Magronos the Unyielding	Humanoid
8298	Akubar the Seer	Humanoid
8299	Spiteflayer	Beast
8300	Ravage	Beast
8301	Clack the Reaver	Beast
8302	Deatheye	Beast
8303	Grunter	Beast
8304	Dreadscorn	Humanoid
8305	Kixxle	Humanoid
8306	Duhng	Humanoid
8307	Tarban Hearthgrain	Humanoid
8308	Alenndaar Lapidaar	Humanoid
8309	Carlo Aurelius	Humanoid
8310	Watcher Wollpert	Humanoid
8311	Slime Maggot	Beast
8316	Paladin 10 Alternate	Humanoid
8317	Atal'ai Deathwalker's Spirit	Undead
8318	Atal'ai Slave	Demon
8319	Nightmare Whelp	Dragonkin
8320	Sprok	Humanoid
8321	Paladin 20 Alternate	Humanoid
8322	Paladin 30 Alternate	Humanoid
8323	Paladin 40 Alternate	Humanoid
8324	Atal'ai Skeleton	Undead
8336	Hakkari Sapper	Beast
8337	Dark Iron Steelshifter	Humanoid
8338	Dark Iron Marksman	Humanoid
8356	Chesmu	Humanoid
8357	Atepa	Humanoid
8358	Hewa	Humanoid
8359	Ahanu	Humanoid
8360	Elki	Humanoid
8361	Chepi	Humanoid
8362	Kuruk	Humanoid
8363	Shadi Mistrunner	Humanoid
8364	Pakwa	Humanoid
8376	Mechanical Chicken	Non-combat Pet
8377	Ahdi of Shadow Hall	Humanoid
8378	Alexandra Blazen	Humanoid
8379	Archmage Xylem	Humanoid
8380	Captain Vanessa Beltis	Humanoid
8381	Lindros	Humanoid
8382	Patrick Mills	Humanoid
8383	Master Wood	Humanoid
8384	Deep Lurker	Elemental
8385	Mura Runetotem	Humanoid
8386	Horizon Scout Crewman	Humanoid
8387	Horizon Scout First Mate	Humanoid
8388	Horizon Scout Cook	Humanoid
8389	Horizon Scout Engineer	Humanoid
8390	Chemist Cuely	Humanoid
8391	Lathoric the Black	Humanoid
8392	Pilot Xiggs Fuselighter	Humanoid
8393	Thersa Windsong	Humanoid
8394	Roland Geardabbler	Humanoid
8395	Sanath Lim-yo	Humanoid
8396	Sentinel Dalia Sunblade	Humanoid
8397	Sentinel Keldara Sunblade	Humanoid
8398	Ohanko	Humanoid
8399	Nyrill	Humanoid
8400	Obsidion	Elemental
8401	Halpa	Humanoid
8402	Enslaved Archaeologist	Humanoid
8403	Jeremiah Payson	Humanoid
8404	Xan'tish	Humanoid
8405	Ogtinc	Humanoid
8406	Or'lin Oakenfist	Humanoid
8407	Makron the Corrupt	Demon
8408	Warlord Krellian	Humanoid
8409	Caravan Master Tset	Humanoid
8416	Felix Whindlebolt	Humanoid
8417	Dying Archaeologist	Humanoid
8418	Falla Sagewind	Humanoid
8419	Twilight Idolater	Humanoid
8420	Kim'jael	Humanoid
8421	Dorius	Humanoid
8436	Zamael Lunthistle	Humanoid
8437	Hakkari Minion	Not specified
8438	Hakkari Bloodkeeper	Beast
8439	Nilith Lokrav	Humanoid
8440	Shade of Hakkar	Not specified
8441	Raze	Elemental
8442	Shadowsilk Poacher	Humanoid
8443	Avatar of Hakkar	Not specified
8444	Trade Master Kovic	Humanoid
8446	Xiggs Fuselighter's Flyingmachine	Humanoid
8447	Clunk	Mechanical
8477	Skeletal Servant	Undead
8478	Second Mate Shandril	Humanoid
8479	Velarok Windblade	Dragonkin
8480	Velarok the Deceiver	Dragonkin
8496	Liv Rizzlefix	Humanoid
8497	Nightmare Suppressor	Dragonkin
8498	TEST Uber Night Elf	Humanoid
8499	TEST Uber Succubus	Demon
8500	TEST Uber Abomination	Undead
8501	TEST Uber Crypt Fiend	Undead
8502	TEST Uber Human	Humanoid
8503	Gibblewilt	Humanoid
8504	Dark Iron Sentry	Humanoid
8505	Hex of Jammal'an	Humanoid
8506	Eranikus the Chained	Dragonkin
8507	Tymor	Humanoid
8508	Gretta Ganter	Humanoid
8509	Squire Maltrake	Humanoid
8510	Atal'ai Totem	Totem
8516	Belnistrasz	Humanoid
8517	Xiggs Fuselighter	Humanoid
8518	Rynthariel the Keymaster	Humanoid
8519	Blighted Surge	Elemental
8520	Plague Ravager	Elemental
8521	Blighted Horror	Elemental
8522	Plague Monstrosity	Elemental
8523	Scourge Soldier	Undead
8524	Cursed Mage	Undead
8525	Scourge Warder	Undead
8526	Dark Caster	Undead
8527	Scourge Guard	Undead
8528	Dread Weaver	Undead
8529	Scourge Champion	Undead
8530	Cannibal Ghoul	Undead
8531	Gibbering Ghoul	Undead
8532	Diseased Flayer	Undead
8534	Putrid Gargoyle	Undead
8535	Putrid Shrieker	Undead
8536	Putrid Slayer	Undead
8537	Interloper	Undead
8538	Unseen Servant	Undead
8539	Eyeless Watcher	Undead
8540	Torn Screamer	Undead
8541	Hate Shrieker	Undead
8542	Death Singer	Undead
8543	Stitched Horror	Undead
8544	Gangled Golem	Undead
8545	Abomination	Undead
8546	Dark Adept	Humanoid
8547	Death Cultist	Humanoid
8548	Vile Tutor	Humanoid
8549	[UNUSED] Acolyte	Humanoid
8550	Shadowmage	Humanoid
8551	Dark Summoner	Humanoid
8552	Necrolyte	Undead
8553	Necromancer	Humanoid
8554	Chief Sharptusk Thornmantle	Humanoid
8555	Crypt Fiend	Undead
8556	Crypt Walker	Undead
8557	Crypt Horror	Undead
8558	Crypt Slayer	Undead
8559	Undead Nerubian	Undead
8560	Mossflayer Scout	Humanoid
8561	Mossflayer Shadowhunter	Humanoid
8562	Mossflayer Cannibal	Humanoid
8563	Woodsman	Humanoid
8564	Ranger	Humanoid
8565	Pathstrider	Humanoid
8566	Dark Iron Lookout	Humanoid
8567	Glutton	Undead
8576	Ag'tor Bloodfist	Humanoid
8578	Magus Rimtori	Humanoid
8579	Yeh'kinya	Humanoid
8580	Atal'alarion	Humanoid
8581	Blood Elf Defender	Humanoid
8582	Kadrak	Humanoid
8583	Dirania Silvershine	Humanoid
8584	Iverron	Humanoid
8585	Frost Spectre	Undead
8586	Haggrum Bloodfist	Humanoid
8587	Jediga	Humanoid
8588	Umbranse the Spiritspeaker	Humanoid
8596	Plaguehound Runt	Demon
8597	Plaguehound	Demon
8598	Frenzied Plaguehound	Demon
8599	Plaguehound Mastiff	Demon
8600	Plaguebat	Beast
8601	Noxious Plaguebat	Beast
8602	Monstrous Plaguebat	Beast
8603	Carrion Grub	Beast
8605	Carrion Devourer	Beast
8606	Living Decay	Not specified
8607	Rotting Sludge	Not specified
8608	Angered Infernal	Demon
8609	Alexandra Constantine	Humanoid
8610	Kroum	Humanoid
8611	Idol Room Spawner	Not specified
8612	Screecher Spirit	Beast
8613	Ozzie	Humanoid
8615	Mithril Dragonling	Mechanical
8616	Infernal Servant	Demon
8617	Zalashji	Humanoid
8636	Morta'gya the Keeper	Humanoid
8637	Dark Iron Watchman	Humanoid
8656	Hukku's Voidwalker	Demon
8657	Hukku's Succubus	Demon
8658	Hukku's Imp	Demon
8659	Jes'rimon	Humanoid
8660	The Evalcharr	Beast
8661	Auctioneer Beardo	Humanoid
8662	Idol Oven Fire Target	Dragonkin
8663	Splinterbone Elite	Undead
8664	Saern Priderunner	Humanoid
8665	Shylenai	Humanoid
8666	Lil Timmy	Humanoid
8667	Gusting Vortex	Elemental
8668	Felhound Tracker	Demon
8669	Auctioneer Tolon	Humanoid
8670	Auctioneer Chilton	Humanoid
8671	Auctioneer Buckler	Humanoid
8672	Auctioneer Leeka	Humanoid
8673	Auctioneer Thathung	Humanoid
8674	Auctioneer Stampi	Humanoid
8675	Felbeast	Demon
8676	World Gnome Engineering Trainer	Humanoid
8677	World Goblin Engineering Trainer	Humanoid
8678	Jubie Gadgetspring	Humanoid
8679	Knaz Blunderflame	Humanoid
8680	Massive Infernal	Demon
8681	Outfitter Eric	Humanoid
8696	Henry Stern	Humanoid
8716	Dreadlord	Demon
8717	Felguard Elite	Demon
8718	Manahound	Demon
8719	Auctioneer Fitch	Humanoid
8720	Auctioneer Redmuse	Humanoid
8721	Auctioneer Epitwee	Humanoid
8722	Auctioneer Gullem	Humanoid
8723	Auctioneer Golothas	Humanoid
8724	Auctioneer Wabang	Humanoid
8736	Buzzek Bracketswing	Humanoid
8737	Linken	Humanoid
8738	Vazario Linkgrease	Humanoid
8756	Raytaf	Demon
8757	Shahiar	Demon
8758	Zaman	Demon
8759	Mosshoof Runner	Beast
8760	Mosshoof Stag	Beast
8761	Mosshoof Courser	Beast
8762	Timberweb Recluse	Beast
8763	Mistwing Rogue	Beast
8764	Mistwing Ravager	Beast
8765	Forest Creeper	Not specified
8766	Forest Ooze	Not specified
8767	Sah'rhee	Humanoid
8776	Emerald Dragon Whelp	Dragonkin
8777	Seinrick Coulthane	Humanoid
8796	Swimming Murloc Test	Humanoid
8816	Deathly Usher	Humanoid
8836	Battle Chicken	Mechanical
8837	Muck Splash	Elemental
8856	Tyrion's Spybot	Mechanical
8876	Sandfury Acolyte	Humanoid
8877	Sandfury Zealot	Humanoid
8878	Muuran	Humanoid
8879	Royal Historian Archesonus	Humanoid
8880	Mechastrider	Mechanical
8881	Riding Ram	Critter
8882	Riding Tiger	Beast
8883	Riding Horse	Beast
8884	Skeletal Mount	Undead
8885	Riding Raptor	Beast
8886	Deviate Python	Beast
8887	A tormented voice	Not specified
8888	Franclorn Forgewright	Humanoid
8889	Anvilrage Overseer	Humanoid
8890	Anvilrage Warden	Humanoid
8891	Anvilrage Guardsman	Humanoid
8892	Anvilrage Footman	Humanoid
8893	Anvilrage Soldier	Humanoid
8894	Anvilrage Medic	Humanoid
8895	Anvilrage Officer	Humanoid
8896	Shadowforge Peasant	Humanoid
8897	Doomforge Craftsman	Humanoid
8898	Anvilrage Marshal	Humanoid
8899	Doomforge Dragoon	Humanoid
8900	Doomforge Arcanasmith	Humanoid
8901	Anvilrage Reservist	Humanoid
8902	Shadowforge Citizen	Humanoid
8903	Anvilrage Captain	Humanoid
8904	Shadowforge Senator	Humanoid
8905	Warbringer Construct	Elemental
8906	Ragereaver Golem	Elemental
8907	Wrath Hammer Construct	Elemental
8908	Molten War Golem	Elemental
8909	Fireguard	Elemental
8910	Blazing Fireguard	Elemental
8911	Fireguard Destroyer	Elemental
8912	Twilight's Hammer Torturer	Humanoid
8913	Twilight Emissary	Humanoid
8914	Twilight Bodyguard	Humanoid
8915	Twilight's Hammer Ambassador	Humanoid
8916	Arena Spectator	Humanoid
8917	Quarry Slave	Humanoid
8920	Weapon Technician	Humanoid
8921	Bloodhound	Demon
8922	Bloodhound Mastiff	Demon
8923	Panzor the Invincible	Elemental
8924	The Behemoth	Humanoid
8925	Dredge Worm	Beast
8926	Deep Stinger	Beast
8927	Dark Screecher	Beast
8928	Burrowing Thundersnout	Beast
8929	Princess Moira Bronzebeard	Humanoid
8931	Innkeeper Heather	Humanoid
8932	Borer Beetle	Beast
8933	Cave Creeper	Beast
8934	Christopher Hewen	Humanoid
8935	Paladin 20 AlternateHighDamage	Humanoid
8937	Pet Bomb	Humanoid
8956	Angerclaw Bear	Beast
8957	Angerclaw Grizzly	Beast
8958	Angerclaw Mauler	Beast
8959	Felpaw Wolf	Beast
8960	Felpaw Scavenger	Beast
8961	Felpaw Ravager	Beast
8962	Hilary	Humanoid
8963	Effsee	Critter
8964	Blackrock Drake	Dragonkin
8965	Shawn	Humanoid
8976	Hematos	Dragonkin
8977	Krom'Grul	Humanoid
8978	Thauris Balgarr	Humanoid
8979	Gruklash	Humanoid
8980	Firegut Captain	Humanoid
8981	Malfunctioning Reaver	Elemental
8982	Ironhand Guardian	Elemental
8983	Golem Lord Argelmach	Humanoid
8996	Voidwalker Minion	Demon
8997	Gershala Nightwhisper	Humanoid
9016	Bael'Gar	Giant
9017	Lord Incendius	Elemental
9018	High Interrogator Gerstahn	Humanoid
9019	Emperor Dagran Thaurissan	Humanoid
9020	Commander Gor'shak	Humanoid
9021	Kharan Mighthammer	Humanoid
9022	Dughal Stormwing	Humanoid
9023	Marshal Windsor	Humanoid
9024	Pyromancer Loregrain	Humanoid
9025	Lord Roccor	Elemental
9026	Overmaster Pyron	Elemental
9027	Gorosh the Dervish	Humanoid
9028	Grizzle	Humanoid
9029	Eviscerator	Humanoid
9030	Ok'thor the Breaker	Humanoid
9031	Anub'shiah	Undead
9032	Hedrum the Creeper	Beast
9033	General Angerforge	Humanoid
9034	Hate'rel	Undead
9035	Anger'rel	Undead
9036	Vile'rel	Undead
9037	Gloom'rel	Undead
9038	Seeth'rel	Undead
9039	Doom'rel	Undead
9040	Dope'rel	Undead
9041	Warder Stilgiss	Humanoid
9042	Verek	Demon
9043	Scarshield Grunt	Humanoid
9044	Scarshield Sentry	Humanoid
9045	Scarshield Acolyte	Humanoid
9046	Scarshield Quartermaster	Humanoid
9047	Jenal	Humanoid
9056	Fineous Darkvire	Humanoid
9076	Ghede	Humanoid
9077	Warlord Goretooth	Humanoid
9078	Shadowmage Vivian Lagrave	Humanoid
9079	Hierophant Theodora Mulvadania	Humanoid
9080	Lexlort	Humanoid
9081	Galamav the Marksman	Humanoid
9082	Thal'trak Proudtusk	Humanoid
9083	Razal'blade	Humanoid
9084	Thunderheart	Humanoid
9085	Initiate Amakkar	Humanoid
9086	Grunt Gargal	Humanoid
9087	Bashana Runetotem	Humanoid
9096	Rage Talon Dragonspawn	Dragonkin
9097	Scarshield Legionnaire	Humanoid
9098	Scarshield Spellbinder	Humanoid
9099	Sraaz	Humanoid
9116	Eridan Bluewind	Humanoid
9117	J.D. Collie	Humanoid
9118	Larion	Humanoid
9119	Muigin	Humanoid
9136	Sha'ni Proudtusk	Humanoid
9156	Ambassador Flamelash	Humanoid
9157	Bloodpetal Pest	Not specified
9158	Riding Horse (Warhorse)	Beast
9162	Young Diemetradon	Beast
9163	Diemetradon	Beast
9164	Elder Diemetradon	Beast
9165	Fledgling Pterrordax	Beast
9166	Pterrordax	Beast
9167	Frenzied Pterrordax	Beast
9176	Gor'tesh	Humanoid
9177	Oralius	Humanoid
9178	Burning Spirit	Elemental
9179	Jazzrik	Humanoid
9180	World Event Generator	Not specified
9196	Highlord Omokk	Humanoid
9197	Spirestone Battle Mage	Humanoid
9198	Spirestone Mystic	Humanoid
9199	Spirestone Enforcer	Humanoid
9200	Spirestone Reaver	Humanoid
9201	Spirestone Ogre Magus	Humanoid
9216	Spirestone Warlord	Humanoid
9217	Spirestone Lord Magus	Humanoid
9218	Spirestone Battle Lord	Humanoid
9219	Spirestone Butcher	Humanoid
9236	Shadow Hunter Vosh'gajin	Humanoid
9237	War Master Voone	Humanoid
9238	Quentin	Humanoid
9239	Smolderthorn Mystic	Humanoid
9240	Smolderthorn Shadow Priest	Humanoid
9241	Smolderthorn Headhunter	Humanoid
9256	Farm Chicken	Critter
9257	Scarshield Warlock	Humanoid
9258	Scarshield Raider	Humanoid
9259	Firebrand Grunt	Humanoid
9260	Firebrand Legionnaire	Humanoid
9261	Firebrand Darkweaver	Humanoid
9262	Firebrand Invoker	Humanoid
9263	Firebrand Dreadweaver	Humanoid
9264	Firebrand Pyromancer	Humanoid
9265	Smolderthorn Shadow Hunter	Humanoid
9266	Smolderthorn Witch Doctor	Humanoid
9267	Smolderthorn Axe Thrower	Humanoid
9268	Smolderthorn Berserker	Humanoid
9269	Smolderthorn Seer	Humanoid
9270	Williden Marshal	Humanoid
9271	Hol'anyee Marshal	Humanoid
9272	Spark Nilminer	Humanoid
9273	Petra Grossen	Humanoid
9274	Dadanga	Beast
9275	Launcher	Humanoid
9276	Launcher2	Humanoid
9296	Milly Osworth	Humanoid
9297	Enraged Wyvern	Beast
9298	Donova Snowden	Humanoid
9299	Gaeriyan	Humanoid
9316	Wenikee Boltbucket	Humanoid
9317	Rilli Greasygob	Humanoid
9318	Incendosaur	Beast
9319	Houndmaster Grebmar	Humanoid
9336	Boss Copperplug	Humanoid
9356	Innkeeper Shul'kar	Humanoid
9376	Blazerunner	Elemental
9377	Swirling Vortex	Elemental
9396	Ground Pounder	Elemental
9397	Living Storm	Elemental
9398	Twilight's Hammer Executioner	Humanoid
9416	Scarshield Worg	Beast
9417	Sleeping Dragon	Dragonkin
9436	Spawn of Bael'Gar	Not specified
9437	Dark Keeper Vorfalk	Humanoid
9438	Dark Keeper Bethek	Humanoid
9439	Dark Keeper Uggel	Humanoid
9441	Dark Keeper Zimrel	Humanoid
9442	Dark Keeper Ofgut	Humanoid
9443	Dark Keeper Pelver	Humanoid
9445	Dark Guard	Humanoid
9447	Scarlet Warder	Humanoid
9448	Scarlet Praetorian	Humanoid
9449	Scarlet Cleric	Humanoid
9450	Scarlet Curate	Humanoid
9451	Scarlet Archmage	Humanoid
9452	Scarlet Enchanter	Humanoid
9453	Aquementas	Elemental
9454	Xavathras	Demon
9456	Warlord Krom'zar	Humanoid
9457	Horde Defender	Humanoid
9458	Darkspear Hunter	Humanoid
9459	Cyrus Therepentous	Dragonkin
9460	Gadgetzan Bruiser	Humanoid
9461	Frenzied Black Drake	Dragonkin
9462	Chieftain Bloodmaw	Humanoid
9464	Overlord Ror	Humanoid
9465	Golhine the Hooded	Humanoid
9467	Miblon Snarltooth	Humanoid
9476	Watchman Doomgrip	Humanoid
9477	Cloned Ooze	Not specified
9496	Gorishi Egg	Not specified
9498	Gorishi Grub	Not specified
9499	Plugger Spazzring	Humanoid
9500	Mistress Nagmara	Demon
9501	Innkeeper Adegwa	Humanoid
9502	Phalanx	Elemental
9503	Private Rocknot	Humanoid
9516	Lord Banehollow	Demon
9517	Shadow Lord Fel'dan	Humanoid
9518	Rakaiah	Demon
9520	Grark Lorkrub	Humanoid
9521	Enraged Felbat	Beast
9522	Blackrock Ambusher	Humanoid
9523	Kolkar Stormseer	Humanoid
9524	Kolkar Invader	Humanoid
9525	Freewind Brave	Humanoid
9526	Enraged Gryphon	Beast
9527	Enraged Hippogryph	Beast
9528	Arathandris Silversky	Humanoid
9529	Maybess Riverbreeze	Humanoid
9536	Maxwort Uberglint	Humanoid
9537	Hurley Blackbreath	Humanoid
9538	High Executioner Nuzrak	Humanoid
9539	Shadow of Lexlort	Humanoid
9540	Enohar Thunderbrew	Humanoid
9541	Blackbreath Crony	Humanoid
9542	Franclorn's Spirit	Humanoid
9543	Ribbly Screwspigot	Humanoid
9544	Yuka Screwspigot	Humanoid
9545	Grim Patron	Humanoid
9546	Raschal the Courier	Humanoid
9547	Guzzling Patron	Humanoid
9548	Cawind Trueaim	Humanoid
9549	Borand	Humanoid
9550	Furmund	Humanoid
9551	Starn	Humanoid
9552	Zanara	Humanoid
9553	Nadia Vernon	Humanoid
9554	Hammered Patron	Humanoid
9555	Mu'uta	Humanoid
9556	Felhound Minion	Demon
9557	[UNUSED] dun garok test	Humanoid
9558	Grimble	Humanoid
9559	Grizzlowe	Humanoid
9560	Marshal Maxwell	Humanoid
9561	Jalinda Sprig	Humanoid
9562	Helendis Riverhorn	Humanoid
9563	Ragged John	Humanoid
9564	Frezza	Humanoid
9565	Mayara Brightwing	Humanoid
9566	Zapetta	Humanoid
9567	Test Stable Master	Humanoid
9568	Overlord Wyrmthalak	Dragonkin
9576	Stormwind Talent Master	Humanoid
9577	[UNUSED] Gorilla Test	Beast
9578	Ironforge Talent Master	Humanoid
9579	Darnassus Talent Master	Humanoid
9580	Orgrimmar Talent Master	Humanoid
9581	Thunder Bluff Talent Master	Humanoid
9582	Undercity Talent Master	Humanoid
9583	Bloodaxe Veteran	Humanoid
9584	Jalane Ayrole	Humanoid
9596	Bannok Grimaxe	Humanoid
9598	Arei	Elemental
9599	Arei Transformed	Elemental
9600	Parrot	Critter
9601	Treant Spirit	Elemental
9602	Hahk'Zor	Humanoid
9604	Gorgon'och	Humanoid
9605	Blackrock Raider	Humanoid
9616	Laris Geardawdle	Humanoid
9617	[UNUSED] Eyan Mulcom	Humanoid
9618	Karna Remtravel	Humanoid
9619	Torwa Pathfinder	Humanoid
9620	Dreka'Sur	Humanoid
9621	Gargantuan Ooze	Not specified
9622	U'cha	Beast
9623	A-Me 01	Mechanical
9636	Kireena	Humanoid
9637	Scorching Totem	Totem
9656	Tiny Walking Bomb	Non-combat Pet
9657	Lil' Smoky	Non-combat Pet
9658	Distract Test	Critter
9659	Unkillable Test Dummy	Humanoid
9660	Agnar Beastamer	Humanoid
9662	Sprite Darter Hatchling	Non-combat Pet
9676	Tink Sprocketwhistle	Humanoid
9677	Ograbisi	Humanoid
9678	Shill Dinger	Humanoid
9679	Tobias Seecher	Humanoid
9680	Crest Killer	Humanoid
9681	Jaz	Humanoid
9682	Marshal Reginald Windsor	Humanoid
9683	Lar'korwi Mate	Beast
9684	Lar'korwi	Beast
9686	[PH] TESTTAUREN	Humanoid
9687	Windwall Totem	Totem
9688	Windwall Totem II	Totem
9689	Windwall Totem III	Totem
9690	Ember Worg	Beast
9691	Venomtip Scorpid	Beast
9692	Bloodaxe Raider	Humanoid
9693	Bloodaxe Evoker	Humanoid
9694	Slavering Ember Worg	Beast
9695	Deathlash Scorpid	Beast
9696	Bloodaxe Worg	Beast
9697	Giant Ember Worg	Beast
9698	Firetail Scorpid	Beast
9699	Fire Beetle	Critter
9700	Lava Crab	Critter
9701	Spire Scorpid	Beast
9702	Grurk	Humanoid
9703	Il'thurk	Humanoid
9704	Lumurk	Humanoid
9705	Illusionary Dreamwatcher	Dragonkin
9706	Yorba Screwspigot	Humanoid
9707	Scarshield Portal	Not specified
9708	Burning Imp	Demon
9716	Bloodaxe Warmonger	Humanoid
9717	Bloodaxe Summoner	Humanoid
9718	Ghok Bashguud	Humanoid
9736	Quartermaster Zigris	Humanoid
9776	Flamekin Spitter	Demon
9777	Flamekin Sprite	Demon
9778	Flamekin Torcher	Demon
9779	Flamekin Rager	Demon
9796	Galgar	Humanoid
9816	Pyroguard Emberseer	Elemental
9817	Blackhand Dreadweaver	Humanoid
9818	Blackhand Summoner	Humanoid
9819	Blackhand Veteran	Humanoid
9820	[UNUSED] [PH] Cheese Servant Floh	Humanoid
9836	Mathredis Firestar	Humanoid
9837	Lithilia	Humanoid
9856	Auctioneer Grimful	Humanoid
9857	Auctioneer Grizzlin	Humanoid
9858	Auctioneer Kresky	Humanoid
9859	Auctioneer Lympkin	Humanoid
9860	Salia	Demon
9861	Moora	Demon
9862	Jaedenar Legionnaire	Demon
9876	Locheed	Humanoid
9877	Prince Xavalis	Demon
9878	Entropic Beast	Elemental
9879	Entropic Horror	Elemental
9896	World Stable Master	Humanoid
9916	Jarquia	Humanoid
9936	Corrupted Kitten	Non-combat Pet
9937	Common Kitten	Beast
9938	Magmus	Giant
9956	Shadowforge Flame Keeper	Humanoid
9976	Tharlidun	Humanoid
9977	Sylista	Humanoid
9978	Wesley	Humanoid
9979	Sarah Goode	Humanoid
9980	Shelby Stoneflint	Humanoid
9981	Sikwa	Humanoid
9982	Penny	Humanoid
9983	Kelsuwa	Humanoid
9984	Ulbrek Firehand	Humanoid
9985	Laziphus	Humanoid
9986	Shyrka Wolfrunner	Humanoid
9987	Shoja'my	Humanoid
9988	Xon'cha	Humanoid
9989	Lina Hearthstove	Humanoid
9990	Lanti'gah	Humanoid
9996	Winna Hazzard	Humanoid
9997	Spraggle Frock	Humanoid
9998	Shizzle	Humanoid
9999	Ringo	Humanoid
10000	Arugal	Humanoid
10016	Tainted Rat	Critter
10017	Tainted Cockroach	Critter
10036	Brackenwall Enforcer	Humanoid
10037	Lakeshire Guard	Humanoid
10038	Night Watch Guard	Humanoid
10040	Gorishi Hive Guard	Not specified
10041	Gorishi Hive Queen	Not specified
10042	Corrupted Saber	Beast
10043	Ribbly's Crony	Humanoid
10044	[PH] Alex's Raid Testing Peon	Humanoid
10045	Kirk Maxwell	Humanoid
10046	Bethaine Flinthammer	Humanoid
10047	Michael	Humanoid
10048	Gereck	Humanoid
10049	Hekkru	Humanoid
10050	Seikwa	Humanoid
10051	Seriadne	Humanoid
10052	Maluressian	Humanoid
10053	Anya Maulray	Humanoid
10054	Bulrug	Humanoid
10055	Morganus	Humanoid
10056	Alassin	Humanoid
10057	Theodore Mont Claire	Humanoid
10058	Greth	Humanoid
10059	Antarius	Humanoid
10060	Grimestack	Humanoid
10061	Killium Bouldertoe	Humanoid
10062	Steven Black	Humanoid
10063	Reggifuz	Humanoid
10076	High Priestess of Thaurissan	Humanoid
10077	Deathmaw	Beast
10078	Terrorspark	Demon
10079	Brave Moonhorn	Humanoid
10080	Sandarr Dunereaver	Humanoid
10081	Dustwraith	Humanoid
10082	Zerillis	Humanoid
10083	Rage Talon Flamescale	Dragonkin
10084	Rage Talon Whelp	Dragonkin
10085	Jaelysia	Humanoid
10086	Hesuwa Thunderhorn	Humanoid
10088	Xao'tsu	Humanoid
10089	Silvaria	Humanoid
10090	Belia Thundergranite	Humanoid
10096	High Justice Grimstone	Humanoid
10116	Slave	Humanoid
10117	Tortured Slave	Undead
10118	Nessa Shadowsong	Humanoid
10119	Volchan	Giant
10120	Vault Warder	Elemental
10136	Chemist Fuely	Humanoid
10156	Scott's Test Dummy	Humanoid
10157	Moonkin Oracle	Humanoid
10158	Moonkin	Humanoid
10159	Young Moonkin	Humanoid
10160	Raging Moonkin	Humanoid
10161	Rookery Whelp	Dragonkin
10162	Lord Victor Nefarius	Dragonkin
10176	Kaltunk	Humanoid
10177	Spire Scarab	Beast
10178	Riding MechaStrider (Flourescent Green)	Mechanical
10179	Riding MechaStrider (Black)	Mechanical
10180	Unpainted Mechanostrider	Mechanical
10181	Lady Sylvanas Windrunner	Humanoid
10182	Rexxar	Humanoid
10183	Moonflare Totem	Totem
10184	Onyxia	Dragonkin
10196	General Colbatann	Dragonkin
10197	Mezzir the Howler	Humanoid
10198	Kashoch the Reaver	Giant
10199	Grizzle Snowpaw	Humanoid
10200	Rak'shiri	Beast
10201	Lady Hederine	Demon
10202	Azurous	Dragonkin
10203	Berylgos	Dragonkin
10204	Misha	Beast
10216	Gubber Blump	Humanoid
10217	Flame Buffet Totem	Totem
10218	Superior Healing Ward	Not specified
10219	Gwennyth Bly'Leggonde	Humanoid
10220	Halycon	Beast
10221	Bloodaxe Worg Pup	Beast
10236	Wep	Humanoid
10237	Yor	Humanoid
10238	Staggon	Humanoid
10239	Tepolar	Humanoid
10256	[UNUSED] World Weapon Master Trainer	Humanoid
10257	Bijou	Humanoid
10258	Rookery Guardian	Dragonkin
10259	Worg Pup	Beast
10260	Kibler	Humanoid
10261	Burning Felhound	Demon
10262	Opus	Beast
10263	Burning Felguard	Demon
10264	Solakar Flamewreath	Dragonkin
10265	UNUSED [PH] Flamewreath Guard	Dragonkin
10266	Ug'thok	Humanoid
10267	Tinkee Steamboil	Humanoid
10268	Gizrul the Slavener	Beast
10276	Rotgath Stonebeard	Humanoid
10277	Groum Stonebeard	Humanoid
10278	Thrag Stonehoof	Humanoid
10290	Captured Felwood Ooze	Not specified
10291	Krysteea	Humanoid
10292	Rombulus Frostmoon	Humanoid
10293	Dulciea Frostmoon	Humanoid
10294	Malakar Frostmoon	Humanoid
10295	Jennail Mooncaller	Humanoid
10296	Vaelan	Dragonkin
10297	Gerratys Nightrunner	Humanoid
10298	Traelion Shadewhisper	Humanoid
10299	Scarshield Infiltrator	Humanoid
10300	Ranshalla	Humanoid
10301	Jaron Stoneshaper	Humanoid
10302	Krakle	Humanoid
10303	Storm Shadowhoof	Humanoid
10304	Aurora Skycaller	Humanoid
10305	Umi Rumplesnicker	Humanoid
10306	Trull Failbane	Humanoid
10307	Witch Doctor Mau'ari	Humanoid
10316	Blackhand Incarcerator	Humanoid
10317	Blackhand Elite	Humanoid
10318	Blackhand Assassin	Humanoid
10319	Blackhand Iron Guard	Humanoid
10321	Emberstrife	Dragonkin
10322	Riding Tiger (White)	Beast
10323	Murkdeep	Humanoid
10336	Riding Tiger (Leopard)	Beast
10337	Riding Tiger (Orange)	Beast
10338	Riding Tiger (Gold)	Beast
10339	Gyth	Dragonkin
10340	Vaelastrasz the Red	Dragonkin
10356	Bayne	Demon
10357	Ressan the Needler	Beast
10358	Fellicent's Shade	Undead
10359	Sri'skulk	Beast
10360	Kergul Bloodaxe	Humanoid
10361	Gruul Darkblade	Humanoid
10362	[UNUSED] Gethuxxuz	Humanoid
10363	General Drakkisath	Dragonkin
10364	Yaelika Farclaw	Humanoid
10365	[UNUSED] Yillixa	Humanoid
10366	Rage Talon Dragon Guard	Dragonkin
10367	Shrye Ragefist	Humanoid
10368	[UNUSED] Dat'xus	Humanoid
10369	Trayexir	Humanoid
10370	[UNUSED] Xur'gyl	Humanoid
10371	Rage Talon Captain	Dragonkin
10372	Rage Talon Fire Tongue	Dragonkin
10373	Xabraxxis	Demon
10374	Spire Spider	Beast
10375	Spire Spiderling	Beast
10376	Crystal Fang	Beast
10377	Elu	Humanoid
10378	Omusa Thunderhorn	Humanoid
10379	Altsoba Ragetotem	Humanoid
10380	Sanuye Runetotem	Humanoid
10381	Ravaged Cadaver	Undead
10382	Mangled Cadaver	Undead
10383	Broken Cadaver	Undead
10384	Spectral Citizen	Undead
10385	Ghostly Citizen	Undead
10387	Vengeful Phantom	Undead
10388	Spiteful Phantom	Undead
10389	Wrath Phantom	Undead
10390	Skeletal Guardian	Undead
10391	Skeletal Berserker	Undead
10393	Skul	Undead
10394	Black Guard Sentry	Undead
10395	Black Guard Warrior	Undead
10397	Black Guard Executioner	Undead
10398	Thuzadin Shadowcaster	Humanoid
10399	Thuzadin Acolyte	Humanoid
10400	Thuzadin Necromancer	Humanoid
10401	[UNUSED] Thuzadin Shadow Lord	Humanoid
10402	[UNUSED] Cannibal Wight	Undead
10403	[UNUSED] Devouring Wight	Undead
10404	[UNUSED] Fetid Wight	Undead
10405	Plague Ghoul	Undead
10406	Ghoul Ravener	Undead
10407	Fleshflayer Ghoul	Undead
10408	Rockwing Gargoyle	Undead
10409	Rockwing Screecher	Undead
10411	Eye of Naxxramas	Undead
10412	Crypt Crawler	Undead
10413	Crypt Beast	Undead
10414	Patchwork Horror	Undead
10415	Ash'ari Crystal	Not specified
10416	Bile Spewer	Undead
10417	Venom Belcher	Undead
10418	Crimson Guardsman	Humanoid
10419	Crimson Conjuror	Humanoid
10420	Crimson Initiate	Humanoid
10421	Crimson Defender	Humanoid
10422	Crimson Sorcerer	Humanoid
10423	Crimson Priest	Humanoid
10424	Crimson Gallant	Humanoid
10425	Crimson Battle Mage	Humanoid
10426	Crimson Inquisitor	Humanoid
10427	Pao'ka Swiftmountain	Humanoid
10428	Motega Firemane	Humanoid
10429	Warchief Rend Blackhand	Humanoid
10430	The Beast	Beast
10431	Gregor Greystone	Humanoid
10432	Vectus	Undead
10433	Marduk Blackpool	Undead
10435	Magistrate Barthilas	Undead
10436	Baroness Anastari	Undead
10437	Nerub'enkan	Undead
10438	Maleki the Pallid	Humanoid
10439	Ramstein the Gorger	Undead
10440	Baron Rivendare	Undead
10441	Plagued Rat	Critter
10442	Chromatic Whelp	Dragonkin
10443	[UNUSED] Gustav Montague	Humanoid
10444	[UNUSED] Mallory Welsh	Humanoid
10445	Selina Dourman	Humanoid
10446	[UNUSED] Elliott Jacks	Humanoid
10447	Chromatic Dragonspawn	Dragonkin
10448	[UNUSED] Rachael Vaccar	Humanoid
10449	Emily Vaccar	Humanoid
10450	[UNUSED] Paul Burges	Humanoid
10451	Sarah Arello	Humanoid
10452	Farbrahm Steelfist	Humanoid
10453	Grimbur Flintaxe	Humanoid
10454	Filliwick Featherfizz	Humanoid
10455	Binny Springblade	Humanoid
10456	Prynne	Humanoid
10459	Rend on Drake Visual	Dragonkin
10460	Prospector Ironboot	Humanoid
10461	Plagued Insect	Critter
10463	Shrieking Banshee	Undead
10464	Wailing Banshee	Undead
10466	Styleen Silvercart	Humanoid
10467	Mana Tide Totem	Totem
10468	Felnok Steelspring	Humanoid
10469	Scholomance Adept	Humanoid
10470	Scholomance Neophyte	Humanoid
10471	Scholomance Acolyte	Humanoid
10472	Scholomance Occultist	Humanoid
10473	Scholomance Shadowcaster	Humanoid
10475	Scholomance Student	Humanoid
10476	Scholomance Necrolyte	Humanoid
10477	Scholomance Necromancer	Humanoid
10478	Splintered Skeleton	Undead
10479	Skulking Corpse	Undead
10480	Unstable Corpse	Undead
10481	Reanimated Corpse	Undead
10482	Risen Lackey	Undead
10483	Risen Flayer	Undead
10484	Risen Terror	Undead
10485	Risen Aberration	Undead
10486	Risen Warrior	Undead
10487	Risen Protector	Undead
10488	Risen Construct	Undead
10489	Risen Guard	Undead
10491	Risen Bonewarder	Undead
10492	Risen Shadowmage	Undead
10493	Risen Sorcerer	Undead
10494	Decrepit Ghoul	Undead
10495	Diseased Ghoul	Undead
10497	Ragged Ghoul	Undead
10498	Spectral Tutor	Undead
10499	Spectral Researcher	Undead
10500	Spectral Teacher	Undead
10502	Lady Illucia Barov	Undead
10503	Jandice Barov	Undead
10504	Lord Alexei Barov	Undead
10505	Instructor Malicia	Humanoid
10506	Kirtonos the Herald	Undead
10507	The Ravenian	Undead
10508	Ras Frostwhisper	Undead
10509	Jed Runewatcher	Humanoid
10510	Plagued Slime	Critter
10516	The Unforgiven	Undead
10536	Plagued Maggot	Critter
10537	Cliffwatcher Longhorn	Humanoid
10538	Vaelastrasz	Dragonkin
10539	Hagar Lightninghoof	Humanoid
10540	Vol'jin	Humanoid
10541	Krakle's Thermometer	Critter
10556	Lazy Peon	Humanoid
10557	Flametongue Totem IV	Totem
10558	Hearthsinger Forresten	Undead
10559	Lady Vespia	Humanoid
10577	Crypt Scarab	Beast
10578	Bom'bay	Humanoid
10579	Kirtonos the Herald (Spell Visual)	Undead
10580	Fetid Zombie	Undead
10581	Young Arikara	Beast
10582	Dog	Critter
10583	Gryfe	Humanoid
10584	Urok Doomhowl	Humanoid
10596	Mother Smolderweb	Beast
10598	Smolderweb Hatchling	Beast
10599	Hulfnar Stonetotem	Humanoid
10600	Thontek Rumblehoof	Humanoid
10601	Urok Enforcer	Humanoid
10602	Urok Ogre Magus	Humanoid
10603	Hallucination	Humanoid
10604	Huntress Nhemai	Humanoid
10605	Scarlet Medic	Humanoid
10606	Huntress Yaeliura	Humanoid
10607	[UNUSED] Siralnaya	Not specified
10608	Scarlet Priest	Humanoid
10610	Angus	Humanoid
10611	Shorty	Humanoid
10612	Guard Wachabe	Humanoid
10616	Supervisor Raelen	Humanoid
10617	Galak Messenger	Humanoid
10618	Rivern Frostwind	Humanoid
10619	Glacier	Beast
10620	TEST NPC - DBUCKLER	Humanoid
10636	Pack Kodo	Beast
10637	Malyfous Darkhammer	Humanoid
10638	Kanati Greycloud	Humanoid
10639	Rorgish Jowl	Humanoid
10640	Oakpaw	Humanoid
10641	Branch Snapper	Elemental
10642	Eck'alom	Elemental
10643	Mugglefin	Humanoid
10644	Mist Howler	Beast
10645	Thalia Amberhide	Humanoid
10646	Lakota Windsong	Humanoid
10647	Prince Raze	Demon
10648	Xavaric	Demon
10656	Guardian Felhunter	Demon
10657	Corrupted Cat	Beast
10658	Winna's Kitten	Beast
10659	Cobalt Whelp	Dragonkin
10660	Cobalt Broodling	Dragonkin
10661	Spell Eater	Dragonkin
10662	Spellmaw	Dragonkin
10663	Manaclaw	Dragonkin
10664	Scryer	Dragonkin
10665	Junior Apothecary Holland	Humanoid
10666	Gordo	Undead
10667	Chromie	Dragonkin
10668	Beaten Corpse	Humanoid
10676	Raider Jhash	Humanoid
10678	Plagued Hatchling	Dragonkin
10680	Summoned Blackhand Dreadweaver	Humanoid
10681	Summoned Blackhand Veteran	Humanoid
10682	Raider Kerr	Humanoid
10683	Rookery Hatcher	Dragonkin
10684	Remorseful Highborne	Undead
10685	Swine	Critter
10696	Refuge Pointe Defender	Humanoid
10697	Bile Slime	Not specified
10698	Summoned Zombie	Undead
10699	Carrion Scarab	Undead
10716	Belfry Bat	Critter
10717	Temporal Parasite	Beast
10718	Shahram	Not specified
10719	Herald of Thrall	Humanoid
10720	Galak Assassin	Humanoid
10721	Novice Warrior	Humanoid
10736	Unkillable Test Dummy 60 Mage	Humanoid
10737	Shy-Rotam	Beast
10738	High Chief Winterfall	Humanoid
10739	Mulgris Deepriver	Humanoid
10740	Awbee	Dragonkin
10741	Sian-Rotam	Beast
10742	Blackhand Dragon Handler	Humanoid
10756	Scalding Elemental	Elemental
10757	Boiling Elemental	Elemental
10758	Grimtotem Bandit	Humanoid
10759	Grimtotem Stomper	Humanoid
10760	Grimtotem Geomancer	Humanoid
10761	Grimtotem Reaver	Humanoid
10762	Blackhand Thug	Humanoid
10776	Pip Quickwit	Humanoid
10778	Janice Felstone	Undead
10779	Infected Squirrel	Critter
10780	Infected Deer	Critter
10781	Royal Overseer Bauhaus	Humanoid
10782	Royal Factor Bathrilor	Humanoid
10783	Orb of Deception (Orc, Male)	Humanoid
10784	Orb of Deception (Orc, Female)	Humanoid
10785	Orb of Deception (Tauren, Male)	Humanoid
10786	Orb of Deception (Tauren, Female)	Humanoid
10787	Orb of Deception (Troll, Male)	Humanoid
10788	Orb of Deception (Troll, Female)	Humanoid
10789	Orb of Deception (Undead, Male)	Humanoid
10790	Orb of Deception (Undead, Female)	Humanoid
10791	Orb of Deception (Dwarf, Male)	Humanoid
10792	Orb of Deception (Dwarf, Female)	Humanoid
10793	Orb of Deception (Gnome, Male)	Humanoid
10794	Orb of Deception (Gnome, Female)	Humanoid
10795	Orb of Deception (Human, Male)	Humanoid
10796	Orb of Deception (Human, Female)	Humanoid
10797	Orb of Deception (NightElf, Male)	Humanoid
10798	Orb of Deception (Nightelf, Female)	Humanoid
10799	Warosh	Humanoid
10800	Warosh the Redeemed	Humanoid
10801	Jabbering Ghoul	Undead
10802	Hitah'ya the Keeper	Humanoid
10803	Rifleman Wheeler	Humanoid
10804	Rifleman Middlecamp	Humanoid
10805	Spotter Klemmy	Humanoid
10806	Ursius	Beast
10807	Brumeran	Beast
10808	Timmy the Cruel	Undead
10809	Stonespine	Undead
10810	[UNUSED] Deathcaller Majestis	Undead
10811	Archivist Galford	Humanoid
10812	Grand Crusader Dathrohan	Humanoid
10813	Balnazzar	Demon
10814	Chromatic Elite Guard	Dragonkin
10816	Wandering Skeleton	Undead
10817	Duggan Wildhammer	Humanoid
10818	Death Knight Soulbearer	Undead
10819	Baron Bloodbane	Undead
10820	Duke Ragereaver	Undead
10821	Hed'mush the Rotting	Undead
10822	Warlord Thresh'jin	Humanoid
10823	Zul'Brin Warpbranch	Humanoid
10824	Ranger Lord Hawkspear	Humanoid
10825	Gish the Unmoving	Undead
10826	Lord Darkscythe	Undead
10827	Deathspeaker Selendre	Humanoid
10828	High General Abbendis	Humanoid
10836	Farmer Dalson	Undead
10837	High Executor Derrington	Humanoid
10838	Commander Ashlam Valorfist	Humanoid
10839	Argent Officer Garush	Humanoid
10840	Argent Officer Pureheart	Humanoid
10856	Argent Quartermaster Hasana	Humanoid
10857	Argent Quartermaster Lightspark	Humanoid
10876	Undead Scarab	Undead
10877	Courier Hammerfall	Humanoid
10878	Herald Moonstalker	Humanoid
10879	Harbinger Balthazad	Humanoid
10880	Warcaller Gorlach	Humanoid
10881	Bluff Runner Windstrider	Humanoid
10882	Arikara	Beast
10896	Arnak Grimtotem	Humanoid
10897	Sindrayl	Humanoid
10898	Blackhand Armorsmith	Humanoid
10899	Goraluk Anvilcrack	Humanoid
10901	Lorekeeper Polkelt	Undead
10902	Andorhal Tower One	Not specified
10903	Andorhal Tower Two	Not specified
10904	Andorhal Tower Three	Not specified
10905	Andorhal Tower Four	Not specified
10916	Winterfall Runner	Humanoid
10917	Aurius	Humanoid
10918	Lorax	Demon
10919	Shatterspear Troll	Humanoid
10920	Kelek Skykeeper	Humanoid
10921	Taronn Redfeather	Humanoid
10922	Greta Mosshoof	Humanoid
10923	Tenell Leafrunner	Humanoid
10924	Ivy Leafrunner	Humanoid
10925	Rotting Worm	Not specified
10926	Pamela Redpath	Undead
10927	Marlene Redpath	Undead
10928	Succubus Minion	Demon
10929	Haleh	Dragonkin
10930	Dargh Trueaim	Humanoid
10936	Joseph Redpath	Undead
10937	Captain Redpath	Undead
10938	Redpath the Corrupted	Undead
10939	Marduk the Black	Undead
10940	Ghost of the Past	Undead
10941	Wizlo Bearingshiner	Humanoid
10942	Nessy	Beast
10943	Decrepit Guardian	Undead
10944	Davil Lightfire	Undead
10945	Davil Crokford	Undead
10946	Horgus the Ravager	Undead
10947	Darrowshire Betrayer	Undead
10948	Darrowshire Defender	Undead
10949	Silver Hand Disciple	Undead
10950	Redpath Militia	Undead
10951	Marauding Corpse	Undead
10952	Marauding Skeleton	Undead
10953	Servant of Horgus	Undead
10954	Bloodletter	Undead
10955	Summoned Water Elemental	Elemental
10956	Naga Siren	Humanoid
10976	Jeziba	Humanoid
10977	Quixxil	Humanoid
10978	Legacki	Humanoid
10979	Scarlet Hound	Beast
10980	Umi's Mechanical Yeti	Humanoid
10981	Frostwolf	Beast
10982	Whitewhisker Vermin	Humanoid
10983	Winterax Troll	Humanoid
10984	Winterax Berserker	Humanoid
10985	Ice Giant	Giant
10986	Snowblind Harpy	Humanoid
10987	Irondeep Trogg	Humanoid
10988	Kodo Spirit	Beast
10989	Blizzard Elemental	Elemental
10990	Alterac Ram	Beast
10991	Wildpaw Gnoll	Humanoid
10992	Enraged Panther	Beast
10993	Twizwick Sprocketgrind	Humanoid
10996	Fallen Hero	Undead
10997	Cannon Master Willey	Humanoid
11016	Captured Arko'narin	Humanoid
11017	Roxxik	Humanoid
11018	Arko'narin	Humanoid
11019	Jessir Moonbow	Humanoid
11020	Remains of Trey Lightforge	Humanoid
11021	Riding Tiger (Winterspring)	Beast
11022	Alexi Barov	Humanoid
11023	Weldon Barov	Humanoid
11024	Della	Beast
11025	Mukdrak	Humanoid
11026	Sprite Jumpsprocket	Humanoid
11027	Illusory Wraith	Undead
11028	Jemma Quikswitch	Humanoid
11029	Trixie Quikswitch	Humanoid
11030	Mindless Undead	Undead
11031	Franklin Lloyd	Humanoid
11032	Malor the Zealous	Humanoid
11033	Smokey LaRue	Humanoid
11034	Lord Maxwell Tyrosus	Humanoid
11035	Betina Bigglezink	Humanoid
11036	Leonid Barthalomew the Revered	Humanoid
11037	Jenna Lemkenilli	Humanoid
11038	Caretaker Alen	Humanoid
11039	Duke Nicholas Zverenhoff	Humanoid
11040	Watcher Brownell	Humanoid
11041	Milla Fairancora	Humanoid
11042	Sylvanna Forestmoon	Humanoid
11043	Crimson Monk	Humanoid
11044	Doctor Martin Felben	Humanoid
11045	Burns	Humanoid
11046	Whuut	Humanoid
11047	Kray	Humanoid
11048	Victor Ward	Humanoid
11049	Rhiannon Davis	Humanoid
11050	Trianna	Humanoid
11051	Vhan	Humanoid
11052	Timothy Worthington	Humanoid
11053	High Priestess MacDonnell	Humanoid
11054	Crimson Rifleman	Humanoid
11055	Shadow Priestess Vandis	Humanoid
11056	Alchemist Arbington	Humanoid
11057	Apothecary Dithers	Humanoid
11058	Ezra Grimm	Undead
11063	Carlin Redpath	Humanoid
11064	Darrowshire Spirit	Undead
11065	Thonys Pillarstone	Humanoid
11066	Jhag	Humanoid
11067	Malcomb Wynn	Humanoid
11068	Betty Quin	Humanoid
11069	Jenova Stoneshield	Humanoid
11070	Lalina Summermoon	Humanoid
11071	Mot Dawnstrider	Humanoid
11072	Kitta Firewind	Humanoid
11073	Annora	Humanoid
11074	Hgarth	Humanoid
11075	Cauldron Lord Bilemaw	Undead
11076	Cauldron Lord Razarch	Undead
11077	Cauldron Lord Malvinious	Undead
11078	Cauldron Lord Soulwrath	Undead
11079	Wynd Nightchaser	Humanoid
11080	[PH[ Combat Tester	Humanoid
11081	Faldron	Humanoid
11082	Stratholme Courier	Undead
11083	Darianna	Humanoid
11084	Tarn	Humanoid
11096	Randal Worth	Humanoid
11097	Drakk Stonehand	Humanoid
11098	Hahrana Ironhide	Humanoid
11099	Argent Guard	Humanoid
11100	Mana Tide Totem II	Totem
11101	Mana Tide Totem III	Totem
11102	Argent Rider	Humanoid
11103	Innkeeper Lyshaerya	Humanoid
11104	Shelgrayn	Humanoid
11105	Aboda	Humanoid
11106	Innkeeper Sikewa	Humanoid
11116	Innkeeper Abeqwa	Humanoid
11117	Awenasa	Humanoid
11118	Innkeeper Vizzie	Humanoid
11119	Azzleby	Humanoid
11120	Crimson Hammersmith	Humanoid
11121	Black Guard Swordsmith	Undead
11122	Restless Soul	Not specified
11136	Freed Soul	Not specified
11137	Xai'ander	Humanoid
11138	Maethrya	Humanoid
11139	Yugrek	Humanoid
11140	Egan	Humanoid
11141	Spirit of Trey Lightforge	Undead
11142	Undead Postman	Undead
11143	Postmaster Malown	Undead
11144	Oracle Sphere	Not specified
11145	Myolor Sunderfury	Humanoid
11146	Ironus Coldsteel	Humanoid
11147	Green Mechanostrider	Mechanical
11148	Riding MechaStrider (Purple)	Mechanical
11149	Riding MechaStrider (Red/Blue)	Mechanical
11150	Riding MechaStrider (Icy Blue)	Mechanical
11151	Riding MechaStrider (Yellow/Green)	Mechanical
11152	The Scourge Cauldron	Not specified
11153	Riding Skeletal Horse (Red)	Undead
11154	Riding Skeletal Horse (Blue)	Undead
11155	Riding Skeletal Horse (Brown)	Undead
11156	Green Skeletal Warhorse	Undead
11176	Krathok Moltenfist	Humanoid
11177	Okothos Ironrager	Humanoid
11178	Borgosh Corebender	Humanoid
11179	Crystal Trigger	Undead
11180	Bloodvenom Post Brave	Humanoid
11181	Shi'alune	Beast
11182	Nixxrak	Humanoid
11183	Blixxrak	Humanoid
11184	Wixxrak	Humanoid
11185	Xizzer Fizzbolt	Humanoid
11186	Lunnix Sprocketslip	Humanoid
11187	Himmik	Humanoid
11188	Evie Whirlbrew	Humanoid
11189	Qia	Humanoid
11190	Everlook Bruiser	Humanoid
11191	Lilith the Lithe	Humanoid
11192	Kilram	Humanoid
11193	Seril Scourgebane	Humanoid
11194	Argent Defender	Humanoid
11195	Skeletal Black Warhorse	Undead
11196	Shatterspear Drummer	Humanoid
11197	Mindless Skeleton	Undead
11198	Draenei Exile	Humanoid
11199	Crimson Cannon	Mechanical
11200	Summoned Skeleton	Undead
11216	Eva Sarkhoff	Undead
11217	Lucien Sarkhoff	Undead
11218	Kerlonian Evershade	Humanoid
11219	Liladris Moonriver	Humanoid
11236	Blood Parrot	Non-combat Pet
11256	Manifestation of Water	Elemental
11257	Scholomance Handler	Humanoid
11258	Frail Skeleton	Undead
11259	Nataka Longhorn	Humanoid
11260	Northshire Peasant	Humanoid
11261	Doctor Theolen Krastinov	Humanoid
11262	Onyxian Whelp	Dragonkin
11263	Spectral Projection	Undead
11276	Azshara Sentinel	Humanoid
11277	Caer Darrow Citizen	Undead
11278	Magnus Frostwake	Undead
11279	Caer Darrow Guardsman	Undead
11280	Caer Darrow Cannoneer	Undead
11281	Caer Darrow Horseman	Undead
11282	Melia	Undead
11283	Sammy	Undead
11284	Dark Shade	Undead
11285	Rory	Undead
11286	Magistrate Marduke	Undead
11287	Baker Masterson	Undead
11288	Spectral Betrayer	Undead
11289	Spectral Defender	Undead
11290	Mossflayer Zombie	Undead
11291	Unliving Mossflayer	Undead
11292	Mossflayer Berserker	Undead
11296	Darrowshire Poltergeist	Undead
11316	Joseph Dirte	Undead
11317	Jinar'Zillen	Humanoid
11318	Ragefire Trogg	Humanoid
11319	Ragefire Shaman	Humanoid
11320	Earthborer	Beast
11321	Molten Elemental	Elemental
11322	Searing Blade Cultist	Humanoid
11323	Searing Blade Enforcer	Humanoid
11324	Searing Blade Warlock	Humanoid
11325	Panda Cub	Non-combat Pet
11326	Mini Diablo	Non-combat Pet
11327	Zergling	Non-combat Pet
11328	Eastvale Peasant	Humanoid
11337	[UNUSED] Hakkar Axe Thrower	Humanoid
11338	Hakkari Shadowcaster	Humanoid
11339	Hakkari Shadow Hunter	Humanoid
11340	Hakkari Blood Priest	Humanoid
11341	[UNUSED] Hakkar Berserker	Humanoid
11342	[UNUSED] Hakkar Warrior	Humanoid
11343	[UNUSED] Hakkar Warlord	Humanoid
11344	[UNUSED] Hakkar Blood Drinker	Humanoid
11345	[UNUSED] Hakkar Headhunter	Humanoid
11346	Hakkari Oracle	Humanoid
11347	Zealot Lor'Khan	Humanoid
11348	Zealot Zath	Humanoid
11349	[UNUSED] Gurubashi Hideskinner	Humanoid
11350	Gurubashi Axe Thrower	Humanoid
11351	Gurubashi Headhunter	Humanoid
11352	Gurubashi Berserker	Humanoid
11353	Gurubashi Blood Drinker	Humanoid
11354	[UNUSED] Gurubashi Warlord	Humanoid
11355	Gurubashi Warrior	Humanoid
11356	Gurubashi Champion	Humanoid
11357	Son of Hakkar	Beast
11358	[UNUSED] Daughter of Hakkar	Beast
11359	Soulflayer	Beast
11360	Zulian Cub	Beast
11361	Zulian Tiger	Beast
11364	[UNUSED] Zulian Tigress	Beast
11365	Zulian Panther	Beast
11366	[UNUSED] Zulian Matriarch	Beast
11367	[UNUSED] Zulian Patriarch	Beast
11368	Bloodseeker Bat	Beast
11369	[UNUSED] Hidden Bloodseeker	Beast
11370	Razzashi Broodwidow	Beast
11371	Razzashi Serpent	Beast
11372	Razzashi Adder	Beast
11373	Razzashi Cobra	Beast
11374	Hooktooth Frenzy	Beast
11375	[UNUSED] Zath	Beast
11376	[UNUSED] Lor'khan	Beast
11377	[UNUSED] Hak'tharr the Mindhunter	Beast
11378	Foreman Thazz'ril	Humanoid
11379	[UNUSED] Nik'reesh	Beast
11380	Jin'do the Hexxer	Humanoid
11381	Jin	Humanoid
11382	Bloodlord Mandokir	Humanoid
11383	High Priestess Hai'watna	Humanoid
11384	[UNUSED] Elder T'kashra	Humanoid
11385	[UNUSED] Mogwhi the Ruthless	Beast
11386	[UNUSED] Janook the Bladefury	Beast
11387	Sandfury Speaker	Humanoid
11388	Witherbark Speaker	Humanoid
11389	Bloodscalp Speaker	Humanoid
11390	Skullsplitter Speaker	Humanoid
11391	Vilebranch Speaker	Humanoid
11392	Audrey Vergara	Humanoid
11393	Josh Miller	Humanoid
11394	Lauren Preston	Humanoid
11395	Kevin Faulder	Humanoid
11396	Joelle McCarthy	Humanoid
11397	Nara Meideros	Humanoid
11398	Charisse Moonrunner	Humanoid
11399	Ashlyn Vor'lair	Humanoid
11400	Ann'rimor Falchi	Humanoid
11401	Priestess Alathea	Humanoid
11402	Jarvis Greenhammer	Humanoid
11403	Russle Hochstein	Humanoid
11404	Dillon Gregor	Humanoid
11405	Diana Battleheart	Humanoid
11406	High Priest Rohan	Humanoid
11407	Var'jun	Humanoid
11408	Watna	Humanoid
11409	Jo'bu	Humanoid
11410	Shal'vol	Humanoid
11411	Priestess Kara'van	Humanoid
11412	Danielle Koppen	Undead
11413	Vincent Wilfork	Humanoid
11414	Nicole Tarlow	Undead
11415	Amber Provost	Undead
11416	Thomas Brady	Humanoid
11437	Minor Infernal	Demon
11438	Bibbly F'utzbuckle	Humanoid
11439	Illusion of Jandice Barov	Undead
11440	Gordok Enforcer	Humanoid
11441	Gordok Brute	Humanoid
11442	Gordok Mauler	Humanoid
11443	Gordok Ogre-Mage	Humanoid
11444	Gordok Mage-Lord	Humanoid
11445	Gordok Captain	Humanoid
11446	Gordok Spirit	Undead
11447	Mushgog	Elemental
11448	Gordok Warlock	Humanoid
11449	[UNUSED] Gordok Battle Mage	Humanoid
11450	Gordok Reaver	Humanoid
11451	Wildspawn Satyr	Demon
11452	Wildspawn Rogue	Demon
11453	Wildspawn Trickster	Demon
11454	Wildspawn Betrayer	Demon
11455	Wildspawn Felsworn	Demon
11456	Wildspawn Shadowstalker	Demon
11457	Wildspawn Hellcaller	Demon
11458	Petrified Treant	Elemental
11459	Ironbark Protector	Elemental
11460	Alzzin's Minion	Demon
11461	Warpwood Guardian	Elemental
11462	Warpwood Treant	Elemental
11463	[UNUSED] Warpwood Scrabbler	Elemental
11464	Warpwood Tangler	Elemental
11465	Warpwood Stomper	Elemental
11466	Highborne Summoner	Undead
11467	Tsu'zee	Undead
11468	[UNUSED] Eldreth Lichling	Undead
11469	Eldreth Seether	Undead
11470	Eldreth Sorcerer	Undead
11471	Eldreth Apparition	Undead
11472	Eldreth Spirit	Undead
11473	Eldreth Spectre	Undead
11474	Eldreth Wraith	Undead
11475	Eldreth Phantasm	Undead
11476	Skeletal Highborne	Undead
11477	Rotting Highborne	Undead
11478	[UNUSED] Mana Beast	Elemental
11479	Arcane Horror	Elemental
11480	Arcane Aberration	Elemental
11481	[UNUSED] Arcane Terror	Elemental
11483	Mana Remnant	Elemental
11484	Residual Monstrosity	Elemental
11486	Prince Tortheldrin	Humanoid
11487	Magister Kalendris	Undead
11488	Illyanna Ravenoak	Undead
11489	Tendris Warpwood	Elemental
11490	Zevrim Thornhoof	Demon
11491	Old Ironbark	Elemental
11492	Alzzin the Wildshaper	Demon
11493	[UNUSED] Sentius	Elemental
11494	Alzinn Trigger	Not specified
11495	[UNUSED] Avidus	Elemental
11496	Immol'thar	Demon
11497	The Razza	Beast
11498	Skarr the Unbreakable	Humanoid
11499	[UNUSED] Commander Gormaul	Humanoid
11500	[UNUSED] Majordomo Bagrosh	Humanoid
11501	King Gordok	Humanoid
11502	Ragnaros	Elemental
11516	Timbermaw Warder	Humanoid
11517	Oggleflint	Humanoid
11518	Jergosh the Invoker	Humanoid
11519	Bazzalan	Demon
11520	Taragaman the Hungerer	Humanoid
11521	Kodo Apparition	Beast
11536	Quartermaster Miranda Breechlock	Humanoid
11537	TEST GEAR PALADIN	Humanoid
11538	TEST GEAR WARRIOR	Humanoid
11539	TEST GEAR HUNTER	Humanoid
11540	TEST GEAR MAGE	Humanoid
11541	TEST GEAR WARLOCK	Humanoid
11542	TEST GEAR DRUID	Humanoid
11543	TEST GEAR SHAMAN	Humanoid
11544	TEST GEAR PRIEST	Humanoid
11545	TEST GEAR ROGUE	Humanoid
11546	Jack Sterling	Humanoid
11547	Skeletal Scholomance Student	Undead
11548	Loh'atu	Humanoid
11549	Austin Burwell	Humanoid
11550	Taylor Burwell	Humanoid
11551	Necrofiend	Undead
11552	Timbermaw Mystic	Humanoid
11553	Timbermaw Woodbender	Humanoid
11554	Grazle	Humanoid
11555	Gorn One Eye	Humanoid
11556	Salfa	Humanoid
11557	Meilosh	Humanoid
11558	Kernda	Humanoid
11559	Outcast Necromancer	Humanoid
11560	Magrami Spectre	Undead
11561	Undead Ravager	Undead
11562	Drysnap Crawler	Humanoid
11563	Drysnap Pincer	Humanoid
11564	Gizelton Caravan Kodo	Beast
11576	Whirlwind Ripper	Elemental
11577	Whirlwind Stormwalker	Elemental
11578	Whirlwind Shredder	Elemental
11579	Tempest	Elemental
11580	Kelemis the Lifeless	Undead
11581	Scarlet Assassin	Humanoid
11582	Scholomance Dark Summoner	Humanoid
11583	Nefarian	Dragonkin
11596	Smeed Scrabblescrew	Humanoid
11597	Cheveyo	Beast
11598	Risen Guardian	Undead
11599	Irondeep Geomancer UNUSED	Humanoid
11600	Irondeep Shaman	Humanoid
11601	Irondeep Cave Lurker UNUSED	Humanoid
11602	Irondeep Skullthumper	Humanoid
11603	Whitewhisker Digger	Humanoid
11604	Whitewhisker Geomancer	Humanoid
11605	Whitewhisker Overseer	Humanoid
11606	Whitewhisker Tunnel Rat	Humanoid
11608	Bardu Sharpeye	Humanoid
11609	Alexia Ironknife	Humanoid
11610	Kirsta Deepshadow	Humanoid
11611	Cavalier Durgen	Humanoid
11613	Huntsman Radley	Humanoid
11614	Bloodshot	Beast
11615	Mickey Levine	Humanoid
11616	Nathaniel Dumah	Humanoid
11617	Digger "The Wrench" Veriatus	Humanoid
11618	Archmage Antonio	Humanoid
11619	Merchant Bolden	Humanoid
11620	Spectral Marauder	Undead
11621	Spectral Corpse	Undead
11622	Rattlegore	Undead
11623	Scourge Summoning Crystal	Not specified
11624	Taiga Wisemane	Humanoid
11625	Cork Gizelton	Humanoid
11626	Rigger Gizelton	Humanoid
11627	Tamed Kodo	Beast
11628	Decaying Corpse	Undead
11629	Jessica Redpath	Humanoid
11636	Servant of Weldon Barov	Humanoid
11637	Servant of Alexi Barov	Humanoid
11656	Horde Peon	Humanoid
11657	Morloch	Humanoid
11658	Molten Giant	Giant
11659	Molten Destroyer	Giant
11660	[UNUSED] Molten Colossus	Giant
11661	Flamewaker	Humanoid
11662	Flamewaker Priest	Humanoid
11663	Flamewaker Healer	Humanoid
11664	Flamewaker Elite	Humanoid
11665	Lava Annihilator	Elemental
11666	Firewalker	Elemental
11667	Flameguard	Elemental
11668	Firelord	Elemental
11669	Flame Imp	Elemental
11670	[UNUSED] Flame Shrieker	Elemental
11671	Core Hound	Beast
11672	Core Rager	Beast
11673	Ancient Core Hound	Beast
11675	Snowblind Windcaller	Humanoid
11676	Fjordune the Greater	Giant
11677	Taskmaster Snivvle	Humanoid
11678	Snowblind Ambusher	Humanoid
11679	Winterax Witch Doctor	Humanoid
11680	Horde Scout	Humanoid
11681	Horde Deforester	Humanoid
11682	Horde Grunt	Humanoid
11683	Horde Shaman	Humanoid
11684	Warsong Shredder	Mechanical
11685	Maraudine Priest	Humanoid
11686	Ghostly Raider	Undead
11687	Ghostly Marauder	Undead
11688	Cursed Centaur	Humanoid
11689	Riding Kodo (Brown)	Beast
11690	Gnarlpine Instigator	Humanoid
11696	Chal Fairwind	Humanoid
11697	Mannoroc Lasher	Demon
11698	Hive'Ashi Stinger	Not specified
11699	Varian Wrynn	Humanoid
11700	Sarin Starlight	Humanoid
11701	Mor'vek	Humanoid
11702	Arin'sor	Humanoid
11703	Graw Cornerstone	Humanoid
11704	Kriss Goldenlight	Humanoid
11705	Rayan Dawnrisen	Humanoid
11706	Adon	Humanoid
11707	Joy Ar'nareth	Humanoid
11708	Coral Moongale	Humanoid
11709	Jareth Wildwoods	Humanoid
11710	Mirador	Beast
11711	Sentinel Aynasha	Humanoid
11712	Lilyn Darkriver	Humanoid
11713	Blackwood Tracker	Humanoid
11714	Marosh the Devious	Humanoid
11715	Talendria	Humanoid
11716	Celes Earthborne	Humanoid
11717	Bethan Bluewater	Humanoid
11718	Sar Browneye	Humanoid
11719	Navi Quickdraw	Humanoid
11720	Loruk Foreststrider	Humanoid
11721	Hive'Ashi Worker	Not specified
11722	Hive'Ashi Defender	Not specified
11723	Hive'Ashi Sandstalker	Not specified
11724	Hive'Ashi Swarmer	Not specified
11725	Hive'Zora Waywatcher	Not specified
11726	Hive'Zora Tunneler	Not specified
11727	Hive'Zora Wasp	Not specified
11728	Hive'Zora Reaver	Not specified
11729	Hive'Zora Hive Sister	Not specified
11730	Hive'Regal Ambusher	Not specified
11731	Hive'Regal Burrower	Not specified
11732	Hive'Regal Spitfire	Not specified
11733	Hive'Regal Slavemaker	Not specified
11734	Hive'Regal Hive Lord	Not specified
11735	Stonelash Scorpid	Beast
11736	Stonelash Pincer	Beast
11737	Stonelash Flayer	Beast
11738	Sand Skitterer	Beast
11739	Rock Stalker	Beast
11740	Dredge Striker	Beast
11741	Dredge Crusher	Beast
11742	Silt Grub	Beast
11743	Silt Devourer	Beast
11744	Dust Stormer	Elemental
11745	Cyclone Warrior	Elemental
11746	Desert Rumbler	Elemental
11747	Desert Rager	Elemental
11748	Samantha Swifthoof	Humanoid
11749	Feran Strongwind	Humanoid
11750	Ganoosh	Humanoid
11751	Rilan Howard	Humanoid
11752	Blaise Montgomery	Humanoid
11753	Gogo	Humanoid
11754	Meggi Peppinrocker	Humanoid
11755	Harlo Wigglesworth	Humanoid
11756	Quinn	Humanoid
11757	Umaron Stragarelm	Humanoid
11758	Andi Lynn	Humanoid
11776	Salome	Critter
11777	Shadowshard Rumbler	Elemental
11778	Shadowshard Smasher	Elemental
11779	Shadowshard Thunderer	Elemental
11780	Ambershard Rager	Elemental
11781	Ambershard Crusher	Elemental
11782	Ambershard Destroyer	Elemental
11783	Theradrim Shardling	Elemental
11784	Theradrim Guardian	Elemental
11785	Ambereye Basilisk	Beast
11786	Ambereye Reaver	Beast
11787	Rock Borer	Beast
11788	Rock Worm	Beast
11789	Deep Borer	Beast
11790	Putridus Satyr	Demon
11791	Putridus Trickster	Demon
11792	Putridus Shadowstalker	Demon
11793	Celebrian Dryad	Humanoid
11794	Sister of Celebrian	Humanoid
11795	Mylentha Riverbend	Humanoid
11796	Bessany Plainswind	Humanoid
11797	Moren Riverbend	Humanoid
11798	Bunthen Plainswind	Humanoid
11799	Tajarri	Humanoid
11800	Silva Fil'naveth	Humanoid
11801	Rabine Saturna	Humanoid
11802	Dendrite Starblaze	Humanoid
11803	Twilight Keeper Exeter	Humanoid
11804	Twilight Keeper Havunth	Humanoid
11805	Jarund Stoutstrider	Humanoid
11806	Sentinel Onaeya	Humanoid
11807	Tristane Shadowstone	Humanoid
11808	Grum Redbeard	Humanoid
11809	Danni Palewing	Humanoid
11810	Howin Kindfeather	Humanoid
11811	Narain Soothfancy	Humanoid
11812	Claira Kindfeather	Humanoid
11813	Kerr Ironsight	Humanoid
11814	Kali Remik	Humanoid
11815	Voriya	Humanoid
11816	Una Ji'ro	Humanoid
11817	Krah'ranik	Humanoid
11818	Orik'ando	Humanoid
11819	Jory Zaga	Humanoid
11820	Locke Okarr	Humanoid
11821	Darn Talongrip	Humanoid
11822	Moonglade Warden	Humanoid
11823	Vark Battlescar	Humanoid
11824	Erik Felixe	Humanoid
11825	Paige Felixe	Humanoid
11826	Kristy Grant	Humanoid
11827	Kimberly Grant	Humanoid
11828	Kelly Grant	Humanoid
11829	Fahrak	Humanoid
11830	Hakkari Priest	Humanoid
11831	Hakkari Witch Doctor	Humanoid
11832	Keeper Remulos	Humanoid
11833	Rahauro	Humanoid
11834	Maur Grimtotem	Humanoid
11835	Theodore Griffs	Humanoid
11836	Captured Rabid Thistle Bear	Beast
11837	Wildpaw Shaman	Humanoid
11838	Wildpaw Mystic	Humanoid
11839	Wildpaw Brute	Humanoid
11840	Wildpaw Alpha	Humanoid
11856	Kaya Flathoof	Humanoid
11857	Makaba Flathoof	Humanoid
11858	Grundig Darkcloud	Humanoid
11859	Doomguard	Demon
11860	Maggran Earthbinder	Humanoid
11861	Mor'rogal	Humanoid
11862	Tsunaman	Elemental
11863	Azore Aldamort	Humanoid
11864	Tammra Windfield	Humanoid
11865	Buliwyf Stonehand	Humanoid
11866	Ilyenia Moonfire	Humanoid
11867	Woo Ping	Humanoid
11868	Sayoc	Humanoid
11869	Ansekhwa	Humanoid
11870	Archibald	Humanoid
11871	Grinning Dog	Beast
11872	Myranda the Hag	Humanoid
11873	Spectral Attendant	Undead
11874	Masat T'andr	Humanoid
11875	Mortar Team Target Dummy	Mechanical
11876	Demon Spirit	Demon
11877	Roon Wildmane	Humanoid
11878	Nathanos Blightcaller	Humanoid
11880	Twilight Avenger	Humanoid
11881	Twilight Geolord	Humanoid
11882	Twilight Stonecaller	Humanoid
11883	Twilight Master	Humanoid
11884	Obi	Beast
11885	Blighthound	Beast
11886	Mercutio Filthgorger	Humanoid
11887	Crypt Robber	Humanoid
11896	Borelgore	Beast
11897	Duskwing	Beast
11898	Crusader Lord Valdelmar	Humanoid
11899	Shardi	Humanoid
11900	Brakkar	Humanoid
11901	Andruk	Humanoid
11902	Aiden	Humanoid
11903	Alexander	Humanoid
11904	Noah	Humanoid
11905	Jordan	Humanoid
11906	Sophia	Humanoid
11907	Alanna	Humanoid
11908	Mirah	Humanoid
11909	Penelope	Humanoid
11910	Grimtotem Ruffian	Humanoid
11911	Grimtotem Mercenary	Humanoid
11912	Grimtotem Brute	Humanoid
11913	Grimtotem Sorcerer	Humanoid
11914	Gorehoof the Black	Humanoid
11915	Gogger Rock Keeper	Humanoid
11916	Imelda	Humanoid
11917	Gogger Geomancer	Humanoid
11918	Gogger Stonepounder	Humanoid
11919	Claudia	Humanoid
11920	Goggeroc	Humanoid
11921	Besseleth	Beast
11926	[PH] Northshire Gift Dispenser	Humanoid
11936	Artist Renfray	Undead
11937	Demon Portal Guardian	Demon
11938	Young Tirion	Humanoid
11939	Umber	Humanoid
11940	Merissa Stilwell	Humanoid
11941	Yori Crackhelm	Humanoid
11942	Orenthil Whisperwind	Humanoid
11943	Magga	Humanoid
11944	Vorn Skyseer	Humanoid
11945	Claire Willower	Humanoid
11946	Drek'Thar	Humanoid
11947	Captain Galvangar	Humanoid
11948	Vanndar Stormpike	Humanoid
11949	Captain Balinda Stonehearth	Humanoid
11956	Great Bear Spirit	Beast
11957	Great Cat Spirit	Beast
11958	Gracchus Spiritlight	Humanoid
11959	[UNUSED] Obsidian Watcher	Elemental
11978	[NOT USED] Neltharion	Dragonkin
11979	Kim Bridenbecker	Humanoid
11980	[NOT USED] Zuluhed the Whacked	Humanoid
11981	Flamegor	Dragonkin
11982	Magmadar	Beast
11983	Firemaw	Dragonkin
11988	Golemagg the Incinerator	Giant
11994	Rob Bridenbecker	Humanoid
11996	Ashley Bridenbecker	Humanoid
11997	Stormpike Herald	Humanoid
11998	Frostwolf Herald	Humanoid
12017	Broodlord Lashlayer	Dragonkin
12018	Majordomo Executus	Humanoid
12019	Dargon	Humanoid
12020	Moonglade Alchemy Trainer	Humanoid
12021	Daeolyn Summerleaf	Humanoid
12022	Lorelae Wintersong	Humanoid
12023	Kharedon	Humanoid
12024	Meliri	Humanoid
12025	Malvor	Humanoid
12026	My'lanna	Humanoid
12027	Tukk	Humanoid
12028	Lah'Mawhani	Humanoid
12029	Narianna	Humanoid
12030	Malux	Humanoid
12031	Mai'Lahii	Humanoid
12032	Lui'Mala	Humanoid
12033	Wulan	Humanoid
12034	Koiter	Humanoid
12035	Aerie Peak Mining Trainer	Humanoid
12036	Aerie Peak General Goods	Humanoid
12037	Ursol'lok	Beast
12038	[UNUSED] Aerie Peak Cooking Supplies	Humanoid
12039	Aerie Peak Meat Vendor	Humanoid
12040	Aerie Peak Mail Armor Vendor	Humanoid
12042	Loganaar	Humanoid
12043	Kulwia	Humanoid
12044	Sun Rock Blacksmithing Supplies	Humanoid
12045	Hae'Wilani	Humanoid
12046	Gor'marok the Ravager	Humanoid
12047	Stormpike Mountaineer	Humanoid
12048	Alliance Sentinel	Humanoid
12050	Stormpike Defender	Humanoid
12051	Frostwolf Legionnaire	Humanoid
12052	Frostwolf Warrior	Humanoid
12053	Frostwolf Guardian	Humanoid
12054	Dawnchaser	Beast
12056	Baron Geddon	Elemental
12057	Garr	Elemental
12076	Lava Elemental	Elemental
12096	Stormpike Quartermaster	Humanoid
12097	Frostwolf Quartermaster	Humanoid
12098	Sulfuron Harbinger	Humanoid
12099	Firesworn	Elemental
12100	Lava Reaver	Elemental
12101	Lava Surger	Elemental
12116	Priestess of Elune	Humanoid
12118	Lucifron	Humanoid
12119	Flamewaker Protector	Humanoid
12120	Plagueland Termite	Critter
12121	Draka	Beast
12122	Duros	Beast
12123	Reef Shark	Beast
12124	Great Shark	Beast
12125	Mammoth Shark	Beast
12126	Lord Tirion Fordring	Humanoid
12127	Stormpike Guardsman	Humanoid
12128	Crimson Elite	Humanoid
12129	Onyxian Warder	Dragonkin
12136	Snurk Bucksquick	Humanoid
12137	Squibby Overspeck	Humanoid
12138	Lunaclaw	Humanoid
12140	Guardian of Elune	Humanoid
12141	Ice Totem	Totem
12142	Flamewaker Guardian	Humanoid
12143	Son of Flame	Elemental
12144	Lunaclaw Spirit	Humanoid
12145	Riding Kodo (Black)	Beast
12146	Riding Kodo (Olive)	Beast
12147	Riding Kodo (White)	Beast
12148	Riding Kodo (Teal)	Beast
12149	Riding Kodo (Gray)	Beast
12150	Riding Kodo (Purple)	Beast
12151	Riding Kodo (Green)	Beast
12152	Voice of Elune	Critter
12156	Winterax Axe Thrower	Humanoid
12157	Winterax Shadow Hunter	Humanoid
12158	Winterax Hunter	Humanoid
12159	Korrak the Bloodrager	Humanoid
12160	Shadowglen Sentinel	Humanoid
12176	Tame Kodo	Beast
12177	Kyle Blackthorne	Humanoid
12178	Tortured Druid	Undead
12179	Tortured Sentinel	Undead
12180	Anubisath	Not specified
12196	Innkeeper Kaylisk	Humanoid
12197	Glordrum Steelbeard	Humanoid
12198	Martin Lindsey	Humanoid
12199	Shade of Ambermoon	Undead
12200	Cobaltine Wyrmkin	Dragonkin
12201	Princess Theradras	Elemental
12202	Human Skull	Beast
12203	Landslide	Giant
12204	Spitelash Raider	Humanoid
12205	Spitelash Witch	Humanoid
12206	Primordial Behemoth	Giant
12207	Thessala Hydra	Beast
12208	Conquered Soul of the Blightcaller	Undead
12216	Poison Sprite	Demon
12217	Corruptor	Demon
12218	Vile Larva	Beast
12219	Barbed Lasher	Not specified
12220	Constrictor Vine	Not specified
12221	Noxious Slime	Not specified
12222	Creeping Sludge	Not specified
12223	Cavern Lurker	Elemental
12224	Cavern Shambler	Elemental
12225	Celebras the Cursed	Humanoid
12236	Lord Vyletongue	Demon
12237	Meshlok the Harvester	Elemental
12238	Zaetar's Spirit	Undead
12239	Spirit of Gelk	Undead
12240	Spirit of Kolk	Undead
12241	Spirit of Magra	Undead
12242	Spirit of Maraudos	Undead
12243	Spirit of Veng	Undead
12244	Mark of Detonation (NW)	Not specified
12245	Vendor-Tron 1000	Humanoid
12246	Super-Seller 680	Humanoid
12247	Scourge Structure	Not specified
12248	Infiltrator Hameya	Undead
12249	Mark of Detonation (SW)	Not specified
12250	Zaeldarr the Outcast	Undead
12251	Mark of Detonation (CLS)	Not specified
12252	Mark of Detonation (CRS)	Not specified
12253	Mark of Detonation (CSH)	Not specified
12254	Mark of Detonation (NESH)	Not specified
12255	Mark of Detonation (NE)	Not specified
12256	Mark of Detonation (SE)	Not specified
12257	Mechanical Yeti	Beast
12258	Razorlash	Not specified
12259	Gehennas	Humanoid
12260	Onyxian Drake	Dragonkin
12261	Infected Mossflayer	Undead
12262	Ziggurat Protector	Undead
12263	Slaughterhouse Protector	Undead
12264	Shazzrah	Humanoid
12265	Lava Spawn	Elemental
12276	Hive'Zora Egg	Not specified
12277	Melizza Brimbuzzle	Humanoid
12296	Sickly Gazelle	Critter
12297	Cured Gazelle	Critter
12298	Sickly Deer	Critter
12299	Cured Deer	Critter
12317	Unkillable Test Dummy 60 Low AC	Humanoid
12319	Burning Blade Toxicologist	Humanoid
12320	Burning Blade Crusher	Humanoid
12321	Stormscale Toxicologist	Humanoid
12322	Quel'Lithien Protector	Humanoid
12336	Brother Crowley	Humanoid
12337	Crimson Courier	Humanoid
12338	Shadowprey Guardian	Humanoid
12339	Demetria	Humanoid
12340	Drulzegar Skraghook	Humanoid
12341	Blue Skeletal Horse	Undead
12342	Brown Skeletal Horse	Undead
12343	Red Skeletal Horse	Undead
12344	Swift Green Skeletal Horse	Undead
12345	Mottled Red Raptor	Beast
12346	Emerald Raptor	Beast
12347	Enraged Reef Crawler	Beast
12348	Ivory Raptor	Beast
12349	Turquoise Raptor	Beast
12350	Violet Raptor	Beast
12351	Dire Riding Wolf	Beast
12352	Scarlet Trooper	Humanoid
12353	Timber Riding Wolf	Beast
12354	Brown Riding Kodo	Beast
12355	Gray Riding Kodo	Beast
12356	Green Riding Kodo	Beast
12357	Teal Riding Kodo	Beast
12358	Riding Striped Frostsaber	Beast
12359	Riding Spotted Frostsaber	Beast
12360	Riding Striped Nightsaber	Beast
12361	Riding Nightsaber	Beast
12362	Riding Frostsaber	Beast
12363	Blue Mechanostrider	Mechanical
12364	Icy Blue Mechanostrider Mod A	Mechanical
12365	Red Mechanostrider	Mechanical
12366	Unpainted Mechanostrider	Mechanical
12367	Green Mechanostrider	Mechanical
12368	White Mechanostrider Mod A	Mechanical
12369	Lord Kragaru	Humanoid
12370	Black Ram	Beast
12371	Frost Ram	Beast
12372	Brown Ram	Beast
12373	Gray Ram	Beast
12374	White Riding Ram	Beast
12375	Chestnut Mare	Beast
12376	Brown Horse	Beast
12377	Wailing Spectre	Undead
12378	Damned Soul	Undead
12379	Unliving Caretaker	Undead
12380	Unliving Resident	Undead
12381	Ley Sprite	Not specified
12382	Mana Sprite	Not specified
12383	Nibbles	Critter
12384	Augustus the Touched	Humanoid
12385	Mortar Team Advanced Target Dummy	Mechanical
12386	Magus Kyara	Humanoid
12387	Large Vile Slime	Not specified
12396	Doomguard Commander	Demon
12397	Lord Kazzak	Demon
12416	Blackwing Legionnaire	Humanoid
12417	[NOT USED] Death Talon Whelp	Dragonkin
12418	Gordok Hyena	Beast
12419	Lifelike Toad	Non-combat Pet
12420	Blackwing Mage	Humanoid
12421	[NOT USED] Blackwing Assassin	Humanoid
12422	Death Talon Dragonspawn	Dragonkin
12423	Guard Roberts	Humanoid
12425	Flint Shadowmore	Humanoid
12426	Masterwork Target Dummy	Mechanical
12427	Mountaineer Dolf	Humanoid
12428	Deathguard Kel	Humanoid
12429	Sentinel Shaya	Humanoid
12430	Grunt Kor'ja	Humanoid
12431	Gorefang	Beast
12432	Old Vicejaw	Beast
12433	Krethis Shadowspinner	Beast
12434	Monster Generator (Blackwing)	Not specified
12435	Razorgore the Untamed	Dragonkin
12457	Blackwing Spellbinder	Dragonkin
12458	Blackwing Taskmaster	Humanoid
12459	Blackwing Warlock	Humanoid
12460	Death Talon Wyrmguard	Dragonkin
12461	Death Talon Overseer	Humanoid
12462	[NOT USED] Blackwing Warlord	Humanoid
12463	Death Talon Flamescale	Dragonkin
12464	Death Talon Seether	Dragonkin
12465	Death Talon Wyrmkin	Dragonkin
12466	[NOT USED] Death Talon Scalebane	Dragonkin
12467	Death Talon Captain	Dragonkin
12468	Death Talon Hatcher	Dragonkin
12469	[NOT USED] Death Talon Earthshaker	Dragonkin
12470	[NOT USED] Death Talon Firetongue	Humanoid
12473	Arcanite Dragonling	Mechanical
12474	Emeraldon Boughguard	Dragonkin
12475	Emeraldon Tree Warder	Dragonkin
12476	Emeraldon Oracle	Dragonkin
12477	Verdantine Boughguard	Dragonkin
12478	Verdantine Oracle	Dragonkin
12479	Verdantine Tree Warder	Dragonkin
12480	Melris Malagan	Humanoid
12481	Justine Demalier	Humanoid
12496	Dreamtracker	Dragonkin
12497	Dreamroarer	Dragonkin
12498	Dreamstalker	Dragonkin
12516	TEST Resist Gear	Humanoid
12517	TEST Potions and Enchantments	Humanoid
12536	Illusion: Black Dragonkin	Dragonkin
12557	Grethok the Controller	Humanoid
12576	Grish Longrunner	Humanoid
12577	Jarrodenus	Humanoid
12578	Mishellena	Humanoid
12579	Bloodfury Ripper	Humanoid
12580	Reginald Windsor	Humanoid
12581	Mercutio	Beast
12596	Bibilfaz Featherwhistle	Humanoid
12616	Vhulgra	Humanoid
12617	Khaelyn Steelwing	Humanoid
12636	Georgia	Humanoid
12656	Thamarian	Humanoid
12657	Don Pompa	Humanoid
12658	Adam Lind	Humanoid
12676	Sharptalon	Beast
12677	Shadumbra	Beast
12678	Ursangous	Beast
12696	Senani Thunderheart	Humanoid
12716	Decedra Willham	Humanoid
12717	Muglash	Humanoid
12718	Gurda Ragescar	Humanoid
12719	Marukai	Humanoid
12720	Framnali	Humanoid
12721	Mitsuwa	Humanoid
12722	Vera Nightshade	Humanoid
12723	Har'alen	Humanoid
12724	Pixel	Humanoid
12736	Je'neu Sancrea	Humanoid
12737	Mastok Wrilehiss	Humanoid
12738	Nori Pridedrift	Humanoid
12739	Onyxia's Elite Guard	Dragonkin
12740	Faustron	Humanoid
12741	Warrior 40 (More Leash)	Dragonkin
12756	Lady Onyxia	Dragonkin
12757	Karang Amakkar	Humanoid
12758	Onyxia Trigger	Not specified
12759	Tideress	Elemental
12776	Hraug	Humanoid
12777	Captain Dirgehammer	Humanoid
12778	Lieutenant Rachel Vaccar	Humanoid
12779	Archmage Gaiman	Humanoid
12780	Sergeant Major Skyshadow	Humanoid
12781	Master Sergeant Biggins	Humanoid
12782	Captain O'Neal	Humanoid
12783	Lieutenant Karter	Humanoid
12784	Lieutenant Jackspring	Humanoid
12785	Sergeant Major Clate	Humanoid
12786	Guard Quine	Humanoid
12787	Guard Hammon	Humanoid
12788	Legionnaire Teena	Humanoid
12789	Blood Guard Hini'wana	Humanoid
12790	Advisor Willington	Humanoid
12791	Chieftain Earthbind	Humanoid
12792	Lady Palanseer	Humanoid
12793	Brave Stonehide	Humanoid
12794	Stone Guard Zarg	Humanoid
12795	First Sergeant Hola'mahi	Humanoid
12796	Raider Bork	Humanoid
12797	Grunt Korf	Humanoid
12798	Grunt Bek'rah	Humanoid
12799	Sergeant Ba'sha	Humanoid
12800	Chimaerok	Beast
12801	Arcane Chimaerok	Beast
12802	Chimaerok Devourer	Beast
12803	Lord Lakmaeran	Beast
12804	[PH] TEST Fire God	Elemental
12805	Officer Areyn	Humanoid
12806	Magmakin	Elemental
12807	Greshka	Humanoid
12816	Xen'Zilla	Humanoid
12818	Ruul Snowhoof	Humanoid
12819	Ruul Snowhoof Bear Form	Humanoid
12836	Wandering Protector	Giant
12837	Yama Snowhoof	Humanoid
12856	Ashenvale Outrunner	Humanoid
12857	Elogit	Humanoid
12858	Torek	Humanoid
12859	Splintertree Raider	Humanoid
12860	Duriel Moonfire	Humanoid
12861	Wisp (Ghost Visual Only)	Critter
12862	Warsong Scout	Humanoid
12863	Warsong Runner	Humanoid
12864	Warsong Outrider	Humanoid
12865	Ambassador Malcin	Undead
12866	Myriam Moonsinger	Humanoid
12867	Kuray'bin	Humanoid
12876	Baron Aquanis	Elemental
12877	Ertog Ragetusk	Humanoid
12896	Silverwing Sentinel	Humanoid
12897	Silverwing Warrior	Humanoid
12898	Phantim Illusion	Dragonkin
12899	Axtroz	Dragonkin
12900	Somnus	Dragonkin
12902	Lorgus Jett	Humanoid
12903	Splintertree Guard	Humanoid
12904	Spirit Of Redemption	Humanoid
12916	Unkillable Test Dummy 60 Low Magic Resistances	Humanoid
12917	Unkillable Test Dummy 60 High Magic Resistances	Humanoid
12918	Chief Murgut	Humanoid
12919	Nat Pagle	Humanoid
12920	Doctor Gregory Victor	Humanoid
12921	Enraged Foulweald	Humanoid
12922	Imp Minion	Demon
12923	Injured Soldier	Humanoid
12924	Badly Injured Soldier	Humanoid
12925	Critically Injured Soldier	Humanoid
12936	Badly Injured Alliance Soldier	Humanoid
12937	Critically Injured Alliance Soldier	Humanoid
12938	Injured Alliance Soldier	Humanoid
12939	Doctor Gustaf VanHowzen	Humanoid
12940	Vorsha the Lasher	Not specified
12941	Jase Farlane	Humanoid
12942	Leonard Porter	Humanoid
12943	Werg Thickblade	Humanoid
12944	Lokhtos Darkbargainer	Humanoid
12956	Zannok Hidepiercer	Humanoid
12957	Blimo Gadgetspring	Humanoid
12958	Gigget Zipcoil	Humanoid
12959	Nergal	Humanoid
12960	Christi Galvanis	Humanoid
12961	Kil'Hiwana	Humanoid
12962	Wik'Tar	Humanoid
12976	Kolkar Waylayer	Humanoid
12977	Kolkar Ambusher	Humanoid
12996	Mounted Ironforge Mountaineer	Humanoid
12997	Monty	Humanoid
12998	Dwarven Farmer	Humanoid
12999	Blackwing Trigger	Not specified
13000	Gnome Engineer	Humanoid
13016	Deeprun Rat	Critter
13017	Enthralled Deeprun Rat	Critter
13018	Nipsy	Humanoid
13019	Burning Blade Seer	Humanoid
13020	Vaelastrasz the Corrupt	Dragonkin
13021	Warpwood Crusher	Elemental
13022	Whip Lasher	Elemental
13036	Gordok Mastiff	Beast
13056	test spirit healer (DND)	Humanoid
13076	Dun Morogh Mountaineer	Humanoid
13078	Umi Thorson	Humanoid
13079	Keetar	Humanoid
13080	Irondeep Guard	Humanoid
13081	Irondeep Raider	Humanoid
13082	Milton Beats	Humanoid
13083	Echo of Archimonde	Demon
13084	Bixi Wobblebonk	Humanoid
13085	Myrokos Silentform	Humanoid
13086	Aggi Rumblestomp	Humanoid
13087	Coldmine Invader	Humanoid
13088	Masha Swiftcut	Humanoid
13089	Coldmine Guard	Humanoid
13096	Coldmine Explorer	Humanoid
13097	Coldmine Surveyor	Humanoid
13098	Irondeep Surveyor	Humanoid
13099	Irondeep Explorer	Humanoid
13116	Alliance Spirit Guide	Humanoid
13117	Horde Spirit Guide	Humanoid
13118	Crimson Bodyguard	Humanoid
13136	Hive'Ashi Drone	Not specified
13137	Lieutenant Rugba	Humanoid
13138	Lieutenant Spencer	Humanoid
13139	Commander Randolph	Humanoid
13140	Commander Dardosh	Humanoid
13141	Deeprot Stomper	Elemental
13142	Deeprot Tangler	Elemental
13143	Lieutenant Stronghoof	Humanoid
13144	Lieutenant Vol'talar	Humanoid
13145	Lieutenant Grummus	Undead
13146	Lieutenant Murp	Undead
13147	Lieutenant Lewis	Humanoid
13148	Flame of Ragnaros	Not specified
13149	Syndicate Brigand	Humanoid
13150	Syndicate Agent	Humanoid
13151	Syndicate Master Ryson	Humanoid
13152	Commander Malgor	Humanoid
13153	Commander Mulfort	Humanoid
13154	Commander Louis Philips	Humanoid
13155	Deathstalker Agent	Humanoid
13156	Carrosh	Demon
13157	Makasgar	Humanoid
13158	Lieutenant Sanders	Humanoid
13159	James Clark	Humanoid
13160	Carrion Swarmer	Beast
13161	Aerie Gryphon	Beast
13176	Smith Regzar	Humanoid
13177	Vahgruk	Humanoid
13178	War Rider	Beast
13179	Wing Commander Guse	Humanoid
13180	Wing Commander Jeztor	Humanoid
13181	Wing Commander Mulverick	Humanoid
13196	Phase Lasher	Elemental
13197	Fel Lash	Elemental
13216	Gaelden Hammersmith	Humanoid
13217	Thanthaldis Snowgleam	Humanoid
13218	Grunnda Wolfheart	Humanoid
13219	Jekyll Flandring	Humanoid
13220	Layo Starstrike	Humanoid
13221	Ryson's Eye in the Sky	Beast
13236	Primalist Thurloga	Humanoid
13256	Lokholar the Ice Lord	Elemental
13257	Murgot Deepforge	Humanoid
13276	Wildspawn Imp	Demon
13277	Dahne Pierce	Humanoid
13278	Duke Hydraxis	Elemental
13279	Discordant Surge	Elemental
13280	Hydrospawn	Elemental
13281	Furis	Demon
13282	Noxxion	Elemental
13283	Lord Tony Romano	Humanoid
13284	Frostwolf Shaman	Humanoid
13285	Death Lash	Elemental
13296	Lieutenant Largent	Humanoid
13297	Lieutenant Stouthandle	Humanoid
13298	Lieutenant Greywand	Humanoid
13299	Lieutenant Lonadin	Humanoid
13300	Lieutenant Mancuso	Humanoid
13301	Hive'Ashi Ambusher	Not specified
13316	Coldmine Peon	Humanoid
13317	Coldmine Miner	Humanoid
13318	Commander Mortimer	Humanoid
13319	Commander Duffy	Humanoid
13320	Commander Karl Philips	Humanoid
13321	Frog	Critter
13322	Hydraxian Honor Guard	Elemental
13323	Subterranean Diemetradon	Beast
13324	Seasoned Guardsman	Humanoid
13325	Seasoned Mountaineer	Humanoid
13326	Seasoned Defender	Humanoid
13327	Seasoned Sentinel	Humanoid
13328	Seasoned Guardian	Humanoid
13329	Seasoned Legionnaire	Humanoid
13330	Seasoned Warrior	Humanoid
13331	Veteran Defender	Humanoid
13332	Veteran Guardian	Humanoid
13333	Veteran Guardsman	Humanoid
13334	Veteran Legionnaire	Humanoid
13335	Veteran Mountaineer	Humanoid
13336	Veteran Sentinel	Humanoid
13337	Veteran Warrior	Humanoid
13338	Core Rat	Critter
13339	Warrior 60	Dragonkin
13356	Stormpike Mine Layer	Humanoid
13357	Frostwolf Mine Layer	Humanoid
13358	Stormpike Bowman	Humanoid
13359	Frostwolf Bowman	Humanoid
13377	Master Engineer Zinfizzlex	Humanoid
13378	Frostwolf Shredder Unit	Mechanical
13396	Irondeep Miner	Humanoid
13397	Irondeep Peon	Humanoid
13416	Stormpike Shredder Unit	Mechanical
13417	Sagorne Creststrider	Humanoid
13418	Kaymard Copperpinch	Humanoid
13419	Ivus the Forest Lord	Humanoid
13420	Penney Copperpinch	Humanoid
13421	Champion Guardian	Humanoid
13422	Champion Defender	Humanoid
13424	Champion Guardsman	Humanoid
13425	Champion Legionnaire	Humanoid
13426	Champion Mountaineer	Humanoid
13427	Champion Sentinel	Humanoid
13428	Champion Warrior	Humanoid
13429	Nardstrum Copperpinch	Humanoid
13430	Jaycrue Copperpinch	Humanoid
13431	Whulwert Copperpinch	Humanoid
13432	Seersa Copperpinch	Humanoid
13433	Wulmort Jinglepocket	Humanoid
13434	Macey Jinglepocket	Humanoid
13435	Khole Jinglepocket	Humanoid
13436	Guchie Jinglepocket	Humanoid
13437	Wing Commander Ichman	Humanoid
13438	Wing Commander Slidore	Humanoid
13439	Wing Commander Vipore	Humanoid
13440	Frostwolf Wolf Rider	Humanoid
13441	Frostwolf Wolf Rider Commander	Humanoid
13442	Arch Druid Renferal	Humanoid
13443	Druid of the Grove	Humanoid
13444	Greatfather Winter	Humanoid
13445	Great-father Winter	Humanoid
13446	Field Marshal Teravaine	Humanoid
13447	Corporal Noreg Stormpike	Humanoid
13448	Sergeant Yazra Bloodsnarl	Humanoid
13449	Warmaster Garrick	Humanoid
13456	Noxxion's Spawn	Elemental
13476	Balai Lok'Wein	Humanoid
13477	Noxxion Trigger	Not specified
13496	Risen Ancient	Not specified
13516	Frostwolf Outrunner	Humanoid
13517	Seasoned Outrunner	Humanoid
13518	Veteran Outrunner	Humanoid
13519	Champion Outrunner	Humanoid
13520	Stormpike Ranger	Humanoid
13521	Seasoned Ranger	Humanoid
13522	Veteran Ranger	Humanoid
13523	Champion Ranger	Humanoid
13524	Stormpike Commando	Humanoid
13525	Seasoned Commando	Humanoid
13526	Veteran Commando	Humanoid
13527	Champion Commando	Humanoid
13528	Frostwolf Reaver	Humanoid
13529	Seasoned Reaver	Humanoid
13530	Veteran Reaver	Humanoid
13531	Champion Reaver	Humanoid
13533	Spewed Larva	Beast
13534	Seasoned Coldmine Guard	Humanoid
13535	Veteran Coldmine Guard	Humanoid
13536	Champion Coldmine Guard	Humanoid
13537	Seasoned Coldmine Surveyor	Humanoid
13538	Veteran Coldmine Surveyor	Humanoid
13539	Champion Coldmine Surveyor	Humanoid
13540	Seasoned Irondeep Explorer	Humanoid
13541	Veteran Irondeep Explorer	Humanoid
13542	Champion Irondeep Explorer	Humanoid
13543	Seasoned Irondeep Raider	Humanoid
13544	Veteran Irondeep Raider	Humanoid
13545	Champion Irondeep Raider	Humanoid
13546	Seasoned Coldmine Explorer	Humanoid
13547	Veteran Coldmine Explorer	Humanoid
13548	Champion Coldmine Explorer	Humanoid
13549	Seasoned Coldmine Invader	Humanoid
13550	Veteran Coldmine Invader	Humanoid
13551	Champion Coldmine Invader	Humanoid
13552	Seasoned Irondeep Guard	Humanoid
13553	Veteran Irondeep Guard	Humanoid
13554	Champion Irondeep Guard	Humanoid
13555	Seasoned Irondeep Surveyor	Humanoid
13556	Veteran Irondeep Surveyor	Humanoid
13557	Champion Irondeep Surveyor	Humanoid
13576	Stormpike Ram Rider	Humanoid
13577	Stormpike Ram Rider Commander	Humanoid
13596	Rotgrip	Beast
13597	Frostwolf Explosives Expert	Humanoid
13598	Stormpike Explosives Expert	Humanoid
13599	Stolid Snapjaw	Beast
13601	Tinkerer Gizlock	Humanoid
13602	The Abominable Greench	Beast
13616	Frostwolf Stable Master	Humanoid
13617	Stormpike Stable Master	Humanoid
13618	Stabled Frostwolf	Beast
13619	Gizlock's Dummy	Mechanical
13620	Gizlock	Humanoid
13636	Strange Snowman	Not specified
13656	Willow	Humanoid
13676	Stabled Alterac Ram	Beast
13696	Noxxious Scion	Elemental
13697	Cavindra	Humanoid
13698	Keeper Marandis	Humanoid
13699	Selendra	Humanoid
13716	Celebras the Redeemed	Humanoid
13717	Centaur Pariah	Humanoid
13718	The Nameless Prophet	Humanoid
13736	Noxxious Essence	Elemental
13737	Marandis' Sister	Humanoid
13738	Veng	Undead
13739	Maraudos	Undead
13740	Magra	Undead
13741	Gelk	Undead
13742	Kolk	Undead
13743	Corrupt Force of Nature	Elemental
13756	PvP Graveyard Credit Marker	Not specified
13776	Corporal Teeka Bloodsnarl	Humanoid
13777	Sergeant Durgen Stormpike	Humanoid
13778	PvP Tower Credit Marker	Not specified
13796	PvP Mine Credit Marker	Not specified
13797	Mountaineer Boombellow	Humanoid
13798	Jotek	Humanoid
13816	Prospector Stonehewer	Humanoid
13817	Voggah Deathgrip	Humanoid
13836	Burning Blade Nightmare	Demon
13837	Captured Stallion	Beast
13838	Testing Totem	Totem
13839	Royal Dreadguard	Humanoid
13840	Warmaster Laggrond	Humanoid
13841	Lieutenant Haggerdin	Humanoid
13842	Frostwolf Ambassador Rokhstrom	Humanoid
13843	Lieutenant Rotimer	Humanoid
13856	Alliance Res Fixer	Humanoid
13857	Horde Res Fixer	Humanoid
13876	Mekgineer Trigger	Not specified
13896	Scalebeard	Beast
13916	Dire Maul Crystal Totem	Totem
13917	Izzy Coppergrab	Humanoid
13936	Ravenholdt	Not specified
13956	Winterax Mystic	Humanoid
13957	Winterax Warrior	Humanoid
13958	Winterax Seer	Humanoid
13959	Alterac Yeti	Humanoid
13976	Tortured Drake	Dragonkin
13977	Gash'nak the Cannibal	Humanoid
13996	Blackwing Technician	Humanoid
14016	Ushalac the Gloomdweller	Humanoid
14017	Withered Troll	Humanoid
14018	Rezrelek	Humanoid
14019	Tatterhide	Humanoid
14020	Chromaggus	Dragonkin
14021	Winterax Sentry	Not specified
14022	Corrupted Red Whelp	Dragonkin
14023	Corrupted Green Whelp	Dragonkin
14024	Corrupted Blue Whelp	Dragonkin
14025	Corrupted Bronze Whelp	Dragonkin
14026	Trigger Guse	Not specified
14027	Trigger Mulverick	Not specified
14028	Trigger Jeztor	Not specified
14029	Trigger Ichman	Not specified
14030	Trigger Slidore	Not specified
14031	Trigger Vipore	Not specified
14041	Haggle	Humanoid
14042	Rytama	Humanoid
14061	Phase Lasher (Fire)	Elemental
14062	Phase Lasher (Nature)	Elemental
14063	Phase Lasher (Arcane)	Elemental
14081	Demon Portal	Not specified
14101	Enraged Felguard	Demon
14121	Deeprun Diver	Humanoid
14122	Massive Geyser	Not specified
14123	Steeljaw Snapper	Beast
14141	Stormpike Reclaimer	Humanoid
14142	Frostwolf Reclaimer	Humanoid
14143	Ar'lia	Humanoid
14144	Taroen	Humanoid
14145	Ja'ker	Humanoid
14146	Urrul	Humanoid
14147	Lorael	Humanoid
14148	Fre'an	Humanoid
14161	Karana	Humanoid
14162	RaidMage	Humanoid
14181	[PH] Graveyard Herald	Humanoid
14182	Bounty Hunter Kolark	Humanoid
14183	Artilleryman Sheldonore	Humanoid
14184	Phase Lasher (Frost)	Elemental
14185	Najak Hexxen	Humanoid
14186	Ravak Grimtotem	Humanoid
14187	Athramanis	Humanoid
14188	Dirk Swindle	Humanoid
14201	[UNUSED] Sid Stuco	Humanoid
14221	Gravis Slipknot	Humanoid
14222	Araga	Beast
14223	Cranky Benj	Beast
14224	7:XT	Mechanical
14225	Prince Kellen	Demon
14226	Kaskk	Demon
14227	Hissperak	Beast
14228	Giggler	Beast
14229	Accursed Slitherblade	Humanoid
14230	Burgle Eye	Humanoid
14231	Drogoth the Roamer	Elemental
14232	Dart	Beast
14233	Ripscale	Beast
14234	Hayoc	Beast
14235	The Rot	Not specified
14236	Lord Angler	Humanoid
14237	Oozeworm	Beast
14241	Ironbark the Redeemed	Elemental
14242	Sulhasa	Humanoid
14261	Blue Drakonid	Humanoid
14262	Green Drakonid	Humanoid
14263	Bronze Drakonid	Humanoid
14264	Red Drakonid	Humanoid
14265	Black Drakonid	Humanoid
14266	Shanda the Spinner	Beast
14267	Emogg the Crusher	Humanoid
14268	Lord Condar	Beast
14269	Seeker Aqualon	Elemental
14270	Squiddic	Humanoid
14271	Ribchaser	Humanoid
14272	Snarlflare	Dragonkin
14273	Boulderheart	Giant
14274	Winterax Tracker	Beast
14275	Tamra Stormpike	Humanoid
14276	Scargil	Humanoid
14277	Lady Zephris	Humanoid
14278	Ro'Bark	Humanoid
14279	Creepthess	Beast
14280	Big Samras	Beast
14281	Jimmy the Bleeder	Humanoid
14282	Frostwolf Bloodhound	Beast
14283	Stormpike Owl	Beast
14284	Stormpike Battleguard	Humanoid
14285	Frostwolf Battleguard	Humanoid
14301	Brinna Valanaar	Humanoid
14302	Chromatic Drakonid	Humanoid
14303	Petrified Guardian	Elemental
14304	Kor'kron Elite	Humanoid
14305	Human Orphan	Humanoid
14306	Eskhandar	Beast
14307	Black Drakonid Spawner	Not specified
14308	Ferra	Beast
14309	Red Drakonid Spawner	Not specified
14310	Green Drakonid Spawner	Not specified
14311	Bronze Drakonid Spawner	Not specified
14312	Blue Drakonid Spawner	Not specified
14321	Guard Fengus	Humanoid
14322	Stomper Kreeg	Humanoid
14323	Guard Slip'kik	Humanoid
14324	Cho'Rush the Observer	Humanoid
14325	Captain Kromcrush	Humanoid
14326	Guard Mol'dar	Humanoid
14327	Lethtendris	Humanoid
14329	Black War Wolf	Beast
14330	Black War Raptor	Beast
14331	Red Skeletal Warhorse	Undead
14332	Black War Steed	Beast
14333	Black War Kodo	Beast
14334	Black Battlestrider	Mechanical
14335	Black War Ram	Beast
14336	Black War Tiger	Beast
14337	Field Repair Bot 74A	Mechanical
14338	Knot Thimblejack	Humanoid
14339	Death Howl	Beast
14340	Alshirr Banebreath	Demon
14341	Felendor the Accuser	Humanoid
14342	Ragepaw	Humanoid
14343	Olm the Wise	Beast
14344	Mongress	Beast
14345	The Ongar	Not specified
14346	Captain Greshkil	Demon
14347	Highlord Demitrian	Humanoid
14348	Earthcaller Franzahl	Humanoid
14349	Pimgib	Humanoid
14350	Hydroling	Elemental
14351	Gordok Bushwacker	Humanoid
14352	Duke Landressar	Elemental
14353	Mizzle the Crafty	Humanoid
14354	Pusillin	Demon
14355	Azj'Tordin	Humanoid
14356	Sawfin Frenzy	Beast
14357	Lake Thresher	Beast
14358	Shen'dralar Ancient	Undead
14361	Shen'dralar Wisp	Critter
14362	Thornling	Elemental
14363	Thief Catcher Shadowdelve	Humanoid
14364	Shen'dralar Spirit	Undead
14365	Thief Catcher Farmountain	Humanoid
14366	Warpwood Spores	Not specified
14367	Thief Catcher Thunderbrew	Humanoid
14368	Lorekeeper Lydros	Humanoid
14369	Shen'dralar Zealot	Humanoid
14370	Cadaverous Worm	Not specified
14371	Shen'dralar Provisioner	Humanoid
14372	Winterfall Ambusher	Humanoid
14373	Sage Korolusk	Humanoid
14374	Scholar Runethorn	Humanoid
14375	Scout Stronghand	Humanoid
14376	Scout Manslayer	Humanoid
14377	Scout Tharr	Humanoid
14378	Huntress Skymane	Humanoid
14379	Huntress Ravenoak	Humanoid
14380	Huntress Leafrunner	Humanoid
14381	Lorekeeper Javon	Humanoid
14382	Lorekeeper Mykos	Humanoid
14383	Lorekeeper Kildrath	Humanoid
14385	Doomguard Minion	Demon
14386	Wandering Eye of Kilrogg	Demon
14387	Lothos Riftwaker	Humanoid
14388	Rogue Black Drake	Dragonkin
14389	Netherwalker	Demon
14390	Expeditionary Mountaineer	Humanoid
14391	Dire Maul Reaver Post	Not specified
14392	Overlord Runthak	Humanoid
14393	Expeditionary Priest	Humanoid
14394	Major Mattingly	Humanoid
14395	Griniblix the Spectator	Humanoid
14396	Eye of Immol'thar	Not specified
14397	Mana Burst	Elemental
14398	Eldreth Darter	Dragonkin
14399	Arcane Torrent	Elemental
14400	Arcane Feedback	Elemental
14401	Master Elemental Shaper Krixix	Humanoid
14402	Seeker Cromwell	Humanoid
14403	Seeker Nahr	Humanoid
14404	Seeker Thompson	Humanoid
14406	Roving Kodo	Beast
14421	Brown Prairie Dog	Beast
14422	BRD Trigger	Not specified
14423	Officer Jaxon	Humanoid
14424	Mirelow	Elemental
14425	Gnawbone	Humanoid
14426	Harb Foulmountain	Humanoid
14427	Gibblesnik	Humanoid
14428	Uruson	Humanoid
14429	Grimmaw	Humanoid
14430	Duskstalker	Beast
14431	Fury Shelda	Humanoid
14432	Threggil	Demon
14433	Sludginn	Not specified
14434	Alarm-o-Bot	Not specified
14435	Prince Thunderaan	Elemental
14436	Mor'zul Bloodbringer	Humanoid
14437	Gorzeeki Wildeyes	Humanoid
14438	Officer Pomeroy	Humanoid
14439	Officer Brady	Humanoid
14440	Hunter Sagewind	Humanoid
14441	Hunter Ragetotem	Humanoid
14442	Hunter Thunderhorn	Humanoid
14443	Doomguard Tap Trigger	Not specified
14444	Orcish Orphan	Humanoid
14445	Lord Captain Wyrmak	Dragonkin
14446	Fingat	Humanoid
14447	Gilmorian	Humanoid
14448	Molt Thorn	Elemental
14449	Blackwing Orb Trigger	Not specified
14450	Orphan Matron Nightingale	Humanoid
14451	Orphan Matron Battlewail	Humanoid
14452	Enslaved Doomguard Commander	Demon
14453	Orb of Domination	Not specified
14454	The Windreaver	Elemental
14455	Whirling Invader	Elemental
14456	Blackwing Guardsman	Humanoid
14457	Princess Tempestria	Elemental
14458	Watery Invader	Elemental
14459	Nefarian's Troops	Not specified
14460	Blazing Invader	Elemental
14461	Baron Charr	Elemental
14462	Thundering Invader	Elemental
14463	Daio the Decrepit	Humanoid
14464	Avalanchion	Elemental
14465	Alliance Battle Standard	Not specified
14466	Horde Battle Standard	Not specified
14467	Kroshius	Demon
14469	Niby the Almighty	Humanoid
14470	Impsy	Demon
14471	Setis	Humanoid
14472	Gretheer	Beast
14473	Lapress	Not specified
14474	Zora	Not specified
14475	Rex Ashil	Not specified
14476	Krellack	Beast
14477	Grubthor	Beast
14478	Huricanian	Elemental
14479	Twilight Lord Everun	Humanoid
14480	Alowicious Czervik	Humanoid
14481	Emmithue Smails	Humanoid
14482	Xorothian Imp	Demon
14483	Dread Guard	Demon
14484	Injured Peasant	Undead
14485	Plagued Peasant	Undead
14486	Scourge Footsoldier	Undead
14487	Gluggle	Humanoid
14488	Roloch	Humanoid
14489	Scourge Archer	Undead
14490	Rippa	Beast
14491	Kurmokk	Beast
14492	Verifonix	Humanoid
14493	Priest Epic Event Caller	Humanoid
14494	Eris Havenfire	Undead
14495	Invisible Trigger One	Not specified
14496	Stormwind Orphan	Humanoid
14497	Shellene	Humanoid
14498	Tosamina	Humanoid
14499	Horde Orphan	Humanoid
14500	J'eevee	Demon
14501	Warlock Mount Ritual Mob Type 3, Infernal (DND)	Demon
14502	Xorothian Dreadsteed	Demon
14503	The Cleaner	Demon
14504	Dreadsteed Spirit	Demon
14505	Riding Horse (Dreadsteed)	Demon
14506	Lord Hel'nurath	Demon
14507	High Priest Venoxis	Humanoid
14508	Short John Mithril	Humanoid
14509	High Priest Thekal	Humanoid
14510	High Priestess Mar'li	Humanoid
14511	Shadowed Spirit	Undead
14512	Corrupted Spirit	Undead
14513	Malicious Spirit	Undead
14514	Banal Spirit	Undead
14515	High Priestess Arlokk	Humanoid
14516	Death Knight Darkreaver	Undead
14517	High Priestess Jeklik	Humanoid
14518	Aspect of Banality	Undead
14519	Aspect of Corruption	Undead
14520	Aspect of Malice	Undead
14521	Aspect of Shadow	Undead
14522	Ur'dan	Humanoid
14523	Ulathek	Humanoid
14524	Vartrus the Ancient	Not specified
14525	Stoma the Ancient	Not specified
14526	Hastat the Ancient	Not specified
14527	Simone the Inconspicuous	Demon
14528	Precious	Demon
14529	Franklin the Friendly	Demon
14530	Solenor the Slayer	Demon
14531	Artorius the Amiable	Demon
14532	Razzashi Venombrood	Beast
14533	Simone the Seductress	Demon
14534	Klinfran the Crazed	Demon
14535	Artorius the Doombringer	Demon
14536	Nelson the Nice	Demon
14538	Precious the Devourer	Demon
14539	Swift Timber Wolf	Beast
14540	Swift Brown Wolf	Beast
14541	Swift Gray Wolf	Beast
14542	Great White Kodo	Beast
14543	Swift Olive Raptor	Beast
14544	Swift Orange Raptor	Beast
14545	Swift Blue Raptor	Beast
14546	Swift Brown Ram	Beast
14547	Swift White Ram	Beast
14548	Swift Gray Ram	Beast
14549	Great Brown Kodo	Beast
14550	Great Gray Kodo	Beast
14551	Swift Yellow Mechanostrider	Mechanical
14552	Swift White Mechanostrider	Mechanical
14553	Swift Green Mechanostrider	Mechanical
14554	Swift Stripped Mechanostrider	Mechanical
14555	Swift Mistsaber	Beast
14556	Swift Frostsaber	Beast
14557	Swift Dawnsaber	Beast
14558	Purple Skeletal Warhorse	Undead
14559	Swift Palamino	Beast
14560	Swift White Steed	Beast
14561	Swift Brown Steed	Beast
14562	Swift Blue Mechanostrider	Mechanical
14563	Swift Red Mechanostrider	Mechanical
14564	Terrordale Spirit	Undead
14565	Riding Horse (Charger)	Beast
14566	Ancient Equine Spirit	Beast
14567	Derotain Mudsipper	Humanoid
14568	Darkreaver's Fallen Charger	Beast
14581	Sergeant Thunderhorn	Humanoid
14601	Ebonroc	Dragonkin
14602	Swift Stormsaber	Beast
14603	Zapped Shore Strider	Giant
14604	Zapped Land Walker	Giant
14605	Bone Construct	Undead
14606	Drakonid Corpse Trigger	Not specified
14621	Overseer Maltorius	Humanoid
14622	Thorium Brotherhood Lookout	Humanoid
14623	Warsong Gulch Battlemaster	Humanoid
14624	Master Smith Burninate	Humanoid
14625	Overseer Oilfist	Humanoid
14626	Taskmaster Scrange	Humanoid
14627	Hansel Heavyhands	Humanoid
14628	Evonice Sootsmoker	Humanoid
14629	Loggerhead Snapjaw	Non-combat Pet
14630	Leatherback Snapjaw	Non-combat Pet
14631	Olive Snapjaw	Non-combat Pet
14632	Hawksbill Snapjaw	Non-combat Pet
14633	Albino Snapjaw	Non-combat Pet
14634	Lookout Captain Lolo Longstriker	Humanoid
14635	Sleepy Dark Iron Worker	Humanoid
14636	Chambermaid Pillaclencher	Humanoid
14637	Zorbin Fandazzle	Humanoid
14638	Zapped Wave Strider	Giant
14639	Zapped Deep Strider	Giant
14640	Zapped Cliff Giant	Giant
14641	[PH] Horde spell thrower	Not specified
14642	[PH] Alliance Spell thrower	Not specified
14643	[PH] Alliance Herald	Humanoid
14644	[PH] Horde Herald	Humanoid
14645	Warsong Gulch Herald	Not specified
14646	Stratholme Trigger	Not specified
14661	Stinglasher	Not specified
14662	Corrupted Fire Nova Totem V	Totem
14663	Corrupted Stoneskin Totem VI	Totem
14664	Corrupted Healing Stream Totem V	Totem
14666	Corrupted Windfury Totem III	Totem
14667	Corrupted Totem	Totem
14668	Corrupted Infernal	Demon
14681	Transporter Malfunction	Critter
14682	Sever	Undead
14683	Baron Titus Rivendare	Undead
14684	Balzaphon	Undead
14685	Morbus	Undead
14686	Lady Falther'ess	Undead
14687	Soulless	Undead
14688	Master Sandoval	Undead
14689	Mana Elemental	Elemental
14690	Revanchion	Undead
14691	Basalt	Not specified
14692	Wollstonecraft	Undead
14693	Scorn	Undead
14694	Necrosis	Undead
14695	Lord Blackwood	Undead
14696	Stitched Behemoth	Undead
14697	Lumbering Horror	Undead
14698	Silent Stalker	Undead
14699	Spectral Soldier UNUSED	Undead
14700	Unclean Spirit	Undead
14701	Doom Wraith	Undead
14702	Wailing Widow	Undead
14703	Death Siren	Undead
14704	Skittering Dread	Undead
14705	Nerubian Webspinner	Undead
14706	Skeletal Shocktrooper UNUSED	Undead
14707	Bone Warder	Undead
14708	Decaying Warrior	Undead
14709	Blighted Dead	Undead
14710	Dread Sorcerer	Undead
14711	Plague Eater	Undead
14712	Midden Ghoul	Undead
14713	Putrid Flyer	Undead
14714	Winged Horror	Undead
14715	Silverwing Elite	Humanoid
14717	Horde Elite	Humanoid
14718	Horde Laborer	Humanoid
14719	[PH] Alliance Tower Lieutenant	Humanoid
14720	High Overlord Saurfang	Humanoid
14721	Field Marshal Stonebridge	Humanoid
14722	Clavicus Knavingham	Humanoid
14723	Mistina Steelshield	Humanoid
14724	Bubulo Acerbus	Humanoid
14725	Raedon Duskstriker	Humanoid
14726	Rashona Straglash	Humanoid
14727	Vehena	Humanoid
14728	Rumstag Proudstrider	Humanoid
14729	Ralston Farnsley	Humanoid
14730	Revantusk Watcher	Humanoid
14731	Lard	Humanoid
14732	PvP CTF Credit Marker	Not specified
14733	Sentinel Farsong	Humanoid
14734	Revantusk Drummer	Humanoid
14735	ggoodman's flag tester	Humanoid
14736	Primal Torntusk	Humanoid
14737	Smith Slagtree	Humanoid
14738	Otho Moji'ko	Humanoid
14739	Mystic Yayo'jin	Humanoid
14740	Katoom the Angler	Humanoid
14741	Huntsman Markhor	Humanoid
14742	Zap Farflinger	Humanoid
14743	Jhordy Lapforge	Humanoid
14744	Frostwolf Riding Wolf	Beast
14745	Stormpike Riding Ram	Beast
14746	[PH] Horde Tower Lieutenant	Humanoid
14748	Vilebranch Kidnapper	Humanoid
14750	Gurubashi Bat Rider	Humanoid
14751	Frostwolf Battle Standard	Not specified
14752	Stormpike Battle Standard	Not specified
14753	Illiyana Moonblaze	Humanoid
14754	Kelm Hargunth	Humanoid
14755	Tiny Green Dragon	Non-combat Pet
14756	Tiny Red Dragon	Non-combat Pet
14757	Elder Torntusk	Humanoid
14758	Zul'Gurub Trigger	Not specified
14761	Creeping Doom	Not specified
14762	Dun Baldar North Marshal	Humanoid
14763	Dun Baldar South Marshal	Humanoid
14764	Icewing Marshal	Humanoid
14765	Stonehearth Marshal	Humanoid
14766	Iceblood Marshal	Humanoid
14767	Tower Point Marshal	Humanoid
14768	East Frostwolf Marshal	Humanoid
14769	West Frostwolf Marshal	Humanoid
14770	Dun Baldar North Warmaster	Humanoid
14771	Dun Baldar South Warmaster	Humanoid
14772	East Frostwolf Warmaster	Humanoid
14773	Iceblood Warmaster	Humanoid
14774	Icewing Warmaster	Humanoid
14775	Stonehearth Warmaster	Humanoid
14776	Tower Point Warmaster	Humanoid
14777	West Frostwolf Warmaster	Humanoid
14781	Captain Shatterskull	Humanoid
14801	Wild Polymorph Target	Critter
14821	Razzashi Raptor	Beast
14822	Sayge	Humanoid
14823	Silas Darkmoon	Humanoid
14824	GGOODMAN	Humanoid
14825	Withered Mistress	Undead
14826	Sacrificed Troll	Undead
14827	Burth	Humanoid
14828	Gelvas Grimegate	Humanoid
14829	Yebb Neblegear	Humanoid
14830	Unkillable Test Dummy 60 Warrior	Humanoid
14831	Unkillable Test Dummy 63 Warrior	Humanoid
14832	Kerri Hicks	Humanoid
14833	Chronos	Humanoid
14834	Hakkar	Not specified
14841	Rinling	Humanoid
14842	Melnan Darkstone	Humanoid
14843	Kruban Darkblade	Humanoid
14844	Sylannia	Humanoid
14845	Stamp Thunderhorn	Humanoid
14846	Lhara	Humanoid
14847	Professor Thaddeus Paleo	Humanoid
14848	Herald	Not specified
14849	Darkmoon Faire Carnie	Humanoid
14850	Gruk	Humanoid
14851	Bog	Humanoid
14852	Throk	Humanoid
14853	Torg	Humanoid
14854	Kall	Humanoid
14855	Dagg	Humanoid
14856	Mott	Humanoid
14857	Erk	Humanoid
14858	Progk	Humanoid
14859	Guard Taruc	Humanoid
14860	Flik	Humanoid
14861	Blood Steward of Kirtonos	Demon
14862	Emissary Roman'khan	Not specified
14864	Khaz Modan Ram	Beast
14865	Felinni	Beast
14866	Flik's Frog	Beast
14867	Jubjub	Beast
14868	Hornsley	Beast
14869	Pygmy Cockatrice	Beast
14870	Stoneclaw Totem TEST	Totem
14871	Morja	Humanoid
14872	Trok	Humanoid
14873	Okla	Humanoid
14874	Karu	Humanoid
14875	Molthor	Humanoid
14876	Zandalar Headshrinker	Humanoid
14877	High Priest Venoxis Transform Visual	Humanoid
14878	Jubling	Beast
14879	Arathi Basin Battlemaster	Humanoid
14880	Razzashi Skitterer	Beast
14881	Spider	Critter
14882	Atal'ai Mistress	Humanoid
14883	Voodoo Slave	Humanoid
14884	Parasitic Serpent	Beast
14885	[PH] Jon LeCraft	Humanoid
14886	The Good Rabbit	Critter
14887	Ysondre	Dragonkin
14888	Lethon	Dragonkin
14889	Emeriss	Dragonkin
14890	Taerar	Dragonkin
14892	Fang	Critter
14893	Guard Kurall	Humanoid
14894	Swarm of bees	Not specified
14901	Peon	Humanoid
14902	Jin'rokh the Breaker	Humanoid
14903	Al'tabim the All-Seeing	Humanoid
14904	Maywiki of Zuldazar	Humanoid
14905	Falthir the Sightless	Humanoid
14906	Test Guy	Humanoid
14908	Mogg	Humanoid
14909	Pooka	Humanoid
14910	Exzhal	Humanoid
14911	Zandalar Enforcer	Humanoid
14912	Captured Hakkari Zealot	Humanoid
14913	TEST DUDE	Humanoid
14921	Rin'wosho the Trader	Humanoid
14941	High Priestess Jeklik Transform Visual	Humanoid
14942	Kartra Bloodsnarl	Humanoid
14943	Guse's War Rider	Beast
14944	Jeztor's War Rider	Beast
14945	Mulverick's War Rider	Beast
14946	Slidore's Gryphon	Beast
14947	Ichman's Gryphon	Beast
14948	Vipore's Gryphon	Beast
14961	Mirvyna Jinglepocket	Humanoid
14962	Dillord Copperpinch	Humanoid
14963	Gapp Jinglepocket	Humanoid
14964	Hecht Copperpinch	Humanoid
14965	Frenzied Bloodseeker Bat	Beast
14966	High Priest Thekal Transform Visual	Humanoid
14967	High Priestess Mar'li Transform Visual	Humanoid
14968	High Priestess Arlokk Transform Visual	Humanoid
14981	Elfarran	Humanoid
14982	Lylandris	Humanoid
14983	Field Marshal Oslight	Humanoid
14984	Sergeant Maclear	Humanoid
14986	Shade of Jin'do	Undead
14987	Powerful Healing Ward	Not specified
14988	Ohgan	Beast
14989	Poisonous Cloud	Not specified
14990	Defilers Emissary	Humanoid
14991	League of Arathor Emissary	Humanoid
14994	Zandalarian Event Generator	Not specified
15001	PvP A-Mid Credit Marker	Not specified
15002	PvP Mid Credit Marker	Not specified
15003	PvP H-Mid Credit Marker	Not specified
15004	PvP ALT-S Credit Marker	Not specified
15005	PvP ALT-N Credit Marker	Not specified
15006	Deze Snowbane	Humanoid
15007	Sir Malory Wheeler	Humanoid
15008	Lady Hoteshem	Humanoid
15009	Voodoo Spirit	Humanoid
15010	Jungle Toad	Critter
15011	Wagner Hammerstrike	Humanoid
15012	Javnir Nashak	Humanoid
15021	Deathmaster Dwire	Humanoid
15022	Deathstalker Mortis	Humanoid
15041	Spawn of Mar'li	Beast
15042	Zanza the Restless	Humanoid
15043	Zulian Crocolisk	Beast
15045	Arathi Farmer	Not specified
15046	Forsaken Farmer	Not specified
15047	Gurubashi	Not specified
15061	Spirit of Jin'do	Humanoid
15062	Arathi Lumberjack	Not specified
15063	Arathi Blacksmith	Not specified
15064	Forsaken Blacksmith	Not specified
15065	Lady	Critter
15066	Cleo	Critter
15067	Zulian Stalker	Beast
15068	Zulian Guardian	Beast
15069	Heart of Hakkar	Not specified
15070	Vinchaxa	Humanoid
15071	Underfoot	Critter
15072	Spike	Critter
15073	Pat's Hellfire Guy	Not specified
15074	Arathi Miner	Not specified
15075	Forsaken Miner	Not specified
15076	Zandalarian Emissary	Humanoid
15077	Riggle Bassbait	Humanoid
15078	Jang	Humanoid
15079	Fishbot 5000	Mechanical
15080	Servant of the Hand	Humanoid
15081	Gri'lek	Undead
15082	Gri'lek	Undead
15083	Hazza'rah	Undead
15084	Renataki	Undead
15085	Wushoolay	Undead
15086	Arathi Stablehand	Not specified
15087	Forsaken Stablehand	Not specified
15088	Booty Bay Elite	Humanoid
15089	Forsaken Lumberjack	Not specified
15090	Swift Razzashi Raptor	Beast
15091	Zul'Gurub Panther Trigger	Not specified
15101	Zulian Prowler	Beast
15102	Silverwing Emissary	Humanoid
15103	Stormpike Emissary	Humanoid
15104	Swift Zulian Tiger	Beast
15105	Warsong Emissary	Humanoid
15106	Frostwolf Emissary	Humanoid
15107	Arathi Horse	Not specified
15108	Forsaken Horse	Not specified
15109	Primal Blessing Visual	Beast
15110	Gurubashi Prisoner	Humanoid
15111	Mad Servant	Demon
15112	Brain Wash Totem	Totem
15113	Honored Hero	Not specified
15114	Gahz'ranka	Not specified
15115	Honored Ancestor	Not specified
15116	Grinkle	Humanoid
15117	Chained Spirit	Undead
15118	Master Angler Form	Beast
15119	Barrus	Humanoid
15121	Skeletal Magelord	Undead
15122	Gahz'ranka Dead	Not specified
15123	[PH] Kris Zierhut	Humanoid
15124	Targot Jinglepocket	Humanoid
15125	Kosco Copperpinch	Humanoid
15126	Rutherford Twing	Humanoid
15127	Samuel Hawke	Humanoid
15128	Defiler Elite	Humanoid
15130	League of Arathor Elite	Humanoid
15131	Qeeju	Humanoid
15133	Killable Test Dummy 60 Warrior	Humanoid
15134	Outlands Test Dummy Warrior 70	Humanoid
15135	Chromatic Drake Mount	Dragonkin
15136	Hammerfall Elite	Humanoid
15137	Menethil Elite	Humanoid
15138	Silverpine Elite	Humanoid
15139	Gahz'ranka Herald	Not specified
15140	Pat's Splash Guy	Not specified
15141	Portal of Madness	Not specified
15142	Outlands Test Dummy Warrior 60	Humanoid
15143	Outlands Test Dummy Warrior 63	Humanoid
15144	Outlands Test Dummy Warrior 65	Humanoid
15145	Outlands Test Dummy Warrior 67	Humanoid
15146	Mad Voidwalker	Demon
15151	Outlands Test Dummy Warrior 55	Humanoid
15152	Outlands Test Dummy Warrior 56	Humanoid
15153	Outlands Test Dummy Warrior 57	Humanoid
15154	Outlands Test Dummy Warrior 58	Humanoid
15155	Outlands Test Dummy Warrior 59	Humanoid
15156	Outlands Test Dummy Warrior 61	Humanoid
15157	Outlands Test Dummy Warrior 62	Humanoid
15158	Outlands Test Dummy Warrior 64	Humanoid
15159	Outlands Test Dummy Warrior 66	Humanoid
15160	Outlands Test Dummy Warrior 68	Humanoid
15161	Outlands Test Dummy Warrior 69	Humanoid
15162	Scarlet Inquisitor	Humanoid
15163	Nightmare Illusion	Undead
15164	Mulgore Trigger	Not specified
15165	Haughty Modiste	Humanoid
15166	[PH] Luis Barriga	Humanoid
15167	[PH] Luis Test NPC	Humanoid
15168	Vile Scarab	Not specified
15169	Ralo'shan the Eternal Watcher	Humanoid
15170	Rutgar Glyphshaper	Humanoid
15171	Frankal Stonebridge	Humanoid
15172	Glibb	Beast
15173	Outlands Test Dummy Warrior 54	Humanoid
15174	Calandrath	Humanoid
15175	Khur Hornstriker	Humanoid
15176	Vargus	Humanoid
15177	Cloud Skydancer	Humanoid
15178	Runk Windtamer	Humanoid
15179	Mishta	Humanoid
15180	Baristolth of the Shifting Sands	Humanoid
15181	Commander Mar'alith	Humanoid
15182	Vish Kozus	Humanoid
15183	Geologist Larksbane	Humanoid
15184	Cenarion Hold Infantry	Humanoid
15185	Brood of Nozdormu	Dragonkin
15186	Murky	Beast
15187	Cenarion Emissary Jademoon	Humanoid
15188	Cenarion Emissary Blackhoof	Humanoid
15189	Beetix Ficklespragg	Humanoid
15190	Noggle Ficklespragg	Humanoid
15191	Windcaller Proudhorn	Humanoid
15192	Anachronos	Dragonkin
15193	The Banshee Queen	Humanoid
15194	Hermit Ortell	Humanoid
15195	Wickerman Guardian	Undead
15196	Deathclasp	Beast
15197	Darkcaller Yanka	Humanoid
15198	Blackwing	Not specified
15199	Sergeant Hartman	Humanoid
15200	Twilight Keeper Mayna	Humanoid
15201	Twilight Flamereaver	Humanoid
15202	Vyral the Vile	Humanoid
15203	Prince Skaldrenox	Humanoid
15204	High Marshal Whirlaxis	Beast
15205	Baron Kazum	Giant
15206	The Duke of Cynders	Humanoid
15207	The Duke of Fathoms	Not specified
15208	The Duke of Shards	Giant
15209	Crimson Templar	Elemental
15210	Vulculon UNUSED	Humanoid
15211	Azure Templar	Elemental
15212	Hoary Templar	Elemental
15213	Twilight Overlord	Humanoid
15214	Invisible Stalker	Not specified
15215	Mistress Natalia Mar'alith	Humanoid
15216	Male Ghost	Humanoid
15217	Female Ghost	Humanoid
15218	Faire Cannon Trigger	Not specified
15219	Trick - Critter	Critter
15220	The Duke of Zephyrs	Beast
15221	Frankal Invisible Trigger	Not specified
15222	Rutgar Invisible Trigger	Not specified
15223	[PH] [UNUSED] Lord Inquisitor Opalezzix	Humanoid
15224	Dream Fog	Not specified
15226	[UNUSED] Vekniss Builder	Not specified
15227	[UNUSED] Vekniss Hiveshaper	Not specified
15228	[UNUSED] Vekniss Wellborer	Not specified
15229	Vekniss Soldier	Not specified
15230	Vekniss Warrior	Not specified
15231	[UNUSED] Vekniss Patroller	Not specified
15232	[UNUSED] Vekniss Eradicator	Not specified
15233	Vekniss Guardian	Not specified
15234	[UNUSED] Vekniss Swarmer	Not specified
15235	Vekniss Stinger	Not specified
15236	Vekniss Wasp	Not specified
15237	[UNUSED] Vekniss Wrathstinger	Not specified
15238	[UNUSED] Vekniss Hive Reaver	Not specified
15239	[UNUSED] Vekniss Hive Lurker	Not specified
15240	Vekniss Hive Crawler	Not specified
15241	[UNUSED] Vekniss Crusher	Not specified
15242	[UNUSED] Vekniss Demolisher	Not specified
15243	[UNUSED] Vekniss Wasprider	Not specified
15244	[UNUSED] Vekniss Hive Raider	Not specified
15245	[UNUSED] Vekniss Waspguard	Not specified
15246	Qiraji Mindslayer	Not specified
15247	Qiraji Brainwasher	Not specified
15248	[UNUSED] Qiraji Soulbender	Not specified
15249	Qiraji Lasher	Not specified
15250	Qiraji Slayer	Not specified
15251	[UNUSED] Qiraji Slaymaster	Not specified
15252	Qiraji Champion	Not specified
15253	[UNUSED] Qiraji Champion	Not specified
15254	[UNUSED] Qiraji Captain	Not specified
15255	[UNUSED] Qiraji Officer	Not specified
15256	[UNUSED] Qiraji Commander	Not specified
15257	[UNUSED] Qiraji Honor Guard	Not specified
15258	[UNUSED] Qiraji Praetor	Not specified
15259	[UNUSED] Qiraji Imperator	Not specified
15260	Demented Druid Spirit	Not specified
15261	Spirit Shade	Not specified
15262	Obsidian Eradicator	Not specified
15263	The Prophet Skeram	Not specified
15264	Anubisath Sentinel	Not specified
15270	Huum Wildmane	Humanoid
15275	Emperor Vek'nilash	Not specified
15276	Emperor Vek'lor	Not specified
15277	Anubisath Defender	Not specified
15282	Aurel Goldleaf	Humanoid
15286	Xil'xix	Not specified
15288	Aluntir	Not specified
15290	Arakis	Not specified
15293	Aendel Windspear	Humanoid
15299	Viscidus	Not specified
15300	Vekniss Drone	Not specified
15302	Shade of Taerar	Dragonkin
15303	Maxima Blastenheimer	Humanoid
15304	Ancient Mana Spring Totem	Totem
15305	Lord Skwol	Not specified
15306	Bor Wildmane	Humanoid
15307	Earthen Templar	Elemental
15308	Twilight Prophet	Humanoid
15309	Spoops	Humanoid
15310	Jesper	Humanoid
15311	Anubisath Warder	Not specified
15312	Obsidian Nullifier	Not specified
15313	Moonkin (Druid - Night Elf)	Humanoid
15314	Moonkin (Druid - Tauren)	Humanoid
15315	Mylini Frostmoon	Humanoid
15316	Qiraji Scarab	Not specified
15317	Qiraji Scorpion	Not specified
15318	Hive'Zara Drone	Not specified
15319	Hive'Zara Collector	Not specified
15320	Hive'Zara Soldier	Not specified
15322	[UNUSED] Hive'Zara Ambusher	Not specified
15323	Hive'Zara Sandstalker	Not specified
15324	Qiraji Gladiator	Not specified
15325	Hive'Zara Wasp	Not specified
15326	[UNUSED] Hive'Zara Swarmer	Not specified
15327	Hive'Zara Stinger	Not specified
15328	Steam Tonk	Mechanical
15329	[UNUSED] Hive'Zara Scout	Not specified
15330	[UNUSED] Sand Borer	Not specified
15331	[UNUSED] Dune Tunneler	Not specified
15332	[UNUSED] Crystal Feeder	Beast
15333	Silicate Feeder	Beast
15334	Giant Eye Tentacle	Not specified
15335	Flesh Hunter	Not specified
15336	Hive'Zara Tail Lasher	Not specified
15337	[UNUSED] Sand Mold	Not specified
15338	Obsidian Destroyer	Elemental
15339	Ossirian the Unscarred	Not specified
15340	Moam	Not specified
15341	General Rajaxx	Not specified
15342	[UNUSED] Sphinx	Elemental
15343	Qiraji Swarmguard	Not specified
15344	Swarmguard Needler	Not specified
15345	[UNUSED] Daughter of Hecate	Not specified
15346	[UNUSED] Qiraji Wasprider	Not specified
15347	[UNUSED] Qiraji Wasplord	Not specified
15348	Kurinnaxx	Not specified
15349	RC Blimp <PH>	Mechanical
15350	Horde Warbringer	Humanoid
15351	Alliance Brigadier General	Humanoid
15352	Corrupted Water Elemental	Elemental
15353	Katrina Shimmerstar	Humanoid
15354	Rachelle Gothena	Humanoid
15355	Anubisath Guardian	Not specified
15356	Blue Baby Murloc	Non-combat Pet
15357	Purple Baby Murloc	Non-combat Pet
15358	White Baby Murloc	Non-combat Pet
15359	Pink Baby Murloc	Non-combat Pet
15360	Green Baby Murloc	Non-combat Pet
15361	Murki	Beast
15362	Malfurion Stormrage	Humanoid
15363	Spirit Totem	Totem
15364	RC Mortar Tank <PH>	Mechanical
15368	Tonk Mine	Mechanical
15369	Ayamiss the Hunter	Not specified
15370	Buru the Gorger	Not specified
15373	Halloween Pirate Captain	Humanoid
15374	Halloween Undead Pirate	Undead
15375	Halloween Pirate Female	Humanoid
15376	Halloween Male Ghost	Undead
15377	Halloween Female Ghost	Undead
15378	Merithra of the Dream	Dragonkin
15379	Caelestrasz	Dragonkin
15380	Arygos	Dragonkin
15381	Anachronos the Ancient	Dragonkin
15382	Fandral Staghelm	Humanoid
15383	Sergeant Stonebrow	Humanoid
15384	World Trigger	Not specified
15385	Colonel Zerran	Not specified
15386	Major Yeggeth	Not specified
15387	Qiraji Warrior	Not specified
15388	Major Pakkon	Not specified
15389	Captain Drenn	Not specified
15390	Captain Xurrem	Not specified
15391	Captain Qeez	Not specified
15392	Captain Tuubid	Not specified
15393	[UNUSED] Ruins Qiraji Gladiator Named 7	Not specified
15394	Hero of the Horde	Humanoid
15395	Nafien	Humanoid
15410	Anachronos Dragon Form	Dragonkin
15411	Arygos Dragon Form	Dragonkin
15412	Caelestrasz Dragon Form	Dragonkin
15413	Merithra Dragon Form	Dragonkin
15414	Qiraji Wasp	Not specified
15415	Southshore Stink Bomb Counter	Not specified
15419	Kania	Humanoid
15421	Qiraji Drone	Not specified
15422	Qiraji Tank	Not specified
15423	Kaldorei Infantry	Humanoid
15424	Anubisath Conqueror	Not specified
15425	Debug Point	Not specified
15426	Ahn'Qiraj Trigger	Not specified
15427	Merithra's Wake	Not specified
15428	Sand Vortex	Elemental
15429	Disgusting Oozeling	Non-combat Pet
15431	Corporal Carnes	Humanoid
15432	Dame Twinbraid	Humanoid
15434	Private Draxlegauge	Humanoid
15435	Ironforge Brigade Mortarman	Humanoid
15436	Mortar Sergeant Stouthammer	Humanoid
15437	Master Nightsong	Humanoid
15440	Captain Blackanvil	Humanoid
15441	Ironforge Brigade Rifleman	Humanoid
15442	Ironforge Brigade Footman	Humanoid
15443	Janela Stouthammer	Humanoid
15444	Arcanist Nozzlespring	Humanoid
15445	Sergeant Major Germaine	Humanoid
15446	Bonnie Stoneflayer	Humanoid
15448	Private Porter	Humanoid
15449	Hive'Zora Abomination	Not specified
15450	Marta Finespindle	Humanoid
15451	Sentinel Silversky	Humanoid
15452	Nurse Stonefield	Humanoid
15453	Keeper Moonshade	Humanoid
15454	Anachronos Quest Trigger Invisible	Not specified
15455	Slicky Gastronome	Humanoid
15456	Sarah Sadwhistle	Humanoid
15457	Huntress Swiftriver	Humanoid
15458	Commander Stronghammer	Humanoid
15459	Miner Cromwell	Humanoid
15460	Grunt Maug	Humanoid
15461	Shrieker Scarab	Not specified
15462	Spitting Scarab	Not specified
15463	Grace of Air Totem III	Totem
15464	Strength of Earth Totem V	Totem
15466	Minion of Omen	Demon
15467	Omen	Demon
15469	Senior Sergeant T'kelah	Humanoid
15471	Lieutenant General Andorov	Humanoid
15472	[UNUSED] Deep Ooze	Not specified
15473	Kaldorei Elite	Humanoid
15475	Beetle	Critter
15476	Scorpion	Critter
15477	Herbalist Proudfeather	Humanoid
15481	Spirit of Azuregos	Dragonkin
15491	Eranikus, Tyrant of the Dream	Dragonkin
15495	Nighthaven Defender	Humanoid
15498	Windcaller Yessendra	Humanoid
15499	Warden Haro	Humanoid
15500	Keyl Swiftclaw	Humanoid
15502	Andorgos	Humanoid
15503	Kandrostrasz	Humanoid
15504	Vethsera	Humanoid
15505	Canal Frenzy	Beast
15506	Stewvul	Humanoid
15507	Buru the Gorger Transform Visual	Not specified
15508	Batrider Pele'keiki	Humanoid
15509	Princess Huhuran	Not specified
15510	Fankriss the Unyielding	Not specified
15511	Lord Kri	Not specified
15512	Apothecary Jezel	Humanoid
15514	Buru Egg	Not specified
15515	Skinner Jamani	Humanoid
15516	Battleguard Sartura	Not specified
15517	Ouro	Not specified
15518	Auctioneer Grum	Humanoid
15519	Auctioneer Bertram	Humanoid
15520	O'Reily	Beast
15521	Hive'Zara Hatchling	Not specified
15522	Sergeant Umala	Humanoid
15524	Temporary Reindeer	Beast
15525	Doctor Serratus	Humanoid
15526	Meridith the Mermaiden	Humanoid
15527	Mana Fiend	Elemental
15528	Healer Longrunner	Humanoid
15529	Lady Callow	Humanoid
15530	Twilight Master Xarvos	Humanoid
15532	Stoneguard Clayhoof	Humanoid
15533	Bloodguard Rawtar	Humanoid
15534	Fisherman Lin'do	Humanoid
15535	Chief Sharpclaw	Humanoid
15536	Noxxie Razzlebrack	Humanoid
15537	Anubisath Warrior	Not specified
15538	Anubisath Swarmguard	Not specified
15539	General Zog	Humanoid
15540	Windcaller Kaldon	Humanoid
15541	Twilight Marauder Morna	Humanoid
15542	Twilight Marauder	Humanoid
15543	Princess Yauj	Not specified
15544	Vem	Not specified
15545	Cenarion Outrider	Humanoid
15546	Hive'Zara Swarmer	Not specified
15547	Vam	
15549	Elder Morndeep	Humanoid
15552	Doctor Weavil	Humanoid
15553	Doctor Weavil's Flying Machine	Not specified
15554	Number Two	Beast
15555	Hive'Zara Larva	Not specified
15556	Elder Splitrock	Humanoid
15557	Elder Rumblerock	Humanoid
15558	Elder Silvervein	Humanoid
15559	Elder Highpeak	Humanoid
15560	Elder Stonefort	Humanoid
15561	Elder Obsidian	Humanoid
15562	Elder Hammershout	Humanoid
15563	Elder Bellowrage	Humanoid
15564	Elder Darkcore	Humanoid
15565	Elder Stormbrow	Humanoid
15566	Elder Snowcrown	Humanoid
15567	Elder Ironband	Humanoid
15568	Elder Graveborn	Humanoid
15569	Elder Goldwell	Humanoid
15570	Elder Primestone	Humanoid
15571	Maws	Beast
15572	Elder Runetotem	Humanoid
15573	Elder Ragetotem	Humanoid
15574	Elder Stonespire	Humanoid
15575	Elder Bloodhoof	Humanoid
15576	Elder Winterhoof	Humanoid
15577	Elder Skychaser	Humanoid
15578	Elder Wildmane	Humanoid
15579	Elder Darkhorn	Humanoid
15580	Elder Proudhorn	Humanoid
15581	Elder Grimtotem	Humanoid
15582	Elder Windtotem	Humanoid
15583	Elder Thunderhorn	Humanoid
15584	Elder Skyseer	Humanoid
15585	Elder Dawnstrider	Humanoid
15586	Elder Dreamseer	Humanoid
15587	Elder Mistwalker	Humanoid
15588	Elder High Mountain	Humanoid
15589	Eye of C'Thun	Not specified
15590	Ossirian Crystal Trigger	Not specified
15591	Minion of Weavil	Humanoid
15592	Elder Windrun	Humanoid
15593	Elder Starsong	Humanoid
15594	Elder Moonstrike	Humanoid
15595	Elder Bladeleaf	Humanoid
15596	Elder Starglade	Humanoid
15597	Elder Moonwarden	Humanoid
15598	Elder Bladeswift	Humanoid
15599	Elder Bladesing	Humanoid
15600	Elder Skygleam	Humanoid
15601	Elder Starweave	Humanoid
15602	Elder Meadowrun	Humanoid
15603	Elder Nightwind	Humanoid
15604	Elder Morningdew	Humanoid
15605	Elder Riversong	Humanoid
15606	Elder Brightspear	Humanoid
15607	Elder Farwhisper	Humanoid
15608	Medivh	Not specified
15609	Cenarion Scout Landion	Humanoid
15610	Cenarion Scout Azenel	Humanoid
15611	Cenarion Scout Jalia	Humanoid
15612	Krug Skullsplit	Humanoid
15613	Merok Longstride	Humanoid
15614	J.D. Shadesong	Humanoid
15615	Shadow Priestess Shai	Humanoid
15616	Orgrimmar Legion Grunt	Humanoid
15617	Orgrimmar Legion Axe Thrower	Humanoid
15618	Orgrimmar Legion Hexxer	Humanoid
15619	silithus test mob	Humanoid
15620	Hive'Regal Hunter-Killer	Not specified
15621	Yauj Brood	Not specified
15622	Vekniss Borer	Not specified
15623	Xandivious	Demon
15624	Forest Wisp	Not specified
15625	Twilight Corrupter	Demon
15626	Celestine Omencaller	Humanoid
15627	Jarod Shadowsong	Humanoid
15628	Eranikus the Redeemed	Dragonkin
15629	Nightmare Phantasm	Not specified
15630	Spawn of Fankriss	Not specified
15631	Spotlight	Not specified
15632	Test dude for 1.8	Humanoid
15633	Tyrande	Humanoid
15634	Priestess of the Moon	Humanoid
15659	Auctioneer Jaxon	Humanoid
15660	Eranikus Transformed	Humanoid
15661	Baby Shark	Non-combat Pet
15663	War Effort Volunteer	Humanoid
15664	Metzen the Reindeer	Beast
15665	Mounted Reindeer	Undead
15666	Black Qiraji Battle Tank	Not specified
15667	Glob of Viscidus	Not specified
15675	Auctioneer Stockton	Humanoid
15676	Auctioneer Yarly	Humanoid
15677	Auctioneer Graves	Humanoid
15678	Auctioneer Silva'las	Humanoid
15679	Auctioneer Cazarez	Humanoid
15680	Auctioneer Bernal	Humanoid
15681	Auctioneer O'reely	Humanoid
15682	Auctioneer Cain	Humanoid
15683	Auctioneer Naxxremis	Humanoid
15684	Auctioneer Tricket	Humanoid
15685	Southsea Kidnapper	Humanoid
15686	Auctioneer Rhyker	Humanoid
15692	Dark Iron Kidnapper	Humanoid
15693	Jonathan the Revelator	Humanoid
15694	Stormwind Reveler	Humanoid
15695	Vek Twins Trigger	Not specified
15696	War Effort Recruit	Humanoid
15698	Father Winter's Helper	Non-combat Pet
15699	Tranquil Mechanical Yeti	Non-combat Pet
15700	Warlord Gorchuk	Humanoid
15701	Field Marshal Snowfall	Humanoid
15702	Senior Sergeant Taiga	Humanoid
15703	Senior Sergeant Grimsford	Humanoid
15704	Senior Sergeant Kai'jin	Humanoid
15705	Winter's Little Helper	Not specified
15706	Winter Reindeer	Non-combat Pet
15707	Master Sergeant Fizzlebolt	Humanoid
15708	Master Sergeant Maclure	Humanoid
15709	Master Sergeant Moonshadow	Humanoid
15710	Tiny Snowman	Non-combat Pet
15712	Dirt Mound	Not specified
15713	Blue Qiraji Battle Tank	Not specified
15714	Yellow Qiraji Battle Tank	Not specified
15715	Green Qiraji Battle Tank	Not specified
15716	Red Qiraji Battle Tank	Not specified
15717	Ouro Trigger	Not specified
15718	Ouro Scarab	Not specified
15719	Thunder Bluff Reveler	Humanoid
15720	Timbermaw Ancestor	Undead
15721	Mechanical Greench	Beast
15722	Squire Leoren Mal'derath	Humanoid
15723	Booty Bay Reveler	Humanoid
15724	Drunken Bruiser	Humanoid
15725	Claw Tentacle	Not specified
15726	Eye Tentacle	Not specified
15727	C'Thun	Not specified
15728	Giant Claw Tentacle	Not specified
15729	Father Winter's Helper (BIG) gm	Not specified
15730	Pat's Snowcloud Guy	Not specified
15731	Darnassus Commendation Officer	Humanoid
15732	Wonderform Operator	Humanoid
15733	Gnomeregan Commendation Officer	Humanoid
15734	Ironforge Commendation Officer	Humanoid
15735	Stormwind Commendation Officer	Humanoid
15736	Orgrimmar Commendation Officer	Humanoid
15737	Darkspear Commendation Officer	Humanoid
15738	Undercity Commendation Officer	Humanoid
15739	Thunder Bluff Commendation Officer	Humanoid
15740	Colossus of Zora	Not specified
15741	Colossus of Regal	Not specified
15742	Colossus of Ashi	Not specified
15743	Colossal Anubisath Warbringer	Not specified
15744	Imperial Qiraji Destroyer	Not specified
15745	Greatfather Winter's Helper	Humanoid
15746	Great-father Winter's Helper	Humanoid
15747	Qiraji Captain	Not specified
15748	Lesser Anubisath Warbringer	Not specified
15749	Lesser Silithid Flayer	Not specified
15750	Qiraji Major	Not specified
15751	Anubisath Warbringer	Not specified
15752	Silithid Flayer	Not specified
15753	Qiraji Brigadier General	Not specified
15754	Greater Anubisath Warbringer	Not specified
15756	Greater Silithid Flayer	Not specified
15757	Qiraji Lieutenant General	Not specified
15758	Supreme Anubisath Warbringer	Not specified
15759	Supreme Silithid Flayer	Not specified
15760	Winter Reveler	Humanoid
15761	Officer Vu'Shalay	Humanoid
15762	Officer Lunalight	Humanoid
15763	Officer Porterhouse	Humanoid
15764	Officer Ironbeard	Humanoid
15765	Officer Redblade	Humanoid
15766	Officer Maloof	Humanoid
15767	Officer Thunderstrider	Humanoid
15768	Officer Gothena	Humanoid
15769	Resonating Crystal	Not specified
15770	Greater Resonating Crystal	Not specified
15771	Major Resonating Crystal	Not specified
15772	Christmas Darkmaster Gandling	Humanoid
15773	Christmas Cannon Master Willey	Humanoid
15774	Christmas Prince Tortheldrin	Humanoid
15775	Christmas Emperor Dagran Thaurissan	Humanoid
15776	Christmas Warchief Rend Blackhand	Humanoid
15777	Christmas War Master Voone	Humanoid
15778	Mouth Tentacle Mount Visual	Not specified
15780	Human Male Winter Reveler	Humanoid
15781	Human Female Winter Reveler	Humanoid
15782	Dwarf Male Winter Reveler	Humanoid
15783	Dwarf Female Winter Reveler	Humanoid
15784	Night Elf Female Winter Reveler	Humanoid
15785	Troll Female Winter Reveler	Humanoid
15786	Orc Female Winter Reveler	Humanoid
15787	Goblin Female Winter Reveler	Humanoid
15788	Undead Female Winter Reveler	Humanoid
15789	Tauren Female Winter Reveler	Humanoid
15790	Undead Male Winter Reveler	Humanoid
15791	Orc Male Winter Reveler	Humanoid
15792	Troll Male Winter Reveler	Humanoid
15793	Tauren Male Winter Reveler	Humanoid
15794	Night Elf Male Winter Reveler	Humanoid
15795	Goblin Male Winter Reveler	Humanoid
15796	Christmas Goraluk Anvilcrack	Humanoid
15797	Colossus Researcher Sophia	Humanoid
15798	Colossus Researcher Nestor	Humanoid
15799	Colossus Researcher Eazel	Humanoid
15800	Exit Trigger	Not specified
15801	GONG BOY DND DNR	Not specified
15802	Flesh Tentacle	Not specified
15803	Tranquil Air Totem	Totem
15804	Lesser Resonating Crystal	Not specified
15805	Minor Resonating Crystal	Not specified
15806	Qiraji Lieutenant	Not specified
15807	Minor Anubisath Warbringer	Not specified
15808	Minor Silithid Flayer	Not specified
15809	C'Thun Transformation Visual	Not specified
15810	Eroded Anubisath Warbringer	Not specified
15811	Faltering Silithid Flayer	Not specified
15812	Qiraji Officer	Not specified
15813	Qiraji Officer Zod	Not specified
15814	Qiraji Lieutenant Jo-rel	Not specified
15815	Qiraji Captain Ka'ark	Not specified
15816	Qiraji Major He'al-ie	Not specified
15817	Qiraji Brigadier General Pax-lish	Not specified
15818	Lieutenant General Nokhor	Not specified
15832	Father Winter's Helper (BIG) rm	Not specified
15835	Father Winter's Helper (BIG) rf	Not specified
15838	Father Winter's Helper (BIG) gf	Not specified
15839	Might of Kalimdor Grunt	Humanoid
15840	Might of Kalimdor Sergeant	Humanoid
15841	Might of Kalimdor Lieutenant	Humanoid
15842	Might of Kalimdor Mage	Humanoid
15843	Might of Kalimdor Priest	Humanoid
15844	Might of Kalimdor Restorer	Humanoid
15845	Might of Kalimdor Captain	Humanoid
15846	Might of Kalimdor Archer	Humanoid
15847	Might of Kalimdor Shaman	Humanoid
15848	Might of Kalimdor Infantry	Humanoid
15849	Might of Kalimdor Druid	Humanoid
15850	Might of Kalimdor Skirmisher	Humanoid
15851	Might of Kalimdor Marshal	Humanoid
15852	Orgrimmar Elite Shieldguard	Humanoid
15853	Orgrimmar Elite Infantryman	Humanoid
15854	Orgrimmar Elite Cavalryman	Humanoid
15855	Tauren Rifleman	Humanoid
15856	Tauren Primalist	Humanoid
15857	Stormwind Cavalryman	Humanoid
15858	Stormwind Infantryman	Humanoid
15859	Stormwind Archmage	Humanoid
15860	Kaldorei Marksman	Humanoid
15861	Ironforge Infantryman	Humanoid
15862	Ironforge Cavalryman	Humanoid
15863	Darkspear Shaman	Humanoid
15864	Valadar Starsong	Humanoid
15865	Might of Kalimdor Major	Humanoid
15866	High Commander Lynore Windstryke	Humanoid
15867	Might of Kalimdor Archmage	Humanoid
15868	Highlord Leoric Von Zeldig	Humanoid
15869	Malagav the Tactician	Humanoid
15870	Duke August Foehammer	Humanoid
15871	Elder Bronzebeard	Humanoid
15872	Pat's Firework Cluster Guy (BLUE)	Not specified
15873	Pat's Firework Cluster Guy (RED)	Not specified
15874	Pat's Firework Cluster Guy (GREEN)	Not specified
15875	Pat's Firework Cluster Guy (PURPLE)	Not specified
15876	Pat's Firework Cluster Guy (WHITE)	Not specified
15877	Pat's Firework Cluster Guy (YELLOW)	Not specified
15878	Warcaller Finster	Not specified
15879	Pat's Firework Guy - BLUE	Not specified
15880	Pat's Firework Guy - GREEN	Not specified
15881	Pat's Firework Guy - PURPLE	Not specified
15882	Pat's Firework Guy - RED	Not specified
15883	Pat's Firework Guy - YELLOW	Not specified
15884	Pat's Firework Guy - WHITE	Not specified
15885	Pat's Firework Guy - BLUE BIG	Not specified
15886	Pat's Firework Guy - GREEN BIG	Not specified
15887	Pat's Firework Guy - PURPLE BIG	Not specified
15888	Pat's Firework Guy - RED BIG	Not specified
15889	Pat's Firework Guy - WHITE BIG	Not specified
15890	Pat's Firework Guy - YELLOW BIG	Not specified
15891	Lunar Festival Herald	Humanoid
15892	Lunar Festival Emissary	Humanoid
15893	Lunar Firework Credit Marker	Not specified
15894	Lunar Cluster Credit Marker	Not specified
15895	Lunar Festival Harbinger	Humanoid
15896	C'Thun Portal	Not specified
15897	Large Spotlight	Not specified
15898	Lunar Festival Vendor	Humanoid
15899	Lunar Festival NE Vendor (PH)	Humanoid
15900	Lunar Festival NE Harbinger	Humanoid
15901	Vanquished Tentacle	Not specified
15902	Giant Spotlight	Not specified
15903	Sergeant Carnes	Humanoid
15904	Tentacle Portal	Not specified
15905	Darnassus Reveler	Humanoid
15906	Ironforge Reveler	Humanoid
15907	Undercity Reveler	Humanoid
15908	Orgrimmar Reveler	Humanoid
15909	Fariel Starsong	Humanoid
15910	Giant Tentacle Portal	Not specified
15911	Pat's Firework Cluster Guy (BLUE BIG)	Not specified
15912	Pat's Firework Cluster Guy (GREEN BIG)	Not specified
15913	Pat's Firework Cluster Guy (PURPLE BIG)	Not specified
15914	Pat's Firework Cluster Guy (RED BIG)	Not specified
15915	Pat's Firework Cluster Guy (WHITE BIG)	Not specified
15916	Pat's Firework Cluster Guy (YELLOW BIG)	Not specified
15917	Lunar Festival Reveler	Humanoid
15918	Pat's Firework Cluster Guy (ELUNE)	Not specified
15922	Viscidus Trigger	Not specified
15925	Toxic Slime	Not specified
15928	Thaddius	Undead
15929	Stalagg	Undead
15930	Feugen	Undead
15931	Grobbulus	Undead
15932	Gluth	Undead
15933	Poison Cloud	Not specified
15934	Hive'Zara Hornet	Not specified
15936	Heigan the Unclean	Undead
15952	Maexxna	Beast
15953	Grand Widow Faerlina	Humanoid
15954	Noth the Plaguebringer	Undead
15956	Anub'Rekhan	Undead
15957	Ouro Spawner	Not specified
15961	Lunar Festival Sentinel	Humanoid
15962	Vekniss Hatchling	Not specified
15963	The Master's Eye	Not specified
15964	Buru Egg Trigger	Not specified
15972	Alterac Valley Battlemaster	Humanoid
15973	Naxxramas Template	Not specified
15974	Dread Creeper	Beast
15975	Carrion Spinner	Beast
15976	Venom Stalker	Beast
15977	Infectious Skitterer	Beast
15978	Crypt Reaver	Undead
15979	Tomb Horror	Undead
15980	Naxxramas Cultist	Humanoid
15981	Naxxramas Acolyte	Humanoid
15982	[PH] Valentine Reveler, Male	Humanoid
15983	[PH] Valentine Reveler, Female	Humanoid
15984	Sartura's Royal Guard	Not specified
15985	[PH] Eric Maloof Test Guy	Humanoid
15989	Sapphiron	Undead
15990	Kel'Thuzad	Undead
15991	Lady Dena Kennedy	Humanoid
15992	Sam's Test Dummy 1	Humanoid
15993	Sam's Test Dummy 2	Humanoid
15996	Sam's Test Dummy 1 (1)	Humanoid
15997	Sam's Test Dummy 2 (1)	Humanoid
15998	Sam's Test Dummy 1 (2)	Humanoid
15999	Sam's Test Dummy 2 (2)	Humanoid
16001	Aldris Fourclouds	Humanoid
16002	Colara Dean	Humanoid
16003	Deathguard Tor	Humanoid
16004	Elenia Haydon	Humanoid
16005	Lieutenant Jocryn Heldric	Humanoid
16006	InCombat Trigger	Not specified
16007	Orok Deathbane	Humanoid
16008	Temma of the Wells	Humanoid
16009	Tormek Stoneriver	Humanoid
16011	Loatheb	Undead
16012	Mokvar	Humanoid
16013	Deliana	Humanoid
16014	Mux Manascrambler	Humanoid
16015	Vi'el	Humanoid
16016	Anthion Harmon	Humanoid
16017	Patchwork Golem	Undead
16018	Bile Retcher	Undead
16019	Boorana Thunderhoof	Humanoid
16020	Mad Scientist	Undead
16021	Living Monstrosity	Undead
16022	Surgical Assistant	Undead
16023	Allenya Moonshadow	Humanoid
16024	Embalming Slime	Undead
16025	Stitched Spewer	Undead
16026	Flesh Giant B [PH]	Undead
16027	Living Poison	Undead
16028	Patchwerk	Undead
16029	Sludge Belcher	Undead
16030	Maggot	Critter
16031	Ysida Harmon	Humanoid
16032	Falrin Treeshaper	Humanoid
16033	Bodley	Humanoid
16034	Plague Beast	Elemental
16035	Bog Beast B [PH]	Elemental
16036	Frenzied Bat	Beast
16037	Plagued Bat	Beast
16038	Deathhound	Beast
16039	Pack Trainer [PH]	Undead
16040	Pack Handler [PH]	Undead
16041	Shadowhound	Beast
16042	Lord Valthalak	Humanoid
16043	Magma Lord Bokk	Elemental
16044	Mor Grayhoof Trigger	Not specified
16045	Isalien Trigger	Not specified
16046	Jarien and Sothos Trigger	Not specified
16047	Kormok Trigger	Not specified
16048	Lord Valthalak Trigger	Not specified
16049	Lefty	Humanoid
16050	Rotfang	Humanoid
16051	Snokh Blackspine	Humanoid
16052	Malgen Longspear	Humanoid
16053	Korv	Humanoid
16054	Rezznik	Humanoid
16055	Va'jashni	Humanoid
16056	Diseased Maggot	Beast
16057	Rotting Maggot	Beast
16058	Volida	Humanoid
16059	Theldren	Humanoid
16060	Gothik the Harvester	Undead
16061	Instructor Razuvious	Undead
16062	Highlord Mograine	Undead
16063	Sir Zeliek	Undead
16064	Thane Korth'azz	Undead
16065	Lady Blaumeux	Undead
16066	Spectral Assassin	Undead
16067	Skeletal Steed	Undead
16068	Larva	Critter
16069	Gurky	Beast
16070	Garel Redrock	Humanoid
16072	Tidelord Rrurgaz	Humanoid
16073	Spirit of Lord Valthalak	Humanoid
16075	Kwee Q. Peddlefeet	Humanoid
16076	Tharl Stonebleeder	Humanoid
16077	[PH] Alex's Test DPS Mob	Demon
16078	Unkillable Fixed Damage Test Dummy	Humanoid
16079	Theldren Trigger	Not specified
16080	Mor Grayhoof	Humanoid
16081	Spectral Gryphon	Beast
16082	Naxxramas Trigger	Not specified
16083	Mor Grayhoof Transformation Visual	Humanoid
16084	picnic blanket	Not specified
16085	Peddlefeet	Non-combat Pet
16086	Flower Shower	Not specified
16089	Omar the Test Kobold	Humanoid
16090	Rousch	Humanoid
16091	Dirk Thunderwood	Humanoid
16092	Silithis Teleporter	Not specified
16093	Spectral Stalker	Undead
16094	Durik	Humanoid
16095	Gnashjaw	Beast
16096	Steamwheedle Bruiser	Humanoid
16097	Isalien	Humanoid
16098	Empyrean	Beast
16099	[PH] Naxxramas Test Boss	Undead
16100	Ysida's Trigger	Not specified
16101	Jarien	Undead
16102	Sothos	Undead
16103	Spirit of Jarien	Undead
16104	Spirit of Sothos	Undead
16105	Aristan Mottar	Humanoid
16106	Evert Sorisam	Humanoid
16107	Apothecary Staffron Lerent	Humanoid
16108	Fenstad Argyle	Humanoid
16109	Mara Rennick	Humanoid
16110	Annalise Lerent	Humanoid
16111	Love Fool	Mechanical
16112	Korfax, Champion of the Light	Humanoid
16113	Father Inigo Montoy	Humanoid
16114	Scarlet Commander Marjhan	Humanoid
16115	Commander Eligor Dawnbringer	Humanoid
16116	Archmage Angela Dosantos	Humanoid
16117	Plagued Swine	Beast
16118	Kormok	Humanoid
16119	Bone Minion	Undead
16120	Bone Mage	Undead
16121	Mortar	Mechanical
16123	Gremnik Rizzlesprang	Humanoid
16124	Unrelenting Trainee	Humanoid
16125	Unrelenting Deathknight	Undead
16126	Unrelenting Rider	Undead
16127	Spectral Trainee	Undead
16128	Rhonin	Humanoid
16129	Shadow Fissure	Not specified
16131	Rohan the Assassin	Humanoid
16132	Huntsman Leopold	Humanoid
16133	Mataus the Wrathcaster	Humanoid
16134	Rimblat Earthshatter	Humanoid
16135	Rayne	Humanoid
16136	Necrotic Shard	Not specified
16137	Naxxramas Military Sub-Boss Trigger	Not specified
16138	[UNUSED] Scourge Invasion Guardian	Undead
16139	Cenarion Hold Reservist	Humanoid
16140	[UNUSED] Necropolis Crystal, Buttress	Not specified
16141	Ghoul Berserker	Undead
16142	Bile Sludge	Not specified
16143	Shadow of Doom	Undead
16145	Deathknight Captain	Undead
16146	Deathknight	Undead
16148	Spectral Deathknight	Undead
16149	Spectral Horse	Undead
16150	Spectral Rider	Undead
16154	Risen Deathknight	Undead
16156	Dark Touched Warrior	Undead
16157	Doom Touched Warrior	Humanoid
16158	Death Touched Warrior	Humanoid
16163	Deathknight Cavalier	Undead
16164	Shade of Naxxramas	Undead
16165	Necro Knight	Undead
16166	Theldren Kill Credit	Not specified
16167	Bony Construct	Undead
16168	Stoneskin Gargoyle	Undead
16172	Damaged Necrotic Shard	Not specified
16182	Crystal Zapper	Not specified
16184	Nerubian Overseer	Undead
16188	[UNUSED] Buttress Channeler	Not specified
16193	Skeletal Smith	Humanoid
16194	Unholy Axe	Undead
16211	Naxxramas Combat Dummy	Mechanical
16212	Dispatch Commander Metz	Humanoid
16214	Necropolis Controller	Not specified
16215	Unholy Staff	Undead
16216	Unholy Swords	Undead
16218	Tesla Coil	Not specified
16225	Pack Mule	Beast
16226	Guard Didier	Humanoid
16227	Bragok	Humanoid
16228	Argent Dawn Infantry	Humanoid
16229	Injured Argent Dawn Infantry	Humanoid
16230	Cultist Engineer	Not specified
16232	Caravan Mule	Beast
16233	Plaguewing Slug	Not specified
16234	Flesh Ripper	Not specified
16235	Plague Flesh Tentacle	Not specified
16236	Eye Stalk	Not specified
16241	Argent Recruiter	Humanoid
16243	Plague Slime	Not specified
16244	Infectious Ghoul	Undead
16254	Field Marshal Chambers	Humanoid
16255	Argent Scout	Humanoid
16256	Jessica Chambers	Humanoid
16281	Keeper of the Rolls	Humanoid
16283	Packmaster Stonebruiser	Humanoid
16284	Argent Medic	Humanoid
16285	Argent Emissary	Humanoid
16286	Spore	Not specified
16290	Fallout Slime	Undead
16297	Mutated Grub	Not specified
16298	Spectral Soldier	Undead
16299	Skeletal Shocktrooper	Undead
16306	Scourge Invasion Minion, spawner, Ghost/Ghoul	Undead
16336	Scourge Invasion Minion, spawner, Ghost/Skeleton	Undead
16338	Scourge Invasion Minion, spawner, Ghoul/Skeleton	Undead
16356	Scourge Invasion Minion, finder	Not specified
16359	Argent Messenger	Humanoid
16360	Zombie Chow	Undead
16361	Commander Thomas Helleran	Humanoid
16363	Grobbulus Cloud	Not specified
16365	Master Craftsman Omarion	Humanoid
16368	Necropolis Acolyte	Humanoid
16369	Polymorphed Chicken	Critter
16371	Polymorphed Pig	Beast
16372	Polymorphed Sheep	Critter
16373	Polymorphed Rat	Critter
16374	Polymorphed Cockroach	Beast
16375	Sewage Slime	Undead
16376	Craftsman Wilhelm	Humanoid
16377	Polymorphed Turtle	Beast
16378	Argent Sentry	Humanoid
16379	Spirit of the Damned	Undead
16380	Bone Witch	Undead
16381	Archmage Tarsis Kir-Moldir	Humanoid
16382	Patchwork Terror	Undead
16383	Flameshocker	Undead
16384	Argent Dawn Initiate	Humanoid
16385	Lightning Totem	Totem
16386	Necropolis Relay	Not specified
16387	Atiesh	Demon
16390	Deathchill Servant	Undead
16392	Captain Armando Ossex	Humanoid
16394	Pallid Horror	Undead
16395	Argent Dawn Paladin	Humanoid
16396	Stormwind Elite Guard	Humanoid
16398	Necropolis Proxy	Not specified
16399	Bloodsail Traitor	Humanoid
16400	Toxic Tunnel	Not specified
16401	Necropolis	Not specified
16416	Bronn Fitzwrench	Humanoid
16417	Rumsen Fizzlebrack	Humanoid
16418	Mupsi Shacklefridd	Humanoid
16419	Ghost of Naxxramas	Humanoid
16420	Portal of Shadows	Not specified
16421	Necropolis health	Not specified
16422	Skeletal Soldier	Undead
16423	Spectral Apparition	Undead
16427	Soldier of the Frozen Wastes	Undead
16428	Unstoppable Abomination	Undead
16429	Soul Weaver	Undead
16430	Ashbringer Trigger	Not specified
16431	Cracked Necrotic Crystal	Not specified
16432	Undercity Elite Guardian	Undead
16433	Argent Dawn Crusader	Humanoid
16434	Argent Dawn Champion	Humanoid
16435	Argent Dawn Cleric	Humanoid
16436	Argent Dawn Priest	Humanoid
16437	Spectral Spirit	Undead
16438	Skeletal Trooper	Undead
16439	Fairbanks Transformed	Undead
16440	Highlord Mograine	Undead
16441	Guardian of Icecrown	Undead
16445	Terky	Non-combat Pet
16446	Plagued Gargoyle	Undead
16447	Plagued Ghoul	Undead
16448	Plagued Deathhound	Beast
16449	Spirit of Naxxramas	Undead
16450	She number one	Humanoid
16451	Deathknight Vindicator	Undead
16452	Necro Knight Guardian	Undead
16453	Necro Stalker	Beast
16454	She number two	Humanoid
16455	She number three	Humanoid
16456	Poley	Non-combat Pet
16458	Innkeeper Faralia	Humanoid
16474	Blizzard	Not specified
16478	Lieutenant Orrin	Humanoid
16479	Polymorph Clone	Critter
16484	Lieutenant Nevell	Humanoid
16486	Web Wrap	Not specified
16490	Lieutenant Lisande	Humanoid
16493	Lieutenant Dagel	Humanoid
16494	Lieutenant Rukag	Humanoid
16495	Lieutenant Beitha	Humanoid
16505	Naxxramas Follower	Humanoid
16506	Naxxramas Worshipper	Humanoid
16508	Argent Horse	Beast
16509	Argent Warhorse	Beast
16510	Argent Charger	Beast
16511	Argent Mount	Not specified
16512	Argent Deathsteed	Demon
16513	Argent Deathcharger	Demon
16531	Faint Necrotic Crystal	Not specified
16536	test: saved world state	Not specified
16543	Garon Hutchins	Humanoid
16547	Speedy	Beast
16548	Mr. Wiggles	Beast
16549	Whiskers the Rat	Beast
16573	Crypt Guard	Undead
16592	Midsummer Bonfire	Not specified
16604	Blackwing Spell Marker	Not specified
16606	Midsummer Bonfire Despawner	Not specified
16609	Giant Claw Tentacle Test	Not specified
16697	Void Zone	Not specified
16698	Corpse Scarab	Not specified
16701	Spirit of Summer	Non-combat Pet
16775	Spirit of Mograine	Undead
16776	Spirit of Blaumeux	Undead
16777	Spirit of Zeliek	Undead
16778	Spirit of Korth'azz	Undead
16779	Polymorphed Cow	Critter
16781	Midsummer Celebrant	Humanoid
16783	Plague Slime (Blue)	Not specified
16784	Plague Slime (Red)	Not specified
16785	Plague Slime (Green)	Not specified
16786	Argent Quartermaster	Humanoid
16787	Argent Outfitter	Humanoid
16788	Festival Flamekeeper	Humanoid
16803	Deathknight Understudy	Humanoid
16817	Festival Loremaster	Humanoid
16818	Festival Talespinner	Humanoid
16861	Death Lord	Undead
16889	Stormwind Celebrant	Humanoid
16890	Ironforge Celebrant	Humanoid
16891	Yuree	Humanoid
16892	Darnassus Celebrant	Humanoid
16893	Orgrimmar Celebrant	Humanoid
16894	Thunder Bluff Celebrant	Humanoid
16895	Undercity Celebrant	Humanoid
16979	Midsummer Merchant	Humanoid
16980	The Lich King	Not specified
16981	Plagued Guardian	Undead
16982	Plagued Construct	Undead
16983	Plagued Champion	Undead
16984	Plagued Warrior	Undead
16985	Midsummer Merchant Horde Costume	Humanoid
16986	Midsummer Merchant Alliance Costume	Humanoid
16987	Festival Flamekeeper Costume: Tauren	Humanoid
16988	Festival Flamekeeper Costume: Human	Humanoid
16989	Festival Flamekeeper Costume: Troll	Humanoid
16990	Festival Flamekeeper Costume: Dwarf	Humanoid
16995	Mouth of Kel'Thuzad	Not specified
16998	Mr. Bigglesworth	Critter
16999	Johnny McWeaksauce	Humanoid
17003	Cinder Elemental	Elemental
17025	Sapphiron's Wing Buffet	Not specified
17031	Varel Redrock	Humanoid
17032	Varl Stonebleeder	Humanoid
17038	Stormwind Firebreather	Humanoid
17041	Orgrimmar Fireeater	Humanoid
17048	Ironforge Firebreather	Humanoid
17049	Darnassus Firebreather	Humanoid
17050	Thunder Bluff Fireeater	Humanoid
17051	Undercity Fireeater	Humanoid
17055	Maexxna Spiderling	Beast
17066	Ribbon Pole Debug Target	Not specified
17068	Chief Expeditionary Requisitioner Enkles	Humanoid
17069	Emmisary Whitebeard	Humanoid
17070	Apothecary Quinard	Humanoid
17072	Emmisary Gormok	Humanoid
17074	Cenarion Scout	Not specified
17075	Sandworm	Not specified
17078	Jimmy McWeaksauce	Humanoid
17079	General Kirika	Humanoid
17080	Marshal Bluewall	Humanoid
17081	Scout Bloodfist	Humanoid
17082	Rifleman Torrig	Humanoid
17090	Silithus Dust Turnin Quest Doodad	Not specified
17163	Worm Target (DND)	Not specified
17209	William Kielar	Humanoid
17231	Garden Gas	Not specified
17239	[PH] Plaguelands Herald	Not specified
17249	Landro	Humanoid
17254	White Tiger Cub	Beast
17255	Hippogryph Hatchling	Beast
17258	Purple Ogre Costume	Humanoid
17266	Riding Turtle	Beast
17284	Lottery Commissioner [DND]	Not specified
17286	Invisible Man	Not specified
17293	Plague Wave	Not specified
17313	Unkillable Test Dummy Spammer	Humanoid
17415	Lordaeron Mage	Undead
17466	Lordaeron Spirit	Undead
17598	Renn'az	Humanoid
17635	Lordaeron Commander	Humanoid
17647	Lordaeron Soldier	Humanoid
17660	Skeletal Gryphon	Beast
17685	Unkillable Test Dummy 60 No Armor	Humanoid
17688	Crown Guard Horde Capture Quest Doodad	Not specified
17689	<TXT>Crown Guard Capture Quest Doodad	Not specified
17690	<TXT>Eastwall Capture Quest Doodad	Not specified
17691	Eastwall Horde Capture Quest Doodad	Not specified
17696	<TXT>Northpass Capture Quest Doodad	Not specified
17697	Northpass Horde Capture Quest Doodad	Not specified
17698	<TXT>Plaguewood Capture Quest Doodad	Not specified
17699	Plaguewood Horde Capture Quest Doodad	Not specified
17719	Ironforge Gryphon Rider	Humanoid
17720	Orgrimmar Wyvern Rider	Humanoid
17765	Alliance Silithyst Sentinel	Humanoid
17766	Horde Silithyst Sentinel	Humanoid
17794	Alliance Tower Buffer	Not specified
17795	Horde Tower Buffer	Not specified
17804	Squire Rowe	Humanoid
17869	Silithus Spice Sandworm Mortar Target	Not specified
17995	Lordaeron Veteran	Humanoid
17996	Lordaeron Fighter	Humanoid
18039	Spirit of Victory	Not specified
18078	The Evil Rabbit	Critter
18153	Spirit Healer (DND)	Humanoid
18199	Silithus Dust Turnin Quest Doodad Horde	Not specified
20735	Archmage Lan'dalock	Humanoid
21010	AQ War Cenarion Hold Wave Trigger	
23909	Sinister Squashling	Non-combat Pet
28301	ZP - Retch! Bunny	Not specified
28686	Caliel Brightwillow	Humanoid
28687	Amisi Azuregaze	Humanoid
28694	Alard Schmied	Humanoid
28774	Andrew Matthews	Humanoid
28776	Elizabeth Ross	Humanoid
28989	Aemara	Humanoid
28990	Anthony Durain	Humanoid
29049	Arille Azuregaze	Humanoid
29491	Karandonna	Humanoid
29512	Ainderu Summerleaf	Humanoid
29534	"Baroness" Llana	Humanoid
29537	Darahir	Humanoid
29538	Hexil Garrot	Humanoid
29547	Applebough	Humanoid
29568	"Techs" Rickard Rustbolt	Humanoid
29660	Sai	Humanoid
30028	Plague Zombie	Undead
30029	Plague Zombie	Undead
30030	Plague Zombie	Undead
30104	Adamman the Trader	Humanoid
30137	Shifty Vickers	Humanoid
30726	Archivist Betha	Humanoid
30885	Blazik Fireclaw	Humanoid
31282	Argent Healer	Humanoid
31439	Archmage Timear	Humanoid
32216	Mei Francis	Humanoid
32287	Archmage Alvareaux	Humanoid
32330	Minzi the Minx	Humanoid
32333	"Dapper" Danik Blackshaft	Humanoid
32334	Nixi Fireclaw	Humanoid
32337	Christi Stockton	Humanoid
32403	Sandra Bartan	Humanoid
32411	Afsaneh Asrar	Humanoid
32413	Isirami Fairwind	Humanoid
32424	Laire Brewgold	Humanoid
32425	Galkara the Assassin	Humanoid
32426	Coira Longrifle	Humanoid
32451	Dalaran Citizen	Humanoid
32453	Dalaran Citizen	Humanoid
32454	Dalaran Citizen	Humanoid
32494	Dalaran Child	Humanoid
32604	Seiren	Humanoid
32631	Alfred Copperworth	Humanoid
32668	Emi	Humanoid
32669	Colin	Humanoid
32679	Darthalia Ebonscorch	Humanoid
32685	Kitz Proudbreeze	Humanoid
32688	Archmage Tenaj	Humanoid
32708	Narestel Palestar	Humanoid
32714	Moon Priestess Nici	Humanoid
32716	Linzi Redgrin	Humanoid
32728	Illusionist Karina	Humanoid
32735	Alchemist Burroughs	Humanoid
32737	Archmage John Nicholas	Humanoid
32738	Kat Sunflower	Humanoid
32739	Baroness Zildjia	Humanoid
32740	Archmage Rheaume	Humanoid
32741	Conjurer Weinhaus	Humanoid
32744	Bakor the Gangly	Humanoid
32745	Amera Sky	Humanoid
32746	Geffon the Unruly	Humanoid
32747	Mendez Nightshadow	Humanoid
32748	Bimble Sparkfingers	Humanoid
34156	Venomhide Ravasaur	Beast
34365	Orphan Matron Aria	Humanoid
35826	Kaye Toogie	Undead
36856	Shandy Glossgleam	Humanoid
40833	Tiala Whitemane	Humanoid
41861	Fayran Elthas	Humanoid
41938	Tremor Totem	Totem
41940	Windfury Totem	Totem
42604	Elemental Resistance Totem	Totem
42605	Flametongue Totem	Totem
43408	Aili Greenwillow	Humanoid
43411	Lenedil Moonwing	Humanoid
49808	Grenhild Darktalon	Humanoid
55571	Lunar Lantern	Non-combat Pet
55574	Festival Lantern	Non-combat Pet
61544	Orphan Spell Visual Invisible Holder	Not specified
71488	Blossoming Ancient	Non-combat Pet
91914	Auction House	Humanoid
121295	Invisible Stalker	Humanoid
130357	Invisible Stalker	Humanoid
162539	World Talent Master	Humanoid
165189	Cat	Beast
166359	Zulian Tiger	Beast
167875	RTC Player Dummy	Not specified
168833	Nate Yurisist	Humanoid
168834	Phlas Kanfrost	Humanoid
169106	Shea Dorrisist	Humanoid
173338	Invisible Bunny	Not specified
173754	Major Mattingly	Not specified
173758	Overlord Runthak	Not specified
174404	Invisible Bunny	Not specified
176437	Heigan Aggro Trigger	Not specified
176443	Dummy	Mechanical
176525	The Prophet Skeram	Not specified
176546	Call for Help Trigger	Not specified
176547	Call for Help Trigger	Not specified
176552	Orgrimmar	Not specified
176553	Stormwind	Not specified
176663	Call for Help Trigger	Not specified
176721	Dummy	Mechanical
177063	Spellcaster Dummy	Undead
177469	Boss Dummy	Mechanical
183709	Season 01 Controller - Era	Not specified
183713	Season 02 Controller - Fresh Start	Not specified
184157	Apprentice Watcher	Humanoid
184169	Apprentice Watcher	Humanoid
184208	Soul Fragment	Not specified
184290	Franclorn Forgewright	Humanoid
184314	Beta Vendor and Raid Teleporter	Humanoid
184320	Cap'n Placeholder	Humanoid
184361	Image of Shazzrah	Humanoid
184367	Core Hound	Beast
184383	Sulfuron Harbinger	Humanoid
184410	Onyxian Warder	Dragonkin
184480	Rain of Fire Stalker	Not specified
185273	Firemaw Trigger	Not specified
185317	Incubus	Demon
185320	Unstable Chromatic Drake	Dragonkin
185331	Avelina Lilly Projection	Humanoid
185332	Isaac Pearson Projection	Humanoid
185333	Avelina Lilly	Humanoid
185334	Isaac Pearson	Humanoid
185335	Summoned Incubus	Demon
185336	Jezelle's Incubus	Demon
185342	Ruby Breath Trigger	Not specified
185371	Emerald Breath Trigger	Not specified
185378	Azure Breath Trigger	Not specified
185379	Obsidian Breath Trigger	Not specified
185380	Bronze Breath Trigger	Not specified
185400	Talarian	Humanoid
185401	Elodrius	Humanoid
185403	Cyriden Farseeker	Humanoid
185404	Relathor Moonsong	Humanoid
185536	Suppression Device Trigger	Not specified
185560	Satyr Vision	Demon
185585	Flame Patch	Not specified
185590	Dream Fog	Not specified
185605	Chromatic Drakonid Spawner	Not specified
185631	Corrupted Weapon	Undead
185650	Dream Breath Trigger	Not specified
185658	Corrupted Weapon	Undead
185746	Bouncing Bolt	Not specified
185760	Nightmare Brambles	Not specified
185791	Ghostly Placeholder	Humanoid
185859	Wing Buffet Trigger	Not specified
185868	[DNT] Electricity Visual Trigger	Not specified
186130	[DNT] Ebonroc and Flamegor Controller	Not specified
186348	The Prophet Skeram	Not specified
186506	[DNT] Frost Tomb	Not specified
187162	Eye of C'Thun	Not specified
187237	Stalker	Critter
187274	Stalker	Critter
187309	Eye of C'Thun	Not specified
187327	Claw Tentacle	Not specified
187345	Eye Tentacle	Not specified
187346	Giant Claw Tentacle	Not specified
187383	AQ40 Bonus Difficulty Trigger	Not specified
187564	AQ40 Bonus Difficulty Indicator	Not specified
187664	Fungal Spore Cluster	Not specified
187724	Mad Scientist	Undead
187725	Deathknight Captain	Undead
187728	Necropolis Acolyte	Humanoid
187729	Patchwork Golem	Undead
187798	Corrupted Weapon	Undead
187801	Corrupted Weapon	Undead
187832	Skeletal Hitching Post	Not specified
187978	Thaddius Mechanic Stalker	Not specified
187993	Plagued Ghoul	Undead
188018	Dread Stalker	Undead
188109	Tentacle Portal	Not specified
188110	Tentacle Portal	Not specified
188111	Tentacle Portal	Not specified
188119	Claw Tentacle	Not specified
188131	Giant Claw Tentacle	Not specified
188134	Eye Tentacle	Not specified
188147	Tentacle Portal	Not specified
188148	Tentacle Portal	Not specified
188170	Giant Tentacle Portal	Not specified
188178	Tentacle Portal	Not specified
188182	Tentacle Portal	Not specified
188183	Giant Tentacle Portal	Not specified
189047	[DNT] Quick Sand	Not specified
200571	Artificer Terothordius	Humanoid
201722	Ghamoo-ra	Beast
201854	Cutty	Humanoid
201933	Spellfrost Orb	Not specified
202060	Frozen Murloc	Humanoid
202079	Shadowfiend	Not specified
202093	Polymorphed Apprentice	Critter
202116	Cut-throat Mugger	Humanoid
202387	Eye of the Void	Undead
202390	Homunculus	Undead
202391	Homunculus	Undead
202392	Homunculus	Undead
202699	Baron Aquanis	Elemental
202838	Fathom Elemental	Elemental
202839	Riptide Elemental	Elemental
202840	Torrent Elemental	Elemental
203079	Wandering Swordsman	Humanoid
203138	Anvilrage Overseer	Humanoid
203139	Son of Arugal	Humanoid
203147	Whirlpool	Not specified
203218	Giant Whirlpool	Not specified
203226	Viktoria Woods	Humanoid
203279	Riptide Essence	Not specified
203475	Liv Bradford	Humanoid
203478	Stuart	Humanoid
203694	Riding Lobster (Dead)	Humanoid
204068	Lady Sarevess	Humanoid
204070	Soboz	Demon
204091	Blackfathom Elite	Humanoid
204253	Blackfathom Elite Spawner	Humanoid
204256	Damien Kane	Humanoid
204346	Treant	Elemental
204503	Dead Acolyte	Humanoid
204545	Tim's Stalker 01	Not specified
204645	Blackfathom Elite	Humanoid
204675	Rune Scrying Stalker	Humanoid
204758	Exploded Corpse	Undead
204827	Adventurer's Remains	Humanoid
204921	Gelihast	Humanoid
204937	Adventurer's Spirit	Humanoid
204940	Puddle	Humanoid
204960	Chomp	Humanoid
204961	Snarly	Humanoid
204962	Tidelurker Mrrglrlr	Humanoid
204989	Wounded Adventurer	Humanoid
205153	Ada Gelhardt	Humanoid
205278	Brother Romulus	Humanoid
205382	Mokwa	Beast
205383	Hunter's Vision	Beast
205422	Hunter's Vision	Beast
205423	Hunter's Vision	Beast
205635	Takoda Sunmane	Humanoid
205692	Rustling Bush	Not specified
205700	Venture Co. Poacher	Humanoid
205724	Blackfathom Tendril	Not specified
205729	Boarton Shadetotem	Humanoid
205733	Blackfathom Pearl	Humanoid
205765	Murloc Egg	Humanoid
205767	Void Murloc	Not specified
205805	Water Elemental	Elemental
206152	SoD Test Dummy 25	Humanoid
206153	SoD Test Dummy 26	Humanoid
206154	SoD Test Dummy 27	Humanoid
206155	SoD Test Dummy 28	Humanoid
206217	Bubble Beam Stalker	Humanoid
206245	Unleashed Nature Spirit	Elemental
206248	Wooden Effigy	Not specified
207010	Telemachus	Humanoid
207356	Lorgus Jett	Humanoid
207358	Blackfathom Tide Priestess	Humanoid
207359	Blackfathom Tide Priestess	Humanoid
207367	Blackfathom Tide Priestess	Humanoid
207397	Corrupted Windfury Totem	Not specified
207457	Corrupted Lightning Shield Totem	Not specified
207515	Lurkmane	Humanoid
207520	Invisible Stalker	Not specified
207527	Corrupted Molten Fury	Not specified
207576	Corrupted Molten Fury Totem	Not specified
207577	Lunar Stone	Not specified
207588	Mulgore Lunar Stone Invisible Stalker	Not specified
207637	Vateya Timberhoof	Humanoid
207743	Netali Proudwind	Humanoid
207754	Mooart	Humanoid
207795	Galvanic Icon	Totem
207957	Vahi Bonesplitter	Humanoid
208023	Gru'ark	Humanoid
208036	Ba'so	Humanoid
208071	Back-alley Mugger	Humanoid
208124	Raluk	Beast
208127	Hunter's Vision	Beast
208128	Hunter's Vision	Beast
208158	Hunter's Vision	Beast
208179	Rustling Bush	Not specified
208180	Razormane Poacher	Humanoid
208184	Razzil	Humanoid
208196	Gillgar	Humanoid
208226	Darmak Bloodhowl	Humanoid
208275	Frozen Makrura	Humanoid
208307	Serpent Loa	Not specified
208309	Loa Altar	Not specified
208518	Gaeriyan	Humanoid
208546	Brazier of Embersight	Not specified
208565	Altar of the Light	Not specified
208619	Dorac Graves	Humanoid
208638	Fyodi	Beast
208652	Junni Steelpass	Humanoid
208682	Denton Bleakway	Humanoid
208711	Toby	Humanoid
208712	Odd Melon	Critter
208752	Frozen Trogg	Humanoid
208758	Junior Apothecary	Humanoid
208802	Wounded Adventurer	Humanoid
208809	Hunter's Vision	Beast
208810	Hunter's Vision	Beast
208811	Hunter's Vision	Beast
208812	Jorul	Beast
208841	Revered Champion	Undead
208842	The Gardener	Dragonkin
208843	Abominable Snowman	Beast
208844	Scarlet Revenant	Humanoid
208845	Par'kourc	Humanoid
208846	Sun Admirer	Undead
208847	The Snatcher	Humanoid
208875	Back-alley Mugger	Humanoid
208876	Cut-throat Mugger	Humanoid
208886	Blackrat	Humanoid
208919	Blueheart	Humanoid
208920	Penny Hawkins	Humanoid
208927	Dead Acolyte	Humanoid
208974	Dark Iron Poacher	Humanoid
208975	Rustling Bush	Not specified
209002	Gaklik Voidtwist	Humanoid
209004	Bruart	Humanoid
209209	Blackfathom Elite	Humanoid
209213	Murloc Spawner	Humanoid
209214	Blackfathom Murloc	Humanoid
209511	Oasis Snapjaw Hatchling	Critter
209524	Patrolling Cheetah	Beast
209548	Secret Agent	Beast
209607	Lieutenant Stonebrew	Humanoid
209608	Delwynna	Humanoid
209678	Twilight Lord Kelris	Humanoid
209742	Desert Mirage	Humanoid
209758	Invading Nightmare	Not specified
209773	Dream Copy	Not specified
209797	Bruuz	Beast
209806	Waterfall Test	Not specified
209811	Rustling Bush	Not specified
209812	Fallenroot Poacher	Demon
209815	Phantasmal Priestess	Undead
209830	Phantasmal Statue	Not specified
209872	Syllart	Humanoid
209889	Barebones	Undead
209908	Heretic Idol	Not specified
209928	Mowgh	Beast
209939	Hunter's Vision	Beast
209940	Hunter's Vision	Beast
209941	Hunter's Vision	Beast
209948	Relaeron	Humanoid
209949	Sickly Deer	Critter
209954	Demonic Remains	Not specified
209958	Graix	Demon
210006	Battle Totem	Not specified
210107	Kackle	Beast
210451	Lady Sedorax	Humanoid
210482	Paxnozz	Beast
210483	Aggressive Squashling	Elemental
210487	Horror of the Deep	Not specified
210501	Harvest Reaper Prototype	Mechanical
210528	Terrified Soul	Undead
210533	Silverspur	Beast
210537	Undying Laborer	Undead
210549	Defias Scout	Humanoid
210697	Captain Namier	Undead
210750	M'grrgl	Beast
210802	Webbed Victim	Not specified
210845	Jixo Madrocket	Humanoid
210887	Unsuspecting Pridewing	Beast
210901	Stonetalon Wyvern stalker	Not specified
210995	Alonso	Humanoid
211022	Owen Thadd	Humanoid
211033	Garion Wendell	Humanoid
211042	Green Dragon Whelp	Dragonkin
211043	Alonso	Humanoid
211146	Lost Adventurer	Humanoid
211183	Secret Agent	Humanoid
211188	Maethra Slagheart	Humanoid
211200	Agon	Not specified
211225	Baj'ura	Humanoid
211229	Dietrich Praice	Humanoid
211269	Summoned Wisp	Not specified
211274	Ashenvale Wisp Target	Not specified
211279	Corrupt Spirit Beast	Not specified
211298	Syrnoya	Humanoid
211330	Suspicious Target	Not specified
211338	Vile Fin Hunter	Humanoid
211552	"C"	Not specified
211653	Grizzby	Humanoid
211736	Grizzled Protector	Beast
211764	Gefell	Humanoid
211765	Gemela	Humanoid
211834	Power Word: Barrier	Totem
211839	Test Boss	Humanoid
211875	Decayed Elemental	Elemental
211941	Dream Stalker	Not specified
211951	Koartul	Beast
211952	Omni Diffusion Armor	Mechanical
211953	Bulky Protective Ironweave	Mechanical
211954	Electrostatic Discharge Shielding	Mechanical
211955	Auxiliary Anti-Tamper Mechanism	Mechanical
211956	Scarimous the Wandering	Giant
211965	Carrodin	Beast
211967	Leech Stalker Corpse	Beast
212157	Decoy Totem	Totem
212159	Old Serra'kis	Beast
212186	Grugimdern	Humanoid
212209	Vodyanoi	Not specified
212252	Harvest Golem V000-A	Mechanical
212261	Awakened Lich	Undead
212330	Explrgl	Beast
212333	Blackfathom Tendril	Not specified
212334	Dead Twilight Cultist	Humanoid
212443	Nightmare Stalker	Not specified
212458	Phantasmal Crustacean	Beast
212461	Phantasmal Servant	Elemental
212462	Phantasmal Softshell	Humanoid
212463	Phantasmal Snapjaw	Beast
212468	Invading Nightmare	Not specified
212598	Recke Grinnes	Humanoid
212667	Fettered Elemental	Elemental
212674	Death's Head Shaman	Not specified
212678	Earth Elemental	Not specified
212692	Bound Elemental	Elemental
212694	Hirzek	Humanoid
212699	Silverwing Archer	Humanoid
212703	Silverwing Dryad	Humanoid
212706	Silverwing Druid	Humanoid
212707	Larodar	Humanoid
212727	Warsong Grunt	Humanoid
212728	Warsong Raider	Humanoid
212729	Warsong Shaman	Humanoid
212730	Tojara	Humanoid
212753	Tortured Soul	Undead
212763	Sadistic Fiend	Demon
212801	Jubei	Humanoid
212802	Moogul the Sly	Humanoid
212803	Ceredwyn	Humanoid
212804	Centrius	Humanoid
212809	Wailing Spirit	Undead
212837	Primordial Anomaly	Elemental
212934	Kazragore	Humanoid
212953	Felore Moonray	Humanoid
212969	Kazragore	Humanoid
212970	Felore Moonray	Humanoid
213077	Elaine Compton	Humanoid
213334	Aku'mai	Not specified
213444	Mysterious Traveler	Humanoid
213445	Raszel Ander	Humanoid
213450	Felguard	Demon
213451	Cleansing Elemental	Elemental
213452	Corrosion Elemental	Elemental
213540	Mysterious Traveler	Humanoid
213595	Void Elemental	Elemental
213659	Dark Ritual Portal	Critter
213708	Legion Hound	Demon
213709	Mannoroc Lasher	Demon
213710	Felguard	Demon
213711	Searing Infernal	Demon
213795	Gharrik	Beast
213994	Corrosive Droplet	Elemental
214000	Corrosive Pool Stalker	Elemental
214063	Temporal Anomaly	Not specified
214070	Jornah	Humanoid
214096	Dokimi	Humanoid
214098	Gishah	Humanoid
214099	Tamelyn Aldridge	Humanoid
214101	Marcy Baker	Humanoid
214129	Venture Co. Light Shredder	Mechanical
214133	Breath Stalker	Elemental
214190	Blackfathom Pearl	Humanoid
214208	N'ora Anyheart	Humanoid
214212	Shadowy Figure	Humanoid
214254	Pool of Shadow Stalker	Elemental
214440	Demolition Explosives	Not specified
214456	Dro'zem the Blasphemous	Humanoid
214458	Baron Aquanis	Elemental
214468	Ghamoo-ra	Elemental
214469	Lady Sarevess	Humanoid
214519	Incinerator Gar'im	Humanoid
214523	Blackfathom Elite	Humanoid
214524	Gelihast	Elemental
214525	Lorgus Jett	Elemental
214526	Twilight Lord Kelris	Elemental
214527	Aku'mai	Elemental
214528	Boss Dummy	Mechanical
214529	Brave Stonetorch	Humanoid
214530	Ardelle Dralta	Humanoid
214589	Cozy Sleeping Bag	Not specified
214603	Blackfathom Tide Priestess	Humanoid
214612	Aku'mai Fisher	Beast
214658	Ashenvale Arcane Shard Stalker	Not specified
214695	Peon	Humanoid
214830	Wisp	Critter
214837	Cheddar	Critter
214876	Davius Voidstar	Humanoid
214914	Blackfathom Pearl	Humanoid
214954	Rix Xizzix	Humanoid
215062	Supplicant	Humanoid
215068	[DNT] Kill Credit - Priest - Meditation Sharing Tutorial	Beast
215072	Loa Altar	Not specified
215081	Bat Loa	Not specified
215095	Supplicant	Humanoid
215096	Supplicant	Humanoid
215097	Supplicant	Humanoid
215098	Supplicant	Humanoid
215108	Aku'mai Snapjaw	Beast
215367	Dawnwatcher Selgorm	Humanoid
215369	Bashana Runetotem	Humanoid
215643	Tokal	Humanoid
215655	Illari Duskfeather	Humanoid
215688	Unkillable Test Dummy 25 Warrior	Humanoid
215709	Void Zone	Not specified
215728	Crowd Pummeler 9-60	Mechanical
215849	Doan Karhan	Humanoid
215850	Raszel Ander	Humanoid
215854	Shadowbinder Acolyte	Humanoid
215855	Shadowbinder Acolyte	Humanoid
215890	Gear Toss Stalker	Humanoid
215974	Des'Altek	Demon
216098	Stalker	Not specified
216126	Invisible Stalker	Not specified
216145	Gnomeregan Smash Stalker	Elemental
216289	Orokai	Humanoid
216310	Rotting Ancient	Giant
216437	Ancient Sapling	Not specified
216445	Ancient Sapling	Not specified
216448	Ancient Sapling	Not specified
216451	Ancient Sapling	Not specified
216463	Ailgrha Splittusk	Humanoid
216474	Ravaging Tempest	Elemental
216620	Unkillable Test Dummy	Humanoid
216659	Fallenroot Satyr	Demon
216660	Fallenroot Rogue	Demon
216661	Blackfathom Tide Priestess	Humanoid
216662	Blackfathom Oracle	Humanoid
216664	Sprok	Humanoid
216665	Gnomeregan Evacuee	Humanoid
216666	Techbot	Mechanical
216667	Addled Leper	Humanoid
216668	Irradiated Invader	Humanoid
216669	Caverndeep Pillager	Humanoid
216670	Caverndeep Looter	Humanoid
216671	Caverndeep Invader	Humanoid
216672	Namdo Bizzfizzle	Humanoid
216810	Desiccated Fallout	Elemental
216854	Freewind Post Wyvern	Beast
216902	Wulmort Jinglepocket	Humanoid
216915	Strange Snowman	Not specified
216924	Kaymard Copperpinch	Humanoid
216931	The Abominable Greench	Beast
216937	Blood Moon Listener Stalker	Humanoid
217049	Mirror Image	Humanoid
217215	Irradiated Cloud	Not specified
217216	Grubbis Controller	Not specified
217221	Stalker	Not specified
217280	Grubbis	Humanoid
217290	Ogre Lightning Rod	Not specified
217300	Skonk	Humanoid
217302	Tam'kar	Humanoid
217305	Ancient Fire Elemental	Elemental
217308	Irradiated Goo	Elemental
217387	Brother Atticus	Undead
217392	Flameseer Dubelen	Humanoid
217412	Amaryllis Webb	Undead
217418	Zai'enki	Not specified
217580	Seductress Ceeyna	Demon
217582	Caverndeep Ambusher	Humanoid
217588	Arbor Tarantula	Critter
217589	Hay Weevil	Critter
217590	Flesh Picker	Critter
217605	Void Seeker	Demon
217620	Reckless Warlock	Humanoid
217669	Scorched Screeching Roguefeather	Humanoid
217683	Altar of the Wind Spirit	Not specified
217689	Ziri "The Wrench" Littlesprocket	Humanoid
217703	Singed Highperch Consort	Beast
217706	Kazragore	Humanoid
217707	Felore Moonray	Humanoid
217711	Seared Needles Cougar	Beast
217733	Caverndeep Pillager	Humanoid
217783	Bloodscalp Guerrilla	Humanoid
217836	Needletooth	Beast
217862	Reconstructed Staff of Des'Altek	Not specified
217907	Chicken TEST	Critter
217908	Willing Sacrifice	Humanoid
217942	Trogg Monster Random	Humanoid
217943	Scarlet Crusade Assassin	Humanoid
217945	Domesticated Attack Chicken	Beast
217956	Chomper	Beast
217957	Slain Scarlet Crusader	Humanoid
217969	Blastmaster Emi Shortfuse	Humanoid
217980	Julien Faranister	Humanoid
217987	Giga Dummy	Mechanical
217996	Aeonas	Humanoid
218007	Josh's Kill Credit Creature 1	Humanoid
218019	Combat Dummy	Not specified
218020	Combat Dummy	Not specified
218021	Combat Dummy	Not specified
218029	Witherbark Champion	Humanoid
218032	Witherbark Goliath	Humanoid
218057	Crowd Pummeler Bleacher Stalker	Humanoid
218089	Scarlet Squire Corpse	Humanoid
218090	Scarlet Crusader Corpse	Humanoid
218093	Burning Blade Acolyte Corpse	Humanoid
218095	Burning Blade Acolyte Corpse	Humanoid
218115	Mai'zin	Humanoid
218160	Aeonas the Vindicated	Humanoid
218229	Captain Aransas	Humanoid
218230	Wendel Mathers	Humanoid
218231	Highlands Knight	Undead
218232	Kha'damu	Humanoid
218233	Forest Troll Shadow Priest	Humanoid
218234	Ogre Magi	Humanoid
218235	Gnoll Overseer	Humanoid
218236	Red Bag	Not specified
218237	Wirdal Wondergear	Humanoid
218238	Josh's Kill Credit Creature 2	Humanoid
218240	Tower Defense Automaton	Humanoid
218241	Shadowy Figure	Humanoid
218242	STX-04/BD	Mechanical
218243	STX-13/LL	Mechanical
218244	STX-25/NB	Mechanical
218245	STX-37/CN	Mechanical
218246	Gurgthock	Humanoid
218249	Slitherblade Tide Priestess	Humanoid
218262	Leprous Assistant	Humanoid
218263	Leprous Machinesmith	Humanoid
218273	Wandering Swordsman	Humanoid
218343	Leprous Defender	Humanoid
218344	Explosive Egg	Mechanical
218345	Gnomeregan Items	Humanoid
218349	Walking Bomb	Mechanical
218386	Breath Stalker	Elemental
218434	[DNT] Invisible Stalker	Not specified
218460	[DNT] Invisible Stalker	Not specified
218461	[DNT] Invisible Stalker	Not specified
218462	[DNT] Invisible Stalker	Not specified
218537	Mekgineer Thermaplugg	Humanoid
218538	STX-96/FR	Mechanical
218571	Shade of Eranikus	Dragonkin
218606	Lumbering Dreamwalker	Elemental
218610	Test Creature	Not specified
218616	Balnazzar	Demon
218624	Atal'alarion	Humanoid
218627	Pillar Stalker	Not specified
218631	Screeching Terror	Undead
218673	Shade of Balnazzar	Undead
218683	Wendel Mathers	Humanoid
218690	Kha'damu	Humanoid
218706	Test Visual	Humanoid
218718	Ogom the Wretched	Undead
218721	Jammal'an the Prophet	Humanoid
218726	Scarlet Lightbearer	Humanoid
218748	Infernal	Demon
218776	Invisible Stalker	Not specified
218792	Invisible Stalker	Not specified
218813	Swamp of Sorrows Dart Stalker	Not specified
218819	Festering Rotslime	Elemental
218868	Mijan	Humanoid
218869	Death's Head Geomancer	Humanoid
218870	Death's Head Necromancer	Humanoid
218871	Death's Head Cultist	Humanoid
218873	Death's Head Warrior	Undead
218891	Skeletal Servant	Undead
218908	Scarlet Crusade Assassin	Humanoid
218920	Agent Keanna	Humanoid
218922	Hukku	Humanoid
218930	Deadwind Steed	Undead
218931	Dark Rider	Humanoid
218935	Walking Bomb	Mechanical
218969	STX-96/FR	Mechanical
218970	STX-97/IC	Mechanical
218971	STX-97/IC	Mechanical
218972	STX-98/PO	Mechanical
218973	STX-98/PO	Mechanical
218974	STX-99/XD	Mechanical
218975	STX-99/XD	Mechanical
219110	Incendiary Bomb	Mechanical
219111	Frost Bomb	Mechanical
219112	Radioactive Bomb	Mechanical
219113	Radiation Leak	Mechanical
219177	Omen	Demon
219199	Minion of Omen	Demon
219624	Test Boss 2	Humanoid
219659	High Tinker Mekkatorque	Humanoid
219663	Nogg	Humanoid
219704	Gurgthock	Humanoid
219762	SoD Test Dummy 40 DNT	Humanoid
219791	Tim's Stalker 01	Not specified
219822	Chained Spirit	Undead
219986	Spirit Wolf	Not specified
219999	Invisible Stalker	Not specified
220007	Viscous Fallout	Elemental
220064	Frozen Orb	Not specified
220072	Electrocutioner 6000	Mechanical
220075	[DNT] Teleporter Stalker	Humanoid
220076	Witch Doctor Zum'rah	Humanoid
220077	[DNT] Teleporter Stalker	Humanoid
220142	Titanzilla	Beast
220170	King Knuckles	Beast
220174	Gamma-Ra	Beast
220178	Pterodan	Beast
220179	Mekatron	Mechanical
220358	Invisible Stalker	Not specified
220396	Zul'Farrak Concoction Stalker	Not specified
220833	Dreamscythe	Dragonkin
220864	Weaver	Dragonkin
220908	Stalker	Not specified
220929	Josh's Kill Credit Creature 2 - Frix Xizzix	Humanoid
220930	Frix Xizzix	Humanoid
220931	Nightmare Thorns 01	Not specified
220932	Nightmare Thorns 02	Not specified
220933	Nightmare Thorns 03	Not specified
220934	Nightmare Thorns 04	Not specified
220935	Nightmare Thorns 05	Not specified
220936	Nightmare Thorns 06	Not specified
220937	Nightmare Thorns 07	Not specified
220942	Nightmare	Not specified
220984	Fizbuz Mithril	Humanoid
221104	Healing Blossom	Totem
221165	Rope Climber	Not specified
221168	Dire Wolf Alpha	Beast
221169	Black Widow Broodmother	Beast
221170	Uprooted Gloomwood	Elemental
221171	Nightmare Runner	Humanoid
221172	Nightmare Weaver	Humanoid
221173	Stitched Patroller	Undead
221174	Deranged Ogre	Humanoid
221175	Demented Fire Weaver	Humanoid
221176	Nightterror Whelp	Dragonkin
221200	Wyrmkin Terrorwalker	Dragonkin
221201	Rope Climber	Not specified
221204	Ylanthrius	Dragonkin
221206	Vvarc' Zul	Humanoid
221207	Amokarok	Humanoid
221208	Invisible Stalker	Not specified
221210	Kroll Mountainshade	Humanoid
221215	Alara Grovemender	Humanoid
221216	Elenora Marshwalker	Humanoid
221220	Dreamwarden Amalia	Humanoid
221221	Dreamwarden Dorilar	Humanoid
221222	Dreamwarden Thalinar	Humanoid
221223	Duskblaze Shadowstalker	Demon
221226	Firestarter Imp	Demon
221227	Nightmare Hound	Demon
221230	Nightmare Grizzly	Beast
221257	Deathhorn Stag	Beast
221258	Dreamthorn Stalker	Beast
221259	Wyrmkin Nightstalker	Dragonkin
221260	Terror Whelp	Dragonkin
221261	Dreamfire Betrayer	Demon
221262	Dreamfire Hellcaller	Demon
221263	Vengeful Ancient	Elemental
221264	Dreamharvester	Mechanical
221265	Larsera	Dragonkin
221266	Zalius	Demon
221267	Shredder 9000	Mechanical
221268	Doran Dreambough	Humanoid
221269	Maseara Autumnmoon	Humanoid
221270	Alyssian Windcaller	Humanoid
221271	Dreamwarden Ellodar	Humanoid
221272	Dreamwarden Mandoran	Humanoid
221273	Dreamwarden Lanaria	Humanoid
221282	Emberspark Dreamsworn	Demon
221283	Dreampyre Imp	Demon
221292	Dreamhunter Hound	Demon
221312	Dreadfeather Hippogryph	Beast
221315	Unstable Wisp	Not specified
221324	Grief-Crazed Gryphon	Beast
221325	Wyrmkin Starhunter	Dragonkin
221326	Wrath Whelp	Dragonkin
221328	Dreamwater Vicejaw	Beast
221329	Dreamhunter Hydra	Not specified
221330	Fallen Moonkin	Beast
221331	Florius	Dragonkin
221333	Doomkin	Beast
221334	Ghamoo-Raja	Beast
221335	Elianar Shadowdrinker	Humanoid
221336	Serlina Starbright	Humanoid
221337	Veanna Cloudsleeper	Humanoid
221351	Dreamwarden Valori	Humanoid
221352	Dreamwarden Sanathel	Humanoid
221353	Dreamwarden Laninar	Humanoid
221356	Doomspark Starsworn	Demon
221357	Stardust Imp	Demon
221360	Starkiller Hound	Demon
221361	Mad Sprite	Dragonkin
221364	Rampaging Chimaera	Beast
221365	Deathpetal Lasher	Elemental
221367	Wyrmkin Berserker	Dragonkin
221369	Frenzied Whelp	Dragonkin
221370	Dreamspring Roguefeather	Humanoid
221371	Dreamspring Stormcaller	Humanoid
221373	Enraged Mountain Giant	Giant
221375	Lost Daughter	Humanoid
221377	Vengeful Son	Humanoid
221389	Alondrius	Humanoid
221391	Slirena	Humanoid
221393	Tyrannikus	Dragonkin
221394	Avatar of Hakkar	Not specified
221395	Mellias Earthtender	Humanoid
221396	Hakkari Bloodkeeper	Not specified
221398	Nerene Brooksinger	Humanoid
221399	Jamniss Treemender	Humanoid
221400	Kajind	Humanoid
221401	Dreamwarden Sheldryn	Humanoid
221402	Dreamwarden Gorlas	Humanoid
221404	Dreamwarden Anadelle	Humanoid
221406	Moonwalker Betrayer	Demon
221407	Dreamshadow Imp	Demon
221408	Night Hunter	Demon
221426	Atal'ai Ritualist	Humanoid
221471	Field Captain Palandar	Humanoid
221472	Scout Charla	Humanoid
221477	Field Captain Hannalah	Humanoid
221479	Field Captain Korlian	Humanoid
221480	Field Captain Arunnel	Humanoid
221482	Scout Gemeron	Humanoid
221483	Scout Fallia	Humanoid
221484	Scout Thandros	Humanoid
221493	[DNT] Stalker	Critter
221575	Elrick	Humanoid
221587	Aeonas the Vindicated	Humanoid
221631	[DNT] Stalker	Critter
221636	Gregory	Humanoid
221637	Gasher	Humanoid
221638	Loro	Humanoid
221639	Zolo	Humanoid
221640	Zul'Lor	Humanoid
221651	Ceruleos	Dragonkin
221656	Stern-faced Bar Patron	Humanoid
221658	[DNT] Stalker	Critter
221732	Atal'ai Defenders Controller	Not specified
221740	Calefactus the Unleashed	Beast
221759	Gasher	Undead
221761	Hakkar	Not specified
221762	Hakkar	Not specified
221827	Magister Falath	Humanoid
221828	Vengeful Spirit	Undead
221829	Kajind	Humanoid
221830	Wandering Swordsman	Humanoid
221831	Gos Greasebasher	Humanoid
221832	Silver Hand Charger	Beast
221833	Hukku	Undead
221834	Loro	Undead
221835	Mijan	Undead
221836	Zolo	Undead
221837	Zul'Lor	Undead
221838	Josh's Kill Credit Creature P3	Humanoid
221916	Stalker	Not specified
221924	Kazkaz the Unholy	Humanoid
221928	Hippogryph Avatar	Beast
221933	Moonkin Avatar	Humanoid
221935	Treant Avatar	Elemental
221942	Morphaz	Dragonkin
221943	Hazzas	Dragonkin
221981	[DNT] Sleeping Copy	Not specified
221985	Tyrisius	Humanoid
222004	Corrupt Moderate Manifestation of Water	Elemental
222005	Moderate Manifestation of Water	Elemental
222008	Rope Climber	Not specified
222044	Twilight Dark Shaman	Humanoid
222052	Explorer Imp	Demon
222058	Bonfire	Not specified
222088	Nightmare Whelpling	Dragonkin
222089	Nightmare Scalebane	Dragonkin
222174	Dual Spec Peon	Humanoid
222188	Shadowy Figure	Humanoid
222192	Nightmare Vine	Elemental
222198	Nightmare Amalgamation	Not specified
222210	Josh's Kill Credit Creature P3	Humanoid
222225	Josh's Kill Credit Creature P3	Humanoid
222228	Fel Sliver	Not specified
222231	Serpent Totem	Totem
222232	Corrupt Moderate Manifestation of Air	Elemental
222233	Ohk'zi	Humanoid
222240	Serpent Totem	Totem
222243	Zopilote	Beast
222244	[DNT] Spinning Flower	Not specified
222249	[DNT] Bell Flower	Not specified
222250	[DNT] Dripping Flower	Not specified
222251	[DNT] Drooping Flower	Not specified
222252	[DNT] Orange Flower	Not specified
222253	[DNT] Purple Flower	Not specified
222254	[DNT] Bell Flower 2	Not specified
222256	[DNT] Bell Flower 3	Not specified
222257	[DNT] Purple Flower 2	Not specified
222261	Maximillian "The Greaser"	Humanoid
222269	[DNT] Drooping Flower 2	Not specified
222286	Namida Grimtotem	Humanoid
222288	Fel Rift	Not specified
222289	Moderate Manifestation of Air	Elemental
222290	Unfortunate Adventurer	Humanoid
222293	Dream Portal	Elemental
222316	Fizzbizz Coppercoil	Humanoid
222367	Groddoc Infant	Beast
222376	Groddoc Infant	Beast
222402	ST Items	Humanoid
222403	ST Professions	Humanoid
222404	PvP items	Humanoid
222405	Leyline Conflux	Not specified
222406	Groddoc Matriarch	Beast
222407	Enraged Leywalker	Elemental
222408	Shadowtooth Emissary	Humanoid
222409	Boss "Gobb" Goldnick	Humanoid
222410	Shadowy Figure	Humanoid
222411	Josh's Kill Credit Creature P3	Humanoid
222412	Random Worm	Humanoid
222413	Zalgo the Explorer	Humanoid
222414	.	Not specified
222415	Dire Troll Roulette	Humanoid
222416	Skeletal Wind Serpent	Beast
222418	Riding Bat	Beast
222444	Injured Gnome	Humanoid
222451	Itty Bitty Murloc	Humanoid
222478	Sentinel Keldara Sunblade	Humanoid
222495	Serpent's Ascension Visual	Beast
222513	Wild Growth	Not specified
222514	Nightmare Mushroom	Not specified
222516	Dream Fog	Not specified
222519	Unbalanced Druid	Not specified
222521	Dreamstone	Not specified
222522	Spirit of Agamaggan	Beast
222523	[DNT] Stalker	Not specified
222525	Anvilrage Patrol	Humanoid
222530	Rugged Traveler	Humanoid
222531	Ragged Traveler	Humanoid
222542	Atal'ai Drum	Not specified
222543	Atal'ai Slab	Not specified
222544	Atal'ai Mask	Not specified
222545	Atal'ai Candle	Not specified
222546	Iodax the Obliterator	Giant
222551	Grendag Brightbeard	Humanoid
222553	Atal'ai Mummy	Not specified
222566	Animated Flame	Elemental
222573	Delirious Ancient	Beast
222580	Child of Apa'ro	Beast
222617	Moderate Manifestation of Fire	Elemental
222620	Corrupt Moderate Manifestation of Fire	Elemental
222623	Moderate Manifestation of Earth	Elemental
222625	Corrupt Moderate Manifestation of Earth	Elemental
222636	Ancient Shrine	Not specified
222647	Ancient Spirit	Not specified
222648	Wild Shrine	Not specified
222649	Wild Spirit	Not specified
222650	Windswept Shrine	Not specified
222651	Windswept Spirit	Not specified
222656	Defias Night Blade	Humanoid
222684	Quartermaster Falinar	Humanoid
222685	Quartermaster Kyleen	Humanoid
222686	Quartermaster Alandra	Humanoid
222687	Quartermaster Valdane	Humanoid
222689	Blood-crazed Spirit	Mechanical
222694	Furniture	Not specified
222695	Vilebranch Mask	Not specified
222696	Fel Crack	Not specified
222697	Fel Tear	Not specified
222698	Fel Scar	Not specified
222699	Enraged Stormcrow	Beast
222701	Pile of Bones	Not specified
222702	Murderous Lost One	Humanoid
222703	Whisperwing	Beast
222704	Sagefeather	Humanoid
222705	Blightbark	Elemental
222706	STV PvP P3	Humanoid
222707	Nightmare Items	Humanoid
222708	Darkmoon Items	Humanoid
222709	Rift	Not specified
222710	Door	Not specified
222726	Tyrant of the Hive	Not specified
222734	[DNT] Dream Fog Stalker	Elemental
222763	Mixmaster Blix	Humanoid
222765	Desirous	Demon
222768	Lisabeth Ral	Humanoid
222772	Crimeon Lablade	Humanoid
222789	The Giant	Giant
222799	Simmering Elemental	Elemental
222856	Odd Totem	Not specified
222857	Odd Totem	Not specified
222897	Enraged Voidwalker	Demon
222919	Whirling Tempest	Elemental
222939	A	Critter
222968	Lethlas	Dragonkin
222970	Rift	Not specified
222971	Rift	Not specified
222972	Rift	Not specified
222977	Phantim	Dragonkin
222978	Green Sludge	Not specified
223061	Charged Totem	Not specified
223068	Thunderhead Hippogryph	Beast
223123	Diseased Forest Walker	Elemental
223127	Dead Diseased Grimtotem Shaman	Humanoid
223128	Dead Diseased Woodpaw Mystic	Humanoid
223130	Uprooted Gloomwood	Elemental
223131	.	Humanoid
223212	[DNT] Tanaris - Arena Stalker	Not specified
223264	Delirious Ancient	Beast
223265	Delirious Ancient	Beast
223287	Fire Elemental	Elemental
223340	Fel Interloper	Demon
223345	Lledra's Vehicle	Not specified
223359	Lledra's Vehicle Visual	Not specified
223374	.	Not specified
223413	[DNT] Stalker	Critter
223482	Wild Gods Items	Humanoid
223483	Merchant Faction Items	Humanoid
223485	Fel Portal Items	Humanoid
223496	Void Zone	Not specified
223542	Fel Interloper	Demon
223543	Fel Interloper	Demon
223544	Fel Interloper	Demon
223568	Josh's Kill Credit Creature P3	Humanoid
223581	Rune Scrying Stalker	Humanoid
223586	Hukku	Humanoid
223587	Mijan	Humanoid
223588	Gasher	Humanoid
223590	Shrine of the Watcher	Not specified
223591	Echo of a Lost Soul	Not specified
223689	.	Humanoid
223720	[DNT] Invisible Stalker	Critter
223734	.	Not specified
223737	[DNT] Stalker	Not specified
223739	Atal'ai Totem	Totem
224242	Saturated Ooze	Not specified
224243	Deep Lurker	Elemental
224244	Slime Maggot	Beast
224245	Oozeling	Not specified
224250	Atal'ai Warrior	Humanoid
224253	Nightmare Wanderer	Dragonkin
224254	Nightmare Wyrmkin	Dragonkin
224255	Nightmare Scalebane	Dragonkin
224256	Nightmare Whelp	Dragonkin
224257	Atal'ai Slave	Demon
224258	Atal'ai High Priest	Humanoid
224259	Atal'ai Deathwalker	Undead
224260	Atal'ai Corpse Eater	Undead
224262	Unliving Atal'ai	Undead
224263	Atal'ai Witch Doctor	Humanoid
224328	Zalgo the Explorer	Humanoid
224386	Fireguard Destroyer	Elemental
224743	Emerald Warden	Humanoid
224965	Khonsu	Not specified
226797	Prazik Pilfershard	Humanoid
226799	Pixi Pilfershard	Humanoid
226921	The Destructor's Wraith	Demon
226922	Zilbagob	Mechanical
226923	Grimroot	Elemental
226982	Frijidar	Elemental
227019	Diathorus the Seeker	Demon
227028	Hellscream's Phantom	Humanoid
227140	Pyranis	Humanoid
227206	Astral Projection	Humanoid
227324	Novice Frost Mage	Humanoid
227385	Novice Frost Mage	Humanoid
227386	Novice Frost Mage	Humanoid
227387	Novice Frost Mage	Humanoid
227464	Squire Cuthbert	Humanoid
227493	Sandworm	Beast
227511	Pedestal	Not specified
227519	Fallen Knight	Humanoid
227533	Astral Wraith	Not specified
227672	Squire Cuthbert	Humanoid
227673	Squire Cuthbert	Humanoid
227674	Squire Cuthbert	Humanoid
227681	Dirt Mound	Not specified
227705	Kill Credit Creature	Humanoid
227746	Escaped Core Hound	Beast
227755	Estelenn	Undead
227819	Duke Hydraxis	Elemental
227853	Pix Xizzix	Humanoid
227856	Kill Credit Creature	Humanoid
227857	Kill Credit Creature	Humanoid
227858	Squire Cuthbert	Humanoid
227866	Testwerk	Undead
227938	Zotl	Beast
227939	The Molten Core	Elemental
227951	Edwi Copperbolt	Humanoid
227985	Arkonos the Cursed	Humanoid
227995	Enterprising Imp	Demon
227996	Sebastian Jurgens	Humanoid
228022	The Destructor's Wraith	Demon
228062	Rumbling Sand	Not specified
228079	Disembodied Voice of Kel'Thuzad	Not specified
228142	Techbot	Mechanical
228143	[DNT] Challenge	Not specified
228173	Sam Otridge	Humanoid
228176	Banteazo	Humanoid
228203	T0	Humanoid
228204	T0.5	Humanoid
228206	T1	Humanoid
228209	PvP T1	Humanoid
228216	Nami	Humanoid
228230	Harrigen	Humanoid
228231	Montrose	Humanoid
228232	Plio	Humanoid
228233	Abel	Humanoid
228287	Sebastian Jurgens	Humanoid
228353	Lucifriend	Humanoid
228414	Heliath	Demon
228429	Lucifron	Humanoid
228430	Magmadar	Beast
228431	Gehennas	Humanoid
228432	Garr	Elemental
228433	Baron Geddon	Elemental
228434	Shazzrah	Humanoid
228435	Golemagg the Incinerator	Giant
228436	Sulfuron Harbinger	Humanoid
228437	Majordomo Executus	Humanoid
228438	Ragnaros	Elemental
228441	Flamewaker Protector	Humanoid
228442	Core Hound	Beast
228443	[DNT] Challenge	Not specified
228461	Oil Rig	Not specified
228532	Shadowsworn Sacrifice	Humanoid
228533	Voidwalker Minion	Demon
228551	Spiritstorm	Undead
228595	Vengeful Wisp	Not specified
228596	Vengeful Wisp	Not specified
228609	Sulfuron Smuggler	Humanoid
228610	Blackrock Bootlegger	Humanoid
228611	Wandering Swordsman	Humanoid
228612	Festering Ghoul	Undead
228614	Archmage Bones	Undead
228615	Harrison Bones	Undead
228616	Doctor Bones	Undead
228618	Kill Credit Creature	Humanoid
228619	Orthas	Undead
228620	Slack-Jawed Ghoul	Undead
228621	[DNT] Challenge	Not specified
228622	Orthas	Undead
228673	Wandering Swordsman	Humanoid
228676	Kill Credit Creature	Humanoid
228677	Rift	Not specified
228703	Dread Fungus	Elemental
228714	Chaos Chopper	Not specified
228718	Firelands Invader	Elemental
228719	Firelands Drudge	Elemental
228720	Duke Searbrand	Elemental
228721	Lieutenant Skarresh	Humanoid
228722	Infernus Siege Giant	Giant
228723	Obsidian Reaver	Elemental
228724	Obsidian Surger	Elemental
228725	Firesworn	Elemental
228726	Flamebringer Elementalist	Humanoid
228727	Flamebringer Defender	Humanoid
228728	Flamebringer Kelris	Humanoid
228729	Duke Tectonis	Elemental
228730	Dread Seed	Elemental
228731	Dread Lasher	Elemental
228738	Calyx Greenglow	Humanoid
228743	[DNT] Pyranis Fog Stalker	Elemental
228747	Flamebringer Stalker	Humanoid
228748	Poisoned Sapling	Elemental
228770	Carrion Swarm	Beast
228771	Electromantic Resonance Transducer	Not specified
228786	Stalker	Not specified
228793	Rift	Not specified
228814	Arcterris	Beast
228816	Primal Flame Elemental	Elemental
228818	Shrine of Cooperation	Not specified
228820	Hydraxian Firefighter	Elemental
228822	Calyx Greenglow	Humanoid
228833	Flamewaker	Humanoid
228834	Firesworn	Elemental
228835	Core Rager	Beast
228836	Flamewaker Elite	Humanoid
228837	Flamewaker Healer	Humanoid
228838	Flamewaker Priest	Humanoid
228891	Enraged Shade	Undead
228902	Calyx Greenglow	Humanoid
228906	Mannoroc Lasher	Demon
228907	Core Hound	Beast
228908	Mannoroc Felguard	Demon
228909	Legion Hound	Demon
228910	Hulking Infernal	Demon
228911	Searing Infernal	Demon
228912	Severed Dreamer	Undead
228913	Severed Druid	Undead
228914	Severed Keeper	Undead
228915	Severed Sleeper	Undead
228916	Mannoroc Satyr	Demon
228917	Water Elemental	Humanoid
228918	Mannoroc Shadowstalker	Demon
228919	Mannoroc Hellcaller	Demon
228920	Bleakheart Trickster	Demon
228928	Maethra Slagheart	Humanoid
228929	Baj'ura	Humanoid
228930	Syrnoya	Humanoid
228931	Father Lazarus	Humanoid
228932	Divine Apprehension	Not specified
228934	Thane Korth'azz	Undead
228935	Enraged Spirit	Undead
228936	Lingering Blessing	Not specified
228944	Electromantic Resonance Transducer	Not specified
228945	[DNT] Challenge	Not specified
228956	Sebastian Jurgens	Humanoid
228969	Lord Gazzran	Humanoid
228970	Galenges	Humanoid
228973	[DNT]	Elemental
228976	Altruist Ward	Not specified
229000	A	Critter
229001	Core Hound	Beast
229009	Spirit of Magmadar	Beast
229016	Orthas	Undead
229018	Rotting Dwarf Corpse	Undead
229035	Korth'azz's Chest	Demon
229037	[DNT]	Beast
229047	Goblin Friend	Humanoid
229049	A	Critter
229051	Rift	Not specified
229052	Rift	Not specified
229057	Core Rager	Beast
229061	Thorium Brotherhood Lookout	Humanoid
229091	Stalker	Not specified
229110	Invisible Bunny	Not specified
229156	Air Elemental Fragment	Not specified
229200	Astral Wraith	Not specified
229202	Altruist Ward	Not specified
229311	MC	Humanoid
229312	World Boss	Humanoid
229346	[DNT] Invisible Stalker	Critter
229390	Riding Druid	Beast
229425	Zotl	Beast
229452	Crimson Cannon	Mechanical
229454	Divine Apprehension	Not specified
229485	Stalker	Not specified
229515	Rift	Not specified
229549	[DNT]	Elemental
229564	Meteor	Not specified
229631	Southsea Cutthroat	Humanoid
229632	Southsea Buccaneer	Humanoid
229731	Dungeons	Humanoid
229732	Zilbagob	Demon
229733	Zilbagob	Mechanical
229737	Stalker	Not specified
229802	Poisoned Sapling	Elemental
229803	Furniture	Not specified
229805	Stalker	Not specified
229840	Hydraxian Firefighter	Elemental
229897	Wild Windtwister	Elemental
229984	Siopi	Beast
230039	Crafted	Humanoid
230069	Eskhandar	Beast
230088	Onyxia Items	Humanoid
230146	Fel Interloper	Demon
230188	(DNT) Lava Spawner	Not specified
230195	(DNT) Lava Splash Spawner	Not specified
230224	(DNT) Doomsday Rock	Not specified
230228	(DNT) Lava Bubbles Stalker	Not specified
230244	(DNT) Doomsday Stalker	Not specified
230302	Lord Kazzak	Demon
230317	Mokvar	Humanoid
230319	Deliana	Humanoid
230347	Dreadlord	Demon
230348	Doomguard Commander	Demon
230349	Felguard Elite	Demon
230481	Earth Elemental Fragment	Not specified
230513	Siopi	Beast
230558	Territorial Terran	Elemental
230565	Ironforge Guard	Humanoid
230566	Kor'kron Elite	Humanoid
230695	Servant of Flame and Scale	Not specified
230724	[DNT] Stalker	Not specified
230775	Rage Talon Quartermaster	Dragonkin
230783	[DNT] Stalker	Not specified
230834	Gill'el	Non-combat Pet
230859	Snowfang	Critter
230949	Hydraxian Firefighter	Elemental
231002	Invisible Stalker	Not specified
231050	Syndicate Infiltrator	Humanoid
231054	Rune Scrying Stalker	Humanoid
231103	Invisible Stalker	Not specified
231178	Duke Hydraxis	Elemental
231384	Cenarion Emissary Blackhoof	Humanoid
231430	Caius Blackwood	Humanoid
231485	Procrastimond	Dragonkin
231494	Prince Thunderaan	Elemental
231498	Aeonas	Humanoid
231499	Ada Darkhardt	Humanoid
231500	Gregory	Humanoid
231652	(DNT) Dorian	Humanoid
231661	Rahuz	Dragonkin
231678	(DNT) Invisible Stalker	Not specified
231691	Beam Stalker I	Not specified
231693	[DNT] Beam Target I	Totem
231695	[DNT] Beam Target II	Totem
231696	[DNT] Beam Target III	Totem
231711	Victor Nefriendius	Humanoid
231779	Pedestal	Not specified
231800	(DNT) Invisible Stalker	Not specified
231810	Uther	Humanoid
231852	[DNT]	Beast
231853	(DNT) Invisible Stalker	Not specified
231858	Storm Mender	Elemental
231868	Cyclone Imperator	Elemental
231871	Living Storm	Elemental
231872	Thundering Rager	Elemental
231887	Vale Tempest	Elemental
231979	[DNT]	Beast
231980	Shadra	Beast
231982	Hethiss	Beast
231984	Silithid Darter	Beast
231990	Bethekk	Beast
231991	Shirvallah	Beast
231992	Hir'eek	Beast
231996	Gonk	Beast
232000	[DNT]	Beast
232075	Incubus Enthraller	Demon
232103	Black Whelp	Dragonkin
232104	Bronze Whelp	Dragonkin
232105	Red Whelp	Dragonkin
232107	Blue Whelp	Dragonkin
232109	Green Whelp	Dragonkin
232190	Spawn of Shadra	Not specified
232215	Rahuz	Dragonkin
232216	Rahuz	Dragonkin
232223	Frost Tomb	Not specified
232270	Tempest	Elemental
232286	BWL	Humanoid
232309	Highlord Demitrian	Humanoid
232335	Enslaved Spawn of Mar'li	Not specified
232380	Weaver	Not specified
232381	Valxx Cracklequil	Humanoid
232386	Invisible Stalker	Not specified
232398	Primordial Flame	Elemental
232399	Outcast Cryomancer	Humanoid
232422	Earth Elemental	Elemental
232424	Earth Surger	Elemental
232426	Respawn Stalker	Not specified
232429	Magical Stone	Not specified
232462	Rowan's Cooler Test Guy	Humanoid
232466	Magical Stone	Not specified
232467	Spawn of Mar'li	Beast
232479	Kha'damu	Humanoid
232493	T2	Humanoid
232529	Nandieb	Humanoid
232532	Fel Interloper	Demon
232534	Manathirst Imp	Demon
232538	Growing Fel Rift	Not specified
232556	Drake	Dragonkin
232557	Drake	Dragonkin
232558	Rampaging Dead	Undead
232559	Shambling Dead	Undead
232560	Scourge Footsoldier	Undead
232561	Dread Spellweaver	Undead
232562	Scourge Reaver	Undead
232564	Scourge Horror	Undead
232565	Cult Necromancer	Humanoid
232566	Cult Acolyte	Undead
232567	Cult Warrior	Humanoid
232568	Daughter of Nandieb	Beast
232587	Nefarian	Dragonkin
232596	Riosus	Humanoid
232597	Mysterious Hooded Figure	Humanoid
232619	ZG	Humanoid
232624	Krasus	Humanoid
232625	Riosustrasz	Dragonkin
232626	DNT	Humanoid
232627	Arthas Menethil	Humanoid
232628	Faerie Lamp	Not specified
232629	[DNT]	Humanoid
232630	Son of Nandieb	Beast
232632	Azgaloth	Demon
232633	[DNT]	Humanoid
232634	Parasitic Serpent	Beast
232638	Zulian Panther	Beast
232651	Blood of the Lightbringer	Humanoid
232670	Majordomo Executus	Humanoid
232693	PvP T2	Humanoid
232694	Storm Mender	Elemental
232708	Andorhal Farmer	Humanoid
232709	Andorhal Farmer	Humanoid
232710	Andorhal Resident	Humanoid
232711	Andorhal Resident	Humanoid
232713	Andorhal Rifleman	Humanoid
232714	Andorhal Rifleman	Humanoid
232725	Gavinrad the Dire	Humanoid
232729	Sage Truthbearer	Humanoid
232731	Xirath	Demon
232741	Silithid Darter	Beast
232744	Ballador the Bright	Humanoid
232746	Paladin	Humanoid
232747	Paladin	Humanoid
232752	Deathly Steed	Undead
232754	Rotting Ghoul	Undead
232755	Van Amburgh	Humanoid
232756	Hungry Dead	Undead
232775	Paladin	Humanoid
232778	Rotting Ghoul	Undead
232781	Towering Abomination	Undead
232799	Silithid Darter	Beast
232802	Doan Karhan	Humanoid
232816	Bearthold	Beast
232817	Roary	Beast
232818	Anne Tenna	Beast
232826	Causality Glitch	Elemental
232848	Manathirst Imp	Demon
232853	Xirath	Demon
232854	Captured Silithid Darter	Beast
232855	Prismatic Elemental	Elemental
232867	Epic Class Items	Humanoid
232869	Thunderaan Items	Humanoid
232875	Abandoned Voidwalker	Demon
232880	Invisible Stalker	Not specified
232884	Cult of the Damned Sacrifice	Humanoid
232886	Des'Altek	Demon
232892	[DNT]	Beast
232896	Ravenous Felhound	Demon
232899	Large Fel Rift	Not specified
232900	Cursed Mage	Undead
232903	Shadowmage	Humanoid
232912	Ada Darkhardt	Humanoid
232920	Uther	Humanoid
232921	Spawn of Shadra	Beast
232922	Aeonas	Humanoid
232923	[DNT]	Beast
232924	Doan Karhan	Humanoid
232926	Frigid Wisp	Beast
232928	Fallen Leaf Shambler	Beast
232929	Gregory	Humanoid
232930	Force of Nature	Not specified
232931	Poisoned Sprig	Not specified
232932	Gregory	Humanoid
232936	Sprig of Growth	Not specified
232937	Sprig of Restoration	Not specified
232938	Sprig of Healing	Not specified
232939	Felguard Elite	Demon
232940	Felhound Spellseeker	Demon
232942	Hulking Doomguard	Demon
232943	Diathorus the Seeker	Demon
232944	Invisible Stalker	Not specified
232945	Azgaloth	Demon
232946	[DNT]	Beast
232947	Aeonas	Humanoid
232959	Servant of Caius	Demon
232960	Aeonas	Humanoid
232961	[DNT]	Beast
232993	[DNT]	Beast
232994	Burning Blade Stalker	Humanoid
232995	Ada Darkhardt	Humanoid
232996	Chromie	Critter
232997	Aeonas	Humanoid
232998	Aeonas	Humanoid
233017	Bearthold	Beast
233027	Bearthold	Beast
233029	Roary	Beast
233031	Anne Tenna	Beast
233033	Rotgut	Undead
233047	Andorhal Resident	Humanoid
233048	Shambling Dead	Undead
233049	Searing Ghoul	Undead
233084	Estelenn	Undead
233087	T2 Alt	Humanoid
233093	Magma Elemental	Elemental
233138	Aeonas	Humanoid
233158	Azgaloth	Demon
233159	Gregory	Humanoid
233165	Gregory	Humanoid
233178	Duke Hydraxis	Elemental
233206	Aeonas	Humanoid
233234	Chained Spirit	Undead
233246	Breath Stalker	Elemental
233249	Estelenn	Undead
233264	Red Whelp	Dragonkin
233308	Undermine Coin	Humanoid
233315	Beldruk Doombrow	Humanoid
233335	Rune Broker	Humanoid
233382	Korialstrasz	Dragonkin
233383	DNT	Humanoid
233414	The Cleaner	Demon
233428	Rune Broker	Humanoid
233574	Bronze Whelp	Dragonkin
233575	Aeonas	Humanoid
233776	Gregory	Humanoid
233988	Moonkin	Humanoid
234072	Rabbit	Critter
234139	Invisible Stalker	Not specified
234183	Invisible Stalker	Not specified
234184	Invisible Stalker	Not specified
234193	Gilded Scarab	Beast
234218	Invisible Bunny	Not specified
234472	Argent Squire	Humanoid
234539	Selestrasza	Humanoid
234542	Twilight Qiraji Battle Tank	Not specified
234543	Orange Qiraji Battle Tank	Not specified
234544	Light Green Qiraji Battle Tank	Not specified
234545	Light Blue Qiraji Battle Tank	Not specified
234546	Dark Blue Qiraji Battle Tank	Not specified
234577	Ancient of War	Humanoid
234651	Tamed Silithid Tank	Not specified
234752	Visions of the Qiraji Prophets	Not specified
234755	Qiraji Mindslayer	Not specified
234762	Qiraji Mindslayer	Not specified
234794	STV PvP P6	Humanoid
234798	Qiraji Champion	Not specified
234800	Qiraji Slayer	Not specified
234814	Qiraji Warlord	Not specified
234830	Anubisath Defender	Not specified
234880	Emeriss	Dragonkin
234917	Guise of the False Prophet	Not specified
234954	Alliance Druid	Humanoid
234961	Alliance Hunter	Humanoid
234963	Alliance Mage	Humanoid
234969	Alliance Paladin	Humanoid
234973	Alliance Priest	Humanoid
234979	Test MC	Humanoid
234987	Alliance Rogue	Humanoid
234990	Alliance Warlock	Humanoid
234996	Alliance Warrior	Humanoid
235008	Horde Shaman	Humanoid
235042	Horde Warrior	Humanoid
235043	Horde Warlock	Humanoid
235044	Horde Rogue	Humanoid
235047	Horde Priest	Humanoid
235048	Horde Mage	Humanoid
235049	Horde Hunter	Humanoid
235050	Horde Druid	Humanoid
235164	G00 DV-1B3 Generator	Mechanical
235180	Lethon	Dragonkin
235197	Taerar	Dragonkin
235207	Unyielding Shade of Taerar	Dragonkin
235208	Wandering Shade of Taerar	Dragonkin
235209	Corrosive Shade of Taerar	Dragonkin
235232	Ysondre	Dragonkin
235251	Bubbles	Humanoid
235277	T2.5	Humanoid
235282	AQ Small Set	Humanoid
235284	AQ Crafted	Humanoid
235285	AQ Big	Humanoid
235286	AQ Small	Humanoid
235287	DMF P6	Humanoid
235288	Brood Rings	Humanoid
235289	Dragons of Nightmare	Humanoid
235291	Vanquished Tentacle	Not specified
235325	Fathom Dweller	Humanoid
235326	Swift Spectral Tiger	Beast
235327	Drakonid	Humanoid
235328	Furbolg Form	Humanoid
235396	Fleuric	Humanoid
235406	Xalus Nihilus	Demon
235528	Eye Tentacle	Not specified
235668	Eye Tentacle	Not specified
235729	Treasure Table Test [DNT]	Humanoid
235761	Rank 14	Humanoid
235762	P6 Undermine Coin	Humanoid
235786	P6 Quest Items	Humanoid
235812	Horde Rogue	Humanoid
235813	Horde Warlock	Humanoid
235814	Horde Warrior	Humanoid
235815	Horde Shaman	Humanoid
235816	Alliance Warrior	Humanoid
235817	Alliance Warlock	Humanoid
235818	Alliance Rogue	Humanoid
235819	Alliance Priest	Humanoid
235820	Alliance Paladin	Humanoid
235821	Alliance Mage	Humanoid
235822	Alliance Hunter	Humanoid
235824	Alliance Druid	Humanoid
235825	Horde Druid	Humanoid
235826	Horde Hunter	Humanoid
235827	Horde Mage	Humanoid
235828	Horde Priest	Humanoid
235843	Balnazzar	Demon
235844	Grand Crusader Dathrohan	Humanoid
235880	Blood-Caked Raptor	Beast
235881	Blood-Caked Tiger	Beast
235892	Prince Halanox	Demon
235903	Ekkal	Humanoid
235906	Elder Bramblesnap	Humanoid
235909	Furze	Humanoid
235910	AQ Recipes	Humanoid
235912	Ancient Irontree Walker	Elemental
236007	Spirit Shade	Not specified
236008	Spirit Shade	Not specified
236028	Honey Wasp	Not specified
236030	Runes - Warrior [DNT]	Humanoid
236034	Shadowy Figure	Humanoid
236075	[DNT] Purveyor of Madness	Not specified
236077	Eye Tentacle	Not specified
236173	Curse of Madness	Not specified
236400	Demonic Essence	Humanoid
236496	Master Feardred	Demon
236573	Gatekeeper Rageroar	Humanoid
236619	Void-Touched	Humanoid
236633	Shadowy Figure	Humanoid
236770	Korsa	Humanoid
236811	Demented Druid Spirit	Not specified
236818	Murloc	Humanoid
236867	Legashi Soulstealer	Demon
236869	Makrinni Razorclaw	Humanoid
236874	Legashi Hellraiser	Demon
236876	Legashi Blackguard	Demon
236971	Skeletal Torch	Not specified
236979	Floating Firebrand	Not specified
236987	Satyrweed Quest Dummy	Not specified
236991	Timbermaw Ally	Humanoid
237007	Graal	Humanoid
237196	Runes - Druid [DNT]	Humanoid
237246	(DNT) Mimic Stalker	Not specified
237318	Firewater Cauldron	Not specified
237328	Dialogues of the Dead	Not specified
237365	(DNT) Book Stalker	Not specified
237374	Kharon	Undead
237410	(DNT) Light Stalker	Not specified
237434	(DNT) Kharon Stalker	Not specified
237439	Kharon	Undead
237460	Furious Firebrand	Not specified
237604	(DNT) Torch Manager Stalker	Beast
237612	Legashi Cauldron	Not specified
237614	Cauldron Imp	Demon
237615	Stalker	Not specified
237657	Glacial Fetters	Elemental
237670	Invisible Stalker	Not specified
237671	Invisible Stalker	Not specified
237672	Invisible Stalker	Not specified
237673	Invisible Stalker	Not specified
237674	Invisible Stalker	Not specified
237675	Invisible Stalker	Not specified
237676	Invisible Stalker	Not specified
237677	Invisible Stalker	Not specified
237678	Invisible Stalker	Not specified
237732	Blackmaw Warrior	Humanoid
237733	Blackmaw Den Watcher	Humanoid
237734	Blackmaw Totemic	Humanoid
237735	Blackmaw Pathfinder	Humanoid
237736	Blackmaw Shaman	Humanoid
237738	Blackmaw Ursa	Humanoid
237752	(DNT) Affix Manager Stalker	Not specified
237754	Egg Sac	Not specified
237757	Skittering Harvester	Not specified
237768	(DNT) Buff Manager Stalker	Not specified
237769	Gol'gere Deathmoon	Humanoid
237773	Scarlet Inquisitor Caldoran	Humanoid
237810	Unknown Phantasm	Humanoid
237818	Harrison Jones	Humanoid
237819	Injured Adventurer	Humanoid
237820	Deceased Adventurer	Humanoid
237821	Cave KC Creature	Humanoid
237823	Camp KC Creature	Humanoid
237824	Crypt KC Creature	Humanoid
237938	Fleuric	Humanoid
237957	Archmage Kir-Moldir	Demon
237961	Invisible Light	Not specified
237962	Kinara Meadowheart	Humanoid
237964	Harbinger of Sin	Undead
237969	Subjugated Spinners	Undead
237994	Pulverized Corpse	Not specified
238018	Bolstering Mushroom	Elemental
238024	Creeping Malison	Beast
238038	Invisible Stalker	Not specified
238040	Invisible Stalker	Not specified
238041	Invisible Stalker	Not specified
238042	Invisible Stalker	Not specified
238043	Invisible Stalker	Not specified
238044	Invisible Stalker	Not specified
238055	Dark Rider	Humanoid
238080	(DNT) Ice Floor Stalker	Not specified
238093	Unknown Phantasm	Humanoid
238100	Blizzard	Not specified
238111	Floating Firebrand	Not specified
238126	Ridolus	Demon
238134	Timbermaw Ally	Humanoid
238160	T3	Humanoid
238161	T3 Tokens	Humanoid
238191	Risen Warrior	Undead
238192	Risen Warder	Undead
238193	Risen Protector	Undead
238200	Crypt Ghoul	Undead
238206	Diseased Ghoul	Undead
238208	Ragged Ghoul	Undead
238211	Risen Guard	Undead
238213	Sairuh Maryla	Humanoid
238226	Trixx Boomfizz	Humanoid
238233	Kaigy Maryla	Humanoid
238234	Barian Maryla	Humanoid
238244	Cellar Spider	Beast
238245	Crypt Stalker	Beast
238251	Risen Bones	Undead
238252	Trapped Soul	Undead
238253	Sinful Captive	Humanoid
238261	Argent Guard	Humanoid
238262	Cook	Undead
238263	Shoulder Enchant	Humanoid
238264	Seal of the Dawn	Humanoid
238270	Encrypted Text	Not specified
238272	Prankk Boomfizz	Humanoid
238284	Ernix Boomfizz	Humanoid
238286	Scarlet Crusader	Humanoid
238292	Formula: Enchant Off-hand - Superior Intellect	Not specified
238303	Formula: Enchant Off-hand - Excellent Spirit	Not specified
238304	Formula: Enchant Off-hand - Wisdom	Not specified
238305	Formula: Enchant 2H Weapon - Spellblasting	Not specified
238306	Formula: Enchant Shield - Excellent Stamina	Not specified
238307	Formula: Enchant Shield - Critical Strike	Not specified
238308	Formula: Enchant Bracer - Greater Spellpower	Not specified
238309	Formula: Enchant Gloves - Superior Strength	Not specified
238310	Formula: Enchant Cloak - Agility	Not specified
238311	The Lich King	Not specified
238321	Dream Icon 1	Humanoid
238322	Dream Icon 2	Humanoid
238323	Reuse Me	Demon
238324	Ghoul	Humanoid
238325	Skeleton	Humanoid
238326	Human	Humanoid
238327	Troll	Humanoid
238328	Bone Golem	Humanoid
238329	War	Undead
238330	Conquest	Undead
238331	Death	Undead
238332	Famine	Undead
238355	Invisible Stalker	Not specified
238356	Invisible Stalker	Not specified
238365	Dark Rider	Humanoid
238371	Reuse Me	Demon
238374	Dockhand	Humanoid
238376	Brother Luctus	Humanoid
238377	Dream Icon 3	Humanoid
238382	Kug Softjaw	Humanoid
238383	Xavian Interloper	Demon
238407	Sairuh Maryla	Not specified
238415	Grok'lo Mok'lo	Humanoid
238416	Geenkle	Humanoid
238417	Beengis	Humanoid
238418	Jank	Humanoid
238419	Gold Rustboot	Humanoid
238420	Weeshald Rustboot	Humanoid
238421	Fimick Buzzkettle	Humanoid
238422	Hans	Demon
238423	Greta	Demon
238424	Grandma Finette	Humanoid
238425	Annie	Beast
238426	Steele	Beast
238427	Flora	Beast
238428	Trizivast	Humanoid
238429	Annabel	Humanoid
238430	Floating Firebrand	Not specified
238431	Enthusiastic Wisp	Not specified
238432	Scarlet Clothier	Humanoid
238433	Commander Beatrix	Humanoid
238434	Scarlet Strategist	Humanoid
238435	Scarlet Tactician	Humanoid
238436	Argent Guard	Humanoid
238437	Argent Medic	Humanoid
238438	Argent Medic	Humanoid
238439	(DNT) Invisible Stalker	Humanoid
238440	Injured Soldier	Humanoid
238441	Injured Soldier	Humanoid
238442	Scarlet Medic	Humanoid
238443	Torment's Illusion	Not specified
238444	Invisible Wisp	Not specified
238445	S03 - Naxxramas Raid - Difficulty - Kel'Thuzad - Area Trigger Spawner	Humanoid
238447	Rotting Ghoul	Undead
238448	Skeletal Warrior	Undead
238449	Abomination	Undead
238450	Crypt Fiend	Undead
238451	Stalker	Not specified
238452	Argent Guard	Humanoid
238453	Scarlet Crusader	Humanoid
238454	Argent Guard	Humanoid
238455	Argent Guard	Humanoid
238456	Injured Soldier	Humanoid
238457	Scarlet Crusader	Humanoid
238458	Scarlet Crusader	Humanoid
238459	"Tableknife" Finkelbat	Humanoid
238460	Alfwhit Grigdert	Humanoid
238461	Wis	Humanoid
238477	Edgar	Humanoid
238493	(DNT) Spooky Eyes	Humanoid
238499	Dark Rider	Humanoid
238503	Chandelier	Not specified
238508	Abandoned Acolyte	Humanoid
238509	Lost Neophyte	Humanoid
238511	The Gravekeeper	Humanoid
238512	Torch	Humanoid
238526	Ravaged Cadaver	Undead
238527	Mangled Cadaver	Undead
238528	Ragged Ghoul	Undead
238543	(DNT) Test	Dragonkin
238556	Cursed Spiderling	Beast
238558	Spider Spawner	Humanoid
238559	Crypt Dweller	Undead
238560	The Warden	Undead
238561	Crypt Terror	Undead
238562	Bone Witch	Undead
238563	Crypt Soldier	Undead
238589	Spider Nest	Not specified
238593	Atiesh Vendor	Humanoid
238594	Naxxramas Mounts	Humanoid
238595	[DNT] Death Stalker	Not specified
238597	(DNT) Medivh	Humanoid
238598	Ghostly Spectator	Undead
238599	(DNT) Murder Hole Guy	Humanoid
238619	Enchanted Flare [DNT]	Not specified
238620	Roach	Critter
238627	Stalker	Beast
238628	Broodwidow	Beast
238629	Deep Stalker	Beast
238630	Skeleton	Undead
238633	Sylena Duskveil	Humanoid
238637	Makeshift Trap	Mechanical
238638	Echo of the Baroness	Undead
238639	Wailing Banshee	Undead
238640	Shrieking Banshee	Undead
238641	Karazhan Shadowcaster	Humanoid
238642	Lost Necromancer	Humanoid
238643	Forgotten Denizen	Undead
238644	Unrepentant Criminal	Humanoid
238645	Unrepentant Sorcerer	Humanoid
238646	Unrepentant Conjuror	Humanoid
238647	Failed Novice	Humanoid
238648	Shrieking Banshee	Undead
238649	[DNT] Magical Broom	Not specified
238650	Forgotten Student	Undead
238654	Military Orb	Not specified
238656	Crypt Dweller	Undead
238657	Crypt Dweller	Undead
238658	[DNT] No Name	Humanoid
238659	[DNT] No Name	Humanoid
238660	[DNT] No Name	Humanoid
238666	(DNT) Invisible Stalker	Not specified
238678	Unk'omon	Demon
238679	Fallen Praetorian	Humanoid
238680	Mysterious Eidolon	Not specified
238681	Mysterious Eidolon	Not specified
238682	Mysterious Eidolon	Not specified
238715	New Avalon Refugee	Humanoid
238716	New Avalon Refugee	Humanoid
238725	Ghostly Spectator	Undead
238734	Treasure Chest	Not specified
238737	Burning Web	Humanoid
238745	Scarlet Infiltrator	Humanoid
238761	Pile of Meat	Not specified
238766	Withering Iris	Elemental
238767	Immense Rock	Not specified
238825	Ernix Boomfizz	Humanoid
238892	[DNT] Ethereal Charge Stalker	Not specified
238941	Spider	Critter
238942	Black Rat	Critter
238943	Roach	Critter
238954	Solistrasza	Dragonkin
238985	Hans	Humanoid
238986	Greta	Humanoid
238992	Grandma Finette	Demon
239031	Scarlet Inquisitor Caldoran	Humanoid
239032	Commander Beatrix	Humanoid
239036	Scarlet Crusader	Humanoid
239042	DNT	Humanoid
239046	Ghostly Spectator	Undead
239047	Scarlet Siege Commander	Humanoid
239048	DNT	Humanoid
239050	(DNT) Plague Goo Stalker	Not specified
239054	Argent Emissary	Humanoid
239127	(DNT) Scarlet Caravan	Not specified
239130	(DNT) Scarlet Caravan	Not specified
239139	Invisible Stalker	Not specified
239146	Incendiary Orb	Not specified
239151	Monument	Undead
239152	DNT	Humanoid
239153	DNT	Humanoid
239154	DNT	Humanoid
239187	Gregory	Humanoid
239189	Teo Hammerstorm	Humanoid
239328	Burning Ghoul	Undead
239329	Tortured Student	Undead
239334	Deadwind Steed	Undead
239335	[DNT] Fire Summon	Elemental
239336	Molten Boulder	Not specified
239337	Lord Maxwell Tyrosus	Humanoid
239363	Shadowy Firebrand	Not specified
239365	Blighted Apparition	Undead
239382	Diseased Corpse	Undead
239386	Loot Vendor	Humanoid
239573	Greta	Demon
239599	Captive Druid	Humanoid
239640	Naxxramas Gear	Humanoid
239642	Invisible Stalker	Not specified
239713	Naxxramas Quest Items	Humanoid
239714	Naxxramas Crafted Items	Humanoid
239715	Scourge Invasion Items	Humanoid
239719	[DNT] Torch Toss Stalker	Not specified
239725	[DNT] Disease Summon	Elemental
239817	Dummy Quest Kill Credit	Humanoid
239820	Dummy Quest Kill Credit	Humanoid
239822	Commander Truesong	Humanoid
239831	Saria Fairmoon	Humanoid
239855	Dummy Quest Kill Credit	Humanoid
239939	Lord Sarthiss	Humanoid
239942	Lady Sesspira	Humanoid
239961	Xavian Nightmare Hellcaller	Demon
239963	Xavian Nightmare Rogue	Demon
239964	Xavian Nightmare Felsworn	Demon
239965	Xavian Nightmare Betrayer	Demon
239966	Storm Bay Tidecaller	Humanoid
239971	Razorgill	Humanoid
239982	[DNT] Grasping Spirits	Demon
240122	S03 - Karazhan Crypts - Creeping Malison - Spider Nest (Glow)	Beast
240246	New Avalon Defender	Humanoid
240247	Scarlet Bloodhound	Beast
240248	Bryon Steelblade	Humanoid
240298	[DNT] Wiggling Spider Egg	Not specified
240310	Dark Rider	Humanoid
240352	Mana Elemental	Elemental
240482	Berdun Cliffbrew	Humanoid
240527	Enraged Tempest	Elemental
240568	Haunted Anvil	Not specified
240604	Carrie Hearthfire	Humanoid
240607	Devon Woods	Humanoid
240609	New Avalon Citizen	Humanoid
240631	Taylor Stitchings	Humanoid
240632	Tanya Hyde	Humanoid
240633	Smith	Humanoid
240636	Suspicious Soldier	Humanoid
240639	Peculiar Peddler	Humanoid
240654	Fizzlefuse	Humanoid
240779	Scarlet Warder	Humanoid
240780	Scarlet Bloodhound	Beast
240781	Scarlet Praetorian	Humanoid
240782	Scarlet Cleric	Humanoid
240783	Scarlet Curate	Humanoid
240784	Scarlet Archmage	Humanoid
240785	Scarlet Alchemist	Humanoid
240786	Scarlet Medic	Humanoid
240787	Scarlet Priest	Humanoid
240788	Scarlet Spellbinder	Humanoid
240789	Scarlet Spellbreaker	Humanoid
240790	Scarlet Lumberjack	Humanoid
240791	Scarlet Worker	Humanoid
240792	Scarlet Smith	Humanoid
240793	Scarlet Soldier	Humanoid
240794	Alexei the Beastlord	Humanoid
240795	Herod	Not specified
240796	Scarlet Cavalier	Humanoid
240797	Scarlet Executioner	Humanoid
240798	Scarlet Knight	Humanoid
240799	Scarlet Ranger	Humanoid
240800	Scarlet Invoker	Humanoid
240801	Scarlet Mage	Humanoid
240802	Scarlet Paladin	Humanoid
240803	Commander Granis Darkhammer	Humanoid
240804	Inquisitor Tenn Flamecaster	Humanoid
240805	Captain Manadar	Humanoid
240806	Captain Buzan	Humanoid
240807	Captain Jorn	Humanoid
240808	Captain Karnwield	Humanoid
240809	Vishas	Not specified
240810	Doan	Not specified
240811	Balnazzar	Demon
240812	High Commander Beatrix	Humanoid
240825	Elysabeth Monalissier	Humanoid
240964	Corrupted Grell	Demon
240978	Apple	Not specified
240998	New Avalon Orchardist	Humanoid
241006	Grand Crusader Caldoran	Humanoid
241019	Johnny	Humanoid
241021	Mason the Echo	Humanoid
241032	Fish Barrel	Not specified
241048	Scarlet Hunter	Humanoid
241119	New Avalon Watchman	Humanoid
241120	Scarlet Footman	Humanoid
241121	Scarlet Archer	Humanoid
241122	Scarlet Confessor	Humanoid
241123	Scarlet Priest	Humanoid
241136	Invisible Stalker	Not specified
241149	Sword in the Stone	Not specified
241154	Kill Credit [DNT]	Not specified
241164	[DNT] Internal Only - Kill Credit Example - DO NOT EDIT	Not specified
241320	Fel-Warped Shade	Undead
241329	Lighthouse	Not specified
241334	The Will of the Ashbringer	Undead
241335	[DNT] Kill Credit	Humanoid
241406	Scarlet Battle Mage	Humanoid
241407	Scarlet Defender	Humanoid
241408	Scarlet Courier	Undead
241409	Scarlet Armorer	Humanoid
241411	Scarlet Rifleman	Humanoid
241434	Scarlet Sentry	Humanoid
241437	Scarlet Courier	Humanoid
241461	Kill Credit [DNT]	Not specified
241462	Kill Credit [DNT]	Not specified
241492	Balnazzar	Demon
241493	Grand Crusader Dathrohan	Humanoid
241501	Grand Crusader Dathrohan	Not specified
241518	Grand Crusader Caldoran	Humanoid
241519	High Commander Beatrix	Humanoid
241571	Bone Kodo	Beast
241584	Skull	Totem
241613	Kyndra Swiftarrow	Humanoid
241616	Scarlet Trainee	Humanoid
241659	Markus Hearthfire	Humanoid
241663	Gerald	Humanoid
241664	Malorie	Humanoid
241665	Archmagus Nilas Arcanister	Humanoid
241701	(DNT) Invisible Stalker	Not specified
241707	(DNT) Invisible Teleport Stalker	Not specified
241768	Herod	Humanoid
241769	Arcanist Doan	Humanoid
241770	Interrogator Vishas	Humanoid
241772	Grand Crusader Caldoran	Humanoid
241778	Scarlet Thaumaturgist	Humanoid
241785	Ritual	Not specified
241786	Ritual	Not specified
241787	Ritual	Not specified
241825	Ritual	Not specified
241826	Ritual 2	Not specified
241827	Ritual Orb	Not specified
241828	Scarlet Trainee	Humanoid
241829	[DNT] Kill Credit	Not specified
241830	Forsaken Captive	Humanoid
241834	Istaria	Humanoid
241838	Curious Troll	Humanoid
241840	(DNT) Invisible Cremation Targeting Stalker	Not specified
241859	(DNT) Invisible Cremation Area Trigger Stalker	Not specified
241862	Scarlet Stash	Not specified
241877	Mayor Quimby	Humanoid
241895	Manath Magesinger	Humanoid
241904	Scarlet Artillery	Mechanical
241906	Sir Dornel	Beast
241921	Morlune the Mighty	Humanoid
241940	Spirit of Mograine	Undead
241962	[DNT] Kill Credit:	Not specified
241963	[DNT] Kill Credit:	Not specified
241964	[DNT] Kill Credit:	Not specified
241965	[DNT] Kill Credit:	Not specified
241985	Mortar Combat Stalker	Not specified
242007	Blade Dance	Not specified
242008	Oil Spill	Not specified
242009	Scarlet Cannon	Mechanical
242010	Pupper	Beast
242019	Leonid Barthalomew the Revered	Humanoid
242059	Dark Strand Intercessor	Humanoid
242062	Scarlet Martyr	Humanoid
242092	Scarlet Ravager	Humanoid
242093	Parrot	Beast
242098	Scarlet Magus	Humanoid
242106	Eastsea Cannoneer	Humanoid
242107	Eastsea Dockworker	Humanoid
242108	Swift Scarlet Warhorse	Beast
242109	Eastsea Swashbuckler	Humanoid
242110	Eastsea Cannon	Mechanical
242111	Eastsea Buccaneer	Humanoid
242112	Eastsea Privateer	Humanoid
242113	First Mate Kip	Humanoid
242114	Scarlet Infantry	Humanoid
242115	Gol'gere Deathmoon	Demon
242125	Master Craftsman Omarion	Humanoid
242135	Eastsea Handler	Humanoid
242137	Un'Goro Gorilla	Beast
242141	Glubb	Beast
242142	Young Stranglethorn Tiger	Beast
242145	Unknown Phantasm	Humanoid
242148	Scarlet Cavalry	Humanoid
242156	(DNT) Hallway Corpses	Not specified
242158	Climhazzard	Beast
242159	Scarlet Steed	Beast
242160	Great Shark	Beast
242161	Scarlet Miner	Not specified
242169	S03 - Scarlet Enclave - Boss - Caldoran - Divine Conflagration - Stalker	Not specified
242170	[DNT] Kill Credit	Humanoid
242174	Thisalee Crow	Humanoid
242182	T4 Tokens	Humanoid
242183	Abatha Rainwater	Humanoid
242188	Robin D. Banks	Humanoid
242204	T4	Humanoid
242214	Scarlet Priest	Humanoid
242216	Scarlet Archer	Humanoid
242218	Scarlet Mage	Humanoid
242224	Cardinal Stiltz	Humanoid
242229	Test Boss	Humanoid
242240	S03 - Scarlet Enclave - Boss - Caldoran - Reinforcement - Stalker - Type A	Not specified
242243	S03 - Scarlet Enclave - Boss - Caldoran - Reinforcement - Stalker - Type B	Not specified
242245	S03 - Scarlet Enclave - Boss - Caldoran - Reinforcement - Stalker - Type C	Not specified
242246	S03 - Scarlet Enclave - Boss - Caldoran - Reinforcement - Stalker - Type D	Not specified
242250	Pile of Ash	Not specified
242271	Scarlet Priest	Humanoid
242272	Scarlet Archer	Humanoid
242275	Scarlet Artillery	Mechanical
242279	Scarlet Cavalry	Humanoid
242282	Scarlet Infantry	Humanoid
242283	Scarlet Mage	Humanoid
242290	Twilight Bodyguard	Humanoid
242296	Bowmaster Puck	Humanoid
242298	The Ashbringer	Not specified
242300	Watchman Briggs	Humanoid
242301	Cannon Mistress Lind	Humanoid
242304	Knight-Captain Fratley	Humanoid
242308	Shield Warden Stein	Humanoid
242310	Arcanist Hilda	Humanoid
242329	S03 - Scarlet Enclave - Boss - Caldoran - Wrath of the Crusade - Stalker	Not specified
242344	Skeleton	Undead
242345	Dahlos	Humanoid
242354	Scarlet Commander	Humanoid
242367	New Avalon Citizen	Humanoid
242371	Entangling Shot	Not specified
242373	S03 - Scarlet Enclave - Boss - Caldoran - Fire Stalker - Damage	Not specified
242378	S03 - Scarlet Enclave - Boss - Caldoran - Fire Stalker - Cosmetic 1	Not specified
242380	S03 - Scarlet Enclave - Boss - Caldoran - Fire Stalker - Cosmetic 2	Not specified
242386	Scarlet Firefighter	Humanoid
242389	Angela Dosantos	Humanoid
242424	S03 - Scarlet Enclave - Boss - Caldoran - Collapse Stalker Manager	Not specified
242427	Scarlet Foreman	Not specified
242439	Thisalee Crow	Humanoid
242450	Kill Credit	Not specified
242466	Scarlet Deaconess	Humanoid
242470	Invisible Stalker	Not specified
242477	Animated Detritus	Elemental
242479	Immolation Trap	Mechanical
242496	[DNT] Kill Credit	Humanoid
242497	[DNT] Kill Credit	Humanoid
242498	Reagent Bot	Mechanical
242499	Highlord Mograine	Undead
242501	The Will of the Ashbringer	Undead
242510	Scarlet Hollow	Humanoid
242516	S03 - Scarlet Enclave - Boss - Caldoran - Bloodflame - Stalker	Not specified
242547	Scarlet Praetorian	Humanoid
242551	Leyara	Humanoid
242554	Jorn	Humanoid
242555	Buzan	Humanoid
242556	Karnwield	Humanoid
242557	Manadar	Humanoid
242558	Nilas Arcanister	Humanoid
242559	Granis Darkhammer	Humanoid
242560	Tenn Flamecaster	Humanoid
242561	Alexei	Humanoid
242562	Vishas	Humanoid
242563	Beatrix	Humanoid
242564	Herod	Humanoid
242565	Doan	Humanoid
242572	Scarlet Mage Tier 2	Humanoid
242573	Scarlet Infantry Tier 2	Humanoid
242574	Scarlet Cavalry Tier 2	Humanoid
242575	Scarlet Artillery Tier 2	Mechanical
242576	Scarlet Archer Tier 2	Humanoid
242577	Devouring Hunger	Demon
242580	Wisp	Critter
242599	[DNT] Kill Credit	Not specified
242600	[DNT] Kill Credit	Not specified
242601	[DNT] Kill Credit	Not specified
242605	The Creature	Not specified
242624	Fire Door	Not specified
242629	Scarlet Courier	Not specified
242641	Reborn Shuffler	Not specified
242660	Molten Basin	Not specified
242690	Stalker	Not specified
242741	Charge Stalker 01	Elemental
242751	Viznit the Scoundrel	Humanoid
242756	Ship Wheel	Totem
242757	New Avalon Councilman	Humanoid
242782	The Ashbringer	Not specified
242788	Bowmaster Puck	Humanoid
242789	Cannon Mistress Lind	Humanoid
242790	Knight-Captain Fratley	Humanoid
242791	Shield Warden Stein	Humanoid
242792	Arcanist Hilda	Humanoid
242793	Cardinal Stiltz	Humanoid
242796	Beatrix Controller	Not specified
242816	Nether Barrier	Not specified
242827	Captain Bloodcoin	Humanoid
242828	Herod	Not specified
242853	Eastsea Scallywag	Humanoid
242862	Ancient Flame	Not specified
242863	Hyjal Bonfire	Not specified
242867	The Will of the Ashbringer	Undead
242870	S03 - Item - Experiment-800M - Transform - Cannon	Humanoid
242872	Lady Blaumeux	Undead
242874	Thane Korth'azz	Undead
242877	Sir Zeliek	Undead
242878	Highlord Mograine	Undead
242886	Eastsea Long Barrel	Mechanical
242892	Mirage	Humanoid
242908	Scarlet Archer	Humanoid
242922	Scarlet Artillery	Mechanical
242923	Breath Stalker	Not specified
242924	Scarlet Enclave Weapons	Humanoid
242925	Scarlet Enclave Armor	Humanoid
242926	Scarlet Cavalry	Humanoid
242927	Scarlet Cavalry	Humanoid
242954	Anvil	Not specified
242957	Scarlet Infantry	Humanoid
242958	Scarlet Infantry	Humanoid
243001	Scarlet Priest	Humanoid
243005	Putress	Humanoid
243007	Screeching Terror	Undead
243011	Infernal	Demon
243012	Strong Bear	Beast
243013	Observant Owl	Beast
243014	Quick Cat	Beast
243015	Agile Raptor	Beast
243016	Powerful Gorilla	Beast
243017	Ferocious Crocolisk	Beast
243018	Brilliant Mr. Bigglesworth	Beast
243019	Last Standard	Not specified
243021	Lilian Voss	Humanoid
243022	New Avalon Citizen	Humanoid
243023	Inquisitor Jociphine	Humanoid
243024	DNT	Humanoid
243025	Meteor	Elemental
243026	Meteor	Elemental
243027	Scarlet Mage	Humanoid
243046	Scarlet Captain	Humanoid
243047	Scarlet Infantry	Humanoid
243050	Scarlet Sergeant	Humanoid
243051	Mote of Possibility	Not specified
243056	Knight Farris	Undead
243057	Knight Stearn	Undead
243060	Distracted Scarlet Wizard	Humanoid
243061	(DNT) Invisible Target Stalker	Not specified
243062	(DNT) Invisible Beam Stalker	Not specified
243076	Scarlet Lightbearer	Humanoid
243086	Eastsea Dockworker	Humanoid
243087	Eastsea Mercenary	Humanoid
243089	Alpine Chipmunk	Critter
243090	Elfin Rabbit	Critter
243094	Scarlet Wizard	Humanoid
243096	Magic Ward	Not specified
243099	Scarlet Enclave Weapon Enchants	Humanoid
243100	Shade of Balnazzar	Undead
243107	[DNT] TEST NPC	Humanoid
243139	Lightgorged Whelp	Dragonkin
243158	Cardinal Martell	Humanoid
243159	Scarlet Priest	Humanoid
243184	Transformation	Not specified
243186	Fydriel	Humanoid
243187	Gustave	Humanoid
243189	Slipstrip Silverspanner	Humanoid
243190	Argent Guard	Humanoid
243191	Argent Rider	Humanoid
243192	Griffin Rowan	Humanoid
243193	Angela Dosantos	Humanoid
243194	Spymaster Ricky Bismuth	Humanoid
243195	Argent Scout	Humanoid
243200	[DNT] Kill Credit	Not specified
243201	[DNT] Kill Credit	Not specified
243202	[DNT] Kill Credit	Not specified
243203	[DNT] Kill Credit	Not specified
243204	[DNT] Kill Credit	Not specified
243250	Knight-Captain Caldoran	Humanoid
243251	Crusader Caldoran	Humanoid
243252	Leonid Barthalomew	Humanoid
243254	Leonid Barthalomew	Humanoid
243255	Scarlet Crusader	Humanoid
243269	Solistrasza	Dragonkin
243271	Molten Boulder	Not specified
243299	Invisible Stalker	Not specified
243331	Liliana Barthalomew	Humanoid
243332	Percival Barthalomew	Humanoid
243337	Frozen Core	Humanoid
243385	DNT	Humanoid
243386	Leonid Barthalomew the Revered	Humanoid
243387	DNT	Humanoid
243392	DNT	Humanoid
243393	Leonid Barthalomew the Revered	Humanoid
243394	Percival Barthalomew	Humanoid
243509	Noxious Slime	Not specified
243627	Argent Scout	Humanoid
243628	Argent Scout	Humanoid
243629	DNT	Humanoid
243630	DNT	Humanoid
243632	Argent Scout	Humanoid
243637	Monument	Not specified
243645	Stalker	Not specified
243647	Ancient of War	Humanoid
243648	Stalker	Not specified
243657	Scarlet Crusader Corpse	Humanoid
243702	Scarlet Paladin	Humanoid
243737	Scarlet Myrmidon	Humanoid
243755	Argent Dawn Infantry	Humanoid
243756	Scarlet Crusader	Humanoid
243757	Angela Dosantos	Humanoid
243783	Scarlet Infantry	Humanoid
243787	(DNT) Hallway Corpses	Not specified
243788	(DNT) Hallway Corpses	Not specified
243790	Scarlet Cavalry	Humanoid
243815	Sebelia	Humanoid
243834	Johnny Heart Man	Humanoid
243838	Dwiba	Humanoid
243855	Toron Rockhoof	Humanoid
243893	High General Abbendis	Humanoid
243904	Scarlet Paladin	Humanoid
243911	Dread Cannon	Humanoid
243914	Scarlet Cannonball	Humanoid
243917	Stalker	Not specified
243923	Kel'rah the Shadowhunter	Humanoid
243943	Toxic Pool	Not specified
243946	Argent Dawn Infantry	Humanoid
243947	Cannon Fire Stalker [DNT]	Not specified
243952	Thurandris Nightrage	Humanoid
243954	Stalker	Not specified
244005	Scarlet Priest	Humanoid
244006	Scarlet Mage	Humanoid
244007	Scarlet Infantry	Humanoid
244008	Scarlet Cavalry	Humanoid
244009	Scarlet Artillery	Mechanical
244010	Scarlet Archer	Humanoid
244011	Invisible Stalker	Not specified
244013	Scarlet Mage	Humanoid
244014	Scarlet Priest	Humanoid
244015	Scarlet Infantry	Humanoid
244016	Scarlet Cavalry	Humanoid
244017	Scarlet Artillery	Mechanical
244018	Scarlet Archer	Humanoid
244019	Scarlet Priest	Humanoid
244020	Scarlet Mage	Humanoid
244021	Scarlet Infantry	Humanoid
244022	Scarlet Cavalry	Humanoid
244023	Scarlet Artillery	Mechanical
244024	Scarlet Archer	Humanoid
244064	Scarlet Archer	Humanoid
244065	Scarlet Artillery	Mechanical
244066	Scarlet Cavalry	Humanoid
244067	Scarlet Infantry	Humanoid
244068	Scarlet Mage	Humanoid
244069	Scarlet Priest	Humanoid
244102	Scarlet Priest	Humanoid
244103	Scarlet Mage	Humanoid
244104	Scarlet Infantry	Humanoid
244105	Scarlet Cavalry	Humanoid
244106	Scarlet Artillery	Mechanical
244107	Scarlet Archer	Humanoid
244122	Eastsea Cannoneer	Humanoid
244129	Legashi Rogue	Demon
244130	Legashi Satyr	Demon
244131	Scarlet Priest	Humanoid
244132	Scarlet Mage	Humanoid
244133	Scarlet Infantry	Humanoid
244134	Scarlet Cavalry	Humanoid
244135	Scarlet Artillery	Mechanical
244136	Scarlet Archer	Humanoid
244147	Scarlet Rifleman	Humanoid
244151	Argent Dawn Cleric	Humanoid
244155	New Avalon Refugee	Humanoid
244172	Argent Dawn Infantry	Humanoid
244188	Scalebeard	Beast
244265	Stalker	Not specified
244306	Stalker	Not specified
244307	Stalker	Not specified
244310	Furniture	Not specified
244311	Invisible Bunny	Not specified
244321	Leonid Barthalomew the Revered	Humanoid
244322	(DNT) Hallway Corpses	Not specified
244324	(DNT) Hallway Corpses	Not specified
244329	(DNT) Hallway Corpses	Not specified
244330	(DNT) Hallway Corpses	Not specified
244342	(DNT) Hallway Corpses	Not specified
244343	(DNT) Hallway Corpses	Not specified
244345	(DNT) Hallway Corpses	Not specified
244346	(DNT) Hallway Corpses	Not specified
244347	(DNT) Hallway Corpses	Not specified
244348	(DNT) Hallway Corpses	Not specified
244350	(DNT) Hallway Corpses	Not specified
244351	(DNT) Hallway Corpses	Not specified
244352	(DNT) Hallway Corpses	Not specified
244353	(DNT) Hallway Corpses	Not specified
244357	(DNT) Hallway Corpses	Not specified
244358	(DNT) Hallway Corpses	Not specified
244361	(DNT) Hallway Corpses	Not specified
244362	(DNT) Hallway Corpses	Not specified
244364	(DNT) Hallway Corpses	Not specified
244365	(DNT) Hallway Corpses	Not specified
244366	(DNT) Hallway Corpses	Not specified
244367	(DNT) Hallway Corpses	Not specified
244368	(DNT) Hallway Corpses	Not specified
244369	(DNT) Hallway Corpses	Not specified
244373	(DNT) Hallway Corpses	Not specified
244374	(DNT) Hallway Corpses	Not specified
244420	Remorseless Tormentor	Demon
244425	Barkskin Matriarch	Humanoid
244460	Male Dark Assassin	Humanoid
244462	Female Dark Assassin	Humanoid
244477	Riding Gryphon	Beast
244480	Riding Gryphon	Beast
244481	Riding Gryphon	Beast
244482	Riding Gryphon	Beast
244495	Riding Gryphon	Beast
244511	Zet'gan	Humanoid
244512	Ortak Lomgok	Humanoid
244517	Sefira Everbright	Humanoid
244525	Hyjal Bear	Beast
244527	Blizzard	Not specified
244530	Tainted Hyjal Bear	Beast
244612	Wandering Swordsman	Humanoid
244721	Evidence Locker	Not specified
244766	Balnazzar	Demon
244795	S03 - Scarlet Enclave - Climbing Rope	Not specified
244807	Tim's Test Creature	Humanoid
244808	Aramis Hammerhand	Humanoid
244819	Primordial Flame	Elemental
244852	Explosive Sheep	Humanoid
244855	Stalker	Not specified
244861	Lightgorged Whelp	Dragonkin
244949	Chicken	Critter
245070	Lightgorged Whelp	Dragonkin
245234	Mr. Bigglesworth	Critter
245263	(DNT) Vehicle Camera Test	Not specified
245321	Stalker	Not specified
245332	Par'kourc	Humanoid
245337	The Giant	Giant
245340	Moogul the Sly	Humanoid
245342	Jubei	Humanoid
245343	Tojara	Humanoid
245373	Invisible Stalker	Not specified
245376	Invisible Stalker	Not specified
245423	Rahuz	Dragonkin
245488	Breath Stalker	Elemental
245490	Shade of Naxxramas	Undead
245491	Spirit of Blaumeux	Undead
245492	Spirit of Korth'azz	Undead
245493	Spirit of Zeliek	Undead
245507	Scarlet Commander Mograine	Humanoid
245534	Breath Stalker	Elemental
245542	Shade of Naxxramas	Undead
245633	Void Zone	Not specified
245634	Breath Stalker	Elemental
245635	The Will of the Ashbringer	Undead
245731	Mana Tide Totem IV	Totem
245999	Arcane Anomaly	Elemental
246003	Fel Ancient	Giant
246008	Mana Devourer	Demon
246016	Arcanic Enigma	Elemental
246017	Unstable Sentinel	Elemental
246020	Shade of the Archmage	Elemental
246133	Kill Credit Creature	Humanoid
246143	Frightened Paladin	Humanoid
246149	Test Profession Trainer	Humanoid
246152	Shari Stilwell	Humanoid
246249	Kobold Laborer	Humanoid
246252	Kobold Vermin	Humanoid
246258	Kobold Worker	Humanoid
246263	Defias Thug	Humanoid
246297	Violet Hold	Not specified
246310	Manamorph	Critter
246324	Alchemy Trainer	Humanoid
246344	Alodan the Hopeful	Humanoid
246349	Breton Samuels	Humanoid
246378	Danitha Morr	Humanoid
246389	Hilda the Breaker	Humanoid
246393	Jorin Croge	Humanoid
246394	Ander Solliden	Humanoid
246569	(DNT) Invisible Stalker	Not specified
246589	Skinning Bear	Beast
246600	Mana Echo	Elemental
246602	Mana Fiend	Elemental
246611	Sevren Callahan	Humanoid
246664	Fragmented Sentry	Mechanical
246668	Kirin Tor Wizard	Humanoid
246683	Mana Phantom	Elemental
246684	Mana Ray	Demon
246690	Arcane Sentry	Elemental
246692	Adorean Lew	Humanoid
246694	Bitty Frostflinger	Humanoid
246695	Arcanist Alec	Humanoid
246699	Linda Ann Kastinglow	Humanoid
246700	Tomas Riogain	Humanoid
246701	Grezla the Hag	Humanoid
246702	Fabioso the Fabulous	Humanoid
246704	Grindle Firespark	Humanoid
246708	Magus Fansy Goodbringer	Humanoid
246709	Babagahnoosh	Humanoid
246732	Merleaux	Humanoid
246734	Sabriana Sorrowgaze	Humanoid
246736	Emeline Fizzlefry	Humanoid
246737	Dorfus Alphamage	Humanoid
246738	Illusionist Karina	Humanoid
246739	Joboba Mezbreaker	Humanoid
246740	Lofwyr Le'Fleur	Humanoid
246741	Natalie Tootieblair	Humanoid
246743	Minigob Manabonk	Humanoid
246745	Archmage Celindra	Humanoid
246747	Archmage Pentarus	Humanoid
246748	Archmage Modera	Humanoid
246751	Alchemist Burroughs	Humanoid
246752	Arcanist Ginsberg	Humanoid
246753	Conjurer Weinhaus	Humanoid
246754	Rheaume	Humanoid
246755	Scribe Whitman	Humanoid
246756	Timothy Jones	Humanoid
246757	Alturas	Humanoid
246760	Alvareux	Humanoid
246762	Barian Maryla	Humanoid
246790	Breanni	Humanoid
246792	Edward Egan	Humanoid
246793	Patricia Egan	Humanoid
246794	Dorothy Egan	Humanoid
246795	Linzy Blackbolt	Humanoid
246797	Jessa Weaver	Humanoid
246799	Arcane Sentry	Elemental
246800	Kirin Tor Wizard	Humanoid
246805	Kirin Tor Wizard	Humanoid
246848	Kirin Tor Guard	Humanoid
246888	Arcane Elemental	Elemental
246890	Arcane Manaling	Elemental
246893	Arcane Manaling	Elemental
246900	Fragmented Sentry	Elemental
246920	Blood Elf Arcanist	Humanoid
246931	Mana Wraith	Elemental
246990	Phantasm	Elemental
246991	Magister Hawkhelm	Humanoid
246992	Arcane Echo	Elemental
246993	Mana Stalker	Elemental
247001	Saturated Remnant	Elemental
247003	Seeking Remnant	Elemental
247006	Lieutenant Suncrest	Humanoid
247013	Ranger Lydrea	Humanoid
247015	Vek'zol	Demon
247016	Suffused Treant	Elemental
247017	Suffused Treant	Elemental
247032	Lyn the Ignored	Humanoid
247033	Bloodshrike	Beast
247047	Mindless Skeleton	Undead
247126	Atrexis the Grave Knight	Humanoid
247195	Withermaw	Beast
247198	Bonesnout the Unbroken	Undead
247206	Impaan the Imprisoner	Demon
247207	Blackmaw Behemoth	Beast
247209	Elder Shaman Bloodmane	Beast
247215	Alfred the Alchemist	Humanoid
247216	Jason Stonepike	Humanoid
247217	Sarah Fairwater	Humanoid
247218	Merideth	Humanoid
247219	Mittiny Cogwrench	Humanoid
247221	Harold Justice	Humanoid
247222	Ol' Fish Eye	Humanoid
247223	Nancy Songflower	Humanoid
247224	Hannah Peltskinner	Humanoid
247226	Kelsey Fargo	Humanoid
247227	Riley Peltskinner	Humanoid
247228	Rebecca Thimble	Humanoid
247229	Daniel	Humanoid
247231	Unbound Spirit	Elemental
247234	Varrox Bleakhoof	Demon
247264	Emissary Jacques	Humanoid
247412	Mopes	Demon
247442	Sealing Crystal	Not specified
247443	Focus Crystal	Not specified
247449	Sin'dorei Tome of Summoning	Not specified
247470	Makrinni Burrower	Humanoid
247473	Izvi Gildfizz	Humanoid
247496	Barkskin Cub	Humanoid
247497	Barkskin Patriarch	Humanoid
247675	Tokra Rockheaver	Humanoid
247690	Jason Quin	Humanoid
247718	Cow Doll	Humanoid
247751	Stalker	Not specified
247777	Weapon Vendor	Humanoid
247809	Young Wolf	Beast
247912	Cooking Bear	Beast
247914	Cooking Wolf	Beast
247972	Celegosa	Dragonkin
247984	Leyline Rift	Not specified
248041	Hyjal Stag	Beast
248042	Tainted Hyjal Stag	Beast
248192	Large Noxious Slime	Not specified
248196	Apothecary Durelle	Humanoid
248197	Gor'mak	Humanoid
248198	Aza'bek	Humanoid
248199	Beneris	Humanoid
248200	Fizzlefuse	Humanoid
248201	Pawani	Humanoid
248202	Jim'bek	Humanoid
248242	Hamish Bergwort	Humanoid
248248	Blixie Fitzwink	Humanoid
248265	Ormin Pelford	Humanoid
248266	Hagar Lowe	Humanoid
248277	Merell Ross	Humanoid
248278	Croaky	Humanoid
248299	Elmpaw	Beast
248301	Minimus Tentaculus	Not specified
248333	Minimus Tentaculus	Beast
248347	Tree Invis Stalker	Not specified
248362	Shinyfinder Narf	Humanoid
248366	Fraxinus	Not specified
248367	Hyacinth	Humanoid
248395	Tainted Shrubbery	Elemental
248415	Tordrin Sternblade	Humanoid
248419	Mirt	Humanoid
248463	Rumbler	Elemental
248464	Nimsy	Humanoid
248474	Geosculptor Yip	Humanoid
248641	Fraxinus	Not specified
248709	Sunderbark	Not specified
248753	Steamwheedle Lost and Found	Humanoid
248755	Lumina Windsinger	Humanoid
248764	High Magistrate Vel	Humanoid
248779	Garreth Stills	Humanoid
248809	Jenna	Humanoid
248813	Biggs Gearwedge	Humanoid
248821	Trade Authority	Humanoid
248822	Some Guy	Humanoid
248840	Trevan Rol	Humanoid
248841	DNT KC 01	Humanoid
248876	Turn-In Vendor	Humanoid
248946	Reagent Vendor	Humanoid
248952	Fizlek	Humanoid
248953	Trade Authority Turn-Ins (Alliance)	Humanoid
248973	Cloth Test	Humanoid
248993	Leather Test	Humanoid
249051	Celastrus the Bitter	Elemental
249052	Witherbeard	Elemental
249053	Hyjal Owl	Beast
249214	Glaive Thrower	Mechanical
249215	Stormwind Dock Worker	Humanoid
249216	Barkskin Warrior	Humanoid
249217	Barkskin Shaman	Humanoid
249218	Barkskin Totemic	Humanoid
249219	Barkskin Den Watcher	Humanoid
249220	Wormwing Harpy	Humanoid
249221	Wormwing Windwitch	Humanoid
249222	Wormwing Ambusher	Humanoid
249223	Wormwing Fledgling	Humanoid
249224	Child of Tortolla	Beast
249225	Ghostfang Alpha	Beast
249226	Death Wailer	Undead
249227	Forlorn Shade	Undead
249228	Fleshflay Ravener	Undead
249229	Felguard Sentinel	Demon
249230	Defiling Hound	Demon
249231	Varkharn the Vigilant	Demon
249232	Ganoloth the Tireless	Demon
249233	Unyielding Eye	Undead
249234	Johun "Punchy" Dillas	Humanoid
249235	Kaylaena Springwhisper	Humanoid
249236	Doomguard	Demon
249237	Eternal Sentry	Undead
249238	Legion Hulk	Demon
249239	Rugged Traveler	Humanoid
249240	Ragged Traveler	Humanoid
249241	Paeonia	Humanoid
249247	Forgotten Soldier	Undead
249315	Enraged Galesprite	Elemental
249324	Cooking Fishing	Humanoid
249363	Yala Windwatcher	Not specified
249399	Brave Bentzel	Humanoid
249472	Highfeather Maverick	Humanoid
249473	Sarinnia Wormwing	Humanoid
249474	Rustleaf Fox	Beast
249475	Inariel	Beast
249476	Skunk	Critter
249477	Fel-Agitated Stag	Beast
249489	Nordrassil Grovewalker	Elemental
249490	Wildbreath Chimaerok	Beast
249491	Mountain Squallclimber	Beast
249493	Nightsaber Guardian	Beast
249494	Ghost	Humanoid
249518	Morqhan Arkanev	Humanoid
249543	Poacher's Den Testing	Humanoid
249544	Stalker	Not specified
249545	Goldrinn	Beast
249549	Fenwick Togglespring	Humanoid
249550	Wennzut Togglespring	Humanoid
249551	Blackthorne Cultist	Humanoid
249561	Riding Wolf	Not specified
249562	Duz'zt Ghuswerx	Humanoid
249661	Rift	Not specified
249662	REUSE ME	Not specified
249698	Frosty Lashling	Non-combat Pet
249699	Viridian Lashling	Non-combat Pet
249700	Flowery Lashling	Non-combat Pet
249702	Wilted Lashling	Non-combat Pet
249713	Odd Child	Humanoid
249719	Stalker	Not specified
249722	Barkskin Matriarch	Humanoid
249746	Skunk	Critter
249763	Loot Share Test	Humanoid
249779	Barkskin Cub	Humanoid
249845	Credit	Humanoid
249853	Lorekeeper Nok	Humanoid
249855	Unele	Humanoid
249968	Hnaz Blunderflame	Humanoid
249974	Battlescarred Steelbeak	Beast
250034	Tunnelweb Matriarch	Beast
250187	Bladetooth Frenzy	Beast
250192	[DNT] Dummy Quest Kill Credit	Humanoid
250214	Item Preview Vendor	Humanoid
250282	Vile Fin Seer	Humanoid
250283	Vile Fin Attacker	Humanoid
250287	Tarnished Exemplar	Humanoid
250352	Old Thornpaw	Beast
250355	Defias Vintner	Humanoid
250359	Brother Caelen	Humanoid
250384	Goma Barkskin	Humanoid
250416	Highfeather Maverick	Humanoid
250448	Evin Schmidtt	Humanoid
250483	Witherfang	Beast
250484	Spider	Beast
250488	Tarantula	Beast
250539	Paladin Trainee	Humanoid
250541	Paladin Trainee	Humanoid
250617	Shrieking Banshee	Undead
250618	Skeleton	Undead
250619	Broodwidow	Beast
250620	Shrieking Banshee	Undead
250621	Cadaver	Undead
250622	Ragged Ghoul	Undead
250623	Mangled Cadaver	Undead
250624	Skeletal Mage	Undead
250625	Broodling	Beast
250626	Skeletal Soldier	Undead
250627	Ghoul	Undead
250628	Dark Rider	Humanoid
250629	Stone Watcher	Undead
250630	Plague Ghoul	Undead
250631	The Abandoned	Undead
250649	Mindless Undead	Undead
250650	Wailing Banshee	Undead
250651	Vengeful Citizen	Undead
250652	Spiteful Phantom	Undead
250653	Spectral Citizen	Undead
250654	Ghostly Citizen	Undead
250656	Fallen Berserker	Undead
250657	Rath'mael	Undead
250660	The Baron	Undead
250686	Tabitha Heartweaver	Humanoid
250689	Living Monstrosity	Undead
250735	Venom Lurker	Beast
250741	Spider	Critter
250783	Gear Adjustment	Mechanical
250812	Battery	Mechanical
250819	Gear Adjustment	Mechanical
250831	Skeleton	Undead
250842	Edward Heartweaver	Humanoid
250856	Battery	Mechanical
250861	Beholder	Humanoid
250868	Vuldren	Beast
250873	Juvenile Vuldren	Beast
250874	Vuldren Alpha	Beast
250920	Vuldren Kit	Critter
250921	Forest Sprite	Not specified
250922	Manticore	Beast
250923	Manticore Hunter	Beast
250924	Tamed Shriekling	Beast
250925	Shriekling Ancient	Beast
250926	Scrawny Ursera	Beast
250927	Shadowgale Ursera	Beast
250928	Highlands Ursera	Beast
250929	Malfunctioning Cyclone Construct	Elemental
250930	Blood Flies	Beast
250931	Vuldren Stalker	Beast
250932	Skyshrike Fury	Humanoid
250933	Skyshrike	Humanoid
250934	Skyshrike Channeler	Humanoid
250935	Ursera Defender	Beast
250936	Den'dralass	Beast
250937	Ursera Scavenger	Beast
250938	Aggressive Manticore	Beast
250942	Toumani Dabati	Humanoid
250943	Lift	Mechanical
250966	Lift	Mechanical
250967	Lift	Mechanical
250969	Rat	Humanoid
251001	Deathguard Kristof	Humanoid
251065	Stalker	Not specified
251067	Lift	Mechanical
251096	Bitter Spirit	Undead
251103	The Horror	Elemental
251104	Revildesh	Beast
251105	Metamorphic Fury	Elemental
251115	Urs'anah	Beast
251143	Roiling Winds	Not specified
251145	Al'Aketh Brute	Humanoid
251160	Al'Aketh Convert	Humanoid
251166	Minor Manifestation of Earth	Elemental
251169	Pesky Cirrusfly	Beast
251199	Head Scratcher	Beast
251245	Prideclaw	Beast
251247	Shadowgale Manticore	Beast
251261	Hippogryph Matriarch	Beast
251284	Hippogryph Protector	Beast
251290	Feast of the Unicorn	Mechanical
251291	Hippogryph Youth	Beast
251306	Hoarder	Critter
251314	Skyhopper	Beast
251317	Slime-Controlled Creature	Elemental
251320	Peasant	Humanoid
251321	Peon	Humanoid
251340	Stalker	Not specified
251343	Shen'dralar Citizen	Undead
251354	Skeleton	Undead
251361	Rorian the Dayseeker	Humanoid
251362	Ailee Farheart	Humanoid
251363	Dalia the Collector	Humanoid
251364	Destin Thriceforged	Humanoid
251365	Jolee Brightmeadows	Humanoid
251366	Aetheen of the Gales	Humanoid
251368	Elatrell Featherlight	Humanoid
251371	Falorne Fallwind	Humanoid
251373	Xyton Silverwind	Humanoid
251374	Windshaper Boro	Humanoid
251376	Tai'ree Farsight	Humanoid
251379	Dorii Brightwhisper	Humanoid
251389	Akeri Duskblade	Humanoid
251402	Cirrusfly Soldier	Beast
251404	Cirrusfly Queen	Beast
251407	Cirrusfly Hive	Not specified
251428	Hoarder	Critter
251437	Fireflies	Critter
251448	Al'Aketh Neophyte	Humanoid
251451	Al'Aketh Ambusher	Humanoid
251461	Altairus	Dragonkin
251469	Cirrusfly Hive	Humanoid
251473	DNT UNUSED	Humanoid
251478	Stalker	Not specified
251486	Viaara Shadowsong	Humanoid
251487	Ventaari Brightwish	Humanoid
251488	Ghansurok	Beast
251489	Placeholder	Humanoid
251490	Placeholder	Humanoid
251491	Placeholder	Humanoid
251492	Placeholder	Humanoid
251493	Captain McManus	Humanoid
251494	Boulupulo	Not specified
251495	Placeholder	Humanoid
251496	Placeholder	Humanoid
251497	Placeholder	Humanoid
251498	Placeholder	Humanoid
251499	Placeholder	Humanoid
251500	Placeholder	Humanoid
251501	Placeholder	Humanoid
251502	Placeholder	Humanoid
251503	Placeholder	Humanoid
251504	Placeholder	Humanoid
251505	Placeholder	Humanoid
251506	Stalker	Not specified
251507	Josephine Carson	Humanoid
251523	Constable Aonda	Humanoid
251537	Uualia Suncrest	Humanoid
251553	Ghansurok	Not specified
251554	Yngwe Windstream	Humanoid
251559	Hoarder	Critter
251565	Glaive Thrower	Mechanical
251566	Glaive	Mechanical
251576	Invisible Stalker	Not specified
251615	Deathulus	Undead
251617	Peeps	Critter
251618	Crushfist Bloodbreaker	Humanoid
251620	Monocuglare	Demon
251622	Flutterfly	Beast
251635	Windblessed Faedragon	Dragonkin
251637	Initiastrasz	Dragonkin
251661	Galestrider	Beast
251662	Living Lightning	Not specified
251672	Gutknuckle	Undead
251673	Lord Bloodfiend	Undead
251676	Wind Hollow	Elemental
251683	Captain Plunderspine	Undead
251684	Strange Hermit	Humanoid
251707	Ornery Galestrider	Beast
251727	Skyhopper	Beast
251730	Dustbrain	Undead
251734	Gear Adjustment	Mechanical
251735	Battery	Mechanical
251736	Gear Adjustment	Mechanical
251737	Battery	Mechanical
251782	Brock	Humanoid
251783	Korben	Humanoid
251784	Dallas	Humanoid
251785	Josie	Humanoid
251787	Lilly	Humanoid
251816	Stalker	Not specified
251828	INVISIBLE STALKER	Not specified
251829	(DNT) Dice Manager Stalker	Not specified
251862	Stalker	Not specified
251881	Coin Pile	Not specified
251890	Tyrus Blackhorn	Demon
251894	Sazzbakk	Demon
251902	Illaya Amberwind	Humanoid
251903	Rathiril Sunlance	Humanoid
251904	Sania Silverstream	Humanoid
251905	Zerril Softbreeze	Humanoid
251906	Teeri Wellwind	Humanoid
251907	(DNT) Dread Bite Stalker	Not specified
251913	Aedi Thriceforged	Humanoid
251918	Highlands Bandit	Humanoid
251922	Wild Bomb	Mechanical
251925	Faladiel	Humanoid
251926	Sania	Humanoid
251952	Pirate	Undead
251953	Talia Softglen	Humanoid
251955	Lucian Trias	Humanoid
251956	Lizi Silverstone	Humanoid
251960	Glaive Thrower	Mechanical
251961	Lift	Mechanical
251964	Blademaster Ren	Humanoid
251965	Fevrath Skyhammer	Humanoid
251966	Commander Cyclas	Humanoid
251968	Ayessa Dawnsinger	Humanoid
251969	Lift	Mechanical
251970	Glaive Thrower	Mechanical
251971	Smoldering Burn	Not specified
251972	Charles Worth	Humanoid
251973	Dominique Stefano	Humanoid
251974	Linna Bruder	Humanoid
251975	Harold Winston	Humanoid
251976	Tiffany Cartier	Humanoid
251977	Angelique Butler	Humanoid
251978	Vanessa Sellers	Humanoid
251979	Jepetto Joybuzz	Humanoid
251980	Rueben Lauren	Humanoid
251981	Sheddle Glossgleam	Humanoid
251991	Taleen Shimmerthread	Humanoid
251992	Fenn Fairweather	Humanoid
251993	Indari Sunseam	Humanoid
251996	Tenn Fairweather	Humanoid
251997	Norvin Alderman	Humanoid
251999	Debbi Moore	Humanoid
252000	Brammold Deepmine	Humanoid
252001	Orton Bennet	Humanoid
252003	Fairweather Caravan	Humanoid
252004	Ninsianna	Humanoid
252019	Abra Cadabra	Humanoid
252020	Jack Findle	Humanoid
252022	Susana Averoy	Humanoid
252040	Hagatha Moorehead	Humanoid
252063	Deadwood Den Guardian	Humanoid
252068	Al'Aketh Stormcaller	Humanoid
252076	High Priestess Lorthuna	Humanoid
252077	Skypriest Aanders	Humanoid
252078	KC Creature	Humanoid
252079	KC Creature	Humanoid
252080	Stefan Cotter	Humanoid
252081	Sebastian Bower	Humanoid
252082	Marcella Bloom	Humanoid
252083	Derek Odds	Humanoid
252084	Katherine Lee	Humanoid
252085	Archmage Celindra	Humanoid
252086	Mei Francis	Humanoid
252087	Horse	Beast
252088	Ice Claw Bear	Beast
252089	Diemetradon	Beast
252090	White Lion	Beast
252091	Gryphon	Beast
252092	Frostwolf	Beast
252093	School of Fish	Critter
252094	Trophy Fish	Not specified
252095	Hanaa Nightwind	Humanoid
252096	Deadwood Fel-Tender	Humanoid
252111	Fuzz	Critter
252113	Dart Frog	Beast
252116	Deadwood Totemic	Humanoid
252117	Reuse Me	Humanoid
252137	Snake	Beast
252155	Peacekeeper Vaaniel	Humanoid
252157	Al'Aketh Cutthroat	Humanoid
252166	Thimble	Critter
252168	Frankie	Critter
252169	Boulder Bully	Elemental
252172	Danarii Bellowveil	Humanoid
252206	Patrick Ginnis	Humanoid
252207	Sally	Humanoid
252319	Cirrusfly Hive	Not specified
252346	Hnaz Blunderflame	Humanoid
252355	Lily	Critter
252356	Roger	Critter
252357	Chicken	Critter
252359	Lotheluum Starbreeze	Humanoid
252360	Alley	Critter
252362	Toby	Critter
252363	Merry	Critter
252364	Pancakes	Critter
252373	Anathamaas Aetherwind	Humanoid
252374	Lalaa Lunarbreeze	Humanoid
252375	Neyaa Songspring	Humanoid
252376	Emerii Tallgust	Humanoid
252377	Seena Skybreaker	Humanoid
252378	Yorana Windyreed	Humanoid
252379	Eltheen Nightbreeze	Humanoid
252380	Othesia Evengale	Humanoid
252381	Orelnaa Evengale	Humanoid
252382	Sessaria Skystride	Humanoid
252383	Valennia Stormfist	Humanoid
252384	Railei Rumblebreeze	Humanoid
252385	Sazzbakk	Demon
252387	Whislee Wondergust	Humanoid
252388	Halavuul Cragwind	Humanoid
252389	Quel'ana Quickgale	Humanoid
252390	Antelariaa Cloudgaze	Humanoid
252391	Haalee Windstalker	Humanoid
252392	Orsaan Dalewind	Humanoid
252408	Uugorol	Demon
252409	Myrkiss	Demon
252417	As The Crow Flies	Humanoid
252424	Tara	Critter
252425	Buddy	Critter
252428	Munchies	Critter
252429	Prairie Dog	Critter
252432	Sprout	Critter
252435	Nori	Critter
252437	Momo	Critter
252438	Mister Tibbs	Critter
252439	Beepo	Critter
252440	Niko	Critter
252448	Alvarion Windfield	Humanoid
252449	Iallion Featherfall	Humanoid
252457	Mazzogore	Demon
252464	Aleister	Critter
252467	Miss Mojo	Critter
252468	Potato	Critter
252469	Twiggy	Critter
252472	Turaal Trueblade	Humanoid
252473	Denaris Zephyrgaze	Humanoid
252475	Elaadrin Evengale	Humanoid
252476	Talaanis Shadowsong	Humanoid
252477	Peacekeeper Elite	Humanoid
252478	Xy'aaria Streamrunner	Humanoid
252479	Daeann Steelwind	Humanoid
252481	Wind Sprite	Elemental
252482	Malevolent Zephyr	Elemental
252489	Tiger	Critter
252492	Chloe	Critter
252501	Sunny	Critter
252502	Butterscotch	Critter
252503	Solus	Critter
252504	Pippin	Critter
252505	Syrah	Critter
252506	Honey	Critter
252530	Haido	Critter
252532	Princess Nana	Critter
252533	Kocha	Critter
252534	Arya	Critter
252535	Zara	Critter
252536	Lulu	Critter
252537	Misifus	Critter
252542	Survivor Village Guard	Humanoid
252588	Zeez	Elemental
252592	Lake Crawler	Beast
252593	Arcane Manifestation	Elemental
252594	Wimdy the Wagon Driver	Elemental
252629	Boulder	Not specified
252630	Boulder	Not specified
252632	Tenn Fairweather	Humanoid
252643	Test Ghost [Conditional]	Undead
252655	Boulder	Not specified
252664	Al'Aketh Stormchaser	Humanoid
252665	Al'Aketh Footsoldier	Humanoid
252666	Commander Belguilos	Humanoid
252691	Adarien	Undead
252695	Pylon Protector	Elemental
252696	Shard Guard	Elemental
252703	Shen'dralar Pylon	Not specified
252711	Decrepit Pylon Protector	Elemental
252754	Vincent	Humanoid
252758	Al'Akir the Windlord	Humanoid
252762	Al'Aketh Guardian	Humanoid
252763	Al'Aketh Spiritcaller	Humanoid
252764	Al'Aketh Skypriest	Humanoid
252765	Al'Aketh Blademaster	Humanoid
252767	Al'Aketh Honor Guard	Humanoid
252800	Aamelia Windfield	Humanoid
252802	Hungry Bandit	Humanoid
252806	Territorial Fox	Beast
252813	Prideclaw Raptor	Beast
252820	Bandit Highwayman	Humanoid
252863	Ferauu the Bludgeon	Humanoid
252864	Rustleaf Fox	Beast
252865	Skyborne Test	Humanoid
252869	Remi	Beast
252875	Bandit Henchman	Humanoid
252878	Vivien Hathrow	Humanoid
252957	High Priestess Lorthuna	Humanoid
253002	Fillion Flamebreeze	Humanoid
253004	Iaadaria Bitterwind	Humanoid
253066	Umarak	Humanoid
253092	Alba Fairmoon	Humanoid
253096	Halea	Humanoid
253097	Mirda	Humanoid
253136	Orgrul	Humanoid
253139	Gorhak	Humanoid
253140	Molkar	Humanoid
253153	(DNT) Invisible Stalker	Not specified
253163	Grolkar	Humanoid
253166	Talra	Humanoid
253177	Nerlokh	Humanoid
253195	Al'Aketh Preacher	Humanoid
253201	Titanosaur	Beast
253204	Dondallion Whisperwind	Humanoid
253214	Ravasaur Hunter	Beast
253215	Ravasaur Matriarch	Beast
253226	DNT	Totem
253272	Magram Necromancer	Humanoid
253274	Magram Necrokhan	Humanoid
253275	Outcast Necrokhan	Humanoid
253276	Test Boss 3	Humanoid
253277	Griswold	Humanoid
253279	Alba Fairmoon	Humanoid
253280	Jasper Fel	Humanoid
253281	Fillion Flamebreeze	Humanoid
253282	Shriekling Fledgling	Beast
253283	Shriekling Matriarch	Beast
253284	Fillion Flamebreeze	Humanoid
253285	Fillion Flamebreeze	Humanoid
253286	Standing Stone Vortex	Elemental
253306	Index Esoteria	Humanoid
253310	Windshaper Shaman	Humanoid
253318	Brother Aesiil	Humanoid
253335	Marny Welbrade	Humanoid
253336	Gale Hardt	Humanoid
253347	(DNT) Invisible Stalker	Not specified
253351	[DNT] Invisible Stalker	Not specified
253353	[DNT] Invisible Stalker	Not specified
253357	Tower Watchman	Humanoid
253360	Nascent Undead Ravager	Undead
253370	[DNT] Kill Credit: Place Explosives	Not specified
253372	Dead Cultist	Humanoid
253394	Corpsefeeder	Beast
253395	Ozwin Ironsprocket	Humanoid
253431	Gelkis Captive	Humanoid
253446	Haggard Bones	Undead
253471	Mordent Evenshade	Humanoid
253474	Peacekeeper	Humanoid
253479	Nyliaris	Undead
253511	Al'Aketh Pillager	Humanoid
253524	Bristleback Nomad	Humanoid
253525	Bristleback Thornweaver	Humanoid
253526	Bristleback Skullcrusher	Humanoid
253527	Kog'thug the Brave	Humanoid
253529	Bristleback Snortsnout	Beast
253533	Frightened Bristleback Child	Humanoid
253535	Chicken Jockey	Undead
253574	Al'Akir the Windlord	Humanoid
253576	Hyusaa Quickbreeze	Humanoid
253590	Valennia Stormfist	Humanoid
253622	Commander Haalien	Humanoid
253623	[DNT] Kill Credit: Speak with Mordent Evenshade	Not specified
253642	Jorvhan Vail	Humanoid
253664	Centaur	Humanoid
253713	Mulara	Humanoid
253754	[DNT] Kill Credit: Dispel the Accursed Skull	Not specified
253781	Peacekeeper	Humanoid
253782	Al'Aketh Attacker	Humanoid
253787	Al'Aketh Attacker	Humanoid
253812	Elaadrin Evengale	Humanoid
253813	Ayessa Dawnsinger	Humanoid
253844	Valennia Stormfist	Humanoid
253847	Elaadrin Evengale	Humanoid
253849	Ayessa Dawnsinger	Humanoid
253851	Hagiak	Humanoid
253852	Bristleback Quilboar	Humanoid
253860	Stick Stalker	Not specified
253871	Hyjal Druid	Humanoid
253945	Burning Bunny	Not specified
253957	Muln Earthfury	Humanoid
253958	Archmage Ansirem Runeweaver	Humanoid
253973	[DNT] Kill Credit: Eastern Large Tent Burned	Not specified
253975	[DNT] Kill Credit: Small Tents Burned	Not specified
253977	[DNT] Kill Credit: Western Large Tent Burned	Not specified
253986	Burning Bunny	Not specified
253987	Burning Bunny	Not specified
254003	Credit	Beast
254040	Rokren	Humanoid
254056	Mr. Barber	Undead
254078	Tom "Half-fish" Wilson	Humanoid
254081	Naeluna Swiftmend	Humanoid
254082	Aarnor Galestrike	Humanoid
254083	Cow	Critter
254084	Elayaa Easewind	Humanoid
254085	Deckard	Humanoid
254086	Shenaan Spellwind	Humanoid
254087	Miriaan Mistblade	Humanoid
254088	Corsan Earthrazer	Humanoid
254089	Coriella Calmbreeze	Humanoid
254100	Zephras Citizen	Humanoid
254108	Stalker	Humanoid
254128	Wardrobe	Not specified
254131	Skylord Omnuron	Humanoid
254149	Sirocca "Swimmers" Starfeather	Humanoid
254151	Vayn Moongaze	Humanoid
254152	Nightclaw Druid	Humanoid
254283	Outcast Scout	Humanoid
254284	Outcast Marauder	Humanoid
254287	Peacekeeper Elite	Humanoid
254294	High Order Mage	Humanoid
254296	Windshaper Shaman	Humanoid
254344	Endaria Mistgaze	Humanoid
254345	Syriel Nightrain	Humanoid
254349	Vailee Highwind	Humanoid
254357	Khan Jehn	Humanoid
254358	Veena Vericloud	Humanoid
254360	Belandiel Farflight	Humanoid
254362	[DNT] Kill Credit: Khan Jehn Resurrected	Not specified
254411	Quel'dora Quickgale	Humanoid
254444	Stalker	Humanoid
254490	Desolace Bone Worm	Beast
254501	Tree Branch	Not specified
254508	Personal Survival Pack	Humanoid
254529	Trilliax <3<3	Not specified
254530	Trilliax <3<3	Mechanical
254560	Twilight Shadowmancer	Humanoid
254561	Elimara	Undead
254563	Stonetusk Boar	Beast
254566	Rowdy Rose	Elemental
254567	Terrible Tulip	Elemental
254572	Malevolent Marigold	Elemental
254578	Mithera	Undead
254588	Windsong Crawler	Beast
254589	Vulgara the Insatiable	Beast
254596	Al'Aketh Healer	Humanoid
254607	Peacekeeper Scout	Humanoid
254613	Bristleback Looter	Humanoid
254614	Outcast Centaur	Humanoid
254626	Al'Aketh Assassin	Humanoid
254644	Personal Survival Pack	Humanoid
254656	Magister Kirandis	Undead
254674	Woodwyrd	Undead
254695	Repair Bot	Mechanical
254717	Vindael	Undead
254762	Ball and Chain	Not specified
254770	Pelluk	Humanoid
254775	Karana	Humanoid
254777	Personal Survival Pack	Not specified
254782	Invisible Stalker	Not specified
254797	Lost One	Humanoid
254825	Gelkis Captive	Humanoid
254826	Tattered Parachute	Not specified
254856	Angry Tome	Elemental
254915	Thisalee Crow	Humanoid
254930	[DNT] Kill Credit: Mulara spoken with	Not specified
254987	Horde Adventurer	Humanoid
255002	Ryff	Beast
255003	Gimashi	Humanoid
255009	Veteran of the Third War	Undead
255013	DNT KILL CREDIT	Humanoid
255035	Archmage Pentarus	Humanoid
255038	Veteran of the Third War	Undead
255065	Risen Terror	Undead
255066	Fallen Mage	Undead
255068	Mindless Horror	Undead
255069	Fallen Warrior	Undead
255070	Skeletal Warder	Undead
255071	Sewer Fiend	Undead
255072	Dark Caster	Undead
255109	Flesh Golem	Undead
255113	Tobin Wheeldon	Humanoid
255115	Jaston Valarias	Humanoid
255151	Rhylin Stonethorn	Humanoid
255159	Stalker	Not specified
255165	Brown Horse	Beast
255166	Pinto	Beast
255174	Blind Screecher	Beast
255183	Jezerelle the Swaying	Demon
255191	Veteran of the Third War	Undead
255201	Eddard Heartweaver	Undead
255207	Prowler	Beast
255238	Magram Outrunner	Humanoid
255242	Elsa	Undead
255246	Spectral Gryphon	Beast
255250	Spectral Horse	Undead
255266	Spectral Cat	Undead
255272	Tobin Wheeldon	Humanoid
255273	Jaston Valarias	Humanoid
255274	Spectral Citizen	Undead
255275	Spectral Citizen	Undead
255277	Spectral Citizen	Undead
255279	Spectral Citizen	Undead
255281	Spectral Citizen	Undead
255303	Stalker	Not specified
255305	Veteran of the Third War	Undead
255307	Spectral Farmer	Humanoid
255308	Spectral Farmer	Humanoid
255314	Jess Sunfall	Humanoid
255315	Rose Irons	Humanoid
255316	Falsted Krighton	Humanoid
255317	Jacob Irons	Humanoid
255318	Brother Mason	Humanoid
255321	Borden	Humanoid
255335	Emma	Humanoid
255336	Melisa	Humanoid
255337	Christopher Nelson	Humanoid
255338	Brim Farkeep	Humanoid
255339	Timothey Jorgen	Humanoid
255340	Podrick	Humanoid
255341	Crowley Russell	Humanoid
255342	Wilhelm Delmar	Humanoid
255343	Mikayla Marley	Humanoid
255344	Yenne Aryel	Humanoid
255345	Mort Anvel	Humanoid
255346	Lordaeron Guard	Humanoid
255373	Strashaz Enchantress	Humanoid
255385	Liranne	Undead
255396	Spectral Citizen	Humanoid
255398	Tom Gin	Humanoid
255399	Jef McKinley	Humanoid
255400	Lindin B	Humanoid
255403	Merle Septim	Humanoid
255404	Sashia Nella	Humanoid
255424	Rift	Not specified
255425	Outland Imp	Demon
255426	Outland Hound	Demon
255428	Draenei Refugee	Humanoid
255429	Outland Infernal	Demon
255435	Invisible Stalker	Not specified
255445	Invisible Stalker	Not specified
255467	Dahlia	Critter
255486	Historian Biraxas	Undead
255523	Collector of Suffering	Beast
255534	"Badwind" Bennic	Humanoid
255536	Faladiel	Humanoid
255538	Constable Aonda	Humanoid
255560	Magram Guardian	Humanoid
255561	Gelkis Guardian	Humanoid
255587	Bothered Bone Worm	Beast
255597	Father Tuttle	Humanoid
255638	[DNT] Kill Credit: Woodwyrd Extinguished	Not specified
255669	Virulent Blood of Agamaggan	Not specified
255678	Quolga the Wise	Humanoid
255679	Corswyn Aseril	Humanoid
255683	Shalla'kal	Beast
255685	Solstice	Beast
255691	Spectral Frostwyrm	Undead
255693	Kala'th	Critter
255697	Shen'dralar Scholar	Undead
255699	Lordaeron Captain	Undead
255701	Maralus	Undead
255702	Blazeroar	Dragonkin
255703	Naria	Undead
255704	Arondel	Undead
255705	Kerelle	Undead
255721	Jarael	Undead
255724	Melanori	Undead
255759	Shen'dralas Protector	Undead
255769	Redridge Brute	Humanoid
255770	Redridge Trapper	Humanoid
255771	Whisperfur	Beast
255772	Redridge Trapper	Humanoid
255773	Brie	Beast
255774	Redridge Scout	Humanoid
255775	Butterfly	Beast
255777	Credit	Beast
255829	Clugfist	Humanoid
255830	Malevolent Storm	Elemental
255831	Mangled Corpse	Humanoid
255833	Rohash	Elemental
255849	Bolder'ok Magus	Humanoid
255850	Bolder'ok Brute	Humanoid
255851	Mature Paletusk	Beast
255853	Urs'endris	Beast
255864	Seer Onku	Humanoid
255867	Draenei Vision	Humanoid
255877	Hunter Moore	Humanoid
255887	Slydris	Beast
255890	Powderfuse Bruiser	Humanoid
255891	Grungle	Humanoid
255892	Bonegnaw	Humanoid
255894	Innkeeper Zizplink	Humanoid
255895	Grizzek	Humanoid
255897	Friz Frazzlespark	Humanoid
255898	Murloc Oracle	Humanoid
255899	Murloc Tideskimmer	Humanoid
255900	Murloc Raider	Humanoid
255901	Sand Crawler	Beast
255903	Murloc Hunter	Humanoid
255904	Murloc Tidebringer	Humanoid
255906	Snargl	Humanoid
255940	Donaal Downbreeze	Humanoid
255951	Gnome Engineer	Humanoid
255952	Therminston Copperblast	Humanoid
255964	Fallen Necromancer	Undead
255979	Thendal Grove Ranger	Humanoid
255993	Grakna	Humanoid
255995	Strashaz Soldier	Humanoid
255996	Rog'mar Grunt	Humanoid
255997	Tidemistress Ca'zass	Humanoid
256028	The Lost One	Dragonkin
256035	Viktor the Vile	Undead
256040	Deep Widow	Beast
256076	Damaged Construct	Elemental
256083	Riaani Nightwind	Humanoid
256092	Shadowgale Shriekling	Beast
256097	Bjork	Undead
256102	Crest of Lordaeron	Not specified
256108	Shadowgale Shrieker	Beast
256121	Broken Construct Parts	Elemental
256222	Ketharas	Humanoid
256236	The Questioner	Humanoid
256247	Belathaan Brightwish	Humanoid
256249	High Priestess Lorthuna	Humanoid
256250	Living Storm	Elemental
256251	Living Storm	Elemental
256252	Whispering Winds	Not specified
256256	[DNT] Quest Kill Credit - Cured Tainted Hyjal Stag	Humanoid
256257	[DNT] Quest Kill Credit - Cured Tainted Hyjal Bear	Humanoid
256259	Kirin Tor Guard	Humanoid
256273	Sairuh Maryla	Humanoid
256275	Kaigy Maryla	Humanoid
256306	Arcanist Laurain	Humanoid
256309	Animated Hammer	Humanoid
256310	Invisible Bunny	Not specified
256317	Animated Broom	Humanoid
256337	Animated Tome	Elemental
256339	Animated Tome	Elemental
256340	Animated Tome	Elemental
256343	Animated Tome	Elemental
256346	Animated Tome	Elemental
256352	Animated Tome	Elemental
256359	Dalaran Wizard	Humanoid
256362	Dalaran Conjuror	Humanoid
256371	Theresa Wolf	Humanoid
256372	Windle Sparkshine	Humanoid
256383	Meadowsbrook Farmhand	Humanoid
256384	Gishah	Humanoid
256386	Dokimi	Humanoid
256388	Jornah	Humanoid
256389	Tamelyn Aldridge	Humanoid
256390	Marcy Baker	Humanoid
256391	Elaine Compton	Humanoid
256392	Pack Kodo	Beast
256393	Pack Mule	Beast
256398	Off-Duty Pack Kodo	Beast
256399	Off-Duty Pack Mule	Beast
256400	Okamache	Humanoid
256410	Reginald Holmsby	Humanoid
256418	Krom'rosh	Humanoid
256433	Woodworker	Humanoid
256434	Turner's Mill Lumberjack	Humanoid
256438	Halligan Turner	Humanoid
256442	Human Male	Not specified
256443	Human Female	Not specified
256444	Dwarf Male	Not specified
256445	Dwarf Female	Not specified
256446	Night Elf Male	Not specified
256448	Night Elf Female	Not specified
256449	Gnome Male	Not specified
256450	Gnome Female	Not specified
256451	Skyborne Male	Not specified
256452	Skyborne Female	Not specified
256453	Orc Male	Not specified
256454	Orc Female	Not specified
256455	Undead Male	Not specified
256456	Undead Female	Not specified
256457	Tauren Male	Not specified
256458	Tauren Female	Not specified
256459	Troll Male	Not specified
256460	Troll Female	Not specified
256462	Goblin Male	Not specified
256463	Goblin Female	Not specified
256464	Prototype Recalibrator	Not specified
256492	Fernfeather	Beast
256507	Belann Windwood	Humanoid
256514	Contemplative Bandit	Humanoid
256518	Raylann	Beast
256529	Grythden Thurdril <PH>	Humanoid
256570	Crate of Alchemy Goods	Not specified
256571	Crate of Blacksmithing Goods	Not specified
256573	Crate of Enchanting Supplies	Not specified
256575	Basket of Textile Supplies	Not specified
256617	Duke Anvillaxx	Elemental
256618	Windshaper Shaman	Humanoid
256619	High Order Mage	Humanoid
256620	Muln Earthfury	Humanoid
256621	Archmage Ansirem Runeweaver	Humanoid
256626	Fennar Mossmane	Humanoid
256627	Elder Mistpaw	Humanoid
256628	Thalruk Thickfur	Humanoid
256629	Dala Fairmaw	Humanoid
256634	DNT	Humanoid
256635	Peacekeeper	Humanoid
256646	Osi Mistpaw	Humanoid
256650	Elder Pinespeaker	Humanoid
256655	Gorg	Humanoid
256657	Kreza Darkthorn	Humanoid
256658	Gur'dok	Humanoid
256660	Thobon Sapclaw	Humanoid
256672	Kurvelk Shadowhoof	Humanoid
256673	Grik	Humanoid
256675	Innkeeper Toka	Humanoid
256678	Tainted Vilethorn	Elemental
256710	Tran'gul	Humanoid
256714	Burrow Beetle	Not specified
256728	Na'zok	Humanoid
256729	Nina Surefire	Humanoid
256730	Stondry Darkhammer	Humanoid
256731	Kalsey Sanden	Humanoid
256732	Alynsia	Humanoid
256733	Fritz Fizzle	Humanoid
256734	Daniel Stitchsong	Humanoid
256735	Mivin Shadowweave	Humanoid
256736	Huey Sunnydale	Humanoid
256738	Basket of Alchemy Goods	Not specified
256739	Crate of Blacksmithing Goods	Not specified
256740	Crate of Enchanting Supplies	Not specified
256741	Basket of Textile Supplies	Not specified
256742	Dianne Softstep	Humanoid
256749	Rog'mar Trainee	Humanoid
256795	Twilight Fanatic	Humanoid
256797	Twilight Corrupter	Humanoid
256798	Twilight Neophyte	Humanoid
256799	Twilight Champion	Humanoid
256800	Twilight Enforcer	Humanoid
256801	Murloc Warrior	Humanoid
256807	Shore Crawler	Beast
256809	Predatory Hyjal Stag	Beast
256830	Bannerwing Survivor	Beast
256831	Apprentice Claire	Humanoid
256840	Lieutenant Prenish	Humanoid
256881	Overlord Kilgar	Humanoid
256891	Executioner Morg	Humanoid
256892	Kargra the Blind	Humanoid
256899	Chogg'Zac	Humanoid
256904	Farholde Scout	Humanoid
256930	Captured Bandit	Humanoid
256935	Malduko Cloudcrush	Humanoid
256952	Twilight Raider	Humanoid
256966	Skypriest Aanders	Humanoid
256978	Brerufa	Humanoid
256996	Al'Aketh Warrior	Humanoid
256997	Invisible Bunny	Not specified
257001	Old Rot-Chum	Humanoid
257003	Ishlee Breezewhisper	Humanoid
257004	Eaysaa Brightgust	Humanoid
257005	Valiena Swiftgale	Humanoid
257006	Nyalah Brightfire	Humanoid
257007	Melasa Fairmend	Humanoid
257008	Baelann Swiftcurrent	Humanoid
257016	Katerina the Cleaner	Humanoid
257017	Twilight Worg	Beast
257018	Naleeia Tattermend	Humanoid
257019	Nyassa Swiftdraught	Humanoid
257020	Nasalanna Windsinger	Humanoid
257021	Halassa Fernbreeze	Humanoid
257022	Messana Crestwind	Humanoid
257024	Mendalass Tattermend	Humanoid
257034	Mad Marrius	Humanoid
257036	Baelann Favorbreeze	Humanoid
257037	Zelena Favorbreeze	Humanoid
257055	Clobrok	Humanoid
257056	Buzzbeak	Beast
257057	Glop	Humanoid
257058	Gobam	Humanoid
257059	Chub'chob	Humanoid
257062	Jezap Jinglesprocket	Humanoid
257065	Missionary Jasaan	Humanoid
257066	Skyhopper	Dragonkin
257074	Skeletal Necromancer	Undead
257075	Skeletal Necromancer	Undead
257076	Fleshflayer Ravener	Undead
257077	Forgotten Soldier	Undead
257079	Cavalry Scout Alturin	Humanoid
257080	Cavalry Guard	Humanoid
257087	Gretchen Mayberry	Humanoid
257099	Cirrusfly Hive	Not specified
257100	Cirrusfly Drone	Beast
257142	Reuse Me	Humanoid
257166	Giant Chicken	Critter
257196	Zaal Stormshield	Humanoid
257250	Marshal Ryan	Humanoid
257274	DNT	Humanoid
257281	Sos'mol	Humanoid
257282	Alan Sneeks	Humanoid
257292	Brakkit	Humanoid
257294	Lizi Pinchwhistle	Humanoid
257296	Muggol Breezebeard	Humanoid
257300	Julia Mallard	Humanoid
257304	Alyce	Humanoid
257315	Ash'alari	Humanoid
257316	Cowardly Peon	Humanoid
257317	Grembly	Humanoid
257322	Murache	Humanoid
257327	Brother Aandril	Humanoid
257328	Brother Anaan	Humanoid
257421	Tephri Thriceforged	Humanoid
257422	Railee Thriceforged	Humanoid
257425	Ziv'al	Demon
257429	Furious Shadowforge Digger	Humanoid
257437	Garyanne Fleezlebop	Humanoid
257446	Teo Hammerstorm	Humanoid
257450	Rog'mar Scout	Humanoid
257480	Traveler's Sign	Totem
257490	[DNT] Kill Credit: Stegodon	Not specified
257521	High Order Apprentice	Humanoid
257532	Windshaper Novice Seer	Humanoid
257533	Leyline KC	Humanoid
257548	Al'Aketh Turncoat	Humanoid
257551	Valreaa Valewind	Humanoid
257554	Halaan Hawk-Eye	Humanoid
257558	Demar Brant	Humanoid
257591	Ashe Amberhall	Humanoid
257595	Barracks Master Harlan	Humanoid
257597	Bruegs Kindleborn	Humanoid
257615	Crazed Darkhound	Demon
257640	Eknip	Demon
257641	Hemet Nesingwary Jr.	Humanoid
257642	Thor'mok	Humanoid
257648	Tanis Alderwood	Humanoid
257655	Deathguard Billmuth	Humanoid
257663	Deathguard Falgan	Humanoid
257673	Ugkragg	Humanoid
257699	Steed	Critter
257743	Hastings	Undead
257750	Calliard	Undead
257753	Curious Crow	Beast
257754	Spectral Charger	Undead
257808	Braldir Ashmantle	Humanoid
257841	Cap'n Placeholder	Humanoid
257861	Admiral Lamora	Humanoid
257862	Earthen Ring Shaman	Humanoid
257866	Kirin Tor Mage	Humanoid
257885	Krol'dok Centurion	Humanoid
257888	Krol'dok Shaman	Humanoid
257900	Redridge Prisoner	Humanoid
257901	Eastsea Buccaneer	Humanoid
257910	Eastsea Musketeer	Humanoid
257915	Eastsea Raider	Humanoid
257916	Eastsea Bombardier	Humanoid
257923	Wisp	Not specified
257926	Farholde Scout Trainee	Humanoid
257944	Elegael Thornpaw	Humanoid
257964	Injured Druid	Humanoid
257965	Bealor'eth Skyfurry	Humanoid
258023	Sergeant Riftan	Humanoid
258031	Neza Bloodsnout	Humanoid
258032	Twilight Forgemaster	Humanoid
258038	Shadowhide Bully	Humanoid
258040	Shadowhide Curseweaver	Humanoid
258042	Twilight Grunt	Humanoid
258043	Norric Lochthane	Humanoid
258048	Jom-jom	Humanoid
258049	Al'Aketh Turncoat	Humanoid
258088	Irna Kindlevein	Humanoid
258098	Eldrun Stormbreaker	Humanoid
258100	Twilight Warlock	Humanoid
258102	Twilight Outrider	Humanoid
258104	Twilight Lieutenant	Humanoid
258113	Ingrid Dunwald	Humanoid
258130	Jorel Windsinger	Humanoid
258133	Naanel Shadowfoot	Humanoid
258134	Naaleos Leafwhisper	Humanoid
258135	Falleeah Gustrunner	Humanoid
258136	Hyneena Fiercefang	Humanoid
258137	Telenos Leafwhisper	Humanoid
258138	Nayeela Snarlfang	Humanoid
258139	Frothrik Saegrund	Humanoid
258203	Hervdana Saegrund	Humanoid
258239	Maelgwyn Shadowtale	Humanoid
258253	Kaena Swiftpaw	Humanoid
258260	Thylonell Bitterwind	Humanoid
258267	Mithraless Sterngale	Humanoid
258272	Maeleneth Barrowbrother	Humanoid
258275	Neyasteel Mossmender	Humanoid
258277	Bryaes Galechaser	Humanoid
258279	Beyaa Gustbellow	Humanoid
258282	Maeyeen Brightfeather	Humanoid
258284	Holaan Glenprancer	Humanoid
258288	Mithraless Sterngale	Humanoid
258289	Baeo Sharpstrike	Humanoid
258294	Eelitha Fernstep	Humanoid
258295	Arnorea Shadowfoot	Humanoid
258302	Sita Tivashal	Humanoid
258303	Kyridel Truline	Humanoid
258306	Granny Finespindle	Humanoid
258316	Farholde Scout	Humanoid
258317	Benjy Wheeler	Humanoid
258326	Peacekeeper Elite	Humanoid
258331	Young Paletusk	Beast
258335	Arondis	Humanoid
258339	Kelly Tanner	Humanoid
258349	Kora	Humanoid
258352	Ola	Humanoid
258371	Thena Moore	Humanoid
258380	Caitir Flinthew	Humanoid
258403	Jasmine Van Brunt	Humanoid
258415	Angela Ward	Humanoid
258443	Ur'endra	Beast
258445	Sadie Bizniz	Humanoid
258451	Derek Spark	Humanoid
258452	Aldo Bizniz	Humanoid
258453	Sofia Bizniz	Humanoid
258454	Danny Bizniz	Humanoid
258455	Jazz Bizniz	Humanoid
258456	Donna Bizniz	Humanoid
258457	Darryl Spark	Humanoid
258458	Slain Fledgling	Beast
258459	Trey Spark	Humanoid
258460	Tina Spark	Humanoid
258461	Dora Spark	Humanoid
258462	Zixi Spark	Humanoid
258463	Darah	Humanoid
258464	Bettana	Humanoid
258465	Hana Stonehoof	Humanoid
258466	Boramu	Humanoid
258491	Kronk	Humanoid
258522	Sootfur	Beast
258546	Heidi Deepforge	Humanoid
258548	Ellie Stonebrow	Humanoid
258553	Peacebloom	Not specified
258568	Antonio Bolero	Humanoid
258570	Da'grosh	Humanoid
258571	Therbor Deepforge	Humanoid
258572	Dani'ill	Humanoid
258573	Mudfin Oracle	Humanoid
258574	Mudfin Warrior	Humanoid
258576	Dolgan Steelhand	Humanoid
258588	Jumbo Crawfish	Humanoid
258595	Snufflesnout	Humanoid
258617	Snort	Beast
258626	Mog'thar	Humanoid
258652	Twilight Thrall	Demon
258657	"Lucky" Lazzo Shortshot	Humanoid
258661	Minor Manifestation of Water	Elemental
258686	Farholde Lookout	Humanoid
258687	Krol'dok Brute	Humanoid
258697	Farmer Elbrim	Humanoid
258785	High Priestess Mims	Humanoid
258792	Risen Sentry	Undead
258794	Drowned Hexxer	Undead
258797	Champion of the Deep	Undead
258799	Brinescale Explorer	Humanoid
258804	Brinescale Sorceress	Humanoid
258818	Chasm Crawler	Beast
258849	Saltscale Muckdweller	Humanoid
258873	Vendor	Elemental
258878	Auctioneer Quickcoin	Humanoid
258879	Steamwheedle Courier	Humanoid
258880	Uninspected Shipment	Not specified
258897	Makrura Snapper	Beast
258905	Zul'Alai	Undead
258906	[DNT] Kill Credit: Loose Soil	Not specified
258908	Noruu	Humanoid
258912	Elaren Stargrove	Humanoid
258921	Volunteer Lumberjack	Humanoid
258922	Hungry Crocolisk	Beast
258924	Var'Taka	Humanoid
258930	Isaac Chan	Humanoid
258934	Reason	Beast
258935	Curly	Humanoid
258963	Hurley	Humanoid
258964	Nar'gurk	Humanoid
258966	Slavecrusher Grox	Humanoid
258968	Overlord Mugg	Humanoid
258972	Twilight Commander Zarmok	Humanoid
258973	[DNT] Kill Credit: Slumbering Druid Communed with	Not specified
258976	Slumbering Druid	Not specified
259003	Terry Lawrence	Humanoid
259004	Wind Spirit (Ghost Visual Only)	Critter
259005	Gustjumper	Critter
259006	Musical Gustjumper	Critter
259011	Ban'aethal Refugee	Humanoid
259012	Ealaane Nimbuswalker	Humanoid
259013	Resaan Nimbuswalker	Humanoid
259021	Zavirax	Demon
259023	Veyric Thunderhame	Humanoid
259034	[DNT] Kill Credit: Bough cleansed	Not specified
259046	Freshwater Crocolisk	Beast
259049	Robbie Holmsby	Humanoid
259050	Eleanor Holmsby	Humanoid
259051	Watcher Fredericks	Humanoid
259052	Rog'mar Poacher	Humanoid
259054	Wildplains Patriarch	Beast
259055	Wildplains Huntress	Beast
259056	Komuk	Humanoid
259057	Dunston Willis	Humanoid
259058	Windshaper Shaman	Humanoid
259060	High Order Mage	Humanoid
259084	Denaaris Stargale	Humanoid
259093	Hallin	Humanoid
259094	Riding Gryphon	Beast
259096	Cenarion Warden	Humanoid
259102	Gurgthock	Humanoid
259118	Muln Earthfury	Humanoid
259119	Alaana Stormwalker	Humanoid
259158	Fuzzle	Humanoid
259175	Docile Galestrider	Critter
259177	Gom'rok	Humanoid
259178	Nimblarg	Humanoid
259179	Redridge Thug	Humanoid
259189	Riding Horse (Warhorse)	Beast
259190	Ephram Barbaro	Humanoid
259198	Silverleaf	Not specified
259199	Earthroot	Not specified
259200	Mageroyal	Not specified
259201	Briarthorn	Not specified
259202	Bruiseweed	Not specified
259204	UNUSED	Humanoid
259206	Wild Steelbloom	Not specified
259207	Kingsblood	Not specified
259208	Grave Moss	Not specified
259209	Copper Vein	Not specified
259210	Tin Vein	Not specified
259211	Iron Deposit	Not specified
259219	Herb Garden	Not specified
259224	Rock Garden	Not specified
259232	Slumbering Druid	Not specified
259233	Slumbering Druid	Not specified
259234	Slumbering Druid	Not specified
259235	Slumbering Druid	Not specified
259236	Slumbering Druid	Not specified
259250	Alphonse Dumas	Humanoid
259251	Emerald Dreamer	Not specified
259254	Lost Horse	Beast
259256	Tunk	Humanoid
259258	Converted Farmer	Humanoid
259263	Coyote Prowler	Beast
259266	Fiendish Imp	Demon
259267	Plains Coyote	Beast
259269	High Plains Buzzard	Beast
259281	War Handler Ashka	Humanoid
259283	Snarlfang	Beast
259285	Terrorhowl	Beast
259287	Melanie Sable	Humanoid
259288	Hyjal Dryad	Humanoid
259352	Watcher Cornelius	Humanoid
259353	Cedric Dalton	Humanoid
259358	Treant	Elemental
259363	Sapling	Totem
259377	Injured Deathguard	Humanoid
259385	Tel'daeor the Stormspeaker	Humanoid
259388	Mystmane	Beast
259390	Farholde Laborer	Humanoid
259394	Snapbeak the Quick	Beast
259398	Galemender Delanea	Humanoid
259430	Thief	Beast
259431	Rudolph Gelhardt	Humanoid
259433	Tarnished Zealot	Humanoid
259434	Tarnished Drudge	Humanoid
259463	Fiendish Imp	Demon
259585	Master Mycologist Shurome	Humanoid
259595	Hacktooth	Humanoid
259600	Fala Featherdark	Humanoid
259611	Deathguard Baldren	Humanoid
259616	DNT KC 02	Humanoid
259620	Lumina Windsinger	Humanoid
259642	Invisible Stalker	Not specified
259649	Ulric Frostveil	Humanoid
259695	Renalard	Beast
259758	Gul'gash	Giant
259766	Mika Darby	Humanoid
259776	Emerald Dreamer	Not specified
259782	Trip Vine	Elemental
259801	Mosh'gra	Humanoid
259818	Ivory Galestrider	Beast
259842	Musical Gustjumper	Non-combat Pet
259843	Musical Gustjumper	Critter
259852	Nightmare Fiend	Not specified
259857	Farholde Sentry	Humanoid
259859	Wheatley	Humanoid
259860	Martha Wellsworth	Humanoid
259861	Paige Armstrong	Humanoid
259863	Cassandra Wheeler	Humanoid
259868	Shurome's Specimen	Elemental
259869	Mushroom	Elemental
259874	Deadwood Warden	Humanoid
259875	Chieftain Deeproar	Humanoid
259876	Deadwood Death Mystic	Humanoid
259887	[DNT] Kill Credit: Mycelium network calibrated	Not specified
259897	Old Fire-Eye	Humanoid
259900	Hadurk Mendelsen	Humanoid
259901	Igthar Forgefury	Humanoid
259908	Naia Moonsong	Humanoid
259909	Or'kug	Humanoid
259944	Jereman	Beast
259957	Dummy	Mechanical
259961	Wharfmaster Whizzbuzz	Humanoid
259962	Fimbo Greasemitz	Humanoid
259966	Ott	Humanoid
259979	Saltseer Murderer	Humanoid
259981	Saltseer Cultist	Humanoid
259983	Rinkle	Humanoid
259987	Saltseer Manhunter	Humanoid
259988	Gorgegut	Humanoid
260017	Greenhouse	Not specified
260018	Greenhouse	Not specified
260019	Greenhouse	Not specified
260020	Greenhouse	Not specified
260021	Greenhouse	Not specified
260023	Farholde Ambusher	Humanoid
260026	Scout Bolain	Humanoid
260042	Captain Dreadrise	Humanoid
260045	Sentry Woods	Humanoid
260046	Sentry Mayberry	Humanoid
260047	Sentry Albright	Humanoid
260048	Sentry Larsen	Humanoid
260049	Sentry Hartley	Humanoid
260050	Sentry Denning	Humanoid
260051	Sentry Fleming	Humanoid
260052	Sentry Gant	Humanoid
260053	Sentry Olgan	Humanoid
260054	Sentry Shaw	Humanoid
260055	Sentry Rigley	Humanoid
260056	Sentry Brennan	Humanoid
260057	Sentry Jacobs	Humanoid
260058	Sentry Keenan	Humanoid
260060	Sentry Price	Humanoid
260061	Lieutenant Maclan	Humanoid
260062	Lieutenant Shelby	Humanoid
260063	Hare	Critter
260066	Sentry Gellin	Humanoid
260067	Sentry Kalis	Humanoid
260068	Sentry Drevan	Humanoid
260070	Bertrand Ironbrow	Humanoid
260075	Sentry Nolan	Humanoid
260078	Greenhouse	Not specified
260079	Sentry Wolthrup	Humanoid
260080	Ember Bladewhisper	Humanoid
260091	Explosive Charge	Totem
260093	Garen Largo	Humanoid
260096	Brinescale Priestess	Humanoid
260101	Paladin Trainee	Humanoid
260102	Bandarion Keep Paladin	Humanoid
260105	Seed Hybridizer	Not specified
260107	Illusion	Not specified
260114	Azka Bloodsnout	Humanoid
260117	Liferoot	Not specified
260119	Fadeleaf	Not specified
260120	Khadgar's Whisker	Not specified
260121	Wintersbite	Not specified
260122	Stranglekelp	Not specified
260123	Firebloom	Not specified
260124	Purple Lotus	Not specified
260125	Goldthorn	Not specified
260126	Arthas' Tears	Not specified
260127	Sungrass	Not specified
260128	Blindweed	Not specified
260129	Ghost Mushroom	Not specified
260130	Gromsblood	Not specified
260131	Golden Sansam	Not specified
260132	Dreamfoil	Not specified
260133	Mountain Silversage	Not specified
260134	Icecap	Not specified
260135	Plaguebloom	Not specified
260138	Prisoner	Humanoid
260146	Sully McCleary	Humanoid
260148	Scourge Reanimator	Undead
260150	Abyssal Bubble	Not specified
260157	Elder Snow Leopard	Beast
260202	Deathless Marrow	Elemental
260205	Deathless Watcher	Undead
260211	Scoutmaster Vargas	Humanoid
260213	Deathless Guardian	Undead
260214	Deathless Sorcerer	Undead
260215	Scout Reynolds	Humanoid
260216	Scout Williamson	Humanoid
260218	Scout Reede	Humanoid
260225	Bloodsnout	Beast
260231	Argo Brinewhistle	Humanoid
260235	Trapclaw	Beast
260243	Min'loth the Serpent	Humanoid
260244	Monstrous Threshadon	Beast
260254	(DNT) Deluge Stalker	Humanoid
260271	Sully McCleary	Humanoid
260274	Min'loth the Serpent	Humanoid
260300	Campfire Marker	Not specified
260322	Saltspine	Beast
260325	Shadetooth	Beast
260326	Relic Guardian	Elemental
260343	Maka	Humanoid
260353	Saltseer Coroner	Humanoid
260354	(DNT) Saltseer Cultist Stalker	Humanoid
260359	Sadi	Humanoid
260373	Credit	Beast
260374	Credit	Beast
260383	Sergeant Ulka	Humanoid
260386	Commander Folkar	Humanoid
260390	Captain Bentcoin	Humanoid
260391	Captain Haynes	Humanoid
260396	Whispering Horror	Undead
260405	Wharfmaster Steamfizzle	Humanoid
260417	[DNT] Kill Credit: Ogre Miner	Not specified
260419	Slugjaw	Humanoid
260422	Ashen Acolyte	Humanoid
260425	Venture Co. Mercenary	Humanoid
260428	Shadowvale Lurcher	Undead
260429	Venture Co. Agent	Humanoid
260430	Shadowvale Mystic	Undead
260431	Shadowvale Lurcher	Undead
260432	Shadowvale Mystic	Undead
260438	Grot Pondskipper	Humanoid
260439	Subjugated Assistant	Humanoid
260440	Brashann Grimdark	Humanoid
260443	Dazka Shadowsleep	Humanoid
260444	Tyaeha Darkoath	Humanoid
260445	Wriggling Slime	Critter
260446	Invisible Bunny	Not specified
260450	Rattlebones	Undead
260466	Grubbub	Humanoid
260468	"Pyromancer" Braxton	Humanoid
260471	Thrash	Humanoid
260478	(DNT) Saltseer Pyromancer Stalker	Humanoid
260481	Om'kug	Humanoid
260487	Gritta Chumwater	Humanoid
260494	Farholde Sentry	Humanoid
260525	Tallow Sparksocket	Humanoid
260540	Jasper Geartoggle	Humanoid
260543	Mizzy	Humanoid
260558	Krix	Humanoid
260559	Gilliwigs	Humanoid
260560	Krikshank	Humanoid
260561	Dina Mite	Humanoid
260562	Melbin Powderfuse	Humanoid
260563	Mia Tanglewrench	Humanoid
260564	Rex Hardwire	Humanoid
260565	Kor'gar	Humanoid
260566	Fizzix Boomshot	Humanoid
260567	Tuppins Coppercheck	Humanoid
260568	Jazzle Cheapshot	Humanoid
260569	Shady Smuggler	Humanoid
260570	Stitch Pinwizzle	Humanoid
260580	Mini Uber Diablo	Non-combat Pet
260626	Bluebell	Humanoid
260628	Valennia Stormfist	Humanoid
260661	Suma Mossmane	Humanoid
260674	Ve'han Talongrasp	Humanoid
260731	Diseased Experiment	Beast
260796	Marsh Crocolisk	Beast
260797	Elder Crocolisk	Beast
260798	Young Crocolisk	Beast
260799	Young Riptooth	Beast
260800	Thicket Lurker	Beast
260801	Thicket Hunter	Beast
260802	Thicket Matriarch	Beast
260803	Highland Spider	Beast
260804	Highland Lurker	Beast
260807	Highland Creeper	Elemental
260808	Highland Horror	Elemental
260809	Highland Tortoise	Beast
260810	Highland Snapper	Beast
260818	Frezzlie Popwhiz	Humanoid
260822	Tainted Grovewalker	Elemental
260823	Overseer Myoleth	Humanoid
260825	Phoebe Highfeather	Humanoid
260826	Zarrat Wormwing	Humanoid
260857	Tazzik	Humanoid
260860	Sentry Childers	Humanoid
260861	Sentry Welgrin	Humanoid
260862	Sentry Egan	Humanoid
260863	Sentry Rivers	Humanoid
260864	Sentry Tillman	Humanoid
260865	Tainted Bramblepaw	Beast
260867	Ash-Tainted Branch-Horn	Beast
260873	Dudd Fizzlescroll	Humanoid
260901	Credit	Beast
260915	Credit	Beast
260931	Clubtoe	Humanoid
260968	Twilight Mauler	Humanoid
260969	Twilight Instigator	Humanoid
260973	Klunk	Humanoid
260975	Vile Moonwell Ooze	Not specified
260993	Crag'rog	Humanoid
260995	Ogre Miner	Humanoid
260996	Twilight Subjugator	Humanoid
261023	Bonzo "The Brain" Greasepit	Humanoid
261024	Invisible Stalker	Not specified
261025	Invisible Stalker	Not specified
261026	Ka'ya Speartusk	Humanoid
261027	Liu the Lookout	Humanoid
261028	Cadrya Balen	Humanoid
261029	Mercer Chapman	Humanoid
261030	Gothuc Blackhowl	Humanoid
261031	Scrapper Frazzi	Humanoid
261160	Zavirax	Demon
261207	Blipzy	Humanoid
261208	Twilight Brute	Humanoid
261221	Placeholder Skyborne Mount Trainer	Humanoid
261222	Placeholder Skyborne Mount Vendor	Humanoid
261280	Red Crystal	Totem
261286	Green Crystal	Totem
261287	Blue Crystal	Totem
261306	Faldrim Anvilmar	Undead
261311	Plunder	Elemental
261313	Naluk	Humanoid
261316	Magmatus	Elemental
261319	Durgen Dirgehammer	Humanoid
261330	Bik Zipzit	Humanoid
261345	Stalker	Not specified
261363	Ranthor the Severer	Humanoid
261365	Brimstone Bellman	Humanoid
261366	Walton	Humanoid
261367	Terry Longdrink	Humanoid
261368	Kul Tiras Marine	Humanoid
261371	Vrang Wildgore	Humanoid
261385	Dwarf Miner	Humanoid
261428	Horde Graveyard Teleporter	Not specified
261429	Alliance Graveyard Teleporter	Not specified
261455	Lelanai	Humanoid
261471	Shadowsilk Backrunner	Humanoid
261485	Theramore Guard	Humanoid
261497	Twilight Firecaller	Humanoid
261525	[DNT] Kill Credit:	Not specified
261529	Riding Striped Frostsaber	Beast
261530	Credit	Beast
261531	Gaznik Gearsnaps	Humanoid
261566	Noruu	Humanoid
261578	Riding Striped Nightsaber	Beast
261579	Riding Spotted Frostsaber	Beast
261593	Noruu	Humanoid
261603	Dwarf Excavator	Humanoid
261662	Old Ironfang	Beast
261680	Snowy Wolf Pup	Non-combat Pet
261689	Diseased Forest Walker	Elemental
261692	Dead Diseased Forest Walker	Elemental
261710	Twilight Brute	Humanoid
261711	Empowered Brute	Humanoid
261786	Ironhide Ravasaur	Beast
261791	Parrot	Critter
261809	Nanaya	Giant
261812	Thunderhoof	Beast
261813	Venomridge	Beast
261906	Ner'ran Bloodgrip	Humanoid
261914	Tainted Hyjal Owl	Beast
261928	Webbed Mudsnout Gnoll	Humanoid
261932	Gorgrash	Humanoid
261961	Hekshi	Humanoid
261974	Cinder	Beast
261992	Injured Soldier	Humanoid
261993	King Op	Beast
261998	Cenarion Hold Berserker	Humanoid
262006	Twilight Ritual Circle	Not specified
262016	Fallen Adventurer	Humanoid
262024	Kirala Fairgrass	Humanoid
262031	Sister Rowland	Humanoid
262033	Suspicious Adventurer	Undead
262036	Ruined Ballista	Critter
262037	Roosting Duskbat	Beast
262041	Bor'dorc	Humanoid
262044	Zelizax	Demon
262049	Spirit of the Stag	Beast
262065	Riding Wolf	Beast
262067	Twilight Peon	Humanoid
262072	The Ravenous	Elemental
262081	Bolt	Beast
262119	Corporal Adamore	Humanoid
262127	Direhorn Matriarch	Beast
262143	Scout Raroul	Humanoid
262169	Twilight Ritualist	Humanoid
262176	Stalker	Humanoid
262224	[DNT] Template Creature	Non-combat Pet
262284	Spek	Humanoid
262294	Durganon	Humanoid
262297	Snowtalon	Beast
262306	Mukomonji	Humanoid
262379	Bullets Bigblast	Humanoid
262383	Darkspear Shark	Beast
262388	Juo	Humanoid
262397	Brinescale Skirmisher	Humanoid
262399	Gelinda Coppergleam	Humanoid
262465	Daewyn Songblade	Humanoid
262469	Tuu'li	Humanoid
262471	Xaphod Bizznox	Humanoid
262472	Cinderscale Flamecaller	Dragonkin
262473	Cinderscale Whelp	Dragonkin
262477	Cinderscale Warrior	Dragonkin
262492	Rimblat Earthshatter	Humanoid
262502	Brix Xizzix	Humanoid
262504	Earthen Ring Shaman	Humanoid
262520	Pack Kodo	Beast
262523	Galestrider	Beast
262539	Forlorn Ghost	Not specified
262558	Palah Thunderhoof	Humanoid
262560	Hana Lighthoof	Humanoid
262585	Enraged Ghost	Not specified
262681	Ardin Grassman	Humanoid
262692	Gharan Mountainstride	Humanoid
262694	Melrissen Moonlight	Humanoid
262713	Orcish Tradeskill Signpost	Totem
262716	Kroog	Humanoid
262718	Alchemy	Totem
262720	Blacksmithing	Totem
262721	Cooking	Totem
262722	Enchanting	Totem
262723	Engineering	Totem
262724	Leatherworking	Totem
262725	Tailoring	Totem
262727	Dwarven Tradeskill Signpost	Totem
262728	Alchemy	Totem
262729	Blacksmithing	Totem
262730	Cooking	Totem
262731	Enchanting	Totem
262732	Engineering	Totem
262733	Leatherworking	Totem
262734	Tailoring	Totem
262838	Magram Marauder	Humanoid
262986	Rusty Wolf Pup	Non-combat Pet
263055	Crab	Critter
263061	Toad	Critter
263064	Snake	Critter
263071	Blademaster Kaijo	Humanoid
263072	Piranha	Beast
263073	School of Fish	Critter
263089	Tessa Dawnbright	Humanoid
263113	Myriaal Mistwake	Humanoid
263120	Gray Dawnbright	Humanoid
263141	Scaldaron	Dragonkin
263190	Tan'jani	Humanoid
263196	Profane Necromancer	Undead
263225	[DNT] Kill Credit: Freshwater Crocolisk	Not specified
263229	Drowned Spirit	Undead
263230	Dorb	Humanoid
263277	[DNT] Kill Credit: Drained Crystal	Not specified
263307	Glade Viper	Beast
263315	Ombassa	Beast
263316	Picked Carcass	Humanoid
263326	Madam Swyndle	Humanoid
263343	Low Plains Buzzard	Beast
263348	Roving Tallstrider	Beast
263349	James Battlewing	Humanoid
263367	Sleebo Fizzlespout	Humanoid
263369	G45-B4G	Mechanical
263380	Ghostmaw	Beast
263384	Mister Graphed	Humanoid
263389	Enraged Apparition	Undead
263390	Tormented Soul	Undead
263394	Bethra'zel	Demon
263396	Dark Iron Looter	Humanoid
263397	Dark Iron Engineer	Humanoid
263398	Camp Tent	Not specified
263399	Sam Sarsaparilla	Humanoid
263406	Elaena Moonwhisper	Humanoid
263426	Mazzogore the Weak	Demon
263427	Bethra'zel the Feeble	Demon
263428	Stalker	Not specified
263435	[DNT] Kill Credit: Western pylon repaired	Not specified
263436	[DNT] Kill Credit: Eastern pylon repaired	Not specified
263438	Dark Iron Summoner	Humanoid
263440	Hamur	Humanoid
263445	Mayena Earthseeker	Humanoid
263455	Bal'mog	Humanoid
263458	[DNT] Kill Credit: Pillar of Assimilation	Not specified
263460	[DNT] Kill Credit: Regrowth Vestibule	Not specified
263461	[DNT] Kill Credit: The Doors	Not specified
263462	[DNT] Kill Credit: Destroyed Watcher	Not specified
263466	Lesser Stone Golem	Elemental
263467	Fiery Assistant	Elemental
263470	Bloodhound Runt	Beast
263491	[DNT] Kill Credit: Shen'dralas wildlife slain with the blade	Not specified
263493	Ghostly Beast	Not specified
263558	By'zaali	Not specified
263559	Child of By'zaali	Non-combat Pet
263569	Bryanna Embreeze	Humanoid
263570	Creeg Bothunk	Humanoid
263611	Diseased Soldier	Humanoid
263612	Invisible Stalker	Not specified
263613	Brother Lowley	Humanoid
263614	Wounded Soldier	Humanoid
263615	Krek the Noxious	Beast
263643	Sean Guardoff	Humanoid
263644	Pherry Leftee	Humanoid
263645	Gruga Bloodblade	Humanoid
263646	Rugbul Boomfirst	Humanoid
263647	Borook Gallfist	Humanoid
263664	Raan Wildwind	Humanoid
263681	Bear	Beast
263718	Bristleback Bodyguard	Humanoid
263742	Zin'aka	Beast
263749	Gronok the Butcher	Humanoid
263757	Felflick	Humanoid
263758	Felfire Imp	Humanoid
263806	[DNT] Kill Credit: Work Stations Disrupted [Vessel]	Not specified
263807	[DNT] Kill Credit: Work Stations Disrupted [Alchemy]	Not specified
263808	[DNT] Kill Credit: Work Stations Disrupted [Disease]	Not specified
263833	Caalaan Corswaain	Humanoid
263852	High Order Mage	Humanoid
263854	Translocation	Humanoid
263860	Altar of the Wind Spirit	Not specified
263886	Primeval Elemental	Humanoid
263899	Undying Offering	Undead
263911	Dummy Quest Kill Credit	Humanoid
263918	Thalanaar Hippogryph	Beast
263919	Searshrike Wormwing	Humanoid
263922	[DNT] Kill Credit: Bones thrown into the Slime Pit	Not specified
263930	Peacekeeper	Humanoid
263935	Old Rusthowl	Beast
263980	Seaforium Blasting Powder	Not specified
263981	Bloodhound Runt	Beast
264041	Burning Bunny	Not specified
264072	Yorn Grimtotem	Humanoid
264074	Mazu'kon	Humanoid
264078	Sutara Plainstalker	Humanoid
264079	Gloomrise Hatchling	Beast
264081	Gloomrise Spinner	Beast
264082	Broodmother Valraxx	Beast
264083	Gloomrise Soldier	Beast
264089	Eluneth	Humanoid
264096	Gnawed Corpse	Undead
264139	Stalker	Not specified
264149	Unstable Mana Rift	Not specified
264172	Umbra	Humanoid
264176	Rare Proxy Stalker	Not specified
264177	Gill	Humanoid
264232	[DNT] Quest Kill Credit - Cured Tainted Hyjal Grovewalker	Humanoid
264235	Alliance Rank PvP Vendor	Humanoid
264236	Horde Rank PvP Vendor	Humanoid
264238	Alliance Rank PvP Vendor	Humanoid
264239	Horde Rank PvP Vendor	Humanoid
264259	Invisible Bunny	Not specified
264265	Magus Olvek	Humanoid
264266	Olvek	Humanoid
264272	Stalker	Not specified
264287	Galestrider Handler	Humanoid
264302	Awakened Fel Ash Slime	Critter
264306	Awakened Fel Ash Slime	Not specified
264333	Grimroot	Elemental
264352	[DNT] Kill Credit: Work Stations Disrupted [Slime]	Not specified
264403	Equipment Enchants	Not specified
264428	Doraan	Dragonkin
264473	Highfeather Maverick	Humanoid
264508	Blackthorne Courier	Humanoid
264521	Daythor Brellan	Humanoid
264528	[DNT] Kill Credit	Humanoid
264551	Disturbed Ghoul	Undead
264570	Blackthorne Adept	Humanoid
264632	Sister	Non-combat Pet
264634	Leo	Non-combat Pet
264636	Buster	Non-combat Pet
264638	Callie	Non-combat Pet
264639	Bebe	Non-combat Pet
264663	Dead Orc	Humanoid
264707	[DNT] Kill Credit:	Not specified
264708	[DNT] Kill Credit:	Not specified
264709	[DNT] Kill Credit:	Not specified
264712	High Priestess Lorthuna	Humanoid
264713	Commander Haalien	Humanoid
264715	Wisp	Not specified
264773	Bossman Toof	Humanoid
264795	Marn Euhorn	Humanoid
264797	Aisarra Nightmeadow	Humanoid
264839	[DNT] Kill Credit: Armor slot selected for study	Not specified
264850	Hawk	Beast
264861	KC Creature	Humanoid
264867	Ghansurok	Beast
264881	[DNT] Kill Credit	Humanoid
264936	Earthseer Farsen	Humanoid
264937	Farsen's Totem	Totem
264943	Afadra Dunwall	Humanoid
265002	Ghostly Attendant	Undead
265003	Thom Filch	Humanoid
265026	Murkborn Elemental	Elemental
265143	[DNT] Kill Credit:	Not specified
265148	[DNT] Kill Credit:	Not specified
265155	Barkskin Ancestor	Undead
265190	Stalker	Humanoid
265207	Statue	Not specified
265208	Tent	Not specified
265220	Ward of Zum'rah	Not specified
265223	Zombie Troll of Zum'rah	Undead
265315	[DNT] Kill Credit: Speak to the demon captive	Not specified
265346	Aurian Highgrove	Humanoid
265347	Bhalir Firebrew	Humanoid
265348	Agriel Firebrew	Humanoid
265375	Veteran of the Third War	Undead
265472	Riding Striped Dawnsaber	Beast
265574	Winklespark	Humanoid
265575	Gezzy Gunkgear	Humanoid
265576	Rettrick	Humanoid
265577	Zippie Fizzbolt	Humanoid
265586	Thylaen	Humanoid
265653	Ochre Skeletal Warhorse	Undead
265654	Faladriaal Featherfall	Humanoid
265675	High Order Mage	Humanoid
265682	Stalker	Humanoid
265684	Darkspear Islands Battlemaster	Humanoid
265696	Knight Jaston Valarias	Undead
265697	Sergeant Tobin Wheeldon	Undead
265701	Captain Truman	Humanoid
265724	Shimmering Outline	Humanoid
265727	Seasoned Adventurer	Humanoid
265730	Ajay Green	Humanoid
265747	Parachute-Priest	Humanoid
265756	Genn Fairweather	Humanoid
265757	Stormy Galestrider	Beast
265758	Regal Galestrider	Beast
265759	Empyrean Galestrider	Beast
265760	Swift Umber Galestrider	Beast
265761	Swift Stormy Galestrider	Beast
265762	Swift Empyrean Galestrider	Beast
265788	Kal'tinzan	Humanoid
265796	Wild Chicken	Critter
265797	Wild Chicken	Non-combat Pet
265804	Elaadrin Evengale	Humanoid
265809	Brakk	Humanoid
265810	Kaga Wildhoof	Humanoid
265811	Lyreena Duskblade	Humanoid
265812	Eleanor Shackleton	Humanoid
265813	Eric Brighthammer	Humanoid
265841	An'zalam the Keeper	Dragonkin
265862	Enho Runehoof	Humanoid
265866	Trigg Ironhand	Humanoid
265883	Chagrak Hammerstrike	Humanoid
265892	Shok'tara	Beast
265893	Dendarro	Beast
265895	Maruke	Humanoid
265896	Elderly War Kodo	Beast
265899	[DNT] Kill Credit: Poultice Delivered to Enho	Not specified
265900	[DNT] Kill Credit: Poultice Delivered to Maruke	Not specified
265944	William Pickman	Humanoid
265962	Escaped Sheep	Beast
265987	Spell Resistant Dummy	Mechanical
265988	[DNT] Kill Credit: Escaped Sheep	Not specified
266006	Invisible Stalker	Not specified
266014	[DNT] Kill Credit: Escaped Sheep	Not specified
266016	[DNT] Kill Credit: Escaped Sheep	Not specified
266025	Rat Familiar	Non-combat Pet
266216	Lord Tomas	Humanoid
266310	Falric Fellhollow	Humanoid
266345	Spider	Critter
266357	Barton	Humanoid
266449	Jeremy Heartweaver	Humanoid
266484	Morbin Lightbane	Undead
266508	Sergeant Danneth	Humanoid
266513	[DNT] Kill Credit: Warlock Bones Thrown on Slime Altar	Not specified
266524	Lieutenant Connar	Humanoid
266593	Sergeant Danneth	Humanoid
266735	Excitable Slime	Non-combat Pet
266802	Thark Gorax	Humanoid
266803	Quintus Wainworth	Humanoid
266847	Anastasia Miller	Humanoid
266849	Ridgeshade Lurker	Beast
266850	Ridgeshade Creeper	Beast
266851	Ukorsbane	Beast
266852	Halikor	Beast
266860	Galestrider Chick	Critter
266861	Nelanna Keeneye	Humanoid
266862	Juvenile Paletusk	Beast
266878	Valiant Watcher	Humanoid
266880	Warden	Humanoid
266881	Pa'zula	Humanoid
266883	[DNT] Kill Credit Young Paletusk	Beast
266886	Ruined Flying Machine	Critter
266887	Ruined Catapult	Critter
266889	Eddie	Critter
266890	Max	Critter
266892	Ofalo Stonesnow	Humanoid
266901	Pexmit	Demon
266912	Pinky	Non-combat Pet
266940	Turroc	Humanoid
266956	Invisible Bunny	Not specified
266995	[DNT] Kill Credit: Finale	Not specified
266999	Liam	Humanoid
267000	Paige	Humanoid
267001	Cody	Humanoid
267002	Luna	Beast
267004	Dock Worker (Bag)	Humanoid
267006	Dark Neophyte	Humanoid
267007	Stormwind Harbor Guard	Humanoid
267008	Leonid Barthalomew the Revered	Humanoid
267009	Hadric Harlson	Humanoid
267064	Stormwind Cannoneer	Humanoid
267065	Syndicate Smuggler	Humanoid
267072	Ravenous Shark	Beast
267081	Menacing Ravager	Humanoid
267097	Maerion Thaelemaches	Humanoid
267109	Galvinquam Leafsyre	Humanoid
267113	Marrosis	Beast
267118	Gilbert Gray	Humanoid
267121	Yashiro	Humanoid
267125	Fleshflayer Ravener	Undead
267158	Jereman	Beast
267182	Ve'ho Manyhorns	Humanoid
267183	Outfoxed Demon	Beast
267197	Onyxian Lair Guard	Dragonkin
267213	[DNT] Kill Credit	Humanoid
267214	Va'xug Firefure	Humanoid
267216	White Riding Kodo	Beast
267226	Grey Riding Kodo	Beast
267227	Brown Riding Kodo	Beast
267279	Cadoc Winterheart	Humanoid
267287	Sylassa Moonglow	Humanoid
267291	Emerald Riding Raptor	Beast
267297	Turquoise Riding Raptor	Beast
267298	Violet Riding Raptor	Beast
267299	Brown Riding Wolf	Beast
267300	Dire Riding Wolf	Beast
267301	Timber Riding Wolf	Beast
267302	Black Riding Wolf	Beast
267304	Empyrean Galestrider	Beast
267305	Stormy Galestrider	Beast
267306	Umber Galestrider	Beast
267307	Chol'aruk	Humanoid
267308	Razormane Flesheater	Humanoid
267309	Bainham	Humanoid
267310	Gur'ak	Humanoid
267314	Razormane Berserker	Humanoid
267321	Karne Grayhoof	Humanoid
267322	Thedda	Humanoid
267323	Clarence Gillian	Humanoid
267324	Margaret Weaver	Humanoid
267325	Walter Mason	Humanoid
267326	Florence Nightshade	Humanoid
267327	Kagil	Humanoid
267328	Norzsh	Humanoid
267329	Zor'la	Humanoid
267330	Nawka Wildsong	Humanoid
267331	Vartha Rockmane	Humanoid
267332	Garan Sunstrider	Humanoid
267333	Terunne Bearshaper	Humanoid
267334	Fanorran Stilloak	Humanoid
267335	Eleyna Duskbreeze	Humanoid
267336	Brighid Stormflayer	Humanoid
267337	Sally Swiftwrench	Humanoid
267338	Emrys Flintbeard	Humanoid
267354	Black Skeletal Horse	Undead
267357	Red Skeletal Horse	Undead
267358	Blue Skeletal Horse	Undead
267364	Brown Skeletal Horse	Undead
267439	Doomguard Xarkul	Demon
267462	[DNT] Kill Credit	Humanoid
267473	Brown Ram	Beast
267474	White Ram	Beast
267475	Gray Ram	Beast
267525	Wizzik Dustfizz	Humanoid
267599	Energizing Vortex	Elemental
267674	Brown Horse	Beast
267677	Chestnut Mare	Beast
267678	Pinto	Beast
267683	Red Mechanostrider	Mechanical
267684	Green Mechanostrider	Mechanical
267687	Blue Mechanostrider	Mechanical
267688	Unpainted Mechanostrider	Mechanical
267745	PTR Fishing Tournament Vendor	Not specified
267806	"Flipfin"	Humanoid
267842	Bitter Baitling	Non-combat Pet
267876	Aana	Humanoid
267917	Stalker	Not specified
267936	Refugee Child	Humanoid
267963	Quadcopter	Mechanical
268044	Loren Ravenlock	Humanoid
268047	Theramore Emissary	Humanoid
268048	Darkspear Emissary	Humanoid
268079	Dummy Beast	Beast
268080	Dummy Demon	Demon
268081	Dummy Dragonkin	Dragonkin
268082	Dummy Elemental	Elemental
268083	Dummy Giant	Giant
268084	Dummy Humanoid	Humanoid
268085	Dummy Undead	Undead
268120	Mourning's Rest Spirit	Undead
268153	Seagull	Critter
268168	Lisbael Highfeather	Humanoid
268220	DNT Sunderbark kill credit	Not specified
268231	Ta'shkal	Beast
268238	Nordun Steadysight	Humanoid
268257	Dummy Mechanical	Mechanical
268300	Mindless Gorger	Undead
268313	Black Stallion	Beast
268314	Brown Horse	Beast
268315	(DNT) Pirate Beam Stalker	Humanoid
268316	Chestnut Mare	Beast
268318	Pinto	Beast
268321	Bound Elemental	Elemental
268374	Unstable Crystal	Not specified
268401	Onyxia Prime	Dragonkin
268420	Skittering Spider	Not specified
268423	Zalfan Moonshadow	Humanoid
268425	Ranath Nightstride	Undead
268433	Nub	Critter
268444	Place Figurine	Not specified
268462	Mana-Rich Frenzy	Beast
268473	(DNT) Blood Ritual Stalker	Undead
268476	Deathless Sorcerer	Undead
268477	Deathless Watcher	Undead
268478	Deathless Guardian	Undead
268509	(DNT) Naga Beam Stalker	Humanoid
268511	Manifest Clerk Philmor	Humanoid
268515	Risen Sentry	Undead
268516	Champion of the Deep	Undead
268517	Profane Necromancer	Undead
268518	[DNT] Zephras Isle Appearance Rewards	Humanoid
268519	Kirin Tor Guard	Humanoid
268530	Bloodtalon Matriarch	Beast
268557	Olana Brighthoof	Humanoid
268558	Chakuyak	Beast
268568	Roy Lewells	Humanoid
268571	Credit	Beast
268575	[DNT] Reward Vendor	Humanoid
268592	Olariaan Swiftburn	Humanoid
268602	Skypriest Faladiel	Humanoid
268605	Kuramaa	Not specified
268606	Thera Duskwhisper	Humanoid
268614	Ghost of Olgra	Humanoid
268622	Encroaching Soldier	Humanoid
268623	Outraged Pillager	Humanoid
268624	Razormane Raider	Humanoid
268663	Penny Pinderton	Humanoid
268677	Skeleton	Undead
268679	Brazier of Eternal Flame	Not specified
268682	Migi	Humanoid
268683	Brog	Humanoid
268684	Thra	Humanoid
268685	Mogra	Humanoid
268686	Puk	Humanoid
268690	Electrified Vortex	Elemental
268700	Tycho	Critter
268701	Thatog	Humanoid
268705	Aka'rai	Humanoid
268707	Prairie Wolf Pup	Non-combat Pet
268710	[DNT] Modera Area Trigger	Not specified
268731	Jacko Boie	Humanoid
268743	Rexxie Copperclutch	Humanoid
268744	Frog Familiar	Non-combat Pet
268745	Mayhoa Skyhoof	Humanoid
268761	Randal	Humanoid
268762	Brazier of Offering	Not specified
268763	Manifestation of Flames	Elemental
268764	Invisible Bunny	Not specified
268765	Lava Spout Totem	Totem
268831	Plains Prowler	Beast
268840	Spectral Bear Cub	Non-combat Pet
268900	Dron	Humanoid
268907	Bock	Beast
268924	Pretty Flower	Not specified
268925	Night Elf Courier	Humanoid
268992	Zimmix Sputterspark	Humanoid
269003	Spell Eater	Dragonkin
269004	Icemaw	Dragonkin
269005	Frostseeker	Dragonkin
269057	Mirrorscale	Beast
269068	Eylah Sunhorn	Humanoid
269075	Snow Leopard Prowler	Beast
269077	Reuse	Humanoid
269104	Moontouched Wanderer	Beast
269111	Gortek the Apprentice	Beast
269127	Image of Archmage Modera	Humanoid
269133	Skeleton	Undead
269134	Kirin Tor Necromancer	Humanoid
269138	White Riding Kodo	Beast
269139	Grey Riding Kodo	Beast
269140	Brown Riding Kodo	Beast
269141	Lavender Riding Kodo	Beast
269151	Sabella No-Eyes	Beast
269152	Tylana Clawhoof	Humanoid
269153	Mountaineer Ylva	Humanoid
269166	Gemmil	Humanoid
269175	Carnivorous Weed	Elemental
269185	Headsplitter	Humanoid
269206	Venomhide Ravasaur	Beast
269213	Hailspite	Giant
269230	Kur'gok	Humanoid
269232	Spread Incense	Not specified
269234	Ettina Humblerange	Humanoid
269254	Famished Blackworg	Beast
269255	[DNT] Kill Credit: Spread Incense	Not specified
269270	[DNT] Kill Credit: Bundle of Herbs	Not specified
269271	[DNT] Kill Credit: Bundle of Dried Cedar Twigs	Not specified
269272	[DNT] Kill Credit: Bundle of Herbs	Not specified
269273	[DNT] Kill Credit: Sinew Thread	Not specified
269274	[DNT] Kill Credit: Ceremonial Flint and Tinder	Not specified
269275	Kuroma	Beast
269276	Kamuro	Beast
269280	Kirin Tor Wizard	Humanoid
269281	Kirin Tor Guard	Humanoid
269299	[DNT] Kill Credit: Slave Workers rescued	Not specified
269319	Credit	Beast
269452	Excitable Slime	Critter
269453	Theramore Elite	Humanoid
269454	Darkspear Elite	Humanoid
269467	Arcane Manaling	Elemental
269475	Mana Phantom	Elemental
269519	(DNT) Lightning Stalker	Humanoid
269577	Dorgaron	Humanoid
269647	Mus'hale	Humanoid
269668	Credit	Beast
269682	Dakotah	Beast
269683	Marcus	Humanoid
269684	Selene	Beast
269685	Matthew	Humanoid
269686	Michael	Humanoid
269687	Katrixa	Beast
269688	Paul	Humanoid
269689	Sentry Bartley	Humanoid
269690	Elizabeth	Humanoid
269691	Horse	Critter
269692	Sentry Dallon	Humanoid
269693	Sentry Munch	Humanoid
269695	Cady Lloydriel	Humanoid
269697	Luna	Beast
269698	Aedamas	Beast
269699	Thaddeus Brillyard	Humanoid
269729	Risen Warhorse	Beast
269730	Risen Charger	Beast
269756	Malevolent Mirage	Elemental
269760	Credit	Beast
269795	Deception	Mechanical
269862	Onyxia Whelpling	Dragonkin
269863	Stormwind Crier	Humanoid
270038	Calder Gray	Humanoid
270054	Tove Redstone	Humanoid
270094	Stormheart	Beast
270112	Saera Wirraway	Humanoid
270191	Fallen Skyborne	Humanoid
270192	Drowned Skyborne	Humanoid
270196	Jai'vhanel	Beast
270201	Al'Aketh Brawler	Humanoid
270214	Peacekeeper	Humanoid
270263	Farseer Maret Firetend	Humanoid
270269	Arbal	Not specified
270278	Bordolf Axegrim	Humanoid
270280	Torin Treehame	Humanoid
270294	Baron Marinous	Elemental
270298	Child of Jai'vhanel	Beast
270307	Argent Wayfinder	Humanoid
270310	Farholde Steed	Beast
270313	Generic Bunny	Not specified
270388	[DNT] Reward Vendor	Humanoid
270418	Credit	Beast
270419	Credit	Beast
270420	Credit	Beast
270421	Credit	Beast
270424	Credit	Beast
270426	Credit	Beast
270438	Deathstalker Masoj	Humanoid
270451	Executor Asharell	Humanoid
270459	Alfina Nightgaze	Humanoid
270513	Spellweaver Thaldris	Humanoid
270532	Redridge Prisoner	Humanoid
270542	Brown Horse	Beast
270543	Chestnut Mare	Beast
270544	Pinto	Beast
270545	Kenneth "Kirby" Millstead	Humanoid
270570	Justine Kai	Humanoid
270571	Donald Armstrong	Humanoid
270572	Emily	Humanoid
270573	Credit	Beast
270574	Credit	Beast
270575	Credit	Beast
270581	Fyrenz Vishonar	Humanoid
270582	Mon'ye	Humanoid
270589	Nightveiled Rotheap	Elemental
270637	Howin Kindfeather	Humanoid
270664	Venomweb Spitter	Beast
270667	Farholde Priest Initiate	Humanoid
270693	Daggerfang	Beast
270723	Drazzit Dripvalve	Humanoid
270727	Gizzix Grimegurgle	Humanoid
270728	Miss Melly	Beast
270772	Witch Doctor Ti'ik	Humanoid
270780	Qujo	Humanoid
270807	Hexed Larva	Not specified
270844	Sylessa Duskwhisper	Humanoid
270846	Twilight Shadowmancer	Humanoid
270847	Twilight Neophyte	Humanoid
270882	Zul'Alai	Undead
270883	Var'Taka	Humanoid
270884	Captain Dreadrise	Humanoid
270885	Deathless Marrow	Elemental
270886	Min'loth the Serpent	Humanoid
270887	Primeval Elemental	Elemental
270888	Gill	Elemental
270892	Goaz Warder	Elemental
270904	Chasm Crawler	Beast
270905	Makrura Snapper	Beast
270910	Brinescale Priestess	Humanoid
270911	Saltscale Muckdweller	Humanoid
270912	Saltseer Manhunter	Humanoid
270913	Deathless Sorcerer	Humanoid
270915	Snake	Critter
270919	Ugbert	Humanoid
271005	Burt Lazlo	Humanoid
271006	Christina Von Stavern	Humanoid
271007	Interrogator Ravenwing	Humanoid
271008	Rog'mar Shaman Initiate	Humanoid
271012	Bassbeak	Beast
271034	Gragtharr	Humanoid
271035	Nalrekk Fizzlewrench	Humanoid
271036	Rorschak	Beast
271080	Blightsculler	Beast
271167	Guard Jameson	Humanoid
271181	Eye of Kilrogg	Demon
271182	Credit	Beast
271293	[DNT] Kill Credit: Twilight Thrall	Not specified
271322	Essene Villard	Humanoid
271332	Aerie Gryphon	Beast
271333	Aerie Gryphon	Beast
271334	Maddened Rotclaw	Beast
271335	Aerie Gryphon Hatchling	Critter
271336	Carnage	Beast
271338	Ados	Elemental
271339	Ent	Humanoid
271346	Dragonmaw Infiltrator	Humanoid
271348	Dragonmaw Soulbinder	Humanoid
271351	Dragonmaw Reclaimer	Humanoid
271368	Shadowgale Squirrel	Non-combat Pet
271373	Subdued Dragonspawn	Dragonkin
271437	Portal	Not specified
271446	Red Drake	Dragonkin
271458	Neru	Elemental
271460	Modr	Elemental
271462	Golm	Elemental
271465	Falfaan Halfwind	Humanoid
271478	Elaria Anvilwind	Humanoid
271480	Taliaa Brightsky	Humanoid
271481	Captive Fire Elemental	Elemental
271483	Ergaan Eastwind	Humanoid
271486	Wendigo Shaman	Humanoid
271511	Renegade Fire Elemental	Elemental
271530	Elder Wendigo	Humanoid
271546	Mountaineer Gretchen	Humanoid
271587	Frosthowl	Humanoid
271613	Unfinished Abomination	Humanoid
271636	Weevil K. Neevil	Non-combat Pet
271637	Vigilantes Active	Totem
271638	Here!	Totem
271639	Watchful Eyes	Totem
271640	Good Camping	Totem
271641	Bad Farm	Totem
271642	Missed You	Totem
271643	Do Not Follow	Totem
271644	Unsafe Area	Totem
271645	I Went This Way	Totem
271646	Follow	Totem
271647	Need Special Item	Totem
271648	Secret Nearby	Totem
271649	Death Trap	Totem
271698	Restless Spirit	Humanoid
271707	Juvenile Cloudrunner	Beast
271710	Cloudrunner Matriarch	Beast
271712	Cloudrunner	Beast
271732	Thicket Stalker	Beast
271736	Josh	Humanoid
271742	Abbot Schuncke	Humanoid
271746	Corporal Twohig	Humanoid
271749	Oil Slime	Not specified
271750	Tar Ooze	Not specified
271751	Blistered Ooze	Not specified
271768	Invisible Bunny	Not specified
271786	Cerulean Prideclaw	Beast
271804	Black Warden Saber Mount	Beast
271805	Brown Warden Saber Mount	Beast
271806	Gray Warden Saber Mount	Beast
271807	White Warden Saber Mount	Beast
271845	Black Devilsaur Mount	Beast
271846	Blue Devilsaur Mount	Beast
271847	Green Devilsaur Mount	Beast
271848	Purple Devilsaur Mount	Beast
271849	White Devilsaur Mount	Beast
271855	Black Druid Moose Mount	Beast
271856	White Druid Moose Mount	Beast
271857	Green Druid Moose Mount	Beast
271858	Gray Druid Moose Mount	Beast
271863	Veteran Adventurer's Loyal Companion	Beast
271866	Night Watch Guard	Humanoid
271867	Pachimari	Non-combat Pet
271870	Galestrider Chick	Non-combat Pet
271874	Black Furbolg Pet	Non-combat Pet
271875	Brown Furbolg Pet	Non-combat Pet
271876	Gray Furbolg Pet	Non-combat Pet
271877	Tan Furbolg Pet	Non-combat Pet
271878	White Furbolg Pet	Non-combat Pet
271888	Purple Ent Pet	Non-combat Pet
271889	Red Ent Pet	Non-combat Pet
271890	Blue Ent Pet	Non-combat Pet
271891	Gray Ent Pet	Non-combat Pet
271892	Orange Ent Pet	Non-combat Pet
271893	Yellow Ent Pet	Non-combat Pet
271897	[DNT] Dummy Quest Kill Credit	Humanoid
271898	Greater Tarantula	Beast
271903	Stormscale Beastmistress	Humanoid
271904	Skeleton	Undead
271912	[DNT] Kill Credit: Tarantula Egg	Not specified
271913	Plagued Cockroach	Non-combat Pet
271914	Undercity Cockroach	Non-combat Pet
271915	Jungle Boa	Non-combat Pet
271918	Valaquenia	Humanoid
271919	Aeigelyges	Humanoid
271929	Shen'dorei Windwell	Not specified
271961	Webbed Forsaken	Not specified
271968	Forsaken Adventurer	Humanoid
271972	Brown Prairie Dog	Non-combat Pet
271979	Brown Ground Squirrel	Non-combat Pet
271980	Red Ground Squirrel	Non-combat Pet
271988	Greater Tarantula	Beast
271993	Brown Rabbit	Non-combat Pet
272012	Cat Familiar	Non-combat Pet
272020	Steam Tonk	Mechanical
272034	Hatescreech	Humanoid
272044	Windmistress Gaedress	Humanoid
272045	Brother Zendraas	Humanoid
272046	Witchmother Arysa	Humanoid
272049	Saeyleenan	Beast
272051	Aana	Humanoid
272054	Avatar of Saeyleenan	Beast
272096	Befouled Webwood	Beast
272101	Deathguard Lizabetha	Humanoid
272112	Kurothel	Humanoid
272116	Xethorr the Wicked	Demon
272173	Venture Co. Clearclutter	Mechanical
272203	Perith Stormhoof	Humanoid
272210	Orc Mage	Humanoid
272213	Human Hunter	Humanoid
272215	Night Elf Warrior	Humanoid
272219	Troll Warlock	Humanoid
272226	Gnome Priest	Humanoid
272227	Skyborne Shaman	Humanoid
272228	Harvest Sentry	Mechanical
272235	Dwarf Shaman	Humanoid
272238	Orc Warrior	Humanoid
272239	Human Warlock	Humanoid
272243	Gnome Rogue	Humanoid
272250	Skyborne Druid	Humanoid
272251	Dwarf Paladin	Humanoid
272252	Undead Warlock	Humanoid
272260	Lost Stalker	Undead
272273	Lost Watcher	Undead
272279	Swiftwind	Beast
272280	Keenclaw	Beast
272282	Sharpbeak	Beast
272284	Lost Defender	Undead
272291	Lost Knight	Undead
272309	Tux	Non-combat Pet
272310	Mocha	Non-combat Pet
272313	Brineshell Clacker	Humanoid
272315	Brineshell Snapper	Humanoid
272328	Mini Diablo	Non-combat Pet
272329	Zergling	Non-combat Pet
272330	Panda Cub	Non-combat Pet
272342	Gargantuan Plaguebat	Beast
272346	[DNT] Loot Scarab	Not specified
272368	Invisible Stalker	Not specified
272374	Enormous Crustacean	Beast
272377	Methuselah Crab	Beast
272384	Elder Daggermaw	Beast
272386	Snickerfang Matriarch	Beast
272387	Darkshore Owl	Beast
272388	Duskwood Owl	Beast
272389	Marsh Owl	Beast
272390	Greenhouse	Not specified
272391	Moonstrider	Beast
272392	Giant Moonstrider	Beast
272396	Durotar Windviper	Beast
272401	Vale Screamer	Beast
272415	Ashen Sentinel	Demon
272420	Gal'nok	Humanoid
272435	Goren Grayfellow	Humanoid
272437	Marla Bell	Humanoid
272450	Ol' Sandy	Humanoid
272470	[DNT] Loot Scarab	Not specified
272497	Wounded Farholde Scout	Humanoid
272513	[DNT] Kill Credit: Hissing Serum	Not specified
272517	Lost Valor	Undead
272525	Xander Salsbury	Humanoid
272526	Glix Xizzix	Humanoid
272527	Ironforge Guard	Humanoid
272537	Windshaper Assassin	Humanoid
272538	Windshaper Adventurer	Humanoid
272539	High Order Magister	Humanoid
272540	High Order Adventurer	Humanoid
272541	Valaaria Banewind	Humanoid
272542	Falsaan Fallbreeze	Humanoid
272561	Vitrix	Beast
272603	[DNT] Kill Credit	Humanoid
272608	Traveling Adventurer	Humanoid
272609	Tavern Regular	Humanoid
272610	Hungry Patron	Humanoid
272612	Performer	Humanoid
272614	Cappy	Non-combat Pet
272633	Nuara Tremorhoof	Humanoid
272641	Samantha Wheeler	Humanoid
272646	Miranda Turner	Humanoid
272690	Tavern Regular	Humanoid
272691	Tavern Regular	Humanoid
272692	Tavern Regular	Humanoid
272693	Traveling Adventurer	Humanoid
272737	[DNT] Kill Credit	Humanoid
272914	Cat	Critter
272944	Dog	Critter
272945	Traveling Adventurer	Humanoid
272957	Adelbert Edmunds	Humanoid
272958	Rickard Hardee	Humanoid
272963	Charred Ghoul	Undead
272996	Scarlet Invoker	Humanoid
273002	Traveling Adventurer	Humanoid
273003	Worg Pup	Beast
273004	Cat	Critter
273006	Ironforge Guard	Humanoid
273017	Fendaal Windstone	Humanoid
273057	Fyrenz Vishonar	Humanoid
273065	Ribbly Spinwhistle	Humanoid
273077	Judith Carol	Humanoid
273084	Chadsworth	Humanoid
273097	KC Creature	Humanoid
273127	Finaida Earthbore	Humanoid
273140	Pikwin Dobblefritz	Humanoid
273164	Invisible Stalker	Not specified
273193	Rakkamar	Humanoid
273214	Blizzard Customer Service	Not specified
273256	Arrgrah Stonewall	Humanoid
273258	Faith Duggins	Humanoid
273264	Talisara Valewind	Humanoid
273286	Crimeon	Humanoid
273287	Tyler Samuels	Humanoid
273391	Baby Crocolisk	Non-combat Pet
273437	Turlethion Moonrage	Humanoid
273458	Wisp	Critter
273459	Haal	Humanoid
273460	Meeri	Humanoid
273530	Skeleton Warrior	Undead
273531	Skeletal Mage	Undead
273532	Skeletal Mage	Undead
273533	Skeletal Mage	Undead
273554	Shen'dorei Wisp	Non-combat Pet
273567	Glowing Pearl	Not specified
273576	Glowing Pearl	Not specified
273642	Highborne Spirit	Undead
273690	Armor Debuffed Dummy	Mechanical
273691	[DNT] Kill Credit:	Not specified
273738	Primeval Elemental	Elemental
273822	Crazed Darkhound	Beast
273916	Human Paladin	Humanoid
273917	Night Elf Priest	Humanoid
273918	Skyborne Hunter	Humanoid
273919	Dwarf Hunter	Humanoid
273921	Dwarf Warrior	Humanoid
273925	Gnome Warrior	Humanoid
273926	Gnome Warlock	Humanoid
273927	Night Elf Rogue	Humanoid
273928	Human Priest	Humanoid
273946	Armor Debuffed Dummy	Mechanical
273956	Condor Hatchling	Non-combat Pet
273967	High Order Messenger	Humanoid
273968	High Order Messenger	Humanoid
273972	Credit	Beast
273982	[DNT] Invisible Stalker	Not specified
274028	Spider Swarmling	Beast
274081	Princess	Non-combat Pet
274144	Tavern Regular	Humanoid
274257	Ice Elemental	Elemental
274258	Deepscar Brute	Humanoid
274259	Deepscar Yeti	Humanoid
274262	Milo	Critter
274298	Rhahk'Zor	Humanoid
274300	Coldrasp	Beast
274334	Tallstrider Hatchling	Non-combat Pet
274340	Umber Galestrider	Beast
274403	Furious Hyjal Sentinel	Humanoid
274405	Hyjal Protector	Elemental
274412	Minfernal	Non-combat Pet
274574	Dummy Healing	Mechanical
274669	Countess Bunidict	Critter
274671	Count Ash Bunnington	Critter
274672	Duchess Elisabun	Critter
274673	Baron Von Bunwick	Critter
274675	Nyx	Critter
274676	Tailypo	Critter
274677	Bub	Critter
274715	Marsh Skulker	Beast
274734	Yiyo Nightwalker	Humanoid
274739	Aggrend Anvilsmash	Humanoid
274740	Kitzy Werkblaster	Humanoid
274757	Temple Highguard	Humanoid
274770	Slizzy Kreeg	Humanoid
274776	Doctor Nimer	Humanoid
274780	Damin Dawnshadow	Humanoid
274781	Iron Kingsguard	Humanoid
274786	Pollero Rene	Humanoid
274789	Aradia	Humanoid
274795	Viktor Walker	Humanoid
274833	An'drak	Humanoid
274834	Evermore	Beast
274838	Maximus Warwick	Humanoid
274844	Culli Springwind	Humanoid
274845	Pallwick Boneset	Humanoid
274852	Zeglo Kruptorr	Humanoid
274853	Barrelmaker Ishtar	Humanoid
274854	Bub	Critter
274855	Nyx	Critter
274856	Poe	Critter
274861	Relogrim Goreaxe	Humanoid
274864	Kihea Ragetotem	Humanoid
274868	Gabbel Shattergale	Humanoid
274872	Rosie	Humanoid
274873	Battlesmith Vaelgrim	Humanoid
274876	Erenayeth Mossbrook	Humanoid
274883	Deluxe Banker	Not specified
274902	Stormwind City Defender	Humanoid
274903	Stormwind Harbor Defender	Humanoid
274904	Larkin Smokethorn	Humanoid
274905	Seajay the Oar-Fetcher	Critter
274906	Elyquen Starwatch	Humanoid
274907	Belarysa Moonveil	Humanoid
274909	Eviatar Achitov	Humanoid
274911	Eshka P'ari	Humanoid
274912	Relreo Emberlight	Humanoid
274913	Max	Critter
274914	Aendaril Brookshot	Humanoid
274916	Vigilant Deathguard	Humanoid
274917	Boborus Overvolt	Humanoid
274921	Caretaker Kalvan	Humanoid
274926	Buddy	Critter
274927	Faluris	Humanoid
274930	Lyvia Stormsinger	Humanoid
274931	Elril Everlight	Humanoid
274934	Amandriel	Humanoid
274935	Ironforge Protector	Humanoid
274938	Waylaid Supply Guy	Humanoid
274940	Annabella Junelight	Humanoid
274941	Rayla	Critter
274942	Bob McNaught	Humanoid
274944	Zeth Darkleaf	Humanoid
274947	Minimule	Non-combat Pet
274960	Cordy	Non-combat Pet
274961	Sammi	Non-combat Pet
274962	Xaya	Non-combat Pet
274963	Roach	Critter
274965	Elderwild Alliance Defender	Humanoid
274966	Elderwild Horde Grunt	Humanoid
274974	Enraged Orgrimmar Grunt	Humanoid
274978	Vengeful Guard	Humanoid
274983	Mist Howler's Packmate	Beast
274985	Trula Verpon	Humanoid
274990	Ysa'bel Brightwind	Humanoid
274991	La'tanja Brightgale	Humanoid
274992	Kae'la Brightsong	Humanoid
274999	Argent Champion	Humanoid
275013	Archivist Helm Anvilhand	Humanoid
275017	Magus Fansy Goodbringer	Humanoid
275018	Bitty Frostflinger	Humanoid
275022	Furious Astranaar Sentinel	Humanoid
275023	Furious Auberdine Sentinel	Humanoid
275027	Furious Darnassus Sentinel	Humanoid
275030	Archivist Delv Fortuz	Humanoid
275031	Dalaran Adept	Humanoid
275033	Bluffbruiser	Humanoid
275035	Booty Bay Enforcer	Humanoid
275038	Brackenwall Smasher	Humanoid
275042	Furious Brave	Humanoid
275044	Dragonmaw Warder	Humanoid
275045	Dragonmaw Saboteur	Humanoid
275046	Dragonmaw Thaumaturgist	Humanoid
275047	Furious Dolanaar Sentinel	Humanoid
275048	Furious Feathermoon Sentinel	Humanoid
275049	Captive Fire Elemental	Elemental
275052	Furious Moonglade Warden	Humanoid
275055	Everlook Enforcer	Humanoid
275062	Freewind Enforcer	Humanoid
275067	Gadgetzan Enforcer	Humanoid
275073	Grom'gol Ravager	Humanoid
275074	Enraged Kargath Grunt	Humanoid
275075	Lakeshire Protector	Humanoid
275076	Powderfuse Enforcer	Humanoid
275077	Ratchet Enforcer	Humanoid
275078	Rallied Defender	Humanoid
275079	Revantusk Hunter	Humanoid
275080	Enraged Rog'mar Grunt	Humanoid
275086	Southshore Defender	Humanoid
275087	Steamwheedle Enforcer	Humanoid
275088	Enraged Stonard Grunt	Humanoid
275089	Tarren Mill Elite	Humanoid
275090	Theramore Defender	Humanoid
275095	Tavern Regular	Humanoid
275097	Vigilant Deathguard	Humanoid
275098	Deathguard Elite	Humanoid
275100	Wildhammer Avenger	Humanoid
275101	Den Grunt	Humanoid
275102	Mesa Brave	Humanoid
275103	Deathguard Veteran	Humanoid
275107	Horde Legionnaire	Humanoid
275116	Alliance Knight-Captain	Humanoid
275164	Arcane Sentry	Elemental
275173	Blackthorne Outrunner	Humanoid
275174	Blackthorne Priest	Humanoid
275186	Galestrider	Beast
275188	Credit	Beast
275210	Teller Rames	Humanoid
275212	Teller Hanners	Humanoid
275214	Teller Althiellis	Humanoid
275216	Paymaster Alstein	Humanoid
275240	Teller Almeida	Humanoid
275243	Teller Gee	Humanoid
275251	Paymaster Chang	Humanoid
275252	Paymaster Amadi	Humanoid
275253	Teller Plushner	Humanoid
275258	KC Creature	Humanoid
275269	High Order Dockmaster	Humanoid
275270	Windshapers Dockmaster	Humanoid
275272	[DNT]	Not specified
275273	Brelinda McFarry	Humanoid
275276	Nizook Boof	Humanoid
275283	Breanni	Humanoid
275321	Edward Egan	Humanoid
275322	Patricia Egan	Humanoid
275350	Timothy Jones	Humanoid
275351	Adorean Lew	Humanoid
275352	Grezla the Hag	Humanoid
275353	Merleaux	Humanoid
275354	Tomas Riogain	Humanoid
275355	Dorothy Egan	Humanoid
275356	Arcane Familiar	Humanoid
275364	Compact Critter Carrier	Not specified
275398	Arcanist Braedin	Humanoid
275403	DNT	Humanoid
275404	Shadow Operative	Humanoid
275430	Investigator Kath'leen	Humanoid
275432	Investigator Silva	Humanoid
275437	Dark Enforcer	Humanoid
275487	Azurky	Non-combat Pet
275491	Randal Emerson	Humanoid
275596	Rafael Langrom	Humanoid
275598	Valerie Langrom	Humanoid
275603	Bragund Brightlink	Humanoid
275609	Elder Mossheart	Humanoid
275613	Elder Frostleaf	Humanoid
275622	Kerta the Bold	Humanoid
275623	Valaden Silverblade	Humanoid
275625	Bartram Haller	Humanoid
275626	Walther Whiteford	Humanoid
275657	Heglan Shadeeye	Humanoid
275662	Spitelash Scout	Humanoid
275663	Spitelash Attendant	Humanoid
275666	Aggor the Young	Giant
275683	Sentinel Eralya Leafshadow	Humanoid
275703	Lasher Sproutling	Elemental
275708	Blooming Lasher	Elemental
275744	Sentinel Lynessa Duskblossom	Humanoid
275767	Herak the Pillager	Humanoid
275789	Malah Longwind	Humanoid
275798	Writhing Flame	Not specified
275811	Pal'juh	Humanoid
275847	Loren Ravenlock	Humanoid
275929	Treant	Elemental
275954	Bareth Dawnstone	Humanoid
275980	Farholde Miner	Humanoid
276003	Minor Ice Elemental	Elemental
276009	Avala	Elemental
276020	Riptear	Undead
276061	Decrepit Harvester	Mechanical
276067	Angus Hammerhand	Humanoid
276078	Twilight Laborer	Humanoid
276080	Mountaineer Coalbeard	Humanoid
276082	Mountaineer Sunhammer	Humanoid
276083	Mountaineer Stoneanvil	Humanoid
276089	The Condemned One	Undead
276099	Wrathvine	Elemental
276101	Nightscreech	Beast
276105	Stormherald Ukta	Humanoid
276108	Thornstarter Igleg	Humanoid
276109	Snarlsnout	Humanoid
276110	Knight of Mourning	Humanoid
276111	Ghostfang	Beast
276138	Subjugated Assistant	Demon
276151	Tim's Test Creature	Humanoid
276170	Belanaa Windveil	Humanoid
276171	Oura Stormspinner	Humanoid
276178	Blizzcon Guide	Undead
276180	Elder Finseer	Humanoid
276189	Matriarch Bristlefur	Beast
276194	Dustwind Eggtender	Humanoid
276198	Shal'ma	Beast
276215	Kirin Tor Enforcer	Humanoid
276235	Archmage Modera	Humanoid
276246	Mistmantle Prowler	Humanoid
276247	Lightning	Not specified
276249	Credit	Beast
276250	Credit	Beast
276316	Raul Sweete	Humanoid
276318	Idrieth Mossgrove	Humanoid
276331	Spawn of Grubthor	Non-combat Pet
276401	Nascent Pylon Protector	Elemental
276415	Windshaper Guardian	Humanoid
276416	Windshaper Elementalist	Humanoid
276530	Spirit Wolf	Elemental
276591	Spoogledorf	Humanoid
276595	Dominik Eno	Humanoid
276642	Spectral Wolf	Beast
276730	Swift Stormsaber	Beast
276731	Swift Mistsaber	Beast
276732	Swift Frostsaber	Beast
276734	Swift White Mechanostrider	Mechanical
276735	Swift Yellow Mechanostrider	Mechanical
276736	Swift Green Mechanostrider	Mechanical
276737	Swift Gray Ram	Beast
276740	Cedrik Stonequest	Humanoid
276752	Animated Hammer	Humanoid
276756	Solluna	Humanoid
276779	Swift Brown Ram	Beast
276783	Swift White Ram	Beast
276785	Swift Brown Steed	Beast
276786	Swift Palomino	Beast
276787	Swift White Steed	Beast
276788	Brown Horse	Beast
276789	Pinto	Beast
276790	Chestnut Mare	Beast
276793	Ochre Skeletal Warhorse	Undead
276795	Anya Rince	Humanoid
276796	Green Skeletal Warhorse	Undead
276797	Purple Skeletal Warhorse	Undead
276798	Malus	Humanoid
276799	Gabrandal Matters	Humanoid
276800	Swift Olive Raptor	Beast
276801	Swift Orange Raptor	Beast
276802	Shiro Hobblespark	Humanoid
276803	Swift Blue Raptor	Beast
276804	Deelio	Humanoid
276805	Swift Gray Wolf	Beast
276808	Traveling Adventurer	Humanoid
276809	Red Crystal	Wild Pet
276810	Hungry Patron	Humanoid
276832	Swift Timber Wolf	Beast
276833	Swift Brown Wolf	Beast
276876	Great Brown Kodo	Beast
276877	Great Gray Kodo	Beast
276879	Great White Kodo	Beast
276888	Swift Brown Steed	Beast
276889	Swift White Steed	Beast
276890	Swift Palomino	Beast
276891	Swift Brown Steed	Beast
276892	Swift White Steed	Beast
276893	Swift Palomino	Beast
277024	Jelinek Sharpshear	Humanoid
277037	Donovan Steelbeard	Humanoid
277042	Teuren Vineshade	Humanoid
277055	Edine Sharphorn	Humanoid
277059	Je'lu	Humanoid
277062	Ancelina	Humanoid
277067	Vela El'wyth	Humanoid
277132	Dummy	Mechanical
277151	Kyle the Friendly	Beast
277154	Kyle the Frenzied	Beast
277182	Ahab Wheathoof	Humanoid
277185	Deathstalker Agent	Humanoid
277186	Deathstalker Agent	Humanoid
277187	SI:7 Agent	Humanoid
277188	SI:7 Agent	Humanoid
277205	Dummy Healing	Mechanical
277285	Jamis Nulink	Humanoid
277287	Dwyer	Humanoid
277295	Farmer Bessey	Humanoid
277311	Haggard-Looking Man	Humanoid
277358	[DNT] Invisible Stalker	Not specified
277368	Gevreka	Humanoid
277369	Brenth Arder	Humanoid
277396	Griss Rizzlefizz	Humanoid
277402	Xephos Lehparsi	Humanoid
277410	Cereza Galeforce	Humanoid
277474	Blackmaw Devotee	Humanoid
277490	[DNT] Shivan	Demon
277510	Oliver	Critter
277601	Armor Debuffed Dummy Boss	Mechanical
277611	Twilight Peon	Humanoid
277630	Morok'ra	Beast
277639	Alyz	Humanoid
277640	Daleco Leafbinder	Humanoid
277645	Gray Fox	Beast
277685	Interruptable Spellcaster Dummy	Undead
277689	Drake Ekans	Humanoid
277690	Ze'flaera	Dragonkin
277691	Oghma	Humanoid
277694	Sky Earthtotem	Humanoid
277700	Invisible Stalker	Not specified
277721	Krazore	Humanoid
277723	Jaekal Galeshot	Humanoid
277724	Mattwyn "Q" Pons	Humanoid
277726	Amethryn	Humanoid
277727	Deyrek Duke	Humanoid
277728	Gelia Shardsong	Humanoid
277729	Arcane Elemental	Elemental
277730	Rabid Forest Wolf	Beast
277765	Botika Montes	Humanoid
277766	Angie Cilas	Humanoid
277769	Rown Leaftender	Humanoid
277818	Wormhole	Mechanical
277849	Portable Repair Bot	Mechanical
277860	Ancient Crocolisk	Beast
277864	"Reliable" Mike	Humanoid
277865	Wind	Elemental
277868	Plague Spreader	Undead
277881	Bloodwing Bat	Beast
277882	Foothills Duskbat	Beast
277945	Happy Camper	Humanoid
277968	Adventurer's Tent	Not specified
277981	Aidan's Test Creature DNT	Beast
277985	Spectral Wolf	Beast
277993	Mana Tide Totem IV	Totem
277995	[DNT] Kill Credit:	Not specified
278024	Debug Point	Not specified
278025	Jereman	Beast
278034	[DNT] The Uberfish	Beast
278088	Abigail Lawson	Humanoid
278105	Morty	Critter
278116	Adem Spiresong	Humanoid
278137	Fungal Bloom	Beast
278143	Ironforge Mountaineer	Humanoid
278146	Dun Morogh Mountaineer	Humanoid
278147	Thelsamar Mountaineer	Humanoid
278166	Mountaineer Cornelius	Humanoid
278184	Jank	Humanoid
278185	Gold Rustboot	Humanoid
278188	Stormwind City Guard	Humanoid
278191	Darnassus Sentinel	Humanoid
278192	Ironforge Guard	Humanoid
278193	Tinker Mekkaguard	Humanoid
278194	Orgrimmar Grunt	Humanoid
278195	Bluffwatcher	Humanoid
278198	Deathguard Elite	Humanoid
278208	High Order Mage	Humanoid
278209	Windshaper Shaman	Humanoid
278210	Weeshald Rustboot	Humanoid
278222	Geenkle	Humanoid
278242	Mai'Kyl	Humanoid
278243	Bergrisst	Humanoid
278245	Chief Thunder-Skins	Humanoid
278256	Super Hogger	Humanoid
278268	Credit: Sapta	Not specified
278271	Beta Teleporter	Humanoid
278305	Velician	Beast
278307	Velician	Beast
278308	Ve'han Talongrasp	Humanoid
278309	Credit	Beast
278310	Krol'dok Centurion	Humanoid
278330	Sheep	Critter
278333	Tobyn Leister	Humanoid
278370	Balnazzar	Not specified
278382	Ravaging Storm Elemental	Elemental
278383	Ravaging Quake Elemental	Elemental
278384	Ravaging Flood Elemental	Elemental
278388	Ravaging Drought Elemental	Elemental
278395	Pumpkin	Critter
278644	Warbringer Construct	Elemental
278978	Violet Flames	Not specified
]=]
D.meta = { built = "2026-11-09", quests = 5480, npcs = 15759, iconGroups = 11 }
ns.StudioData = D
