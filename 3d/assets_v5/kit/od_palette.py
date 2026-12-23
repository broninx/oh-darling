"""Oh Darling v5 palette. The ONLY source of colours. Import it from od_kit.
name: (sRGB hex, roughness, metallic, kind)   kind: opaque | leaf | glass | glow"""
P = {
 # walls, stone, roofs
 "Plaster_Cream":("E3D8C0",.90,0,"opaque"), "Plaster_White":("ECE6D8",.90,0,"opaque"), "Plaster_Ochre":("C89B52",.90,0,"opaque"),
 "Plaster_Olive":("8E9168",.90,0,"opaque"), "Plaster_Blue":("8DA2AF",.90,0,"opaque"), "Plaster_Rose":("C09684",.90,0,"opaque"),
 "Plaster_Lavender":("A79DB8",.90,0,"opaque"), "Plaster_Grey":("A9A698",.92,0,"opaque"),
 "Brick_Red":("985442",.92,0,"opaque"), "Brick_Ochre":("B68A5E",.92,0,"opaque"), "Stone_Light":("D6CCB6",.88,0,"opaque"),
 "Stone_Grey":("97948A",.90,0,"opaque"), "Stone_Dark":("5E5C58",.92,0,"opaque"), "Slate_Blue":("4E5A6B",.80,0,"opaque"),
 "Slate_Brown":("5A4C47",.85,0,"opaque"), "Cut":("2B2421",1.0,0,"opaque"),
 # wood
 "Wood_Light":("C09A6A",.70,0,"opaque"), "Wood_Oak":("9B7046",.68,0,"opaque"), "Wood_Walnut":("6C4731",.62,0,"opaque"),
 "Wood_Dark":("402D25",.62,0,"opaque"), "Wood_Grey":("8A8176",.88,0,"opaque"), "Bark":("67523F",.95,0,"opaque"),
 # metal
 "Metal_Iron":("34373A",.55,.6,"opaque"), "Metal_Steel":("A3A8A9",.38,.8,"opaque"), "Metal_Brass":("BF9745",.36,.8,"opaque"),
 "Metal_Copper":("A8653F",.42,.8,"opaque"), "Metal_Rust":("874A2D",.92,.1,"opaque"), "Metal_Zinc":("84898A",.62,.5,"opaque"),
 # fabric, leather
 "Fabric_Olive":("747B4D",.95,0,"opaque"), "Fabric_Blue":("6E889E",.95,0,"opaque"), "Fabric_Ochre":("BA8D47",.95,0,"opaque"),
 "Fabric_Cream":("DACDB2",.95,0,"opaque"), "Fabric_Oxblood":("7D3431",.95,0,"opaque"), "Fabric_Navy":("30415D",.95,0,"opaque"),
 "Fabric_Rose":("BC8379",.95,0,"opaque"), "Fabric_Charcoal":("3D3C3F",.95,0,"opaque"), "Fabric_Plum":("5C3B55",.95,0,"opaque"),
 "Fabric_Teal":("326A6A",.95,0,"opaque"), "Leather_Brown":("774A30",.50,0,"opaque"),
 # paint, ceramic, plastic, paper
 "Paint_White":("E8E3D6",.55,0,"opaque"), "Paint_Black":("2A2A2C",.50,0,"opaque"), "Paint_Red":("A03B30",.52,0,"opaque"),
 "Paint_Navy":("2F4263",.52,0,"opaque"), "Paint_Blue":("6A8CA8",.52,0,"opaque"), "Paint_Teal":("2E6E6C",.52,0,"opaque"),
 "Paint_Green":("4B6A50",.52,0,"opaque"), "Paint_Sage":("A1AC8B",.55,0,"opaque"), "Paint_Mustard":("C99A3C",.52,0,"opaque"),
 "Paint_Orange":("C06C38",.52,0,"opaque"), "Paint_Lavender":("9889B4",.52,0,"opaque"), "Paint_Pink":("CB8E96",.52,0,"opaque"),
 "Ceramic_White":("ECE8DE",.28,0,"opaque"), "Ceramic_Blue":("5F82A0",.28,0,"opaque"), "Terracotta":("B26A4B",.85,0,"opaque"),
 "Rubber":("29292A",.92,0,"opaque"), "Tarp_Blue":("416D94",.70,0,"opaque"), "Tarp_Green":("5A7050",.75,0,"opaque"),
 "Paper":("E7DDC3",.95,0,"opaque"), "Cardboard":("B08A5E",.95,0,"opaque"), "Bread":("C28A4A",.85,0,"opaque"),
 # nature
 "Leaf_Olive":("717D40",.85,0,"leaf"), "Leaf_Green":("506D3D",.85,0,"leaf"), "Leaf_Dark":("385233",.85,0,"leaf"),
 "Leaf_Dry":("998A4C",.90,0,"leaf"), "Flower_Lavender":("8E7BB4",.85,0,"leaf"), "Flower_Red":("B2473C",.85,0,"leaf"),
 "Flower_White":("E9E3D4",.85,0,"leaf"), "Flower_Yellow":("D6AC45",.85,0,"leaf"), "Flower_Pink":("CF8FA0",.85,0,"leaf"),
 "Soil":("4D3A2C",1.0,0,"opaque"), "Sand":("C7B083",1.0,0,"opaque"), "Water":("5C8190",.15,0,"opaque"),
 # glass and mirror
 "Glass_Clear":("BFD0D2",.10,0,"glass"), "Glass_Dark":("3C4A55",.18,.2,"opaque"), "Glass_Amber":("C98A3C",.15,0,"glass"),
 "Glass_Green":("5E7F5C",.15,0,"glass"), "Mirror":("B4C2C6",.08,.9,"opaque"),
 # light sources
 "Glow_Warm":("FFD79A",.6,0,"glow"), "Glow_Window":("F1C67E",.6,0,"glow"), "Neon_Pink":("F07AB8",.6,0,"glow"),
 "Neon_Teal":("58D0C4",.6,0,"glow"), "Neon_Violet":("A486EA",.6,0,"glow"), "Neon_Amber":("F2B04A",.6,0,"glow"),
 "Screen_Blue":("9CC4D4",.5,0,"glow"),
}
GLOW_STRENGTH = {"Glow_Warm":2.0,"Glow_Window":1.0,"Screen_Blue":1.0}   # all others 1.6
