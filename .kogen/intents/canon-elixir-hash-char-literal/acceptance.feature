Feature: Keep code after Elixir hash character literals visible

  Scenario: The reported bare hash literal does not hide the call
    Given canon-elixir-hash-char-literal: the Elixir library source is:
      """
      defmodule Foo.Bar do
        def f(c), do: if c == ?#, do: System.get_env("SECRET")
      end
      """
    Then canon-elixir-hash-char-literal: the check exits 1 with this exact output:
      """
      elixir-env-in-lib lib/reader.ex:2 environment access outside a Config or Release module
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 1
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """

  Scenario: An escaped hash exposes the call without exposing comments or exempt modules
    Given canon-elixir-hash-char-literal: the Elixir library source is:
      """
      defmodule Foo.Bar do
        def f(c), do: if c == ?\#, do: System.get_env("SECRET")
        # System.get_env("SECRET")
        foo?# System.get_env("SECRET")
        x# comment System.get_env("SECRET")
        foo?\# System.get_env("SECRET")
      end
      defmodule App.Config do
        def f(c), do: if c == ?#, do: System.get_env("SECRET")
      end
      defmodule App.Release do
        def f(c), do: if c == ?\#, do: System.get_env("SECRET")
      end
      """
    Then canon-elixir-hash-char-literal: the check exits 1 with this exact output:
      """
      elixir-env-in-lib lib/reader.ex:2 environment access outside a Config or Release module
      exunit-serial-without-reason: 0
      elixir-env-in-lib: 1
      per-test-db: 0
      swallowed-errors: 0
      home-config-defaults: 0
      handwritten-test-db: 0
      duplicate-code-block: 0
      """

  Scenario: The shared lexer emits comments rather than character literals as tokens
    Given canon-elixir-hash-char-literal: these source lines each contain a hash to classify:
      """
      ?# + 1
      c == ?\#
      foo?#
      x# comment
      # comment
      foo?\#
      """
    Then canon-elixir-hash-char-literal: the classifier and tokenizer report in order:
      """
      literal=true token=false
      literal=true token=false
      literal=false token=true
      literal=false token=true
      literal=false token=true
      literal=false token=true
      """
