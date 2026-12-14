# What is a paid AI assistant worth? A choice-based conjoint study

A choice-based conjoint study of AI assistant plans (ChatGPT, Gemini, Claude). It measures how much people value more usage, bundled extras and the brand itself, in euros per month, and how strongly a free plan pulls people away from paid ones.

**Status (13 November 2026): the design is final.** We field `design_price_level/`: 12 questions, free as one of the three price levels (EUR 0), one questionnaire for everyone, and no "free super plans". The alternatives we considered are kept in `archive/`.

**15 November 2026: the Google Form for the pilot is ready.** The survey has 13 choice questions: the 12 design questions plus one holdout question (Q13) that is left out of the model and used to check its predictions. `survey/` builds the form with one Apps Script; see `survey/README.md`.

**17 November 2026: the pilot is done and the survey is live.** The pilot did not change the choice questions, so the same form is used for the survey: the pilot text and feedback page were removed, and two profile questions were improved, by hand in Google Forms. The script was not changed; the differences are listed in `survey/README.md`. Pilot answers are kept in the data.

**28-30 November 2026: the survey is closed and the data are cleaned.** 53 answers were collected (15 to 28 November); after removing one double submission, **52 respondents** are analysed. The cleaning is described under "Data and cleaning".

**2-5 December 2026: the analysis is done.** `analysis/02_analysis.R` fits the models in R: multinomial logit, willingness to pay, holdout check, preference shares, mixed logit and segmentation. The main findings are under "Results"; `analysis/README.md` records every step and its results, and the figures are in `analysis/figures/`.

## Research questions

- How price-sensitive are people, and how much more attractive is a free plan than a paid one?
- What is each feature worth in euros per month: more usage, cloud storage, a streaming bundle?
- Is there a brand premium between the three assistants?
- Is a streaming bundle priced in line with what people value? Google charges students EUR 7.50 a month more to add YouTube Premium to its AI plan.
- Do people differ, and do groups such as heavy users, paying users or former free-trial users choose differently?

## The design

Every question shows three plans, one from each assistant, and the respondent picks one. A plan is described by four attributes with three levels each.

| Attribute | Levels | Why these levels |
|---|---|---|
| Assistant | ChatGPT / Gemini / Claude | The three main assistants; the part-worth captures brand value, including perceived quality and familiarity |
| Monthly price | EUR 0 / 7.99 / 20.99 | Free, a low-cost tier (ChatGPT Go costs about EUR 8) and about the regular price of a paid plan |
| Usage | 1x / 4x / 10x the free version | How providers describe limits; "EUR 0, 1x, nothing extra" is today's free tier |
| Included extras | Nothing extra / Cloud storage / Cloud storage + music & video streaming | Bundling, as in Google's offers; each level adds to the previous one |

**Restriction.** A free plan never has 10x usage or the streaming bundle. Such "free super plans" would win almost every question and teach us nothing. They are removed from the candidate plans before the design is built (Rao 2014, section 2.5.8). The cost in precision is small: the largest standard error at 80 respondents is 0.151, against 0.145 for the earlier unrestricted design.

**The 12 questions** come from a Bayesian D-optimal design (`idefix`), the best of 48 candidates. The chosen design:

- shows ChatGPT, Gemini and Claude once in every question, each 4 times in each position;
- has no plan that is the same assistant and worse on everything than another plan in its question;
- has 3 questions where one plan beats another on price, usage and extras but comes from a different assistant, which shows how strong brand loyalty is;
- has 7 free plans, one in each of 7 questions: 2 are today's free tier, the others add cloud storage, 4x usage, or both;
- does not show price equally often with each assistant (Claude appears at EUR 20.99 twice, ChatGPT five times). Efficient designs do this to keep choices balanced; the effects stay separable and the standard errors account for it.

Example (question 1):

| | Option A | Option B | Option C |
|---|---|---|---|
| Assistant | Gemini | Claude | ChatGPT |
| Price | EUR 20.99 / month | EUR 7.99 / month | Free (EUR 0) |
| Usage | 4x the free version | 10x the free version | Same as today's free version |
| Extras | Cloud storage + streaming | Cloud storage | Nothing extra |

The full questionnaire is in `design_price_level/output/04_questionnaire.txt`.

## Why this design

We compared the options below by simulation before deciding. The numbers come from the output files in this repo.

**Free as a price level, not a separate "stay free" answer.** The lecturer accepted EUR 0 as a price level and plans that do not exist today. Every answer then compares plans: with 80 respondents a medium-sized effect (Claude vs ChatGPT) is detected in 94% of simulations, against 71% when "I would keep using only the free versions" is a fourth answer, because about 37% of those answers say nothing about the paid plans. Part of that gap comes from assuming people differ a lot in how attractive staying free is. The model is the plain multinomial logit from the labs, with 8 parameters.

**12 questions, not 15.** Fifteen questions make standard errors about 9% smaller, which is worth roughly 20% more respondents, but with 40 to 60 respondents they detect medium effects only 2 to 4 points more often, which is within simulation noise. We chose the shorter survey. The 15-question design is in `archive/design_price_level_15q/`. Do not shorten it by deleting questions: each design is optimized as a whole.

**One questionnaire, no groups.** Splitting respondents into groups with different questions helps designs that need more questions than one person can answer. With four attributes of three levels the rotation design needs only 9 questions, and the L^MA design needs 27 (three groups of 9). Neither can be used here as it stands: the rotation design contains 5 forbidden free plans and the L^MA design 16. The L^MA design is also less precise than one D-optimal questionnaire and contains dominated and duplicate plans.

**Comparison of designs** (largest standard error among the part-worths with 80 respondents; lower is better):

| Design | Questions per person | Versions | Largest SE | Forbidden free plans |
|---|---|---|---|---|
| Rotation (orthogonal) | 9 | 1 | 0.151 | 5 |
| L^MA (27 questions in 3 blocks) | 9 | 3 | 0.163 | 16 |
| D-optimal | 9 | 1 | 0.182 | 0 |
| **D-optimal, chosen** | **12** | **1** | **0.151** | **0** |
| D-optimal | 15 | 1 | 0.130 | 0 |

**Robustness to wrong priors.** A D-optimal design depends on prior guesses of the part-worths. Re-evaluated under eight sets of "true" values (the prior itself, no effects, half or twice as strong, reversed brand order, a much stronger or weaker price effect, free valued as special), the chosen design has a lower D-error than the 9-question rotation design in all eight. Its largest standard error is higher than the rotation design's when the true effects are much weaker than assumed, where all standard errors are small anyway, and marginally when the brand order is reversed (`design_price_level/output/02_robustness.csv`).

## Sample size

A Monte Carlo simulation draws respondents with different part-worths, simulates their answers to the 12 questions and fits the models with `mlogit`: 200 repetitions per sample size for the multinomial logit, 30 for the mixed logit. "Detected" means significant at the 5% level.

| Respondents | Largest SE | Claude vs ChatGPT detected (medium effect) | Streaming bundle detected | 90% range of the streaming value |
|---|---|---|---|---|
| 40 | 0.205 | 69% | 88% | EUR 0.06 to 5.97 |
| 60 | 0.168 | 82% | 96% | EUR 0.55 to 5.26 |
| 80 | 0.144 | 94% | 100% | EUR 1.17 to 5.29 |
| 100 | 0.129 | 94% | 100% | EUR 1.31 to 4.61 |

- Price and 10x usage are detected in at least 95% of simulations already with 40 respondents.
- Small effects (0.2 on the logit scale, such as Gemini vs ChatGPT or cloud storage) are detected in only 20% to 49% of simulations. In the report that is a finding, "no clear difference", not a failure.
- The assumed value of the streaming bundle is EUR 2.86, so every sample size above can tell whether people value it below Google's EUR 7.50.
- About 28% of answers pick a free plan.
- The mixed logit can be estimated with 40 respondents or more, and it finds the medium effect more often (97% at 80 respondents).
- With 40 to 60 respondents, segments of 15 to 20 people are small, so segmentation results must be described cautiously.
- The likelihood-ratio test of price as a number rejected a straight line in 11% to 17% of simulations, even though the assumed price effect was a straight line. People differ a lot in price sensitivity, which the simple logit ignores; read that test together with the mixed logit.

## Planned analysis

All seven steps were carried out ("Results" below, details in `analysis/README.md`).

1. Descriptives: who answered, how often each level was chosen, how often a free plan was chosen.
2. Multinomial logit on Q1 to Q12, with a test for position effects and a test of price as a number against price as categories.
3. Holdout check: predicted shares of the three Q13 plans against the shares respondents really chose.
4. Willingness to pay per feature. If free turns out to be valued as special (Shampanier et al. 2007), euro values are computed from the step between EUR 7.99 and EUR 20.99 only; script 03 already reports this fallback.
5. Preference shares for market scenarios with bootstrap confidence intervals, for example today's three free tiers next to low-cost and regular plans, and a sensitivity chart.
6. Mixed logit for differences between people; individual part-worths compared across the profile groups.
7. Segmentation of respondents on their part-worths (PAM clustering, silhouette width), described with the profile questions.


## Survey protocol

- Levels and wording are frozen before launch; everyone gets the same 13 questions: Q1 to Q12 from the design and Q13, the holdout.
- Answers are recorded as option letters (positions), never as brand names, and every choice question is required.
- The question order is fixed and the same for everyone; the holdout comes last.
- Pilot with 3 to 5 people first; team members do not answer. The pilot did not change anything respondents see before or during the choices (introduction, the 13 tables, answer options, order), so the same form was used for the survey and the pilot answers are analysed with the others.
- There is no screening: students and workers both answer. Profile questions at the end are used to compare groups: assistants used in the last month, main assistant for study or work and for everyday use, current plans (select all: only free versions, full price, student discount, free through a student offer, trial or promotion, paid by a university or employer) and which plans, past free or discounted student plans, how often free limits are hit, studying / working / both / neither, field of study, degree (Bachelor's, Master's, PhD, other), age, gender.
- After the pilot, two profile questions were changed by hand in Google Forms: the degree years were merged into one option per degree, and the current plan question became a select-all question, because a single answer could not record a free student plan or two plans of different kinds. Answers given before the change are recoded by rules applied to everyone, never by editing single answers (`survey/README.md`).

**Data format.** One row per option shown: `resp.id, ques, alt, assistant, price, usage, extras, price.num, choice`. Step 1 of `analysis/02_analysis.R` builds it from the chosen options in `data/clean/choices.csv` (`Q1 ... Q12`) and the design, and saves it as `data/clean/cbc_long.csv`. `Q13` is kept apart for the holdout check.

## Data and cleaning

The Google Forms export is cleaned in Python (pandas) by `analysis/01_clean_data.py`. Run it from the repository root: `python analysis/01_clean_data.py`. The raw file is never edited by hand. It is not in this repository (see **Privacy** below), so the cleaning step can only be rerun by the team; the analysis runs from the public cleaned files.

**Input.** `data/raw/responses.csv`: the CSV downloaded from Google Forms, 53 answers and 34 columns. Kept on the team's computers only.

**Steps.**

1. Read every column as text; remove the spaces at the end of two column titles; drop the 8 untitled columns, which hold the answers to the pilot feedback page deleted on 17 November.
2. Give every column a short name (`Q1` to `Q13`, `plan_now`, `degree`, `age`, ...).
3. Note the survey period (15 to 28 November), then drop the timestamp.
4. Remove one double submission: two answers identical in all 25 questions (13 choices and 12 profile questions), sent one day apart; the first is kept. Among all other pairs of respondents, at most 6 of the 12 profile answers match. Respondents are numbered 1 to 52 (`resp.id`).
5. Choices: Option A / B / C become 1 / 2 / 3.
6. Recode the old wording of the 7 pilot answers, with one rule for every row: the degree years become Bachelor's or Master's ("Single-cycle degree" becomes Other), and the old plan answers become the matching new options (`survey/README.md`).
7. Give each plan one name: the Google options were renamed after the pilot ("Google AI Plus" became "Google AI Plus (Gemini)"), so " (Gemini)" is removed.
8. Multi-select questions: one 0/1 column per option analysed (`plan_...`, `used_chatgpt`, `used_gemini`, `used_claude`).
9. Has-a-plan rule: a person has a plan if any answer says so: a plan ticked in the current plan question, a plan named in the follow-up question, or a student plan "still active". 22 people ticked "I only use free versions", but 12 of them also reported a plan elsewhere; after the rule, 42 have a plan and 10 use free versions only.
10. `age` as a number; `student` = 1 for "Studying" or "Both studying and working"; field and degree are left empty for non-students (5 non-students had answered them anyway, probably with a past degree).
11. Save the files below: two public files and one private file with all columns.

**Output.**

| File | Rows | What it contains |
|---|---|---|
| `data/clean/choices.csv` | 52, one per respondent | `resp.id` and `Q1` to `Q12`: the option chosen in each design question (1 = A, 2 = B, 3 = C). The input of step 1 of `analysis/02_analysis.R`. |
| `data/clean/respondents_clean.csv` | 52, one per respondent | `resp.id`; `Q1` to `Q13` (1/2/3, Q13 is the holdout); the profile answers with short names (`main_study_work`, `main_everyday`, `plan_now`, `past_student_plan`, `hit_limit`, `status`); and the columns built in steps 8 to 10: `plan_free_only`, `plan_full_price`, `plan_student_discount`, `plan_free_offer`, `plan_employer`, `used_chatgpt`, `used_gemini`, `used_claude`, `has_plan`, `student`. Used for the holdout check, the descriptives and the comparisons between groups. |
| `data/private/respondents_private.csv` | 52, one per respondent | Not in this repository. The same file with all columns, including `age`, `gender`, `field`, `degree` and the free-text answers `used_last_month` and `plan_which`. |

**Privacy.** The repository is public, so it holds no data that could identify a respondent: the raw export (with submission times) and the columns `age`, `gender`, `field`, `degree`, `used_last_month` and `plan_which` stay on the team's computers (`data/raw/` and `data/private/` are in `.gitignore`). None of these columns is used in a model or a test; age, gender and degree only describe the sample. `analysis/02_analysis.R` runs without them and adds them when the private file is present, so every result can be reproduced from this repository except those descriptive counts. `analysis/make_public_data.py` makes the public file from the private one (the same step runs at the end of `01_clean_data.py`); the list of removed columns and the reasons are at its top.

**The sample.** 52 respondents: 35 students (29 studying, 6 also working), 14 working, 3 neither; 33 men and 19 women; age 20 to 35 (mean 24.6). 42 have some AI plan and 10 use free versions only.

## Results

Full results, tests and caveats: `analysis/README.md`. Reference plan: ChatGPT, free, 1x usage, nothing extra. Euro values are willingness to pay per month from the multinomial logit with price as a number, with 95% intervals.

**The model.** No position effect (p = 0.11) and a straight-line price effect is enough (p = 0.16), so the main model is a multinomial logit without intercepts. McFadden R2 = 0.24. Leaving out the 7 pilot respondents changes no sign or significance. **Holdout check:** for Q13, which was not used to fit the model, predicted and actual shares differ by 5.2 percentage points on average (predicted 6% / 66% / 28%, chosen 8% / 58% / 35%; p = 0.48).

**1. Price and free.** Price is by far the strongest attribute: utility drops by about 0.16 to 0.18 per euro, almost the same from free to EUR 7.99 as from EUR 7.99 to EUR 20.99, so there is no sign that "free" is valued as special. A third of all answers chose a free plan. In a market like today's (three free tiers, a low-cost plan, three regular plans), about three quarters would stay free (71% in the mixed logit); the low-cost plan (EUR 7.99, 4x usage) is the most attractive paid plan, with 12.8%.

**2. What features are worth.** 10x usage: EUR 8.56 (7.19 to 9.96); 4x usage: EUR 4.77 (3.39 to 6.15); cloud storage + streaming: EUR 4.25 (2.82 to 5.66); cloud storage alone: EUR 0.87, not different from zero. Usage is what people pay for.

**3. Brand.** Claude > ChatGPT > Gemini, but the differences are small next to usage: Claude is worth about EUR 2.34 a month more than Gemini (95% interval 0.95 to 3.77; p < 0.001). In the multinomial logit neither differs significantly from ChatGPT; in the mixed logit Claude does (p = 0.010).

**4. The streaming bundle.** Adding streaming to cloud storage is worth **EUR 3.38 (1.71 to 4.97)**, about half of the EUR 7.50 Google charges; none of 10,000 simulation draws reaches EUR 7.50. Still, among the EUR 20.99 plans Google's bundle has the highest share (5.3%; 7.9% in the mixed logit), because streaming more than makes up for the weaker brand; without streaming its share would halve, and at EUR 7.99 it would rise to about 30%.

**5. Differences between people.** Preferences differ significantly (mixed logit, p < 0.001), most of all on price and brand; almost everyone values more usage and streaming positively. Recent users of Claude or Gemini value that brand more. **Students are less price-sensitive than non-students** (p = 0.042): in the sample they hit free usage limits more often and more often pay for a plan themselves, while non-students more often have a plan paid by their employer. Having a plan makes no significant difference (only 10 respondents use free versions only). Clustering the individual part-worths gives no strong segment structure (silhouette width 0.16); the two-group solution, reported as two tendencies, separates **usage seekers** (26, mostly students; 10x usage worth about EUR 11.67) from **price-sensitive** respondents (26, most non-students; about EUR 4.60). The streaming bundle is worth less than EUR 7.50 in both.

## Limitations

- **Convenience sample**, mostly students; results are not representative of all users.
- **Stated choices.** The outputs are preference shares, not market shares.
- **Some plans do not exist today**, such as a free plan with 4x usage; the introduction tells respondents so.
- **Only three prices, one of them zero.** A special value of "free" cannot be separated from a curved price effect, and values between EUR 7.99 and 20.99 rest on a straight-line assumption.
- **Main effects only.** Interactions, such as streaming being worth more with one assistant, are not estimated.
- **Brand mixes several things**: perceived quality, familiarity and the name itself.
- **Profile answers were sometimes inconsistent**, for example "I only use free versions" together with a paid plan; they were resolved with one rule for everyone (has-a-plan rule), but the kind of plan is unknown for 4 people.
- **The mixed logit with correlated part-worths** (44 parameters from 52 respondents) was not stable across simulation draws; the uncorrelated model is used, and only correlations between levels of the same attribute are reported.
- **Normal distributions for the part-worths** put about 8% of respondents at a positive part-worth for EUR 7.99 against free, an artifact of the normal shape.
- **Preference shares** from the multinomial logit overstate similar alternatives such as the three free tiers (independence of irrelevant alternatives), and the bootstrap intervals, which resample choice tasks rather than respondents, are probably somewhat too narrow.
- **The two tendencies are weak** (silhouette width 0.16) and groups are small; group and tendency comparisons are indicative.
- **Usage is a label.** "4x the free version" means different things to different people; we measure the value of the label firms actually use.

## Repository

| File / folder | What it is |
|---|---|
| `design_price_level/` | **The final design**: scripts and results |
| `survey/` | The Google Form: question images, the Apps Script that builds the form, the pilot, and the changes made by hand after it |
| `data/raw/`, `data/private/` | Not in the repository: the Google Forms export and the full cleaned file, kept on the team's computers (see Privacy) |
| `data/clean/` | The cleaned data: `choices.csv`, `respondents_clean.csv` and `cbc_long.csv` (long format for the models) |
| `analysis/` | `01_clean_data.py` (data cleaning), `make_public_data.py` (the public respondent file), `02_analysis.R` (the models), `README.md` (every step and its results), `figures/` |
| `archive/` | Designs we considered and did not field (see `archive/README.md`) |
| `install_packages.R` | Installs the R packages (run once) |
| `references/sources.md` | Price sources and literature |
| `AI_usage_log.md` | Record of how AI assistance was used |

Scripts in `design_price_level/`:

| Script | What it does | Runtime |
|---|---|---|
| `00_settings_and_helpers.R` | Attributes, levels, restriction, prior guesses and helper functions; sourced by the other scripts | - |
| `01_compare_designs.R` | Builds the rotation, L^MA and D-optimal designs and compares their precision | 1-3 min |
| `02_choose_design.R` | Picks the best of 48 D-optimal designs, balances assistant by position, checks robustness | 2-4 min |
| `03_sample_size_simulation.R` | Monte Carlo simulation of precision and power for 40 to 100 respondents | 10-20 min |
| `04_print_questionnaire.R` | Prints the 12 questions in readable form | seconds |

To reproduce the analysis: run `analysis/02_analysis.R` with the repository root as working directory (packages `mlogit`, `MASS`, `parallel`, `cluster`; see `analysis/README.md`). It uses the public cleaned files in `data/clean/`; `python analysis/01_clean_data.py` recreates them but needs the raw export, which is not public.

To reproduce the design: run `install_packages.R`, set the working directory to `design_price_level/`, then run scripts 01 to 04 in order. Seeds are fixed; every output was reproduced exactly from a clean copy on 13 November 2026 with R 4.3.3, support.CEs 0.7.0, idefix 1.1.0 and mlogit 2.0.0.

## References

- Aizaki, H. (2012). Basic functions for supporting an implementation of choice experiments in R. *Journal of Statistical Software*, 50(Code Snippet 2).
- Bansak, K., Hainmueller, J., Hopkins, D. J., & Yamamoto, T. (2018). The number of choice tasks and survey satisficing in conjoint experiments. *Political Analysis*, 26(1).
- Chapman, C., & Feit, E. M. (2019). *R for Marketing Research and Analytics* (2nd ed.). Springer.
- Croissant, Y. (2020). Estimation of random utility models in R: The mlogit package. *Journal of Statistical Software*, 95(11).
- Johnson, R. M., & Orme, B. K. (1996). How many questions should you ask in choice-based conjoint studies? Sawtooth Software Research Paper Series.
- Louviere, J. J., Hensher, D. A., & Swait, J. D. (2000). *Stated Choice Methods: Analysis and Applications*. Cambridge University Press.
- Rao, V. R. (2014). *Applied Conjoint Analysis*. Springer.
- Shampanier, K., Mazar, N., & Ariely, D. (2007). Zero as a special price: The true value of free products. *Marketing Science*, 26(6).
- Traets, F., Sanchez, D. G., & Vandebroek, M. (2020). Generating optimal designs for discrete choice experiments in R: The idefix package. *Journal of Statistical Software*, 96(3).