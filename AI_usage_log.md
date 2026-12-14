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

## 16-24 November 2026
- **Report draft.** A team member drafted the report in LaTeX (Overleaf) with Claude's support: Claude proposed the structure, following the four sections required by the project guidelines; wrote a first version of the introduction, the methodology and the limitations, condensed from `README.md` and the team document; generated the questionnaire appendix from the design file; summarised this log for the AI declaration; and left marked placeholders for the results, interpretation and managerial implications. Claude then checked the draft against the repository outputs, the guidelines and the course slides, and corrected an unsupported claim, a citation and the robustness paragraph. After the pilot, Claude updated the pilot paragraph and the introduction in the appendix. The team member provided the pilot results and the final wording of the form, reviewed the draft and made the changes in Overleaf. The content decisions were made by the team.

## 29-30 November 2026
- **Data cleaning.** A team member wrote the cleaning script `analysis/01_clean_data.py`, step by step, with Claude's support: Claude explained the pandas functions used (reading, renaming, `duplicated`, `replace`, `str.contains`, `concat`, `max(axis=1)`) and suggested code for each step when asked. The team member reviewed, ran and assembled the code. The decisions were made by the team.
- **Documentation.** Claude drafted the "Data and cleaning" section of `README.md`, the updates to `survey/README.md` and the changes to the team document, which the team reviewed.

## 2-5 December 2026
- **Analysis.** A team member built `analysis/02_analysis.R` step by step with Claude's support, following the course scripts on the multinomial logit, mixed logit and segmentation (provided to Claude). Claude proposed the code for each step and explained the methods; the team member ran every step, checked the output, reported errors (unique task ids for `dfidx`, rounding a data frame with a text column, a warning in the holdout test), which Claude fixed, and asked for the reasoning behind each model choice.
- **Additions to the course methods**, suggested by Claude: share chosen when shown in the descriptives, McFadden R2 by hand, Claude vs Gemini comparison, Krinsky-Robb intervals for willingness to pay, a sensitivity chart limited to paid prices, a stability check of the mixed logit with 200 Halton draws, Euclidean distance for clustering the part-worths, and saving the figures.
- **Interpretation.** Claude interpreted each output. The stability check showed that an earlier interpretation of the correlated mixed logit did not hold; it was withdrawn and the uncorrelated model was used. The explanation of why students are less price-sensitive than non-students came from the team member; Claude checked it against the profile answers.
- **Decisions.** Made by the team member: two segments for now and which mentions of the course material to keep (both left as open points for the team), and the structure of the documentation.
- **Documentation.** At the team member's request, Claude drafted `analysis/README.md` from the outputs, checked the final script against it, and drafted the updates to `README.md` and this entry; the team member reviewed and edited them.

## 5 December 2026
- **Report update.** A team member updated the LaTeX report with Claude's support. Claude compared the draft with the repository and the project guidelines, proposed a plan of changes (direct edits for the methodology, limitations and declaration; tracked changes for the results, interpretation and implications so the team could review them), and drafted the LaTeX section by section from the numbers in `analysis/README.md` and the R output. The team member pasted each part into Overleaf, asked for changes (table layout, float placement, the silhouette figure) and added their own explanation of why students are less price-sensitive, which Claude worked into the interpretation as an interpretation, not a causal result.
- **Additional checks.** Claude proposed three short R additions (willingness to pay between two levels with intervals, exact intervals of the observed holdout shares, the main model without the pilot respondents) and the matching README text; the team member ran them, added them to `analysis/02_analysis.R` and pushed. Claude also revised the code of the silhouette figure (y-axis from 0, visible 0.5 line, points only).
- **Decisions.** Made by the team: Google as the point of view of the managerial implications, removing course references, and keeping two segments for now (open point).

## 6-9 December 2026
- **Report review.** Claude checked the report draft against the repository outputs and proposed corrections with replacement text: the likelihood-ratio statistic of the mixed logit (109.0 with the reported 200-draw model instead of 115.7 from the 40-draw model), the ratio of the low-cost plan's share (2.4, not 2.5), softer wording for the student result, the description of free plans in the design (including Google's student offer), clearer wording on the number of questions and on Claude's raw share, and new captions for Figures 1 and 2. On request, Claude explained sections of the report (robustness to the prior, segmentation, mixed logit, the figures) and drew a map of the two segments to support the team's decision on the number of segments. The team decided which corrections to apply.
- **Script changes.** Claude proposed additions to `analysis/02_analysis.R`, which were added to the script: `share_by_brand()`, which shows that with the same plans and no brand differences Claude would still get 39.2% of the choices (its raw share is 44.6%); `lrtest(m2, m2.mixed.b)` for the test reported in the report; two-line price labels so that the sensitivity chart shows "EUR 20.99 (current)"; and a redrawn figure of the mixed-logit distributions with readable titles. Claude checked the changes, ran the whole script on the repository data, regenerated the two figures and updated `analysis/README.md`.
- **Privacy.** Before the repository was kept public, Claude checked which respondent columns the analysis uses and how identifying the rest are (with 52 respondents, even age brackets with gender and degree single out several people), and proposed publishing the cleaned data without age, gender, field, degree and the free-text answers. Claude changed `analysis/01_clean_data.py` to write a public and a private file, made `analysis/02_analysis.R` run without the private columns, ran both scripts to check that every result stays the same, updated the READMEs and `.gitignore`, and wrote the steps for removing the raw data from the git history. The team decided which data to publish.

## 11 December 2026
- **Public data script.** After the team removed the personal data from the repository history, Claude wrote `analysis/make_public_data.py`, which makes the public respondent file from the private one, so the step is documented and anyone in the team can repeat it; `01_clean_data.py` now uses the same function. Claude checked that both give a file identical to the one in the repository and updated `README.md` and `.gitignore`.

## 12 December 2026
- **Map of the two tendencies.** At the team's request, Claude added step 9c to `analysis/02_analysis.R`, which draws `analysis/figures/tendencies_map.png` (the respondents on their part-worths, coloured by tendency, with the group centres and the respondents closer to the other group), with the labels the team asked for. Claude ran the script to check the figure and corrected the description of the silhouette plot in `analysis/README.md` (the 4 respondents with negative widths are 3 in A and 1 in B).

## 13-14 December 2026
- **Documentation.** At the team's request, Claude updated `analysis/README.md` and `README.md` to call the two groups tendencies, as in the report, and removed the number of segments from the open points, since the team has decided it.
- **Map of the two tendencies.** At the team's request, Claude changed step 9c of `analysis/02_analysis.R` so that the respondents closer to the other group are circled in both panels of the map, not only in panel (a).
