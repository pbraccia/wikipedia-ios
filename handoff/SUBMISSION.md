# Submitting the Explore feed slide-in fix

Branch: `fix-explore-slide-in-stale-card` on `pbraccia/wikipedia-ios`
Base: `wikimedia/wikipedia-ios` `main`

Anything in [brackets] is for you to fill in. Edit the wording so it is yours.

## 1. Before anything else (needs a Mac)

- [ ] Check out the branch and build the `Wikipedia` scheme. Nothing here has been compiled yet.
- [ ] Run the two new tests in `ColumnarCollectionViewLayoutSlideInTests`. They have never been run.
- [ ] Confirm the first test fails without the fix: revert `WMF Framework/ColumnarCollectionViewLayout.swift` to `main`, run it, then restore.
- [ ] Reproduce the bug on `main`: open the feed, quit, set the simulator date one day ahead, relaunch. Record the screen.
- [ ] Repeat on the branch and record again.
- [ ] If the stale card is still there on the branch, do not open the PR. File only the bug report (step 2).
- [ ] Set yourself as the commit author: `git rebase -i main`, mark both commits `edit`, run `git commit --amend --reset-author --no-edit` on each, then `git push --force-with-lease`.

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
One card does not move. It stays where it was, behind the new content, while everything else slides and bounces. [Say which card you see: daily game, suggested edits, reading list prompt or nearby.]

**Environment**
- App version: [version and build]
- iOS version: [version]
- Device: [device]

**Screen recording**
[attach]

**Likely cause**
Some cards keep one content group and get today's date again each day, so they move from yesterday's section to the new first section. `CollectionViewUpdater` applies a move as a delete and an insert. During the slide-in, `ColumnarCollectionViewLayout` moves the inserted copy with the new section but leaves the deleted copy at its old position.

I have a small patch for this and will open a pull request.

## 3. Pull request

Open it from `pbraccia:fix-explore-slide-in-stale-card` to `wikimedia:main`.
CI on a fork needs a maintainer to approve the run, so tests will not start at once.

**Title**

Fix card left in place when new feed content slides in ([T-number])

**Body** (their template)

**Phabricator:** [T-number]

### Notes
* On the first feed update of a day, cards that are re-dated to today (daily game, suggested edits, reading list prompt, nearby) move into the new first section. The updater applies the move as a delete and an insert.
* During the slide-in from the top, the layout left the deleted copy at its old position, so it stayed in place while the old content moved down and the new copy slid in over it.
* The layout now tracks items deleted during the slide and moves them down by the height of the new sections, so they leave with the old content. The change is in `ColumnarCollectionViewLayout.swift` only.
* Added `ColumnarCollectionViewLayoutSlideInTests`: one test for the slide-in case and one control test for a delete with no slide.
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
