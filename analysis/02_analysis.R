
### Analysis of the AI-assistant choice-based conjoint survey      ###



library(mlogit)
dir.create("analysis/figures", showWarnings = FALSE)   # all saved figures go here

# ---- Step 1: data in long format ------------------------------------

# Cleaned answers: one row per respondent, Q1..Q12 = option chosen (1 = A, 2 = B, 3 = C)
choices <- read.csv("data/clean/choices.csv")
dim(choices)        

# The design: which plan was shown as option 1/2/3 in each question
# (price read as text so "0", "7.99", "20.99" stay exact level labels)
design <- read.csv("design_price_level/output/02_chosen_design_12q.csv",
                   colClasses = c(price = "character"))
names(design)[names(design) == "QES"] <- "ques"
names(design)[names(design) == "ALT"] <- "alt"
head(design)

# Choices from wide to long: one row per respondent x question
ch <- reshape(choices, direction = "long",
              varying = paste0("Q", 1:12), v.names = "chosen",
              timevar = "ques", times = 1:12, idvar = "resp.id")

# Join with the design: every question gets its 3 options; choice = 1 for the one picked
cbc <- merge(ch, design, by = "ques")
cbc$choice <- as.integer(cbc$alt == cbc$chosen)
cbc <- cbc[order(cbc$resp.id, cbc$ques, cbc$alt),
           c("resp.id", "ques", "alt", "assistant", "price", "usage", "extras", "choice")]
rownames(cbc) <- NULL

# Attributes as factors; the first level is the reference (as in the design scripts)
cbc$assistant <- factor(cbc$assistant, levels = c("ChatGPT", "Gemini", "Claude"))
cbc$price     <- factor(cbc$price,     levels = c("0", "7.99", "20.99"))
cbc$usage     <- factor(cbc$usage,     levels = c("1x", "4x", "10x"))
cbc$extras    <- factor(cbc$extras,    levels = c("NoExtras", "CloudStorage", "StorageStreaming"))
cbc$price.num <- as.numeric(as.character(cbc$price))   # price as a number, for WTP later

# Checks
nrow(cbc)                                                  
all(tapply(cbc$choice, list(cbc$resp.id, cbc$ques), sum) == 1)  
colSums(is.na(cbc))                                        
head(cbc, 6)

# Save it, so the later steps (and the report) can reuse it
write.csv(cbc, "data/clean/cbc_long.csv", row.names = FALSE)

# ---- Step 2: descriptives -------------------------------------------

summary(cbc)

# How often each level was chosen
xtabs(choice ~ assistant, data = cbc)
xtabs(choice ~ price,     data = cbc)
xtabs(choice ~ usage,     data = cbc)
xtabs(choice ~ extras,    data = cbc)

# Levels are not shown equally often, so also: share chosen when shown
choice_rate <- function(var) {
  shown  <- table(cbc[[var]])
  chosen <- xtabs(as.formula(paste("choice ~", var)), data = cbc)
  round(rbind(shown = shown, chosen = chosen, share = chosen / shown), 3)
}
choice_rate("assistant")
choice_rate("price")
choice_rate("usage")
choice_rate("extras")

# Share of all answers that picked a free plan (the simulation assumed about 28%)
mean(cbc$price[cbc$choice == 1] == "0")

# Position: how often option A / B / C was chosen (1/3 each if position does not matter)
round(prop.table(xtabs(choice ~ alt, data = cbc)), 3)

# ---- Who answered ---------------------------------------------------
resp <- read.csv("data/clean/respondents_clean.csv")
# Age, gender and degree are not in the public file (privacy). They only describe the
# sample, so the analysis runs without them; with our private file they are added here.
if (file.exists("data/private/respondents_private.csv")) {
  resp <- merge(resp, read.csv("data/private/respondents_private.csv")[, c("resp.id", "age", "gender", "degree")],
                by = "resp.id")
}
has.personal <- all(c("age", "gender", "degree") %in% names(resp))
nrow(resp)                                   # 52
table(resp$status)
if (has.personal) {
  print(table(resp$gender))
  print(summary(resp$age))
  print(table(resp$degree, useNA = "ifany"))
}
table(resp$has_plan)                         # 1 = has some AI plan
colSums(resp[, c("used_chatgpt", "used_gemini", "used_claude")])   # used in the last month
table(resp$main_study_work)
table(resp$hit_limit)

# ---- Step 3: multinomial logit --------------------------------------

if (is.null(cbc$qnum)) cbc$qnum <- cbc$ques       # question number in the survey (1..12), set once
cbc$ques <- (cbc$resp.id - 1) * 12 + cbc$qnum     # unique id per choice task (1..624)

# Data in the format mlogit needs
cbc.mlogit <- dfidx(cbc, idx = list(c("ques", "resp.id"), "alt"))

length(unique(cbc$ques))   # should be 624 (= 52 x 12)

# m1: with intercepts (alternative-specific constants = position effects)
m1 <- mlogit(choice ~ assistant + price + usage + extras, data = cbc.mlogit)
summary(m1)

# m2: without intercepts -- our main model
m2 <- mlogit(choice ~ assistant + price + usage + extras | -1, data = cbc.mlogit)
summary(m2)

# Test for position effects: are the intercepts needed?
lrtest(m2, m1)

# m3: price as a number (EUR per month) instead of categories
m3 <- mlogit(choice ~ assistant + price.num + usage + extras | -1, data = cbc.mlogit)
summary(m3)

# Test: is a straight-line price effect enough?
lrtest(m3, m2)

# McFadden R^2 for m2 and m3 by hand: 1 - LL(model) / LL(null model),
# where the null model gives each of the 3 options probability 1/3
LL0 <- 624 * log(1/3)
c(m1 = 1 - as.numeric(logLik(m1)) / LL0,
  m2 = 1 - as.numeric(logLik(m2)) / LL0,
  m3 = 1 - as.numeric(logLik(m3)) / LL0)

# Is Claude preferred to Gemini? Same model with Gemini as the reference brand
cbc.g <- cbc
cbc.g$assistant <- relevel(cbc.g$assistant, ref = "Gemini")
m2.g <- mlogit(choice ~ assistant + price + usage + extras | -1,
               data = dfidx(cbc.g, idx = list(c("ques", "resp.id"), "alt")))
summary(m2.g)$CoefTable[c("assistantChatGPT", "assistantClaude"), ]

# Why is Claude's raw share (44.6%) so much larger than its part-worth?
# Expected share chosen per assistant over the 12 questions, from m2, with the
# estimated brand part-worths and with both brand part-worths set to zero
d12 <- design
d12$assistant <- factor(d12$assistant, levels = levels(cbc$assistant))
d12$price     <- factor(d12$price,     levels = levels(cbc$price))
d12$usage     <- factor(d12$usage,     levels = levels(cbc$usage))
d12$extras    <- factor(d12$extras,    levels = levels(cbc$extras))
X12 <- model.matrix(~ assistant + price + usage + extras, data = d12)[, -1]
share_by_brand <- function(b) {
  u <- X12 %*% b[colnames(X12)]
  p <- ave(as.vector(exp(u)), d12$ques, FUN = function(z) z / sum(z))
  round(100 * tapply(p, d12$assistant, mean), 1)
}
share_by_brand(coef(m2))   # reproduces the raw shares of step 2
b.nobrand <- coef(m2); b.nobrand[c("assistantGemini", "assistantClaude")] <- 0
share_by_brand(b.nobrand)  # same plans, no brand differences

# (c) Pilot check: refit m2 without the 7 pilot respondents
m2.nopilot <- mlogit(choice ~ assistant + price + usage + extras | -1,
                     data = dfidx(subset(cbc, resp.id > 7), idx = list(c("ques", "resp.id"), "alt")))
round(cbind(all = coef(m2), without.pilot = coef(m2.nopilot),
            p.all = summary(m2)$CoefTable[, 4], p.without = summary(m2.nopilot)$CoefTable[, 4]), 3)

# ---- Step 4: willingness to pay (from m3, price as a number) --------

library(MASS)
b <- coef(m3)
wtp <- -b[names(b) != "price.num"] / b["price.num"]   # EUR per month vs the reference level

# 95% intervals: draw coefficient sets from the estimated sampling distribution
set.seed(123)
draws <- mvrnorm(10000, coef(m3), vcov(m3))
wtp.draws <- -draws[, colnames(draws) != "price.num"] / draws[, "price.num"]
wtp.table <- cbind(WTP = wtp, t(apply(wtp.draws, 2, quantile, c(0.025, 0.975))))
round(wtp.table, 2)

# Research question: is adding streaming worth Google's EUR 7.50 a month?
# (value of "storage + streaming" minus "storage only")
stream <- -(draws[, "extrasStorageStreaming"] - draws[, "extrasCloudStorage"]) / draws[, "price.num"]
round(c(estimate = unname(-(b["extrasStorageStreaming"] - b["extrasCloudStorage"]) / b["price.num"]),
        quantile(stream, c(0.025, 0.975))), 2)
mean(stream >= 7.50)    # share of draws in which streaming is worth EUR 7.50 or more

# Robustness: the same values using only the price step EUR 7.99 -> 20.99 (README fallback)
slope.paid <- (coef(m2)["price20.99"] - coef(m2)["price7.99"]) / (20.99 - 7.99)
round(coef(m2)[c("assistantGemini", "assistantClaude", "usage4x", "usage10x",
                 "extrasCloudStorage", "extrasStorageStreaming")] / -slope.paid, 2)

# (a) Euro values with 95% intervals: Claude vs Gemini, and going from 4x to 10x usage
cg <- -(draws[, "assistantClaude"] - draws[, "assistantGemini"]) / draws[, "price.num"]
uu <- -(draws[, "usage10x"] - draws[, "usage4x"]) / draws[, "price.num"]
round(rbind(
  claude.vs.gemini = c(-(b["assistantClaude"] - b["assistantGemini"]) / b["price.num"], quantile(cg, c(.025, .975))),
  usage.4x.to.10x  = c(-(b["usage10x"] - b["usage4x"]) / b["price.num"],               quantile(uu, c(.025, .975)))), 2)

# ---- Step 5: holdout check (Q13, not used to fit the model) ---------

# predict.mnl: preference shares from an MNL (adapted from Chapman & Feit 2019)
predict.mnl <- function(model, data) {
  data.model <- model.matrix(update(model$formula, 0 ~ .), data = data)[,-1]
  logitUtility <- data.model %*% model$coef
  share <- exp(logitUtility) / sum(exp(logitUtility))
  cbind(share, data)
}

# The three Q13 plans, with the same factor levels as in the model data
holdout <- data.frame(
  assistant = factor(c("Gemini", "Claude", "ChatGPT"), levels = levels(cbc$assistant)),
  price     = factor(c("20.99", "0", "7.99"),          levels = levels(cbc$price)),
  usage     = factor(c("4x", "1x", "4x"),              levels = levels(cbc$usage)),
  extras    = factor(c("StorageStreaming", "NoExtras", "NoExtras"), levels = levels(cbc$extras)))
holdout$price.num <- as.numeric(as.character(holdout$price))

pred.m2 <- predict.mnl(m2, holdout)
pred.m3 <- predict.mnl(m3, holdout)

# What respondents actually chose in Q13 (1 = A, 2 = B, 3 = C)
actual <- as.vector(prop.table(table(factor(resp$Q13, levels = 1:3))))

holdout.check <- data.frame(option = c("A", "B", "C"),
                            predicted.m2 = round(pred.m2[, 1], 3),
                            predicted.m3 = round(pred.m3[, 1], 3),
                            actual = round(actual, 3))
holdout.check

# Mean absolute error of the predicted shares (in percentage points)
round(100 * mean(abs(pred.m2[, 1] - actual)), 1)

# Goodness-of-fit test: are the observed counts compatible with the predicted shares?
chisq.test(table(factor(resp$Q13, levels = 1:3)), p = pred.m2[, 1], simulate.p.value = TRUE, B = 10000)

# (b) Margin of error of the observed Q13 shares (exact 95% intervals, n = 52)
q13 <- table(factor(resp$Q13, levels = 1:3))
round(t(sapply(q13, function(x) binom.test(x, 52)$conf.int)), 3)


# ---- Step 6: preference shares in a market scenario -----------------

# Helper: one plan as a row, with the model's factor levels
lv <- list(assistant = levels(cbc$assistant), price = levels(cbc$price),
           usage = levels(cbc$usage), extras = levels(cbc$extras))
plan <- function(a, p, u, e) data.frame(
  assistant = factor(a, levels = lv$assistant), price = factor(p, levels = lv$price),
  usage = factor(u, levels = lv$usage), extras = factor(e, levels = lv$extras))

# Today's market (row 1 = target product for the sensitivity chart)
market <- rbind(
  plan("Gemini",  "20.99", "10x", "StorageStreaming"),  # Google AI Pro + YouTube Premium style
  plan("ChatGPT", "20.99", "10x", "NoExtras"),          # ChatGPT Plus style
  plan("Claude",  "20.99", "10x", "NoExtras"),          # Claude Pro style
  plan("ChatGPT", "7.99",  "4x",  "NoExtras"),          # low-cost plan, ChatGPT Go style
  plan("ChatGPT", "0",     "1x",  "NoExtras"),          # today's free tiers
  plan("Gemini",  "0",     "1x",  "NoExtras"),
  plan("Claude",  "0",     "1x",  "NoExtras"))
rownames(market) <- c("Gemini Pro + streaming", "ChatGPT Plus", "Claude Pro",
                      "ChatGPT low-cost", "ChatGPT free", "Gemini free", "Claude free")

# Point predictions
round(predict.mnl(m2, market)[, 1], 3)

# Bootstrap 95% intervals (BootCI.predict.mnl.R, from the course material; takes a minute or two)
library(parallel)
source("analysis/BootCI.predict.mnl.R")
shares.ci <- BootCI.predict.mnl(m2, market, nsim = 500, conflevel = 0.95)
shares.ci[, 1:3] <- round(shares.ci[, 1:3], 3)
shares.ci

# Sensitivity chart (adapted from Chapman & Feit 2019): change one attribute of the target at a time
sensitivity.mnl <- function(model, attrib, base.data, competitor.data) {
  data <- rbind(base.data, competitor.data)
  base.share <- predict.mnl(model, data)[1, 1]
  share <- NULL
  for (a in seq_along(attrib)) {
    for (i in attrib[[a]]) {
      data[1, ] <- base.data
      data[1, a] <- i
      share <- c(share, predict.mnl(model, data)[1, 1])
    }
  }
  data.frame(level = unlist(attrib), share = share, increase = share - base.share)
}
# Only paid price levels: free plans with 10x usage or streaming were excluded from the design
lv.sens <- lv
lv.sens$price <- c("7.99", "20.99")
tradeoff <- sensitivity.mnl(m2, lv.sens, market[1, ], market[-1, ])
tradeoff$share <- round(tradeoff$share, 3); tradeoff$increase <- round(tradeoff$increase, 3)
tradeoff

# Readable labels; the bundle's own levels are marked "(current)"
lab <- c(ChatGPT = "ChatGPT", Gemini = "Gemini", Claude = "Claude",
         "7.99" = "EUR\n7.99", "20.99" = "EUR\n20.99",
         "1x" = "1x\nusage", "4x" = "4x\nusage", "10x" = "10x\nusage",
         NoExtras = "Nothing\nextra", CloudStorage = "Cloud\nstorage",
         StorageStreaming = "Storage +\nstreaming")
current <- tradeoff$level %in% sapply(market[1, ], as.character)
nm  <- ifelse(current, paste0(lab[as.character(tradeoff$level)], "\n(current)"),
              lab[as.character(tradeoff$level)])
grp <- rep(names(lv.sens), lengths(lv.sens))                       # attribute of each bar
gap <- c(0.3, ifelse(grp[-1] != grp[-length(grp)], 1.2, 0.3))       # wider gap between attributes
y   <- 100 * tradeoff$increase                                      # percentage points

png("analysis/figures/sensitivity_gemini_bundle.png", width = 1200, height = 650, res = 120)
par(mar = c(6.5, 5, 3, 1))
mid <- barplot(y, space = gap, ylim = c(-7, 28), col = "grey60", border = NA, las = 1,
               ylab = "Change in share (percentage points)")
abline(h = 0)
axis(1, at = mid, labels = nm, tick = FALSE, line = -0.5, padj = 1, cex.axis = 0.8)
points(mid[current], rep(0, sum(current)), pch = 18, cex = 1.4)     # mark the current levels
text(mid, y, labels = ifelse(current, "0", sprintf("%+.1f", y)),
     pos = ifelse(y >= 0, 3, 1), cex = 0.8)
centers <- tapply(mid, factor(grp, levels = unique(grp)), mean)
mtext(c("Assistant", "Price", "Usage", "Extras"), side = 3, at = centers, line = 0.8, font = 2)
dev.off()


# ---- Step 7: mixed MNL ----------------------------------------------

# All coefficients random and normally distributed
m2.rpar <- rep("n", length = length(m2$coef))
names(m2.rpar) <- names(m2$coef)
m2.rpar

# Uncorrelated random coefficients
m2.mixed <- mlogit(choice ~ assistant + price + usage + extras | -1,
                   data = cbc.mlogit, panel = TRUE, rpar = m2.rpar, correlation = FALSE)
summary(m2.mixed)

# Is there significant heterogeneity? Fixed (MNL) vs random coefficients
lrtest(m2, m2.mixed)

# Visual summary of the heterogeneity
plot(m2.mixed)


# Correlated random coefficients
m2.mixed2 <- update(m2.mixed, correlation = TRUE)
summary(m2.mixed2)
lrtest(m2.mixed, m2.mixed2)
round(cov2cor(cov.mlogit(m2.mixed2)), 2)


# ---- Step 7b: are the mixed-model results stable? -------------------
# mlogit uses 40 random draws by default; re-estimate with 200 Halton draws
m2.mixed.b  <- update(m2.mixed,  R = 200, halton = NA)
m2.mixed2.b <- update(m2.mixed2, R = 200, halton = NA)   

# Compare the means (and the log-likelihoods) with the default-draws versions
round(cbind(uncorr.40 = coef(m2.mixed)[1:8],   uncorr.200 = coef(m2.mixed.b)[1:8],
            corr.40   = coef(m2.mixed2)[1:8],  corr.200   = coef(m2.mixed2.b)[1:8]), 3)
c(uncorr.40 = logLik(m2.mixed), uncorr.200 = logLik(m2.mixed.b),
  corr.40 = logLik(m2.mixed2), corr.200 = logLik(m2.mixed2.b))
lrtest(m2.mixed.b, m2.mixed2.b)
lrtest(m2, m2.mixed.b)   # MNL vs the reported mixed logit (200 draws), Section 3.7.1
round(cov2cor(cov.mlogit(m2.mixed2.b)), 2)
summary(m2.mixed.b)

# Distribution of each part-worth across respondents; shaded = share below zero
png("analysis/figures/mixed_heterogeneity.png", width = 1200, height = 900, res = 120)
nice <- c(assistantGemini = "Gemini vs ChatGPT", assistantClaude = "Claude vs ChatGPT",
          price7.99 = "EUR 7.99 vs free", price20.99 = "EUR 20.99 vs free",
          usage4x = "4x vs 1x usage", usage10x = "10x vs 1x usage",
          extrasCloudStorage = "Cloud storage vs nothing",
          extrasStorageStreaming = "Storage + streaming vs nothing")
par(mfrow = c(3, 3), mar = c(4, 1, 3, 1))
for (v in names(nice)) {
  m <- coef(m2.mixed.b)[v]; s <- abs(coef(m2.mixed.b)[paste0("sd.", v)])
  x <- seq(m - 3 * s, m + 3 * s, length.out = 300); d <- dnorm(x, m, s)
  plot(x, d, type = "n", xlab = "Part-worth", ylab = "", yaxt = "n", bty = "l",
       main = sprintf("%s\n%.0f%% below zero", nice[v], 100 * pnorm(0, m, s)),
       cex.main = 1.1, font.main = 1)
  neg <- x <= 0
  if (any(neg)) polygon(c(x[neg], rev(x[neg])), c(d[neg], rep(0, sum(neg))),
                        col = "lightblue", border = NA)
  lines(x, d); abline(v = 0, lty = 3)
}
dev.off()

# ---- Step 8a: preference shares from the mixed model ----------------

mixed <- m2.mixed.b    # main mixed model: uncorrelated, 200 Halton draws

# predict.mixed.mnl (adapted from Chapman & Feit 2019); for an uncorrelated model the
# covariance matrix of the part-worths is diagonal (squared standard deviations)
predict.mixed.mnl <- function(model, data, nresp = 1000) {
  data.model <- model.matrix(update(model$formula, 0 ~ .), data = data)[,-1]
  rn <- names(model$rpar)
  coef.mu    <- model$coef[rn]
  coef.Sigma <- diag(model$coef[paste0("sd.", rn)]^2)
  draws <- mvrnorm(n = nresp, coef.mu, coef.Sigma)
  shares <- matrix(NA, nrow = nresp, ncol = nrow(data))
  for (i in 1:nresp) {
    utility <- data.model %*% draws[i, ]
    shares[i, ] <- exp(utility) / sum(exp(utility))
  }
  cbind(colMeans(shares), data)
}

set.seed(1111)
shares.mixed <- predict.mixed.mnl(mixed, market)
round(cbind(MNL = predict.mnl(m2, market)[, 1], mixed = shares.mixed[, 1]), 3)

# ---- Step 8b: individual part-worths compared across groups ---------

PW.ind <- fitted(mixed, type = "parameters")
names(PW.ind)[1] <- "resp.id"
head(PW.ind)

PW.ind <- merge(PW.ind, resp[, c("resp.id", "has_plan", "student", "used_claude",
                                 "used_gemini", "hit_limit")], by = "resp.id")
nrow(PW.ind)    # 52

# Do people who already have a plan mind high prices less? (42 vs 10 people)
by(PW.ind$price20.99, PW.ind$has_plan, mean)
t.test(price20.99 ~ has_plan, data = PW.ind)
png("analysis/figures/boxplot_price_by_plan.png", width = 800, height = 600, res = 120)
boxplot(price20.99 ~ has_plan, data = PW.ind, names = c("free only", "has a plan"),
        xlab = "", ylab = "Part-worth of EUR 20.99 (vs free)")
dev.off()

# Do recent Claude / Gemini users value their own brand more?
t.test(assistantClaude ~ used_claude, data = PW.ind)
t.test(assistantGemini ~ used_gemini, data = PW.ind)

# Students vs non-students: price sensitivity
t.test(price20.99 ~ student, data = PW.ind)

# Do people who hit the free limit value more usage?
by(PW.ind$usage10x, PW.ind$hit_limit, mean)

# Why are students less price-sensitive? Profile answers by student status
with(resp, table(student, hit_limit))
with(resp, table(student, plan_full_price))
with(resp, table(student, plan_free_offer))
with(resp, table(student, plan_employer))

# ---- Step 9: segmentation on the individual part-worths -------------

library(cluster)


pw.vars <- c("assistantGemini", "assistantClaude", "price7.99", "price20.99",
             "usage4x", "usage10x", "extrasCloudStorage", "extrasStorageStreaming")
data_for_clustering <- PW.ind[, pw.vars]

# Evaluate 2 to 8 clusters by the average silhouette width
evaluation_vector <- NULL
for (num_clusters in 2:8) {
  try_clustering <- pam(data_for_clustering, k = num_clusters,
                        metric = "euclidean", stand = TRUE, pamonce = 5)
  evaluation_vector <- rbind(evaluation_vector,
                             data.frame(num_clusters,
                                        average_silhouette_width = try_clustering$silinfo$avg.width,
                                        smallest_cluster = min(table(try_clustering$clustering))))
}
evaluation_vector

png("analysis/figures/silhouette_by_k.png", width = 800, height = 600, res = 120)
par(mar = c(4.5, 4.5, 1, 1))
plot(evaluation_vector$num_clusters, evaluation_vector$average_silhouette_width,
     xlab = "Number of segments", ylab = "Average silhouette width",
     pch = 19, ylim = c(0, 0.55), las = 1)
grid()
abline(h = 0.5, col = "red", lty = 2)
text(5, 0.5, "rule of thumb for a good clustering (0.5)", col = "red", pos = 3, cex = 0.8)
dev.off()


# ---- Step 9b: the chosen solution -------------------------------------

k <- 2
seg <- pam(data_for_clustering, k = k, metric = "euclidean", stand = TRUE, pamonce = 5)
seg$silinfo$avg.width            # overall
seg$silinfo$clus.avg.widths      # per segment
png("analysis/figures/silhouette_2_segments.png", width = 900, height = 700, res = 120)
plot(seg, which.plots = 2, main = "Silhouette plot, 2 segments")
dev.off()

PW.ind$segment <- factor(seg$clustering, labels = LETTERS[1:k])
table(PW.ind$segment)

# ---- Step 9c: picture of the two tendencies ----------------------------
# (a) all eight part-worths on a 2-D map: same standardisation as pam(stand = TRUE),
#     i.e. centre and divide by the mean absolute deviation, then principal components
# (b) the two part-worths that separate the groups most
Z  <- scale(data_for_clustering, center = TRUE,
            scale = apply(data_for_clustering, 2, function(v) mean(abs(v - mean(v)))))
pc <- prcomp(Z, center = FALSE, scale. = FALSE)
ve <- round(100 * pc$sdev^2 / sum(pc$sdev^2))          # % of variation per component
S  <- pc$x[, 1:2]
if (cor(S[, 1], PW.ind$price20.99) < 0) S[, 1] <- -S[, 1]   # right = less put off by price

col  <- c(A = "#257de0", B = "#f47230"); pchs <- c(A = 16, B = 17); ink <- "#333333"
segc <- col[as.character(PW.ind$segment)]; segp <- pchs[as.character(PW.ind$segment)]
med  <- seg$id.med                                         # rows of the two medoids
medp <- c(21, 24)[as.integer(PW.ind$segment[med])]
neg  <- which(seg$silinfo$widths[order(as.integer(rownames(seg$silinfo$widths))), "sil_width"] < 0)
n.seg <- table(PW.ind$segment)

png("analysis/figures/tendencies_map.png", width = 2200, height = 1080, res = 200)
par(mfrow = c(1, 2), oma = c(0, 0, 2.2, 0), mar = c(4.6, 4.6, 2.4, 1), mgp = c(2.6, 0.7, 0),
    col.axis = ink, col.lab = ink, fg = "#999999", las = 1)
plot(S, type = "n", xlab = paste0("Component 1 (", ve[1], "% of the variation)"),
     ylab = paste0("Component 2 (", ve[2], "%)"))
abline(h = pretty(S[, 2]), v = pretty(S[, 1]), col = "#e6e6e6")
points(S, col = segc, pch = segp, cex = 1.25)
points(S[neg, , drop = FALSE], pch = 1, cex = 2.1, col = ink, lwd = 1.2)
points(S[med, , drop = FALSE], pch = medp, bg = col[as.character(PW.ind$segment[med])], col = ink, cex = 2.2, lwd = 1.5)
title("a) All eight part-worths, reduced to two dimensions", adj = 0, cex.main = 0.95, font.main = 1, col.main = ink)
plot(PW.ind$price20.99, PW.ind$usage10x, type = "n",
     xlab = "Part-worth of EUR 20.99 (vs free)", ylab = "Part-worth of 10x usage (vs 1x)")
abline(h = pretty(PW.ind$usage10x), v = pretty(PW.ind$price20.99), col = "#e6e6e6")
points(PW.ind$price20.99, PW.ind$usage10x, col = segc, pch = segp, cex = 1.25)
points(PW.ind$price20.99[neg], PW.ind$usage10x[neg], pch = 1, cex = 2.1, col = ink, lwd = 1.2)
points(PW.ind$price20.99[med], PW.ind$usage10x[med], pch = medp,
       bg = col[as.character(PW.ind$segment[med])], col = ink, cex = 2.2, lwd = 1.5)
title("b) The two part-worths that separate the groups most", adj = 0, cex.main = 0.95, font.main = 1, col.main = ink)
par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
plot(0, 0, type = "n", bty = "n", xaxt = "n", yaxt = "n", xlab = "", ylab = "")
legend("top", horiz = TRUE, bty = "n", cex = 0.82, text.col = ink, inset = 0.005, x.intersp = 0.8,
       text.width = NA,   # each label its own width
       legend = c(sprintf("Tendency A: usage seekers (%d)", n.seg[["A"]]),
                  sprintf("Tendency B: price-sensitive (%d)", n.seg[["B"]]),
                  "group centre (medoid)", "closer to the other group"),
       pch = c(16, 17, 21, 1), col = c(col, ink, ink), pt.bg = c(NA, NA, "#bbbbbb", NA),
       pt.cex = c(1.2, 1.2, 1.6, 1.8))
dev.off()

# What does each segment value? Average part-worths
seg.means <- aggregate(PW.ind[, pw.vars], by = list(segment = PW.ind$segment), FUN = mean)
rownames(seg.means) <- seg.means$segment
round(seg.means[, pw.vars], 2)

# The same in euros per month: part-worth / (utility lost per euro, from free -> EUR 20.99)
per.euro <- -seg.means$price20.99 / 20.99
round(seg.means[, setdiff(pw.vars, c("price7.99", "price20.99"))] / per.euro, 2)

# Which part-worths differ between the segments? (one t-test per part-worth)
round(sapply(pw.vars, function(v) t.test(PW.ind[[v]] ~ PW.ind$segment)$p.value), 4)

# Who is in each segment?
prof <- merge(PW.ind[, c("resp.id", "segment")],
              resp[, intersect(c("resp.id", "student", "has_plan", "used_chatgpt", "used_gemini",
                                 "used_claude", "main_study_work", "hit_limit", "gender", "age"),
                               names(resp))],
              by = "resp.id")
with(prof, table(segment, student))
with(prof, table(segment, has_plan))
with(prof, table(segment, main_study_work))
with(prof, table(segment, hit_limit))
if (has.personal) {
  print(with(prof, table(segment, gender)))
  print(with(prof, by(age, segment, mean)))
}
aggregate(cbind(used_chatgpt, used_gemini, used_claude) ~ segment, data = prof, FUN = mean)

# Are the profile differences significant? (simulated p-values: small cells)
chisq.test(table(prof$segment, prof$student),         simulate.p.value = TRUE, B = 10000)
chisq.test(table(prof$segment, prof$has_plan),        simulate.p.value = TRUE, B = 10000)
chisq.test(table(prof$segment, prof$main_study_work), simulate.p.value = TRUE, B = 10000)
