# Help Home

Ολοκληρωμένο project για την εφαρμογή καθημερινών μικροεπισκευών **Help Home** (Flutter για Android, iOS & Web/iPhone PWA) και το σύστημα των **15 AI Agents** με επικεφαλής τον **Mikey jr**.

## Δομή Repository
- `REVIEW_GUIDE.md` — Σύνοψη για αξιολόγηση από Gemini, ChatGPT ή ανθρώπινους reviewers.
- `mastoras_3d/` — Πηγαίος κώδικας **Flutter** (6 κατηγορίες, 14 οδηγοί, 38 διαγνώσεις, διαδραστικό 3D, ζωντανά 3D για απρόβλεπτα προβλήματα, έξυπνο chat, όροι/απόρρητο και αρχείο ερωτήσεων).
- `docs/` — Έτοιμο **Web build (iPhone PWA)** για άμεσο deploy σε **Netlify** (`netlify.toml` έτοιμο!).
- `mastoras_ai_company/` — Οργανόγραμμα, `agents_config.json`, `orchestrator.py`, ανάλυση ερωτήσεων (`all_questions.json` → `analyzed_questions.json`) και αναφορές του **Mikey jr**.
- `.github/workflows/daily_report.yml` — Αυτόματη εκτέλεση του **Mikey jr** κάθε μέρα στις **09:00 & 17:00 (Europe/Athens)** με email στους 4 αποδέκτες (μέσω GitHub Secrets).

## Live link στο iPhone (Netlify)
1. Συνδέσου στο [app.netlify.com](https://app.netlify.com) με GitHub.
2. **Add new site → Import an existing project → GitHub → `mastoras-3d`**.
3. Το `netlify.toml` είναι έτοιμο (publish directory: `docs`). Πάτα **Deploy**!
4. Άνοιξε το link στο **Safari** στο iPhone → **Κοινή χρήση (↑)** → **«Προσθήκη στην Οθόνη Αφετηρίας»**.
5. Για να τη βλέπουν και άλλοι, πάτα **Make public** μέσα στο Netlify.

## Αυτόματα email 09:00 & 17:00 (GitHub Actions)
Στο repository: **Settings → Secrets and variables → Actions → New repository secret**:
- `SMTP_HOST` (π.χ. `smtp.gmail.com` ή `smtp.mail.yahoo.com`)
- `SMTP_PORT` (`587`)
- `SMTP_USER` (το email αποστολής)
- `SMTP_PASS` (App Password — ποτέ τον κανονικό κωδικό)
