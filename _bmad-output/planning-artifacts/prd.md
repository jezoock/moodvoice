---
stepsCompleted: ['step-01-init', 'step-02-discovery', 'step-03-success', 'step-04-journeys', 'step-05-domain', 'step-06-innovation', 'step-07-project-type', 'step-08-scoping', 'step-09-functional', 'step-10-nonfunctional', 'step-11-polish']
classification:
  projectType: mobile_app
  domain: healthcare
  complexity: high
  projectContext: brownfield
inputDocuments:
  - './docs/MoodVoice_PRD.md'
  - './docs/MoodVoice_PRD_Technical_Specifications.md'
  - './docs/MoodVoice_PRD_Monetization_Strategy.md'
  - './_bmad-output/brainstorming/brainstorming-session-2026-01-27.md'
documentCounts:
  briefs: 0
  research: 0
  brainstorming: 1
  projectDocs: 3
workflowType: 'prd'
---

# Product Requirements Document - MoodVoice

**Author:** Jez
**Date:** 2026-01-27
**Version:** 1.0
**Status:** Draft

## Executive Summary

### Vision

MoodVoice is a voice-first emotional wellness companion that understands how you feel without requiring you to explain. By analyzing natural speech patterns, it provides daily emotional readiness insights, adaptive support that matches your state, and a protective safety net for difficult moments.

### Product Differentiator

**The "Quiet Coach" Paradigm:** Unlike traditional wellness apps that demand active engagement (journaling, mood logging, meditation sessions), MoodVoice creates a passive-first, adaptive relationship. Users speak naturally; the app listens, understands, and responds with the right intensity—supportive when you're struggling, direct when you're stable, clinical when you're in crisis.

**Key Differentiators:**
- **Voice-first detection** - No manual mood tracking; just speak naturally
- **Adaptive tone architecture** - Same personality, adjustable intensity based on emotional state
- **Protective escalation** - Graduated response from supportive to clinical to professional referral
- **Personal pattern intelligence** - Recovery predictions based on your history, not generic advice

### Target Users

**Primary:** Adults (25-55) experiencing regular stress, anxiety, or emotional volatility who:
- Dislike traditional wellness apps (too preachy, too much manual input)
- Want data-driven insights about their emotional patterns
- Value privacy and control over their sensitive data
- Would benefit from a supportive "check-in partner" in their daily routine

**Secondary (Future Phases):**
- Executives seeking performance-framed emotional management
- Parents managing caregiver stress with limited time
- Teens needing discreet, judgment-free emotional support
- Enterprise HR teams seeking aggregate wellness insights

### Technical Context

- **Platform:** Cross-platform mobile (Flutter) for iOS and Android
- **Core Technology:** Speech Emotion Recognition (SER) with edge and cloud processing options
- **Domain:** Healthcare-adjacent (general wellness positioning, not medical device)
- **Complexity:** High (voice biometrics, crisis features, regulatory considerations)

## Success Criteria

### User Success

**Core Experience Success:**
- Users complete voice check-ins in under 60 seconds and receive accurate emotional assessment
- Readiness Score provides actionable daily capacity insight that users find valuable
- Adaptive tone shifts feel natural and appropriate to emotional state (not jarring or patronizing)
- Pattern predictions prove accurate enough that users trust and act on them

**Safety & Trust Success:**
- Users complete Trusted Circle setup during onboarding (target: 60%+ completion)
- Crisis escalation feels protective, not intrusive ("better to check unnecessarily than miss something")
- Professional referral pathway feels like a warm handoff, not abandonment
- Users feel safer knowing the system is watching out for them

**Engagement Success:**
- Users return for morning Readiness Score check-ins (habit formation within 2 weeks)
- "I'm Okay" check-ins feel respectful, not annoying
- Secondary features (Sanctuary Mode guidance, journey visualization) create upgrade anticipation

### Business Success

**Acquisition & Conversion (3-month targets):**
- 10,000+ downloads in first 90 days
- Free → Premium conversion rate: 4-6% (above industry average of 2-3%)
- Day 7 retention: 40%+
- Day 30 retention: 25%+

**Engagement & Value (12-month targets):**
- DAU/MAU ratio: 25%+ (indicating strong habit formation)
- Weekly active users performing 5+ check-ins/week: 60% of actives
- Deep Dive pack attach rate: 15% of Premium subscribers
- NPS score: 50+ (promoter territory for wellness apps)

**Revenue Indicators:**
- ARPU growth quarter-over-quarter
- LTV:CAC ratio of 3:1 or better
- B2B pilot interest from 3+ enterprise prospects by month 6

### Technical Success

**Performance:**
- Emotion detection latency: <3 seconds end-to-end
- App cold start: <2 seconds
- Voice analysis accuracy: 85%+ alignment with user-reported emotional state

**Privacy & Security:**
- Edge processing for basic emotion detection (voice never leaves device for standard analysis)
- TLS 1.3 for all data in transit
- AES-256 encryption for any stored audio segments
- Zero PII in analytics pipeline

**Reliability:**
- 99.5% API uptime
- Graceful degradation when offline (cached recommendations, local pattern display)
- Crisis features available even with degraded connectivity

### Measurable Outcomes

| Metric | MVP Target | Growth Target |
|--------|------------|---------------|
| Check-in completion rate | 80% | 90% |
| Readiness Score daily usage | 50% of actives | 70% of actives |
| Trusted Circle setup | 60% | 75% |
| Pattern prediction accuracy | 70% | 85% |
| Premium conversion | 4% | 8% |
| Day 30 retention | 25% | 40% |

## Product Scope

### MVP - Full Feature Set

All 63 functional requirements are included in the MVP. This comprehensive scope delivers the complete "Quiet Coach" experience from day one.

**Core Loop:**
- Voice check-in with natural speech (no structured prompts)
- Emotion detection via SER (edge and cloud options)
- Morning Emotional Readiness Score (1-10 scale with baseline comparison)
- Adaptive response system (Standard → Neutral → Clinical tone levels)
- Pattern learning (trigger identification, multi-day trends)
- Recovery ETA predictions based on personal history
- Monthly insights summarizing emotional patterns

**Safety & Crisis Support:**
- Escalation architecture (Standard → Neutral → Clinical → Professional referral)
- Tiered consent system (pre-authorized crisis actions)
- Trusted Circle setup with configurable notification preferences
- Proactive crisis detection (voice + language analysis)
- "I'm Okay" check before external contact
- Trusted Circle SMS/push notifications
- Crisis resources always 1 tap away (including offline)

**Engagement & Recommendations:**
- Context-aware recommendations (movement, breathing, etc.)
- External music playlist recommendations (Spotify/Apple Music)
- Home screen widget (Readiness Score, quick check-in)
- Configurable notifications (minimal by default)
- Haptic feedback for breathing exercises

**Privacy & Data Management:**
- Biometric consent flow before first voice capture
- Edge vs. cloud processing choice
- Data export (PDF/CSV)
- Full data deletion capability
- 7-day local cache for offline browsing

### Post-MVP Roadmap

**Phase 2 - Wearables & Depth (Month 6-9):**
- HealthKit / Google Fit integration (HRV, sleep, heart rate)
- Multi-signal confidence scoring (voice + biometrics agreement)
- Apple Watch / Wear OS companion app
- Passive check-in days (silent monitoring option)

**Phase 3 - Environment & Social (Month 9-12):**
- Smart home integration (mood-responsive lighting, Sanctuary Mode automation)
- Buddy Mode (real friend accountability)
- Anonymous community features
- In-app music playback with biometric sync

**Phase 4 - Segments & Scale (Month 12+):**
- Executive Mode (performance framing, ROI language)
- Parent Mode (micro-moments, guilt interruption)
- Teen Mode (disguised identity, judgment-free support)
- B2B Enterprise Dashboard with aggregate analytics
- Clinical research partnerships

## User Journeys

### Journey 1: Alex - The Daily Check-In Loop

**Persona:** Alex, 28, UX designer at a startup. Prone to anxiety spirals but doesn't like "wellness apps" that feel preachy. Downloaded MoodVoice after a particularly rough week when deadlines piled up and sleep went out the window.

**Opening Scene:**
Alex wakes up groggy after another night of fragmented sleep. The alarm goes off and there's already a pit in their stomach thinking about the day ahead. They grab their phone and see a gentle notification: "Good morning. 30 seconds for your Readiness check?"

**Rising Action:**
Alex speaks into the phone - just talking about the day ahead, nothing structured. "I've got that client presentation at 2, and I didn't sleep well, and I'm already stressed about it..."

Within seconds, the app responds. Not with toxic positivity. The voice is warm but measured: "I'm hearing some tension in your voice this morning. Your Readiness Score is 4/10 - lower than your usual 6. That presentation is weighing on you."

Alex is surprised - it noticed. The app continues: "On days like this, you typically feel more grounded after movement. Would a 5-minute stretch help, or do you need something else?"

Alex does the stretch. Checks in again at lunch. The app notices the improvement: "You're at 6 now. The afternoon might be easier than your morning brain predicted."

**Climax:**
The presentation goes fine. That evening, Alex does another check-in. The app says: "You've had 3 high-anxiety mornings this week, but they've all resolved by afternoon. Your pattern: morning dread doesn't match afternoon reality. Worth remembering next time?"

Alex pauses. That's... actually useful insight.

**Resolution:**
Two weeks later, Alex wakes up anxious but remembers the pattern. Instead of spiraling, they think "mornings lie to me" and push through. The app has become a reality-check partner, not a preachy coach.

**Requirements Revealed:**
- Voice check-in with natural speech (no structured prompts)
- Emotion detection with nuance (not just "happy/sad")
- Readiness Score display with personalized baseline comparison
- Pattern recognition across multiple check-ins
- Recovery ETA predictions
- Recommendation engine (movement, breathing, etc.)
- Non-preachy, direct communication tone

---

### Journey 2: Sam - The Escalation Path

**Persona:** Sam, 34, recently divorced, sharing custody of two kids. Most days are manageable, but some nights after dropping the kids back at their other parent's house, the emptiness hits hard. Sam set up the Trusted Circle during onboarding "just in case" - adding their sister Maya.

**Opening Scene:**
It's 11pm on a Sunday. The apartment is quiet. Sam does a check-in, voice flat: "Kids are gone for the week. I don't know why I bother with any of this."

The app's tone shifts immediately - still the same voice, but gentler, more direct: "I'm hearing something heavy tonight, Sam. This isn't your usual tired. Can you tell me more about what's going on?"

**Rising Action:**
Sam talks. The app listens, occasionally reflecting back: "It sounds like the transition days are the hardest." No advice yet. No solutions. Just presence.

After a few minutes, Sam says something that triggers the next level: "Sometimes I wonder if everyone would be better off if I just... disappeared."

The app pauses, then shifts to clinical mode - warmer but unmistakably serious: "Sam, I want to make sure I understand. When you say 'disappeared' - are you having thoughts of hurting yourself?"

Sam hesitates, then: "I don't know. Maybe. Not really. I just feel so pointless."

**Climax:**
The app responds: "Thank you for being honest with me. What you're feeling is real, and you don't have to figure it out alone. I'd like to check in with you more closely tonight. Is that okay?"

Sam agrees. The app continues: "You set up Maya as your trusted contact. I'm not going to call her right now because you're talking to me. But if you go quiet and don't respond to my check-in in an hour, I'll reach out to her. Does that feel okay, or would you rather I contact her now?"

Sam feels a strange relief: someone is watching. They choose to keep talking. The app offers to connect them with a crisis text line - not pushing, just offering. Sam doesn't take it tonight, but knows it's there.

**Resolution:**
At midnight, Sam gets the gentle check-in: "Still here with you. How are you feeling now?"

Sam responds: "Still sad. But less alone."

The next morning, the app follows up: "Last night was hard. I'm glad you talked to me. Your Monday Readiness shows you're depleted - be gentle with yourself today. Would you like me to suggest something small that might help?"

**Requirements Revealed:**
- Tone escalation system (Standard → Neutral → Clinical)
- Keyword/phrase detection for crisis indicators
- Tiered consent system (pre-authorized check-ins)
- Trusted Circle integration with configurable notification rules
- "I'm Okay" check before external contact
- Crisis resource warm handoff (text lines, professional help)
- Follow-up after difficult nights
- Clear positioning: bridge to help, not replacement

---

### Journey 3: Jordan - The Skeptical Onboarding

**Persona:** Jordan, 31, software engineer. Downloaded MoodVoice because their therapist suggested tracking moods between sessions, but they're skeptical of "woo-woo wellness apps." They want data, not affirmations.

**Opening Scene:**
Jordan opens the app for the first time. They're immediately on guard for manipulation tactics - dark patterns, guilt trips, gamification nonsense.

Instead, the onboarding is straightforward: "I analyze your voice to understand how you're feeling. I'll never make you fill out mood logs or journals. Just talk when you want to."

Jordan thinks: "Okay, at least it's honest about what it does."

**Rising Action:**
The consent screen appears. Not buried in terms of service - front and center: "Voice is sensitive data. Here's exactly what happens to yours."

Three options:
1. **Edge processing** - Analysis happens on your phone. I never hear your actual voice.
2. **Cloud processing** - More accurate, but audio briefly touches our servers (encrypted, deleted immediately)
3. **Research contribution** - Help improve emotion detection for everyone (fully anonymized)

Jordan picks option 1. They appreciate the choice.

Next: Trusted Circle setup. The app explains: "If you're ever in serious distress and go quiet, I can reach out to someone you trust. This is optional, but most people find it reassuring."

Jordan hesitates. They add their partner, Alex, but set it to "only in emergencies" and require the "I'm Okay" check first.

**Climax:**
First voice check-in. Jordan speaks matter-of-factly: "Fine, let's see what you've got. I'm feeling neutral. Maybe slightly annoyed that I have to do this."

The app responds: "Your voice suggests you're more guarded than annoyed - maybe skeptical? Fair enough. I'll earn your trust over time. Check in whenever you want, or don't. I'm not going to nag you."

Jordan laughs. That was unexpectedly... not annoying.

**Resolution:**
Over the next week, Jordan does sporadic check-ins. The app doesn't push. When Jordan mentions their therapy appointment, the app offers: "Would it help to see your check-in patterns before your session? Some people find it useful for their therapist."

Jordan realizes: this could actually be a useful tool, not a replacement for therapy but a data layer for it.

**Requirements Revealed:**
- Transparent, non-manipulative onboarding
- Clear privacy controls with meaningful choices
- Edge vs. cloud processing options
- Trusted Circle setup with granular permissions
- No forced engagement or guilt-based notifications
- Therapist/professional integration value proposition
- Skeptic-friendly tone (direct, not flowery)
- Historical pattern export/sharing capability

---

### Journey 4: Morgan - The Pattern Recognition Value

**Persona:** Morgan, 45, nurse and primary caregiver for aging parent. Chronic sleep deprivation, high stress, but "fine" most days because there's no other option. The Readiness Score caught their attention because it promised to help them manage limited energy.

**Opening Scene:**
Morgan has been using MoodVoice for three months. The morning Readiness check is now habit - 30 seconds while the coffee brews. Today's score: 3/10. The app's tone is gentler than usual: "Morgan, this is your lowest score in two weeks. What's happening?"

Morgan sighs: "Mom had a bad night. I was up at 2am, 4am, 5:30am. I have a 12-hour shift today."

**Rising Action:**
The app responds with adapted intensity - no cheerful suggestions, just acknowledgment: "That's a brutal night. Your body is running on fumes. Today is about survival, not optimization."

It offers one thing: "Your drive to work is 20 minutes. I have a breathing exercise that might give you 10% more capacity. Or I can just play calming music and leave you alone. What do you need?"

Morgan picks the music. The app doesn't judge.

At lunch, Morgan does a quick check-in. Score: 4/10. The app notes: "Slight improvement. You typically hit your lowest point around 3pm on days like this. Want me to check in then?"

Morgan agrees. At 3pm, the notification comes: "Checking in. How are you holding up?"

Morgan admits they're struggling. The app responds: "You're 4 hours from the end of your shift. On similar days, you've felt 2 points better by evening. You can do this."

**Climax:**
Sunday morning. Morgan opens Monthly Insights for the first time. The app shows patterns they'd never noticed:
- Readiness drops 2 points the day after their parent's doctor appointments
- Recovery takes 48 hours, not 24
- Their best days cluster around Wednesdays (midweek respite care day)

Morgan stares at the data. "I need more respite care. This proves it."

**Resolution:**
Morgan shows the insights to their sibling: "Look, I'm not being dramatic. The data shows I'm crashing every week and it takes two days to recover. We need to split care differently."

The sibling, who'd been skeptical, sees the pattern. They adjust the schedule. Morgan's baseline Readiness improves from 5 to 6.5 over the next month.

**Requirements Revealed:**
- Long-term pattern recognition across weeks/months
- Context-aware recommendations based on capacity
- Adaptive suggestion intensity (survival mode vs. optimization mode)
- Predictive check-ins at likely low points
- Monthly insights with visualized patterns
- Shareable data for external conversations
- Caregiver-specific considerations (no guilt, no "self-care" preaching)
- Recovery ETA calibrated to personal history

---

### Journey 5: Riley - The B2B Admin (Future State)

**Persona:** Riley, 38, HR Director at a 200-person company piloting "MoodVoice for Business." They're responsible for employee wellness programs but skeptical of surveillance-adjacent tools.

**Opening Scene:**
Riley is evaluating MoodVoice for a company-wide pilot. Their first question to the sales team: "How do you prevent this from becoming a surveillance tool that managers use against employees?"

The answer: "Employees opt-in individually. You see aggregated, anonymized data only - like 'engineering team stress elevated 15% this sprint' - never individual scores. You can't see who's using it or what they're saying."

**Rising Action:**
Riley runs a 50-person pilot in the customer support department. After 8 weeks, they access the admin dashboard.

The data shows:
- Team-level patterns: Stress spikes on Mondays (case backlog) and Thursdays (leadership meetings)
- Recovery patterns: Stress doesn't resolve by end of day - it carries to the next morning
- Anonymized insight: "12% of participants triggered crisis support features this quarter"

Riley can't see who those 12% are. But they can see the support team needs help.

**Climax:**
Riley brings the data to leadership: "Our Thursday meetings are measurably stressing the team, and they're not recovering. We need to change the format or cancel them."

Leadership pushes back: "That's anecdotal."

Riley shows the aggregate data: "It's not. Here's the pattern across 8 weeks and 50 people."

The meeting format changes.

**Resolution:**
Six months later, MoodVoice for Business is company-wide. Riley monitors aggregate trends and uses them to advocate for structural changes - never individual surveillance, always systemic improvement.

**Requirements Revealed:**
- B2B admin dashboard with aggregate-only data
- Individual privacy guarantees (no manager access to individual data)
- Opt-in model for employees
- Department/team-level trend visualization
- Pattern correlation with business events (meetings, sprints, deadlines)
- Anonymized crisis support usage metrics
- Export capabilities for leadership presentations
- Clear boundaries between wellness support and performance management

---

### Journey Requirements Summary

| Journey | Primary MVP Features Exercised | Key Capabilities Needed |
|---------|-------------------------------|------------------------|
| **Alex (Core Loop)** | Readiness Score, Pattern Learning, Adaptive Recommendations | Voice analysis, baseline tracking, pattern detection, recommendation engine |
| **Sam (Crisis Path)** | Escalation Architecture, Trusted Circle, Crisis Support | Tone shifting, crisis detection, consent management, external notifications |
| **Jordan (Onboarding)** | Consent Tiers, Privacy Controls, First-Time Experience | Transparent onboarding, edge processing option, permission management |
| **Morgan (Patterns)** | Monthly Insights, Recovery ETAs, Long-term Value | Historical analysis, insight generation, sharable reports |
| **Riley (B2B Admin)** | Enterprise Dashboard, Aggregate Analytics | Admin portal, anonymization, team-level reporting |

**Capability Categories Revealed:**

1. **Voice Analysis & Emotion Detection** - Core SER functionality with nuance
2. **Readiness Scoring** - Daily capacity assessment with personal baselines
3. **Pattern Recognition** - Multi-day/week/month trend identification
4. **Adaptive Response System** - Tone and intensity shifting based on state
5. **Escalation Architecture** - Standard → Neutral → Clinical → Professional path
6. **Safety & Trust Infrastructure** - Trusted Circle, consent tiers, crisis resources
7. **Privacy-First Design** - Edge processing, transparent controls, anonymization
8. **Insights & Reporting** - Personal patterns, shareable data, aggregate analytics
9. **Recommendation Engine** - Context-aware suggestions matched to capacity

## Domain-Specific Requirements

### Regulatory Positioning

**Classification Strategy: General Wellness Application**

MoodVoice is positioned as a **general wellness application**, not a medical device. This classification is maintained by:

**What We Claim:**
- Emotional awareness and self-reflection tool
- Pattern recognition for personal insight
- Wellness recommendations (not prescriptions)
- Bridge to professional help (not replacement)

**What We Do NOT Claim:**
- Diagnosis of mental health conditions (depression, anxiety disorders, PTSD, etc.)
- Treatment or therapy for any condition
- Clinical-grade accuracy in emotion detection
- Prevention of suicide or self-harm (we provide resources, not guarantees)

**Regulatory Boundaries:**

| Boundary | Approach |
|----------|----------|
| FDA SaMD | Avoid by not making diagnostic/treatment claims |
| FTC Wellness Claims | Ensure marketing matches actual capabilities |
| State Mental Health Laws | Position as wellness tool, not telehealth |

**Required Language (All User-Facing):**
- "MoodVoice is a wellness tool, not a medical device"
- "This is not a substitute for professional mental health care"
- "If you're in crisis, please contact emergency services or a crisis hotline"
- "Emotion detection is for self-awareness, not clinical diagnosis"

### Privacy & Data Protection

**HIPAA Considerations:**

| Scenario | HIPAA Status | Approach |
|----------|--------------|----------|
| B2C standalone app | Likely NOT covered entity | Follow HIPAA-like practices anyway |
| B2B with healthcare employers | May be Business Associate | BA Agreement capability required |
| Therapist integration (future) | Likely covered | Full HIPAA compliance required |

**MVP Approach:** Build with HIPAA-compatible architecture even if not legally required. This enables future healthcare integrations and demonstrates trustworthiness.

**Data Classification:**

| Data Type | Sensitivity | Handling |
|-----------|-------------|----------|
| Voice recordings | HIGH (biometric) | Edge processing preferred; if cloud, encrypt + delete immediately |
| Emotion detection results | MEDIUM | Encrypted at rest, user-controlled retention |
| Readiness Scores | MEDIUM | Stored for pattern analysis, user can delete |
| Check-in transcripts | HIGH | User controls storage; default to not storing |
| Trusted Circle contacts | HIGH | Encrypted, never shared with third parties |
| Aggregate B2B analytics | LOW | Fully anonymized, no individual identification possible |

**Privacy Principles:**
1. **Data Minimization** - Collect only what's needed for functionality
2. **Purpose Limitation** - Use data only for stated purposes
3. **User Control** - Users can access, export, and delete their data
4. **Transparency** - Clear explanations of what data is collected and why
5. **Security by Default** - Encryption, access controls, audit logging

### Biometric Data Compliance

**Voice as Biometric Data:**

Voice patterns can identify individuals and reveal health information. Several jurisdictions have specific biometric data laws:

| Jurisdiction | Law | Key Requirements |
|--------------|-----|------------------|
| Illinois | BIPA | Written consent, retention policy, no sale of data |
| Texas | CUBI | Consent before capture, reasonable security |
| Washington | HB 1493 | Notice and consent for commercial purposes |
| EU | GDPR Art. 9 | Explicit consent for biometric processing |
| California | CCPA/CPRA | Disclosure, opt-out rights, sensitive data protections |

**Compliance Approach:**
1. **Explicit Consent** - Clear, affirmative consent before first voice capture
2. **Granular Options** - Edge vs. cloud processing choice
3. **Retention Policy** - Published policy on how long voice data is kept
4. **No Sale** - Never sell voice data or emotion profiles
5. **Right to Delete** - Users can delete all voice-derived data

**Consent Flow Requirements:**
- Consent captured BEFORE first voice recording
- Plain language explanation (no legal jargon)
- Separate consent for: (1) voice analysis, (2) cloud processing, (3) research contribution
- Re-consent if processing purposes change
- Easy withdrawal mechanism

### Crisis Feature Liability

**The Duty of Care Challenge:**

By offering crisis detection and Trusted Circle alerts, MoodVoice takes on responsibility. This must be carefully bounded.

**Liability Boundaries:**

| Feature | What We Promise | What We DON'T Promise |
|---------|-----------------|----------------------|
| Crisis Detection | Best-effort keyword/tone detection | 100% detection of all crises |
| Trusted Circle Alerts | Attempt to notify designated contacts | Guarantee notification reaches them |
| Crisis Resources | Provide hotline numbers and resources | Replace emergency services |
| Escalation Path | Offer warm handoff to professionals | Provide professional care ourselves |

**Required Disclaimers:**
- "MoodVoice is not a crisis intervention service"
- "In emergencies, contact 911 or your local emergency services"
- "Trusted Circle alerts are best-effort and may not reach contacts"
- "This app does not replace professional mental health care"

**Technical Safeguards:**
1. **Audit Logging** - Log all crisis detections and escalation attempts
2. **Delivery Confirmation** - Track whether Trusted Circle notifications were delivered
3. **Fallback Resources** - Always show crisis hotline numbers, even if other features fail
4. **Offline Capability** - Crisis resources available even without connectivity

**Legal Review Required:**
- Terms of Service must clearly limit liability
- Privacy Policy must address crisis data handling
- User Agreement must include crisis feature acknowledgment
- Consider professional liability insurance for crisis features

### Integration Requirements

**Healthcare System Integration (Future State):**

For B2B healthcare or therapist integration:

| Integration | Standard | Considerations |
|-------------|----------|----------------|
| EHR/EMR Systems | HL7 FHIR | Would require HIPAA compliance |
| Telehealth Platforms | HIPAA-compliant APIs | BA Agreements required |
| Insurance Billing | N/A | Not pursuing clinical billing |
| Research Institutions | IRB approval | Anonymized data only |

**MVP Integration Scope:**
- Spotify/Apple Music (playlist recommendations) - Standard OAuth
- Export to PDF/CSV (for sharing with therapists) - User-initiated only
- No direct healthcare system integration in MVP

### Risk Mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| False negative on crisis detection | Medium | Critical | Conservative thresholds, always show resources, clear disclaimers |
| Trusted Circle notification failure | Low | High | Delivery confirmation, retry logic, fallback to SMS |
| Voice data breach | Low | Critical | Edge processing default, encryption, minimal retention |
| Regulatory reclassification (FDA) | Low | High | Avoid clinical claims, monitor regulatory guidance |
| BIPA class action | Medium | High | Robust consent flow, no Illinois-specific marketing until compliant |
| User harm from bad recommendation | Low | Medium | Recommendations are suggestions, not prescriptions; disclaimers |
| B2B misuse (employee surveillance) | Medium | High | Aggregate-only admin access, clear employee privacy protections |

**Ongoing Compliance:**
- Quarterly review of regulatory landscape (FDA digital health guidance, state privacy laws)
- Annual privacy impact assessment
- Legal review of marketing claims before campaigns
- Incident response plan for data breaches or crisis feature failures

### Domain Requirements Summary

**MVP Must-Haves:**
1. Clear "general wellness" positioning in all user-facing content
2. Biometric consent flow before first voice capture
3. Edge processing option for privacy-conscious users
4. Crisis disclaimers and always-visible hotline resources
5. Audit logging for crisis detection events
6. Data export capability for users
7. HIPAA-compatible architecture (even if not legally required)

**Post-MVP Considerations:**
1. HIPAA Business Associate Agreement capability for B2B healthcare
2. State-by-state biometric law compliance review
3. Professional liability insurance evaluation
4. Therapist integration with proper data sharing controls

## Innovation & Novel Patterns

### Detected Innovation Areas

**Primary Innovation: The "Quiet Coach" Paradigm**

MoodVoice introduces a fundamentally different approach to emotional wellness apps. Rather than requiring active engagement (journaling, mood logging, meditation sessions), it creates a **passive-first, adaptive relationship** that feels more like a perceptive friend than a wellness tool.

| Innovation | Description | Why It Matters |
|------------|-------------|----------------|
| **Voice-First Detection** | Natural speech analysis replaces manual mood tracking | Removes friction that kills wellness app retention |
| **Adaptive Tone Architecture** | Single personality that shifts intensity based on detected state | Builds genuine relationship vs. feeling like different apps |
| **Protective Escalation** | Graduated response from supportive to clinical to professional | Fills the gap between "I'm fine" and "call 911" |
| **Personal Pattern Intelligence** | Recovery ETAs based on individual history | Provides hope grounded in personal data, not generic advice |
| **Navigation Metaphor** | Emotional wellness as journey with routes, rerouting, destinations | Removes stigma, makes abstract feelings concrete and manageable |

**Innovation Combination Effect:**

The individual features are not entirely new. What's novel is their **integration**:

```
Traditional Wellness App:
User → Manual Input → Generic Response → User Disengages

MoodVoice Approach:
User Speaks Naturally → Voice Analysis → Adaptive Response → Pattern Learning → Personalized Predictions → Protective Safety Net
```

This creates a **compounding relationship** where the app becomes more valuable over time, not less.

### Market Context & Competitive Landscape

**Current Market State:**

| Competitor | Approach | Gap MoodVoice Fills |
|------------|----------|---------------------|
| **Calm/Headspace** | Content libraries requiring active session selection | Passive detection, no session commitment needed |
| **Daylio/Moodfit** | Manual mood logging with charts | Voice removes logging friction entirely |
| **Woebot/Wysa** | Chatbot-based CBT delivery | Adaptive tone vs. fixed therapeutic scripts |
| **Crisis Text Line** | Reactive crisis intervention | Proactive detection before crisis escalates |
| **Apple Health/Fitbit** | Biometric tracking without emotional context | Voice adds emotional layer to quantified self |

**White Space Identified:**

No current product combines:
1. Passive emotion detection (voice)
2. Adaptive personality response
3. Proactive crisis prevention
4. Personal pattern-based predictions

MoodVoice occupies the intersection of **emotion AI**, **wellness apps**, and **safety technology**.

**Emerging Trends Alignment:**
- Growing acceptance of AI companions (Character.ai, Replika adoption)
- Voice interface normalization (Alexa, Siri daily use)
- Mental health destigmatization (especially post-2020)
- Employer wellness investment (B2B opportunity)

### Validation Approach

**Innovation Risk:** Novel combinations may not resonate with users as expected.

**Validation Strategy:**

| Innovation Component | Validation Method | Success Signal |
|---------------------|-------------------|----------------|
| Voice-first detection | A/B test: voice vs. manual check-in | Higher completion rate, same accuracy |
| Adaptive tone | User sentiment analysis on tone shifts | "Felt appropriate" ratings >80% |
| Escalation architecture | Simulated crisis scenarios in beta | Correct escalation level triggered >90% |
| Pattern predictions | Accuracy tracking over 30-day cohort | Prediction accuracy >70% |
| Navigation metaphor | Concept testing with target personas | Comprehension and appeal scores |

**Phased Validation:**

1. **Alpha (Internal):** Core voice detection accuracy, tone shift appropriateness
2. **Beta (Limited):** Pattern prediction accuracy, escalation path testing with informed consent
3. **Soft Launch:** Real-world crisis feature monitoring, retention vs. competitors
4. **Scale:** A/B test secondary features, segment mode validation

**Key Metrics to Watch:**
- Time-to-value: How quickly do users experience the "aha" moment?
- Habit formation: Do users return for Readiness Score unprompted?
- Trust signals: Do users complete Trusted Circle setup?
- Pattern value: Do users reference insights in their lives?

### Risk Mitigation

**Innovation Risks & Fallbacks:**

| Risk | Likelihood | Impact | Mitigation | Fallback |
|------|------------|--------|------------|----------|
| Voice detection accuracy insufficient | Medium | High | Hybrid approach: voice + optional manual confirmation | Manual mood selection as backup input |
| Users reject adaptive tone as "creepy" | Low | High | User control over tone intensity, transparency about how it works | Fixed tone option in settings |
| Escalation triggers false positives | Medium | Medium | Conservative thresholds, "I'm Okay" check | User can disable proactive outreach |
| Pattern predictions feel inaccurate | Medium | Medium | Confidence indicators, "learning period" framing | Hide predictions until 30-day history |
| Navigation metaphor confuses users | Low | Low | A/B test with traditional progress UI | Traditional dashboard fallback |
| Crisis features create liability exposure | Medium | Critical | Legal disclaimers, conservative detection, professional handoff | Reduce crisis features to resource links only |

**De-risking Through Design:**

1. **Progressive Disclosure:** Don't show all innovation at once - reveal features as users engage
2. **User Control:** Every innovative feature has an off switch
3. **Transparency:** Explain why tone shifted, why prediction was made
4. **Conservative Defaults:** Err toward less intervention until trust is established
5. **Feedback Loops:** "Was this helpful?" after every interaction to calibrate

**Competitive Moat Considerations:**

The innovation is defensible through:
- **Data network effects:** More users = better pattern models = better predictions
- **Personal history lock-in:** User's emotional history becomes valuable over time
- **Trust accumulation:** Crisis features build trust that's hard to rebuild elsewhere
- **Voice model training:** Proprietary emotion detection tuned to wellness context

## Mobile App Specific Requirements

### Project-Type Overview

MoodVoice is a **cross-platform mobile application** built with **Flutter**, targeting both iOS and Android. The app prioritizes privacy (foreground-only processing), user control (configurable features), and the "quiet coach" philosophy (minimal default notifications).

### Platform Requirements

**Framework & Architecture:**

| Aspect | Decision | Rationale |
|--------|----------|-----------|
| **Framework** | Flutter | Single codebase, strong audio library support, good performance for real-time features |
| **Minimum iOS** | iOS 14+ | Covers 95%+ of active devices, required for modern privacy APIs |
| **Minimum Android** | Android 8.0 (API 26)+ | Covers 90%+ of active devices, required for notification channels |
| **State Management** | TBD (Riverpod/Bloc recommended) | Needs architectural decision |
| **Local Storage** | Hive or SQLite | Encrypted local database for sensitive emotional data |

**Flutter-Specific Considerations:**
- Audio capture: `flutter_sound` or `record` package for voice recording
- On-device ML: `tflite_flutter` for edge emotion detection
- Background limits: No background processing - all voice analysis in foreground
- Platform channels: May need native code for advanced audio features

### Device Permissions

| Permission | Platform | Usage | User Control |
|------------|----------|-------|--------------|
| **Microphone** | iOS/Android | Voice check-ins, emotion detection | Configurable: check-ins only (default) or always-on |
| **Notifications** | iOS/Android | Readiness reminders, crisis check-ins, pattern insights | All notification types individually configurable |
| **Contacts** | iOS/Android | Trusted Circle setup | Optional, only if user enables |
| **Internet** | iOS/Android | Cloud processing (if selected), sync, recommendations | Required for full functionality |
| **Haptics/Vibration** | iOS/Android | Breathing exercises, calming feedback | System-controlled |

**Permission Request Strategy:**
- Request microphone permission at first check-in, not on app launch
- Explain why each permission is needed in plain language
- Graceful degradation if permissions denied (show what features are limited)
- Never request unnecessary permissions

### Offline Mode

**Offline Capabilities (Limited Scope):**

| Feature | Offline Availability |
|---------|---------------------|
| View historical check-ins | Yes (last 7 days cached) |
| View Readiness Score history | Yes (last 7 days cached) |
| View pattern insights | Yes (cached) |
| Crisis hotline numbers | Yes (always cached) |
| Trusted Circle contact info | Yes (always cached) |
| Perform voice check-in | No (requires connectivity) |
| Receive recommendations | No (requires connectivity) |
| Sync with cloud | No (queued until online) |

**Local Data Cache:**
- **Duration:** 7 days of check-in history
- **Storage:** Encrypted local database
- **Sync:** Automatic sync when connectivity restored
- **Crisis data:** Always cached regardless of connectivity

**Offline UX:**
- Clear indicator when offline
- Explain which features are unavailable
- Crisis resources always one tap away

### Push Notification Strategy

**Philosophy:** Align with "quiet coach" - minimal by default, user controls expansion.

**Notification Types:**

| Type | Default | User Configurable | Description |
|------|---------|-------------------|-------------|
| Morning Readiness Reminder | OFF | Yes | "Ready for your morning check-in?" |
| Crisis Check-In ("I'm Okay") | ON | Yes (but warned) | Safety check during escalation |
| Trusted Circle Alert | ON | N/A (to contacts) | Alert sent to emergency contacts |
| Pattern Insight | OFF | Yes | "You've been stressed 3 days..." |
| Weekly Summary | OFF | Yes | "Here's your week in review" |
| Feature Updates | OFF | Yes | New features, tips |

**Notification Rules:**
- **Quiet Hours:** Respect system Do Not Disturb; no non-crisis notifications 10pm-7am by default
- **Frequency Caps:** Maximum 1 non-crisis notification per day unless user increases
- **Crisis Override:** Crisis-related notifications bypass quiet hours and caps
- **Snooze Options:** Easy snooze/disable from notification itself

**Default Configuration:**
- Morning Reminder: OFF
- Pattern Insights: OFF
- Weekly Summary: OFF
- Crisis Check-Ins: ON (required for safety features)

Users must explicitly opt-in to additional notifications.

### Store Compliance

**Apple App Store (iOS):**

| Requirement | Approach |
|-------------|----------|
| **Category** | Health & Fitness (not Medical - avoids stricter review) |
| **Privacy Nutrition Labels** | Declare: microphone, health data, usage data |
| **App Tracking Transparency** | Not required if no cross-app tracking |
| **In-App Purchase** | Premium subscription, Deep Dive packs |
| **Review Considerations** | Crisis features may require additional review; prepare documentation |
| **Age Rating** | 12+ (emotional content, crisis references) |

**Google Play Store (Android):**

| Requirement | Approach |
|-------------|----------|
| **Category** | Health & Fitness |
| **Data Safety Section** | Declare: voice recordings (processed, not stored by default), emotional data, contacts (optional) |
| **Sensitive Permissions** | Microphone justification: "Required for voice-based emotion detection" |
| **Target API Level** | Latest required API level (currently 34+) |
| **Age Rating** | Teen (equivalent to iOS 12+) |

**Both Platforms:**
- No geographic restrictions at launch (monitor BIPA situation in Illinois)
- Accessibility: WCAG 2.1 AA compliance for core flows
- Localization: English first, structure for future i18n

### Implementation Considerations

**Audio Capture & Processing Flow:**

1. User Initiates Check-In
2. Request Microphone (if not granted)
3. Capture Audio (foreground only)
4. User Setting determines: Edge or Cloud processing
5. Edge: TFLite on-device OR Cloud: Encrypted upload
6. Emotion Detection performed
7. Results displayed and stored locally

**Home Screen Widget:**

| Platform | Implementation | Displays |
|----------|----------------|----------|
| iOS | WidgetKit | Readiness Score, last check-in time, quick action to check in |
| Android | Glance (Jetpack) or traditional widgets | Same as iOS |

**Widget Considerations:**
- Update frequency: After each check-in, or hourly if stale
- Tap action: Deep link to check-in flow
- Privacy: Show score only, no emotional details on home screen
- Offline: Show cached score with "Last updated X ago"

**Phase 2 Roadmap (Out of MVP Scope):**
- HealthKit / Google Fit integration (sleep, HRV)
- Apple Watch / Wear OS companion app
- Background audio analysis option
- Always-on microphone mode enhancements

## Project Scoping & Phased Development

### MVP Strategy & Philosophy

**MVP Approach: Experience MVP (Full Feature Set)**

MoodVoice's value is in the **relationship quality**. The MVP includes all 63 functional requirements to deliver the complete "Quiet Coach" experience from launch. Users will feel understood, supported, and protected from day one.

**Core MVP Principle:**
> "If a user can complete a voice check-in, feel genuinely understood, and know that someone (or something) is watching out for them—the MVP works."

**Resource Requirements:**

| Role | Count | Responsibility |
|------|-------|----------------|
| Flutter Developer | 2 | Mobile app, local storage, UI |
| ML/Audio Engineer | 1 | SER integration, TFLite optimization |
| Backend Developer | 1 | API, cloud processing, data sync |
| UX/Content Designer | 1 | Adaptive tone scripting, UX flows |
| Product/QA | 1 | Testing, especially crisis flows |

**Estimated MVP Team:** 5-6 people

### MVP User Journey Coverage

| Journey | Support Level | Key Capabilities |
|---------|---------------|------------------|
| **Alex (Core Loop)** | Full | Voice check-in, Readiness Score, patterns, recommendations |
| **Sam (Crisis Path)** | Full | Escalation, Trusted Circle, proactive detection, crisis resources |
| **Jordan (Onboarding)** | Full | Consent flows, privacy controls, first check-in guidance |
| **Morgan (Patterns)** | Full | Monthly insights, recovery ETAs, trigger identification |
| **Riley (B2B Admin)** | None | Phase 4 - Enterprise dashboard |

### Post-MVP Roadmap

**Phase 2: Wearables & Depth (Month 6-9)**

| Feature | Description | Dependency |
|---------|-------------|------------|
| HealthKit / Google Fit integration | Sleep, HRV, heart rate data | MVP stable |
| Multi-signal confidence scoring | Voice + biometrics agreement | HealthKit integration |
| Apple Watch / Wear OS companion | Quick check-ins from wrist | Widget architecture |
| Passive check-in days | Silent monitoring option | Wearable data |

**Phase 3: Environment & Social (Month 9-12)**

| Feature | Description | Dependency |
|---------|-------------|------------|
| Buddy Mode | Real friend accountability | User base established |
| Smart home integration | Mood-responsive environment | API partnerships |
| Sanctuary Mode automation | One-tap environment transformation | Smart home integration |
| Anonymous community features | Crowd-sourced wisdom | Privacy architecture |

**Phase 4: Segments & Scale (Month 12+)**

| Feature | Description | Dependency |
|---------|-------------|------------|
| Executive Mode | Performance framing, ROI language | Persona research validated |
| Parent Mode | Micro-moments, guilt interruption | Persona research validated |
| Teen Mode | Disguised identity, no cringe language | Age verification, safety review |
| B2B Enterprise Dashboard | Aggregate analytics, team trends | Privacy architecture, sales motion |
| Clinical research partnerships | Anonymized data licensing | IRB approval process |

### Risk Mitigation Strategy

**Technical Risks:**

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Voice detection accuracy insufficient | Medium | High | "Learning period" framing; manual mood confirmation fallback |
| Flutter audio libraries underperform | Low | High | Proof-of-concept sprint; native module fallback |
| Edge processing too slow on older devices | Medium | Medium | Minimum device requirements; cloud default for older devices |
| Adaptive tone feels uncanny | Medium | High | Extensive user testing; "turn off adaptation" setting |

**Market Risks:**

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Users don't form check-in habit | Medium | Critical | Widget, minimal notifications, immediate Readiness Score value |
| Privacy concerns deter adoption | Medium | High | Edge processing default, transparent consent, no data selling |
| Competition launches similar product | Low | Medium | Speed to market; relationship quality hard to copy |
| Wellness app fatigue | Medium | Medium | Position as "anti-wellness app"—no meditation, journaling, gamification |

**Crisis Feature Risks:**

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| False negative misses real crisis | Medium | Critical | Conservative thresholds, always-visible resources, clear disclaimers |
| False positive causes unnecessary alarm | Medium | Medium | "I'm Okay" check before any external contact |
| Trusted Circle notification fails | Low | High | Delivery confirmation, retry logic, SMS fallback |
| Liability claim from crisis outcome | Low | Critical | Legal disclaimers, professional liability insurance |

### Non-Negotiable MVP Elements

1. Voice check-in must feel effortless (<60 seconds)
2. Emotion detection must feel accurate enough to trust
3. Adaptive tone must feel natural, not creepy
4. Crisis resources must always be accessible
5. Privacy controls must be transparent and meaningful

## Functional Requirements

All functional requirements below are **MVP scope**.

### Voice Analysis & Emotion Detection

- **FR1:** Users can initiate a voice check-in by speaking naturally without structured prompts
- **FR2:** System can analyze voice recordings to detect emotional state
- **FR3:** Users can choose between edge (on-device) or cloud processing for voice analysis
- **FR4:** System can detect emotional nuance beyond basic categories (e.g., "guarded" vs "annoyed")
- **FR5:** Users can optionally confirm or correct detected emotion after analysis
- **FR6:** System can process voice recordings in foreground only (no background analysis)

### Readiness & Pattern Intelligence

- **FR7:** Users can view their daily Emotional Readiness Score (1-10 scale)
- **FR8:** System can calculate Readiness Score based on voice analysis
- **FR9:** System can compare current Readiness Score to user's personal baseline
- **FR10:** System can identify patterns across multiple check-ins (e.g., "3 stressed days in a row")
- **FR11:** System can predict recovery timeframes based on user's historical data
- **FR12:** Users can view their check-in history for the past 7 days
- **FR13:** Users can view monthly insights summarizing emotional patterns
- **FR14:** System can identify triggers correlated with emotional state changes

### Adaptive Response System

- **FR15:** System can adjust response tone intensity based on detected emotional state
- **FR16:** System can shift between Standard, Neutral, and Clinical tone levels
- **FR17:** System can provide context-aware recommendations (movement, breathing, etc.)
- **FR18:** System can adapt recommendation intensity based on user's current capacity
- **FR19:** Users can disable adaptive tone and use fixed tone if preferred
- **FR20:** System can recommend external music playlists based on emotional state
- **FR21:** System can provide haptic feedback for breathing exercises

### Safety & Crisis Support

- **FR22:** Users can access crisis hotline numbers at any time (always 1 tap away)
- **FR23:** Users can set up a Trusted Circle of emergency contacts during onboarding
- **FR24:** Users can configure Trusted Circle notification preferences
- **FR25:** System can detect potential crisis indicators in voice and language
- **FR26:** System can prompt "I'm Okay" check before contacting Trusted Circle
- **FR27:** System can notify Trusted Circle contacts via SMS/push when user doesn't respond
- **FR28:** System can escalate tone from Standard to Neutral to Clinical based on detected distress
- **FR29:** System can provide warm handoff to professional resources (hotlines, text lines)
- **FR30:** System can follow up after difficult check-ins with gentler morning prompts
- **FR31:** Crisis resources remain accessible when device is offline

### User Onboarding & Consent

- **FR32:** Users can complete onboarding with clear explanation of voice analysis
- **FR33:** Users can provide explicit consent for biometric (voice) data processing
- **FR34:** Users can choose processing preference (edge vs. cloud) during onboarding
- **FR35:** Users can optionally contribute anonymized data to research
- **FR36:** Users can set up Trusted Circle during onboarding (optional but encouraged)
- **FR37:** Users can configure tiered consent levels for crisis intervention
- **FR38:** System displays required disclaimers about wellness tool limitations
- **FR39:** Users can complete first check-in with guidance during onboarding

### Data & Privacy Management

- **FR40:** Users can view all data the app has collected about them
- **FR41:** Users can export their check-in history and patterns (PDF/CSV)
- **FR42:** Users can delete all their data from the system
- **FR43:** Users can modify their processing preference (edge/cloud) at any time
- **FR44:** Users can withdraw consent for research contribution at any time
- **FR45:** System encrypts all locally stored emotional data
- **FR46:** System maintains audit logs for crisis detection events
- **FR47:** Users can view and modify Trusted Circle contacts at any time

### Notifications & Engagement

- **FR48:** Users can configure all notification types individually
- **FR49:** Users can enable/disable morning Readiness reminder (default: off)
- **FR50:** Users can enable/disable pattern insight notifications (default: off)
- **FR51:** Users can enable/disable weekly summary notifications (default: off)
- **FR52:** System respects device Do Not Disturb settings for non-crisis notifications
- **FR53:** Crisis-related notifications can bypass quiet hours when enabled
- **FR54:** Users can view Readiness Score via home screen widget
- **FR55:** Users can initiate check-in directly from home screen widget
- **FR56:** System limits non-crisis notifications to maximum 1 per day by default

### Offline & Sync Capabilities

- **FR57:** Users can browse check-in history while offline (last 7 days)
- **FR58:** Users can view cached Readiness Score history while offline
- **FR59:** Users can view cached pattern insights while offline
- **FR60:** Users can access Trusted Circle contact information while offline
- **FR61:** System displays clear indicator when device is offline
- **FR62:** System automatically syncs data when connectivity is restored
- **FR63:** System caches crisis resources locally regardless of connectivity

### Functional Requirements Summary

| Capability Area | FR Count | Scope |
|-----------------|----------|-------|
| Voice Analysis & Emotion Detection | 6 | MVP |
| Readiness & Pattern Intelligence | 8 | MVP |
| Adaptive Response System | 7 | MVP |
| Safety & Crisis Support | 10 | MVP |
| User Onboarding & Consent | 8 | MVP |
| Data & Privacy Management | 8 | MVP |
| Notifications & Engagement | 9 | MVP |
| Offline & Sync | 7 | MVP |
| **Total** | **63** | **All MVP** |

## Non-Functional Requirements

### Performance

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR1 | Voice check-in completes emotion detection within 3 seconds (cloud) or 2 seconds (edge) | Users must feel the app is responsive and "gets" them quickly |
| NFR2 | App cold start completes within 2 seconds | Morning routine can't tolerate slow apps |
| NFR3 | Home screen widget updates within 5 seconds of check-in completion | Widget must reflect current state |
| NFR4 | UI interactions respond within 100ms | App must feel native and fluid |
| NFR5 | Offline data browsing loads within 500ms | Cached data should feel instant |
| NFR6 | Push notifications deliver within 30 seconds of trigger | Crisis check-ins are time-sensitive |

### Security

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR7 | All data in transit encrypted using TLS 1.3 | Industry standard for sensitive data |
| NFR8 | All data at rest encrypted using AES-256 | Emotional data is sensitive health information |
| NFR9 | Voice recordings processed via edge never leave device | Privacy promise to users |
| NFR10 | Cloud-processed voice deleted within 60 seconds of analysis | Minimize exposure window |
| NFR11 | User authentication via secure biometric or PIN (no passwords) | Reduce friction while maintaining security |
| NFR12 | API authentication uses short-lived tokens (max 1 hour) | Limit exposure if tokens compromised |
| NFR13 | Trusted Circle contacts encrypted separately from other data | Extra protection for emergency contacts |
| NFR14 | Audit logs for all crisis-related events retained for 90 days | Liability protection and debugging |
| NFR15 | No PII in analytics pipeline | Privacy by design |
| NFR16 | Data export excludes any third-party identifiers | User data is user's data |

### Reliability

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR17 | Backend API availability of 99.5% uptime | Users depend on daily check-ins |
| NFR18 | Crisis resources accessible with 99.9% availability | Safety features are non-negotiable |
| NFR19 | Offline mode functional without any network connectivity | Users may be in poor coverage areas |
| NFR20 | Trusted Circle SMS delivery uses retry with fallback provider | Notifications must reach contacts |
| NFR21 | App gracefully degrades when backend unavailable | Show cached data, explain limitations |
| NFR22 | Data sync recovers from interrupted connections without data loss | Users shouldn't lose check-ins |
| NFR23 | Edge processing functions without any backend connectivity | Core value available offline |

### Scalability

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR24 | System supports 100,000 daily active users at launch | Target user base |
| NFR25 | System scales to 1M DAU without architecture changes | Growth runway |
| NFR26 | Voice processing handles 10 concurrent requests per user cohort | Peak morning check-in load |
| NFR27 | Database supports 90 days of check-in history per user | Data retention needs |

### Accessibility

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR28 | App meets WCAG 2.1 AA standards for visual UI | Broad accessibility compliance |
| NFR29 | All UI elements have minimum 4.5:1 contrast ratio | Readability for visual impairments |
| NFR30 | All interactive elements have minimum 44x44pt touch targets | Motor accessibility |
| NFR31 | Screen reader compatibility for all core flows | Voice-first should complement, not require, vision |
| NFR32 | No time-limited interactions except explicit timers (breathing) | Cognitive accessibility |
| NFR33 | Voice input works with speech impairments (not just "perfect" speech) | Emotion detection must be inclusive |
| NFR34 | Crisis resources accessible via multiple modalities (voice, tap, widget) | Multiple paths to safety |

### Integration

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR35 | Spotify/Apple Music integration via standard OAuth 2.0 | Industry standard auth |
| NFR36 | SMS delivery via redundant providers (primary + fallback) | Trusted Circle reliability |
| NFR37 | Push notifications via FCM (Android) and APNs (iOS) | Platform-native delivery |
| NFR38 | Export format compatible with common tools (CSV, PDF) | User data portability |
| NFR39 | API versioning supports 2 major versions concurrently | Future-proofing |
| NFR40 | HealthKit/Google Fit integration uses standard health data APIs (Phase 2) | Platform compliance |

### Compliance

| ID | Requirement | Rationale |
|----|-------------|-----------|
| NFR41 | GDPR-compliant data handling (right to access, delete, portability) | EU market access |
| NFR42 | CCPA-compliant privacy disclosures | California market |
| NFR43 | BIPA-compliant biometric consent flow | Illinois compliance |
| NFR44 | HIPAA-compatible architecture (even if not legally required) | Future healthcare integrations |
| NFR45 | App Store and Play Store privacy policy requirements met | Distribution requirement |

### NFR Summary

| Category | Count | Priority |
|----------|-------|----------|
| Performance | 6 | High |
| Security | 10 | Critical |
| Reliability | 7 | Critical |
| Scalability | 4 | Medium |
| Accessibility | 7 | High |
| Integration | 6 | Medium |
| Compliance | 5 | High |
| **Total** | **45** | - |
