# Submitting the Explore feed slide-in fix

Branch: `fix/explore-slide-in-stale-card` on `pbraccia/wikipedia-ios`
Base: `wikimedia/wikipedia-ios` `main`

Anything in [brackets] is for you to fill in. Edit the wording so it is yours.

## 1. Before anything else (needs a Mac)

Checked on 2026-12-11 on the iPhone 17 Pro simulator, iOS 26.5:

- [x] The branch builds with no source changes. A Debug build needs `Configurations/OpenSourceDebug.xcconfig` first (`scripts/setup_bundle_id ci`; the file is ignored by Git).
- [x] All three tests in `ColumnarCollectionViewLayoutSlideInTests` pass. The third one sends the update that the feed really sends: a new first section, and every old item as a delete and an insert.
- [x] The first test fails without the fix (deleted item stays at y 100, expected 300). The control test still passes.
- [x] Reproduced on `main`: yesterday's cards stay in place and fade while the new content slides in over them.
- [x] On the branch each card moves down in one piece with the rest of yesterday's content. The fix was extended on 2026-12-11: the inserted copy now starts at the card's old position, and both copies move by the exact distance that the old content moves. 
- [ ] Not part of this change: about a second later the feed sends a second update that adds the rest of today's cards. It does not slide. The cards cross-fade in place, and the old cards below fade where they are. Decide if you want to report that separately.
- [ ] If the stale card is still there on the branch, do not open the PR. File only the bug report (step 2).
- [x] You are the author of all three commits (rewritten and force-pushed on 2026-12-11).

## 2. Phabricator task

Search once more for an existing report, then create the task with the WikipediaApp backlog form:
https://phabricator.wikimedia.org/maniphest/task/edit/form/1/?projects=WikipediaApp

**Title**

[BUG] iOS: a card stays in place under the new content when the feed slides in on a new day

**Description**

**Steps to reproduce**
1. Open the app on the Home tab, Community segment, and let the feed load.
2. Quit the app.
3. Open it again the next day (or set the device date one day ahead).
4. Watch the feed while the new day's cards slide in from the top.

**Expected results**
The previous day's cards move down together as the new cards slide in.

**Actual results**
The section headers move down, but yesterday's cards do not. A copy of each card stays where it was and fades out behind the new content, while a second copy fades in at the new position. The first card (featured article) is the easiest to see.

**Environment**
- App version: [version and build]
- iOS version: [version]
- Device: [device]

**Screen recording**
[attach]

**Likely cause**
When the new day's section is inserted, the fetched results controller reports every card of the previous day as a move (for example 0,0 to 1,0), and one more move for the card that is re-dated into the new section. `CollectionViewUpdater` applies a move as a delete and an insert. During the slide-in, `ColumnarCollectionViewLayout` leaves each deleted copy at its old position, so it fades in place instead of moving down.

I have a small patch for this and will open a pull request.

## 3. Pull request

Open it from `pbraccia:fix/explore-slide-in-stale-card` to `wikimedia:main`.
CI on a fork needs a maintainer to approve the run, so tests will not start at once.

**Title**

Fix card left in place when new feed content slides in ([T-number])

**Body** (their template)

**Phabricator:** [T-number]

### Notes
* On the first feed update of a day, a new first section is inserted. The fetched results controller reports every card of the previous day as a move to the next section, and the updater applies a move as a delete and an insert.
* During the slide-in from the top, the layout left each deleted copy at its old position, so the cards faded in place while the headers moved down and the new content slid in over them.
* The layout now tracks the items deleted and inserted in the old sections during the slide. The deleted copy ends, and the inserted copy starts, the same distance away as the old content moves, so each card moves down in one piece. The change is in `ColumnarCollectionViewLayout.swift` only.
* Added `ColumnarCollectionViewLayoutSlideInTests`: two tests for the slide-in case and one control test for a delete with no slide.
* Only the legacy feed in the Community segment is affected. No change to the For You feed.
* Diagnosed and drafted with Claude. I reproduced the bug, ran the tests and checked the fix on [device, iOS version].

### Test Steps
1. Open the app on the Home tab, Community segment, and let the feed load.
2. Quit the app and set the device date one day ahead.
3. Open the app and watch the new day's cards slide in.
4. Confirm that no card stays behind in its old position.
5. Hide a card and undo, and pull to refresh, to confirm other feed animations are unchanged.

### Checklist
- [ ] Checked against Swift 6 strict concurrency

### Screenshots/Videos
[before recording] [after recording]

## 4. After you open it

- Assign the Phabricator task to yourself and move it to "Needs Code Review".
- They aim to acknowledge a volunteer PR in 5-10 working days and give first feedback within about 28 days.
- A product manager and designer review user-facing changes too. The legacy feed is due to be replaced, so they may decline; the bug report is still useful.
