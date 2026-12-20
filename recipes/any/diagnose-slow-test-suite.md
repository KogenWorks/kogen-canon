1. Time the full suite with normal concurrency. Record setup, process startup, test execution and teardown separately.
2. Trace start and finish times. Find the longest chain of dependent work. Overlapping durations do not add up to wall time.
3. If one scenario dominates, measure its repeated setup before adding workers. Follow measure-test-suite-improvements.
4. If the machine shows no idle CPU during the run, do not tune concurrency limits, database durability flags, a RAM disk or scheduler flags; none of them moved the wall time by more than noise. Count the operating-system processes the run starts and the summed CPU seconds per test file, then move or share the heaviest files and cut processes.
