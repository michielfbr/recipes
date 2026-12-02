defmodule Cookbook.Storage.S3Test do
  use ExUnit.Case, async: true

  alias Cookbook.Storage.S3

  @moduletag :capture_log

  defp stub(fun), do: Req.Test.stub(S3, fun)

  defp capture_request(status) do
    test_pid = self()

    stub(fn conn ->
      {:ok, body, conn} = Plug.Conn.read_body(conn)
      send(test_pid, {:request, conn, body})
      Plug.Conn.send_resp(conn, status, "")
    end)
  end

  describe "put/3" do
    test "uploads the data to the bucket, signed and with its content type" do
      capture_request(200)

      assert S3.put("recipes/1/photo.jpg", "jpeg bytes", "image/jpeg") == :ok

      assert_receive {:request, conn, "jpeg bytes"}
      assert conn.method == "PUT"
      assert conn.host == "storage.test"
      assert conn.request_path == "/test-bucket/recipes/1/photo.jpg"
      assert Plug.Conn.get_req_header(conn, "content-type") == ["image/jpeg"]
      assert [authorization] = Plug.Conn.get_req_header(conn, "authorization")
      assert authorization =~ "AWS4-HMAC-SHA256 Credential=test-access-key/"
      assert authorization =~ "/auto/s3/aws4_request"
    end

    test "returns an error when the bucket refuses" do
      capture_request(403)

      assert S3.put("recipes/1/photo.jpg", "jpeg bytes", "image/jpeg") ==
               {:error, {:status, 403}}
    end
  end

  describe "delete/1" do
    test "deletes the object" do
      capture_request(204)

      assert S3.delete("recipes/1/photo.jpg") == :ok

      assert_receive {:request, conn, ""}
      assert conn.method == "DELETE"
      assert conn.request_path == "/test-bucket/recipes/1/photo.jpg"
    end

    test "is fine when the object is already gone" do
      capture_request(404)

      assert S3.delete("recipes/1/photo.jpg") == :ok
    end

    test "returns an error when the bucket refuses" do
      capture_request(403)

      assert S3.delete("recipes/1/photo.jpg") == {:error, {:status, 403}}
    end
  end

  test "origin/0 is the scheme and host of the endpoint, for the content security policy" do
    assert S3.origin() == "https://storage.test"
  end

  describe "url/2" do
    test "is a signed GET URL for the object, starting at midnight UTC and lasting two days" do
      uri = "recipes/1/photo.jpg" |> S3.url(~U[2026-12-02 15:30:00Z]) |> URI.parse()
      query = URI.decode_query(uri.query)

      assert uri.scheme == "https"
      assert uri.host == "storage.test"
      assert uri.path == "/test-bucket/recipes/1/photo.jpg"
      assert query["X-Amz-Date"] == "20261202T000000Z"
      assert query["X-Amz-Expires"] == "172800"
      assert query["X-Amz-Credential"] == "test-access-key/20261202/auto/s3/aws4_request"
      assert query["X-Amz-Signature"] =~ ~r/^[0-9a-f]{64}$/
    end

    test "is the same all day, so the browser can cache the image" do
      morning = S3.url("recipes/1/photo.jpg", ~U[2026-12-02 00:00:01Z])
      evening = S3.url("recipes/1/photo.jpg", ~U[2026-12-02 23:59:59Z])
      next_day = S3.url("recipes/1/photo.jpg", ~U[2026-12-03 00:00:01Z])

      assert morning == evening
      refute morning == next_day
    end

    test "differs per object" do
      now = ~U[2026-12-02 12:00:00Z]

      refute S3.url("recipes/1/photo.jpg", now) == S3.url("recipes/2/photo.jpg", now)
    end
  end
end
