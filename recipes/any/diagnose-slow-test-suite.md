1. Time the full suite with normal concurrency. Record setup, process startup, test execution and teardown separately.
2. Trace start and finish times. Find the longest chain of dependent work. Overlapping durations do not add up to wall time.
3. If one scenario dominates, measure its repeated setup before adding workers. Follow measure-test-suite-improvements.
