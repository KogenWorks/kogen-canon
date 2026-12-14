1. Repeat baseline and candidate on the same host with matched load, cache state, seed, command and worker count. Vary only the factor under test.
2. Compare test identities, failures, exclusions and skips. Verify the same broken control still fails.
3. Report full wall times and spread. Label subset timings separately. A changed workload cannot prove a speedup.
