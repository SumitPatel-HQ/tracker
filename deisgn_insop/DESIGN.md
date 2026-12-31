---
name: Mindful Spending
colors:
  surface: '#f4fcf0'
  surface-dim: '#d5dcd1'
  surface-bright: '#f4fcf0'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eef6eb'
  surface-container: '#e9f0e5'
  surface-container-high: '#e3eadf'
  surface-container-highest: '#dde5da'
  on-surface: '#161d17'
  on-surface-variant: '#434842'
  inverse-surface: '#2b322b'
  inverse-on-surface: '#ecf3e8'
  outline: '#737972'
  outline-variant: '#c3c8c0'
  surface-tint: '#4d6450'
  primary: '#4d6450'
  on-primary: '#ffffff'
  primary-container: '#8fa891'
  on-primary-container: '#273d2b'
  inverse-primary: '#b3cdb5'
  secondary: '#7e5700'
  on-secondary: '#ffffff'
  secondary-container: '#ffc255'
  on-secondary-container: '#734f00'
  tertiary: '#5f5e59'
  on-tertiary: '#ffffff'
  tertiary-container: '#a4a29c'
  on-tertiary-container: '#393834'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#cfe9d0'
  primary-fixed-dim: '#b3cdb5'
  on-primary-fixed: '#0a2010'
  on-primary-fixed-variant: '#364c39'
  secondary-fixed: '#ffdeac'
  secondary-fixed-dim: '#f9bc50'
  on-secondary-fixed: '#281900'
  on-secondary-fixed-variant: '#5f4100'
  tertiary-fixed: '#e5e2db'
  tertiary-fixed-dim: '#c9c6c0'
  on-tertiary-fixed: '#1c1c18'
  on-tertiary-fixed-variant: '#474742'
  background: '#f4fcf0'
  on-background: '#161d17'
  surface-variant: '#dde5da'
typography:
  display-lg:
    fontFamily: Manrope
    fontSize: 48px
    fontWeight: '800'
    lineHeight: 56px
    letterSpacing: -0.02em
  display-md:
    fontFamily: Manrope
    fontSize: 36px
    fontWeight: '700'
    lineHeight: 44px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Manrope
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  headline-sm-mobile:
    fontFamily: Manrope
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  body-lg:
    fontFamily: Manrope
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
  body-md:
    fontFamily: Manrope
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  label-md:
    fontFamily: Hanken Grotesk
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.05em
  label-sm:
    fontFamily: Hanken Grotesk
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 8px
  container-padding: 24px
  stack-sm: 12px
  stack-md: 24px
  stack-lg: 40px
  gutter: 16px
---

## Brand & Style

The design system is centered on the concept of **Intentionality**. It moves away from the high-stress, "move-fast" aesthetic of traditional fintech toward a philosophy of financial wellness and calm reflection. The target audience is the conscious spender—individuals who view their finances as an extension of their lifestyle and mental health.

The visual style is a blend of **Soft Minimalism** and **Tactile Modernism**. It prioritizes generous whitespace and a "quiet" interface to reduce cognitive load. The emotional response should be one of relief and clarity, achieved through desaturated earth tones and smooth, organic transitions. Every interaction is designed to feel deliberate, not frantic.

## Colors

The palette is anchored in nature-inspired tones to evoke a sense of grounding.

- **Primary (Sage):** A muted, desaturated green (`#8FA891`) used for key brand moments, success states, and primary navigation active states.
- **Secondary (Amber):** A warm, mustard-leaning amber (`#D9A036`) used sparingly for highlights, trend indicators, and active focal points in charts.
- **Surface (Off-White):** A warm gray/off-white (`#F4F1EA`) serves as the main canvas, providing a softer alternative to pure white.
- **Text (Charcoal-Green):** A deep, near-black green (`#242B24`) ensures high legibility while remaining softer than pure black.

**Dark Mode:** The base shifts to the deep charcoal-green (`#242B24`). Surfaces use a slightly lighter "Elevated Charcoal" to maintain depth, with the Amber accent remaining consistent to provide a glowing, high-contrast focal point.

## Typography

This design system utilizes **Manrope** for its modern, balanced, and slightly geometric characteristics that remain approachable.

**Data Focal Points:** Currency and balance displays use `display-lg` and `display-md` to ensure financial status is the primary visual anchor. These should always be bold to provide immediate clarity.

**Hierarchy:** Use `label-md` for secondary metadata (e.g., categories or dates) to create a distinct visual texture compared to body text. Ensure line heights are generous to maintain the "airy" and "calm" feel of the brand.

## Layout & Spacing

The layout philosophy follows a **Fluid Mobile Grid** with high internal breathing room.

- **Margins:** A standard 24px side margin is used to keep content away from the bezel and create a "contained" feeling.
- **Section Spacing:** Vertical stacks use 40px (`stack-lg`) between major sections to prevent the interface from feeling cluttered.
- **Safe Areas:** Adhere strictly to device safe areas, especially for floating action buttons or navigation bars.
- **Rhythm:** All spacing is a multiple of 8px, but the "intent" is to err on the side of more space rather than less. Content should never feel cramped against its container edges.

## Elevation & Depth

Depth in this design system is created through **Tonal Layers** and **Ambient Shadows** rather than harsh outlines.

- **Soft Shadows:** Cards use a very diffused, low-opacity shadow (typically 4-8% opacity) with a slight green/warm tint to match the palette. This makes elements feel like they are gently resting on the surface.
- **Layering:** Backgrounds are the most desaturated. Active cards or containers use the Off-White surface. 
- **Interaction:** Upon press, cards should slightly "sink" (reduce shadow) to provide tactile feedback without looking mechanical.
- **Glassmorphism:** Use sparingly for bottom navigation bars or top headers, utilizing a subtle backdrop blur (12px-20px) to maintain context of the content scrolling beneath.

## Shapes

The shape language is consistently **Rounded**, avoiding sharp corners to maintain the approachable and mindful vibe.

- **Cards & Containers:** Use a 20px radius to create a soft, friendly frame for data.
- **Buttons:** Primary buttons should be fully rounded (pill-shaped) to distinguish them as actionable.
- **Charts:** Line charts must use "smooth" or "monotone" interpolation—sharp angles in data visualization should be avoided to prevent a "volatile" aesthetic. Bar charts should have rounded tops.

## Components

- **Buttons:** Primary buttons use the Sage base with Charcoal-Green text. Secondary buttons use a ghost style with a subtle 1px Sage border.
- **Cards:** The central component. Must include 24px internal padding. Shadows are ambient and soft. Cards should group related data (e.g., Spending by Category) with clear, bold headers.
- **Chips:** Small, pill-shaped tags used for filtering. When active, they fill with Sage; when inactive, they use a slightly darker version of the surface color.
- **Input Fields:** Minimalist design with a soft-gray underline that turns Sage upon focus. Labels should float or reside above the input in `label-sm`.
- **Charts (The Focal Point):** 
    - **Line Charts:** Sage lines with Amber "glow" points for peaks or current values. 
    - **Donut Charts:** High-contrast sections using the primary/secondary palette, with a large "Total" value centered in `display-md`.
- **Progress Bars:** Thicker, 12px height with fully rounded ends. The "filled" portion should use a gradient from Sage to Amber to represent "intentional movement."