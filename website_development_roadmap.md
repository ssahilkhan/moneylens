# MoneyLens — Website Development Roadmap

## Product Positioning: **Personal Finance Operating System** (WealthOS)

---

# PHASE 1: APPLICATION AUDIT REPORT

## 1.1 Existing Features (What We Have)

### Core Financial Tracking
| Feature | Screen(s) | Status |
|---------|-----------|--------|
| Expense tracking with AI categorization | `AddExpenseScreen` | ✅ Complete |
| Income management (add/view) | Dashboard dialog | ✅ Complete |
| Investment portfolio (add/list/chart) | `InvestmentsScreen` | ✅ Complete |
| Financial goals with AI insights | `GoalsScreen` | ✅ Complete |
| Trip expense management & bill splitting | `TripDetailScreen` (4 tabs) | ✅ Complete |
| AI financial assistant (chat) | `AiChatScreen` | ✅ Complete |
| Spending analytics (pie/bar charts) | `InsightsScreen` | ✅ Complete |
| Income/expense calendar | Dashboard | ✅ Complete |
| Emergency fund | Placeholder | ⚠️ Stub |
| Family finance | Placeholder | ⚠️ Stub |
| Income management full workflow | Placeholder | ⚠️ Stub |
| Transaction history | Placeholder | ⚠️ Stub |
| PDF reports | Placeholder | ⚠️ Stub |

### User & Auth
| Feature | Screen(s) | Status |
|---------|-----------|--------|
| Email/password registration | `RegisterScreen` | ✅ Complete |
| Email/password login | `LoginScreen` | ✅ Complete |
| Google OAuth sign-in | `LoginScreen` | ✅ Complete |
| Onboarding wizard (4 pages) | `OnboardingScreen` | ✅ Complete |
| Profile management | `ProfileScreen` | ✅ Complete |
| Account deletion | `ProfileScreen` | ✅ Complete |
| Settings (theme/notifications) | `SettingsScreen` | ✅ Complete |

### AI Features
| Feature | Details | Status |
|---------|---------|--------|
| Expense auto-categorization | AI categorizes based on note+amount | ✅ Complete |
| Spending analysis | AI generates insight text | ✅ Complete |
| Goal insights | Per-goal AI motivational advice | ✅ Complete |
| Conversational chat | Full AI chat with session history | ✅ Complete |
| Text-to-speech | Hindi-English TTS support | ✅ Complete |

### Backend (Node.js/Express on Render)
- REST API at `https://moneylens-web.onrender.com/api`
- JWT authentication
- CRUD for all entities
- AI integration (Gemini API)
- Trip settlement calculations

## 1.2 Missing Features (Gaps)

### Critical Gaps for Web
| Gap | Impact | Priority |
|-----|--------|----------|
| No web version (Flutter app only) | Blocks website demo | 🔴 High |
| No actual marketing website | No user acquisition | 🔴 High |
| `IncomeProvider` not registered in `main.dart` | Income flows broken | 🟡 Medium |
| No subscription/pricing system | No monetization | 🟡 Medium |
| No admin panel | Can't manage users/revenue | 🟡 Medium |
| No feedback/bug reporting system | Poor user feedback loop | 🟢 Low |

### Product Gaps
| Gap | Details | Priority |
|-----|---------|----------|
| No push notifications beyond goals | Missing engagement | 🟡 Medium |
| No budget limits/alerts | Proactive saving | 🟡 Medium |
| No bank account linking (UPI/API) | Auto-import transactions | 🔴 Hard |
| No recurring expense tracking | Subscriptions | 🟡 Medium |
| No net worth tracking over time | Missing wealth view | 🟡 Medium |
| No export (CSV/PDF) | Data portability | 🟡 Medium |
| No multi-currency support | International users | 🟢 Low |
| No dark/light theme toggle | `ThemeProvider` is stub | 🟢 Low |

## 1.3 Strengths

1. **Comprehensive feature set** — Covers expenses, income, investments, goals, trips, AI chat, analytics
2. **Consistent design system** — Dark theme, `GlassCard`, custom color palette throughout
3. **Provider pattern** — Clean separation of concerns
4. **AI integration** — Auto-categorization, chat assistant, insights, text-to-speech
5. **State management** — Proper loading/error states on most screens
6. **RESTful backend** — Well-structured API with JWT auth

## 1.4 Weaknesses

1. **No web presence** — Zero marketing website or web app
2. **4 placeholder screens** — Income Management, Transaction History, Emergency Fund, Income History
3. **`IncomeProvider` unregistered** — Income data flow is incomplete
4. **No subscription/billing** — Can't monetize
5. **No admin dashboard** — Can't manage users
6. **All imperative navigation** — No deep linking or URL routing
7. **Gemini API key is placeholder** — AI won't work out of box

## 1.5 Monetization Opportunities

| Tier | Price | Features |
|------|-------|----------|
| **Free** | ₹0 | Basic expense tracking, 1 goal, basic analytics |
| **Monthly** | ₹100/mo | Full access: unlimited goals, AI insights premium, trip management, investments, PDF reports, priority support |
| **Yearly** | ₹1,200/yr | Same as monthly + 2 months free, priority support, early access features |

## 1.6 Landing Page Opportunities

- **Hero**: Animated dashboard preview showing the dark theme with glassmorphism cards
- **Feature showcase**: 10+ feature sections with animations
- **Live demo**: Interactive in-browser demo (add expense, see chart update)
- **Pricing**: 3 tiers with launch offer countdown
- **Trust**: Testimonials, statistics, FAQ, security badges
- **Downloads**: APK, Google Play, App Store links

## 1.7 Conversion Opportunities

- Launch coupon: `FIRSTUSER50` (50% off first 100 users)
- Countdown timer on pricing (urgency)
- "Watch Demo" CTA in hero
- Interactive demo (try before signup)
- Social proof (testimonials, download counts)

---

# PHASE 2: IMPLEMENTATION PLAN

## Folder Structure

```
website/                          # Next.js 15 project root
├── .next/                        # Build output (gitignored)
├── public/
│   ├── images/
│   │   ├── logo.svg
│   │   ├── app-screenshots/      # Screenshots from Flutter app
│   │   ├── mascot/               # AI mascot assets
│   │   └── icons/                # Favicon, OG images
│   └── fonts/                    # Custom fonts if needed
├── src/
│   ├── app/                      # App Router pages
│   │   ├── layout.tsx            # Root layout with metadata
│   │   ├── page.tsx              # Landing page
│   │   ├── pricing/
│   │   │   └── page.tsx
│   │   ├── login/
│   │   │   └── page.tsx
│   │   ├── signup/
│   │   │   └── page.tsx
│   │   ├── download/
│   │   │   └── page.tsx
│   │   ├── about/
│   │   │   └── page.tsx
│   │   ├── contact/
│   │   │   └── page.tsx
│   │   ├── privacy/
│   │   │   └── page.tsx
│   │   ├── terms/
│   │   │   └── page.tsx
│   │   ├── faq/
│   │   │   └── page.tsx
│   │   ├── demo/
│   │   │   └── page.tsx          # Live interactive demo
│   │   ├── dashboard/            # Authenticated web dashboard
│   │   │   ├── page.tsx
│   │   │   └── ...
│   │   └── admin/                # Admin panel
│   │       └── page.tsx
│   ├── components/
│   │   ├── ui/                   # Atomic UI components
│   │   │   ├── Button.tsx
│   │   │   ├── GlassCard.tsx
│   │   │   ├── Input.tsx
│   │   │   ├── Badge.tsx
│   │   │   └── ...
│   │   ├── layout/
│   │   │   ├── Navbar.tsx
│   │   │   ├── Footer.tsx
│   │   │   └── MobileNav.tsx
│   │   ├── landing/              # Landing page sections
│   │   │   ├── Hero.tsx
│   │   │   ├── Features.tsx
│   │   │   ├── Stats.tsx
│   │   │   ├── Testimonials.tsx
│   │   │   ├── Pricing.tsx
│   │   │   ├── FAQ.tsx
│   │   │   ├── CTA.tsx
│   │   │   └── Download.tsx
│   │   ├── demo/                 # Interactive demo components
│   │   │   ├── ExpenseDemo.tsx
│   │   │   ├── ChartDemo.tsx
│   │   │   └── DashboardPreview.tsx
│   │   ├── three/                # Three.js 3D components
│   │   │   ├── FloatingCoins.tsx
│   │   │   ├── RupeeSymbol3D.tsx
│   │   │   ├── Chart3D.tsx
│   │   │   └── Scene.tsx
│   │   └── auth/                 # Auth-related components
│   │       ├── LoginForm.tsx
│   │       ├── RegisterForm.tsx
│   │       └── SocialButtons.tsx
│   ├── lib/
│   │   ├── utils/
│   │   │   ├── cn.ts             # clsx + tailwind-merge utility
│   │   │   └── formatCurrency.ts
│   │   ├── api/                  # API client (matches Flutter backend)
│   │   │   ├── client.ts
│   │   │   ├── auth.ts
│   │   │   └── expenses.ts
│   │   └── hooks/
│   │       ├── useScrollAnimation.ts
│   │       └── useCountdown.ts
│   ├── styles/
│   │   └── globals.css           # Tailwind + custom styles
│   └── types/
│       └── index.ts              # TypeScript types
├── tailwind.config.ts
├── next.config.ts
├── tsconfig.json
├── package.json
└── .env.local
```

## Build Order (Step by Step)

### Step 1: Project Scaffold
- `npx create-next-app@latest website --typescript --tailwind --app --src-dir`
- Install: `framer-motion`, `gsap`, `three`, `@react-three/fiber`, `@react-three/drei`, `lucide-react`, `clsx`, `tailwind-merge`
- Configure Tailwind with custom colors matching Flutter theme
- Create glassmorphism utility classes

### Step 2: Core Layout
- Root layout with metadata (OpenGraph, Twitter cards)
- Navbar with scroll-aware blur effect
- Footer with sitemap links
- Mobile hamburger menu

### Step 3: Hero Section
- Full-viewport hero with animated background gradient
- Floating 3D rupee/coin particles (Three.js)
- Glassmorphism dashboard preview card
- CTA buttons: Download App / Start Tracking / Watch Demo
- Scroll-down indicator

### Step 4: Feature Showcase
- Grid of feature cards with staggered scroll animations
- Each card: icon, title, description, animated screenshot preview
- Sections: Income Management, Expense Tracking, Investments, Trip Manager, AI Insights, Goals, Analytics, Reports, Wealth Dashboard, Family Finance, Calendar, Live Market Data, AI Assistant

### Step 5: Stats & Trust
- Animated counter stats (users, expenses tracked, money saved, AI chats)
- Testimonials carousel
- Trust badges (secure, encrypted, etc.)

### Step 6: Live Interactive Demo
- In-browser dashboard demo with mock data
- Add expense form -> updates chart in real-time
- No login required

### Step 7: Pricing Page
- 3 tiers (Free/Monthly/Yearly)
- Launch offer with countdown timer
- Coupon code input: `FIRSTUSER50`

### Step 8: 3D Experiences
- Three.js floating coins/rupee symbols on hero
- 3D chart visualizations on feature sections
- Interactive particles

### Step 9: Auth Pages
- Login page with email + Google
- Signup page
- Forgot password (placeholder linking to app)

### Step 10: Download Page
- APK download button
- Google Play / App Store links
- Version history / release notes

### Step 11: Content Pages
- About Us
- Contact Us
- FAQ (accordion)
- Privacy Policy
- Terms of Service

### Step 12: Animations Polish
- Page transitions (Framer Motion AnimatePresence)
- Scroll-triggered reveals
- Parallax effects
- Micro-interactions (hover, click)
- Skeleton loaders

### Step 13: SEO & Performance
- XML sitemap
- robots.txt
- Schema markup (Organization, Product, FAQ)
- Meta tags per page
- Image optimization (next/image)
- Code splitting
- Lighthouse 95+ target

### Step 14: Admin Panel
- Users table
- Subscriptions overview
- Coupon management
- Revenue analytics
- Feature flags
- Announcements

---

## Design Tokens (Mapping Flutter Theme → Tailwind)

| Flutter Token | Tailwind Class | Hex |
|--------------|----------------|-----|
| `AppTheme.background` | `bg-background` | `#0F1117` |
| `AppTheme.cardDark` | `bg-card-dark` | `#1A1D24` |
| `AppTheme.cardLight` | `bg-card-light` | `#232731` |
| `AppTheme.electricBlue` | `text-electric-blue / bg-electric-blue` | `#4A90D9` |
| `AppTheme.mintGreen` | `text-mint-green / bg-mint-green` | `#34D399` |
| `AppTheme.purple` | `text-purple / bg-purple` | `#8B5CF6` |
| `AppTheme.orange` | `text-orange / bg-orange` | `#F59E0B` |
| `AppTheme.red` | `text-red / bg-red` | `#EF4444` |
| `AppTheme.textPrimary` | `text-primary` | `#F1F3F5` |
| `AppTheme.textSecondary` | `text-secondary` | `#9CA3AF` |
| `AppTheme.textMuted` | `text-muted` | `#6B7280` |

---

## API Integration Points (Match Flutter Backend)

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/auth/login` | POST | Email/password login |
| `/api/auth/register` | POST | User registration |
| `/api/auth/profile` | GET/PUT | User profile |
| `/api/auth/google` | POST | Google OAuth |
| `/api/expenses` | GET/POST | Expense CRUD |
| `/api/expenses/:id` | PUT/DELETE | Single expense |
| `/api/expenses/month/:year/:month` | GET | Monthly expenses |
| `/api/goals` | GET/POST | Goals CRUD |
| `/api/goals/:id` | PUT/DELETE | Single goal |
| `/api/investments` | GET/POST | Investments CRUD |
| `/api/investments/:id` | DELETE | Single investment |
| `/api/chat/sessions` | GET/POST | Chat sessions |
| `/api/chat/messages/:sessionId` | GET | Chat messages |
| `/api/chat/send` | POST | Send AI chat message |
| `/api/ai/categorize` | POST | Auto-categorize expense |
| `/api/ai/insights` | POST | Spending insights |
| `/api/ai/goal-insight` | POST | Goal AI insight |

---

## Performance Targets

| Metric | Target |
|--------|--------|
| Lighthouse Performance | 95+ |
| First Contentful Paint | < 1.0s |
| Largest Contentful Paint | < 1.5s |
| Time to Interactive | < 2.0s |
| Cumulative Layout Shift | < 0.05 |
| First Input Delay | < 50ms |
| PageSpeed Insights Mobile | 90+ |

---

## SEO Checklist

- [ ] OpenGraph tags (title, description, image, url)
- [ ] Twitter Cards (summary_large_image)
- [ ] JSON-LD Schema: Organization, SoftwareApplication, FAQPage
- [ ] XML Sitemap (`/sitemap.xml`)
- [ ] `robots.txt`
- [ ] Meta description per page
- [ ] Canonical URLs
- [ ] Hreflang tags (en-IN, hi-IN)
- [ ] Alt text on all images
- [ ] Semantic HTML (proper heading hierarchy)
- [ ] ARIA labels on interactive elements

---

## Animation Philosophy

Every animation should feel like **Apple / Stripe / Linear / Notion / Vercel**:
- Purposeful (not decorative)
- Smooth (60fps, ease-out curves)
- Subtle (micro-interactions, not attention-grabbing)
- Responsive (instant on click, delayed on hover)
- Consistent (same curve/duration across similar interactions)

## Animation Library Usage

- **Framer Motion**: Page transitions, scroll reveals, layout animations, enter/exit animations
- **GSAP**: Scroll-triggered timelines, parallax, complex staggered sequences
- **Three.js / React Three Fiber**: 3D floating coins, 3D charts, interactive particles
- **CSS**: Hover transitions, micro-interactions, loading spinners

---

## Start Implementation

Proceed in this order and commit after each major milestone:

```
Step 1: Project Scaffold + Core Layout
Step 2: Hero Section + 3D Elements
Step 3: Feature Showcase
Step 4: Stats & Trust Section
Step 5: Live Interactive Demo
Step 6: Pricing Page
Step 7: Auth Pages + Download Page
Step 8: Content Pages (About, Contact, FAQ, Privacy, Terms)
Step 9: Admin Panel
Step 10: SEO & Performance
Step 11: Animations Polish
```
