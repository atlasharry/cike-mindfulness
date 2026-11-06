---
name: 此刻正念
description: 一句邀请，一个可以自然停留的光的空间。
colors:
  ground: "#F4F6F8"
  ground-dark: "#111A25"
  surface: "#FFFFFF"
  surface-dark: "#1C2937"
  ink: "#243345"
  ink-dark: "#E8EFF5"
  secondary: "#5C6C7D"
  secondary-dark: "#AABAC9"
  accent: "#345F91"
  accent-dark: "#A7C9EE"
  art-aqua: "#65C8D2"
  art-blue: "#537DB9"
  art-apricot: "#DBB286"
---

# 此刻正念：光的间隙

This is the approved V2 implementation direction under the user's autonomous redesign authorization. It replaces the rejected cream/green article-and-illustration prototype. Final documentation must reconcile these decisions with actual native captures and code.

## Overview

The interface offers a place to notice, not a task to finish. One concrete invitation and an uninterrupted luminous environment share the screen. The light has material depth and a stable center of gravity; it can recede when the user looks at the real world.

The signature is continuous spatial light: original translucent dimensional petals for hands/feet/breath, broad flowing light for sound/sight/emotion. Artwork is integrated into the surface rather than centered as an isolated logo. Navigation, sheets, forms and controls remain recognizably native.

## Colors

Use the adaptive pairs in the frontmatter. The palette is cool mineral white and blue-gray, with one cobalt interaction tint. Dark mode is deep blue, not a low-contrast inversion. Native tint must be a dynamic asset, so in-app appearance overrides update existing UIKit controls correctly.

Aqua, blue and restrained apricot belong to artwork, not arbitrary badges. Text sits in a stable quiet zone. Body-level secondary text must retain4.5:1 actual composited contrast. Native system materials are for navigation/sheets and genuine overlapping controls.

## Typography

Chinese system typography, natural line breaking and Dynamic Type. Invitations are regular/medium semantic title2-scale text, not oversized bold slogans. Primary anchor and supporting allowance/return text have distinct weights without a wall of disclaimer copy.

Home may use a restrained inline native title「此刻正念」; library/settings use native large titles. No English eyebrow, numbered categories, duration labels or decorative quotations. Source pages preserve authors/titles/research limitations in normal reading hierarchy.

## Layout

Home: a visible lockscreen-presence control, one actionable invitation, an approachable「留在这里」entry, and a clear way to choose another attention anchor. Artwork enters from the side/lower field; it does not force the invitation or action offscreen. No duplicated near-synonym lockscreen buttons, marketing stack or activity statistics.

Practice: generous full-screen light, stable anchor/support, top close and a quiet direct-exit action. Optional guidance and source access are secondary. No counter, progress, step metadata, timer controls or completion page. At accessibility sizes, text and exit lead; decorative space shrinks or disappears.

Library: concise rows with distinct context, optional static family artwork and practical favorites. Settings remains a clear native form. Recently opened is browsing history, not a scorecard.

## Elevation & Depth

Use material depth inside artwork: translucent membranes, occlusion, refractive-looking light and broad soft fields. Do not approximate quality with a collection of shadowed cards or glow behind every control. Avoid a zero-offset colored halo as the entire composition.

## Shapes

Petals have dimensional, asymmetric curved surfaces with independent phases. Hands meet, feet are grounded, breath is an offset open bloom. Flow surfaces are broad and continuous: wavefront, light curtain and coexisting volumes. Avoid identical ellipse wheels, sharp closed ribbons/flames and generic gradient orbs.

## Components

Native controls and one coherent interaction grammar:
- Family selection: invitation and field crossfade together, with a small native selection response.
- Practice entry/exit: continuous color/center of gravity across native presentation; no reward or finishing burst.
- Save: brief symbol-state replacement and optional user-enabled haptic, then still.
- Guidance: native sheet/disclosure with clear reading hierarchy, no numbered checklist.
- Artwork touch response: optional and subtle, never a required gesture or hidden primary control.
- Background, invisible surfaces and Reduce Motion: no continuous rendering; foreground resumes allowed motion without a task-resume prompt.

Use MotionTimeline's verified monotonic visible-scene clock. Shader/Canvas time updates only the graphical subtree, not text and navigation. Target up to20Hz for home and30Hz for immersive artwork; static thumbnails.

## Do's and Don'ts

- Lead with a real sensory invitation.
- Keep action names consistent and exits immediate.
- Make unbounded staying genuinely unbounded in code.
- Preserve evidence boundaries without exposing the agent's work process as product copy.
- Verify real native motion with videos and changed pixels; static frames alone are not acceptance.
- Do not add audio, hourly alerts, streaks, hidden countdowns or unearned efficacy claims.
