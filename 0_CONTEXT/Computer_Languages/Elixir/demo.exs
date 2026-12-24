# Active Inference Demo in Elixir

IO.puts("Elixir Active Inference Demo")
IO.puts("============================")

{:ok, _pid} = ActiveInference.Agent.start_link()

format = fn values ->
  "[" <> Enum.map_join(values, ", ", &:erlang.float_to_binary(&1, decimals: 4)) <> "]"
end

for {observation, cycle} <- Enum.with_index([1, 2, 3, 1, 2], 1) do
  %{vfe: vfe, efe: efe, action: action, beliefs: beliefs} =
    ActiveInference.Agent.step(observation)

  IO.puts(
    "Cycle #{cycle}: Observation=#{observation}, " <>
      "VFE=#{:erlang.float_to_binary(vfe, decimals: 4)}, EFE=#{format.(efe)}, " <>
      "Action=#{action}, Beliefs=#{format.(beliefs)}"
  )
end
