# Hive-Log 0.13.0

Hive Engineering's borehole, test pit and monitoring-well logging app (formerly FieldLog).
It works offline on phones, tablets and PCs. Everyone signs in with their Hive user name and password, the same account they use for Hive-Notes.

- **App:** https://hiveengineering.github.io/hive-log/
- **Server:** the Hive-Notes Supabase project. Hive-Log adds one table (`fieldlog_records`) and two functions.
- **Staff list:** shared with Hive-Notes. People are added, turned off, made admin and given temporary passwords in **Hive-Notes → Admin**. Anyone on that list can sign in to Hive-Log and sees all projects. Only Hive admins can publish the company template.
- **Same sign-in on both apps:** signing in to Hive-Log or Hive-Notes signs in to both on that browser (they share the hiveengineering.github.io address). Signing out of one signs out of both.

## One-time setup (about 15 minutes)

### 1. Supabase (the Hive-Notes project, on the work account)
1. Open the project → **SQL Editor → New query**. Paste all of `supabase/hivelog-setup.sql` and click **Run**. It should say "Success. No rows returned".
2. Go to **Authentication → URL Configuration → Redirect URLs → Add URL** and add:
   `https://hiveengineering.github.io/hive-log/`
   This lets "Forgot password?" links open Hive-Log. Keep the Hive-Notes address as the Site URL.

### 2. GitHub (HiveEngineering account)
1. Create a **New repository** named `hive-log`, set it to **Public**, and tick **Add a README** so the repository isn't empty.
2. Click **Add file → Upload files**. Drag in **everything from this zip**, keeping the `vendor` and `supabase` folders, then **Commit changes**.
   `hivelog-config.json` is already filled in with the Hive-Notes project's address and publishable key (that key is meant to be public).
3. Go to **Settings → Pages**. Under "Build and deployment" choose **Deploy from a branch**, branch **main**, folder **/(root)**, then **Save**.
4. After a minute or two, open https://hiveengineering.github.io/hive-log/ and sign in with your Hive-Notes user name and password.

### 3. Move your existing logs from the old FieldLog (personal GitHub)
Logs are saved on each device under the old web address, so they need to be carried across once.
1. On each phone, tablet or PC that has logs, open the **old FieldLog** and go to **Settings → Back up everything**. Save the .json file.
2. Open **Hive-Log** on that device, sign in, then **Import / merge file** and choose that file. The projects upload to the server automatically, and every other device gets them when it next syncs.
3. Company template (pick lists, log layout, graphics), if you changed it: in the old app, use **Settings → Company template → Export**. In Hive-Log, sign in as a Hive admin, then **Settings → Company template → Import** and **Save & publish**.
4. Once everything is across, check it in Hive-Log. After that you can delete the old repository and the old personal Supabase project. Sync was never switched on in the old app, so the old Supabase project holds no logs.

### 4. Adding people
In **Hive-Notes → Admin**, add the person. If invite emails aren't working yet, use **Set password**. They then sign in to Hive-Log with the same user name and password. On a phone they can tap **Install Hive-Log as an app** on the sign-in page.

## Updating Hive-Log later
Upload the new `index.html` and `sw.js` to the repository, replacing the old ones. Devices pick up the update the next time they open the app online.

## Notes
- **Working offline:** the first sign-in on a device needs a connection. After that, Hive-Log opens and logs offline, and changes wait on the device until there's signal.
- **Signing out:** Settings → **Sign out** keeps the logs on the device. **Sign out and remove Hive-Log data from this device** (for shared or lost devices) removes them after anything waiting has synced.
- **"Forgot password?"** needs the email service (Resend) to be working. Until then, admins use **Set password** in Hive-Notes.
- **SlugLog** (the stand-alone K-test file) is unchanged. It imports and exports the same .json files as Hive-Log.
