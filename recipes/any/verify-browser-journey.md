1. Seed data, then open the real entry page as the intended user. Never supply the link under test from a fixture.
2. Wait for the visible control, activate it and assert the destination content. In Playwright, wait for the locator instead of networkidle.
3. Remove the control in a disposable copy. The journey must fail there even if the destination still works. Restore it and rerun.
