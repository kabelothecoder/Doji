# Journal research (2026-11-28)

Why: the owner would not pay for the journal as it was. Goal: capture more per trade (charts
included) with less typing.

## 1. Competitors

| | Import | Charts | Review / psychology | AI |
|---|---|---|---|---|
| TradeZella | auto-sync 500+ brokers, CSV | auto chart with entry/exit markers; replay (premium) | tags, playbooks, notebook | Zella AI insights |
| TraderSync | wide broker sync, mobile app | auto charts | tags, emotions | AI coaching ("Cypher") |
| Edgewonk | MT4/MT5 auto-sync, else CSV | screenshot upload | strongest on psychology, tilt meter | Edge Finder weekly report (Jan 2026) |
| Tradervue | CSV / broker import (stocks) | auto charts | notes, tags, sharing | none |

None of them reads a trade from a screenshot. Their answer to typing is broker sync.

Sources: tradezella.com/blog/best-trading-journal-software, daytradingtoolkit.com/comparisons/best-trading-journals,
stockbrokers.com/guides/best-trading-journals, forextester.com/blog/best-trading-journals.

## 2. What traders need

- **Typing kills journals.** Vendors and forums agree: manual entry is the top reason people stop.
- **Charts carry the context** (setup, entry timing, exit decision, mistakes). Common advice: one
  screenshot at entry, one at exit; more only for long holds. Screenshots must be cheap to add.
- Per trade: instrument, side, size, entry / exit / stop / target, times, result, R, setup,
  plan followed, mistakes, emotion before / after, note, charts. Fees and MAE / MFE for serious users.
- Reflection beats raw numbers: the review must stay short (doji's is 20 sec).

Sources: tradezella.com/blog/what-to-write-in-trading-journal, journalplus.co/blog/trading-journal-screenshots-guide,
daytrading.com/community/t/screenshots-and-chart-images-for-trading-journals, fxreplay.com/learn/7-things-every-trading-journal-should-include.

## 3. App pass 1 (before)

- Manual add: every figure typed. No charts on a trade at all (only chart notes from doji's own chart).
- Import: `NoTradeImport` (nothing). Review sheet, grade, insights, replay, guardrails: already ahead
  of most competitors on process and psychology.
- Gap vs competitors: input effort and charts. Analytics and psychology are not the weak part.

## 4. Built (this slice)

- `Trade.charts`: chart screenshots kept on the device (`ChartImages`, `doji_charts/`), shown as
  CHARTS on trade detail and the manual add (tap = full size, pinch zoom; add / remove).
- **Read a screenshot**: pick the broker's trade screenshot → on-device text recognition (ML Kit,
  Android / iOS) → `readTradeText` fills symbol, side, size, entry, exit, stop, target, result and
  times; the screenshot stays as the trade's first chart. **Paste trade text** does the same from
  copied platform text (Windows today). Formats: MT4/MT5 mobile + desktop, cTrader, TradingView, Deriv-style.

## 5. App pass 2 (after) and next

Still weaker than the leaders on:
1. **Broker sync** (biggest win): mt5 deals through the existing `mt5` function into `TradeImport`
   (TODO(backend)). Removes typing for MT5 users entirely.
2. **Vision reading on every platform**: a Gemini vision function reading screenshots (Windows too)
   and chart levels drawn on them (TODO(backend) in `chart_images.dart`).
3. **Auto chart with entry / exit markers** from history bars (`HistoryService`), so no screenshot is needed.
4. Fees / commission and MAE / MFE fields; CSV import.
5. Upload charts to Storage when the journal syncs.

## 6. Notion journals (research pass 3, 2026-11-28)

Many traders journal in Notion templates (Notion marketplace, Gumroad, Etsy). From common templates and the
owner's two screenshots (a Notion calendar journal, a dark P&L dashboard):

What they put in:
- **Home = month calendar.** Each day shows its trades: symbol, arrow for direction, result, green/red tile.
  A second view lists all trades (database table).
- **Trade page** (one database row): pair, direction, session, setup / model, entry / stop / target, risk %,
  R result, before / after screenshots, emotion, mistakes, "what I learned", rating.
- **Side pages:** trade system (the playbook with example charts), backtesting, statistics, risk calculator,
  prop firm tracker (one row per challenge: rules, phase, payouts), accountant (payouts, fees, expenses).
- **Daily pages:** pre-market plan (bias, levels, news), end-of-day review. Weekly review with a lesson.
- **Header tiles:** month result, "emotion meter" (% positive emotions), win %, daily streak.

Why traders like Notion: it is theirs (they shape fields and pages), the calendar shows the month at a glance,
screenshots sit next to the words. Why they leave it: all typing, no import, stats are hand formulas.

doji already has (or now has) most of it: import, charts and screenshot reading, review sheet, playbook
(strategy + versions), backtest, payout readiness, the Open (pre-market), close your day, weekly review, risk
sizing. Missing versus Notion: **the month calendar**, a trade "lesson" line, own custom fields, an expenses /
payouts ledger.

## 7. Retention without hooks that hurt traders

Aim: traders come back daily because doji does the boring part and shows their progress, not because of
compulsion loops. Variable rewards on P&L (green tiles, confetti on wins) train gambling behaviour, the thing
doji exists to stop, and break the copy rules (no price colours, no win rates). So:

Keep (healthy loops):
1. **Process calendar** (the Notion home, redone): month grid, each day coloured by *kept / broken / no trades /
   practice* (the year grid's levels), the R number as text, tap = that day's trades + review. Week totals in R
   down the side. Replaces the P&L calendar traders know with the thing doji measures.
2. **Zero-effort capture → 20-second review**: imported trade banner, screenshot reading. Less typing = more days logged.
3. **Daily ritual**: the Open in the morning, close your day at night, one notification each, at the trader's time.
4. **Streak of kept days** (exists), with a rest-day rule so one bad day never feels like losing everything;
   streak repair after a review of the broken day.
5. **Progress the trader owns**: rank ladder, badges, doji score, weekly review's one rule, share card.
6. **Lock-in through value**: a year of reviewed trades, insights that only appear from their data, playbook
   versions, prop payout readiness. Export always available (trust beats lock-in).
7. **Lesson line** on each trade, resurfaced later ("3 weeks ago you wrote: …") before the same setup.

Avoid: P&L-coloured tiles, win %, confetti on wins, infinite feeds, guilt notifications, streaks that punish rest.

Build order proposal: process calendar on journal home → lesson line + resurfacing → streak rest days.
