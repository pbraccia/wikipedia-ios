# Handoff: Explore feed slide-in fix

This note is for the agent that continues this work on a Mac. A cloud session wrote the fix
and the tests but could not build or run anything. Your job is to find out if they work.

## Branches (on `pbraccia/wikipedia-ios`)

- `fix-explore-slide-in-stale-card`: the work. Two commits on top of `wikimedia/wikipedia-ios` `main`. This branch becomes the pull request.
- `fix-explore-slide-in-stale-card-handoff`: the work plus this `handoff/` folder. Read it here, but **commit nothing from `handoff/` to the work branch.**

Do all code changes on `fix-explore-slide-in-stale-card`.

## The bug, as the user reported it

On the first launch of a day, the feed's new content slides in from the top and bounces. A copy
of some content stays where it was, behind the moving content, and does not move.

## The diagnosis (not confirmed)

- The feed is the legacy Explore feed (`Wikipedia/Code/ExploreViewController.swift`), shown in the Community segment of the Home tab.
- When a new day's section is inserted at index 0, `Wikipedia/Code/CollectionViewUpdater.swift` runs the batch update in a spring animation with `slideInNewContentFromTheTop = true`.
- Some cards keep one content group and get today's date again each day (daily game, suggested edits, reading list prompt, nearby). They move from yesterday's section to the new section. The updater applies a move as `deleteItems` plus `insertItems`.
- In `WMF Framework/ColumnarCollectionViewLayout.swift`, the inserted copy slides in with the new section. The deleted copy got the default final attributes: old position, alpha 0. So it stayed in place while the other old cards moved down.

One thing does not fit. The deleted copy fades with the same spring as the slide, so it should be
nearly invisible when the bounce starts. The user sees it clearly at that moment. The real cause
may be different. Check what you see before you trust this.

## What changed

1. `WMF Framework/ColumnarCollectionViewLayout.swift`: during a slide-in, `prepare(forCollectionViewUpdates:)` records deleted item index paths, and `finalLayoutAttributesForDisappearingItem(at:)` moves them down by the height of the new sections.
2. `WikipediaUnitTests/Code/ColumnarCollectionViewLayoutSlideInTests.swift` (new, registered in `Wikipedia.xcodeproj/project.pbxproj` by hand): one test for the slide-in case, one control test.

Neither has been compiled. The test assumes that `@testable import WMF` lets it subclass
`ColumnarCollectionViewLayout`, and that UIKit asks the layout for the final attributes of the
deleted item. Either assumption can be wrong.

## Steps

1. Build the app. Commands are in `CLAUDE.md` under "Build and Test". Fix compile errors.
2. Open `Wikipedia.xcodeproj` once and check that the new test file is in the `WikipediaUnitTests` target. The project file entries were written by hand.
3. Run only the new tests, for example:
   `xcodebuild test -scheme Wikipedia -project Wikipedia.xcodeproj -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=latest' -only-testing:WikipediaUnitTests/ColumnarCollectionViewLayoutSlideInTests`
4. Prove the first test tests the fix: revert `ColumnarCollectionViewLayout.swift` to `main`, confirm `testDeletedItemLeavesWithOldContentWhenNewSectionSlidesIn` fails, then restore the file.
5. Reproduce the bug in the app on `main`, then on the work branch. Launch, let the feed load, quit, launch again on a later day. The simulator uses the Mac's clock. Do not change the Mac's date without asking the user. Other ways: leave the simulator app installed overnight, or use a real device and change its date.
6. To see which views are involved, pause during the animation and use Xcode's view debugger, or turn on Debug > Slow Animations in the simulator.
7. Record the screen before and after: `xcrun simctl io booted recordVideo before.mov`.

## What to tell the user

- Did it build? What did you change to make it build?
- Do both tests pass? Does the first one fail without the fix?
- Did you reproduce the bug on `main`? Which card stays behind?
- Is the bug gone on the work branch?
- If the diagnosis is wrong, say so plainly and say what you found.

## Rules

- Do not open a pull request, file a Phabricator task or push to `wikimedia/wikipedia-ios`. The user does that.
- If the fix does not work, do not adjust the tests to pass. Report it.
- Keep the change small. No refactors, no reformatting.
- Both commits are authored as "Claude". The user wants to be the author before the PR. Ask before you rewrite history.
- `handoff/SUBMISSION.md` has the draft Phabricator task and the PR description in the repository's template. Update it if the facts change.
