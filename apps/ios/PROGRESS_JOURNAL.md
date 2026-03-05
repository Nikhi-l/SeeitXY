# SeeitRed iOS App — Progress Journal

## Overview
Build of the SeeitRed iOS app UI to match the HTML prototype design (`aura_build_design/app_design.html`). All 10 screens across 5 flows translated to native UIKit.

---

## Phase 1: Theme + Voice Home ✅

### Completed
- **SeeitRedTheme.swift** — All design tokens (colors, typography, layout constants), factory methods for glass cards, pills, toggles, buttons, icon circles
- **ClaraOrbView.swift** — Three concentric circles with Clara's animated face (idle/listening/speaking states), breathing animation, aurora glow
- **RainbowWaveformView.swift** — 5-bar rainbow waveform with per-bar colors, CADisplayLink animation matching WaveformView.m patterns
- **VoiceSessionManager.swift** — Extracted voice session lifecycle (LiveKit connection, mute, glasses integration, heartbeat)
- **VoiceHomeViewController.swift** — Main hub with dark background, floating ambient blobs, Clara orb, top bar (Clara pill + settings gear), state-dependent content (idle/listening/speaking), bottom status pills

### Architecture Notes
- VoiceSessionManager wraps LiveKitVoiceSession and QCCentralManager, exposes VoiceSessionUIDelegate protocol
- ClaraOrbView uses CAShapeLayer for face paths, CADisplayLink for breathing, CABasicAnimation for aurora glow
- VoiceHomeViewController manages 3 visual states with 300ms crossfade transitions

---

## Phase 2: Onboarding ✅

### Completed
- **OnboardingPageViewController.swift** — UIPageViewController container with 5 pages, custom page dots (active pill / inactive circle), primary button, parent link, gradient overlay
- **WelcomePage.swift** — "Welcome to SeeitRed!" with glasses illustration, floating star
- **MeetClaraPage.swift** — "Say Hi to Clara!" with orb preview, pulsing rings, waveform hint
- **GlassesFeaturesPage.swift** — "Your Super Glasses" with 3 feature cards (Snap Photos, Ask Clara, Call Home)
- **ControlsPage.swift** — "Easy Peasy Controls" with floating annotation cards, super tip
- **ParentSetupPage.swift** — "One Last Thing!" with banner, permission toggles, privacy text

### Architecture Notes
- Onboarding gate: `UserDefaults("seeitred_onboarding_complete")` checked in SceneDelegate
- Each page is a standalone UIViewController managed by UIPageViewController
- Completion transitions with CATransition slide-up

---

## Phase 3: Chat History + Settings ✅

### Completed
- **SeeitChatHistoryViewController.swift** — Left-sliding panel (88% width), grouped sessions (today/yesterday/older), search bar, chat cards with emoji icons and star badges
- **SeeitChatDetailViewController.swift** — Message bubbles (user messages, glass cards for Clara), CLARA header labels, bottom sticky with "Ask Clara something new"
- **SeeitSettingsViewController.swift** — Bottom sheet with drag handle, profile card, My Stuff rows (stars/photos/reminders), Devices section, Parent Zone with lock
- **PINModalViewController** — 4-digit PIN entry with number pad, shake animation on wrong PIN
- **ParentalControlsViewController.swift** — Contacts management, Screen Time (bedtime/school modes), Safety & SOS section

### Architecture Notes
- Chat history reuses ChatStore for session data
- Settings presented as .pageSheet with custom corner radius
- PIN modal presented over current context with backdrop blur
- Parental controls slide in from left with back navigation

---

## Phase 4: Polish + Rewards ✅

### Completed
- **RewardManager.swift** — Star counting, badge milestones (First Chat, Curious Kid, Star Collector, Super Explorer, Knowledge Hero), level system, UserDefaults persistence
- **SceneDelegate.m** — Updated with onboarding gate, legacy mode flags (`useLegacyVoiceRoot`, `useLegacyChatRoot`)
- **project.pbxproj** — All 16 new Swift files added to Xcode build sources

### Real Data Connections
- Star counter on Voice Home reads from UserDefaults (`seeitred_star_count`)
- Connection pill reads from QCCentralManager state
- Chat history reads from ChatStore
- Settings profile reads from UserDefaults (name, star count)

---

## Files Created (16 new files)

| File | Purpose |
|------|---------|
| `SeeitRed/Theme/SeeitRedTheme.swift` | Design tokens & factory methods |
| `SeeitRed/Components/ClaraOrbView.swift` | Animated orb with Clara's face |
| `SeeitRed/Components/RainbowWaveformView.swift` | 5-bar rainbow waveform |
| `SeeitRed/Components/RewardManager.swift` | Stars, badges, levels |
| `SeeitRed/Voice/VoiceSessionManager.swift` | Voice session lifecycle |
| `SeeitRed/VoiceHome/VoiceHomeViewController.swift` | Main voice hub |
| `SeeitRed/Onboarding/OnboardingPageViewController.swift` | 5-page onboarding container |
| `SeeitRed/Onboarding/WelcomePage.swift` | Screen 1: Welcome |
| `SeeitRed/Onboarding/MeetClaraPage.swift` | Screen 2: Meet Clara |
| `SeeitRed/Onboarding/GlassesFeaturesPage.swift` | Screen 3: Features |
| `SeeitRed/Onboarding/ControlsPage.swift` | Screen 4: Controls |
| `SeeitRed/Onboarding/ParentSetupPage.swift` | Screen 5: Parent Setup |
| `SeeitRed/Chat/SeeitChatHistoryViewController.swift` | Chat history panel |
| `SeeitRed/Chat/SeeitChatDetailViewController.swift` | Chat detail view |
| `SeeitRed/Settings/SeeitSettingsViewController.swift` | Settings + PIN modal |
| `SeeitRed/Settings/ParentalControlsViewController.swift` | Parental controls |

## Files Modified (2 files)

| File | Change |
|------|--------|
| `SeeitRed/SceneDelegate.m` | Onboarding gate + VoiceHome root |
| `SeeitRed.xcodeproj/project.pbxproj` | Added all new files to build |

## Known Issues
- Glasses illustration uses SF Symbol `eyeglasses` placeholder (no custom asset)
- PIN defaults to "1234" — should be user-configurable
- Photo album and reminders counts are hardcoded placeholders
- Contact avatars need gradient frame sizing via async dispatch
