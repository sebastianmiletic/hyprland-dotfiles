# Google Drive / rclone setup (own OAuth client)

Google returned **403: rate_limit_exceeded** for rclone's shared OAuth app
("This app has reached its sign-in rate limit for now."). This is a limit on
rclone's public client ID, not on your Google account. The reliable fix is to
use your own free Google OAuth "Desktop app" client.

## Steps (about 2 minutes)

1. Open Google Cloud Console: https://console.cloud.google.com/
   - Create a project (any name, e.g. `Hyprland Drive`) if you do not have one.
2. Enable the Drive API:
   https://console.cloud.google.com/apis/library/drive.googleapis.com
   (select your project, click **Enable**).
3. Configure OAuth consent screen:
   https://console.cloud.google.com/apis/credentials/consent
   - User type: **External** → Create.
   - App name: anything, support email: your Gmail, developer email: your Gmail.
   - Scopes: you can leave defaults for now.
   - **Audience / Test users**: add your own Gmail
     (`sebastian.miletic043@gmail.com`) as a test user (or use Advanced →
     Publishing status; keeping app in Testing is fine for personal use).
4. Create credentials:
   https://console.cloud.google.com/apis/credentials
   - Click **+ Create credentials → OAuth client ID**.
   - Application type: **Desktop app**, name: anything → **Create**.
   - Click **Download JSON**. It saves into `~/Downloads` (name like
     `client_secret_....apps.googleusercontent.com.json`).
5. Run the helper in a terminal (or just ask OpenCode to continue):

   ```bash
   ~/.config/hypr/scripts/rclone-gdrive-ownclient.sh
   ```

   The script automatically finds the newest JSON in `~/Downloads`, opens the
   Google sign-in page in Firefox, then saves `~/.config/rclone/rclone.conf`
   (`[gdrive]`) and lists your Drive root into `/tmp/rclone-gdrive-list.txt`.
   You can also pass a JSON path explicitly as the first argument.

   If Firefox shows "Google hasn't verified this app" for your own client,
   click **Advanced → Go to ... (unsafe)** and allow the Drive scope. This is
   expected for a personal client in Testing mode.

## After it succeeds

Browse or copy files, for example:

```bash
rclone lsd gdrive:
rclone ls gdrive: | head
mkdir -p ~/GoogleDrive
rclone copy gdrive: ~/GoogleDrive -P
```

If you only want specific folders, send their names to OpenCode and it can
copy just those into `~/GoogleDrive` (or anywhere you choose).
