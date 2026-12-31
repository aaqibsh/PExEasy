# Handoff: the website's story, the launch video and IPEN.Page's home page

Written on 30 December 2026 by the side chat "the website's story" (branch `claude/side-homepage`), for the session that continues this work. The owner starts that session to work on either or both of two repositories: this one (the tool, with its site pexeasy.ipen.page) and the repository of www.IPEN.Page, the site that PExEasy belongs to. The side chat is closed after this handoff, and its scratch files are gone with it.

This file is the way in. The long record is `side-homepage.md` beside it (with `side-homepage-references.md` and `side-homepage-narration.md`). On the side chat's branch these files are in `notes/`; the main chat files them under `dev/` when it merges.

## Start here

1. Read this file, then `AGENTS.md` and `dev/STATUS.md` of this repository. If you work in the other repository, read its own instructions first.
2. Open the owner's private page "Website handoff kit" (the owner gives the link). It holds what does not belong in a public repository: the sketches for IPEN.Page's home page, what was read in that repository, the questions in full, and the working scripts of the side chat.
3. Tell the owner in a few lines what you understood, then ask which open question to take first. The owner's wish for the new session: to discuss the look of IPEN.Page's home page.

## How the owner works

The owner is not a developer. In their words:

- "Ask me any and as many doubts if required before making the plan (with pros and cons of competing options, explained simply - even if longer - to help me choose)". Questions go in plain chat text, each choice with its pros and cons in simple words, and a recommendation.
- "Opine on the direction defining and limit-showing things before doing, smaller calls you have to take and present layer obviously". So: an opinion first on what sets a direction or shows a limit; small calls are taken and listed afterwards.
- "Preferably, you continue building and list calls for me later."
- "You are not thinking about a third person's point of view when reading." Public text is written for a visitor, never as notes to ourselves. A limit is shown only where it changes what a visitor can do.
- Promotion is strong: "Very strong statements", small print allowed. The owner chose "The strongest health economic modelling software." themselves; it is not reopened.
- Easy, seamless and free of cost wherever possible.

## Rules of this work

- Comparisons are by kind of software only: spreadsheets; R or other programming languages and their packages; licensed point-and-click desktop programs; PExEasy. No product, package or vendor is named on the site or in the video.
- Every claim can be checked and carries its measure and date. The evidence: the validation article (7,354 results agree with 11 established R packages); the tools survey in `dev/surveys/tools-survey-2/` (snapshot of 26 December 2026: of 476 features across 27 tools, PExEasy covers 365 in full or in part and the next tool documents 194); published papers, sentence by sentence, in `side-homepage-references.md`. Other tools are judged from their public documentation; PExEasy's marks are the project's own. No testimonials, no invented users.
- UK spelling with -ise ("licence" the noun, "modelling", "program" for software). No em or en dashes in public text. Sentence case in headings.
- Never: infectious-disease or transmission models; the owner's personal email, or the owner's name beyond the existing credit note; music in the video.
- IPEN is written with its full name beside it, "Indian PharmacoEcoNomics (IPEN)". The address in visible text is "www.IPEN.Page", for this tool "www.IPEN.Page/PExEasy". The motto is "Developed in India, for the World". No flag, no photographs of people.
- The survey's files and the features page are the main chat's: read them, do not edit them.
- GitHub: `AGENTS.md`, "Branches and pull requests". Unless the owner sets it up differently, a chat other than the main chat works on a branch of its own, pushes only there and does not merge (D158).

## Where things stand on 30 December 2026

### The pages of this repository

Built on the branch `claude/side-homepage`:

- the homepage (`pkgdown/index.md`, `pkgdown/extra.css`);
- the article "Why PExEasy" (`vignettes/articles/why.Rmd`) and its menu entry;
- IPEN's family look: the logo before the title, the footer's line, the line above the headline and the closing band (`_pkgdown.yml`, `pkgdown/assets/img/ipen-logo.svg`, `ipen-mark.svg`);
- a picture for link previews (`pkgdown/assets/img/share-card.jpg`, named under `template: opengraph` in `_pkgdown.yml`).

Going live: on 30 December the owner asked for the branch to be included "so we have updated version online". The main chat was asked the same day to merge it, taking this branch's `pkgdown/index.md` whole (main had respelt four lines of the old homepage; every other file merges by itself). It answered that it merges the branch in a pull request of its own once its current one is in, builds the two pages first, and files the notes as `dev/side-homepage*.md`. Whether the pages are live: open pexeasy.ipen.page/articles/why.html, which did not exist before.

Checked before that request, against main at `8574506`: every inside link and anchor of both pages, the seven pictures, the 7,354 rows of the validation file and the 35 examples of the live examples page. The trial merge was repeated against main at `3e9a44f` with the same result. Not checked by the side chat, which had no R: a real pkgdown build. So the first job once the pages are live is the short list "After the pages are live" below.

### The launch video

Not in the repository. It is the owner's private video "PExEasy launch video", made with the Motion artifact type: two lengths in one video (the long video, 2 minutes 28 seconds in 22 scenes; the variant "Short, 30 seconds" in 6 scenes), each in two shapes, vertical first. It is silent and has no music, ever. Its scenes, on-screen words, pictures and the way to change them are in `side-homepage.md`, "Launch video".

**On hold since 30 December.** The owner has sent it for a permission before any public release, and "some lines may change". Until the owner says the permission is there: no public release, no voice, and no change to the video unless the owner asks.

**Not on the website.** The owner allowed it ("May add it to the website if you want", without the sound). The side chat chose to wait, for three reasons: it had no video file (a chat may not make one from this video; the owner saves it with Export on the video's page, on a computer); the video's link opens only inside the owner's organisation; and a video whose lines may still change would have to be replaced. "The video on the homepage" below says how to add it when the time comes.

### The narration and the voice

Written and timed in `side-homepage-narration.md`: 28 clips for the long video, 7 for the short. The owner also has a private guide document, "PExEasy launch video: narration and voice guide". Both are on hold with the video, in the owner's words because "it is work to again add audio merge it to video".

Settled: the names are said as words ("Pex Easy", "Eye-pen"); a free automatic male voice; the owner will not speak.

The route the owner leaned to: the owner makes one sound file per line with a free voice site, and a chat lays the lines at their start times and returns one sound track, or the finished video if the saved video file can be attached. The script that does this is in `side-homepage-narration.md`, "The joining script". It was tried with test tones only, never with a real voice or with the owner's files.

### IPEN.Page's home page

The owner (30 December): "I think I also wish to work on the theme of the main website in that repo being better", and wants to discuss it in the new session. The side chat had read access to that repository and changed nothing there.

What a visitor sees today, two sketches of a better home page (A, the same page tidied; B, a front door for the tools; the side chat recommends B) and the questions with their pros and cons are on the private handoff page. PExEasy's own site already carries the family look on this branch.

## A possible new name for the lab (31 December 2026)

Added by the main chat on 31 December 2026, at the owner's request: the Lab of Pharmacoeconomics may be renamed the Pharmacoeconomics Assessment Research and Learning Lab (PEARL Lab). It is not decided. Until the owner confirms the new name, every page and the video keep the credit note as it is (D383): "made by Claude, under the ideas of the Lab of Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of Pharmacology, All India Institute of Medical Sciences, Jodhpur".

To settle with the owner once it is decided:

- The exact form of the name: its capitals and punctuation (for example "PharmacoEconomics" with the capital E that gives PEARL its E, as IPEN writes "Indian PharmacoEcoNomics"), and whether "PEARL Lab" stands alone after the first mention.
- Whether IPEN.Page's credit changes first, since this repository's credit note is "as on IPEN.Page".

Where the current name stands, to change in one go once it is confirmed:

- This repository: the app's About card (`R/pex_app_f.R`) and its test (`tests/testthat/test-pex_app_f.R`), the About article (`vignettes/articles/about.Rmd`), the README (`README.Rmd` and the `README.md` made from it) and the privacy rule of `AGENTS.md`. A new decision records the change beside D383, and a new NEWS.md bullet tells users; past bullets stay as they were.
- These notes: `side-homepage.md` (the credit on IPEN.Page, and the launch video's last card).
- The launch video's last card (`scene-end.js`, in both lengths), with the video's other changes once the owner has the permission.
- IPEN.Page's own credit, in that repository.

## Open questions for the owner

Asked on 30 December and not yet answered. Put them again in the owner's form (options, pros and cons, a recommendation); the private page has them in full.

1. IPEN.Page's home page: direction A, B or another. Recommended: B.
2. Its team cards while the details are missing: hidden until they are filled (recommended), or kept as placeholders.
3. More words on what IPEN is: only if the owner gives the facts (recommended), since nothing may say more than the owner has said.
4. One look across IPEN.Page, PExEasy and ESEasy: after the home page (recommended), or now.
5. A picture for link previews of IPEN.Page, like PExEasy's. Recommended: yes.
6. The voice, once the hold ends: the owner makes the lines and a chat joins them (recommended); or everything in a free video editor; or a person reads the lines on the video's page.
7. Where the video will live in public, for social media and for the homepage.
8. The Excel section's place on the homepage. The owner asked "Is the Excel compatibility but not a bit too above?"; the section was moved to after "Nowhere else together." and the hero's point links to it. The owner then asked for the branch to go live without a word on it. Taken as accepted; confirm in passing.

## Calls the side chat took without the owner's word

For a later look by the owner; each can be undone in one edit.

- The Excel section's new place on the homepage (question 8 above).
- The picture for link previews of PExEasy's site, and its wording.
- The fine print's link to the About page's heading "Licence".
- Not adding the video to the website yet.
- Taking three sentences on the inside of the IPEN.Page repository out of `side-homepage.md`, because that repository is private and this one is public.

## What comes next, by what it waits for

### After the pages are live

A first look, about a quarter of an hour:

- the homepage and "Why PExEasy" open, and the menu shows "Why PExEasy";
- IPEN's logo stands before the title in the menu bar, on a phone and on a desktop screen;
- the footer's line reads as written in `_pkgdown.yml`;
- the head of a page holds `<meta property="og:image" content="https://pexeasy.ipen.page/img/share-card.jpg">`, and the picture opens at that address;
- a link sent in a messaging app shows the picture;
- the hero's point "A live Excel model in one click" lands on the Excel section, and the fine print's links land in the About page;
- the Why page's tables are whole on a phone.

The owner's private preview page of the two pages was a stand-in built without pkgdown; once the real pages are live it is of no further use.

### When the owner has the permission for the video

1. Lines that change are changed in both lengths (the short has its own copies of its scenes), then in the narration file and in the owner's guide document, which repeat the words.
2. If a name is to come off the last card, that is one edit in each length (`scene-end.js`).
3. In the same round, retake the picture of the builder's step 8 (`d8`). Since 30 December the live app writes "₹372,621" there (the main chat's fix); the picture shows the app's earlier "372,621 ₹". The picture of the curves (`win`) is still true to the app: its range of 1,000,000 was typed into the app's own box. By itself the app now draws them to 400,000 for this example.
4. Then the voice (question 6), the public place (question 7) and the homepage.

### After the testing pass and the release

- The recount of the survey is the main chat's item T30 (numbered T20 until 31 December 2026). Every number that then changes, and each place where it is typed, is in the table "To update after the testing pass" of `side-homepage.md`: the homepage, the Why page, both lengths of the video and the narration. The script that recounts the pages' numbers from the survey's matrix is in `side-homepage.md`, "The recount script".
- The video's picture `d8`, if it was not retaken before (see above).
- Before the launch, a person's look at a live workbook in Excel itself (the main chat's item T11).

### The video on the homepage

When the owner says so, and best once its lines are final:

- It needs the saved video file from the owner (Export on the video's page; the wide shape suits a web page).
- In the site's own files (`pkgdown/assets/` is copied to the site's root): the host allows 25 MiB for one file ("The maximum file size for a single Cloudflare Pages site asset is 25 MiB.", https://developers.cloudflare.com/pages/platform/limits/, read on 30 December 2026), and a video file stays in the repository's history for good. This suits the short at most.
- On a public video site: nothing heavy in the repository. On the page, a still picture that opens the video when clicked, so that no other site is contacted until the visitor chooses.
- The place on the page (for example a section right after the hero with the short, and the long video linked under it) sets a direction: give an opinion and ask the owner first.

## Tools and working files

- **The main chat** (the session that holds the main working branch) merges, runs the checks, and owns `dev/`, the survey, the features page, `R/` and the tests. It will note the recount and its fixes in its status notes, since the side chat is closed.
- **No R in a fresh cloud container.** The side chat previewed the two pages with a stand-in (pandoc and the live site's own style files). A real build is the check of a pull request into main (the job `pkgdown`).
- **The video** was made with the Motion artifact type. Before any change, read the type's own instructions (they bind: for example no video or audio file is made by a chat, and its two lengths are called variants) and "To change it later" in `side-homepage.md`.
- **The share picture's source** is in `side-homepage.md`, "A picture for link previews".

The side chat's working scripts (joining a voice to the video, retaking the video's pictures of the app, the stand-in preview, the share picture's page, the IPEN.Page sketches) are files of the private handoff page. They are working scripts, not part of the package.

## Where the details are

| For | Read |
|---|---|
| The owner's decisions, in order, in their words | `side-homepage.md`, the sections named after each message |
| What was built and why, file by file | `side-homepage.md`, "Built on the branch" and "Changed files" |
| The copy and the reasoning behind it | `side-homepage.md`, "Draft 3" and "Why PExEasy page" |
| The survey's numbers and how they are counted | `side-homepage.md`, "Evidence the copy rests on" |
| The published sentences behind each statement on other kinds of tool | `side-homepage-references.md` |
| The video: scenes, words, pictures, calls, checks | `side-homepage.md`, "Launch video" |
| The narration, its timing and the joining script | `side-homepage-narration.md` |
| Everything that changes after the testing pass | `side-homepage.md`, "To update after the testing pass" |

## Changed files of the branch

`_pkgdown.yml`, `pkgdown/index.md`, `pkgdown/extra.css`, `vignettes/articles/why.Rmd`, `pkgdown/assets/img/ipen-logo.svg`, `pkgdown/assets/img/ipen-mark.svg`, `pkgdown/assets/img/share-card.jpg`, and the four notes files (`side-homepage.md`, `side-homepage-references.md`, `side-homepage-narration.md`, this file). Nothing in `R/`, `src/`, `tests/`, `.github/`, `DESCRIPTION`, `NEWS.md` or the main chat's notes.
