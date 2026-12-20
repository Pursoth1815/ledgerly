---
name: privacy-check
description: Check uncommitted changes for the owner's private SMS details before a commit, push or canvas publish. Use for /privacy-check, "privacy check", or before any commit.
---

# Privacy check

Run before committing, while the changes are **not committed yet**, and again before each push or canvas publish.

1. From the repo root: `python3 -I private-sms/compare.py`
2. Check that "added lines" is not 0. If it is 0, the check saw nothing: stop and say so.
3. If it stops on a number match:
   - Layout numbers (such as 500 from `w500`, or the golden screen size 1080 × 2340), Drift's generated `_column_N` names, and amounts already in the repo are accepted.
   - A made-up number that matches a real one: change the made-up number and run again.
4. Read its list of new private words, and say whether each is safe (made up) or must be removed.
5. It skips PNGs: open any new or changed images and check them by eye.
6. It reads only the SMS files. Also run `private-sms/.pdfenv/bin/python -I private-sms/pdfcheck.py`: it checks the same new lines against the numbers in the ticket PDFs (read in place, never copied) and prints `matches {}` when clean. A match that is only part of a longer amount is accepted.

Report: pass or fail, what was found, and what was changed.

Rules: never print, copy or quote the private SMS or their names, digits, amounts or links. Never run `git clean -x`. Never commit anything from `private-sms/`.
