# NOVA Signature Design System

## Direction
Cyberpunk luxury meets Apple minimalism. The product uses an obsidian canvas, restrained aurora lighting, translucent surfaces, generous spacing, and high-contrast typography. Visual effects support content; they never obscure it.

## Color tokens
| Token | Hex | Usage |
|---|---|---|
| Obsidian | #0A0A0F | Main app canvas |
| Deep | #05050A | Splash and immersive surfaces |
| Panel | #11111B | Elevated cards |
| Electric Violet | #8B5CF6 | Primary actions and focus |
| Nova Purple | #A855F7 | Gradient midpoint |
| Cyber Cyan | #06B6D4 | Secondary accent |
| Cyan Bright | #22D3EE | Active states and data |
| Nova Pink | #EC4899 | Reactions and creator accents |
| Muted | #9292A7 | Secondary copy |

## Typography
- Display: Space Grotesk / system sans fallback, weight 800–900, tight tracking.
- Body: Inter / system sans fallback, 13–15sp, line height 1.4–1.5.
- Metrics: tabular figures where supported, 11–18sp, bold.
- Labels: 9–11sp, uppercase, tracking 1.2–2.0.

## Spacing and shape
- Base spacing unit: 4dp.
- Screen gutters: 16–20dp on mobile.
- Card padding: 16–20dp.
- Card radius: 22–26dp.
- Controls: 16–20dp radius.
- Avatar: circular with a 2–3dp gradient ring.

## Surfaces and effects
- Glass: white at 4–6% opacity, 8–10% white border, 20–24 sigma blur.
- Aurora: violet upper-left, cyan right, pink lower-left; blur heavily and keep opacity low.
- Glow: violet shadow at 20–30% opacity, limited to primary actions.
- Motion: 220–320ms ease-out cubic for tabs and surfaces; avoid perpetual high-cost animation in scrolling lists.
- Loading: subtle violet-to-cyan shimmer, no flat grey skeleton blocks.

## Responsive behavior
- Mobile: single-column content, 16dp gutters, floating 5-item bottom navigation, safe-area-aware.
- Tablet: constrain reading width and use 2-column creator/discovery surfaces where content supports it.
- Desktop: future tablet/desktop layout can add a navigation rail and secondary discovery panel without changing tokens.

## Components
Implemented in `lib/design/nova_design.dart`:
- `NovaBackdrop`: aurora mesh background.
- `NovaGlassCard`: blurred translucent panel.
- `NovaGradientButton`: violet-purple-cyan primary CTA.
- `NovaBrand`: NOVA wordmark lockup.
- `NovaSectionHeading`: editorial page heading.
- `NovaBottomNav`: floating five-destination navigation.
- `NovaSkeleton`: animated shimmer placeholder.

## Backend contract
The design layer is presentation-only. Supabase remains the source of truth for auth, profiles, posts, likes, comments, stories, reels, chats, and notifications. Firebase remains FCM-only. Do not replace service calls with mock data to achieve visual polish.
