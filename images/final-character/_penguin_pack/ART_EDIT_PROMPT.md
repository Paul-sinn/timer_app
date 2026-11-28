# Current Santa stage 2 face correction — v5

Mode: built-in image generation. These are the CURRENT correction prompts.
All three poses have a closed solid orange beak and a cotton moustache above it.
The previously corrected Santa stage 1 is preserved.

## Face correction

```text
Use case: precise-object-edit.
Edit target: this existing THREE-POSE stage-2 Santa penguin sprite strip.
Make ONLY these two local face corrections consistently in ALL THREE poses:
1. CLOSE THE BEAK COMPLETELY. Replace the open oval mouth with ONE small SOLID GOLDEN-ORANGE CLOSED PENGUIN BEAK, shaped like a short horizontal pointed wedge / flattened diamond. It is opaque orange with a tiny highlight and at most a thin closed seam. There is NO visible mouth interior, dark opening, red tongue, black hole or circular ring. The penguin is quiet, mouth shut even in the blink pose. Remove the previous open oval and restore cream face where it used to be.
2. Add a clearly readable WHITE CURLED FAKE MOUSTACHE ABOVE the closed beak in EACH pose, including both arms-down standing-at-attention poses. Two modest white curled lobes meet in the centre ABOVE the beak; the ONE orange closed beak projects visibly just BELOW their centre. The fluffy white chin BEARD stays BELOW the beak. Vertical order: eyes → curled white moustache → solid closed orange beak → fluffy white beard. No extra orange nose above the moustache, no second beak, no moustache missing when arms are down.
Preserve the existing arm positions exactly: LEFT pose A both arms down; MIDDLE B only image-right flipper briefly touching the beard tie while the other remains down; RIGHT C both arms down with eyes blinking. Preserve the existing calm standing posture, feet, two gold coat buttons, red coat, cream trims, red hat/pompom to image-right, tan beard-tie bow, eyebrows, cheeks, same head/body size and same outline style.
Do not change the pose layout or clothing. Exactly 3 equal square cells in one 3:1 horizontal strip. Fixed camera, uniform same size in all three cells, stationary torso centre and foot baseline, entire character fits within each square with transparent gutters.
Preserve genuine transparent alpha background and crisp warm stepped pixel-like rendering. No background, ground, oval shadows, painted checkerboard, motion marks, text, labels or watermark.
Before returning, inspect EACH face: the beak is CLOSED and the white curled moustache is ABOVE it.
```

## Cotton texture refinement

```text
Use case: precise-object-edit.
Input 1 is the EDIT TARGET: three stage-2 Santa penguins. Their mouths are now CORRECTLY CLOSED, and their arm positions are correct. Preserve the CLOSED solid orange beaks and all poses exactly.
Input 2 is a STYLE REFERENCE for the cotton moustache ONLY. Do not import its baby body, bare belly, hat direction or arm stance.
ONE CHANGE to input 1: replace each thin, smooth, black-outlined handlebar moustache with a chunky fluffy CREAM-WHITE COTTON FAKE MOUSTACHE matching the warm BROWN stepped pixel outline, subtle block shading, thickness and tactile fur texture of input 2's moustache.
Keep TWO modest curled cotton lobes ABOVE the single closed orange beak, no sharp spiral tips. Match the target's beard/hat fur rendering. The moustache should look like part of this cozy pixel-like character, not a pasted vector sticker.
Apply this cotton moustache to ALL THREE target poses, especially the two arms-down resting poses. Keep the existing fluffy chin beard BELOW the closed beak. Keep the closed beak fully visible as one tiny solid orange wedge beneath the moustache; no mouth cavity, ring, tongue or open smile.
Everything else in input 1 stays the same: both arms down in A/C, one flipper briefly at beard tie in B, same eyes and blink, two gold buttons, coat, feet, hat, bell-free pompom and camera.
Keep the same 3:1 horizontal strip, three equal square cells, same scale and planted foot baseline, no cropping. Preserve TRUE transparent alpha. No background, floor, drop shadow, motion marks or text.
```
