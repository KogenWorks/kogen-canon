1. `tests := []struct{ name string; in X; want Y; wantErr error }{...}`.
2. `for _, tc := range tests { t.Run(tc.name, func(t *testing.T) { t.Parallel(); ... }) }`.
3. Compare errors with `errors.Is(err, tc.wantErr)`.
4. Message: `t.Errorf("F(%v) = %v, want %v", tc.in, got, tc.want)`.
5. Add the case that failed in the bug report first.
