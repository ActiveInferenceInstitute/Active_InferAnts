defmodule ActiveInference.Agent do
  @moduledoc """
  A discrete active inference agent, run as a GenServer.

  Perception minimizes variational free energy and planning minimizes expected
  free energy, as defined in ../FREE_ENERGY.md.
  """

  use GenServer

  # P(o|s), one row per observation
  @a_matrix [
    [0.8, 0.1, 0.1, 0.3],
    [0.1, 0.8, 0.1, 0.4],
    [0.1, 0.1, 0.8, 0.3]
  ]
  # Per action: probability of staying, and of moving to the next state
  @b_matrix [{0.9, 0.1}, {0.1, 0.9}]
  # Log preferences over observations
  @c_vector [0.0, 0.5, 0.0]
  @prior [0.25, 0.25, 0.25, 0.25]

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, :ok, Keyword.put_new(opts, :name, __MODULE__))
  end

  @doc "Return the current beliefs."
  def get_beliefs(server \\ __MODULE__), do: GenServer.call(server, :beliefs)

  @doc "Run one perception-action cycle for a 1-based observation."
  def step(observation, server \\ __MODULE__) do
    GenServer.call(server, {:step, observation})
  end

  @impl true
  def init(:ok), do: {:ok, %{beliefs: @prior, prior: @prior}}

  @impl true
  def handle_call(:beliefs, _from, state), do: {:reply, state.beliefs, state}

  def handle_call({:step, observation}, _from, state) do
    beliefs = update_beliefs(state.prior, observation)
    vfe = variational_free_energy(beliefs, state.prior, observation)
    efe = Enum.map(1..length(@b_matrix), &expected_free_energy(beliefs, &1))
    action = Enum.find_index(efe, &(&1 == Enum.min(efe))) + 1

    reply = %{vfe: vfe, efe: efe, action: action, beliefs: beliefs}
    # The predicted beliefs become the next prior.
    {:reply, reply, %{beliefs: beliefs, prior: predict_beliefs(beliefs, action)}}
  end

  @doc "Exact posterior q(s) proportional to P(o|s) p(s)."
  def update_beliefs(prior, observation) do
    joint = Enum.zip_with(likelihood(observation), prior, &*/2)
    total = Enum.sum(joint)
    Enum.map(joint, &(&1 / total))
  end

  @doc "Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]."
  def variational_free_energy(beliefs, prior, observation) do
    Enum.zip([beliefs, prior, likelihood(observation)])
    |> Enum.filter(fn {q, _, _} -> q > 0 end)
    |> Enum.map(fn {q, p, l} -> q * (:math.log(q) - :math.log(p) - :math.log(l)) end)
    |> Enum.sum()
  end

  @doc "q(s'|a)."
  def predict_beliefs(beliefs, action) do
    {stay, advance} = Enum.at(@b_matrix, action - 1)
    previous = [List.last(beliefs) | Enum.drop(beliefs, -1)]
    Enum.zip_with(beliefs, previous, fn q, before -> stay * q + advance * before end)
  end

  @doc "Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]."
  def expected_free_energy(beliefs, action) do
    predicted = predict_beliefs(beliefs, action)
    log_norm = :math.log(Enum.sum(Enum.map(@c_vector, &:math.exp/1)))

    Enum.zip_with(@a_matrix, @c_vector, fn row, preference ->
      q_o = dot(row, predicted)
      risk = q_o * (:math.log(q_o) - (preference - log_norm))
      ambiguity = -dot(Enum.map(row, &(&1 * :math.log(&1))), predicted)
      risk + ambiguity
    end)
    |> Enum.sum()
  end

  defp likelihood(observation), do: Enum.at(@a_matrix, observation - 1)

  defp dot(xs, ys), do: Enum.sum(Enum.zip_with(xs, ys, &*/2))
end
