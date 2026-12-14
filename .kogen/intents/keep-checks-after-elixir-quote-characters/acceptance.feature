Feature: Keep Elixir checks after quote character literals
  This feature runs the actual kogen-canon check command on Elixir fixture repositories whose module attribute is a character literal such as ?" or ?' followed by code that one of four checks must still report.

  Scenario Outline: A quote character literal does not hide a hand-written database call
    Given keep-checks-after-elixir-quote-characters: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/m_test.exs" containing:
      """
      defmodule M do
        @q <char>
        Repo.start_link()
        @s "done"
        @a 'other'
      end
      """
    When keep-checks-after-elixir-quote-characters: I run the check command
    Then keep-checks-after-elixir-quote-characters: the exit code is 1
    And keep-checks-after-elixir-quote-characters: the findings are exactly:
      | handwritten-test-db test/m_test.exs:3 |

    Examples:
      | char |
      | ?"   |
      | ?'   |
      | 65   |
      | ?#   |

  Scenario Outline: A quote character literal does not hide a serial test module
    Given keep-checks-after-elixir-quote-characters: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/m_test.exs" containing:
      """
      defmodule M do
        @q <char>
        use App.DataCase
        @s "done"
        @a 'other'
      end
      """
    When keep-checks-after-elixir-quote-characters: I run the check command
    Then keep-checks-after-elixir-quote-characters: the exit code is 1
    And keep-checks-after-elixir-quote-characters: the findings are exactly:
      | exunit-serial-without-reason test/m_test.exs:3 |

    Examples:
      | char |
      | ?"   |
      | ?'   |
      | 65   |
      | ?#   |

  Scenario Outline: A quote character literal does not hide an environment read
    Given keep-checks-after-elixir-quote-characters: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "lib/m.ex" containing:
      """
      defmodule M do
        @q <char>
        def value, do: System.get_env("SECRET")
        @s "done"
        @a 'other'
      end
      """
    When keep-checks-after-elixir-quote-characters: I run the check command
    Then keep-checks-after-elixir-quote-characters: the exit code is 1
    And keep-checks-after-elixir-quote-characters: the findings are exactly:
      | elixir-env-in-lib lib/m.ex:3 |

    Examples:
      | char |
      | ?"   |
      | ?'   |
      | 65   |
      | ?#   |

  Scenario Outline: A quote character literal does not hide a database created by a test
    Given keep-checks-after-elixir-quote-characters: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/m_test.exs" containing:
      """
      defmodule M do
        @q <char>
        test "direct" do
          storage_up(database: "x")
        end
        @s "done"
        @a 'other'
      end
      """
    When keep-checks-after-elixir-quote-characters: I run the check command
    Then keep-checks-after-elixir-quote-characters: the exit code is 1
    And keep-checks-after-elixir-quote-characters: the findings are exactly:
      | per-test-db test/m_test.exs:4 |

    Examples:
      | char |
      | ?"   |
      | ?'   |
      | 65   |
      | ?#   |

  Scenario Outline: Test blocks stay intact around a quote character literal
    Given keep-checks-after-elixir-quote-characters: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/inside_test.exs" containing:
      """
      defmodule M do
        test "direct" do
          y = <char>
          storage_up(database: "z")
        end
        @t "done"
        @a 'other'
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/before_test.exs" containing:
      """
      defmodule M do
        test "quiet" do
          x = <char>
        end
        def make, do: storage_up(database: "y")
        test "direct" do
          storage_up(database: "z")
        end
        @t "done"
        @a 'other'
      end
      """
    When keep-checks-after-elixir-quote-characters: I run the check command
    Then keep-checks-after-elixir-quote-characters: the exit code is 1
    And keep-checks-after-elixir-quote-characters: the findings are exactly:
      | per-test-db test/inside_test.exs:4 |
      | per-test-db test/before_test.exs:7 |

    Examples:
      | char |
      | ?"   |
      | ?'   |

  Scenario: Comments, quoted examples, predicate names and exemptions are kept after quote character literals
    Given keep-checks-after-elixir-quote-characters: a repository file "mix.exs" containing:
      """
      defmodule App.MixProject do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/support/data_case.ex" containing:
      """
      defmodule App.DataCase do
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "lib/m.ex" containing:
      """
      defmodule M do
        @q empty?"System.get_env(1)"
        @r ?" # System.get_env("A")
        @s "System.get_env(\"B\")"
        def value, do: System.get_env("C")
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "lib/config.ex" containing:
      """
      defmodule App.Config do
        @q ?'
        def port, do: System.get_env("PORT")
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/own_test.exs" containing:
      """
      defmodule M do
        use App.DataCase, async: true
        @q ?"
        Repo.start_link()
        @s "Repo.checkout()" # Repo.checkout()
      end
      """
    And keep-checks-after-elixir-quote-characters: a repository file "test/pred_test.exs" containing:
      """
      defmodule M do
        @q empty?"Repo.start_link()"
        @r ?'
        @s "Repo.checkout()" # Repo.checkout()
      end
      """
    When keep-checks-after-elixir-quote-characters: I run the check command
    Then keep-checks-after-elixir-quote-characters: the exit code is 1
    And keep-checks-after-elixir-quote-characters: the findings are exactly:
      | elixir-env-in-lib lib/m.ex:5 |
    And keep-checks-after-elixir-quote-characters: the existing Go test TestElixirEnvBlockWords passes
    And keep-checks-after-elixir-quote-characters: the existing Go test TestHandwrittenDBModuleOwnership passes
    And keep-checks-after-elixir-quote-characters: the existing Go test TestDatabaseCreation passes
