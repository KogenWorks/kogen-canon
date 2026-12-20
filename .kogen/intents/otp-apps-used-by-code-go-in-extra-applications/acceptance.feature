Feature: OTP applications used by Elixir code go in extra_applications
  This feature checks rules/elixir/otp.md, INDEX.tsv, SOURCES.md and the built kogen-canon rules command
  on Elixir and Go fixture repositories.

  Scenario: EO7 in rules/elixir/otp.md requires listing used OTP apps in extra_applications
    Then otp-apps-used-by-code-go-in-extra-applications: "rules/elixir/otp.md" defines rule "EO7" after "EO6" requiring used OTP apps in extra_applications
    And otp-apps-used-by-code-go-in-extra-applications: "rules/elixir/otp.md" keeps its six existing lines word for word:
      """
      - EO1. A process that must flush in `terminate/2` traps exits.
      - EO2. `init/1` returns fast; do slow work in `handle_continue/2`.
      - EO3. Run tasks under `Task.Supervisor`, not bare `Task.async` in long-lived processes.
      - EO4. `Task.async_stream/3` is lazy; consume it (`Stream.run/1`).
      - EO5. Name dynamic processes with `{:via, Registry, ...}`, never atoms built from input.
      - EO6. Pass async tasks the values they need, not the socket, conn or whole struct.
      """

  Scenario: kogen-canon rules delivers EO7 to Elixir projects in build and review only
    Given otp-apps-used-by-code-go-in-extra-applications: a fixture repository with "mix.exs"
    And otp-apps-used-by-code-go-in-extra-applications: a second fixture repository with "go.mod"
    When otp-apps-used-by-code-go-in-extra-applications: I run kogen-canon rules on both repositories with phases "build" and "review"
    Then otp-apps-used-by-code-go-in-extra-applications: the "mix.exs" repository in phase "build" exits 0 and prints an "EO7" rule line containing "extra_applications"
    And otp-apps-used-by-code-go-in-extra-applications: the "mix.exs" repository in phase "review" exits 0 and prints a "Breach: EO7." line containing "extra_applications"
    And otp-apps-used-by-code-go-in-extra-applications: the "mix.exs" repository in phase "review" prints no line starting with "Recipe "
    And otp-apps-used-by-code-go-in-extra-applications: the "go.mod" repository in phases "build" and "review" exits 0 and prints neither "EO7." nor "extra_applications"

  Scenario: INDEX.tsv metadata and SOURCES.md row match the updated file
    Then otp-apps-used-by-code-go-in-extra-applications: the INDEX.tsv row of "rules/elixir/otp.md" has the exact file byte count, keeps stack "elixir", globs "lib/**/*.ex" and kind "rules", and includes keywords "GenServer,Task,Supervisor,Registry,init,inets,httpc,extra_applications"
    And otp-apps-used-by-code-go-in-extra-applications: "SOURCES.md" has a table row for "EO7" and keeps rows for "EO1, EO2, EO3, EO4, EO5, EO6"
