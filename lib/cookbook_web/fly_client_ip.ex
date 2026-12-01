defmodule CookbookWeb.FlyClientIP do
  @moduledoc """
  Sets `conn.remote_ip` to the visitor's IP address when running behind Fly's proxy.

  On Fly, every request reaches the app through Fly's proxy, so `remote_ip` is
  the proxy's address for all visitors. The proxy puts the real client address
  in the `fly-client-ip` header. Per-IP limits, such as failed log ins, need it.

  Only plug this in when the app runs behind Fly's proxy, otherwise clients can
  pick their own IP address by sending the header.
  """

  @behaviour Plug

  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    with [value] <- get_req_header(conn, "fly-client-ip"),
         {:ok, ip} <-
           value |> String.trim() |> String.to_charlist() |> :inet.parse_strict_address() do
      %{conn | remote_ip: ip}
    else
      _ -> conn
    end
  end
end
