# QA report script: one-time setup

`Code.gs` receives problem reports from the app (QA mode only, D31) and adds a row to the sheet's `Reports` tab.

1. Open the QA sheet, then Extensions > Apps Script. Replace the file's content with `Code.gs` from this folder.
2. Project settings > Script properties: add `QA_TOKEN` with a long random value (for example `openssl rand -hex 16`).
3. Deploy > New deployment > type Web app. Execute as: Me. Who has access: Anyone. Authorize when asked, then copy the web app URL (ends in `/exec`).
4. In the GitHub repository, Settings > Secrets and variables > Actions > Variables, add:
   - `QA_REPORT_URL` = the web app URL
   - `QA_REPORT_TOKEN` = the same value as `QA_TOKEN`
5. Merge to `main`. The next deploy has the report button in QA mode (`?qa=1`). A build without these variables has no button.
6. Check: open a game link ending in `?qa=1`, press Report a problem, send. A row appears in `Reports` within a few seconds.

Changing `Code.gs` later: edit it here, paste it into the script editor, and Deploy > Manage deployments > Edit > New version (the URL stays the same).

Notes
- The token is not a secret: it ships in the public site. It, the known-key check and the hourly limit (60 rows) only stop stray posts.
- The script writes columns A to G only. The routine's columns H to K are never written here.
