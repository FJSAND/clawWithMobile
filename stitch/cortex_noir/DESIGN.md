# Design System Specification: The Private Intelligence Framework

## 1. Overview & Creative North Star: "The Digital Obsidian"
This design system is built to transform the concept of "Local AI" from a technical utility into a premium, intimate sanctuary. The Creative North Star is **"The Digital Obsidian"**—a philosophy that emphasizes depth, privacy, and raw power. 

Unlike standard iOS apps that rely on flat surfaces and rigid lines, this system breaks the "template" look through **intentional atmospheric depth**. We reject the generic grid in favor of a layered, editorial approach where information breathes within deep, cosmic voids. By utilizing sophisticated glassmorphism and subtle tonal shifts, the UI feels less like a software interface and more like a high-end physical tool carved from dark glass and light.

---

## 2. Colors: The Palette of Intelligence
The color strategy is anchored in high-contrast "Intellectual Accents" against a "Void Background." 

### The Core Spectrum
*   **Primary (`#bd9dff`):** An electric violet representing the spark of local intelligence.
*   **Secondary (`#34b5fa`):** A vibrant blue used for secondary logic and active states.
*   **Surface/Background (`#060e20`):** A deep, midnight navy that provides more "soul" than pure black.

### The "No-Line" Rule
**Prohibit 1px solid borders for sectioning.** Boundaries must never be structural "fences." Instead:
*   Define sections through background shifts. A `surface-container-low` section sitting on a `surface` background is the standard for containment.
*   Use tonal transitions to guide the eye. If you think you need a line, use 16px of whitespace instead.

### Surface Hierarchy & Nesting
Treat the UI as a series of physical layers. Hierarchy is defined by "Z-index proximity":
1.  **Level 0 (Base):** `surface` (`#060e20`) — The foundation.
2.  **Level 1 (Sections):** `surface-container-low` (`#091328`) — Broad content groupings.
3.  **Level 2 (Interactive):** `surface-container` (`#0f1930`) — Card-level components.
4.  **Level 3 (Elevated):** `surface-container-highest` (`#192540`) — Modals and floating menus.

### The "Glass & Gradient" Rule
To achieve a "Signature" feel, apply **Glassmorphism** to all floating elements. Use `surface-variant` at 60% opacity with a `20px` backdrop blur. 
*   **Signature Textures:** Main CTAs should not be flat. Apply a linear gradient from `primary` (`#bd9dff`) to `primary-dim` (`#8a4cfc`) at a 135-degree angle to provide a sense of internal illumination.

---

## 3. Typography: Editorial Authority
We utilize two distinct typefaces to balance technical precision with human-centric design.

*   **Display & Headlines (Manrope):** Chosen for its geometric modernism and wide apertures.
    *   `display-lg`: 3.5rem / Tracking -2%. Use for hero moments only.
    *   `headline-md`: 1.75rem. Use for major section headers.
*   **Body & Labels (Inter):** A high-legibility "SF Pro style" face that ensures clarity in dense AI-generated data.
    *   `body-lg`: 1rem. The standard for AI chat responses.
    *   `title-sm`: 1rem (Medium weight). For navigation and sub-headers.

**Typographic Intent:** Always maintain high contrast. Use `on-surface` (`#dee5ff`) for primary text and `on-surface-variant` (`#a3aac4`) for metadata. Never use pure white.

---

## 4. Elevation & Depth: Tonal Layering
Forget shadows as a default; use **Tonal Layering**.

*   **The Layering Principle:** Place a `surface-container-lowest` card on a `surface-container-low` section to create a soft, natural lift. This mimics the way light hits physical objects without creating "dirty" dark shadows.
*   **Ambient Shadows:** For floating elements (Modals/Popovers), use an extra-diffused shadow: `Y: 20px, Blur: 40px, Color: primary (8% opacity)`. This creates a violet "glow" that feels powered by the AI rather than a standard drop shadow.
*   **The "Ghost Border" Fallback:** If accessibility requires a border, use `outline-variant` (`#40485d`) at **15% opacity**. This creates a "suggestion" of a border that only appears when the user focuses their vision.

---

## 5. Components

### Buttons
*   **Primary:** Gradient (Primary to Primary-Dim), `xl` (1.5rem) corner radius. No border. Text is `on-primary-fixed` (Black) for maximum punch.
*   **Secondary:** Glassmorphism (`surface-container-high` at 40% opacity) with a `Ghost Border`.

### AI Input Field
*   **Style:** `surface-container-highest` background. `xl` corner radius (24px). 
*   **Interaction:** When active, apply a 1px `Ghost Border` using the `secondary` color at 40% opacity. Forbid the default iOS blue highlight.

### Cards & Lists
*   **Constraint:** Forbid divider lines.
*   **Execution:** Use `md` (0.75rem) vertical spacing between list items. Use a subtle background shift (`surface-container-low`) on hover/press states to define the hit area.

### Chips (Intelligence Tags)
*   **Style:** `full` radius. Use `surface-variant` for the background. The text should be `primary` to denote that these are "smart" interactive elements.

---

## 6. Do's and Don'ts

### Do:
*   **Do** use asymmetrical layouts for Hero sections. Let a headline sit 24px further left than the body text to create a bespoke, editorial feel.
*   **Do** lean heavily into `xl` (1.5rem/24px) corner radiuses for large containers to soften the "tech" feel.
*   **Do** use `primary` gradients for active AI processing states to signify "life" in the machine.

### Don't:
*   **Don't** use 100% opaque borders. They kill the glass effect and make the UI feel "boxed in."
*   **Don't** use standard "System Blue." Every interactive element should use the `secondary` (`#34b5fa`) or `primary` (`#bd9dff`) tokens.
*   **Don't** use pure black `#000000` except for the absolute deepest background layers (`surface-container-lowest`).