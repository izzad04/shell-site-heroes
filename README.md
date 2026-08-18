# Shell Site Heroes — Live Leaderboard

Developer handover. Everything lives in **one file**: `index.html`.

---

## 1. What this is

A mobile-first leaderboard for Shell's 6-week "Site Heroes" training programme, run by AsiaRAC.
Participants get a link over WhatsApp and check their score. Facilitators log in as admin and enter scores each week.

- ~10 Shell stations, ~5 participants each (~50 people total)
- 6 weeks, each week scored out of 100
- Scores are entered by facilitators, not participants

---

## 2. How to run it

No build step, no npm, no server.

```bash
open index.html          # macOS
start index.html         # Windows
```

Or double-click the file. That's it.

**Admin password:** `shell2026` — hardcoded as the `PASS` constant near the top of the `<script>` block.

---

## 3. Tech stack

| | |
|---|---|
| Framework | None — vanilla HTML/CSS/JS |
| Dependencies | Google Fonts (Inter) only |
| Storage | `localStorage`, single JSON blob under key `shell_sh_v3` |
| Build | None |
| Hosting | GitHub Pages (static) |

Deliberately dependency-free so it can be dropped on any static host and edited by anyone.

---

## 4. File structure

`index.html` is three blocks:

1. **`<style>`** — all CSS. Design tokens are CSS variables in `:root`.
2. **`<body>`** — five public views + the admin view. Each is a `<div class="view" id="v-NAME">`; `nav()` toggles the `.on` class.
3. **`<script>`** — data layer, scoring functions, renderers, admin handlers.

### Views

| id | Tab | Audience |
|---|---|---|
| `v-rankings` | 🏆 Rankings | Public |
| `v-progress` | 📊 Progress | Public |
| `v-whatsapp` | 💬 Missions | Public |
| `v-my` | 👤 My Score | Public |
| `v-admin` | ⚙️ Admin | Password-gated |

Admin has three sub-tabs switched by `admTab()`: `scores`, `kpi`, `people`.

---

## 5. Data model

One object in `localStorage`:

```js
{
  week: 1,                    // current programme week, 1–6
  stations: ["Shell Ampang", "Shell Bangsar", ...],
  participants: [
    {
      id: 1,                  // auto-increment integer
      name: "Nurul Aina",
      pid: "P001",            // participant ID
      station: "Shell Ampang",
      coach: "Site manager name",
      photo: "",              // base64 data URL, or ""
      scores: [ /* 6 week objects */ ],
      kpis:   [ /* 6 kpi objects  */ ]
    }
  ],
  updatedAt: "2026-08-12T..."
}
```

**Week score object** (`blankWeek()`):

```js
{
  ass: 0,      // assessment result %   → ×0.25, max 25
  onl: 0,      // online level, already in points (0/5/8/12/15)
  quiz: 0,     // quiz result %         → ×0.15, max 15
  wA: 0,       // workplace: activity completed  (+8)
  wP: 0,       // workplace: photo/proof         (+4)
  wR: 0,       // workplace: reflection 0–5
  wI: 0,       // workplace: improvement verified (+4)
  wS: 0,       // workplace: safety intervention  (+4)
  sPromo: 0,   // sales: promotion effort 0–5
  sPct: 0      // sales: target achievement %
}
```

**KPI object** (`blankKpi()`):

```js
{ title: "", set: 0, prog: 0, done: 0, evid: 0, exceed: 0 }
```

`ld()` reads and normalises; `sv(d)` writes and stamps `updatedAt`. Always go through these two — don't touch `localStorage` directly.

---

## 6. Scoring rules

Total per week = **100 points**, from five KPIs. Every rule below comes from the client's Excel scoring guide — check with the AsiaRAC team before changing any of them.

| KPI | Max | Function | Rule |
|---|---|---|---|
| Assessment | 25 | `cAss()` | result % × 0.25 |
| Online | 15 | `cOnl()` | None 0 · Partial 5 · Minimal 8 · Response 12 · Active 15 |
| Quiz | 15 | `cQuiz()` | result % × 0.15 |
| Workplace | 25 | `cWork()` | activity 8 + photo 4 + reflection 0–5 + improvement 4 + safety 4 |
| Sales | 20 | inside `cWeek()` | promo effort (0–5) + target points + KPI points, capped at 20 |

**Sales target bands** — `tgtPts()`:

| Achievement | <70% | 70–79% | 80–89% | 90–99% | 100%+ | 120%+ |
|---|---|---|---|---|---|---|
| Points | 4 | 7 | 9 | 11 | 13 | 15 |

**KPI points** — `kpiPts()`: Set +3 · In Progress +5 · Achieved +8 · Evidence +2 · Exceeded +2 (max 20).

> ⚠️ These KPI weights were chosen during development and are **not yet confirmed by the client**. Flag them before go-live.

**Overall score** — `overall()`: mean of weeks that have a non-zero score. Weeks not yet run don't drag the average down.

**Performance tiers** — `tier()`:

| Range | Tier |
|---|---|
| 85–100 | Site Hero Champion |
| 70–84 | Strong Performer |
| 55–69 | Developing Hero |
| Below 55 | Support Required |

---

## 7. Admin grids

Both grids follow the same pattern — worth understanding once:

1. **Render** — `renderScoreGrid()` / `renderKpiGrid()` build an HTML table. Rows are grouped by station via `groupByStation()`. Every input gets a predictable id: `g-ass-{participantId}`, `k-set-{participantId}`, etc.
2. **Live total** — `oninput`/`onchange` fires `rowCalc(id)` / `kpiCalc(id)`, which reads the row and updates the total cell. Nothing is persisted at this point.
3. **Save** — `saveGrid()` / `saveKpiGrid()` loops all participants, calls `readRow(id)` / `readKpi(id)`, writes to `scores[week-1]` / `kpis[week-1]`, then `sv()`.

So: edits are in-DOM until Save is pressed. If the intern adds a column, four places need updating — the `<thead>`, the row template, `readRow()`, and the scoring function.

The first column is sticky (`.name-col`) so names stay visible when scrolling horizontally across ~12 columns.

---

## 8. Deploying

GitHub Pages, static:

1. Push `index.html` to the repo root on the `main` branch
2. Settings → Pages → Source: *Deploy from a branch* → `main` / `(root)`
3. Live at `https://<user>.github.io/<repo>/` in about a minute

Filename **must** be `index.html`. Any push to `main` redeploys.

---

## 9. Known limitations

Worth understanding before picking up new work — most of the backlog flows from the first one.

**`localStorage` is per-device.** Scores entered on the facilitator's laptop are not visible to a participant on their phone. Right now each visitor effectively sees their own empty copy. This is the single biggest gap between the current build and what the programme actually needs.

Also:

- Password is client-side only — it hides the UI, it doesn't secure anything. Anyone can read it in View Source.
- Photos are stored as base64 inside the same `localStorage` blob. ~50 photos will approach the 5–10MB quota.
- No export. Facilitators can't get scores back out into Excel.
- Mission content in the Missions tab is hardcoded Week 1 text — Weeks 2–6 aren't written yet.
- No undo. Save overwrites that week outright.

---

## 10. Suggested next steps

Roughly in priority order:

1. **Move to a shared backend.** Supabase free tier fits this well — Postgres plus a JS client, no server to run. Two tables (`participants`, `weekly_scores`) mirror the current shape closely. This unlocks live scores across devices, which is the whole point of the WhatsApp link.
2. **Real auth for admin** — Supabase Auth, or at minimum move the check server-side.
3. **CSV export** for facilitators.
4. **Move photos to object storage**, keep only URLs in the record.
5. **Weeks 2–6 mission content** — client to supply the copy.

---

## 11. Source documents

The scoring rules came from two client Excel files. Ask the AsiaRAC team for the current versions before changing any calculation:

- `Shell_Site_Heroes_6_Week_Leaderboard_by_BG_V1.xlsx` — KPI weights, tiers, participant list format
- `Shell_Site_Heroes_Week1_Engagement_Tracker_by_BGv1.xlsx` — WhatsApp mission plan and engagement points

---

## 12. Quick orientation

If you're picking this up cold, read in this order:

1. `ld()` / `sv()` — how data moves
2. `blankWeek()` / `blankKpi()` — the shape of a score
3. `cWeek()` — how a week becomes a number
4. `renderScoreGrid()` — how the admin grid is built
5. `saveGrid()` — how it goes back

That's the whole system. Everything else is presentation.
