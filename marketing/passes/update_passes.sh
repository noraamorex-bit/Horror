#!/bin/bash
# Updates the game passes' names, descriptions, prices and icons on Roblox (Open Cloud, game-passes
# scope). Run from this folder when the game code that grants them is published.
set -e
U=$ROBLOX_UNIVERSE_ID
api() { curl -s -o /dev/null -w "%{http_code} $1\n" -X PATCH "https://apis.roblox.com/game-passes/v1/universes/$U/game-passes/$1" -H "x-api-key: $ROBLOX_API_KEY" "${@:2}"; }
# the pepper spray pass is the taser now (same pass: whoever bought it has the taser)
api 2006030307 -F "name=Taser" -F "description=Start every night with a taser: 3 shots. A hit stuns him, then slows him right down." -F "price=49" -F "imageFile=@taser.png;type=image/png"
api 2036510399 -F "isForSale=true"
api 2008280313 -F "description=+20% coins every night, a SUPPORTER tag, a gold flashlight and a star on the donation board."
api 2005053525 -F "description=Sprint for longer and get your breath back twice as fast."
api 2005388315 -F "description=Your flashlight never runs out."
api 2006721483 -F "description=Start every night with a flashlight and a can of pepper spray."
# v92 (15 Oct): the rocket launcher on sale; roles start with items, so picking one is worth more;
# VIP includes picking your role; Head Start's old description came back filtered ("####")
api 2039534472 -F "isForSale=true"
api 2006193593 -F "price=25" -F "description=Choose who you play every night, and what you start with: Jamie's flashlight, Riley's toolkit, Morgan's energy drinks or Casey's firecrackers."
api 2036510399 -F "description=Everything in one: +50% coins every night, a VIP tag, pick your role, every flashlight colour, Marathon stamina and a battery that never dies."
api 2006721483 -F "description=Start every night with a flashlight in your pocket, plus a spray can to keep him back." # ("pepper spray" comes back filtered)
# v106 (21 Oct): the admin panel pass (created with POST .../game-passes, id 2044988494, 249 R$)
api 2044988494 -F "isForSale=true" -F "imageFile=@admin_panel.png;type=image/png"
# v108 (21 Oct): ~8 of 2,714 players owned a pass. Cheap impulse tiers and three new passes
# (created with POST .../game-passes; icons from make_v108.py):
#   Night Vision 2045276660 (49), 2x Coins 2045798689 (39), Silent Steps 2044448668 (29)
api 2045276660 -F "isForSale=true" -F "imageFile=@night_vision.png;type=image/png"
api 2045798689 -F "isForSale=true" -F "imageFile=@double_coins.png;type=image/png"
api 2044448668 -F "isForSale=true" -F "imageFile=@silent_steps.png;type=image/png"
api 2039534472 -F "price=79"   # Rocket Launcher (99)
api 2006030307 -F "price=39"   # Taser (49)
api 2006193593 -F "price=15"   # Pick your role (25)
api 2005053525 -F "price=15"   # Marathon (20)
api 2005388315 -F "price=15"   # Long-life battery (25)
api 2006721483 -F "price=19"   # Head start (25)
# (the Become Him developer product, 50 -> 25: PATCH .../developer-products/v2/universes/$U/developer-products/3718593338 -F price=25)
# v115 (25 Oct): "Jumpscare Everyone" developer product 3722081951 (10 R$, icon jumpscare_all.png from make_jumpscare.py), made with POST .../developer-products/v2/universes/$U/developer-products
# v118 (26 Oct): the most-offered things that sold nothing go to the impulse price that sells (Revive: 3 of 12 at 10):
api 2006193593 -F "price=10"   # Pick your role (15; 0 of 20 offers bought)
# (Rocket (tonight) developer product 3718739690: 15 -> 10, 0 of 13: PATCH .../developer-products/v2/universes/$U/developer-products/3718739690 -F price=10)
# v130 (31 Oct): Starter Pack developer product 3721088307: 19 -> 9 (2 of 906 windows bought): PATCH .../developer-products/v2/universes/$U/developer-products/3721088307 -F price=9
# v145 (6 Nov): Night Vision 49 -> 25 (0 of 19 windows); the Starter Pack (still 9) now holds a free Become Him night and a
# free Jumpscare Everyone: PATCH .../developer-products/v2/universes/$U/developer-products/3721088307 -F "description=500 coins,
# a rocket, a revive, a free Become Him night and a free Jumpscare Everyone. Once per player."
api 2045276660 -F "price=25"
# v149 (9 Nov): the panel got trolls
api 2044988494 -F "description=Run the night and troll your friends: jumpscare them, fling, freeze, shrink them, set him on them. Skip acts, set off scares, god mode, teleport. Trolls only with friends in the server; no coins on nights you use it."
# v155 (11 Nov): Become Him developer product 25 -> 35 (169 of 1,441 offers bought at 25, 10-13% every day; back to 25 if it falls
# under ~8%): PATCH .../developer-products/v2/universes/$U/developer-products/3718593338 -F price=35
api 2045276660 -F "price=15"   # Night Vision (25; 1 of 115 windows)
# v157 (11 Nov): Become Him back to 25 (the owner): PATCH .../developer-products/v2/universes/$U/developer-products/3718593338 -F price=25
# v161 (14 Nov): "Weapon Roll" developer product 3731210089 (10 R$, icon weapon_roll.png from make_weapon_roll.py), made with
# POST .../developer-products/v2/universes/$U/developer-products; its description lists the odds and the guarantees (PATCH -F description=...)
# v166 (15 Nov): Starter Pack 3721088307 description now lists "a free Weapon Roll" (PATCH .../developer-products/3721088307 -F description=...)
# v184 (30 Dec): half the pass windows opened end in a sale, almost nobody opens one: real pictures (render_icons.mjs + make_v184.py;
# Roblox crops icons to a circle), a card shop, stands in the lobby; VIP holds seven passes now (99, 118 apart)
api 2006030307 -F "imageFile=@taser.png;type=image/png"
api 2039534472 -F "imageFile=@rocket.png;type=image/png"
api 2045276660 -F "imageFile=@night_vision.png;type=image/png"
api 2006721483 -F "imageFile=@head_start.png;type=image/png"
api 2005388315 -F "imageFile=@battery.png;type=image/png"
api 2005053525 -F "imageFile=@marathon.png;type=image/png"
api 2044448668 -F "imageFile=@silent_steps.png;type=image/png"
api 2005832310 -F "imageFile=@colours.png;type=image/png"
api 2006193593 -F "imageFile=@role.png;type=image/png"
api 2008280313 -F "imageFile=@supporter.png;type=image/png"
api 2045798689 -F "imageFile=@double_coins.png;type=image/png"
api 2044988494 -F "imageFile=@admin_panel.png;type=image/png"
api 2036510399 -F "imageFile=@vip.png;type=image/png" -F "description=7 passes in one: Night Vision, Silent Steps, Head Start, Marathon, Long-Life Battery, Flashlight Colours and Pick Your Role. Plus +50% coins every night and the VIP tag."
