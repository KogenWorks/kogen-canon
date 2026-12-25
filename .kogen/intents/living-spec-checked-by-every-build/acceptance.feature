Feature: Living specification checked by every build

  This feature verifies that kogen-canon provides a zero-dependency Go living
  specification under spec/, runs cleanly via sh spec/check.sh without leaving
  spec/ dirty, and is registered as the spec check in .kogen/project.yaml.

  Scenario: Living specification layout and Quint note exist
    Given living-spec-checked-by-every-build: the repository root is available
    Then living-spec-checked-by-every-build: the living specification layout and Quint explanation exist

  Scenario: Living specification script passes and leaves spec clean
    Given living-spec-checked-by-every-build: the repository root is available
    When living-spec-checked-by-every-build: the living specification script is run
    Then living-spec-checked-by-every-build: the living specification passes cleanly without modifying spec

  Scenario: Project configuration registers the spec check
    Given living-spec-checked-by-every-build: the repository root is available
    Then living-spec-checked-by-every-build: the project configuration registers the spec check after go-test
