# UGNAYAN: Art Bible and Google Flow Reference Prompts

> Purpose: generate **consistent concept references** (characters, locations, city map) in Google Flow, which your 3D artist, modeler or licensed-asset workflow then turns into real game assets. Paste the **STYLE BLOCK** at the start of every prompt, then the character or location block.

---

## 0. Read This First

1. **These are references, not final assets.** Treat Flow output as a moodboard and model-sheet source. Final game art should be modeled by an artist or built from properly licensed packs.
2. **Steam AI disclosure.** If any AI-generated image or asset ships in the game or on the store page, you must disclose it in Steam's AI content survey. Concept-only references that never ship are a different case, but check Steam's current rules before release.
3. **Ownership and terms.** AI-generated images may have unclear copyright protection, and Flow has its own terms of use. Read Google's current terms for commercial use. Having artists redraw and model from the references gives you a stronger legal position.
4. **Do not name other games or characters in prompts.** The style below is described by traits only (proportions, shading, palette). Never type the name of an existing game, franchise, studio or real person into a prompt, and do not ask for "like [game]". This keeps results original and avoids derivative looks.
5. **No real people.** Every character here is fictional. Do not request likenesses of real politicians, celebrities or brands, and keep all signs, logos and text invented.
6. **Cultural review.** Have Filipino artists and playtesters from different regions review designs for authenticity and stereotypes before locking them.

---

## 1. Style Bible

**Target look:** a stylized 3D cartoon urban life-sim in a fixed high three-quarter (isometric-feeling) camera. Chunky, playful, expressive, with Filipino street-life details baked into the design, readable at small sizes on screen.

**Shape language**
- Characters: slightly oversized heads, large expressive eyes, simplified nose and mouth, oversized hands and sneakers/slippers, slightly exaggerated gestures. Adults about 4.5 heads tall, children about 3.5 heads tall.
- Silhouettes must be **instantly readable**: each character has one dominant color, one signature prop, and one shape feature (hair, hat, bag, posture).
- Buildings: chunky, slightly crooked, over-stuffed with props, stacked rooftops, tin and concrete textures, with comedic clutter.

**Rendering**
- Soft cel-shaded lighting with a subtle hand-painted texture feel, no outlines, no photorealism, no anime look.
- Saturated, warm, tropical color. Strong ambient color shifts for time of day.
- Clean plain-background renders for character sheets (light gray), scene renders for locations.

**Palette (use these names in prompts)**

| Name | Hex | Use |
|---|---|---|
| Mango Yellow | #F6B93B | Warmth, signage, community, highlights |
| Jeepney Red | #D64541 | Transport, energy, alerts |
| Dagat Teal | #1F9E9A | Water, everyday life, grassroots |
| Sampaguita White | #FFF8EC | Light, church, clean surfaces |
| Santan Orange | #F08A3C | Food, markets, friendliness |
| Midnight Blue | #26325B | Night, officialdom, power |
| Concrete Warm Gray | #B9B2A6 | Streets, buildings |
| Neon Magenta | #E83F8C | Kristal Central signage, vlogger energy |
| Seaweed Green | #5C8F5A | Island origins, nature, health |

**Faction color language** (helps players read characters instantly)
- Residents and grassroots: teal + orange + mango
- The Machine (political): deep red + gold + cream
- Business: cool glass-blue + gray + neon accents
- Media: mango yellow + black + magenta accents
- Church and civil society: white + seaweed green + soft blue-gray
- Newcomers and outsiders: seaweed green + sand + one clashing bright color

**Filipino texture (sprinkle, never lecture)**
Tangled power lines, painted jeepneys with slogans, sari-sari store mesh windows, tarpaulin banners, plastic chairs, hanging laundry, string lights, rooftop water tanks, tin-roof patches, sampaguita garlands, capiz window details, tricycle sidecars, hand-painted signs with funny rules, politician-face tarpaulins (satirical), basketball hoops in alleys, karaoke machines, flip-flops piled at doorways.

### STYLE BLOCK (paste at the start of every prompt)

```
Stylized 3D cartoon render for an urban life-sim video game, chunky playful proportions with slightly oversized head, big expressive eyes, simplified nose and mouth, oversized hands and shoes, soft cel-shaded lighting with a subtle hand-painted texture feel, clean readable silhouette, saturated warm tropical color palette (mango yellow, jeepney red, teal, sampaguita white, santan orange, midnight blue accents), friendly pop streetwear energy, slightly exaggerated gestures, high three-quarter camera angle suitable for an isometric 2.5D game, soft studio lighting. Original design. No outlines, no photorealism, no anime style, no readable logos or real brand names, no watermark, not based on any existing character, franchise or game.
```

---

## 2. Google Flow Workflow

(Flow's menus change, so check its help pages for current names. As of now, Flow has an **Images** workspace, lets you create reusable characters you can call with `@name` in prompts, supports "ingredients" (reference images) for consistency, and recommends clean subject references on plain backgrounds.)

1. **Create a style reference first.** Generate 3-5 images with the STYLE BLOCK plus the "Style frames" prompts in Section 3. Pick the one you like best and keep it as your **style ingredient**. Use it as a reference for every later generation.
2. **Create each character as a reusable Flow character.** Generate the turnaround sheet (Section 4 template), choose the best, and save it as a character so you can call it with `@name`.
3. **Change outfits and expressions by editing**, not by regenerating from scratch, to keep the face and proportions stable.
4. **Use the same STYLE BLOCK verbatim** each time. Add the character or location block after it.
5. **Keep reference images clean:** plain light-gray background, even lighting, full body visible, no props covering the face.
6. **Check consistency** by generating each character next to two others at the same camera angle (height chart) and compare.
7. **Name and file everything:** `/art_refs/characters/<id>/turnaround_v1.png`, `expressions_v1.png`, `ingame_3q_v1.png`, `outfit_<name>.png`. Log each file and its source (Flow, AI-generated, date, prompt) in `ASSETS.md`.
8. **Iterate in small steps:** change one thing per prompt (hair, outfit, prop) to avoid drifting.
9. **For 3D:** give your modeler the turnaround plus a front and side **orthographic** view (add "orthographic flat lighting" to the prompt if needed).

### Where Flow is weak (plan for it)
- **Maps:** image generators produce pretty but geographically inconsistent maps. Use generated maps as mood only; the real layout comes from the design files.
- **Text on signs:** generated text is unreliable. Add real text later in the game or design tool.
- **Exact consistency across many outputs:** expect drift; use the same references and fix in an editor.

---

## 3. Style Frames (generate first)

**Style frame A, street**
```
[STYLE BLOCK] A narrow riverside neighborhood street in a Philippine-inspired tropical city at golden hour, stacked colorful houses with tin roofs, tangled power lines with a cat sleeping on them, a sari-sari store with mesh window and hanging snack sachets, a painted jeepney passing, laundry lines, plastic chairs and flip-flops at doorways, kids playing, warm string lights beginning to glow. Wide isometric 3/4 view, playful clutter, readable shapes.
```

**Style frame B, character lineup**
```
[STYLE BLOCK] A lineup of six original fictional characters of different ages, body types and skin tones standing on a plain light gray background in a row, full body, a grandmother with a slipper in hand, a tricycle driver with a towel on his shoulder, a teenage student with a messenger bag, a call-center worker with a headset, a market vendor with an apron, a young kid with a snack tray. Same proportions and style across all six.
```

**Style frame C, interior**
```
[STYLE BLOCK] Cutaway isometric view of a tiny rented room above a neighborhood store, narrow bed, wall of old family photos, hanging clothes, a small electric fan, a window with a view of tangled power lines and rooftops, a leaking ceiling patch with a bucket, warm afternoon light, cozy cluttered details.
```

---

## 4. Character Sheet Template

Use this wrapper for each character. Replace `[CHARACTER BLOCK]` with the block from Section 5.

**Turnaround sheet**
```
[STYLE BLOCK] Character turnaround sheet on a plain light gray background: the same character shown in front view, three-quarter view, side view and back view, standing relaxed, full body visible, consistent proportions and outfit. [CHARACTER BLOCK]
```

**Expression sheet**
```
[STYLE BLOCK] Head and shoulders expression sheet on a plain light gray background of @[character name]: six expressions (neutral, laughing, annoyed, worried, smug, surprised), same face and hair in every panel. [CHARACTER BLOCK short: age, hair, glasses, key facial features]
```

**In-game view (isometric style)**
```
[STYLE BLOCK] @[character name] in a high three-quarter game camera view, small full-body character on a simple ground shadow, doing [signature action], readable silhouette at small size, plain light gray background.
```

**Outfit variant**
```
[STYLE BLOCK] Same character @[character name], same face and proportions, new outfit: [describe], plain light gray background, full body front and three-quarter view.
```

### Height chart (keep scale consistent for 3D)

| Character | Height (cm, in-game scale) |
|---|---|
| Protagonist (base) | 165 |
| Tita Nena | 155 |
| Lola Pacing | 146 |
| Jun-Jun | 135 |
| Ka Dencio | 172 |
| Sol Camacho | 160 |
| Kuya Bong | 168 |
| Mayor Onor | 170 |
| Atty. Matibag | 180 |
| Kapitan Gar | 163 |
| Councilor Divina | 164 |
| Cecilia Vergara | 168 |
| Dante Lucero | 172 |
| Aiko Manansala | 158 |
| Ate Weng | 157 |
| Bimbo Galang | 175 |
| Nico Sarmiento | 178 |
| Sister Agnes | 152 |
| Engr. Tess Aguinaldo | 160 |
| Kiko Estacio | 170 |
| Tonyo | 150 |
| Maam Rosario | 162 |
| Manong Ben | 166 |

---

## 5. Character Blocks (paste after the STYLE BLOCK and wrapper)

Each entry has: **role**, **look notes**, **signature prop and tell**, **color identity**, and a **[CHARACTER BLOCK]** ready to paste. Skin tones, hair and features should reflect the real range of Filipino people (a wide range of brown tones, straight to wavy to curly hair, varied face shapes).

### 5.1 Protagonist (base, customizable)
- **Role:** newcomer from Dulang Island, customizable name, face, body and gender.
- **Look:** lean from island life, sun-warmed skin, practical and slightly mismatched clothes, tired but hopeful.
- **Prop and tell:** a worn travel bag with a seashell charm, constantly checking a folded address note.
- **Colors:** seaweed green + sand + one bright accent that the player can pick.

```
[CHARACTER BLOCK] A young adult newcomer to the city, about 20s, lean build, sun-warmed brown skin, black tousled hair, hopeful tired eyes, faded plain t-shirt with a rolled-up sleeve, simple shorts, worn rubber slippers, a large patched travel bag with a seashell charm, a folded paper address note in hand, a woven shell bead bracelet. Color identity: seaweed green and sand with one bright accent. Customizable base character.
```

**Customization lineup prompt**
```
[STYLE BLOCK] A lineup of six variations of the same newcomer character base, different hairstyles, face shapes and skin tones, same simple outfit and travel bag, plain light gray background, full body.
```

### 5.2 Tita Nena (Filomena Baluyot), 52, the missing aunt
- **Look:** warm round build, short permed hair, reading glasses on a beaded chain, floral blouse, pencil behind ear.
- **Prop and tell:** a ledger under her arm, counts on her fingers, small pocket calculator.
- **Colors:** mustard + floral maroon.

```
[CHARACTER BLOCK] A warm round middle-aged woman, age 52, short curly permed hair, reading glasses on a beaded chain, floral blouse in mustard and maroon, practical skirt, small slippers, a pencil behind her ear, a thick ledger notebook under one arm, a pocket calculator in her other hand, friendly but secretly worried expression. Color identity: mustard yellow and floral maroon.
```

### 5.3 Lola Pacing (Pacita Dimagiba), 74, landlady and store owner
- **Look:** small, sharp-eyed, silver bun, thick square glasses, checkered housedress and apron.
- **Prop and tell:** a rubber slipper in hand as a warning, a credit notebook in her apron pocket, a hand fan.
- **Colors:** faded blue checks + mango yellow.

```
[CHARACTER BLOCK] A tiny sharp elderly woman, age 74, silver hair in a tight bun, thick square glasses, faded blue checkered housedress with a pocket apron, a rubber slipper raised in one hand like a warning, a small credit notebook sticking out of the apron pocket, a hand fan tucked at her waist, stern but secretly kind expression. Color identity: faded blue checks and mango yellow.
```

### 5.4 Jun-Jun (Junior Pacheco), 11, the runner
- **Look:** skinny, big grin with a missing front tooth, scabbed knee, backwards cap.
- **Prop and tell:** a tray of snacks hanging from a strap, runs everywhere, always with a coin in his teeth or hand.
- **Colors:** orange + teal.

```
[CHARACTER BLOCK] A skinny energetic 11-year-old boy, big grin with a missing front tooth, messy black hair under a backwards cap, oversized hand-me-down orange t-shirt with a generic team number, baggy shorts, worn flip-flops, a scabbed knee, a snack tray hanging from a neck strap, mid-run pose. Color identity: orange and teal.
```

### 5.5 Ka Dencio (Dencio Ramos), 66, veteran organizer
- **Look:** tall, lean, weathered, gray mustache, canvas vest covered in old pins, faded union cap.
- **Prop and tell:** a rolled-up placard and a battered megaphone, thermos of coffee, stands very straight.
- **Colors:** faded teal + olive + a touch of old red.

```
[CHARACTER BLOCK] A tall lean weathered elderly man, age 66, gray mustache, deep-set tired eyes, faded cap, canvas vest covered in old pins and patches, worn long-sleeve shirt, rolled-up placard under one arm, a battered megaphone in the other hand, a steel thermos hanging from his belt, very straight proud posture. Color identity: faded teal, olive and a small touch of old red.
```

### 5.6 Marisol "Sol" Camacho, 29, barangay health worker
- **Look:** medium build, practical ponytail, mint scrub top with a fictional community health patch, bag of supplies.
- **Prop and tell:** a blood-pressure cuff around her neck, face mask lanyard, tired kind eyes.
- **Colors:** mint + white + seaweed green.

```
[CHARACTER BLOCK] A kind exhausted young woman, age 29, medium build, practical ponytail, mint green scrub top with a fictional community health patch, comfortable trousers and sneakers, a large sling bag full of supplies, a blood pressure cuff hanging around her neck, a clipboard, tired but determined smile. Color identity: mint green, white and seaweed green.
```

### 5.7 Kuya Bong (Bonifacio Mallari), 41, tricycle union leader
- **Look:** broad, loud and friendly, driver's cap with sunglasses perched on top, towel over shoulder.
- **Prop and tell:** a coin pouch on his belt, always leaning on his tricycle, gestures wildly. His tricycle has a painted heartbreak slogan (invented).
- **Colors:** jeepney red + chrome + teal.

```
[CHARACTER BLOCK] A broad cheerful tricycle driver, age 41, driver's cap with sunglasses on top, rolled-up sleeves, a small towel over one shoulder, worn sneakers, a coin pouch on his belt, big expressive hands mid-gesture, leaning on a colorful painted tricycle with tassels and a funny heartbreak slogan in invented text. Color identity: jeepney red, chrome and teal.
```

### 5.8 Mayor Honorio "Onor" Salcedo, 63, the incumbent
- **Look:** silver hair, warm huge smile, light embroidered formal shirt, gold ring, always extending a hand.
- **Prop and tell:** a small notebook of birthdays, a tote bag with his own smiling face printed on it (satire), pastel color touches.
- **Colors:** cream + deep red + gold.

```
[CHARACTER BLOCK] A charismatic older politician, age 63, neatly combed silver hair, warm huge smile, light cream formal embroidered shirt with subtle gold trim, a gold ring, one hand extended for a handshake, the other holding a small notebook, a tote bag over his shoulder printed with his own smiling face, friendly but slightly too perfect. Color identity: cream, deep red and gold.
```

### 5.9 Atty. Rex Matibag, 48, the fixer
- **Look:** tall, slim, immaculate navy suit, rimless glasses, perfectly parted hair, calm gentle smile.
- **Prop and tell:** a thin folder always in hand, pocket square, **never sweats** in tropical heat (running gag: an NPC fans themselves next to him).
- **Colors:** midnight blue + cool gray + a tiny gold detail.

```
[CHARACTER BLOCK] A tall slim man in an immaculate midnight blue suit, age 48, rimless glasses, perfectly parted dark hair, a calm gentle polite smile, a gray pocket square, polished shoes, a thin folder held neatly in one hand, no sweat at all despite the tropical heat, quietly intimidating. Color identity: midnight blue, cool gray and a tiny gold detail.
```

### 5.10 Kapitan Edgar "Gar" Dimaculangan, 57, barangay captain
- **Look:** stout, friendly mustache, uniform polo with a fictional barangay insignia, lanyard ID, reading glasses on forehead.
- **Prop and tell:** oversized ceremonial scissors on his belt (ribbon-cutting gag), a cracked-screen phone, hand fan.
- **Colors:** maroon + white + khaki.

```
[CHARACTER BLOCK] A stout friendly barangay captain, age 57, thick mustache, reading glasses pushed up on his forehead, a white uniform polo with a fictional local insignia patch, an ID lanyard, khaki trousers, oversized ceremonial ribbon-cutting scissors hanging from his belt, a cracked-screen phone in one hand, a small hand fan in the other. Color identity: maroon, white and khaki.
```

### 5.11 Councilor Divina Salcedo-Lim, 39, reformist niece
- **Look:** sleek bob, blazer over a crisp blouse, **sneakers with the blazer** (she walks neighborhoods), earbud in.
- **Prop and tell:** tote stuffed with binders, bite-sized determination, glances at her watch.
- **Colors:** deep green + cream + gold.

```
[CHARACTER BLOCK] A sharp determined woman, age 39, sleek chin-length black bob, a deep green blazer over a crisp cream blouse, tailored trousers with comfortable white sneakers, a tote bag overflowing with binders and papers, one wireless earbud, a wristwatch checked mid-stride, focused and slightly impatient expression. Color identity: deep green, cream and gold.
```

### 5.12 Cecilia Vergara, 55, the developer
- **Look:** elegant silver-streaked bun, tailored cream suit, jade brooch, serene confident smile.
- **Prop and tell:** carries a small architectural scale model of towers, followed by assistants with tablets.
- **Colors:** cream + glass-blue + jade.

```
[CHARACTER BLOCK] An elegant confident woman, age 55, silver-streaked hair in a neat bun, a tailored cream suit with a jade brooch, pearl earrings, composed warm-but-calculating smile, holding a small architectural scale model of glassy towers in one hand and a sleek tablet in the other. Color identity: cream, glass blue and jade.
```

### 5.13 Dante Lucero, 45, carinderia owner
- **Look:** burly, kind round face, thick eyebrows, apron, rolled sleeves.
- **Prop and tell:** a big ladle, sweat towel on neck, a smudge of sauce on his cheek, always tasting something.
- **Colors:** warm orange + brown + cream.

```
[CHARACTER BLOCK] A burly kind-faced man, age 45, thick eyebrows, round cheeks with a small smudge of sauce, a warm orange apron over a plain t-shirt, rolled-up sleeves, a sweat towel around his neck, rubber work shoes, a large ladle held like a scepter, tired but proud expression. Color identity: warm orange, brown and cream.
```

### 5.14 Aiko Manansala, 27, BPO team leader
- **Look:** headset around neck, oversized hoodie over a corporate lanyard, teal streak in hair, dark circles.
- **Prop and tell:** an iced coffee that never leaves her hand, mismatched corporate top with comfy slippers (office gag).
- **Colors:** neon magenta + black + teal streak.

```
[CHARACTER BLOCK] A tired sarcastic young woman, age 27, short black hair with a teal streak, dark circles, a headset around her neck, an oversized black hoodie over a corporate lanyard badge, comfortable pants with sneakers, a big iced coffee in one hand, a smartphone in the other, deadpan expression with a hint of humor. Color identity: neon magenta, black and a teal accent.
```

### 5.15 Ate Weng (Rowena Pascual), 50, community radio host
- **Look:** big curly black hair, headphones around neck, hoop earrings, bright patterned blouse with a modern weave print.
- **Prop and tell:** a microphone and a mug of coffee, warm laugh lines, always seems to be mid-laugh.
- **Colors:** mango yellow + black + magenta.

```
[CHARACTER BLOCK] A warm charismatic woman, age 50, big curly black hair, headphones around her neck, large hoop earrings, a bright mango-yellow patterned blouse with a modern woven print, comfortable trousers, a desktop microphone in one hand and a steaming mug in the other, laugh lines, mid-laugh expression. Color identity: mango yellow, black and a magenta accent.
```

### 5.16 Bimbo Galang, 24, viral vlogger
- **Look:** trendy, bucket hat, mirrored shades on head, oversized jacket with invented sponsor patches.
- **Prop and tell:** a phone on a selfie stick, a portable ring light, ridiculous grin, always mid-filming.
- **Colors:** neon magenta + electric yellow + white.

```
[CHARACTER BLOCK] A trendy overconfident young man, age 24, bucket hat, mirrored sunglasses pushed up on his head, an oversized bright jacket covered in invented sponsor patches, sneakers, a phone on a selfie stick held out, a small portable ring light clipped to his belt, an exaggerated grin mid-recording. Color identity: neon magenta, electric yellow and white.
```

### 5.17 Nico Sarmiento, 21, student journalist
- **Look:** lanky, round glasses, press ID lanyard, ink-stained fingers.
- **Prop and tell:** a messenger bag covered in stickers, notebook, hoodie with an invented campus paper patch, earnest wide eyes.
- **Colors:** mango yellow + navy + off-white.

```
[CHARACTER BLOCK] A lanky earnest university student, age 21, round glasses, messy dark hair, a hoodie with an invented campus newspaper patch, a press ID lanyard, ink-stained fingers, a messenger bag covered in stickers, a notebook and pen in hand, wide eager eyes. Color identity: mango yellow, navy and off-white.
```

### 5.18 Sister Agnes Bautista, 60, shelter keeper
- **Look:** small and steady, modest gray-blue habit with sleeves rolled up, sensible shoes, wooden cross and rosary.
- **Prop and tell:** a clipboard of cot assignments, a thermos, dry humor in her expression, a mop bucket next to her.
- **Colors:** gray-blue + white + seaweed green.

```
[CHARACTER BLOCK] A small calm woman, age 60, wearing a modest gray-blue religious habit with sleeves rolled up, a simple wooden cross and rosary, sensible shoes, a clipboard in one hand and a steel thermos in the other, a mop bucket beside her, a dry knowing half-smile. Color identity: gray-blue, white and seaweed green.
```

### 5.19 Engr. Tess Aguinaldo, 44, city engineer
- **Look:** safety vest over a city hall uniform shirt, sunburnt nose, hard hat tucked under arm.
- **Prop and tell:** rolled blueprints, a folder held tight, nervous glances, tape on her glasses.
- **Colors:** safety yellow + khaki + gray.

```
[CHARACTER BLOCK] A nervous conscientious woman, age 44, hair tied back, glasses with a bit of tape on one hinge, a reflective safety vest over a khaki city hall uniform shirt, sunburnt nose, a hard hat tucked under one arm, rolled blueprints under the other, a folder held tightly against her chest, worried sideways glance. Color identity: safety yellow, khaki and gray.
```

### 5.20 Kiko Estacio, 23, the rival newcomer
- **Look:** the mirror of the protagonist: same type of travel bag but with brand-new flashy sneakers and a too-fancy jacket bought on credit.
- **Prop and tell:** big dreamer grin, phone always out looking for opportunities, tags still on the jacket.
- **Colors:** electric blue + white + a clashing yellow.

```
[CHARACTER BLOCK] An ambitious flashy young newcomer, age 23, spiky dark hair, big dreamer grin, a too-fancy electric blue jacket with the price tag still on it, brand-new bright sneakers, a travel bag similar to a small-town traveler's, a smartphone in hand, confident pose that is slightly overdone. Color identity: electric blue, white and clashing yellow.
```

### 5.21 Tonyo, 12, the bully (side quest)
- **Look:** tall for his age, scowl that hides hunger, hand-me-down tank top, scuffed basketball.
- **Prop and tell:** a lunchbox that is always empty, tough posture that cracks in some expressions.
- **Colors:** faded red + gray.

```
[CHARACTER BLOCK] A tall 12-year-old boy, short buzzed hair, a defensive scowl that hides tired hungry eyes, an oversized faded red tank top, loose shorts, scuffed sneakers, a scuffed basketball under one arm, an empty dented lunchbox in the other hand, tough posture with a hint of vulnerability. Color identity: faded red and gray.
```

### 5.22 Maam Rosario, 38, teacher
- **Look:** floral dress, ID lanyard, whistle, bag of books, calm authority.
- **Prop and tell:** a rolled-up paper she taps in her palm, raised eyebrow that quiets a room.
- **Colors:** soft floral blue + white.

```
[CHARACTER BLOCK] A calm authoritative young teacher, age 38, hair in a neat low bun, a floral blue dress with a cardigan, an ID lanyard, a whistle around her neck, a tote bag full of books, a rolled-up paper tapped lightly in one palm, a raised eyebrow with a gentle smile. Color identity: soft floral blue and white.
```

### 5.23 Manong Ben, 60s, the jeepney barker
- **Look:** wiry, cheerful, faded vest, scarf, coin belt, taped knuckles.
- **Prop and tell:** whistle and cupped-hands shout, pencil behind his ear, tiny notebook of routes.
- **Colors:** mango yellow + jeepney red + faded denim.

```
[CHARACTER BLOCK] A wiry cheerful older man, age 60s, weathered smiling face, a faded vest over a plain shirt, a scarf around his neck, a coin belt, taped knuckles, a whistle on a cord, one hand cupped by his mouth in a shout and the other holding a tiny route notebook, a pencil behind his ear. Color identity: mango yellow, jeepney red and faded denim.
```

### 5.24 Crowd and ambient archetypes (one sheet)

```
[STYLE BLOCK] A character lineup of twelve original ambient city residents on a plain light gray background, full body, varied ages, body types and skin tones: a fishmonger with a cooler box, a market vegetable vendor with a woven basket, a call-center worker in a lanyard, a university student with a tote bag, a street food vendor with a cart, a jeepney driver, a security guard with a whistle, a nurse in scrubs, a construction worker with a hard hat, a delivery rider with an insulated box, a church volunteer with a rosary, a retired man with a folding chair and radio. Same style and proportions across all twelve.
```

---

## 6. Location Prompts

Use these for establishing shots. Generate **day**, **dusk/night** and a **story-state variant** when useful (see Section 8). Add `Wide isometric 3/4 view` at the end of each if Flow gives a different camera angle.

### District 1: Barangay Tabing-Ilog (riverside, the Act 1 home)

**1a. District overview**
```
[STYLE BLOCK] A dense riverside Philippine-inspired neighborhood on both banks of a brown-green river, stacked colorful houses with tin roofs, narrow alleys, tangled power lines, a half-finished concrete embankment wall along the river, a shared water pump area, a basketball court with a leaking roof beside a small barangay hall, jeepneys and tricycles on a narrow road, laundry lines, plastic chairs, warm afternoon light. Wide isometric 3/4 view, playful clutter, readable shapes.
```

**1b. Tita Nena's room (cutaway)**
```
[STYLE BLOCK] Isometric cutaway of a tiny rented room above a neighborhood store, narrow bed with a patterned blanket, wall of old family photos, a small electric fan, hanging clothes, a bucket under a leaking ceiling patch, a window with rooftops and power lines, a hidden notebook behind a photo frame, cozy cluttered details, warm light.
```

**1c. Lola Pacing's sari-sari store**
```
[STYLE BLOCK] A small neighborhood sari-sari store with a mesh window front, hanging sachets of snacks and shampoo, a hand-painted sign with a funny house rule in invented text, glass jars of candy, a plastic stool and a bench, a rooster in a crate, a ledger on the counter, an upstairs window with laundry, warm morning light, isometric 3/4 view.
```

**1d. Basketball court and barangay hall**
```
[STYLE BLOCK] A small neighborhood basketball court with a patched leaking tin roof, faded painted lines, a hoop with a bent rim, plastic chairs lined up for a meeting, a small barangay hall beside it with a tarpaulin banner showing a smiling politician in invented design, string lights, kids' sandals piled at one side, evening light, isometric 3/4 view.
```

**1e. The embankment and the poso (water pump)**
```
[STYLE BLOCK] A half-finished concrete river embankment wall with exposed rebar and gaps, an old shared water pump (poso) with a line of colored buckets, a small footbridge, murky river water, a hand-painted sign about a promised project in invented text, residents carrying water, overcast soft light, isometric 3/4 view.
```

### District 2: Palengke Row (public market)

**2a. Market overview**
```
[STYLE BLOCK] A crowded colorful public market street, stalls with tarpaulin roofs, piles of fruit and vegetables, fish on ice, hanging dried goods, woven baskets, vendors calling out, carts, plastic crates, a tangled web of power lines above, painted signs in invented text, bright midday light, isometric 3/4 view.
```

**2b. Lucero's Carinderia (cutaway)**
```
[STYLE BLOCK] Isometric cutaway of a small family eatery (carinderia) with steaming pots of home-cooked dishes behind a glass counter, a long table with plastic chairs, a small kitchen in the back, hanging ladles, a TV in the corner playing a soap opera, a handwritten menu board in invented text, warm cozy light.
```

### District 3: Daungan (old port and fish port)

**3a. Fish port and breakwater**
```
[STYLE BLOCK] An old Philippine-inspired fishing port at dawn, rusting cranes, ice plants, stacked styrofoam fish boxes, small wooden outrigger boats, a fish auction hall with brokers shouting, seagulls, a concrete breakwater stretching into a gray-blue bay, worn painted signs in invented text, soft golden light, isometric 3/4 view.
```

**3b. Seafarers' chapel shelter**
```
[STYLE BLOCK] A small seaside chapel converted into a welcoming shelter, rows of cots with mismatched blankets, a mural of ships on the wall, a table with thermoses and cups, a quiet corner with a rosary on a hook, soft warm light through capiz-like windows, isometric cutaway view.
```

### District 4: Kampus Row (university belt)

**4a. University belt street**
```
[STYLE BLOCK] A busy university-belt street with cheap dorms, copy shops with stacks of paper, coffee shops with chalkboard menus in invented text, student org banners, bikes, food carts, a gate of a public university with a faded statue, students with tote bags, afternoon light, isometric 3/4 view.
```

**4b. Radyo Ilog station (cutaway)**
```
[STYLE BLOCK] Isometric cutaway of a small community radio station above a hardware store, a cramped studio with a microphone, old cassette tapes and CDs, hand-written song request notes pinned on the wall, a rotating fan, foam-covered walls patched with tape, a glowing ON AIR sign in invented lettering, warm lamp light.
```

### District 5: Poblacion (civic center)

**5a. Plaza and city hall**
```
[STYLE BLOCK] A colonial-era Philippine-inspired plaza with an old dry fountain painted in cheerful colors, a city hall building with arches and a clock that shows the wrong time, a cathedral beside it, a banner reading a slogan in invented text, vendors with carts, pigeons, mid-morning light, isometric 3/4 view.
```

**5b. Hall of Records (mystery location)**
```
[STYLE BLOCK] Isometric cutaway of a dusty municipal records room with rows of tall metal shelves, stacks of folders tied with string, a flickering fluorescent tube, a sealed door with a rusty padlock in the back, a sleepy clerk at a desk with a desk fan, mysterious shadowy corners with playful humor.
```

### District 6: Kristal Central (business district)

**6a. Street level, towers**
```
[STYLE BLOCK] A shiny modern business district at dusk with tall glass towers reflecting neon magenta and teal light, a skybridge, a polished mall entrance, a few trees in square planters, food delivery riders, office workers with lanyards, a contrast with a tiny street cart in the corner, isometric 3/4 view.
```

**6b. BPO floor at night**
```
[STYLE BLOCK] Isometric cutaway of a night-shift call-center floor, rows of cubicles with headsets, glowing monitors, motivational posters in invented text, coffee cups everywhere, a sleepy team lead with a megaphone for jokes, a skyline window with city lights, cool blue and neon magenta lighting.
```

### District 7: Villa Esperanza and Bagong Look

**7a. Villa Esperanza**
```
[STYLE BLOCK] A gated hillside village with big tidy houses, high walls with flower vines, a guard post with an umbrella, clean empty streets, manicured hedges, a distant view over the river and city, golden hour, a slightly too-perfect look with playful details, isometric 3/4 view.
```

**7b. Bagong Look model city**
```
[STYLE BLOCK] An offshore land-reclamation megaproject with a glossy scale-model city, white towers, a fake scenic promenade with plastic palm trees, a giant billboard with an invented slogan, construction cranes behind, a causeway road leading to it across the water, bright artificial light, isometric 3/4 view.
```

---

## 7. Map Prompts

**Important:** image models draw beautiful but inaccurate maps. Use these for **mood and UI style**, then draw the real map from the layout in the design files (river north to south, Kampus Row NW, Villa Esperanza NE, Palengke and Poblacion center-west, Kristal Central center-east, Tabing-Ilog south on both banks, Daungan at the river mouth, Bagong Look offshore SE with a causeway).

**7.1 City overview diorama (hero key art)**
```
[STYLE BLOCK] An isometric diorama view of an entire Philippine-inspired fictional coastal city, a river running from northern hills through the center to a bay in the south, a dense riverside neighborhood on both banks, a market area in the west, a civic plaza with a cathedral in the center, a glass business district on the east bank, a gated hillside village in the northeast, an old fishing port at the river mouth, a glossy reclaimed island offshore connected by a causeway, tiny people and jeepneys, soft clouds, golden hour, floating tabletop island composition.
```

**7.2 In-game world map style (illustrated tourist-map look)**
```
[STYLE BLOCK] A stylized hand-painted illustrated map of a fictional coastal city, top-down with a slight tilt, a river running north to south, eight districts in different color zones with tiny illustrated buildings and landmarks, a bay with small boats, a causeway to an island, a decorative compass and cartouche with invented lettering, warm paper texture, playful and readable.
```

**7.3 District mini-map tile (template)**
```
[STYLE BLOCK] A top-down stylized illustrated mini-map of [district name], showing main streets, key buildings as little icons, landmarks, water features and parks, warm paper texture, clean readable shapes, no real text.
```

---

## 8. Variant Prompts (story-state and weather)

Create these from the same base scene so the world shows the city state variables.

**Typhoon night (Tabing-Ilog)**
```
[STYLE BLOCK] Same riverside neighborhood as @[location reference], at night during a heavy typhoon, rising brown flood water in the alleys, rooftops with people waving flashlights, wind-blown tin roofs, swaying power lines, glowing windows, neighbors passing buckets and moving a small house on bamboo poles together, dramatic but warm and hopeful lighting, isometric 3/4 view.
```

**Fiesta (Plaza)**
```
[STYLE BLOCK] Same plaza as @[location reference], during a lively fiesta, colorful flags crisscrossing the sky, stages and food stalls, giant puppets, a brass band, kids dancing, string lights, lanterns, crowded and joyful, evening light, isometric 3/4 view.
```

**Orange-marked houses (displacement warning)**
```
[STYLE BLOCK] Same riverside neighborhood as @[location reference], with bright orange spray-painted marks on several houses, worried neighbors gathering, a tarpaulin banner with a slogan in invented text above, soft overcast light, a mood of unease but still colorful and lively, isometric 3/4 view.
```

**Rebuilt and thriving (good ending state)**
```
[STYLE BLOCK] Same riverside neighborhood as @[location reference], after community rebuilding, a finished green embankment park, new drainage and a community health center, colorful murals, solar-powered streetlights, tidy but still lively, sunny light, isometric 3/4 view.
```

**Glass City (developer ending state)**
```
[STYLE BLOCK] Same city skyline as @[location reference], after the reclamation project is complete, a glittering row of glass towers along the shore, the old riverside neighborhood replaced by a shiny promenade with a few holdout houses squeezed in the corner, polished cool light, isometric 3/4 view.
```

---

## 9. Quality Checklist for Each Reference

- [ ] The silhouette reads clearly at small size
- [ ] One dominant color, one signature prop, one shape feature
- [ ] Face and proportions are consistent across the turnaround and expressions
- [ ] Skin tone, hair and features reflect real Filipino diversity and avoid stereotypes
- [ ] No readable real logos, brands, politicians or copied characters
- [ ] Placeholder text is invented or left blank
- [ ] File named, versioned and logged in `ASSETS.md` (source, date, prompt)
- [ ] Reviewed by a Filipino cultural reviewer before locking the design
