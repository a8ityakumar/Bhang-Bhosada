# OpenCampus

A minimal Flutter social sharing app powered by **Supabase** (Auth, PostgreSQL, Storage, and Realtime) where college students and anyone else can sign in and upload anything — text posts, photos, videos, PDFs, study notes, audio, or any file.

## Live Supabase Backend

Already provisioned and secured with Row-Level Security (RLS):
- **Project:** `open-campus` (`flepgtpnikjqwjswypwn`, region `ap-south-1`)
- **Database tables:** `public.profiles`, `public.posts`, `public.comments`, `public.post_likes`
- **Storage bucket:** `uploads` (public read, authenticated per-user folder upload/update/delete, up to 50 MB, any file type)
- **Realtime:** Enabled on `public.posts`, `public.comments`, and `public.post_likes`

## Build an APK on GitHub (No Local Flutter Required)

This repo includes [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml), which automatically tests and builds `app-release.apk` on GitHub Actions.

1. Push this folder to a GitHub repository:
   ```bash
   git init -b main
   git add .
   git commit -m "Initial OpenCampus app"
   git remote add origin https://github.com/<YOUR_USERNAME>/<YOUR_REPO>.git
   git push -u origin main
   ```
2. Open the **Actions** tab in your GitHub repository and select the **Build Android APK** run.
3. Download **`open-campus-release-apk`** from the workflow **Artifacts** section (or push a tag like `git tag v1.0.0 && git push origin v1.0.0` to publish it on the **Releases** page).

## Running Locally

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install).
2. Generate native platform runners (if needed) and install dependencies:

```bash
flutter create --platforms=ios,android .
flutter pub get
```

3. Run the app:

```bash
flutter run
```

4. Run static analysis and tests:

```bash
flutter analyze
flutter test
```

## Enabling Google Sign-In

Email/password sign-up and sign-in work immediately. To enable **Continue with Google**:
1. Create OAuth client IDs in Google Cloud Console for Web, Android, and iOS.
2. Add the redirect URL `io.opencampus.app://login-callback/` under **Authentication > URL Configuration** in your Supabase Dashboard.
3. Enable the **Google** provider under **Authentication > Providers** in your Supabase Dashboard and paste your client ID/secret.
