defmodule Cookbook.Storage.S3 do
  @moduledoc """
  Stores files in an S3 bucket, such as Fly's Tigris object storage.

  The bucket is private. `url/1` gives a signed URL that the browser can load
  the file from. The signature starts at midnight UTC and lasts two days, so
  the URL of a file stays the same all day (and the browser can cache it),
  and is still valid for at least a day after the page is shown.

  ## Configuration

  `fly storage create` sets the environment variables for these:

      config :cookbook, Cookbook.Storage.S3,
        bucket: "recipes",                                # BUCKET_NAME
        endpoint: "https://fly.storage.tigris.dev",       # AWS_ENDPOINT_URL_S3
        region: "auto",                                   # AWS_REGION
        access_key_id: "tid_...",                         # AWS_ACCESS_KEY_ID
        secret_access_key: "tsec_..."                     # AWS_SECRET_ACCESS_KEY

  In tests, `plug: {Req.Test, Cookbook.Storage.S3}` stubs the requests.
  """

  @behaviour Cookbook.Storage

  require Logger

  @timeout 30_000
  @url_lifetime_seconds 2 * 24 * 60 * 60

  @impl true
  def put(key, data, content_type) do
    case request(:put, key, body: data, headers: [content_type: content_type]) do
      {:ok, %Req.Response{status: 200}} -> :ok
      other -> error(:put, key, other)
    end
  end

  @impl true
  def delete(key) do
    case request(:delete, key) do
      {:ok, %Req.Response{status: status}} when status in [200, 204, 404] -> :ok
      other -> error(:delete, key, other)
    end
  end

  @impl true
  def url(key), do: url(key, DateTime.utc_now())

  @impl true
  def origin do
    uri = config() |> Keyword.fetch!(:endpoint) |> URI.parse()
    URI.to_string(%URI{scheme: uri.scheme, host: uri.host, port: uri.port})
  end

  @doc """
  The signed URL for `key` as it is given out at `now`. Every `now` on the
  same UTC day gives the same URL.
  """
  @spec url(Cookbook.Storage.key(), DateTime.t()) :: String.t()
  def url(key, %DateTime{} = now) do
    config = config()
    midnight = DateTime.new!(DateTime.to_date(now), ~T[00:00:00], "Etc/UTC")

    [
      method: :get,
      url: object_url(config, key),
      service: :s3,
      region: Keyword.fetch!(config, :region),
      access_key_id: Keyword.fetch!(config, :access_key_id),
      secret_access_key: Keyword.fetch!(config, :secret_access_key),
      datetime: midnight,
      expires: @url_lifetime_seconds
    ]
    |> Req.Utils.aws_sigv4_url()
    |> URI.to_string()
  end

  defp request(method, key, options \\ []) do
    config = config()

    [
      method: method,
      url: object_url(config, key),
      aws_sigv4: [
        service: :s3,
        region: Keyword.fetch!(config, :region),
        access_key_id: Keyword.fetch!(config, :access_key_id),
        secret_access_key: Keyword.fetch!(config, :secret_access_key)
      ],
      receive_timeout: @timeout
    ]
    |> Keyword.merge(options)
    |> Keyword.merge(Keyword.take(config, [:plug]))
    |> Req.request()
  end

  # Path-style URL: https://endpoint/bucket/key
  defp object_url(config, key) do
    endpoint = config |> Keyword.fetch!(:endpoint) |> String.trim_trailing("/")
    "#{endpoint}/#{Keyword.fetch!(config, :bucket)}/#{key}"
  end

  defp error(action, key, result) do
    reason =
      case result do
        {:ok, %Req.Response{status: status}} -> {:status, status}
        {:error, exception} -> exception
      end

    Logger.error("Storage: #{action} of #{key} failed: #{inspect(reason)}")
    {:error, reason}
  end

  defp config, do: Application.fetch_env!(:cookbook, __MODULE__)
end
