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
print(df.shape)   # should be (53, 26)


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