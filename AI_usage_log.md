# AI usage log

**Tool:** Claude (Anthropic)

## 8 November 2026
- **Background reading.** Read the project brief, reference R scripts and Rao (2014) to summarise the requirements and the methods available.
- **Market research.** Web searches for current Italian prices, plan features and market shares, used to set realistic levels.
- **R code.** Wrote the design scripts, building on reference code for support.CEs, idefix and mlogit:
  - comparing experimental designs
  - choosing a 12-question D-optimal design
  - simulating the sample size
  - printing the questionnaire

## 12 November 2026
- **Design revision.** After feedback on the first design, compared the options (EUR 0 as a price level instead of a separate free option, three or four price levels, splitting respondents into groups) and recommended one 12-question D-optimal questionnaire.
- **R code.** Updated the design scripts to the new levels (EUR 0 / 7.99 / 20.99, usage 1x / 4x / 10x, no separate free option), added the L^MA design to the comparison, and reran all scripts.
- **Documentation.** Updated `README.md`, `references/sources.md` and the project explainer to match.
- **Review.** Reviewed the design choices, scripts and documentation. Added a robustness check of the chosen design against wrong prior guesses, raised the simulation from 40 to 200 repetitions (10 to 30 for the mixed logit), added willingness to pay from the paid price range, and rewrote the README with literature references.
- **Two candidate designs.** Prepared two self-contained versions: `design_price_level/` (EUR 0 as a price level, with implausible free plans removed from the candidate set) and `design_free_option/` (three paid plans plus a fixed "stay free" option). Reran the design comparison, robustness check and sample-size simulation for both and updated the README.
- **15-question variants.** Built and simulated a 15-question design for each version (`design_price_level_15q/`, `design_free_option_15q/`) to compare with 12 questions at realistic sample sizes, and added the comparison to the README.
- **Team document.** Wrote an explainer for the team describing both options, the simulation results and the open decisions.

## 13 November 2026
- **Review.** Reran every script from a clean copy and checked that all outputs and every number in the README match.
- **Advice on the open decisions.** Compared the two designs and 12 against 15 questions in light of the lecturer's feedback, with literature on how many choice questions respondents can answer.
- **Final design.** After the team chose EUR 0 as a price level, 12 questions, one questionnaire and the restriction on free plans: moved the other designs to `archive/`, updated the questionnaire introduction and reran script 04, rewrote the README around the final design, and updated `references/sources.md` and the team document.

## 15 November 2026
- **Google Form.** Wrote `survey/make_survey_assets.py`, which renders the choice questions as images from the frozen questionnaire table, and `survey/create_google_form.gs`, a Google Apps Script that builds the form (introduction, 13 required choice questions answered as Option A/B/C, profile questions, a pilot feedback page) and its response spreadsheet.
- **Holdout question.** After the team decided on 13 questions, proposed the holdout plans (Q13: today's free tier, a low-cost plan and a regular plan with streaming), checked that it respects the restriction on free plans, is not identical to a design question and is not a no-brainer under the prior guesses, and added it to the form.
- **Profile questions.** Drafted the wording and answer options of the profile questions listed in the README, and the pilot feedback questions.
- **Check.** Checked that every plan in Q1 to Q12 matches `02_chosen_design_12q.csv` and that no free plan breaks the restriction.
- **Documentation.** Added `survey/README.md` and updated `README.md` (status, survey protocol, holdout step in the planned analysis).

## 29-30 November 2026
- **Data cleaning.** A team member wrote the cleaning script `analysis/01_clean_data.py`, step by step, with Claude's support: Claude explained the pandas functions used (reading, renaming, `duplicated`, `replace`, `str.contains`, `concat`, `max(axis=1)`) and suggested code for each step when asked. The team member reviewed, ran and assembled the code. The decisions were made by the team.
- **Documentation.** Claude drafted the "Data and cleaning" section of `README.md`, the updates to `survey/README.md` and the changes to the team document, which the team reviewed.