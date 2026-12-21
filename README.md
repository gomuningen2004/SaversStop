# SaversStop

SaversStop is a personal finance dashboard for tracking accounts, transactions, budgets, categories, savings goals, and debts. The existing React frontend remains available while a Flutter client is being built alongside it. Both clients use the FastAPI backend and the same Supabase data.

**Android app:** [Download the latest SaversStop APK](./downloads/SaversStop-android.apk)

This link works from GitHub after the APK has been committed and pushed.

## Features

- **Dashboard:** Current funds across active accounts.
- **Accounts:** Asset and liability accounts, with account types, balances, and net worth.
- **Transactions:** Income, expenses, and transfers, with date filtering and pagination.
- **Recurring:** Scheduled income and expenses with manual paid/received recording.
- **Budgets:** Monthly category budgets and spending status.
- **Categories:** Category spending views and category management.
- **Analytics:** Income, expenses, savings, spending by category, and monthly trends.
- **Forecast:** Current financial position, forecast breakdowns, and projections.
- **Goals:** Savings goals and contribution tracking.
- **People:** Debt balances, payments, debt history, and person management.

## Tech stack

### Frontend

- React 19 and TypeScript
- Vite
- React Router
- Recharts
- Tailwind CSS
- Lucide React

### Backend

- Python and FastAPI
- Supabase Python client
- Pydantic
- Uvicorn
- python-dotenv

### Flutter app

- Flutter for Android, iOS, and web
- The existing username/password API authentication
- Secure storage for the bearer token on supported platforms

## Project structure

```text
SaversStop/
├── backend/
│   ├── database/             # Supabase client setup
│   ├── models/               # Pydantic request/response models
│   ├── routes/               # FastAPI route modules
│   ├── services/             # Backend service logic
│   └── main.py               # FastAPI application
├── frontend/
│   ├── public/               # Static frontend assets
│   ├── src/
│   │   ├── components/       # Components grouped by page
│   │   │   ├── accounts/
│   │   │   ├── analytics/
│   │   │   ├── budgets/
│   │   │   ├── categories/
│   │   │   ├── dashboard/
│   │   │   ├── forecast/
│   │   │   ├── goals/
│   │   │   ├── people/
│   │   │   └── transactions/
│   │   ├── hooks/            # Reusable React hooks
│   │   ├── pages/            # Page-level containers
│   │   ├── utils/            # Shared calculations and helpers
│   │   ├── App.tsx           # Routes and application shell
│   │   └── types.ts          # Shared frontend types
│   ├── package.json
│   └── vite.config.ts
├── flutter_app/
│   ├── lib/                  # Flutter app, API client, auth, and screens
│   ├── android/
│   ├── ios/
│   ├── web/
│   └── pubspec.yaml
└── README.md
```

## Requirements

- Python 3.10 or later
- Node.js and npm
- Flutter SDK (stable channel)
- A Supabase project

## Configuration

Create `backend/.env` with your Supabase project URL and key:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_KEY=your-supabase-key
```

The backend loads these values from the environment when it initializes the Supabase client. Keep credentials private and do not commit the `.env` file.

### Single-user API sign-in

The API uses one configured username and password; it has no public sign-up, and existing Supabase records remain unchanged. Generate a password hash and token secret by running this from `backend/`:

```powershell
python scripts\generate_auth_secrets.py
```

Add the printed `APP_USERNAME`, `APP_PASSWORD_HASH`, and `APP_TOKEN_SECRET` values to local `backend/.env` and to the Render backend's environment variables. Do not commit these values. The React and future Flutter clients sign in through `POST /api/auth/login`; protected API routes require the returned bearer token.

Before using the Recurring page, run [`backend/database/recurring_transactions.sql`](./backend/database/recurring_transactions.sql) in the Supabase SQL Editor. The backend's Supabase key must have service-role permissions for the recurring transaction table and recording function.

## Run locally

Start the backend in one terminal:

```bash
cd backend
python -m venv .venv

# macOS/Linux
source .venv/bin/activate

# Windows PowerShell
# .venv\Scripts\Activate.ps1

python -m pip install fastapi uvicorn supabase python-dotenv
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Start the frontend in a second terminal:

```bash
cd frontend
npm install
npm run dev
```

The frontend is available at [http://localhost:5173](http://localhost:5173) and the API at [http://localhost:8000](http://localhost:8000).

## Flutter app (in progress)

The Flutter app is in `flutter_app/` and does not replace or modify the React frontend. It includes username/password sign-in, a dashboard, account summaries, transaction and self-transfer lists with separate pagination and date filters, plus screens for recurring transactions, budgets, analytics, forecasts, categories, savings goals, and people/debts. Budgets are currently stored securely on the device and do not sync between devices; the other migrated sections use the backend API.

### Download for Android

[Download the SaversStop Android APK](./downloads/SaversStop-android.apk) (about 50 MB). This universal APK supports 32-bit ARM, 64-bit ARM, and x64 Android devices. Download it on your Android device, open the APK, and allow your browser or file manager to install unknown apps if prompted. The APK is signed with a development key for direct installation; it is not a Play Store release. iPhone and iPad require an iOS build distributed through Apple-compatible signing and installation.

### Build a new Android APK

From the repository root in Windows PowerShell, run:

```powershell
cd flutter_app
flutter pub get
flutter build apk --release
cd ..
Copy-Item flutter_app\build\app\outputs\flutter-apk\app-release.apk downloads\SaversStop-android.apk -Force
```

Flutter writes the build to `flutter_app/build/app/outputs/flutter-apk/app-release.apk`. The README download link points to `downloads/SaversStop-android.apk`, so copy each new build there, then commit and push both the APK and README to make it available from GitHub.

The Flutter app uses the deployed Render API (`https://saversstop.onrender.com`) by default, so it can connect without the development PC running the backend. For local API development, run the Flutter web app with:

```powershell
cd flutter_app
flutter pub get
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Use an HTTPS API URL for deployed clients. Flutter web deployments must also be added to the backend's allowed CORS origins. iOS builds require macOS and Xcode.

## API documentation

FastAPI's interactive API documentation is available at:

- [http://localhost:8000/docs](http://localhost:8000/docs)
- [http://localhost:8000/redoc](http://localhost:8000/redoc)

The API includes routes for accounts, account types, transactions, transfers, categories, people, debt interactions, goals, and forecasts.

## Development commands

Run from `frontend/`:

```bash
npm run lint
npm run build
```
