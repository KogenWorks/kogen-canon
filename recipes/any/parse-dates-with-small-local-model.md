1. Put a calendar in the prompt: today plus the next 28 days, one line per day with its weekday name, and a second list by weekday. Tell the model to look dates up in it, not to compute them.
2. Add a few worked examples (six were enough) that cover relative days, weekdays and repeats.
3. Do not force a JSON schema if it lowers accuracy; ask for JSON in the prompt and parse the reply.
4. Keep temperature 0.
5. Tune on one sentence set and report accuracy on a held-out set; count a sentence as right only when every field is right, and report both counts (for example 18 of 40 against 34 of 40).
