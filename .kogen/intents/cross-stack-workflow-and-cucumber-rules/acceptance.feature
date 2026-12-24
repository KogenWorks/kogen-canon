Feature: Cross-stack workflow and Cucumber step-file rules
  This feature runs the built kogen-canon rules command on fixture folders and
  reads the rule files, INDEX.tsv and SOURCES.md. The SHA-256 values are those
  of the three rule files before the new rules were appended.

  Scenario: A Go folder gets AC9, AC10 and AT13
    Given cross-stack-workflow-and-cucumber-rules: a folder "go" with only the file "go.mod" containing "module example.com/demo"
    When cross-stack-workflow-and-cucumber-rules: I run kogen-canon rules on each folder in the phases build, review and doctor
    Then cross-stack-workflow-and-cucumber-rules: the folder "go" prints each of these lines exactly once in the phases build and doctor:
      """
      AC9. Parse source code, manifests and HTML with the language's own parser or AST library, never with hand-written regexes or tokenizers.
      AC10. Before finishing, check every requirement of the Intent line by line against the final diff, and restore untouched tests and existing behavior without loosening assertions.
      AT13. Never bind port 0, close the socket and reuse that port number in a test or fixture, and never put tight inner wall-clock deadlines on test setup or local state waits where the runner's test timeout guards hangs.
      """
    And cross-stack-workflow-and-cucumber-rules: the folder "go" prints "Breach: " followed by each of these lines exactly once in the phase review:
      """
      AC9. Parse source code, manifests and HTML with the language's own parser or AST library, never with hand-written regexes or tokenizers.
      AC10. Before finishing, check every requirement of the Intent line by line against the final diff, and restore untouched tests and existing behavior without loosening assertions.
      AT13. Never bind port 0, close the socket and reuse that port number in a test or fixture, and never put tight inner wall-clock deadlines on test setup or local state waits where the runner's test timeout guards hangs.
      """

  Scenario: Only a Cucumber folder gets CS5, CS6 and CS7
    Given cross-stack-workflow-and-cucumber-rules: a folder "cucumber" with only the file "package.json" containing:
      """
      {"devDependencies": {"@cucumber/cucumber": "^11.0.0"}}
      """
    And cross-stack-workflow-and-cucumber-rules: a folder "go" with only the file "go.mod" containing "module example.com/demo"
    And cross-stack-workflow-and-cucumber-rules: a folder "site" with only the file "package.json" containing "{}"
    When cross-stack-workflow-and-cucumber-rules: I run kogen-canon rules on each folder in the phases build, review and doctor
    Then cross-stack-workflow-and-cucumber-rules: the folder "cucumber" prints each of these lines exactly once in the phase build:
      """
      CS5. Never call blocking subprocess APIs (`spawnSync`, `execFileSync`, `execSync`) while an HTTP server or driver listener in the same Node process must answer requests from that child; use `spawn` or `execFile` and await exit.
      CS6. Never build applications, install dependencies or start heavy services in a `BeforeAll` hook; build lazily inside the scenario's own step.
      CS7. Locate external tools such as Chrome via `PATH` or an environment variable, never a single hardcoded `/usr/bin/...` path.
      """
    And cross-stack-workflow-and-cucumber-rules: the folder "cucumber" prints "Breach: " followed by each of these lines exactly once in the phase review:
      """
      CS5. Never call blocking subprocess APIs (`spawnSync`, `execFileSync`, `execSync`) while an HTTP server or driver listener in the same Node process must answer requests from that child; use `spawn` or `execFile` and await exit.
      CS6. Never build applications, install dependencies or start heavy services in a `BeforeAll` hook; build lazily inside the scenario's own step.
      CS7. Locate external tools such as Chrome via `PATH` or an environment variable, never a single hardcoded `/usr/bin/...` path.
      """
    And cross-stack-workflow-and-cucumber-rules: the folder "go" prints no rule with the id "CS5", "CS6" or "CS7" in any phase
    And cross-stack-workflow-and-cucumber-rules: the folder "site" prints no rule with the id "CS5", "CS6" or "CS7" in any phase

  Scenario: INDEX.tsv and SOURCES.md record the new rules
    Then cross-stack-workflow-and-cucumber-rules: the INDEX.tsv row of "rules/any/code.md" states the byte count that "wc -c" gives
    And cross-stack-workflow-and-cucumber-rules: the INDEX.tsv row of "rules/any/tests.md" states the byte count that "wc -c" gives
    And cross-stack-workflow-and-cucumber-rules: the INDEX.tsv row of "rules/cucumber/step-files.md" states the byte count that "wc -c" gives
    And cross-stack-workflow-and-cucumber-rules: the INDEX.tsv rows have these values:
      | path | stack | globs | keywords | kind | check_could_replace | model_follows_unprompted |
      | rules/any/code.md | any | **/* | change,comment,fallback,remove,scope | rules | AC2:none;AC4:none;AC5:none;AC7:none;AC8:none;AC9:none;AC10:none | AC2:no;AC4:no;AC5:no;AC7:no;AC8:unknown;AC9:no;AC10:no |
      | rules/any/tests.md | any | test/**,*_test.*,*.test.* | test,assert,regression,skip | rules | AT1:none;AT2:OptimumCredo ImplementationHelperInAssertion partial;AT3:none;AT7:none;AT8:OptimumCredo HttpClientInTest partial;AT9:none;AT10:none;AT13:none | AT1:no;AT2:no;AT3:no;AT7:no;AT8:no;AT9:no;AT10:no;AT13:no |
      | rules/cucumber/step-files.md | cucumber | features/**,test/**,tests/** | Cucumber,World,hook,After,step files,spawnSync,BeforeAll,PATH,Chrome | rules | CS1:none;CS2:none;CS3:none;CS4:none;CS5:none;CS6:none;CS7:none | CS1:no;CS2:no;CS3:no;CS4:no;CS5:no;CS6:no;CS7:no |
    And cross-stack-workflow-and-cucumber-rules: SOURCES.md has exactly one row with a source for each of the ids "AC9 AC10 AT13 CS5 CS6 CS7"

  Scenario: The existing rules stay as they are and the tests pass
    Then cross-stack-workflow-and-cucumber-rules: the file "rules/any/code.md" is its old content with SHA-256 "7ab902d401120037382609c58691f36d853f09a14a9d3b54138aa4339b61067d" followed by exactly these lines:
      """
      - AC9. Parse source code, manifests and HTML with the language's own parser or AST library, never with hand-written regexes or tokenizers.
      - AC10. Before finishing, check every requirement of the Intent line by line against the final diff, and restore untouched tests and existing behavior without loosening assertions.
      """
    And cross-stack-workflow-and-cucumber-rules: the file "rules/any/tests.md" is its old content with SHA-256 "e54803fe1fa0e563b355c13783fc0c0f9e0b83b1bb2f6e5755c8d0b2fce55318" followed by exactly these lines:
      """
      - AT13. Never bind port 0, close the socket and reuse that port number in a test or fixture, and never put tight inner wall-clock deadlines on test setup or local state waits where the runner's test timeout guards hangs.
      """
    And cross-stack-workflow-and-cucumber-rules: the file "rules/cucumber/step-files.md" is its old content with SHA-256 "4f3a6d4076f9b39a46ea9256b3afbd40ce1c11e8989c2a379a7360ab31c546a3" followed by exactly these lines:
      """
      - CS5. Never call blocking subprocess APIs (`spawnSync`, `execFileSync`, `execSync`) while an HTTP server or driver listener in the same Node process must answer requests from that child; use `spawn` or `execFile` and await exit.
      - CS6. Never build applications, install dependencies or start heavy services in a `BeforeAll` hook; build lazily inside the scenario's own step.
      - CS7. Locate external tools such as Chrome via `PATH` or an environment variable, never a single hardcoded `/usr/bin/...` path.
      """
    And cross-stack-workflow-and-cucumber-rules: the command "go test ./..." passes in the repository
