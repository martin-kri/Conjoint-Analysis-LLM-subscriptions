# Analysis

This folder holds the analysis of the survey: `01_clean_data.py` (data cleaning, see the main README, "Data and cleaning") and `02_analysis.R` (the models). This file records what each step of `02_analysis.R` does, why, and what came out, as the basis for the Results and Interpretation sections of the report.

**How to run.** Open the repository as an RStudio project (the working directory must be the repository root) and run `analysis/02_analysis.R` from the top. It needs the packages `mlogit`, `MASS`, `parallel` and `cluster`, and `BootCI.predict.mnl.R` (bootstrap intervals for preference shares) saved in `analysis/`. The functions `predict.mnl`, `sensitivity.mnl` and `predict.mixed.mnl` are adapted from Chapman & Feit (2019); `BootCI.predict.mnl.R` comes from the material of the course this project was made for. Results below are from R 4.5.1 and mlogit (built under R 4.5.3).

**Figures** are saved to `analysis/figures/`: sensitivity chart (step 6), heterogeneity of the part-worths (step 7), EUR 20.99 part-worth by plan (step 8b), silhouette width by number of clusters, silhouette plot of the 2 segments and a map of the two tendencies (`tendencies_map.png`) (step 9).

**The logic of the analysis.**

| Steps | Question | Model |
|---|---|---|
| 1-2 | What data do we have? | none: data preparation and description |
| 3 | What form should the model take: which variables, coded how? | multinomial logit (MNL): one set of part-worths for everyone |
| 4-6 | What does the *average* respondent value, in euros and in market shares? | the MNL chosen in step 3 |
| 7-8 | How much do people *differ*, and do groups differ? | mixed MNL: each respondent has their own part-worths |
| 9 | Which groups of respondents with similar preferences exist? | clustering of the individual part-worths from step 8 |

Reference plan throughout: **ChatGPT, free (EUR 0), 1x usage, nothing extra**. A positive part-worth means more attractive than the reference level, a negative one less.

---

## Step 1: data in long format

**What.** `mlogit` needs one row per option shown, with `choice = 1` on the option picked. We join `data/clean/choices.csv` (the option each respondent chose, 1 = A, 2 = B, 3 = C) with the design `design_price_level/output/02_chosen_design_12q.csv` (which plan was behind each option).

**Result.** 52 respondents x 12 questions x 3 options = 1,872 rows; exactly one choice per question; no missing values. Saved as `data/clean/cbc_long.csv`. Q13 (the holdout) is not in this data; it is used only in step 5.

`cbc_long.csv` keeps `ques` as the question number in the survey (1 to 12); the renumbering for the models is done at the start of step 3.

## Step 2: descriptives

**What.** How often each level was chosen (`xtabs`) and, because the design does not show every level equally often (EUR 7.99 appears 936 times, EUR 20.99 572 times), the share chosen *when shown*. Then who answered.

**Choices** (share chosen when shown):

| Attribute | Levels |
|---|---|
| Assistant | ChatGPT 28.7%, Gemini 26.8%, Claude 44.6% |
| Price | free 56.6%, EUR 7.99 37.0%, EUR 20.99 12.6% |
| Usage | 1x 30.6%, 4x 34.5%, 10x 35.0% |
| Extras | nothing 36.2%, cloud storage 31.7%, storage + streaming 31.6% |
| Position | A 23.2%, B 43.8%, C 33.0% |

- 33.0% of all answers chose a free plan (the simulation assumed about 28%).
- Usage and extras look flat, and streaming even below "nothing extra". These raw shares mix attributes: plans with more extras were often also the expensive ones. Only the model separates the effects (step 3).
- Option B was chosen most. Each assistant appears 4 times in each position, so this is not a brand effect; step 3 tests whether position matters.

**Sample.** 52 respondents (15-28 November 2026): 29 studying, 6 studying and working, 14 working, 3 neither; 33 men, 19 women; age 20 to 35 (median 24, mean 24.6). Degree (students): 13 Bachelor's, 21 Master's, 1 other. (Gender, age and degree are not in the public data; the script prints them only when the private file is present.) **42 have some AI plan, 10 use free versions only**: a sample of heavy users. Used in the last month: ChatGPT 34, Claude 33, Gemini 30. Main assistant for study or work: Claude 18, ChatGPT 15, Gemini 11, Copilot 4, other 2, none 2. Hitting the free usage limit: often 14, sometimes 17, never 8, do not use free versions 13.

## Step 3: the multinomial logit, what form the model takes

**Question.** What does the average respondent value? The MNL assumes everyone has the same part-worths. This step settles the form of the model that steps 4 to 6 build on.

**Data for the models.** `dfidx` needs a unique id for every choice task, so `ques` is renumbered 1 to 624 (respondent x question); the question number in the survey is kept in `qnum`.

**What.** Three models:

- **m1** with intercepts (constants for positions B and C);
- **m2** without intercepts (`| -1`), price as three categories;
- **m3** without intercepts, price as a number (EUR per month).

**Tests.**

- **Position:** `lrtest(m2, m1)`: chi2 = 4.50, df = 2, **p = 0.105**. The intercepts are not needed; option B's high share in step 2 came from the plans shown in position B, not from the position. **m2 is the main model.**
- **Price as a straight line:** `lrtest(m3, m2)`: chi2 = 2.00, df = 1, **p = 0.157**. A linear price effect is enough. In m2 the drop is about -0.18 utility per euro from free to EUR 7.99 and -0.16 per euro from EUR 7.99 to EUR 20.99: almost the same slope, so **no sign that "free" is valued as special** (Shampanier et al. 2007). m3 can be used for willingness to pay.

**Main model m2:**

| Part-worth | Estimate | SE | p |
|---|---|---|---|
| Gemini (vs ChatGPT) | -0.217 | 0.127 | 0.088 |
| Claude (vs ChatGPT) | +0.174 | 0.107 | 0.102 |
| EUR 7.99 (vs free) | -1.459 | 0.139 | < 0.001 |
| EUR 20.99 (vs free) | -3.478 | 0.249 | < 0.001 |
| 4x usage (vs 1x) | +0.794 | 0.125 | < 0.001 |
| 10x usage (vs 1x) | +1.447 | 0.155 | < 0.001 |
| Cloud storage (vs nothing) | +0.133 | 0.107 | 0.216 |
| Storage + streaming (vs nothing) | +0.705 | 0.136 | < 0.001 |

m3: price = -0.1648 per euro (SE 0.0120); the other part-worths are almost the same as in m2.

**Fit.** McFadden R2 (computed by hand for the models without intercepts, null model = each option 1/3): m1 0.246, m2 0.242, m3 0.241. Good for a choice model.

**Brands.** With Gemini as the reference (same model): **Claude vs Gemini +0.391, p < 0.001**; ChatGPT vs Gemini +0.217, p = 0.088. Ranking Claude > ChatGPT > Gemini, but only the gap between Claude and Gemini is clear.

**Without the pilot.** The 7 pilot respondents (`resp.id` 1 to 7, the first rows of the export, 15 to 17 November) answered the same 13 choice questions as everyone else. Re-estimating m2 without them:

| Part-worth | All 52 | Without pilot (45) | p, all | p, without pilot |
|---|---|---|---|---|
| Gemini (vs ChatGPT) | -0.217 | -0.155 | 0.088 | 0.263 |
| Claude (vs ChatGPT) | +0.174 | +0.221 | 0.102 | 0.058 |
| EUR 7.99 (vs free) | -1.459 | -1.498 | < 0.001 | < 0.001 |
| EUR 20.99 (vs free) | -3.478 | -3.653 | < 0.001 | < 0.001 |
| 4x usage (vs 1x) | +0.794 | +0.818 | < 0.001 | < 0.001 |
| 10x usage (vs 1x) | +1.447 | +1.399 | < 0.001 | < 0.001 |
| Cloud storage (vs nothing) | +0.133 | +0.142 | 0.216 | 0.221 |
| Storage + streaming (vs nothing) | +0.705 | +0.688 | < 0.001 | < 0.001 |

All part-worths keep their sign and their significance at the 5% level; the brand estimates move most, as expected for the least precise ones. Keeping the pilot answers does not change the conclusions.

**Findings.**

- Price matters most, then usage, then the streaming bundle. Cloud storage alone adds nothing measurable; the value of the bundle comes from streaming.
- Brand effects are much smaller than the raw shares in step 2 suggested (Claude chosen 44.6%). Most of Claude's raw share came from appearing in attractive plans (Claude was at EUR 20.99 only twice, ChatGPT five times, and free three times, the others twice). With the same plans but both brand part-worths set to zero, m2 still gives Claude 39.2% of the choices (`share_by_brand()`); the brand adds about five points. This shows why the model is needed.

## Step 4: willingness to pay

**What.** WTP = -(part-worth of the level) / (price coefficient), from m3, in EUR per month compared with the reference level. (A positive value means people would pay that much more per month for the level; a negative value, that the level would have to be that much cheaper.) 95% intervals by drawing 10,000 coefficient sets from the estimated distribution of the m3 coefficients (Krinsky-Robb, `mvrnorm`).

| Level (vs reference) | WTP (EUR/month) | 95% interval |
|---|---|---|
| 10x usage | 8.56 | 7.19 to 9.96 |
| 4x usage | 4.77 | 3.39 to 6.15 |
| Storage + streaming | 4.25 | 2.82 to 5.66 |
| Cloud storage | 0.87 | -0.39 to 2.18 |
| Claude (vs ChatGPT) | 1.06 | -0.19 to 2.36 |
| Gemini (vs ChatGPT) | -1.28 | -2.83 to 0.23 |

Differences between two levels (same draws):

| Difference | WTP (EUR/month) | 95% interval |
|---|---|---|
| 10x instead of 4x usage | 3.79 | 2.30 to 5.25 |
| Storage + streaming instead of storage only | 3.38 | 1.71 to 4.97 |
| Claude instead of Gemini | 2.34 | 0.95 to 3.77 |

**Findings.**

- **Usage is what people pay for:** 10x usage is worth about EUR 8.56 a month, more than a low-cost plan (about EUR 8) but far below a regular plan (EUR 20.99). From 4x to 10x adds EUR 3.79 (2.30 to 5.25): usage still pays off at the top, but each step is worth less.
- **Streaming bundle vs Google's EUR 7.50:** adding streaming to cloud storage is worth **EUR 3.38 (95% interval 1.71 to 4.97)**; in none of the 10,000 draws does it reach EUR 7.50. In this sample, the EUR 7.50 Google charges students to add YouTube Premium is about twice what the bundle is worth to them.
- Claude's premium over Gemini is EUR 2.34 a month (0.95 to 3.77); clearly above zero, but small next to usage.
- **Robustness (README fallback):** using only the price step EUR 7.99 to EUR 20.99, the values are 5% to 9% higher (10x usage 9.32, streaming 4.54, Claude 1.12, Gemini -1.40); all conclusions stay the same.

## Step 5: holdout check

**What.** Q13 was answered by everyone but not used to fit the model. `predict.mnl` predicts the shares of its three plans; we compare them with the shares actually chosen.

| Q13 option | Predicted (m2) | Predicted (m3) | Actually chosen |
|---|---|---|---|
| A: Gemini, EUR 20.99, 4x, storage + streaming | 6.1% | 6.0% | 7.7% (4) |
| B: Claude, free, 1x, nothing extra | 65.5% | 63.0% | 57.7% (30) |
| C: ChatGPT, EUR 7.99, 4x, nothing extra | 28.3% | 31.1% | 34.6% (18) |

Mean absolute error 5.2 percentage points. Goodness-of-fit test of the observed counts against the predicted shares: chi2 = 1.42, simulated p = 0.48 (simulated because option A has only about 3 expected choices).

With 52 respondents the observed shares are themselves uncertain. Exact 95% intervals (`binom.test`): A 2.1% to 18.5%, B 43.2% to 71.3%, C 22.0% to 49.1%. All predicted shares (m2 and m3) lie inside these intervals. The check can expose a clearly wrong model, but not small errors.

**Findings.** The model predicts choices it never saw: the order is right and the shares are close. It slightly overpredicts the free plan and underpredicts the low-cost plan: respondents were a bit more willing to pay EUR 7.99 for 4x usage than the model expects.

## Step 6: preference shares and sensitivity

**What.** A market like today's: three free tiers, a low-cost plan and three regular plans, one of them Google's bundle with streaming. Shares with `predict.mnl` (m2), 95% intervals with `BootCI.predict.mnl` (500 bootstrap samples). Sensitivity chart (`sensitivity.mnl`) for the bundle as the target product.

| Plan | Share | 95% interval |
|---|---|---|
| Claude free (EUR 0, 1x) | 29.7% | 26.0 to 34.3 |
| ChatGPT free | 24.9% | 21.8 to 28.2 |
| Gemini free | 20.1% | 16.9 to 23.3 |
| ChatGPT low-cost (EUR 7.99, 4x) | 12.8% | 9.4 to 16.7 |
| Gemini Pro + streaming (EUR 20.99, 10x, storage + streaming) | 5.3% | 3.7 to 7.4 |
| Claude Pro (EUR 20.99, 10x) | 3.9% | 2.7 to 5.3 |
| ChatGPT Plus (EUR 20.99, 10x) | 3.3% | 2.2 to 4.5 |

**Sensitivity of the bundle's share (5.3%), one attribute at a time** (`analysis/figures/sensitivity_gemini_bundle.png`): price EUR 7.99 instead of 20.99: +24.4 points (to 29.8%); without streaming (storage only): -2.3; nothing extra: -2.6; 4x usage: -2.5; 1x usage: -4.0; Claude brand: +2.4; ChatGPT brand: +1.2. Only paid prices are shown: a free plan with 10x usage or streaming was excluded from the design, so its share would be an extrapolation.

**Findings.**

- About three quarters would stay on a free tier; the low-cost plan is the most attractive paid plan, with about 2.4 times the share of any EUR 20.99 plan (12.8% against 5.3%).
- Among the regular plans, Google's bundle leads although Gemini is the least preferred brand: streaming more than makes up for the brand.
- Price is the strongest lever for the bundle; dropping streaming would halve its share.

**Caveats.** The MNL assumes independence of irrelevant alternatives (IIA): three nearly identical free plans each take a full share, so the total for free is probably overstated (step 8 compares with the mixed model). The bootstrap resamples choice tasks, not respondents; because each person's 12 answers are related, the intervals are probably somewhat too narrow. The bootstrap runs in parallel, so the intervals change slightly from run to run.

## Step 7: mixed MNL, how much do people differ?

**Question.** The MNL gives one set of part-worths for everyone. The mixed MNL lets every part-worth vary across respondents (normal distribution): it estimates a **mean** (the average respondent, comparable to the MNL) and a **standard deviation** (how much people differ). It uses the specification chosen in step 3 (m2).

**Two decisions.**

1. **MNL or mixed?** Against the reported mixed model (200 draws), `lrtest(m2, m2.mixed.b)`: chi2 = 109.0, df = 8, **p < 0.001** (with the default 40 draws, `lrtest(m2, m2.mixed)`: chi2 = 115.7). People differ significantly.
2. **Uncorrelated or correlated random part-worths?** Uncorrelated: each part-worth varies across people independently (8 means + 8 SDs = 16 parameters). Correlated: also how pairs of part-worths move together across people, e.g. someone who dislikes EUR 7.99 also dislikes EUR 20.99 (8 means + 36 covariance terms = 44 parameters). The correlated model fits better (chi2 = 110.5, df = 28, p < 0.001 with 40 draws; chi2 = 130.3, p < 0.001 with 200 draws), **but its estimates are not stable** (step 7b).

**Stability check (7b).** `mlogit` approximates the mixed model with 40 random draws by default. Re-estimated with 200 Halton draws:

- The **uncorrelated model is stable**: means change little (Claude 0.40 to 0.43, EUR 20.99 -5.98 to -6.09, streaming 1.08 to 1.10).
- The **correlated model is not**: Gemini moves from +0.05 to -0.56, 4x usage from 1.59 to 2.73, and several correlations change sign (Gemini with streaming +0.67 to -0.25). With 44 parameters from 52 respondents it is too rich for stable estimates.
- Only three correlations are similar in both versions: EUR 7.99 with EUR 20.99 (0.89 / 0.93), 4x with 10x usage (0.89 / 0.84), storage with storage + streaming (0.68 / 0.71): correlations between levels of the same attribute, which are usual in choice models.

**Decision.** The main mixed model is **`m2.mixed.b`: uncorrelated, 200 Halton draws**. From the correlated model only the three stable within-attribute correlations are reported.

**Main mixed model (uncorrelated, 200 draws).** Log-likelihood -464.96 (MNL m2: -519.48). "Below 0" is the share of respondents whose part-worth is negative, from the estimated normal distribution (`analysis/figures/mixed_heterogeneity.png`).

| Part-worth | Mean | p (mean) | SD | p (SD) | Below 0 |
|---|---|---|---|---|---|
| Gemini (vs ChatGPT) | -0.201 | 0.282 | 1.001 | < 0.001 | 58% |
| Claude (vs ChatGPT) | +0.429 | 0.010 | 0.871 | < 0.001 | 31% |
| EUR 7.99 (vs free) | -2.139 | < 0.001 | 1.524 | < 0.001 | 92% |
| EUR 20.99 (vs free) | -6.085 | < 0.001 | 3.178 | < 0.001 | 97% |
| 4x usage (vs 1x) | +1.242 | < 0.001 | 0.446 | 0.114 | 0% |
| 10x usage (vs 1x) | +2.057 | < 0.001 | 0.682 | 0.006 | 0% |
| Cloud storage (vs nothing) | +0.393 | 0.018 | 0.212 | 0.467 | 3% |
| Storage + streaming (vs nothing) | +1.101 | < 0.001 | 0.712 | 0.016 | 6% |

(`mlogit` may print the SDs with a minus sign; only their size matters.)

**Findings.**

- The means point the same way as the MNL but are larger: the MNL shrinks coefficients toward zero when people differ. Compare euro values (ratios), not raw coefficients.
- Two effects that were not significant in the MNL become significant: **Claude vs ChatGPT (+0.43, p = 0.010)** and **cloud storage (+0.39, p = 0.018)**. Gemini vs ChatGPT stays not significant.
- **People differ most on price**: the SD of EUR 20.99 (3.18) is half the size of its mean (-6.08); some respondents strongly avoid paying, others much less.
- **They also differ on brand**: significant SDs; about 69% prefer Claude to ChatGPT and 58% prefer ChatGPT to Gemini, so sizeable minorities see it the other way.
- **They largely agree on usage and extras**: everyone values more usage (0% below zero), and almost everyone values streaming (6% below zero). How *much* they value 10x usage and streaming differs (significant SDs), but not the direction.
- Limitation: the normal distribution puts about 8% of respondents at a positive part-worth for EUR 7.99 vs free (and 3% for EUR 20.99), i.e. preferring to pay; an artifact of the normal shape rather than a finding.

## Step 8: mixed-model shares and part-worths by group

**Questions.** (a) Do the market shares of step 6 change when people are allowed to differ? (b) Do the individual part-worths differ between groups of respondents?

### 8a: preference shares from the mixed model

**What.** Same market as in step 6. Shares are averaged over 1,000 simulated respondents whose part-worths are drawn from the estimated distribution (`predict.mixed.mnl`; for the uncorrelated model the covariance matrix is diagonal, the squared SDs). No bootstrap intervals: re-fitting the 200-draw mixed model 500 times would take hours, so these are point predictions.

| Plan | MNL (step 6) | Mixed MNL |
|---|---|---|
| Claude free | 29.7% | 31.8% |
| ChatGPT free | 24.9% | 19.6% |
| Gemini free | 20.1% | 19.2% |
| ChatGPT low-cost (EUR 7.99, 4x) | 12.8% | 14.4% |
| Gemini Pro + streaming (EUR 20.99) | 5.3% | 7.9% |
| Claude Pro (EUR 20.99) | 3.9% | 4.3% |
| ChatGPT Plus (EUR 20.99) | 3.3% | 2.8% |
| *All free tiers* | *74.7%* | *70.6%* |

**Findings.**

- Free tiers together fall from 74.7% to 70.6%, as expected: the mixed model reduces the IIA problem of the MNL (three similar free plans no longer each take a full share).
- The paid plans gain, most of all **Google's bundle (5.3% to 7.9%)**: a minority of respondents are less price-sensitive and value streaming highly, and the bundle attracts exactly them. The ranking of the regular plans stays the same (bundle > Claude Pro > ChatGPT Plus).
- ChatGPT's free tier loses most (24.9% to 19.6%): with brand preferences varying, Claude's and Gemini's fans move to their own free tier.

### 8b: individual part-worths by group

**What.** Each respondent's own part-worths (`fitted(type = "parameters")`, the expected part-worths given their 12 answers), merged with the profile data and compared between groups with Welch t-tests.

| Comparison | Part-worth | Group means | p |
|---|---|---|---|
| Has a plan (42) vs free versions only (10) | EUR 20.99 | -5.88 vs -6.84 | 0.349 |
| Used Claude in the last month (33) vs not (19) | Claude | +0.53 vs +0.09 | 0.008 |
| Used Gemini in the last month (30) vs not (22) | Gemini | +0.10 vs -0.64 | < 0.001 |
| Students (35) vs non-students (17) | EUR 20.99 | -5.55 vs -7.14 | 0.042 |

10x usage by how often people hit the free limit (means, not tested): do not use free versions 2.35, never 1.94, often 1.99, sometimes 1.90.

**Findings.**

- **Brand preferences follow use:** recent Claude users value Claude more, and recent Gemini users value Gemini more (for them Gemini is about level with ChatGPT; for non-users clearly below). This is expected, and it shows the individual part-worths make sense. The direction of cause is open: people may use what they like, or like what they use.
- **Students are less price-sensitive than non-students** (p = 0.042). This is unexpected; one explanation is that many students in the sample already have free or discounted student plans and are used to premium features. With 17 non-students (14 working, 3 neither), treat it as a hint, not a firm result.
- **Having a plan does not make people significantly less price-sensitive** (p = 0.35). With only 10 free-only respondents the test has little power: no clear difference, not proof of none.
- Hitting the free limit is not related to how much people value 10x usage; those who do not use free versions value it most.
- The boxplot of the EUR 20.99 part-worth (`analysis/figures/boxplot_price_by_plan.png`) shows more than the t-test: the **median** of the free-only group (about -8.2) is much lower than that of plan holders (about -5.3); a few less price-sensitive free-only respondents pull the group mean up. With 10 people, a hint only.

**Why students are less price-sensitive: profile answers.**

| | Students (35) | Non-students (17) |
|---|---|---|
| Hit the free limit often / never | 12 / 2 | 2 / 6 |
| Pay full price for a plan | 16 | 2 |
| Plan through a free student offer, trial or promotion | 10 | 0 |
| Plan paid by university or employer | 2 | 7 |

Students in the sample run into the limits of free versions much more often and often pay for a plan themselves; non-students rarely hit the limit and often have a plan paid by their employer, so a privately paid plan would only serve small personal needs. This is consistent with students valuing usage more and minding price less. It is an interpretation supported by the profile data, not a causal result; and the students here are mostly Master's students in data-related fields, probably heavier users than students in general.

**Caveats.** Individual part-worths are estimates based on 12 answers each, pulled toward the average; group differences are therefore conservative. Four tests on 52 respondents: a single p just below 0.05 (students) should be read with caution.

## Step 9: segmentation

**Question.** Are there groups of respondents with similar preferences, and who is in them?

**What.** PAM clustering (partitioning around medoids) with the average silhouette width to choose the number of clusters (Rousseeuw 1987). We cluster on **preferences**: each respondent's 8 individual part-worths from step 8b. The profile variables are not used to form the segments; they are used afterwards to describe them.

How the segments are formed:

1. Each respondent is described by 8 numbers, their part-worths.
2. The 8 part-worths are standardized (`stand = TRUE`), so that EUR 20.99 (range about -10 to 0) does not dominate just because its numbers are larger.
3. The distance between two respondents is the Euclidean distance between their standardized part-worths (suitable for continuous variables).
4. PAM chooses k real respondents as group centres (medoids) so that the total distance of everyone to their nearest medoid is as small as possible, and assigns everyone to the nearest medoid.

2 to 8 clusters were evaluated (more would mean groups of a handful of people).

| Clusters | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|
| Average silhouette width | 0.160 | 0.115 | 0.139 | 0.172 | 0.158 | 0.180 | 0.222 |
| Smallest cluster | 26 | 11 | 9 | 7 | 5 | 3 | 2 |

(`analysis/figures/silhouette_by_k.png`)

**Choice: 2 segments** (open point for the team, see the end of this file). All widths are far below the 0.5 rule of thumb, so there is **no strong segment structure**: preferences vary along a continuum rather than falling into separate groups. 7 and 8 clusters score highest only because of clusters of 2 to 3 people, which inflate the average (Rousseeuw 1987); 5 clusters is too fine for 52 respondents. 2 segments (26 and 26) is the only usable solution with both groups large enough to describe. Silhouette width per segment (`analysis/figures/silhouette_2_segments.png`): A 0.11, B 0.21; 4 respondents have negative widths (3 in A, 1 in B), so they are closer to the other segment. The map of the two tendencies (`analysis/figures/tendencies_map.png`) shows all 52 respondents on their eight part-worths reduced to two dimensions, and on the two part-worths that separate them most (EUR 20.99 and 10x usage).

**The segments.** Part-worths averaged within each segment; euro values = part-worth / (utility lost per euro from free to EUR 20.99 in that segment), for describing the segments, not as exact willingness to pay.

| | Segment A: "usage seekers" (26) | Segment B: "price-sensitive" (26) |
|---|---|---|
| EUR 7.99 / EUR 20.99 (vs free) | -1.35 / -4.25 | -2.94 / -7.88 |
| 10x usage | +2.37 (EUR 11.67/month) | +1.73 (EUR 4.60) |
| 4x usage | +1.25 (EUR 6.17) | +1.21 (EUR 3.22) |
| Storage + streaming | +1.12 (EUR 5.51) | +1.09 (EUR 2.91) |
| Cloud storage | +0.39 (EUR 1.90) | +0.41 (EUR 1.09) |
| Claude vs ChatGPT | +0.45 (EUR 2.22) | +0.29 (EUR 0.77) |
| Gemini vs ChatGPT | -0.26 (EUR -1.30) | -0.16 (EUR -0.43) |

The segments differ significantly on EUR 7.99, EUR 20.99 and 10x usage (t-tests, p < 0.001), not on brand, 4x usage or extras (p = 0.33 to 0.82). These tests only show which part-worths separate the segments; they are not a test of whether segments exist, since the clustering built the groups from the same values. The split follows price because the two price part-worths move together (correlation about 0.9, step 7b) and are where people differ most (step 7).

**Who is in each segment.**

| | Segment A | Segment B | p |
|---|---|---|---|
| Students | 23 of 26 | 12 of 26 | 0.004 |
| Has an AI plan | 23 | 19 | 0.30 |
| Main assistant for study or work | Claude 14, ChatGPT 6, Gemini 6 | ChatGPT 9, Gemini 5, Claude 4, Copilot 4, other 2, none 2 | 0.006 |
| Hits the free limit | often 7, sometimes 6, never 3, does not use free versions 10 | often 7, sometimes 11, never 5, does not use free versions 3 | not tested |
| Used in the last month: ChatGPT / Gemini / Claude | 62% / 50% / 81% | 69% / 65% / 46% | not tested |
| Women | 9 | 10 | not tested |
| Mean age | 24.0 | 25.3 | not tested |

(p: chi-square tests with simulated p-values, because of small cells.)

**Findings.**

- **Segment A, usage seekers:** mostly students, many of them Claude users, and 10 of 26 do not use free versions at all. Much less put off by price; they would pay over EUR 11 a month for 10x usage, more than a low-cost plan but still below EUR 20.99.
- **Segment B, price-sensitive:** most of the non-students, and all respondents who use Copilot, another assistant or none for study or work. 10x usage is worth only about EUR 4.60 a month to them; free tiers suit them.
- **The streaming bundle is below Google's EUR 7.50 in both segments**, even for the usage seekers (EUR 5.51): the conclusion of step 4 holds across segments, not only on average.
- Consistent with step 8b (students less price-sensitive than non-students) and with the profile answers there: students hit the free limit more often and pay for plans themselves more often, non-students more often have employer-paid plans.

**Caveat.** Low silhouette (0.16): the two segments describe two tendencies in the sample, not sharply separated groups; with 26 respondents each, the profile comparisons are indicative.

## References

- Chapman, C., & Feit, E. M. (2019). *R for Marketing Research and Analytics* (2nd ed.). Springer.
- Krinsky, I., & Robb, A. L. (1986). On approximating the statistical properties of elasticities. *The Review of Economics and Statistics*, 68(4), 715-719.
- Rousseeuw, P. J. (1987). Silhouettes: A graphical aid to the interpretation and validation of cluster analysis. *Journal of Computational and Applied Mathematics*, 20, 53-65.
- Shampanier, K., Mazar, N., & Ariely, D. (2007). Zero as a special price: The true value of free products. *Marketing Science*, 26(6), 742-757.

## Open points for the team

**Number of segments (step 9).** Average silhouette width for 2 to 8 clusters: 0.160 (2), 0.115 (3), 0.139 (4), 0.172 (5), 0.158 (6), 0.180 (7), 0.222 (8); smallest cluster 26, 11, 9, 7, 5, 3, 2 respondents. All are far below the 0.5 rule of thumb: there is no strong segment structure. 7 and 8 clusters have the highest widths, but only because of clusters of 2 to 3 people, which inflate the average (Rousseeuw 1987 warns about this). 5 clusters (0.17, smallest 7) is too fine for 52 respondents. For now we use **2 segments** (0.16, 26 and 26): the only usable solution with both groups large enough to describe, presented as two tendencies rather than sharply separated groups. To decide together: 2 segments, 5 segments, or report only that there is no clear segment structure.
