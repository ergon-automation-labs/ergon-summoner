defmodule BotArmySummoner.ProposalGenerator do
  @moduledoc """
  Transforms Sovereign Signals into actionable proposals.
  """
  require Logger

  @prompt_template """
  You are the Sovereign Summoner. You have received a high-confidence signal that something in the system requires immediate attention.
  Your job is to transform this signal into a formal "Proposal" for an agent to execute.

  Signal Details:
  %s

  A Proposal must be structured as follows:
  {
    "proposal_id": "unique-uuid",
    "title": "Concise, action-oriented title",
    "priority": "Critical" | "High" | "Medium",
    "context": "Detailed explanation of the problem and why it is now a priority",
    "proposed_action": "The exact first steps an agent should take",
    "verification": "How the agent proves this is fixed",
    "tags": ["lane", "type"]
  }

  Respond ONLY with the JSON object.
  """

  def generate(signal_data) do
    prompt = String.replace(@prompt_template, "%s", Jason.encode!(signal_data))

    case BotArmyLibraryRuntime.LLM.request_chat(prompt) do
      {:ok, response} ->
        parse_proposal(response)

      {:error, reason} ->
        Logger.error("Summoner LLM request failed: #{inspect(reason)}")
        {:error, :llm_failure}
    end
  end

  defp parse_proposal(response) do
    case Jason.decode(extract_json(response)) do
      {:ok, proposal} when is_map(proposal) ->
        {:ok, proposal}

      _ ->
        Logger.warning("Summoner response was not a valid JSON proposal: #{inspect(response)}")
        {:error, :parse_failure}
    end
  end

  defp extract_json(text) do
    case Regex.run(~r/\{.*\},?\s*$/ms, text) do
      [match | _] -> match
      _ -> text
    end
  end
end
