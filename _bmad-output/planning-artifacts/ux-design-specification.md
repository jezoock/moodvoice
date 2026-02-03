---
stepsCompleted: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
workflowComplete: true
completedAt: 2026-01-28
inputDocuments:
  - '_bmad-output/planning-artifacts/prd.md'
---

# UX Design Specification - MoodVoice

**Author:** Jez
**Date:** 2026-01-27

---

## Executive Summary

### Project Vision

MoodVoice is a voice-first emotional wellness companion built on the "Quiet Coach" paradigm. Unlike traditional wellness apps that demand active engagement through journaling, mood logging, or meditation sessions, MoodVoice creates a passive-first, adaptive relationship. Users speak naturally; the app listens, understands, and responds with appropriate intensity - supportive when struggling, direct when stable, clinical when in crisis.

The core promise: understand how you feel without requiring you to explain.

### Target Users

**Primary Audience:** Adults 25-55 experiencing regular stress, anxiety, or emotional volatility who:
- Actively dislike traditional wellness apps (too preachy, too much manual input)
- Want data-driven insights about their emotional patterns, not affirmations
- Value privacy and control over sensitive biometric data
- Need a supportive "check-in partner" in their daily routine, not a demanding coach

**Key User Mindsets:**
- Skeptics who need to be shown, not told (Jordan archetype)
- Busy professionals who can't commit to wellness "sessions" (Alex archetype)
- Caregivers with limited energy who need survival mode support (Morgan archetype)
- Vulnerable users who need protective escalation without feeling surveilled (Sam archetype)

### Key Design Challenges

1. **Voice-First Interaction Design** - Creating a voice interface that feels natural and immediate. Users must feel comfortable speaking without structured prompts, and feedback must feel accurate and responsive.

2. **Adaptive Tone Without Uncanny Valley** - Tone shifts (Standard → Neutral → Clinical) must feel like the same companion adjusting intensity, not different personalities. Users should feel understood, not monitored.

3. **Crisis UX Balance** - Safety features must be protective without feeling intrusive. Escalation should feel like a safety net, not surveillance. "I'm Okay" checks must feel caring, not nagging.

4. **Trust-Building Onboarding** - Skeptical users need transparency and control upfront. Biometric consent, privacy choices, and honest explanations must earn trust before first voice capture.

5. **Minimal Friction Habit Formation** - Morning Readiness checks must become effortless habit (<60 seconds). Every interaction must reduce friction to near-zero.

### Design Opportunities

1. **Anti-Wellness App Positioning** - Visual design and interactions reinforce "this is different" - no gamification badges, no streak guilt, no meditation mandates. Direct, honest, respectful of user intelligence.

2. **Beautiful Data Visualization** - Pattern insights and recovery ETAs presented through thoughtful, human-centered data visualization - not clinical dashboards or spreadsheet aesthetics. Data should feel insightful and warm, not cold and analytical.

3. **Adaptive Visual Intensity** - Beyond tone adaptation, the visual interface itself could respond to emotional state - calmer palettes on difficult days, richer detail when user is stable and curious.

4. **Pattern Visualization as Value Proof** - Monthly insights create powerful "aha" moments that demonstrate the app's understanding and justify continued engagement.

## Core User Experience

### Defining Experience

The core MoodVoice experience centers on the **voice check-in loop**: users speak naturally for under 60 seconds and receive immediate emotional understanding through their Readiness Score and adaptive feedback. This is the interaction that must feel magical - no prompts, no structure, just speak and be understood.

**Core Loop:**
1. User initiates check-in (one tap or widget)
2. User speaks naturally about how they feel or their day
3. App analyzes voice and provides Readiness Score (1-10)
4. App responds with appropriate tone and recommendations
5. User gains insight into their emotional state

The entire loop should complete in under 90 seconds, with the user speaking for 60 seconds or less.

### Platform Strategy

**Primary Platform:** Cross-platform mobile application (Flutter)
- iOS 14+ and Android 8.0+
- Touch-first interface optimized for one-handed use
- Home screen widget for frictionless check-in access

**Platform Capabilities:**
- Edge processing option - voice analysis on-device, never leaves phone
- Cloud processing option - more accurate, encrypted and immediately deleted
- Offline mode - view 7 days of history, access crisis resources
- Widget - display Readiness Score, quick check-in action

**Device Integration:**
- Microphone for voice capture (foreground only, never background)
- Haptics for breathing exercises
- Notifications (minimal by default, user-controlled)

### Effortless Interactions

**Must Be Zero-Friction:**
- Starting a check-in - one tap from app or widget
- Speaking - no prompts, no structure, just talk naturally
- Understanding results - Readiness Score is immediately clear
- Accessing help - crisis resources always 1 tap away
- Viewing history - cached locally, instant load

**Eliminate Competitor Friction:**
- No mood logging or manual input
- No mandatory meditation sessions
- No journaling requirements
- No streak guilt or gamification pressure
- No structured prompts to answer

### Critical Success Moments

1. **First Accurate Read** - When the app correctly identifies the user's emotional state on their first real check-in. This builds immediate trust and differentiates from "dumb" wellness apps.

2. **Meaningful Readiness Score** - When users look at their daily score and it genuinely reflects how they feel. The number becomes a trusted indicator, not arbitrary data.

3. **Natural Tone Shift** - When the app's response intensity adjusts to match user state and it feels appropriate, not jarring. The companion adapts, doesn't transform.

4. **Pattern Discovery** - When users see their first meaningful insight ("mornings lie to you" or "you need 48 hours to recover"). This proves the app understands them over time.

5. **Protective Safety Net** - When a vulnerable user feels cared for by the escalation system, not surveilled. The "I'm Okay" check feels like a friend checking in.

### Experience Principles

1. **Voice-First, Zero Friction** - Speaking naturally is always faster than tapping. Remove every possible step between intention and check-in completion.

2. **Accurate Before Fast** - Users will wait 3 seconds for an accurate emotional read. They won't forgive instant but wrong. Accuracy builds trust.

3. **Adaptive, Not Different** - Same companion, different intensity. Tone shifts should feel like a friend adjusting their approach, never like talking to a different entity.

4. **Data-Beautiful, Not Data-Dense** - Pattern insights and emotional data visualized warmly and clearly. No spreadsheet aesthetics, no clinical dashboards. Human-centered data design.

5. **Protective, Not Intrusive** - Safety features feel like a friend watching out for you, not a system monitoring you. Escalation is a safety net, not surveillance.

## Desired Emotional Response

### Primary Emotional Goals

**Core Emotional Promise:** Users should feel genuinely understood without having to explain themselves.

**Primary Emotions:**
1. **Understood** - "It gets me" - The app accurately perceives emotional state from natural speech
2. **Safe** - "Someone is watching out for me" - Protective escalation feels like a safety net
3. **Empowered** - "I have insight, not just feelings" - Patterns and predictions create agency
4. **Respected** - "It doesn't demand or guilt" - User controls engagement level entirely

### Emotional Journey Mapping

| Stage | Desired Feeling | Design Implication |
|-------|----------------|-------------------|
| **First Discovery** | Curious, intrigued | Anti-wellness positioning signals "this is different" |
| **Onboarding** | Trust building, in control | Transparent consent, meaningful privacy choices |
| **First Check-In** | Surprised accuracy | Immediate "it noticed" moment builds trust |
| **Daily Use** | Effortless, routine comfort | <60 second loop, widget access, no friction |
| **Seeing Patterns** | "Aha" insight, empowerment | Beautiful data visualization, actionable predictions |
| **Difficult Days** | Supported, not judged | Adaptive tone, survival mode, no forced optimism |
| **Crisis Moments** | Protected, not surveilled | "I'm Okay" check feels caring, not monitoring |
| **Returning** | Welcome, not guilted | No streaks, no "we missed you" manipulation |

### Micro-Emotions

**Cultivate:**
- Confidence in accuracy ("it understands")
- Trust in privacy ("my data is safe")
- Accomplishment from insight ("I learned something")
- Belonging with a companion ("it's on my side")
- Calm during difficulty ("I'm not alone")

**Prevent:**
- Confusion about what to say (no prompts needed)
- Skepticism about accuracy (prove it fast)
- Anxiety about surveillance (transparent, user-controlled)
- Frustration from friction (every tap matters)
- Guilt from non-use (zero streak pressure)

### Design Implications

**To Create "Understood":**
- Voice detection must be accurate enough to surprise users
- Responses should reflect detected nuance, not generic categories
- "I'm hearing..." language that mirrors back accurately

**To Create "Safe":**
- Trusted Circle framed as building a safety net, not surveillance setup
- Crisis resources always 1 tap away but not alarming in normal use
- "I'm Okay" check feels like a friend asking, not a system demanding

**To Create "Empowered":**
- Pattern visualization reveals insights users couldn't see alone
- Recovery ETAs give concrete predictions, not vague hope
- Data export enables users to advocate for themselves (Morgan journey)

**To Create "Respected":**
- Notifications off by default - users opt in
- No streaks, no badges, no gamification guilt
- Adaptive intensity means app meets user where they are

### Emotional Design Principles

1. **Prove Understanding Fast** - First check-in accuracy creates the "this is different" moment. Earn trust immediately.

2. **Match Intensity to State** - Never be more cheerful than the user's emotional state warrants. Survival mode on hard days.

3. **Safety Without Surveillance** - Protective features should feel like a friend watching out, never like monitoring software.

4. **Insight Over Affirmation** - Users want data and patterns, not "you've got this!" positivity. Respect their intelligence.

5. **Silence Is Respect** - Not contacting users is a feature. Every notification must earn its interruption.

## UX Pattern Analysis & Inspiration

### Inspiring Products Analysis

**Oura Ring**

Oura exemplifies data-driven wellness without preaching. Key UX strengths:

- **Readiness Score Simplicity** - Complex biometric data distilled into a single actionable number (1-100). Users don't need to interpret charts; they glance at a score and know their capacity.
- **Passive Intelligence** - The ring collects data without user effort. Value emerges from simply wearing it.
- **Trust Through Accuracy** - Oura earns credibility by being right. When users feel tired and the app confirms it, trust compounds.
- **Calm Visual Design** - Dark mode, muted colors, generous whitespace. The aesthetic communicates "quiet confidence" rather than screaming for attention.
- **Data Without Judgment** - Shows patterns and lets users draw conclusions. No "you should sleep more" lectures.

**Spotify Wrapped**

Spotify Wrapped demonstrates how to make personal data feel like a gift:

- **Pattern "Aha" Moments** - "You listened to this song 847 times" creates genuine surprise and self-insight. Users learn something about themselves.
- **Narrative Data Visualization** - Data presented as a story, not a report. Each insight builds on the last, creating anticipation.
- **Deeply Personal** - "YOUR year in music" - the emphasis on individual uniqueness makes generic data feel intimate.
- **Shareworthy Insights** - Patterns worth showing others. The design anticipates social sharing.
- **Delight in Discovery** - Annual reveal creates anticipation. The experience itself is rewarding.

### Transferable UX Patterns

**From Oura - Adopt:**

| Pattern | Application to MoodVoice |
|---------|-------------------------|
| Single-number summary | Emotional Readiness Score (1-10) as primary daily metric |
| Passive-first value | Voice check-in is the only active input; all insights flow automatically |
| Calm, confident aesthetic | Dark/muted palette, generous spacing, no visual noise |
| Prove accuracy early | First check-in must feel accurate to build trust |
| Show don't preach | Present patterns as data, not behavioral prescriptions |

**From Spotify Wrapped - Adopt:**

| Pattern | Application to MoodVoice |
|---------|-------------------------|
| Surprise self-insight | Monthly insights reveal patterns users couldn't see alone |
| Narrative visualization | Pattern data as story ("Your mornings vs. your afternoons") |
| Personal emphasis | "YOUR emotional patterns" - deeply individualized language |
| Anticipation design | Weekly/monthly insight reveals create positive anticipation |
| Shareable proof | Data export designed for showing therapists, family, employers |

**Interaction Patterns:**

- **Glanceable primary metric** - Readiness Score visible on widget, home screen, immediately upon open
- **Progressive disclosure** - Score first, details on demand, deep patterns for curious users
- **Minimal input, maximum insight** - 60-second voice input yields days of personalized value

### Anti-Patterns to Avoid

**Gamification Guilt:**
- No streaks - missing a day has no penalty or visible consequence
- No badges - accomplishment comes from insight, not collection
- No leaderboards - emotional wellness is not competitive
- No "levels" - users aren't "progressing" through arbitrary stages

**Manipulative Re-engagement:**
- No "We missed you!" notifications - silence is respect
- No guilt-based copy - returning users welcomed, not shamed
- No artificial urgency - no "check in now or lose your streak"

**Forced Engagement:**
- No mandatory tutorials - let users explore
- No session requirements - no "complete 10 minutes to see results"
- No celebration theater - no confetti, no sounds, no performative praise

**Toxic Positivity:**
- No "You've got this!" when users are struggling
- No forced optimism that dismisses real difficulty
- No minimizing language ("at least...", "look on the bright side...")

### Design Inspiration Strategy

**What to Adopt Directly:**

1. **Oura's Readiness Score model** - Single number that summarizes emotional capacity, compared to personal baseline
2. **Spotify Wrapped's insight narrative** - Monthly patterns presented as a story of self-discovery
3. **Oura's calm confidence aesthetic** - Visual design that whispers rather than shouts
4. **Both apps' respect for intelligence** - Data presented for interpretation, not instruction

**What to Adapt:**

1. **Oura's passive collection → Voice-activated** - MoodVoice requires one active moment (check-in) but keeps everything else automatic
2. **Spotify's annual reveal → Rolling insights** - Don't wait a year; surface patterns as they emerge (weekly trends, monthly summaries)
3. **Oura's health framing → Emotional framing** - Same data-driven approach, applied to emotional rather than physical readiness

**What to Explicitly Avoid:**

1. **Duolingo's streak model** - Guilt-based engagement destroys trust with this audience
2. **Headspace's session requirements** - Time commitments create friction and obligation
3. **Generic wellness app positivity** - "You're doing great!" feels hollow to skeptical users
4. **Notification-heavy engagement** - Every interruption must earn its place

**Unique to MoodVoice (Not Found in Inspiration):**

1. **Adaptive tone system** - Neither Oura nor Spotify adjust their communication based on detected state
2. **Crisis escalation UX** - Safety features require novel patterns not found in these apps
3. **Voice-first interaction** - Speaking naturally as primary input is unique to this product

## Design System Foundation

### Design System Choice

**Approach:** Custom Design System built on Flutter primitives

MoodVoice will use a fully custom design system rather than extending Material Design or other established frameworks. This decision prioritizes visual differentiation and brand uniqueness over development speed.

### Rationale for Selection

**Why Custom:**

1. **Anti-Wellness Differentiation** - Traditional wellness apps look similar (bright, cheerful, gamified). A custom system allows MoodVoice to visually signal "this is different" immediately.

2. **Oura-Inspired Aesthetic** - The calm, confident, dark aesthetic we're targeting doesn't map naturally to Material Design's patterns. Custom gives full control over the quiet, muted visual language.

3. **Adaptive Visual System** - MoodVoice needs UI that can shift intensity based on emotional state. A custom system can be architected for this from the ground up.

4. **Voice-First Novelty** - No existing design system has patterns for voice-first emotional interfaces. Custom components are needed regardless.

5. **Brand Investment** - Building a distinctive visual identity creates long-term brand value and competitive differentiation.

**Trade-offs Accepted:**

- Higher initial development investment
- Must build accessibility features intentionally (not inherited)
- Longer time to first working prototype
- Requires stronger design/development coordination

### Implementation Approach

**Foundation Layer:**
- Custom design tokens (colors, typography, spacing, motion)
- Built on Flutter's base widgets (Container, GestureDetector, AnimatedBuilder)
- No Material or Cupertino dependencies in core components

**Component Architecture:**
- Atomic design methodology (atoms → molecules → organisms → templates)
- All components built accessibility-first (screen reader, contrast, touch targets)
- State-aware components that respond to emotional context

**Key Custom Components Required:**
- Readiness Score display (the primary metric visualization)
- Voice check-in interface (recording, processing, feedback)
- Pattern visualization charts (weekly/monthly trends)
- Adaptive response cards (Standard/Neutral/Clinical variations)
- Trusted Circle management UI
- Crisis resource access (always-visible, non-alarming)

### Customization Strategy

**Design Token System:**

| Token Category | Approach |
|----------------|----------|
| **Colors** | Dark-first palette with muted accents; adaptive palettes for emotional states |
| **Typography** | Clean, readable sans-serif; no decorative fonts; clear hierarchy |
| **Spacing** | Generous whitespace (Oura influence); breathing room in layouts |
| **Motion** | Subtle, calming transitions; no bouncy or playful animations |
| **Elevation** | Minimal shadows; flat design with subtle depth cues |

**Adaptive Visual States:**

The design system must support three visual intensities matching the tone system:

| Tone Level | Visual Treatment |
|------------|-----------------|
| **Standard** | Default calm palette, full information density |
| **Neutral** | Slightly warmer tones, simplified UI, gentler transitions |
| **Clinical** | Most muted palette, maximum clarity, zero decorative elements |

**Accessibility Requirements:**
- WCAG 2.1 AA compliance minimum
- 4.5:1 contrast ratios for all text
- 44x44pt minimum touch targets
- Screen reader compatibility for all components
- No color-only information conveyance

## Detailed Interaction Design

### Defining Experience

**Core Interaction:** "Speak naturally and be understood."

In under 60 seconds, users say whatever's on their mind - no prompts, no structure - and MoodVoice accurately reflects their emotional state back to them with a Readiness Score.

**How Users Describe It:**
> "I just talk to it like I'm thinking out loud, and it tells me how I'm actually doing. It noticed I was stressed before I even realized it."

**Why This Matters:**
This interaction embodies the "Quiet Coach" philosophy. Unlike wellness apps that require active input (journaling, mood selection, meditation commitment), MoodVoice asks only for natural speech - something users already do - and returns genuine insight.

### User Mental Model

**Current User Behavior:**
- Ignore wellness apps requiring journaling or mood logging (too much friction)
- Distrust reductive mood selection ("Happy/Sad/Anxious" feels inadequate)
- Want what a perceptive friend provides - someone who notices without being told
- Value efficiency and respect for their time

**Mental Model Match:**
MoodVoice matches the mental model of **"talking to someone who actually listens"** - but without requiring another human's availability, attention, or emotional labor. It's the perceptive friend who always has time and never judges.

**Expectation Management:**
- Users expect to speak naturally, not answer questions
- Users expect immediate, accurate feedback
- Users expect the app to "get it" without extensive explanation
- Users do NOT expect perfection - they expect genuine effort to understand

### Success Criteria

**Core Experience Success Indicators:**

| Criteria | Measurement | Target |
|----------|-------------|--------|
| **Accuracy Surprise** | User agrees detected emotion matches their state | 80%+ alignment |
| **Effortlessness** | Time from tap to score received | <90 seconds total |
| **Immediate Value** | User finds Readiness Score meaningful | "That's about right" response |
| **Trust Building** | User returns for next check-in | Day 2 retention 60%+ |
| **Natural Speech** | User speaks freely without prompts | No "what do I say?" confusion |

**Success Feels Like:**
- "It noticed" - the app detected something the user felt but hadn't articulated
- "That's accurate" - the Readiness Score matches internal state
- "That was easy" - 60 seconds felt like nothing
- "I'll do this again" - low friction creates habit potential

### Novel UX Patterns

**Established Patterns Adapted:**

| Pattern | Source | MoodVoice Adaptation |
|---------|--------|---------------------|
| Voice input | Siri, Alexa, Google Assistant | Emotional detection from natural speech, not command parsing |
| Single-number metric | Oura Readiness Score | Emotional capacity instead of physical readiness |
| Progressive disclosure | Most data apps | Score first, nuance on demand, patterns for curious users |

**Novel Patterns Required:**

**1. Freeform Voice Analysis**
Unlike voice assistants that parse commands or chatbots that expect answers to questions, MoodVoice analyzes HOW users speak, not just WHAT they say. Users need zero training - "talk like you're thinking out loud" is the entire instruction.

**2. Adaptive Tone Response**
No existing product adjusts its communication tone based on detected emotional state in real-time. MoodVoice must pioneer this pattern:
- Standard tone for stable states
- Neutral tone for elevated stress
- Clinical tone for crisis indicators

**3. Protective Escalation UX**
Crisis features that feel like a safety net, not surveillance. The "I'm Okay" check pattern doesn't exist in wellness apps - it must feel like a friend asking, not a system demanding.

### Experience Mechanics

**Phase 1: Initiation**

| Element | Design |
|---------|--------|
| Entry points | App home, widget tap, notification response |
| Default state | Check-in ready (not buried in navigation) |
| Visual invitation | Calm mic indicator with "Ready when you are" |
| No pressure | No visible timer, no "hurry up" signals |

**Phase 2: Voice Capture**

| Element | Design |
|---------|--------|
| Recording indicator | Subtle animation showing active listening |
| Duration | ~60 seconds ideal, no hard limit visible |
| User control | Tap to finish, or natural pause detection |
| Interruption handling | Never interrupt with "I didn't catch that" |
| Guidance | None - freeform speech, no prompts |

**Phase 3: Processing & Feedback**

| Element | Design |
|---------|--------|
| Processing time | 2-3 seconds maximum |
| Processing indicator | Calm animation, not anxious spinner |
| Score presentation | Readiness Score (1-10) prominent and immediate |
| Baseline context | "Lower/higher than your usual X" |
| Emotional nuance | "I'm hearing..." language reflecting detected state |
| Tone adaptation | Response intensity matches detected emotional state |

**Phase 4: Completion**

| Element | Design |
|---------|--------|
| Recommendation | Optional, tone-appropriate, not forced |
| Closure feeling | "That's it" - user can close or explore |
| Data persistence | Score saved, patterns updated automatically |
| Celebration | None - calm acknowledgment only |
| Next action | Clear but optional paths (view patterns, close, etc.) |

## Visual Design Foundation

### Color System

**Philosophy:** Dark-first, muted palette that communicates calm confidence. Anti-wellness positioning through sophisticated restraint rather than cheerful brightness.

**Base Palette:**

| Token | Role | Direction | Rationale |
|-------|------|-----------|-----------|
| `background-primary` | App background | Deep charcoal (#121212 - #1A1A1A) | Calm, reduces eye strain, premium feel |
| `background-surface` | Cards, elevated elements | Slightly lighter (#1E1E1E - #252525) | Subtle depth without harsh contrast |
| `text-primary` | Main content | Off-white/cream (#F5F5F5 - #EBEBEB) | Softer than pure white, comfortable reading |
| `text-secondary` | De-emphasized content | Muted gray (#9E9E9E - #757575) | Clear hierarchy without competing |
| `accent-primary` | Interactive elements, focus | Muted teal (#5B9A8B - #4A8B7C) | Calm, trustworthy, distinctive |
| `accent-secondary` | Secondary actions | Softer teal variant | Supporting without competing |

**Semantic Colors:**

| Token | Usage | Color Direction |
|-------|-------|-----------------|
| `status-positive` | Good states, improvements | Muted green (not bright) |
| `status-warning` | Attention needed | Soft amber (not alarming) |
| `status-critical` | Crisis, urgent | Muted coral/red (serious but not panic) |
| `status-neutral` | Informational | Gray tones |

**Adaptive Emotional Palettes:**

The color system supports three visual intensities matching the tone system:

| Tone Level | Palette Adjustment | Visual Feel |
|------------|-------------------|-------------|
| **Standard** | Default muted teal accent | Calm, neutral, everyday confidence |
| **Neutral** | Warmer undertones, softer amber accents | Gentler, more supportive, approachable |
| **Clinical** | Cooler tones, reduced saturation | Serious, clear, maximum clarity |

**Color Anti-Patterns:**

| Avoid | Reason |
|-------|--------|
| Bright wellness greens | Too "healthy app" - signals traditional wellness |
| Saturated purples/pinks | Too playful - conflicts with serious positioning |
| Pure white (#FFFFFF) | Too harsh - undermines calm aesthetic |
| Bright alert reds | Reserve for true emergencies only |
| Gamification golds | No badges, no rewards coloring |

### Typography System

**Philosophy:** Clean, readable, quiet confidence. Typography should communicate, not decorate.

**Font Selection:**

| Role | Font | Rationale |
|------|------|-----------|
| **Primary** | Inter or SF Pro | Clean sans-serif, excellent readability, wide weight range |
| **Fallback** | System sans-serif | Native performance, familiar to users |
| **Monospace** | None needed | No code or technical display requirements |
| **Decorative** | None | Quiet confidence requires restraint |

**Type Scale:**

| Token | Size | Weight | Usage |
|-------|------|--------|-------|
| `display-large` | 48-64pt | Semibold | Readiness Score display |
| `display-medium` | 32-40pt | Semibold | Large metrics, emphasis |
| `heading-1` | 24-28pt | Semibold | Screen titles |
| `heading-2` | 18-20pt | Medium | Section headers |
| `heading-3` | 16-18pt | Medium | Subsection headers |
| `body-large` | 18pt | Regular | Primary content, responses |
| `body-default` | 16pt | Regular | Standard content |
| `body-small` | 14pt | Regular | Secondary content, captions |
| `caption` | 12pt | Regular | Timestamps, metadata |

**Typography Principles:**

1. **Readability First** - Comfortable line lengths (45-75 characters), generous line height (1.4-1.6)
2. **Clear Hierarchy** - Size and weight create obvious structure without decoration
3. **Number Clarity** - Tabular figures for scores ensure instant readability
4. **Adaptive Sizing** - Support system font size preferences for accessibility

**Readiness Score Typography:**

The Readiness Score is the most important typographic element:
- Large, prominent display (48-64pt)
- Semibold weight for confidence
- Tabular figures for alignment
- Baseline comparison in smaller, secondary text
- Color coding subtle (not traffic light obvious)

### Spacing & Layout Foundation

**Philosophy:** Generous whitespace creates calm. Breathing room communicates confidence. Dense layouts create anxiety.

**Spacing Scale (8px base):**

| Token | Value | Usage |
|-------|-------|-------|
| `space-xs` | 4px | Tight relationships (icon to label) |
| `space-sm` | 8px | Related elements within components |
| `space-md` | 16px | Component internal padding |
| `space-lg` | 24px | Between components |
| `space-xl` | 32px | Section separation |
| `space-2xl` | 48px | Major section breaks |
| `space-3xl` | 64px | Screen-level breathing room |

**Layout Principles:**

1. **Single Column Primary** - Check-in flow, results, patterns all use single-column layouts for focus
2. **Centered Score** - Readiness Score always prominent and centrally positioned
3. **Progressive Disclosure** - Primary info visible, details on demand
4. **Generous Margins** - 16-24px edge margins minimum
5. **Content Constraint** - Maximum content width for comfortable reading

**Touch Targets:**

| Element | Minimum Size | Rationale |
|---------|--------------|-----------|
| Primary buttons | 48x48px | Exceeds accessibility requirement |
| Secondary actions | 44x44px | Meets WCAG requirement |
| List items | 48px height | Easy tapping |
| Crisis access | 56x56px | Extra large for stressed users |

**Grid System:**

| Context | Approach |
|---------|----------|
| Mobile | Single column, edge-to-edge cards |
| Tablet (future) | 2-column where appropriate |
| Widget | Constrained, glanceable layout |

### Accessibility Considerations

**Color Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| Contrast ratios | 4.5:1 minimum for text, 3:1 for large text |
| Color independence | Never convey information by color alone |
| Dark mode native | Primary design is dark; light mode secondary |
| Reduced motion | Support prefers-reduced-motion |

**Typography Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| Dynamic type | Respect system font size preferences |
| Minimum size | 14px minimum for any text |
| Line spacing | 1.4-1.6 line height for readability |
| Font weight | Avoid thin weights (<400) for body text |

**Interaction Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| Touch targets | 44x44px minimum, 48px preferred |
| Focus indicators | Clear, visible focus states |
| Screen readers | All components have proper labels |
| Voice control | Support voice accessibility features |

**Cognitive Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| No time limits | Except explicit timers (breathing exercises) |
| Clear language | Plain language, no jargon |
| Predictable | Consistent navigation and interaction patterns |
| Error recovery | Clear error messages, easy correction |

## Responsive Design & Accessibility

### Responsive Strategy

**Platform Context:**
MoodVoice is a mobile-first Flutter application targeting iOS 14+ and Android 8.0+. The responsive strategy prioritizes mobile device variance rather than traditional web breakpoints.

**Mobile Device Strategy:**

| Device Class | Screen Width | Layout Approach |
|-------------|--------------|-----------------|
| **Compact phones** | 320-374px | Single column, reduced margins (12px), compact Score Circle |
| **Standard phones** | 375-413px | Primary design target, full neuromorphic depth effects |
| **Large phones** | 414-480px | Increased whitespace, larger touch targets |
| **Phablets** | 481-600px | Enhanced spacing, potential side margins |

**Design Adaptation Principles:**

1. **Fluid Scaling** - Components scale proportionally within device class ranges
2. **Content Prioritization** - Readiness Score always prominent regardless of size
3. **Touch Target Consistency** - Minimum 48px maintained across all sizes
4. **Neuromorphic Depth** - Shadow intensity scales subtly with screen size

**Widget Strategy:**

| Widget Size | Content Priority |
|------------|-----------------|
| **Small (2x2)** | Readiness Score only, quick check-in tap |
| **Medium (4x2)** | Score + baseline comparison + check-in button |
| **Large (4x4)** | Score + mini-trend + comparison + check-in |

**Future Tablet Consideration:**

Tablet support is out of initial scope but the design system accommodates future expansion:
- Two-column layouts for pattern visualization
- Side-by-side check-in and history views
- Enhanced data density for larger screens

### Breakpoint Strategy

**Flutter-Specific Approach:**

Rather than traditional CSS breakpoints, MoodVoice uses Flutter's `LayoutBuilder` and `MediaQuery` for responsive behavior:

| Breakpoint | Width Range | Target Devices |
|------------|-------------|----------------|
| `compact` | < 375px | Small phones (iPhone SE) |
| `standard` | 375-413px | Design target (most phones) |
| `large` | 414-600px | Large phones, phablets |
| `tablet` | > 600px | Future consideration |

**Responsive Components:**

| Component | Compact | Standard | Large |
|-----------|---------|----------|-------|
| **Score Circle** | 180px diameter | 220px diameter | 260px diameter |
| **Voice Button** | 64px | 80px | 96px |
| **Insight Cards** | Full width, 12px margins | Full width, 16px margins | Full width, 24px margins |
| **Navigation** | Bottom bar, icon-only | Bottom bar, icon + label | Bottom bar, expanded labels |

**Orientation Handling:**

- **Portrait (primary)** - All core interactions optimized
- **Landscape** - Supported but not optimized; voice check-in adapts gracefully
- **Orientation lock** - User choice, no forced lock

### Accessibility Strategy

**WCAG 2.1 AA Compliance** (established requirement)

**Voice-First Accessibility:**

MoodVoice's voice-first design creates unique accessibility considerations:

| Feature | Accessibility Benefit |
|---------|----------------------|
| **Voice input** | Reduces motor demands for input |
| **Large touch targets** | 48px minimum, 56px for crisis |
| **Single-column layouts** | Screen reader navigation clarity |
| **Neuromorphic depth** | Visual hierarchy without color dependence |

**Color Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| **Contrast ratios** | 4.5:1 minimum for text on warm gray (#E8E4E1) background |
| **Color independence** | Score Circle uses size + number, not just color |
| **Adaptive palettes** | All tone variations maintain contrast requirements |
| **Focus states** | Sage green (#7D9D8C) focus rings with sufficient contrast |

**Motor Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| **Touch targets** | 48x48px minimum, 56x56px for crisis resources |
| **One-handed operation** | Primary actions in bottom 2/3 of screen |
| **Voice control** | iOS VoiceControl and Android Voice Access support |
| **Gesture alternatives** | All swipe actions have tap alternatives |

**Visual Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| **Dynamic Type** | Support iOS/Android system font scaling (up to 200%) |
| **Reduced motion** | Honor `prefers-reduced-motion`, disable animations |
| **High contrast** | Support system high contrast modes |
| **Screen magnification** | UI remains functional when magnified |

**Cognitive Accessibility:**

| Requirement | Implementation |
|-------------|----------------|
| **No time pressure** | Voice capture has no visible timer |
| **Clear language** | Plain language, "I'm hearing..." not clinical terms |
| **Predictable patterns** | Consistent navigation, no hidden gestures |
| **Error recovery** | Gentle error messages, easy retry options |

**Screen Reader Support:**

| Component | Accessibility Label Pattern |
|-----------|----------------------------|
| **Score Circle** | "Readiness Score: [X] out of 10, [higher/lower] than your usual [Y]" |
| **Voice Button** | "Start voice check-in, double tap to begin" |
| **Insight Cards** | "Insight: [title], [summary description]" |
| **Crisis Resources** | "Emergency resources, always available" |

### Testing Strategy

**Device Testing Matrix:**

| Platform | Devices | Priority |
|----------|---------|----------|
| **iOS** | iPhone SE (compact), iPhone 14 (standard), iPhone 14 Pro Max (large) | P0 |
| **Android** | Pixel 5 (standard), Samsung S23 (large), budget Android (performance) | P0 |
| **Widgets** | iOS Home Screen, Android widgets | P1 |

**Accessibility Testing:**

| Test Type | Tools/Methods | Frequency |
|-----------|---------------|-----------|
| **Automated** | Flutter accessibility testing, Accessibility Scanner (Android) | Every build |
| **VoiceOver** | Manual iOS testing | Weekly |
| **TalkBack** | Manual Android testing | Weekly |
| **Keyboard** | External keyboard navigation (tablet prep) | Sprint |
| **Color blindness** | Simulator testing for protanopia, deuteranopia | Design phase |

**Voice-Specific Testing:**

| Test Type | Validation |
|-----------|-----------|
| **Quiet environments** | Voice capture clarity |
| **Noisy environments** | Background noise handling |
| **Accents/speech patterns** | Diverse voice sample testing |
| **Accessibility speech** | Users with speech differences |

**User Testing with Diverse Abilities:**

- Include users with motor impairments in usability testing
- Include users with visual impairments for screen reader validation
- Include users with cognitive differences for flow comprehension
- Include users with speech differences for voice analysis validation

### Implementation Guidelines

**Responsive Development:**

| Guideline | Implementation |
|-----------|----------------|
| **Relative units** | Use Flutter's logical pixels, not hard-coded values |
| **Flexible layouts** | `Flexible`, `Expanded`, `ConstrainedBox` for adaptation |
| **Safe areas** | Always respect `SafeArea` for notches and system UI |
| **Text scaling** | Use `MediaQuery.textScaleFactor` for font adjustments |
| **Image assets** | 1x, 2x, 3x assets for all device densities |

**Accessibility Development:**

| Guideline | Implementation |
|-----------|----------------|
| **Semantic widgets** | Use `Semantics` widget for all custom components |
| **Focus management** | Explicit focus traversal for check-in flow |
| **Labels** | `semanticsLabel` on all interactive elements |
| **Announcements** | `SemanticsService.announce()` for state changes |
| **Testing** | Integration tests with `AccessibilityGuideline` |

**Neuromorphic Accessibility:**

| Challenge | Solution |
|-----------|----------|
| **Subtle depth** | Ensure raised/inset states have semantic meaning |
| **Shadow reliance** | Never rely solely on shadows for state indication |
| **Light palette** | Warm gray (#E8E4E1) maintains text contrast |
| **Focus visibility** | Sage green focus rings visible against neuromorphic surfaces |

**Performance Considerations:**

| Requirement | Implementation |
|-------------|----------------|
| **Animation performance** | 60fps on mid-range devices |
| **Shadow rendering** | Optimize neuromorphic shadows for older devices |
| **Font loading** | System fonts primary, no web font latency |
| **Accessibility tree** | Minimal tree depth for screen reader performance |
