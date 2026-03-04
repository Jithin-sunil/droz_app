# DORZ - Digital Ocean Research Zone

A comprehensive Flutter-based web application for marine biology research, featuring AI-powered fish identification, automated experiment logging, and data visualization.

## Features

- **Authentication**: Secure user login and registration with Supabase.
- **Dashboard**: Overview of recent experiments and system statistics.
- **Experiment History**: Track and search through past experiments.
- **Upload & Analysis**: Upload video files for AI-powered analysis.
- **Analysis View**: Detailed results including fish count, species identification, and growth metrics.
- **Real-time Updates**: Live updates for experiment status and results.

## Tech Stack

- **Frontend**: Flutter
- **Backend**: Supabase (PostgreSQL, Auth, Storage)
- **AI/ML**: Python (Flask, OpenCV, YOLO)

## Setup

### Prerequisites

- Flutter SDK installed
- Python 3.8+ installed
- Supabase CLI (optional, for local development)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd droz_app
   ```

2. **Install Dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Supabase**
   - Create a Supabase project at [supabase.com](https://supabase.com).
   - Update `lib/main.dart` with your Supabase project credentials:
     ```dart
     final supabase = SupabaseClient(
       'YOUR_SUPABASE_URL',
       'YOUR_SUPABASE_ANON_KEY',
     );
     ```

4. **Set up Python Backend**
   - Navigate to the backend directory (if separate, or ensure scripts are accessible).
   - Install Python dependencies:
     ```bash
     pip install -r requirements.txt
     ```
   - Ensure the Python backend can communicate with Supabase (e.g., via API calls or direct database access).

### Running the App

```bash
flutter run
```

## Project Structure

```
droz_app/
├── lib/
│   ├── main.dart              # App entry point
│   ├── screens/               # UI Screens
│   │   ├── auth_screen.dart   # Login/Register
│   │   ├── dashboard_view.dart # Dashboard
│   │   ├── upload_view.dart   # Video Upload
│   │   ├── history_view.dart  # Experiment History
│   │   └── analysis_view.dart # Analysis Results
│   ├── widgets/               # Reusable Widgets
│   │   └── components.dart    # Glassmorphism components
│   └── service/               # Services
│       └── backend_service.dart # Python backend integration
├── python/                    # Python backend scripts (if separate)
└── pubspec.yaml               # Flutter dependencies
```

## Development

### Adding New Features

1. Create a new screen in `lib/screens/`.
2. Add navigation to the `HomeScreen`.
3. Update `pubspec.yaml` if new packages are needed.

### Supabase Integration

- **Tables**: The app uses the `experiments` table.
- **Schema**: Ensure the table has columns: `id`, `user_id`, `experiment_name`, `type`, `file_name`, `file_size`, `status`.

## License

MIT
