"""Make the public respondent file from the full (private) cleaned file.

The repository is public, so data/clean/respondents_clean.csv leaves out every column
that could identify a respondent and is not needed for any result:
  - age, gender, field, degree: only used to describe the sample
  - used_last_month, plan_which: raw answers that contain free text
    (their yes/no columns used_* and plan_* stay in the public file)

Input:  data/private/respondents_private.csv  (written by 01_clean_data.py, not in the repository)
Output: data/clean/respondents_clean.csv       (public)

Run from the repository root:  python analysis/make_public_data.py
01_clean_data.py uses the same list, so both ways give the same public file.
"""
import pandas as pd

PRIVATE_COLS = ["age", "gender", "field", "degree", "used_last_month", "plan_which"]


def make_public(df):
    """Return the respondent table without the private columns."""
    return df.drop(columns=PRIVATE_COLS)


if __name__ == "__main__":
    full = pd.read_csv("data/private/respondents_private.csv", dtype=str, keep_default_na=False)
    public = make_public(full)
    public.to_csv("data/clean/respondents_clean.csv", index=False)
    print(f"{len(public)} respondents, {full.shape[1]} -> {public.shape[1]} columns")
    print("removed:", ", ".join(PRIVATE_COLS))
