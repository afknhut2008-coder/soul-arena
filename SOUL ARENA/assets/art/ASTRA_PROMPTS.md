# 🎨 SOUL ARENA × ChatGPT Astra 6.3 — Bộ Prompt Art Director (Combo #1 + #2 + #4)

Bộ prompt này được thiết kế **khớp 100% với model 3D, đồng phục thật và bộ chiêu thức** của game **SOUL ARENA** (6 trường Đại học + Boss + 3 đấu trường + Logo & Huy hiệu Rank).  
Game đã được lập trình sẵn `ArtPack` auto-loader: **chỉ cần tải ảnh về đúng tên file và thả vào đúng thư mục**, game tự động hiển thị lập tức (VS Clash Screen, Ultimate Cut-In, Skybox 360°, Logo Menu, Rank Badge S/A/B/C)!

---

## ⚙️ Quy tắc vàng khi dùng ChatGPT Astra 6.3

1. **Giữ chung 1 đoạn chat cho mỗi nhóm** (Nhóm Chân dung trong 1 chat, Nhóm Cut-In trong 1 chat, Nhóm Skybox trong 1 chat) để Astra 6.3 giữ **đồng nhất nét vẽ, độ dày lineart và ánh sáng**.
2. **Đính kèm ảnh tham chiếu 3D của game** khi tạo nhân vật để AI vẽ khớp 100% tóc, mắt, đồng phục & vũ khí:
   - Với **HCMUT, USSH, HCMUS, UIT**: đính kèm `outputs/Phase-4-Faces.png`
   - Với **UTH, UEL**: đính kèm `outputs/UTH-UEL-Showcase.png` (và có thể kèm 2 ảnh áo polo UTH/UEL thật của bạn)
3. **Nền trong suốt (Transparent PNG):** Với Portraits, Logo và Rank Badges, hãy ưu tiên xuất nền trong suốt. Nếu Astra 6.3 xuất nền đen/trắng đặc, cứ lưu nguyên file — khi bạn báo lại, mình sẽ chạy script tách nền sạch viền bằng 1 lệnh trước khi build APK.

---

## 🔒 MASTER STYLE LOCK (Dán câu này ở tin nhắn đầu tiên của đoạn chat Portraits & Cut-Ins)

```text
You are the Lead 2D Anime Key-Art Illustrator for "SOUL ARENA", a high-budget 3D anime university arena fighting game (visual style blending Guilty Gear Strive, Persona 5 Royal, Granblue Fantasy Versus: Rising, and Honkai: Star Rail).

LOCK THIS ART STYLE FOR EVERY CHARACTER IN THIS THREAD:
- Crisp dark-ink anime lineart with subtle colored line accents on hair and glowing edges.
- High-contrast cel-shading with vibrant rim lighting matching each fighter's signature aura color.
- Sharp, expressive anime eyes with luminous irises, confident battle-ready expression.
- Modern Vietnamese university polo uniform rendered with realistic fabric folds, crisp collar/cuff trim, and readable school crest.
- Dynamic energy particles and weapon/relic aura framing the character.
- NO watermarks, NO text overlays, NO UI borders, NO cropped head/hair tips.
- Output as a clean PNG with transparent background (isolated character + glowing aura effects only).

Acknowledge this style lock briefly and wait for Fighter #1.
```

---

## 🥊 PHẦN 1: ANIME SPLASH PORTRAITS (VS Screen + Chọn Nhân Vật)
> **Thư mục lưu:** `SOUL ARENA/assets/art/portraits/`  
> **Tỉ lệ:** `3:4` (dọc, nửa thân trên từ hông trở lên, góc 3/4 hơi hướng về camera, nền trong suốt)

### 1.1 HCMUT — Đại học Bách Khoa (`portraits/hcmut.png`)
*(Đính kèm ảnh `outputs/Phase-4-Faces.png` — nhân vật góc trên trái)*
```text
Using our locked SOUL ARENA anime fighting game key-art style and matching the top-left character in the attached reference sheet:

Generate a 3:4 upper-body battle splash portrait of the HCMUT (Ho Chi Minh City University of Technology / Bách Khoa) male fighter, transparent PNG background.
- Appearance: Young Vietnamese male engineering ace, swept-back spiky dark-navy hair, intense glowing electric-cyan eyes (#45B4FF), confident determined smirk.
- Outfit: Crisp dark-navy university polo shirt with white-and-sky-blue collar and sleeve cuff stripes, geometric "BK" crest on the left chest, dark navy tech jacket casually tied around his waist.
- Weapons & Pose: Dynamic 3/4 combat stance raising both forearms equipped with sleek sci-fi brushed-steel and glowing cyan mechanical vector gauntlets (piston power knuckles), crackling electric-blue vector arcs and hexagonal energy shockwaves radiating around his fists.
- Lighting: Dramatic cool cyan rim light, razor-sharp cel shading, clean transparent background, no text.
```

### 1.2 USSH — Đại học Khoa học Xã hội & Nhân văn (`portraits/ussh.png`)
*(Đính kèm ảnh `outputs/Phase-4-Faces.png` — nhân vật góc trên phải)*
```text
Using the exact same SOUL ARENA anime fighting game art style and matching the top-right character in the attached reference sheet:

Generate a 3:4 upper-body battle splash portrait of the USSH (University of Social Sciences and Humanities / Nhân Văn) female fighter, transparent PNG background.
- Appearance: Elegant yet fierce young Vietnamese female literary warrior, long crimson-red hair tied in a high side-ponytail with a red ribbon and golden camellia hairpin, piercing glowing amber-gold eyes.
- Outfit: Deep indigo university polo shirt with crimson-red and white trim on the collar and sleeve cuffs, USSH emblem on the left chest, crimson-and-gold pleated skirt with traditional gold waist tassels.
- Weapons & Pose: Graceful martial pose sweeping a glowing vermilion-and-gold calligraphy energy ribbon across the frame, floating arcane crimson ink splashes, golden calligraphy brush strokes, and a glowing imperial seal sigil hovering near her hand.
- Lighting: Warm vermilion-gold rim light (#FF571D & #F5B96E), crisp anime cel shading, clean transparent background, no text.
```

### 1.3 HCMUS — Đại học Khoa học Tự nhiên (`portraits/hcmus.png`)
*(Đính kèm ảnh `outputs/Phase-4-Faces.png` — nhân vật góc dưới trái)*
```text
Using the exact same SOUL ARENA anime fighting game art style and matching the bottom-left character in the attached reference sheet:

Generate a 3:4 upper-body battle splash portrait of the HCMUS (University of Science / Khoa học Tự nhiên) male fighter, transparent PNG background.
- Appearance: Cool, composed young Vietnamese male prodigy, windswept silver-white hair, luminous emerald-mint eyes behind sleek thin gold-framed rectangular glasses, calm analytical smirk.
- Outfit: Deep slate-navy university polo shirt with crisp white collar and cuff trim, subtle HCMUS crest on left chest, crisp white scientist lab coat casually tied around his waist.
- Weapons & Pose: Composed 3/4 battle stance holding one hand raised as a hovering iridescent diamond-cut holographic prism levitates above his palm, refracting emerald-mint (#7CE8BD) and prismatic rainbow light beams and subtle orbital star-formula rings.
- Lighting: Cool mint-emerald prismatic rim lighting, crisp anime cel shading, clean transparent background, no text.
```

### 1.4 UIT — Đại học Công nghệ Thông tin (`portraits/uit.png`)
*(Đính kèm ảnh `outputs/Phase-4-Faces.png` — nhân vật góc dưới phải)*
```text
Using the exact same SOUL ARENA anime fighting game art style and matching the bottom-right character in the attached reference sheet:

Generate a 3:4 upper-body battle splash portrait of the UIT (University of Information Technology) female fighter, transparent PNG background.
- Appearance: Sharp, energetic young Vietnamese female cyber-duelist, sleek dark-violet angular bob haircut, glowing neon-purple eyes, wearing futuristic glowing neon-violet cyber headphones.
- Outfit: Crisp white university polo shirt with dark-navy collar and sleeve cuffs and blue/violet UIT chest crest, dark pleated tech-skirt with translucent glowing violet hologram ribbon straps.
- Weapons & Pose: Agile 3/4 forward fighting pose dual-wielding twin razor-sharp translucent neon-violet holographic data-blades (#B798FF), surrounded by crisp cyberpunk glitch sparks, digital pixel shards, and floating luminous code streaks.
- Lighting: Vivid neon-violet rim lighting, sharp anime cel shading, clean transparent background, no text.
```

### 1.5 UTH — Đại học Giao thông Vận tải TP.HCM (`portraits/uth.png`)
*(Đính kèm ảnh `outputs/UTH-UEL-Showcase.png` — nhân vật nam bên trái + ảnh áo polo UTH thật nếu muốn)*
```text
Using the exact same SOUL ARENA anime fighting game art style and matching the male character on the left of the attached UTH/UEL reference sheet:

Generate a 3:4 upper-body battle splash portrait of the UTH (University of Transport Ho Chi Minh City / Giao thông Vận tải) male fighter, transparent PNG background.
- Appearance: Athletic, sharp-eyed young Vietnamese male maritime-logistics ace, dark navy-black swept undercut hair, intense glowing emerald-teal eyes, wearing a sleek titanium logistics dispatch visor tilted across his forehead (with a glowing emerald-teal LED strip and amber-orange side indicator lights) and a compact left-ear tactical comm-headset with boom mic.
- Outfit: Crisp pure-white university polo shirt with rich emerald-teal (#007456) collar, 3-button emerald-teal placket, emerald-teal sleeve cuffs, and neat "UTH" teal-and-red chest print on the left chest; dark tactical cargo trousers with safety-orange buckle tabs; compact brushed-steel & emerald-teal forearm kinetic thruster bracers.
- Weapons & Pose: Confident high-speed action pose: a glowing holographic emerald-teal 3D Maritime Compass Ring orbits his left wrist while his right hand wields a sleek glowing emerald-teal and safety-orange Maritime Anchor-Hook blade, with swirling cargo-route speedlines and holographic teal shipping-container wireframe sparks behind him.
- Lighting: Vibrant emerald-teal (#00C896) and safety-orange (#FF7E29) dual rim lighting, razor-sharp anime cel shading, clean transparent background, no text.
```

### 1.6 UEL — Đại học Kinh tế – Luật (`portraits/uel.png`)
*(Đính kèm ảnh `outputs/UTH-UEL-Showcase.png` — nhân vật nữ bên phải + ảnh áo polo UEL thật nếu muốn)*
```text
Using the exact same SOUL ARENA anime fighting game art style and matching the female character on the right of the attached UTH/UEL reference sheet:

Generate a 3:4 upper-body battle splash portrait of the UEL (University of Economics and Law / Kinh tế – Luật) female fighter, transparent PNG background.
- Appearance: Poised, authoritative young Vietnamese female strategist, glossy espresso-chestnut long hair styled in a side-swept half-up look secured with a royal-blue and gold ribbon plus a delicate gold-and-blue temple hairclip, sharp sapphire-blue eyes with golden highlights, regal confident expression.
- Outfit: Exact UEL athletic polo uniform — crisp pure-white body and white polo collar/2-button placket, bold Royal Blue (#214B8F) raglan sleeves with a small white horizontal dash accent near the cuff, a striking vibrant Orange-Red (#D85A2A) vertical stripe running cleanly down her RIGHT front side, neat royal-blue & orange "UEL" crest on her left chest; tailored dark-navy pleated skirt with royal-blue and gold hem trim; sleek golden sovereign forearm cuffs.
- Weapons & Pose: Commanding 3/4 battle stance: floating above her open left palm is an ornate glowing Golden Scales of Justice relic radiating imperial gold aura (#FFC145), while her right hand holds a sleek Royal-Blue and Gold Judicial Energy Gavel (#2F76FF & gold); luminous golden financial candlestick chart waves and glowing legal seal rings swirl dynamically around her.
- Lighting: Regal royal-blue and warm gold dual rim lighting, ultra-crisp anime cel shading, clean transparent background, no text.
```

### 1.7 BOSS — Hội Đồng Chấm Đồ Án (`portraits/boss.png`)
```text
Using the exact same SOUL ARENA anime fighting game art style:

Generate a 3:4 upper-body intimidating FINAL BOSS splash portrait for "Hội Đồng Chấm Đồ Án" (The Thesis Examination Sovereign), transparent PNG background.
- Appearance: Imposing masked/armored high-tech academic sovereign figure wearing an obsidian-black and molten-gold ceremonial graduation cloak with glowing geometric circuit runes, a sleek white-and-gold half-mask concealing the upper face with two piercing glowing golden-crimson anime eyes shining beneath the hood/visor.
- Pose & Aura: Standing ominously with one hand raised summoning a massive glowing crimson-gold "FINAL VERDICT" geometric halo, floating golden holographic thesis seals, orbiting crimson light rings, and crackling obsidian-gold lightning.
- Lighting: Dramatic imperial gold (#FFD166) and crimson rim lighting, menacing AAA fighting game final boss aura, clean transparent background, no text.
```

---

## ⚡ PHẦN 2: ULTIMATE CUT-IN BANNERS (Chớp ngang màn hình khi tung Chiêu Cuối — kiểu Persona 5 / FighterZ)
> **Thư mục lưu:** `SOUL ARENA/assets/art/cutins/`  
> **Tỉ lệ:** `21:9` siêu ngang (ultra-wide cinematic banner strip, đặc tả đôi mắt sắc lẹm + 1 phần gương mặt + luồng hào quang tốc độ)  
> *(Mẹo: Nếu bạn chưa kịp tạo đủ 6 ảnh Cut-In, game đã tự động fallback lấy ảnh `portraits/<id>.png` để hiển thị — nhưng có bộ `cutins/` riêng sẽ "đỉnh nóc" hơn rất nhiều!)*

Dán **1 lệnh chung** này vào chat (có thể kèm tiếp trong cùng chat Portraits để Astra 6.3 nhớ chính xác từng gương mặt!):

```text
Now create 6 ULTRA-WIDE (21:9 horizontal strip) Persona 5 / Guilty Gear / Dragon Ball FighterZ style ULTIMATE SKILL CUT-IN BANNERS for our 6 fighters, one by one.

EXACT COMPOSITION FOR ALL 6 CUT-INS:
- Extreme close-up horizontal slice tightly focused on the fighter's fierce glowing anime eyes, brow, and bridge of nose (diagonal tilted dynamic camera angle, speedlines rushing horizontally across the frame).
- High-contrast anime sakuga lighting, intense glowing iris flare, dramatic dark shadowed background bursting with the fighter's signature color and micro-motifs.
- NO text, NO borders, NO black bars — full-bleed 21:9 artwork.

Generate them one at a time in this exact order:
1. [cutins/hcmut.png] HCMUT male: swept dark-navy hair strands flying, blazing electric-cyan eyes (#45B4FF), blue lightning sparks & glowing cyan mechanical vector grid speedlines.
2. [cutins/ussh.png] USSH female: crimson hair & golden hairpin sweeping across frame, fierce amber-gold eyes, blazing vermilion calligraphy ink splatters & golden brush energy streaks.
3. [cutins/hcmus.png] HCMUS male: silver-white bangs, gleaming emerald-mint eyes flashing bright behind sleek gold rectangular glasses lens glare, prismatic rainbow diamond light refraction speedlines.
4. [cutins/uit.png] UIT female: dark-violet bob & neon cyber headphone edge, intense glowing neon-purple eyes (#B798FF), electric violet glitch scanlines & glowing binary shards.
5. [cutins/uth.png] UTH male: dark undercut hair beneath sleek titanium logistics forehead visor with glowing emerald-teal LED strip & orange side glow, fierce emerald-teal eyes, maritime compass light arcs & emerald/orange turbo speedlines.
6. [cutins/uel.png] UEL female: espresso side-swept hair & golden-blue hairclip, piercing sapphire-gold eyes radiating sovereign determination, golden candlestick light beams, royal-blue aura flares & golden scales glint.

Start with #1 (HCMUT).
```
*(Sau mỗi ảnh Astra 6.3 trả ra, bạn chỉ cần nhắn `"Next #2"`, `"Next #3"`... đến `#6`!)*

---

## 🌆 PHẦN 3: 360° EQUIRECTANGULAR PANORAMA SKYBOX (3 Đấu Trường AAA)
> **Thư mục lưu:** `SOUL ARENA/assets/art/skyboxes/`  
> **Tỉ lệ:** **BẮT BUỘC `2:1` ngang** (ví dụ `2048×1024` hoặc `4096×2048` — chuẩn Godot `PanoramaSkyMaterial` 360°!)  
> **Lưu ý cực quan trọng:** Prompt đã khóa **seamless 360° wrap** (mép trái khớp liền mạch với mép phải) và **phần bầu trời đẹp ở nửa trên + đường chân trời sắc nét ở giữa** (nửa dưới là màn sương tối/hồ nước vì giữa sân đã có đấu trường 3D).

### 3.1 Sân 0 — Đêm Đô thị Sài Gòn Cyberpunk (`skyboxes/stage_0_night.png`)
```text
Generate a seamless 360-degree equirectangular panorama skybox (exact 2:1 aspect ratio, full spherical environment map where the left edge seamlessly connects to the right edge with zero visible seam).

Theme: "Saigon Cyberpunk Rooftop Night" in vibrant anime background art style (inspired by Makoto Shinkai night skies meets Valorant / Persona 5 urban neon skyline).
- Sky (upper half): Deep midnight-indigo anime night sky filled with crisp stars, subtle drifting luminous lavender-blue nebula clouds, and a glowing crescent moon casting cool silver-blue moonlight.
- Horizon (middle band, 360° around): A breathtaking distant futuristic Ho Chi Minh City anime skyline — glowing glass skyscrapers including a sleek spire inspired by Landmark 81, elevated neon-lit bridges, warm amber & electric-cyan skyscraper windows, subtle holographic billboards in the far distance, gentle atmospheric blue haze.
- Lower half (below horizon): Softly fading deep midnight-blue city mist and distant blurred bokeh lights (no nearby floor, no arena platform, no people, no foreground objects — the 3D floating arena will sit in the center).
- Clean high-definition anime painted background art, crisp luminous colors, NO text, NO watermark.
```

### 3.2 Sân 1 — Hoàng hôn Hồ Đá Làng Đại Học (`skyboxes/stage_1_hoda.png`)
```text
Generate a seamless 360-degree equirectangular panorama skybox (exact 2:1 aspect ratio, full spherical environment map where the left edge seamlessly connects to the right edge with zero visible seam).

Theme: "Ho Da University Village Sunset" in breathtaking Makoto Shinkai / Your Name anime background painting style.
- Sky (upper half): Iconic glowing golden-hour sunset sky transitioning from deep twilight violet-indigo at the zenith to glowing coral-pink, peach-orange, and radiant molten gold near the horizon, filled with towering luminous anime cumulus clouds with bright golden-white rims and gentle sunbeams.
- Horizon (middle band, 360° around): Scenic distant silhouette of the Vietnam National University HCMC village (Làng Đại Học) — tranquil rocky cliffs surrounding Hồ Đá quarry lake, lush green tropical trees bathed in warm orange backlight, distant modern university rooftops, and flocks of tiny silhouettes of birds gliding across the golden sky.
- Lower half (below horizon): Shimmering calm golden-orange and violet lake water reflection fading softly into warm mist (no foreground ground, no platform, no people).
- Masterpiece anime scenic oil/digital painting quality, emotionally rich lighting, NO text, NO watermark.
```

### 3.3 Sân 2 — Hội trường Cyber E-Sports 3D (`skyboxes/stage_2_cyber.png`)
```text
Generate a seamless 360-degree equirectangular panorama skybox (exact 2:1 aspect ratio, full spherical environment map where the left edge seamlessly connects to the right edge with zero visible seam).

Theme: "Futuristic Cyber E-Sports Grand Coliseum" in high-budget anime sci-fi art style (inspired by League of Legends Worlds stage meets Cyberpunk anime virtual arena).
- Sky / Dome (upper half): Monumental high-tech futuristic coliseum interior dome soaring high overhead with glowing cyan (#4EE6FF) and electric-violet arched energy ribs, suspended holographic light rings, sweeping volumetric laser spotlights cutting through subtle arena haze, and glowing geometric digital grid zenith.
- Horizon (middle band, 360° around): Massive multi-tiered futuristic stadium seating silhouettes glowing with thousands of tiny cheering audience lightsticks (cyan, gold, magenta bokeh), colossal curved panoramic LED ribbon screens displaying abstract geometric wave visuals (no readable words), and dramatic floating energy pylons.
- Lower half (below horizon): Deep dark sapphire-navy cyber abyss with subtle glowing hexagonal energy lattice fading downward (no central floor or platform — our 3D arena stands in the center).
- Ultra-crisp anime sci-fi environment art, dramatic esports lighting, NO readable text, NO watermark.
```

---

## 🏆 PHẦN 4: LOGO THƯƠNG MẠI & HUY HIỆU RANK S / A / B / C
> **Thư mục lưu:** `SOUL ARENA/assets/art/ui/`  
> **Yêu cầu chung:** Nền **trong suốt (Transparent PNG)**, sắc nét như game thương mại phát hành trên App Store / Steam.

### 4.1 Logo Game Chính (`ui/logo.png`) — Tỉ lệ `16:5` (ngang)
```text
Design an ultra-premium AAA anime fighting game title logo reading exactly "SOUL ARENA" on a clean transparent PNG background (wide 16:5 composition).

- Typography: Sharp, kinetic, futuristic angular anime-fighting-game lettering (inspired by Guilty Gear Strive, Street Fighter 6, and Valorant esports branding). "SOUL" slightly larger or boldly interlocked above/beside "ARENA".
- Material & Finish: Brushed chrome-silver and obsidian-navy beveled 3D metallic letters with razor-sharp specular highlights, glowing electric-cyan (#45B4FF) inner energy cracks and subtle molten-gold (#FFD97D) accent edges.
- Visual Flair: A sleek kinetic energy slash arc slicing dynamically behind the typography with bright cyan-and-gold plasma sparks, giving explosive momentum while keeping the words "SOUL ARENA" 100% instantly legible even at small mobile screen sizes.
- Clean transparent background, centered with slight breathing margin, NO extra subtitles, NO watermarks.
```

### 4.2 Bộ 4 Huy Hiệu Rank S / A / B / C (`ui/rank_s.png`, `rank_a.png`, `rank_b.png`, `rank_c.png`) — Tỉ lệ `1:1` (vuông)
Dán lệnh này vào 1 chat mới để cả 4 huy hiệu đồng bộ chất liệu 100%:

```text
Design a cohesive set of 4 AAA anime fighting game post-match RANK BADGE EMBLEMS (1:1 square, isolated on clean transparent PNG background, glowing metallic beveled crest icons with sharp esports fighting-game energy, NO background boxes, NO extra text).

Generate them one at a time in this exact order:
1. [ui/rank_s.png] RANK "S": Legendary molten-gold & prismatic diamond-chrome stylized angular "S" emblem set inside a radiant winged holographic laurel crest, blazing golden-white aura sparks and crown glint at the top. Ultimate prestige tier!
2. [ui/rank_a.png] RANK "A": Elite polished platinum-silver & electric-cyan (#45B4FF) razor-sharp angular "A" emblem framed by sleek sci-fi geometric chevron wings and bright cyan plasma rim glow.
3. [ui/rank_b.png] RANK "B": Sleek brushed emerald-teal (#00C896) & steel-titanium angular "B" emblem framed by a crisp octagonal tactical shield badge with subtle teal neon edge highlights.
4. [ui/rank_c.png] RANK "C": Grounded gunmetal-bronze & warm amber-copper angular "C" emblem inside a clean minimal metallic diamond frame, weathered brushed-metal sheen.

Start with #1 (Rank S).
```

---

## 📦 Danh sách kiểm tra file (Drop-in Checklist)

| Nhóm | Thư mục lưu trong `SOUL ARENA/assets/art/` | Tên file chính xác |
|---|---|---|
| **Portraits (7)** | `portraits/` | `hcmut.png`, `ussh.png`, `hcmus.png`, `uit.png`, `uth.png`, `uel.png`, `boss.png` |
| **Cut-Ins (6)** | `cutins/` | `hcmut.png`, `ussh.png`, `hcmus.png`, `uit.png`, `uth.png`, `uel.png` |
| **Skyboxes (3)** | `skyboxes/` | `stage_0_night.png`, `stage_1_hoda.png`, `stage_2_cyber.png` |
| **Logo + Rank (5)** | `ui/` | `logo.png`, `rank_s.png`, `rank_a.png`, `rank_b.png`, `rank_c.png` |

> **Tổng cộng:** 21 file ảnh (hỗ trợ cả `.png`, `.webp`, `.jpg`). Bạn có thể thả từng phần (ví dụ làm xong Portraits + Logo trước) rồi nhắn mình kiểm tra, tự tối ưu độ phân giải/tách nền (nếu cần), import vào Godot và build thẳng APK mới lên điện thoại `TECNO LI6`!
