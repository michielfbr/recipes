defmodule CookbookWeb.HealthCheckTest do
  use CookbookWeb.ConnCase, async: true

  # "/health" is served by a plug in the endpoint, not the router, so it is not a verified route.
  test "GET /health returns ok when the database is reachable", %{conn: conn} do
    conn = get(conn, "/health")

    assert text_response(conn, 200) == "ok"
  end

  test "GET /health skips the session", %{conn: conn} do
    conn = get(conn, "/health")

    refute Map.has_key?(conn.resp_cookies, "_cookbook_key")
  end
end
