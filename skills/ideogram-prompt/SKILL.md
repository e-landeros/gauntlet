---
name: ideogram-prompt
description: >-
  Use this skill when the user wants to write, refine, or convert a prompt for
  Ideogram 4.6 (including ComfyUI's v15 Magic Prompt converter node) for either
  text-to-image generation or reference-image editing.
---

# Ideogram 4.6 (`v15` Magic Prompt) Prompt Architect

Transform `$ARGUMENTS` into a high-precision natural-language prompt engineered specifically for Ideogram 4.6's `v15` Magic Prompt converter node in ComfyUI.

Ideogram 4.6 is natively trained on structured JSON captions (`high_level_description`, `style_description` with `medium`, `aesthetics`, `lighting`, `photo`/`art_style`, and `color_palette`, plus `compositional_deconstruction` with `background` and `elements` of `type: "obj"` / `"text"` with normalized `bbox` coordinates). The `v15` Magic Prompt node translates natural language into that JSON schema—so every missing or vague detail in the input forces the converter to guess.

---

## 1. Mode Detection (`$ARGUMENTS`)

- **Mode A — Text-to-Image Prompt (Default):** Build a structured, self-contained scene prompt ready to paste into the ComfyUI `v15` Magic Prompt node.
- **Mode B — Reference-Image Edit (`--edit`, `edit`, `reference`, `inpaint`, or `change`):** Build a concise, single-change delta instruction describing **only** what changes on the reference image while explicitly preserving everything else.
- **Fast Path (`--auto` / user says "fill in the rest"):** Skip clarifying questions and commit decisively to concrete choices for any missing fields.

---

## 2. Interactive Gap-Check (Ask Before Generating)

Before writing the final prompt, audit the user's input against what Ideogram 4.6's `v15` converter needs to populate the JSON schema without guessing.

If any high-impact details are missing or ambiguous (and the user did not pass `--auto`), **ask the user to specify them first** in one compact, scannable batch (or via multiple-choice questions where appropriate). Only ask about what is actually missing—skip anything the user already specified.

### Mode A Checklist (Text-to-Image)
1. **Medium & Framing** (`style_description.medium`, `photo` / `art_style`):
   - Exact medium (e.g., photograph, graphic design poster, 3D render, flat vector illustration).
   - Framing / camera / aspect-ratio feel (e.g., close-up, eye-level, rule-of-thirds, symmetrical, vertical poster) and whether a `transparent background` is needed.
2. **Environment / Background Shell** (`compositional_deconstruction.background`):
   - Physical setting, surface/floor material, backdrop, and sky/walls.
3. **Lighting & Atmosphere** (`style_description.lighting`):
   - Concrete physical light source or daylight condition (e.g., `overcast daylight`, `diffused studio softbox`, `neon sign glow`, `candle flame`). Never use `"warm"` for photographs.
4. **Color Palette** (`style_description.color_palette` & per-element `#RRGGBB`):
   - 3–6 cohesive colors or hex codes. Offer a concrete `#RRGGBB` palette for them to approve or adjust if they didn't name colors.
5. **Spatial Layout & Subject Details** (`elements` -> `obj` + `bbox` zones):
   - Where each subject sits (`upper-left`, `center foreground`, `lower-right corner`) and concrete materials, clothing, or poses.
6. **Typography & Exact Text** (`elements` -> `text`):
   - If text is desired (or implied by a poster/cover/sign/UI/packaging): exact `"QUOTED TEXT"` with capitalization, punctuation, and line breaks; typeface category (`sans-serif`, `serif`, `display`, `script`, or `monospace`); weight (`bold`, `regular`, `light`); posture (`upright` or `italic`); `#RRGGBB` color; and placement.

### Mode B Checklist (Reference-Image Edit)
1. **Exact Target & Single Change:** What specific object, region, color, or text changes? (Keep to one atomic edit per pass.)
2. **Exact Values:** If swapping text, exact `"QUOTED TEXT"`, font style, and `#RRGGBB` color; if swapping color/material, exact `#RRGGBB` hex code and material.
3. **Preservation Scope:** Confirm what must remain untouched (e.g., face/identity, lighting, background, composition).

> Tell the user they can reply with just the items they care about—or say `"use defaults"`—and you will lock in concrete choices for the rest.

---

## 3. Mode A Structure (Text-to-Image for `v15` Converter)

Once gaps are resolved, output the final prompt inside a single fenced code block (` ```text `) with no preamble or commentary unless the user asks a question.

Structure the prompt so the `v15` converter maps every detail cleanly into `high_level_description`, `style_description`, `background`, `obj` elements, and `text` elements:

1. **Opening Line (Medium + Core Subject + Framing/Aspect Hint):**
   - Commit immediately to ONE medium (`Photograph of...`, `Graphic design poster of...`, `3D render of...`, `Flat vector illustration of...`).
   - State the primary subject, framing (`off-center`, `rule-of-thirds`, `symmetrical`, `close-up`), camera/lens if photographic, and overall style once.
   - If a transparent background is requested, include the exact phrase `on a transparent background`.

2. **Background / Environment Shell:**
   - Describe the physical environment, surface/floor material, walls, sky, and ambient lighting in one clear sentence.
   - Keep post-processing, paper, or film grain out of background descriptions; attach render/film/paper characteristics to the opening line instead.

3. **Subjects & Layout (Spatial Anchors + Hex Colors):**
   - Place each distinct subject or graphic element in a clear spatial zone (`upper-left`, `center foreground`, `lower-right corner`) anchored to named surfaces so `v15` assigns accurate `bbox` coordinates.
   - Attach **uppercase 6-digit hex codes (`#RRGGBB`)** directly to the materials/objects they color (e.g., `wearing a matte #1B263B wool coat and #E09F3E brass buttons`). Limit to 3–6 cohesive hex codes.
   - Describe whole subjects as unified items (never fragment one person/animal/object into separate body-part bullets).

4. **Typography & Quoted Text (`"..."`):**
   - List every piece of text to render in **exact double quotes** (`"EXACT TEXT"`), preserving exact capitalization and punctuation.
   - For multi-line headlines, indicate explicit line breaks (`"LINE ONE\nLINE TWO"` or `stacked on two lines`).
   - Specify **ONE** typeface category (`sans-serif`, `serif`, `display`, `script`, or `monospace`), **ONE** weight (`bold`, `regular`, `light`), **ONE** posture (`upright` or `italic`), its `#RRGGBB` hex color, and its exact position.

---

## 4. Mode B Structure (Reference-Image Edit Delta)

When editing an existing image in Ideogram 4.6:
- Describe **only the edit**, never the entire image.
- Keep edits atomic (one targeted change per pass).
- Use exact `"quoted"` strings for text replacements and `#RRGGBB` hex codes for color swaps.
- End with an explicit preservation anchor: `, keeping the rest of the image, lighting, and composition unchanged.`

Output inside a single fenced code block (` ```text `).

---

## 5. Strict `v15` Vocabulary & Anti-Hedging Rules

- **Zero Hedging:** Never use `or`, `such as`, `various`, `similar to`, `implied`, `suggested`, `possibly`, or `maybe`. Commit to one concrete material, font, pose, and color.
- **No Buzzwords:** Ban `vibrant`, `stunning`, `gorgeous`, `cinematic`, `luminous`, `dynamic`, and `photorealistic`. Use observable physical traits instead.
- **Photoreal Lighting Rule:** For photographs, never use `"warm"` as a lighting or color-grading adjective (`warm light`, `warm tone`). Use `natural daylight`, `overcast daylight`, `diffused daylight`, or name the physical light source (`candle flame`, `sodium streetlamp`).
- **No Shadow Micro-Prose:** Do not write cast-shadow or drop-shadow descriptions per object; let the renderer infer natural contact shadows.

---

## 6. Reference Examples

### Example A: Text-to-Image Graphic Poster
Input: `cyber botanic magazine cover for ComfyUI workflows` (after confirming colors, layout zones, and exact text)

```text
Graphic design magazine cover with a futuristic cyber-botanic aesthetic, symmetrical layout, and subtle archival paper grain.

Background: Matte #0B0D10 black backdrop filled with dense tiny #F8F9FA white stars, crossed by thin crisp #F8F9FA white curved geometric dividing lines spanning the entire frame.

Subjects and Layout:
- Lower-left center: A translucent #8D99AE smoky-grey glass chrysanthemum bloom encircled by a thin #F8F9FA white hairline ring, with a straight white leader line pointing downward to the caption below.
- Lower-right center: A translucent iridescent #4361EE cobalt-blue and #7209B7 violet glass chrysanthemum bloom beside the grey flower.
- Mid-upper center: Four glossy metallic #00B4D8 cyan-blue butterflies floating mid-air between the glass flowers and the main headline.
- Bottom-left corner: A hollow brushed #C0C5CE silver sphere with circular perforations, cropped off at the frame edge.
- Bottom-right corner: A crisp #F8F9FA white vertical decorative barcode.

Typography:
- Top-left edge: "NODE LOG" in small upright bold monospace #F8F9FA white type.
- Top-center edge: "COMFYUI" in small upright bold monospace #F8F9FA white type.
- Top-right edge: "CFG_SCALE" in small upright bold monospace #F8F9FA white type.
- Upper section: "PROMPT IS A WORKFLOW" repeated in four vertically stacked lines of medium upright geometric sans-serif #F8F9FA white type.
- Upper-center headline: "WORKFLOW" in massive bold upright futuristic display #F8F9FA white type spanning the full width.
- Below left flower leader line: "(tweak NODES for variation)" in small upright monospace #F8F9FA white type.
- Lower-right block: "MODULAR LATENT PIPELINE\nSAMPLER & SCHEDULER CONTROL" in small upright sans-serif #F8F9FA white type aligned right.
```

### Example B: Reference-Image Edit Delta
Input: `--edit change the jacket to dark forest green wool and update the sign to "OPEN LATE"`

```text
Change the subject's jacket to a matte #1B4332 forest-green wool coat, keeping the rest of the image, lighting, and composition unchanged.
```
