Feature: Preserve production runtime config scope around keyword atoms and calls
  This feature covers if config_env() == :prod do ... end with and without a real else.

  Scenario: Report the fallback after the else atom
    Given canon-home-config-else-atom: a Mix repository with this runtime config:
      """
      if config_env() == :prod do
        mode = :else
        url = System.get_env("API_URL") || "http://localhost:4000"
      end
      """
    When canon-home-config-else-atom: I run kogen-canon check on the repository
    Then canon-home-config-else-atom: the check exits 1 with exactly these home-config-defaults lines:
      """
      home-config-defaults config/runtime.exs:3 production environment fallback contains a home or example value
      home-config-defaults: 1
      """

  Scenario: Stop at a real else after opening-keyword atoms
    Given canon-home-config-else-atom: a Mix repository with this runtime config:
      """
      if config_env() == :prod do
        mode = :do
        handler = :fn
        url = System.get_env("API_URL") || "http://localhost:4000"
      else
        url = System.get_env("API_URL") || "http://localhost:4000"
      end
      """
    When canon-home-config-else-atom: I run kogen-canon check on the repository
    Then canon-home-config-else-atom: the check exits 1 with exactly these home-config-defaults lines:
      """
      home-config-defaults config/runtime.exs:4 production environment fallback contains a home or example value
      home-config-defaults: 1
      """

  Scenario: Pass nested real else and an end atom before the production boundary
    Given canon-home-config-else-atom: a Mix repository with this runtime config:
      """
      if config_env() == :prod do
        handler = fn enabled ->
          if enabled do
            :on
          else
            :off
          end
        end
        mode = :end
        url = System.get_env("API_URL") || "http://localhost:4000"
      else
        url = System.get_env("API_URL") || "http://localhost:4000"
      end
      """
    When canon-home-config-else-atom: I run kogen-canon check on the repository
    Then canon-home-config-else-atom: the check exits 1 with exactly these home-config-defaults lines:
      """
      home-config-defaults config/runtime.exs:10 production environment fallback contains a home or example value
      home-config-defaults: 1
      """

  Scenario Outline: Keep the production boundary around qualified keyword calls
    Given canon-home-config-else-atom: a Mix repository with this runtime config:
      """
      if config_env() == :prod do
        mode = Example.<keyword>()
        url = System.get_env("API_URL") || "http://localhost:4000"
      else
        url = System.get_env("API_URL") || "http://localhost:4000"
      end
      """
    When canon-home-config-else-atom: I run kogen-canon check on the repository
    Then canon-home-config-else-atom: the check exits 1 with exactly these home-config-defaults lines:
      """
      home-config-defaults config/runtime.exs:3 production environment fallback contains a home or example value
      home-config-defaults: 1
      """

    Examples:
      | keyword |
      | do      |
      | fn      |
      | end     |
      | else    |
