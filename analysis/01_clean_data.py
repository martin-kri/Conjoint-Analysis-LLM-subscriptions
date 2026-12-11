import os
import pandas as pd

df = pd.read_csv("data/raw/responses.csv", dtype=str)

# Remove spaces at the start/end of the titles (two titles end with a space)
df.columns = df.columns.str.strip()

# Drop the 8 columns without a title (answers to the deleted pilot feedback page)
df = df.drop(columns=[c for c in df.columns if c.startswith("Unnamed")])

# 2. Short names for every column
rename = {
    "Informazioni cronologiche": "timestamp",
    "Q1. Which plan would you choose?": "Q1",
    "Q2. Which plan would you choose?": "Q2",
    "Q3. Which plan would you choose?": "Q3",
    "Q4. Which plan would you choose?": "Q4",
    "Q5. Which plan would you choose?": "Q5",
    "Q6. Which plan would you choose?": "Q6",
    "Q7. Which plan would you choose?": "Q7",
    "Q8. Which plan would you choose?": "Q8",
    "Q9. Which plan would you choose?": "Q9",
    "Q10. Which plan would you choose?": "Q10",
    "Q11. Which plan would you choose?": "Q11",
    "Q12. Which plan would you choose?": "Q12",
    "Q13. Which plan would you choose?": "Q13",
    "Which AI assistants have you used in the last month?": "used_last_month",
    "Which AI assistant do you use most for your studies or work?": "main_study_work",
    "Which AI assistant do you use most in everyday life (outside studies or work)?": "main_everyday",
    "Which of these describes your AI assistant plans right now?": "plan_now",
    "If you have a plan, which one(s)?": "plan_which",
    "In the past, have you had a free or discounted student plan for an AI assistant?": "past_student_plan",
    "How often do you hit the usage limit of a free version?": "hit_limit",
    "Are you currently...": "status",
    "If you study: what is your field of study?": "field",
    "If you study: which degree are you enrolled in?": "degree",
    "How old are you?": "age",
    "What is your gender?": "gender",
}
df = df.rename(columns=rename)

# Check: every column should now have a short name
print(df.columns.tolist())
print(df.shape)   # (53, 26)


# 3. Survey period (for the report), then drop the timestamp: the model doesn't need it,
#    and it must go BEFORE looking for duplicates (the two copies differ only in their timestamp)
print("first answer:", df["timestamp"].iloc[0])
print("last answer:", df["timestamp"].iloc[-1])
df = df.drop(columns="timestamp")

# 4. Remove the double submission
# keep=False marks BOTH copies as duplicates -> use it to look at them side by side
print(df[df.duplicated(keep=False)])

# keep="first" marks only the repeat; ~ means "not" -> keep everything that is not a repeat
df = df[~df.duplicated(keep="first")]

# renumber the rows 0, 1, 2, ... without the gap left by the removed row;
# drop=True throws the old numbers away instead of keeping them as a column
df = df.reset_index(drop=True)

df["resp.id"] = range(1, len(df) + 1)   # respondent id 1 ... 52
print(df.shape)                          # (52, 26)

# 5. Choices: Option A/B/C -> 1/2/3
qs = [f"Q{k}" for k in range(1, 14)]                 # ["Q1", "Q2", ..., "Q13"]
# .replace() swaps the text for numbers, but the column type stays "object" (because of dtype=str);
# .astype(int) makes them real integers, needed later to compare each answer with ALT = 1, 2, 3
df[qs] = df[qs].replace({"Option A": 1, "Option B": 2, "Option C": 3}).astype(int)
print(df[qs].dtypes)                                 # should say int64 for Q1 ... Q13

# 6. Recode the old wording: these options were changed by hand in Google Forms on 17 November,
#    so only the 7 pilot rows have them. One rule for everyone: new answers are not affected.
df["degree"] = df["degree"].replace({
    "Bachelor's, 1st year": "Bachelor's",
    "Bachelor's, 2nd year": "Bachelor's",
    "Bachelor's, 3rd year or later": "Bachelor's",
    "Master's, 1st year": "Master's",
    "Master's, 2nd year or later": "Master's",
    "Single-cycle degree": "Other",          # no new option for it: our choice, write it in the report
})
df["plan_now"] = df["plan_now"].replace({
    "No, I only use free versions": "I only use free versions",
    "Yes, at full price": "I pay full price for a plan",
    "Yes, with a student discount": "I pay a student discount",
    "Yes, free through a trial or promotion": "I have a plan for free through a student offer, trial or promotion",
})

# 7. Same plan, two spellings: the pilot rows have "Google AI Plus" / "Google AI Pro or Ultra",
#    the later answers "... (Gemini)" (the options were renamed after the pilot).
#    Remove the ending so each plan has one name; Plus and Pro stay two different plans.
#    regex=False: the brackets are plain text.
df["plan_which"] = df["plan_which"].str.replace(" (Gemini)", "", regex=False)

# Check: only the new wording should be left
print(df["degree"].value_counts(dropna=False))     # Master's 23, Bachelor's 14, I do not study 14, Other 1
print(df["plan_now"].value_counts())               # no "Yes, ..." / "No, ..." left
print(df["plan_which"].value_counts())             # no "(Gemini)" left

# 8. Multi-select questions: one 0/1 column per option we analyse.
#    Several options can be in one cell, joined by ";"
#    (e.g. "I pay full price for a plan;I have a plan paid by my university or employer"),
#    so use str.contains ("does the text contain this option?"), not ==.
#    .astype(int): True/False -> 1/0.  na=False: an empty cell counts as 0.
df["plan_free_only"]        = df["plan_now"].str.contains("I only use free versions", na=False).astype(int)
df["plan_full_price"]       = df["plan_now"].str.contains("I pay full price", na=False).astype(int)
df["plan_student_discount"] = df["plan_now"].str.contains("I pay a student discount", na=False).astype(int)
df["plan_free_offer"]       = df["plan_now"].str.contains("student offer, trial or promotion", na=False).astype(int)
df["plan_employer"]         = df["plan_now"].str.contains("university or employer", na=False).astype(int)

# The three assistants in our study, from "used in the last month"
df["used_chatgpt"] = df["used_last_month"].str.contains("ChatGPT", na=False).astype(int)
df["used_gemini"]  = df["used_last_month"].str.contains("Gemini", na=False).astype(int)
df["used_claude"]  = df["used_last_month"].str.contains("Claude", na=False).astype(int)

print(df["plan_free_only"].sum())   # 22: ticked "only free", but some of them also report a plan (step 9)


# 9. Has-a-plan rule, the same for everyone: a person has a plan if ANY of their answers says so.
#    Fixes the contradictions: 6 ticked "only free" AND a plan, 4 ticked "only free" but named a
#    paid plan in plan_which, 2 said "only free" but their student plan is "still active".

# ticked: did they tick at least one kind of plan in plan_now?
#   max(axis=1) travels across the 4 columns for each person: 1 if any of them is 1
#   ("I only use free versions" is left out on purpose: it is the opposite of having a plan)
ticked = df[["plan_full_price", "plan_student_discount",
             "plan_free_offer", "plan_employer"]].max(axis=1)

# named: did they write any plan in "If you have a plan, which one(s)?"  (notna = not empty)
named = df["plan_which"].notna().astype(int)

# active: did they say their student plan is still active?
active = (df["past_student_plan"] == "Yes, and it is still active").astype(int)

# has_plan: put the three yes/no columns side by side (concat, axis=1 = as columns),
#   then max(axis=1) across each row: 1 if at least one of the three says they have a plan
df["has_plan"] = pd.concat([ticked, named, active], axis=1).max(axis=1)

# Only free = no plan at all: the opposite of has_plan (1 -> 0, 0 -> 1)
df["plan_free_only"] = 1 - df["has_plan"]

print(df["has_plan"].value_counts())   # 1: 42 people with a plan, 0: 10 only free

# 10. Profile columns
# age: text -> number (it was read as text because of dtype=str)
df["age"] = pd.to_numeric(df["age"])

# student: 1 if they study now ("Both" counts as student: still enrolled, can use student offers)
df["student"] = df["status"].isin(["Studying", "Both studying and working"]).astype(int)

# field and degree are only for students ("If you study: ..."). Non-students get an empty cell:
# this removes "I do not study" and the 5 non-students who still answered (probably a past degree)
df.loc[df["student"] == 0, ["field", "degree"]] = None

print(df["student"].sum())                         # 35 students (29 studying + 6 both)
print(df["degree"].value_counts(dropna=False))     # Master's 21, Bachelor's 13, Other 1, empty 17


# 11. Save the clean data
# put resp.id as the first column
df = df[["resp.id"] + [c for c in df.columns if c != "resp.id"]]

# Privacy: the repository is public, so the public file leaves out everything that could
# identify a respondent and is not needed for any result: age, gender, field and degree
# (only used to describe the sample) and the two raw answers that contain free text
# (used_last_month and plan_which; their yes/no columns used_* and plan_* stay).
private_cols = ["age", "gender", "field", "degree", "used_last_month", "plan_which"]

# everything, one row per respondent, kept only on our own computers
# (data/raw/ and data/private/ are in .gitignore)
os.makedirs("data/private", exist_ok=True)
df.to_csv("data/private/respondents_private.csv", index=False)

# public version, one row per respondent (Q13 is here, for the holdout check)
df.drop(columns=private_cols).to_csv("data/clean/respondents_clean.csv", index=False)

# only the 12 design questions: the table make_long_data() in R expects
df[["resp.id"] + qs[:12]].to_csv("data/clean/choices.csv", index=False)

print(df.shape)                                    # 52 rows