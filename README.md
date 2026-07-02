# MoneyLens

AI-powered personal financial coach app. Track expenses, set goals, manage investments, and get AI-driven financial insights.

## Tech Stack

- **Mobile App**: Flutter, Dart, Provider state management
- **Backend API**: Node.js, Express, Firebase Admin, PostgreSQL
- **Website**: Next.js 16, React 19, Three.js, Framer Motion
- **AI**: Google Generative AI for financial coaching
- **Auth**: JWT, bcrypt, Google Sign-In
- **Charts**: fl_chart for data visualization
- **PDF**: PDFKit for report generation

## Features

### Mobile (Flutter)
- Expense tracking with categories
- Financial goal setting and progress tracking
- Investment portfolio management
- AI-powered financial coaching chat
- Biometric authentication (fingerprint/face)
- Push notifications for bills and goals
- PDF statement generation
- Multi-currency support
- Voice output (TTS) for accessibility

### Backend (Node.js)
- RESTful API with Express
- Firebase authentication
- PostgreSQL database with migrations
- AI chat integration with Google Gemini
- PDF report generation
- Emergency fund management
- Family account sharing

### Website (Next.js)
- Landing page with 3D animations (Three.js)
- Financial dashboard
- Responsive design with Tailwind CSS

![Progress](https://progress-bar.dev/65)

## Setup

### Backend
```bash
cd backend
npm install
npm run dev
```

### Mobile App
```bash
cd moneylens
flutter pub get
flutter run
```

### Website
```bash
cd website
npm install
npm run dev
```

## Future Scope

- Add bank account aggregation via Plaid/Finicity
- Implement OCR for receipt scanning
- Add investment portfolio recommendations
- Build expense splitting for groups
- Add tax filing assistance
- Deploy backend to cloud (AWS/GCP)
- Publish mobile app to App Store and Play Store
