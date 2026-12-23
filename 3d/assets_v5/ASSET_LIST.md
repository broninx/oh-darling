# Asset list, version 5

334 assets in 6 batches. One modeling thread does one batch. `assets.json` has the same data for scripts.

- **Size** is x, y, z in metres in Blender (front to -Y). The kit rejects an asset that differs by more than 6% (buildings and trees: 15%).
- **Tris** is a limit, not a target.
- **Replaces** = the current map uses this id. The new model replaces it, so keep the origin and the direction (see `reference/`).
- **layer** in a note = a separate mesh part, `a.layer("name")` in the kit.

| Batch | Content | Assets | Rooms and buildings | Sum of limits |
|---|---|---|---|---|
| 1 | Homes: 5 room shells, inside doors, beds, storage, home story props | 43 | 5 | 102,200 |
| 2 | Shared furniture: seating, tables, lighting, kitchen, bathroom, house plants | 64 | 0 | 48,950 |
| 3 | Neon Padma, bakery and Lavender & Co: 3 room shells and all their props | 52 | 3 | 105,850 |
| 4 | Town Hall: 4 room shells and all office and archive props | 65 | 4 | 154,250 |
| 5 | Building exteriors (all keep their current id, origin and rotation) | 19 | 19 | 266,000 |
| 6 | Outside: street, market, park, margins, nature, and Roger's shelter inside | 91 | 1 | 107,410 |

## Batch 1: Homes: 5 room shells, inside doors, beds, storage, home story props

| ID | Category | Size (m) | Tris | Places | Replaces | Note |
|---|---|---|---|---|---|---|
| `home_ground` | rooms | 9.4 x 8.9 x 4.3 | 14000 | mc_home | yes | Same plan as now (plans.json). Stairs up on the west wall are part of the shell. Warm white walls, oak planks, pale tile in the kitchen and WC |
| `home_first` | rooms | 9.4 x 8.9 x 3.25 | 14000 | mc_home | yes | Same plan as now. Stair hole with railing, bedroom, bathroom. Large window for the heavy curtains |
| `mayor_interior` | rooms | 10.4 x 8.9 x 3.45 | 14000 | mayor_home |  | Study, bedroom, bathroom, living room. Navy and cream, dark parquet, perfect symmetry |
| `pr_agent_interior` | rooms | 8.4 x 8.4 x 3.25 | 14000 | pr_agent_home |  | Bedroom, dressing office, living room, bathroom. Rose and cream, light planks |
| `contractor_interior` | rooms | 8.9 x 8.4 x 3.25 | 14000 | contractor_home |  | Living room with workshop corner, kitchen, bedroom, bathroom. Olive and raw wood |
| `door_inside_white` | doors | 0.94 x 0.14 x 2.1 | 700 | mc_home, pr_agent_home, mayor_home, contractor_home |  | Leaf + frame, 4 panels, brass knob. Leaf = layer 'leaf', closed |
| `door_inside_wood` | doors | 0.94 x 0.14 x 2.1 | 700 | mc_home, contractor_home, bakery, lavender_co, neon_padma |  | Same as above, walnut, 2 panels |
| `door_front_home` | doors | 1 x 0.18 x 2.2 | 900 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Inside view of a front door: lock, chain, letter slot, small window at the top |
| `stair_railing` | decor | 1 x 0.08 x 0.95 | 500 | mc_home, mayor_home, town_hall_offices |  | 1 m module, repeats along X |
| `bed_double` | beds | 1.75 x 2.1 x 1.05 | 1600 | mc_home |  | Walnut frame, olive cover, 2 pillows, one corner of the cover folded back |
| `bed_double_padded` | beds | 1.8 x 2.15 x 1.25 | 1800 | pr_agent_home |  | High padded headboard, rose velvet, many pillows |
| `bed_four_poster` | beds | 1.9 x 2.2 x 2.1 | 2000 | mayor_home |  | Dark wood, 4 posts, navy cover without one fold |
| `bed_double_plain` | beds | 1.6 x 2.05 x 0.9 | 1400 | contractor_home |  | Rough pine frame, checked wool blanket (big squares) |
| `bedside_table` | tables | 0.45 x 0.42 x 0.55 | 500 | mc_home, contractor_home |  | One drawer, round knob |
| `bedside_table_fancy` | tables | 0.45 x 0.42 x 0.6 | 700 | mayor_home, pr_agent_home |  | Curved legs, brass knob |
| `wardrobe` | storage | 1.3 x 0.6 x 2.05 | 900 | mc_home, contractor_home |  | 2 doors, small gap in one door |
| `wardrobe_mirror` | storage | 1.5 x 0.6 x 2.1 | 1000 | pr_agent_home, mayor_home |  | Mirror doors |
| `dresser` | storage | 1.3 x 0.48 x 0.88 | 900 | mc_home, pr_agent_home, contractor_home |  | 6 drawers, one a little open |
| `bookcase_low` | storage | 1.4 x 0.35 x 0.9 | 1000 | mc_home, pr_agent_home, mayor_home, contractor_home |  | With books as groups of 3 to 6 blocks |
| `bookcase_tall` | storage | 1 x 0.35 x 2.1 | 1800 | mc_home, mayor_home, town_hall_archive, town_hall_offices |  | With books, 2 empty places, 1 small object |
| `bench_bed` | seating | 1.2 x 0.42 x 0.48 | 600 | mc_home, pr_agent_home |  | Soft top, wood legs |
| `desk_home` | tables | 1.3 x 0.62 x 0.76 | 800 | mc_home, contractor_home |  | Two drawers, thin legs |
| `desk_mayor_home` | tables | 1.8 x 0.85 x 0.78 | 1400 | mayor_home |  | Heavy pedestal desk, leather top |
| `vanity_table` | tables | 1.2 x 0.48 x 1.45 | 1200 | pr_agent_home |  | Round mirror with 8 warm bulbs |
| `workbench` | tables | 1.8 x 0.7 x 0.95 | 1500 | contractor_home |  | Vice, tool shelf below, wood dust colour spots |
| `wall_tool_board` | decor | 1.4 x 0.09 x 0.9 | 1200 | contractor_home |  | Hammer, saw, level, wrench: each tool has a painted outline behind it |
| `wall_mirror_tall` | decor | 0.62 x 0.06 x 1.7 | 300 | mc_home, pr_agent_home, mayor_home |  | SENSITIVE OBJECT (GDD). Mirror = layer 'glass' |
| `wall_curtains_open` | decor | 2.6 x 0.2 x 2.45 | 900 | mc_home, mayor_home, pr_agent_home, contractor_home |  | SENSITIVE. Heavy fabric, deep folds, rod with rings |
| `wall_curtains_closed` | decor | 2.6 x 0.2 x 2.45 | 900 | mc_home, mayor_home, pr_agent_home, contractor_home |  | SENSITIVE. Same rod and position as wall_curtains_open |
| `wall_curtain_cafe` | decor | 1 x 0.1 x 0.45 | 300 | mc_home, bakery |  | Half-height kitchen curtain |
| `pill_organizer` | decor | 0.22 x 0.08 x 0.04 | 300 | mc_home |  | 7 lids, one open. Story object |
| `answering_machine` | decor | 0.26 x 0.2 x 0.12 | 400 | mc_home |  | Red light = layer 'light'. Story object |
| `alarm_clock` | decor | 0.12 x 0.07 x 0.15 | 300 | mc_home |  | Two bells |
| `wall_calendar` | decor | 0.3 x 0.02 x 0.42 | 200 | mc_home, bakery |  | One day with a red ring |
| `wall_fridge_papers` | decor | 0.55 x 0.02 x 0.5 | 250 | mc_home |  | Letter, flyer, routine sheet, 4 magnets. |
| `shoe_bench` | storage | 0.9 x 0.36 x 0.45 | 700 | mc_home, contractor_home |  | With 2 pairs of shoes below |
| `wall_coat_rack` | decor | 0.8 x 0.2 x 0.75 | 700 | mc_home, contractor_home, pr_agent_home |  | One coat on it |
| `suitcase_open` | decor | 0.75 x 0.6 x 0.5 | 700 | mc_home, pr_agent_home |  | Not unpacked yet |
| `moving_box` | storage | 0.5 x 0.4 x 0.38 | 250 | mc_home, town_hall_archive, roger_shelter |  | Cardboard, tape, one flap up |
| `wall_award_shelf` | decor | 1.2 x 0.3 x 0.45 | 1000 | mayor_home |  | Trophies in exact order, a small brass pig in the centre |
| `wall_mayor_portrait` | decor | 0.9 x 0.07 x 1.15 | 500 | mayor_home, town_hall_offices |  | Gold frame, simple painted shape of the Mayor in 6 to 10 flat colour pieces |
| `wall_corkboard_dirt` | decor | 1.2 x 0.06 x 0.85 | 700 | pr_agent_home |  | Photos, notes and strings. |
| `model_house` | decor | 0.6 x 0.5 x 0.45 | 700 | contractor_home |  | Unfinished doll house, a gift |

## Batch 2: Shared furniture: seating, tables, lighting, kitchen, bathroom, house plants

| ID | Category | Size (m) | Tris | Places | Replaces | Note |
|---|---|---|---|---|---|---|
| `armchair_reading` | seating | 0.86 x 0.88 x 0.96 | 2000 | mc_home, mayor_home |  | Sample, done |
| `armchair_leather` | seating | 0.9 x 0.88 x 0.95 | 1800 | mayor_home, town_hall_offices |  | Button back, brass nails as one strip |
| `armchair_velvet` | seating | 0.8 x 0.78 x 0.8 | 1600 | pr_agent_home, neon_padma |  | Round shell back, plum or rose |
| `sofa_two_seat` | seating | 1.7 x 0.88 x 0.85 | 2000 | mc_home, pr_agent_home |  | 2 seat cushions, 1 loose cushion, short legs |
| `sofa_three_seat` | seating | 2.15 x 0.92 x 0.85 | 2000 | mayor_home |  | Straight, formal, navy |
| `sofa_old` | seating | 1.8 x 0.9 x 0.82 | 1800 | contractor_home |  | Soft, low in the middle, folded blanket on the arm |
| `stool_wood` | seating | 0.36 x 0.36 x 0.46 | 400 | mc_home, contractor_home, bakery, lavender_co |  | Round seat |
| `chair_dining` | seating | 0.45 x 0.48 x 0.9 | 900 | mc_home, contractor_home |  | Curved back rail, 3 slats |
| `chair_dining_padded` | seating | 0.5 x 0.55 x 1 | 1000 | mayor_home, pr_agent_home |  | Padded seat and back |
| `chair_desk` | seating | 0.6 x 0.6 x 1 | 1100 | mc_home, pr_agent_home, contractor_home |  | 5 feet with wheels, fabric seat |
| `table_dining_round` | tables | 1 x 1 x 0.76 | 700 | mc_home, pr_agent_home |  | One central leg |
| `table_dining_long` | tables | 1.9 x 0.95 x 0.76 | 800 | mayor_home, contractor_home |  |  |
| `coffee_table` | tables | 1.1 x 0.6 x 0.42 | 600 | mc_home, contractor_home |  | One book and one cup are separate assets, not here |
| `coffee_table_glass` | tables | 1.1 x 0.65 x 0.4 | 500 | pr_agent_home, mayor_home |  | Glass top, brass frame |
| `side_table` | tables | 0.42 x 0.42 x 0.52 | 400 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Round top |
| `console_table` | tables | 1 x 0.35 x 0.8 | 700 | mc_home, mayor_home, pr_agent_home |  |  |
| `rug_round` | decor | 1.8 x 1.8 x 0.02 | 400 | mc_home, pr_agent_home |  | 2 colour rings |
| `rug_rectangle` | decor | 2.4 x 1.7 x 0.02 | 500 | mc_home, contractor_home |  | Border + field, short fringe |
| `rug_persian` | decor | 2.8 x 2 x 0.02 | 900 | mayor_home, town_hall_archive, lavender_co |  | Big simple pattern, no thin lines |
| `floor_lamp` | lighting | 0.42 x 0.42 x 1.65 | 800 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Sample, done |
| `table_lamp` | lighting | 0.28 x 0.28 x 0.45 | 500 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Fabric shade, ceramic base |
| `desk_lamp` | lighting | 0.25 x 0.42 x 0.48 | 600 | mc_home, contractor_home, town_hall_offices, town_hall_archive |  | Metal arm |
| `ceiling_lamp_shade` | lighting | 0.5 x 0.5 x 0.8 | 400 | mc_home, pr_agent_home, contractor_home |  | Origin at the ceiling |
| `ceiling_chandelier` | lighting | 0.9 x 0.9 x 1 | 1800 | mayor_home, town_hall_offices |  | 8 arms |
| `wall_sconce` | lighting | 0.18 x 0.2 x 0.32 | 350 | mayor_home, town_hall_offices, pr_agent_home |  |  |
| `kitchen_counter` | kitchen | 0.6 x 0.62 x 0.9 | 500 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Module 0.6 m, repeats along X. Sage doors, wood top, back at +Y |
| `kitchen_counter_corner` | kitchen | 0.95 x 0.95 x 0.9 | 500 | mc_home, mayor_home, pr_agent_home, contractor_home |  |  |
| `kitchen_sink` | kitchen | 0.8 x 0.62 x 1.15 | 900 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Counter module with sink and tap |
| `kitchen_stove` | kitchen | 0.6 x 0.64 x 0.92 | 900 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Hob and oven, 4 burners |
| `wall_kitchen_cabinet` | kitchen | 0.8 x 0.34 x 0.7 | 400 | mc_home, mayor_home, pr_agent_home, contractor_home |  | 2 doors |
| `fridge` | kitchen | 0.72 x 0.7 x 1.8 | 700 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Round 50s corners. Door = layer 'door' |
| `kettle` | kitchen | 0.24 x 0.17 x 0.24 | 400 | mc_home, contractor_home, neon_padma |  |  |
| `dish_rack` | kitchen | 0.42 x 0.3 x 0.22 | 700 | mc_home, contractor_home |  | 3 plates, 1 cup |
| `pots_set` | kitchen | 0.55 x 0.3 x 0.28 | 600 | mc_home, mayor_home, contractor_home |  | 2 pots, 1 pan |
| `mug` | kitchen | 0.12 x 0.09 x 0.1 | 250 | mc_home, contractor_home, town_hall_offices, bakery, lavender_co, town_hall_archive |  |  |
| `plate_meal` | kitchen | 0.26 x 0.26 x 0.05 | 350 | mc_home, neon_padma, mayor_home |  | Food as 3 to 4 simple shapes |
| `watering_can` | decor | 0.36 x 0.16 x 0.26 | 450 | mc_home, lavender_co, town |  |  |
| `toilet` | bathroom | 0.4 x 0.66 x 0.8 | 900 | mc_home, mayor_home, pr_agent_home, contractor_home, neon_padma |  |  |
| `sink_bathroom` | bathroom | 0.6 x 0.46 x 0.9 | 800 | mc_home, mayor_home, pr_agent_home, contractor_home, neon_padma |  | Cabinet below, tap |
| `bathtub` | bathroom | 1.7 x 0.78 x 0.6 | 1200 | mc_home, mayor_home, pr_agent_home |  | Free-standing, rolled rim |
| `shower` | bathroom | 0.9 x 0.9 x 2.05 | 700 | contractor_home, pr_agent_home |  | Glass on 2 sides |
| `wall_bathroom_cabinet` | bathroom | 0.55 x 0.17 x 0.65 | 350 | mc_home, mayor_home, pr_agent_home, contractor_home |  | SENSITIVE. Mirror door = layer 'door' |
| `wall_towel_rail` | bathroom | 0.6 x 0.1 x 0.5 | 350 | mc_home, mayor_home, pr_agent_home, contractor_home |  | Origin like a wall asset |
| `laundry_basket` | bathroom | 0.42 x 0.42 x 0.55 | 500 | mc_home, pr_agent_home, contractor_home |  |  |
| `plant_monstera` | plants | 0.95 x 0.95 x 1.15 | 1600 | mc_home, pr_agent_home, neon_padma, town_hall_offices |  | 8 to 10 large leaves, terracotta pot |
| `plant_snake` | plants | 0.3 x 0.3 x 0.75 | 600 | mc_home, mayor_home, pr_agent_home, town_hall_offices |  | Stiff vertical leaves |
| `plant_fern` | plants | 0.65 x 0.65 x 0.5 | 1400 | mc_home, neon_padma, lavender_co |  | Hanging leaves |
| `plant_rubber_tree` | plants | 0.8 x 0.8 x 1.6 | 1500 | mc_home, mayor_home, town_hall_offices |  |  |
| `plant_succulent` | plants | 0.16 x 0.16 x 0.16 | 350 | mc_home, pr_agent_home, lavender_co |  |  |
| `plant_ivy_pot` | plants | 0.35 x 0.35 x 0.45 | 900 | mc_home, bakery, lavender_co |  | Falls over the edge of a shelf |
| `plant_wilted` | plants | 0.5 x 0.5 x 0.55 | 700 | mc_home, contractor_home, roger_shelter |  | For the days with no care |
| `plant_bench` | plants | 1.1 x 0.32 x 0.45 | 400 | mc_home |  | Wood bench for 3 pots |
| `books_stack` | decor | 0.26 x 0.2 x 0.2 | 300 | mc_home, town_hall_archive, pr_agent_home, mayor_home |  | 5 books, not aligned |
| `books_row` | decor | 0.6 x 0.2 x 0.27 | 350 | mc_home, town_hall_archive, mayor_home, town_hall_offices |  | 10 to 12 books, 2 lean |
| `cushion_loose` | decor | 0.42 x 0.16 x 0.42 | 250 | mc_home, pr_agent_home, mayor_home, neon_padma |  |  |
| `television_old` | decor | 0.7 x 0.48 x 0.75 | 700 | mc_home, contractor_home |  | With a small stand |
| `radio_old` | decor | 0.36 x 0.16 x 0.24 | 350 | mc_home, contractor_home, roger_shelter |  |  |
| `telephone` | decor | 0.24 x 0.2 x 0.14 | 500 | mc_home, town_hall_offices, mayor_home, town_hall_archive |  | Handset = layer 'handset' |
| `wall_clock` | decor | 0.34 x 0.06 x 0.34 | 400 | mc_home, town_hall_offices, bakery, town_hall_archive |  | Hands = layer 'hands', both at 12 |
| `wall_painting_landscape` | decor | 0.9 x 0.05 x 0.65 | 400 | mc_home, mayor_home, neon_padma |  | 6 to 8 flat colour pieces |
| `wall_painting_small` | decor | 0.38 x 0.04 x 0.5 | 300 | mc_home, pr_agent_home, contractor_home, lavender_co |  |  |
| `wall_photo_group` | decor | 0.95 x 0.04 x 0.65 | 500 | mc_home, pr_agent_home, contractor_home |  | 5 frames |
| `fireplace` | decor | 1.5 x 0.45 x 1.2 | 1200 | mayor_home, contractor_home |  | Fire glow = layer 'fire'. Back at +Y |
| `waste_bin` | decor | 0.28 x 0.28 x 0.34 | 250 | mc_home, town_hall_offices, pr_agent_home, town_hall_archive |  |  |

## Batch 3: Neon Padma, bakery and Lavender & Co: 3 room shells and all their props

| ID | Category | Size (m) | Tris | Places | Replaces | Note |
|---|---|---|---|---|---|---|
| `pub_interior` | rooms | 14.8 x 18.8 x 3.95 | 20000 | neon_padma | yes | Same plan as now, straight walls. Warm wood, ochre and teal. Sites for bar, lounge, tables, WC, store. Mosaic path in the floor |
| `bakery_interior` | rooms | 7.4 x 8.4 x 3.25 | 14000 | bakery |  | Sample, done |
| `lavender_interior` | rooms | 7.4 x 8.4 x 3.25 | 14000 | lavender_co |  | Tea, soap and flower shop. Lavender and cream walls, light planks, large window to the east |
| `door_shop_glass` | doors | 1 x 0.2 x 2.2 | 1000 | bakery, lavender_co |  | Glass leaf (layer 'leaf'), bell at the top, OPEN/CLOSED sign |
| `door_pub` | doors | 1.3 x 0.2 x 2.3 | 1200 | neon_padma |  | Double, carved wood, coloured glass lotus |
| `bar_counter` | bar | 1.6 x 0.75 x 1.1 | 1000 | neon_padma |  | Module 1.6 m, repeats along X. Front with teal tiles, brass foot rail |
| `bar_counter_end` | bar | 0.9 x 0.75 x 1.1 | 900 | neon_padma |  | Round end |
| `bar_back_shelf` | bar | 1.6 x 0.45 x 2.3 | 2000 | neon_padma |  | Module. Bottles as groups, mirror behind, warm strip = layer 'neon' |
| `banyan_tree` | bar | 3.8 x 2 x 3.3 | 6000 | neon_padma |  | Hero object behind the bar: wide trunk, hanging roots, leaves. Trunk and leaves are 2 layers |
| `bar_stool` | seating | 0.4 x 0.4 x 0.78 | 700 | neon_padma |  | Round seat, foot ring |
| `beer_taps` | bar | 0.6 x 0.22 x 0.45 | 600 | neon_padma |  | 3 brass taps |
| `coffee_machine` | bar | 0.75 x 0.5 x 0.52 | 1000 | neon_padma, bakery |  | Copper and steel |
| `cash_register` | shop | 0.38 x 0.4 x 0.36 | 700 | neon_padma, bakery, lavender_co |  | Old mechanical type |
| `cocktail_glasses` | bar | 0.4 x 0.26 x 0.2 | 600 | neon_padma |  | 3 different glasses |
| `bottle_group` | bar | 0.42 x 0.2 x 0.34 | 600 | neon_padma, roger_shelter |  | 5 bottles |
| `tea_jars` | shop | 0.6 x 0.2 x 0.26 | 600 | neon_padma, lavender_co |  | 4 jars with labels |
| `tea_set` | kitchen | 0.4 x 0.3 x 0.2 | 700 | neon_padma, lavender_co, mc_home |  | Pot, 2 cups, tray |
| `apothecary_cabinet` | storage | 1.6 x 0.45 x 2.1 | 2000 | neon_padma, lavender_co |  | Dadima's cabinet: 24 small drawers, herbs on top |
| `shrine_small` | decor | 0.6 x 0.4 x 0.85 | 1300 | neon_padma |  | Small home shrine: arch, candle, flowers. Respectful, no caricature |
| `table_cafe_round` | tables | 0.72 x 0.72 x 0.75 | 700 | neon_padma, town |  | Coloured top, iron leg |
| `table_pub_long` | tables | 2.2 x 0.85 x 0.76 | 900 | neon_padma |  | Thick wood |
| `chair_cafe` | seating | 0.44 x 0.48 x 0.88 | 900 | neon_padma, town |  | Curved wood back |
| `bench_pub_padded` | seating | 1.8 x 0.6 x 1 | 900 | neon_padma |  | Along a wall |
| `lotus_lounge` | seating | 2.6 x 2.6 x 0.95 | 3000 | neon_padma |  | Round sofa, back made of lotus petals |
| `floor_cushion` | seating | 0.6 x 0.6 x 0.2 | 350 | neon_padma |  |  |
| `wall_mandala_a` | decor | 1.3 x 0.08 x 1.3 | 1800 | neon_padma |  | Painted wood by day. Neon lines = layer 'neon' |
| `wall_mandala_b` | decor | 1 x 0.08 x 1 | 1500 | neon_padma |  | Same rule, other pattern |
| `wall_mandala_c` | decor | 0.8 x 0.08 x 0.8 | 2000 | neon_padma |  | Same rule, other pattern |
| `ceiling_glass_lamp_a` | lighting | 0.32 x 0.32 x 1.1 | 600 | neon_padma |  | Coloured glass drop, warm bulb |
| `ceiling_glass_lamp_b` | lighting | 0.4 x 0.4 x 0.9 | 700 | neon_padma |  | Wide moroccan shape |
| `ceiling_glass_lamp_c` | lighting | 0.24 x 0.24 x 1.4 | 500 | neon_padma |  | Small ball |
| `menu_board` | shop | 0.65 x 0.55 x 1.1 | 400 | neon_padma, bakery, town |  | A-shape, chalk marks, no readable text |
| `guitar_corner` | decor | 0.9 x 0.8 x 1.15 | 1300 | neon_padma |  | Guitar on a stand, small amplifier |
| `bakery_counter` | shop | 2 x 0.8 x 1.3 | 1300 | bakery |  | Glass display with 2 shelves |
| `bakery_wall_shelf` | shop | 2 x 0.4 x 2.1 | 2400 | bakery |  | Bread in baskets |
| `bakery_oven` | kitchen | 1.5 x 1.1 x 1.9 | 1400 | bakery |  | Brick and iron, fire = layer 'fire' |
| `dough_table` | kitchen | 1.6 x 0.8 x 0.9 | 900 | bakery |  | Flour, dough, rolling pin |
| `flour_sacks` | shop | 0.9 x 0.6 x 0.7 | 600 | bakery |  | 3 sacks |
| `bread_basket` | shop | 0.5 x 0.36 x 0.3 | 900 | bakery, town |  |  |
| `bread_loaves` | shop | 0.55 x 0.35 x 0.16 | 700 | bakery, town |  | 3 loaves |
| `cake_stand` | shop | 0.3 x 0.3 x 0.36 | 600 | bakery, neon_padma |  | Pie under a glass cover |
| `baker_rack` | shop | 0.7 x 0.55 x 1.7 | 1300 | bakery |  | Trays with pastry |
| `mixer_floor` | kitchen | 0.55 x 0.75 x 1.25 | 1000 | bakery |  |  |
| `lavender_counter` | shop | 1.8 x 0.7 x 0.95 | 1000 | lavender_co |  | Paper roll, ribbon |
| `lavender_shelf` | shop | 1.6 x 0.4 x 2 | 2200 | lavender_co |  | Soap, candles, oil bottles in exact rows |
| `lavender_table_display` | shop | 1.2 x 1.2 x 1.1 | 1800 | lavender_co |  | Round, 3 levels of products |
| `lavender_bundle` | shop | 0.25 x 0.2 x 0.45 | 700 | lavender_co, town |  |  |
| `lavender_crate` | shop | 0.6 x 0.4 x 0.5 | 1400 | lavender_co, town |  | Wood crate full of lavender |
| `ceiling_dried_flowers` | decor | 1.2 x 0.4 x 0.7 | 1500 | lavender_co, neon_padma |  | Bunches on a wood bar |
| `soap_stack` | shop | 0.35 x 0.25 x 0.16 | 350 | lavender_co |  |  |
| `flower_buckets` | shop | 0.9 x 0.5 x 0.75 | 1800 | lavender_co, town |  | 3 zinc buckets |
| `gift_boxes` | shop | 0.5 x 0.4 x 0.35 | 350 | lavender_co, pr_agent_home, mayor_home |  |  |

## Batch 4: Town Hall: 4 room shells and all office and archive props

| ID | Category | Size (m) | Tris | Places | Replaces | Note |
|---|---|---|---|---|---|---|
| `hall_ground` | rooms | 20.5 x 14.6 x 3.75 | 24000 | town_hall_offices | yes | Same plan as now. Entrance, main stairs (in the shell), wedding room, office of smiles, town model room. Marble checker, navy base, oxblood line |
| `hall_first` | rooms | 20.5 x 14.6 x 3.75 | 22000 | town_hall_offices | yes | Same plan as now. Open office, meeting room, PR agent office, planning room |
| `hall_second` | rooms | 20.5 x 14.6 x 3.75 | 22000 | town_hall_offices | yes | Same plan as now. Council, Mayor's office, dressing room. Big clock wall |
| `hall_archive` | rooms | 20.5 x 14.6 x 4.2 | 22000 | town_hall_archive | yes | Same plan as now. Old basement: grey plaster with damp marks, worn stone, wood gallery and spiral stair in the shell, small high windows |
| `door_hall_double` | doors | 2 x 0.25 x 2.7 | 1400 | town_hall_offices |  | Oxblood, brass panels |
| `door_hall_office` | doors | 1 x 0.18 x 2.3 | 800 | town_hall_offices |  | Glass top half, name plate |
| `door_archive` | doors | 1.05 x 0.2 x 2.1 | 800 | town_hall_archive |  | Iron and wood, heavy |
| `column_marble` | decor | 0.55 x 0.55 x 3.4 | 900 | town_hall_offices |  |  |
| `desk_office` | office | 1.5 x 0.75 x 0.76 | 900 | town_hall_offices |  | White side panels, wood top |
| `desk_mayor` | office | 2.3 x 1.1 x 0.8 | 1800 | town_hall_offices |  | Dark, large, carved front |
| `desk_archivist` | office | 1.9 x 0.9 x 1.2 | 1800 | town_hall_archive |  | Raised back with small drawers. The player's workplace |
| `chair_office` | seating | 0.6 x 0.6 x 1 | 1100 | town_hall_offices |  | Navy |
| `chair_mayor` | seating | 0.8 x 0.8 x 1.45 | 1500 | town_hall_offices |  | Throne-like, oxblood leather, brass |
| `chair_archivist` | seating | 0.58 x 0.58 x 0.95 | 1000 | town_hall_archive |  | Old wood, turning |
| `chair_council` | seating | 0.55 x 0.55 x 0.95 | 900 | town_hall_offices |  |  |
| `chair_wedding` | seating | 0.45 x 0.48 x 0.95 | 800 | town_hall_offices |  | White, ribbon |
| `bench_waiting` | seating | 1.8 x 0.55 x 0.85 | 900 | town_hall_offices, town_hall_archive |  |  |
| `council_desk_curved` | office | 2.6 x 1.5 x 0.95 | 1200 | town_hall_offices |  | One segment of 45 degrees, inside radius 3.0 m. 4 segments make a half circle. Origin at the centre of the base |
| `council_podium` | office | 0.8 x 0.6 x 1.15 | 800 | town_hall_offices |  | Microphone, brass sun |
| `meeting_table_oval` | office | 3.4 x 1.6 x 0.76 | 1200 | town_hall_offices |  |  |
| `reception_counter` | office | 3 x 0.75 x 1.1 | 1300 | town_hall_offices |  | Office of smiles: brass bars |
| `rope_post` | office | 0.32 x 0.32 x 1 | 400 | town_hall_offices |  |  |
| `rope_section` | office | 1.2 x 0.06 x 0.35 | 300 | town_hall_offices |  | Rope only, hangs between 2 posts. Origin at the floor, rope at 0.6 to 0.9 m |
| `filing_cabinet` | archive | 0.48 x 0.62 x 1.35 | 700 | town_hall_offices, town_hall_archive |  | 4 drawers, one open 10 cm |
| `filing_cabinet_red` | archive | 0.48 x 0.62 x 1.35 | 700 | town_hall_offices |  |  |
| `archive_shelf` | archive | 2 x 0.55 x 2.2 | 2600 | town_hall_archive |  | Metal, module. Boxes and folders as groups, some gaps |
| `archive_shelf_empty` | archive | 2 x 0.55 x 2.2 | 700 | town_hall_archive |  |  |
| `archive_shelf_small` | archive | 1.2 x 0.45 x 1.5 | 1500 | town_hall_archive |  |  |
| `card_catalog` | archive | 1.4 x 0.5 x 1.35 | 2200 | town_hall_archive |  | 40 small drawers, 2 open |
| `archive_box` | archive | 0.32 x 0.42 x 0.27 | 250 | town_hall_archive |  |  |
| `archive_box_open` | archive | 0.32 x 0.42 x 0.34 | 400 | town_hall_archive |  | Papers visible |
| `archive_box_17` | archive | 0.32 x 0.42 x 0.27 | 300 | town_hall_archive |  | Story object: a red label |
| `paper_stack` | archive | 0.3 x 0.35 x 0.18 | 300 | town_hall_archive, town_hall_offices, roger_shelter |  |  |
| `folder_open` | office | 0.45 x 0.32 x 0.03 | 200 | town_hall_archive, town_hall_offices |  |  |
| `name_list` | office | 0.23 x 0.32 x 0.02 | 150 | town_hall_archive, town_hall_offices |  | Story object |
| `archive_table` | archive | 2 x 1 x 0.76 | 900 | town_hall_archive |  | Large reading table, worn |
| `archive_trolley` | archive | 0.9 x 0.5 x 1 | 1100 | town_hall_archive |  | With books |
| `archive_ladder` | archive | 0.5 x 0.9 x 2.2 | 700 | town_hall_archive |  |  |
| `map_cabinet` | archive | 1.2 x 0.9 x 0.95 | 1000 | town_hall_archive |  | Flat drawers |
| `wall_corkboard_archive` | archive | 1.6 x 0.08 x 1.1 | 900 | town_hall_archive |  | Papers and a red string |
| `wall_pipes` | archive | 3 x 0.25 x 0.6 | 700 | town_hall_archive |  |  |
| `cage_wall` | archive | 2 x 0.08 x 2.3 | 900 | town_hall_archive |  | Wire wall module: thick bars, 8 cm step |
| `typewriter` | office | 0.38 x 0.36 x 0.24 | 900 | town_hall_archive, town_hall_offices |  |  |
| `computer_old` | office | 0.48 x 0.52 x 0.45 | 900 | town_hall_offices, town_hall_archive |  | Screen = layer 'screen' |
| `printer_office` | office | 0.6 x 0.6 x 1.05 | 800 | town_hall_offices |  |  |
| `water_cooler` | office | 0.34 x 0.36 x 1.25 | 600 | town_hall_offices |  |  |
| `stamp_set` | office | 0.24 x 0.12 x 0.16 | 350 | town_hall_offices, town_hall_archive |  |  |
| `desk_set` | office | 0.5 x 0.3 x 0.14 | 500 | town_hall_offices, mayor_home |  | Pen holder, small tray, name plate |
| `town_model` | office | 3.6 x 2.6 x 1.1 | 6000 | town_hall_offices |  | Table with the town: 14 simple houses, square, park. The market is larger than it is |
| `drafting_table` | office | 1.4 x 0.95 x 1.15 | 900 | town_hall_offices |  |  |
| `plan_rolls` | office | 0.4 x 0.4 x 0.95 | 500 | town_hall_offices, contractor_home |  | In a bucket |
| `flag_stand` | decor | 0.5 x 0.5 x 2.3 | 600 | town_hall_offices |  | Oxblood and gold |
| `topiary_pot` | plants | 0.7 x 0.7 x 1.5 | 900 | town_hall_offices, mayor_home |  | 3 cubes with round corners, no loose leaf |
| `bust_mayor` | decor | 0.45 x 0.4 x 1.7 | 1500 | town_hall_offices |  | On a base, simple head |
| `wall_medallion_sun` | decor | 1 x 0.1 x 1 | 900 | town_hall_offices |  | Sun rays. Later an Echo (Freyr) |
| `wall_clock_hall_giant` | decor | 2.4 x 0.3 x 2.4 | 2000 | town_hall_offices |  | Hands = layer 'hands'. |
| `wedding_arch` | decor | 2.2 x 0.6 x 2.3 | 3000 | town_hall_offices |  | White and rose flowers |
| `throne_wedding` | seating | 0.75 x 0.7 x 1.4 | 1300 | town_hall_offices |  |  |
| `wardrobe_rail_suits` | storage | 1.8 x 0.6 x 1.75 | 1600 | town_hall_offices |  | 12 navy suits, all the same |
| `wall_mirror_triple` | decor | 1.8 x 0.35 x 1.9 | 600 | town_hall_offices |  |  |
| `trophy_cabinet` | storage | 1.4 x 0.45 x 1.9 | 1500 | town_hall_offices, mayor_home |  |  |
| `balloon_group` | decor | 0.8 x 0.8 x 1.9 | 1000 | town_hall_offices |  | PR office |
| `camera_tripod` | office | 0.7 x 0.7 x 1.5 | 700 | town_hall_offices |  |  |
| `ring_light` | lighting | 0.6 x 0.5 x 1.7 | 600 | town_hall_offices, pr_agent_home |  |  |
| `notice_board_smiles` | office | 1.2 x 0.5 x 1.7 | 600 | town_hall_offices |  | Posters with smiles, no readable text |

## Batch 5: Building exteriors (all keep their current id, origin and rotation)

| ID | Category | Size (m) | Tris | Places | Replaces | Note |
|---|---|---|---|---|---|---|
| `home_mc` | buildings | 9.7 x 13.5 x 11.1 | 14000 | town | yes | Home of the MC. Dusty blue door, cream trim, low garden wall |
| `home_hs_n1` | buildings | 12.5 x 9.3 x 10.8 | 14000 | town | yes | Home of the MAYOR. The most perfect: symmetric windows, white fence, brass details, topiary spots |
| `home_cl_1` | buildings | 11.3 x 13.7 x 10.8 | 14000 | town | yes | Home of the PR AGENT. Rose door, flower boxes, elegant porch |
| `home_sr_1` | buildings | 14.2 x 11.2 x 11.1 | 14000 | town | yes | Home of the HEAD CONTRACTOR. Solid timber porch, one repair in progress behind the house |
| `home_cl_2` | buildings | 8.5 x 13.4 x 11.1 | 14000 | town | yes | Neighbour |
| `home_hs_s1` | buildings | 14.7 x 13.6 x 10.5 | 14000 | town | yes | Neighbour |
| `home_hs_s2` | buildings | 15.4 x 13.9 x 10.8 | 14000 | town | yes | Neighbour |
| `home_sr_2` | buildings | 13.6 x 12.6 x 10.5 | 14000 | town | yes | Neighbour |
| `home_sr_e1` | buildings | 13.8 x 10.6 x 11.1 | 14000 | town | yes | Neighbour |
| `home_sr_e2` | buildings | 13.3 x 11 x 10.5 | 14000 | town | yes | Neighbour |
| `bakery` | buildings | 13.7 x 9.8 x 11.2 | 14000 | town | yes | Shop front to the east, oxblood and cream awning, bread sign |
| `store_a` | buildings | 12.6 x 12.2 x 11.2 | 14000 | town | yes | LAVENDER & CO. Lavender shop front, flower shelf outside, cream awning |
| `coffee` | buildings | 16.2 x 10.4 x 12.2 | 14000 | town | yes | Coffee shop, exterior only. Dark green front |
| `store_b` | buildings | 9.6 x 9.8 x 9.9 | 12000 | town | yes | Grocery, exterior only. Mustard front |
| `neon_padma` | buildings | 17.9 x 21.3 x 13.6 | 24000 | town | yes | Teal and wood ground floor, large amber windows. Sign letters and lotus = layer 'neon' |
| `town_hall` | buildings | 22.2 x 20 x 25.8 | 30000 | town | yes | Portico, clock tower, gold dome. Clock hands = layer 'hands'. Sandblasted, exact |
| `roger_shelter` | buildings | 9.8 x 9.1 x 2.9 | 12000 | town | yes | Pallets, corrugated metal, tarps, doors as walls. Nothing is parallel |
| `shed` | buildings | 4.8 x 5.7 x 2.6 | 3000 | town | yes |  |
| `shed_2` | buildings | 4.7 x 6.7 x 2.6 | 3000 | town | yes |  |

## Batch 6: Outside: street, market, park, margins, nature, and Roger's shelter inside

| ID | Category | Size (m) | Tris | Places | Replaces | Note |
|---|---|---|---|---|---|---|
| `shelter_interior` | rooms | 5.4 x 4.4 x 2.9 | 12000 | roger_shelter | yes | Same plan as now. Wall made of planks, sheets and doors with different tones. Mud, cardboard and carpet floor |
| `bench` | street | 0.46 x 1.8 x 0.85 | 900 | town | yes | KEEP the direction: long side on Y. Iron sides, olive slats |
| `street_lamp` | street | 0.42 x 0.42 x 4.3 | 900 | town | yes | Lamp head = glow material, SOCKET light_1 |
| `fountain` | street | 4.9 x 4.9 x 1.9 | 6100 | town | yes | Water = layer 'water' |
| `litter_bin` | street | 0.45 x 0.45 x 0.95 | 500 | town |  | Clean, brass ring |
| `planter_box` | street | 1.2 x 0.5 x 0.8 | 1200 | town |  | Exact flowers |
| `flower_bed` | street | 2 x 1 x 0.4 | 1500 | town |  |  |
| `post_box` | street | 0.5 x 0.45 x 1.3 | 600 | town |  |  |
| `sign_post` | street | 0.9 x 0.9 x 2.6 | 700 | town |  | 3 arrows, no readable text |
| `notice_board_town` | street | 1.6 x 0.4 x 2 | 800 | town |  | Harvest festival posters |
| `cafe_set` | street | 1.9 x 1.4 x 2.4 | 1600 | town |  | Table, 2 chairs, sun umbrella |
| `bollard` | street | 0.2 x 0.2 x 0.9 | 250 | town |  |  |
| `fence_white` | street | 2 x 0.08 x 0.95 | 500 | town |  | Module 2 m |
| `fence_iron` | street | 2 x 0.08 x 1.2 | 700 | town |  | Module 2 m |
| `garden_wall` | street | 2 x 0.3 x 0.75 | 300 | town |  | Module 2 m |
| `bicycle` | vehicles | 1.75 x 0.55 x 1.05 | 1800 | town |  |  |
| `mayor_car` | vehicles | 5 x 2.1 x 1.45 | 4000 | town | yes | Long 60s car, navy and chrome. Wheels = layer 'wheels' |
| `wall_car_paint_mark` | vehicles | 0.6 x 0.04 x 0.6 | 100 | town |  | Red spray paint for the car, thin separate part. |
| `harvest_flyer` | market | 0.44 x 0.43 x 0.01 | 60 | town | yes |  |
| `spray_can` | market | 0.19 x 0.15 x 0.07 | 150 | town | yes | Lies on its side |
| `wall_harvest_banner` | market | 3 x 0.1 x 0.7 | 900 | town, town_hall_offices |  | Origin like a wall asset |
| `bunting_string` | market | 4 x 0.1 x 0.7 | 700 | town |  | Between 2 points at 3 m height, origin at the floor |
| `market_stall_1` | market | 3.1 x 2.2 x 2.6 | 2600 | town | yes | Fruit. Oxblood and cream roof |
| `market_stall_2` | market | 3.2 x 2.5 x 2.6 | 2600 | town | yes | Vegetables. Olive roof |
| `market_stall_3` | market | 3.1 x 2.2 x 2.6 | 2600 | town | yes | Bread and pies. Mustard roof |
| `market_stall_4` | market | 3.5 x 3 x 2.6 | 2600 | town | yes | Honey, jam, cheese. Dusty blue roof |
| `market_stall_5` | market | 3.5 x 3.2 x 2.6 | 2600 | town | yes | Flowers and lavender. Lavender roof |
| `crate_apples` | market | 0.6 x 0.4 x 0.32 | 700 | town, bakery |  |  |
| `crate_vegetables` | market | 0.6 x 0.4 x 0.34 | 900 | town |  |  |
| `crate_pumpkins` | market | 0.8 x 0.6 x 0.45 | 700 | town |  |  |
| `cheese_wheels` | market | 0.5 x 0.4 x 0.3 | 400 | town |  |  |
| `honey_jars` | market | 0.45 x 0.25 x 0.2 | 500 | town, lavender_co |  |  |
| `hay_bale` | market | 1 x 0.5 x 0.45 | 400 | town |  |  |
| `hand_cart` | market | 1.7 x 0.9 x 1 | 1400 | town |  |  |
| `truffle_stand` | market | 1.4 x 0.8 x 1.7 | 1600 | town |  | Black truffles under glass, very expensive |
| `playground_base` | park | 10.6 x 8.9 x 0.3 | 500 | town | yes |  |
| `slide` | park | 3.1 x 1.4 x 2.3 | 1400 | town | yes |  |
| `swings` | park | 3.3 x 1.9 x 2.5 | 1100 | town | yes | Each seat = 1 layer |
| `spring_rider` | park | 0.85 x 0.51 x 0.83 | 700 | town | yes | A pig |
| `sandbox` | park | 2.4 x 2 x 0.35 | 400 | town |  |  |
| `topiary` | park | 1 x 1 x 1.35 | 500 | town | yes |  |
| `hedge_1` | park | 14 x 2.5 x 1.1 | 1200 | town | yes | Exact edges, small round corners |
| `hedge_2` | park | 2.7 x 7 x 1.1 | 900 | town | yes |  |
| `hedge_3` | park | 5.1 x 1.5 x 0.9 | 700 | town | yes |  |
| `hedge_4` | park | 5.1 x 1.5 x 0.9 | 700 | town | yes |  |
| `hedge_5` | park | 4.1 x 1.5 x 0.8 | 600 | town | yes |  |
| `hedge_6` | park | 4.1 x 1.8 x 0.8 | 600 | town | yes |  |
| `tree_1` | nature | 4.2 x 4.5 x 6.3 | 1500 | town | yes | Town trees 1 to 8: round, cut, 4 to 6 large leaf masses. The trunk stays at the origin |
| `tree_2` | nature | 5.1 x 7.5 x 6.6 | 1500 | town | yes |  |
| `tree_3` | nature | 5 x 3.8 x 6.3 | 1500 | town | yes |  |
| `tree_4` | nature | 4.1 x 4.7 x 6.9 | 1500 | town | yes |  |
| `tree_5` | nature | 3.5 x 5.5 x 6.6 | 1500 | town | yes |  |
| `tree_6` | nature | 5.1 x 4.1 x 6.6 | 1500 | town | yes |  |
| `tree_7` | nature | 4 x 6.9 x 6.8 | 1500 | town | yes |  |
| `tree_8` | nature | 5.4 x 4 x 6.8 | 1500 | town | yes |  |
| `hill_tree_1` | nature | 4.4 x 4.8 x 5.6 | 400 | town | yes | Hill trees 1 to 6: background, wilder shape |
| `hill_tree_2` | nature | 2.9 x 2.5 x 5.7 | 400 | town | yes |  |
| `hill_tree_3` | nature | 5.3 x 5.6 x 6.7 | 400 | town | yes |  |
| `hill_tree_4` | nature | 4.2 x 3.6 x 7.9 | 400 | town | yes |  |
| `hill_tree_5` | nature | 3.8 x 3.7 x 5.8 | 400 | town | yes |  |
| `hill_tree_6` | nature | 3.9 x 3.8 x 6.4 | 400 | town | yes |  |
| `bush_1` | nature | 1.2 x 1 x 0.85 | 300 | town | yes |  |
| `bush_2` | nature | 2.1 x 2 x 1.2 | 400 | town | yes |  |
| `bush_3` | nature | 0.58 x 0.49 x 0.64 | 200 | town | yes |  |
| `bush_4` | nature | 2.1 x 2 x 0.95 | 400 | town | yes |  |
| `bush_5` | nature | 0.59 x 0.57 x 0.64 | 200 | town | yes |  |
| `grass_tuft` | nature | 0.5 x 0.5 x 0.35 | 200 | town |  |  |
| `rock_group` | nature | 1.2 x 0.9 x 0.6 | 400 | town |  |  |
| `tree_stump` | nature | 0.7 x 0.7 x 0.45 | 400 | town |  |  |
| `margins_ground` | margins | 17.3 x 12.2 x 1.2 | 3000 | town | yes | Mud and dry grass ground with low bushes |
| `camp_1` | margins | 2.9 x 2 x 1.3 | 1500 | town | yes | Blue tent |
| `camp_2` | margins | 3.2 x 2.4 x 1.3 | 1500 | town | yes | Green tent |
| `camp_3` | margins | 3.1 x 1.8 x 0.46 | 900 | town | yes | Mattress and bags |
| `junk_sculpture_1` | margins | 0.68 x 0.7 x 2.1 | 2000 | town | yes |  |
| `junk_sculpture_2` | margins | 2.2 x 0.25 x 2.6 | 2000 | town | yes |  |
| `junk_sculpture_3` | margins | 1.3 x 0.6 x 2.4 | 2000 | town | yes |  |
| `pig_sculpture` | margins | 1.9 x 0.74 x 1.2 | 2600 | town | yes | Hero object, the "town's savior": oil drums, taps, car lamps |
| `oil_drum_fire` | margins | 0.65 x 0.65 x 1.3 | 700 | town |  | Fire = layer 'fire' |
| `shopping_cart` | margins | 0.95 x 0.6 x 1.05 | 1000 | town |  | Full of bags |
| `junk_pile` | margins | 1.4 x 1.3 x 1.3 | 1800 | town, roger_shelter |  |  |
| `tire_stack` | margins | 0.75 x 0.75 x 0.65 | 600 | town, roger_shelter |  |  |
| `trash_bags` | margins | 1 x 0.8 x 0.6 | 500 | town, roger_shelter |  |  |
| `shelter_bed` | beds | 2 x 1.1 x 0.5 | 1200 | roger_shelter |  | Mattress on pallets, 3 blankets |
| `shelter_armchair` | seating | 1 x 1 x 0.95 | 1200 | roger_shelter |  | Torn, one leg is a brick |
| `shelter_crate_table` | tables | 0.7 x 0.6 x 0.48 | 600 | roger_shelter |  |  |
| `shelter_shelf` | storage | 1.5 x 0.3 x 1.35 | 1800 | roger_shelter |  | Boards on bricks, bottles and cans |
| `shelter_lantern` | lighting | 0.2 x 0.2 x 0.38 | 500 | roger_shelter, town |  |  |
| `candle_group` | lighting | 0.4 x 0.35 x 0.28 | 500 | roger_shelter, town, neon_padma |  | 5 candles, flames = glow |
| `shelter_papers` | decor | 1.3 x 1.1 x 0.04 | 350 | roger_shelter |  | Papers on the floor |
| `wall_shelter_evidence` | decor | 1.4 x 0.08 x 1 | 1000 | roger_shelter |  | Roger's proof wall: maps, photos, a pig, red lines |
| `shelter_door` | doors | 0.95 x 0.15 x 2 | 700 | roger_shelter |  | Car door and planks |
