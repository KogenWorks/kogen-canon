1. List shared writes to databases, files, ports and process state. Isolate each writer or serialize just the conflicting tests.
2. Balance groups by measured duration. Try one, two and four workers within CPU and database limits.
3. Preserve deliberate races and independent connections. Reject any run with lost coverage, new failures or slower wall time.
