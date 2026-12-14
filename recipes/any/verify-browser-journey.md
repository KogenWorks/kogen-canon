1. Seed data and open the real page. Never supply the control under test from a fixture.
2. Locate the visible control by role and exact approved name. For keyboard checks, verify focus on that same control before pressing Enter. Assert the resulting content or state. In Playwright, wait for the locator instead of networkidle.
3. In a disposable copy, misroute that control and leave a different link to the correct destination. Require failure. Remove the original and require failure again. Restore it and rerun.
