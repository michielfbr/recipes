defmodule CookbookWeb.FlyClientIPTest do
  use ExUnit.Case, async: true

  import Plug.Conn
  import Plug.Test

  alias CookbookWeb.FlyClientIP

  defp call(conn), do: FlyClientIP.call(conn, FlyClientIP.init([]))

  test "uses the IPv4 address from the fly-client-ip header" do
    conn = conn(:get, "/") |> put_req_header("fly-client-ip", "203.0.113.7") |> call()

    assert conn.remote_ip == {203, 0, 113, 7}
  end

  test "uses the IPv6 address from the fly-client-ip header" do
    conn = conn(:get, "/") |> put_req_header("fly-client-ip", "2001:db8::1") |> call()

    assert conn.remote_ip == {0x2001, 0xDB8, 0, 0, 0, 0, 0, 1}
  end

  test "keeps remote_ip without the header" do
    conn = conn(:get, "/") |> call()

    assert conn.remote_ip == {127, 0, 0, 1}
  end

  test "keeps remote_ip when the header is not an IP address" do
    conn = conn(:get, "/") |> put_req_header("fly-client-ip", "not-an-ip") |> call()

    assert conn.remote_ip == {127, 0, 0, 1}
  end
end
