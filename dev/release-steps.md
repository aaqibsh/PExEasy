# The owner's steps at the release

What only the owner can do for version 1.0.0, in order, after the testing
pass, the trial and the pilot (MASTER.md, section 2). Claude prepares the
rest and does each step it can as the owner says.

1. **Names and description (T18).** The authors' names for DESCRIPTION,
   the citation and the paper, and the one-paragraph description for the
   website and GitHub. Claude puts them in.
2. **Excel and Word (T11), the phone (T14).** Before the release: one live
   workbook in Excel (a Markov example: change an input, press F9 on Live
   DSA and Live PSA; a simulation's .xlsm: allow macros, run the macro) and
   one report in Word; the website on a phone.
3. **The release on GitHub with a DOI (T20).** On GitHub: Settings, then
   Integrations, connect Zenodo (https://zenodo.org, sign in with GitHub)
   and switch the repository on there; then Claude drafts the release notes
   from NEWS.md, and the owner publishes the release v1.0.0 on GitHub.
   Zenodo then gives the DOI, which Claude adds to the citation, the README
   and the website.
4. **R-universe (T21).** Create a public repository on GitHub named
   `aaqibsh.r-universe.dev` holding one file, `packages.json`:

   ```json
   [
     {
       "package": "PExEasy",
       "url": "https://github.com/aaqibsh/PExEasy"
     }
   ]
   ```

   Then install the R-universe app on the account
   (https://github.com/apps/r-universe/installations/new). Within an hour
   R-universe builds PExEasy for Linux, Windows and macOS, and anyone can
   install it with
   `install.packages("PExEasy", repos = "https://aaqibsh.r-universe.dev")`;
   Claude then adds that line to the README and the website.
5. **The mails (T22, T26).** The drafts in [reports/](reports/README.md),
   all at once.
6. **After the release.** The paper (104, the draft in
   [paper/](paper/paper.md)), which cites the DOI; GitHub's "forked from"
   label (T25) is already gone, and visits are counted by Cloudflare (T24,
   D161).
