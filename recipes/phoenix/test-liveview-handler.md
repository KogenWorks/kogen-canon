1. `{:ok, view, _} = live(conn, ~p"/path")` with the data the page needs created by a factory.
2. `view |> element("#id") |> render_click()` (or `form/3 |> render_submit()`); the element is the one the template renders.
3. Assert the new rendered text with `render(view)`; use `assert_redirect` or `assert_patch` for navigation.
4. Assert the side effect (row written, message received); not only the label.
5. Add the error case: invalid form data shows the error text.
