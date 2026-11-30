defmodule CookbookWeb.HealthCheck do
  @moduledoc """
  Answers `GET /health` for Fly's health checks.

  Plugged at the top of the endpoint, so checks skip request logging,
  sessions and the router. Returns 200 when the database answers, and
  503 otherwise, so a broken `DATABASE_URL` marks the machine unhealthy.
  """

  @behaviour Plug

  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(%Plug.Conn{method: "GET", path_info: ["health"]} = conn, _opts) do
    {status, body} =
      case Ecto.Adapters.SQL.query(Cookbook.Repo, "SELECT 1", []) do
        {:ok, _result} -> {200, "ok"}
        {:error, _reason} -> {503, "database unavailable"}
      end

    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(status, body)
    |> halt()
  end

  def call(conn, _opts), do: conn
end
