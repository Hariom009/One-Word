# One Word: how to get traction

*2026-12-27. Written from the code on `main` plus uncommitted changes, the two scout reports in
`06_Misc/`, and a light web check. Nothing here is decided yet.*

**Who it's for:** people who already speak English and want a richer vocabulary, with a game in it.

---

## 1. The short answer

**Build the Daily Round:** five questions, about a minute, once a day, the same five for everyone,
with a result you can share without giving away the answers.

It covers the three things the app has no answer for today: a reason to come back tomorrow, proof
that you learned something, and a reason to tell a friend.

**Fix the words first.** The default dictionary mostly serves words your audience already knows.
A game built on "cashier" and "thaw" will not hold a fluent speaker. The better words are already
written and in the app, but switched off.

---

## 2. Where we lose people today

Traction has four steps: someone finds the app, the first word impresses them, they come back, and
they tell someone. Each step has a leak.

### Leak 1: the first word doesn't impress

These are the real daily words for the next three weeks, from running the app's own word picker:

| Everyday English (what every new user gets) | Classical English (in the app, switched off) |
|---|---|
| cylindrical, rapport, complication, philharmonic, riddled, thaw, packer, scanner, cashier, oceanic, hearsay, alum, fiance, spec, ridicule, synchronous, sophistication, affective, humiliated, undeniably, insular | autodidact, sloth, Orphic, arabesque, in memoriam, metanoia, ignominious, dalliance, cum grano salis, welkin, gregarious, insatiable, tarn, thanatos, palate, alack, hapax legomenon, synecdoche, poultice, apocryphal, retrench |
| **7 of 21** have an example sentence | **21 of 21** have an example sentence |

- By my reading, about three words on the left would stretch a fluent reader. Most on the right would.
- Some definitions on the left use the wrong sense. "Scanner" is *someone who scans verse*.
  "Oceanic" is *a subfamily of Malayo-Polynesian languages*.
- Only 41% of Everyday English (2,287 of 5,566 words) has an example sentence. The other English
  books have one for every word.
- "Too basic" is a top complaint in this category: about 39 low-star reviews across rivals. For the
  rival that looks most like us, it was 23 of 29.

### Leak 2: nothing brings them back

The code has no reminder, no Lock Screen widget, no quiz and no day count. The home and desktop
widget is the only trigger, and only for people who add it.

"Learned" also counts words you have *looked at*, not words you know (`LearnedWords.record` fires
when a word appears on screen). There is no real progress to be proud of.

### Leak 3: nobody can tell a friend

There is no share button and no review prompt. The website's "Download on the Mac App Store" badge
is a picture, not a link (`site/public/index.html:35`).

### Leak 4: we can't see any of this

The app has no analytics, so we are guessing. App Store Connect already shows page views, downloads
and retention for free. Start there before adding any tracking.

---

## 3. What the market says about making it a game

Our own research pulls both ways, so here it is plainly.

| For | Against |
|---|---|
| 13 of 17 rivals have quizzes or games. | So a quiz alone won't set us apart. |
| Duolingo made its streak easier to keep and got 3.3% better day-14 retention [1]. | 21 low-star reviews of one rival (Vocabulous) are about streaks: false resets, paid repairs. |
| Wordle went from 90 players to over 300,000 in two months, then 2 million a week later. It took off after it added sharing [2]. | That is a once-in-years result. Copy the principle, not the forecast. |
| Research generally finds that recalling something beats rereading it. *(I couldn't open the paper to confirm the size of the effect.)* | People also left rivals because the app became a chore. |

**What I take from it:** one small game a day, never an arcade. The widget stays calm for people who
only want the word. The round is an invitation, and skipping it costs nothing.

In our scout notes on 17 rivals, I found no sign of a daily round that is the same for everyone
with a shareable result. That is a gap in what we collected, not proof that nobody has it.

---

## 4. The major features

Effort is relative: **S** is a small change, **M** is one solid feature, **L** is several.

| # | Feature | What it does for traction | Today | Effort | Call |
|---|---|---|---|---|---|
| 1 | **Daily Round** | Return, learn, share | Missing | L | **Top five** |
| 2 | **Words at your level** | First impression | Missing | M | **Top five** |
| 3 | **Words that come back** | Real progress | Only "seen" is tracked | M | **Top five** |
| 4 | **Lock Screen word + one daily reminder** | Return | Missing | M | **Top five** |
| 5 | **Share cards** | New users | Missing | S | **Top five** |
| 6 | "Say it better" (*very tired* → *exhausted* → *spent*) | Strong pitch for fluent speakers | Missing | M | Next. Start as a question type in the round |
| 7 | Review prompt after a good round | Store ranking | Missing | S | Ship with the round |
| 8 | Weekly recap of your missed and saved words | Return | Missing | S | Next |
| 9 | Challenge a friend by link | New users | Missing | M | Next, if people share results |
| 10 | Word origins, one line each | Delight | Missing | M | Later, Classical English first |
| 11 | "Use it today": write your own sentence | Deep learning | Missing | M | Later |
| 12 | Apple Watch and Siri | Return | Missing | M | Later |
| 13 | Pictures for words | Store appeal | Cats & Dogs, Picture Book | L | Keep small. AI-looking art drew 16 low-star reviews for rivals |
| 14 | More dictionaries | Little | 11 built, 2 showing | L | **Stop.** Quantity isn't the problem |
| 15 | Points, leagues, leaderboards | Little | Missing | L | **Skip.** One mention in 2,200+ reviews, and it needs a server |
| 16 | AI tutor or chat | Negative | Missing | L | **Skip.** 37 low-star reviews complain about AI |

---

## 5. The top five

### 1. Daily Round
Five questions a day, the same for everyone. Details in section 6.

### 2. Words at your level
Replace the "Your name" question on the welcome screen with something useful: show a few words, ask
which ones they know, and pick **Everyday**, **Curious** or **Advanced** from the answer. They can
change it later in Settings.

- Smallest version: Everyday English becomes "Everyday", and a hand-picked mix of Classical English
  and Idioms becomes the default for everyone else.
- Ask about Hindi here too. It is on by default for every user, including people who can't read it.

### 3. Words that come back
Give each word three honest states: **Met** (you saw it), **Known** (you got it right once),
**Yours** (you got it right again days later). Missed words return in a later round.

This turns the profile into something worth growing: "212 words are yours" beats "you viewed 212 words".

### 4. Lock Screen word + one daily reminder
- The day's word on the iPhone Lock Screen. 7 of 17 rivals have this, and the market leader uses it
  as its first store screenshot.
- One notification a day, at a time they choose, **with the word in it**. Never a second one, never guilt.
- Ask for permission after their first finished round, not at launch.

### 5. Share cards
Two cards: your round result (no spoilers) and any word as a good-looking image. Both carry the app's
name and link. Without them, the round can't bring in anyone new.

---

## 6. The one to build: the Daily Round

### Why this one
The other four each fix one leak. The round touches all of them: it shows off the best words, gives a
daily reason to return, creates real progress and produces something to share. It also fits what we
already have: offline, no accounts, no server, and a word that depends only on the date.

It gives Premium something true to sell as well (see section 8).

### How it plays
A real question, using an entry already in the app:

> *During the ______ between team leads, nobody knew who could approve leave, so everybody took some.*
>
> agora · **interregnum** · sortie · coda

1. **Three "fill the gap"** questions like that one.
2. **One "say it better"**: swap a plain phrase for a sharper word.
3. **One comeback**: a word you met or missed before. This one is personal, so it stays out of the shared score.

After each answer, show the meaning and the sentence. The teaching happens there, win or lose.

### What you share

> One Word · Round 12
> ● ● ○ ●  3 of 4

Dots in our own style, no words shown. Keep it clearly ours and not a coloured grid that reads as Wordle.

### The rules that keep it calm
- One round a day. When it's done, it's done.
- Count **days played**, a number that only goes up. Nothing resets and nothing is for sale to repair it.
- No timer and no lives. Wrong answers teach.
- The widget never nags about the round.

### Smallest version worth shipping
30 rounds of four shared questions (120 in total), each checked by a person, plus the result card and
the days-played count. Add the comeback question in the next release, along with "Words that come back".

The raw material exists: 2,601 of the 2,625 single words in Classical English already have an example
sentence containing the exact word, ready to blank out.

### What will go wrong if we're careless

| Risk | What to do |
|---|---|
| **Two right answers.** Similar words can both fit the gap, and one bad question ruins trust. | A person checks every question. Don't auto-pick wrong answers from "In the same vein": those are close in meaning by design. |
| **Friends get different rounds.** The daily word uses Swift's built-in shuffle, which isn't guaranteed to match across OS versions (`WordProvider.swift:33`). Editing a word list also changes the order. | Ship rounds as a fixed, numbered file. Only ever add to the end. |
| **Rounds run out** for someone on an old version. | Loop back to round 1 and ship new rounds with each update. |
| **iCloud fills up.** Sync has 1 MB in total, and a fully read big dictionary already takes about 300 KB (`CloudSync.swift`). | Store only a state and a date for each answered word. |
| **Two devices disagree.** | Decide the merge rule up front: the latest answer wins, and add it to `check_sync`. |
| **Changing time zone** replays or skips a round. | Save the round number as finished, not just the date. |

### How we'll know it worked
Test with 20 to 30 people on TestFlight before the full release. These targets are my suggestions, not
industry figures:

- **Finish:** 8 of 10 people who start a round complete it.
- **Return:** 4 of 10 play again the next day, and 2 of 10 are still playing after a week.
- **Share:** 1 in 20 finished rounds gets shared.

For scale, published day-30 retention for education apps runs from about 2% to 8% depending on the
source, so keeping even 1 in 10 for a month would be strong.

**What would change my mind:** if people finish rounds but don't come back, the daily reminder matters
more than the game, so build number 4 next. If they don't finish, the questions are wrong, so fix those
before adding anything.

---

## 7. The order I'd build in

1. **This week, small fixes.** Turn on Classical English and Idioms, make the website badge a real
   link, and write down today's numbers from App Store Connect.
2. **Words at your level**, simplest version, so every new user meets a good word first.
3. **Daily Round with the share card and review prompt.** Test, then release.
4. **Lock Screen word and daily reminder**, which now have something to bring people back to.
5. **Words that come back**, which adds the fifth question.

Then ask Apple to feature it. Apple wants at least two weeks' notice and suggests up to three months
for wider consideration [3]. A Mac and iPhone word game with no ads and no account is a good pitch.
Lead the store page with the desktop widget: of 154 rival screenshots we checked, none showed one.

> **Careful with step 1.** `Shelves.json` is not enough for Classical English. The widget also checks
> `Premium.free` (`Premium.swift:28`), which doesn't list it, so the widget would show Everyday English
> while the app shows Classical. Add it there and to the widget's own list (`WordWidget.swift:19`).
> Idioms is already in both.

---

## 8. Fix before spending on growth: Premium

In this build, the paywall sells things that aren't there:

- It promises "Every dictionary on the shelf" and "Practice". The code marks that list as **mock**
  copy (`PaywallView.swift:29`).
- Practice is switched off, only two dictionaries show, and buying Premium unlocks nothing
  (`Features.swift`).

Sending new people to that invites refunds, one-star reviews and possibly an App Review rejection.
Either hide the paywall for now or make it true.

The round offers an honest version. **Free:** today's round, every day, forever. **Premium:** the
archive of past rounds and themed rounds from each dictionary. Never move something that is free today
behind the paywall; rivals were punished for exactly that.

---

## 9. What I couldn't check

- **Your real numbers.** I haven't seen downloads, retention or ratings, so I can't say which leak is
  biggest. If very few people find the store page, start with leak 3.
- **Whether the iPhone app is live.** The website says Mac only. If iPhone isn't out, release it before
  the round: people share and play this kind of thing on phones.
- **The live website.** I read the copy in the repo, not the deployed page.
- **Word difficulty** is my own judgement from samples, not a measured score.

---

## Sources

Rival counts and review figures come from
[COMPETITOR_FEATURES_SCOUT_REPORT.html](../06_Misc/COMPETITOR_FEATURES_SCOUT_REPORT.html) and
[MARKET_FIT_SCOUT_REPORT.html](../06_Misc/MARKET_FIT_SCOUT_REPORT.html), both from 2026-10-22.

1. [Duolingo, Improving the streak](https://blog.duolingo.com/improving-the-streak) (2020; their own A/B test, relative change)
2. [Wikipedia, Wordle](https://en.wikipedia.org/wiki/Wordle)
3. [Apple, Getting featured on the App Store](https://developer.apple.com/app-store/getting-featured)
4. Education retention, read from search summaries only: [Business of Apps](https://www.businessofapps.com/?p=98187), [GetStream](https://getstream.io/blog/app-retention-guide)
5. Testing versus rereading, page would not open: [Rowland 2014](https://pubmed.ncbi.nlm.nih.gov/25150680/)
