defmodule Cookbook.Storage do
  @moduledoc """
  Stores files, such as recipe images, under a key like `"recipes/42/ab12.jpg"`.

  The backend is configured per environment:

    * `Cookbook.Storage.S3` - an S3 bucket, Tigris on Fly. Used in production,
      in tests (with a `Req.Test` stub), and in development when `BUCKET_NAME`
      is set.
    * `Cookbook.Storage.Local` - a directory on disk, served by the endpoint.
      Used in development by default.

  ## Configuration

      config :cookbook, Cookbook.Storage, adapter: Cookbook.Storage.Local
  """

  @type key :: String.t()

  @doc "Stores `data` under `key`, replacing what was there."
  @callback put(key(), data :: binary(), content_type :: String.t()) :: :ok | {:error, term()}

  @doc "Deletes the file at `key`. Deleting a missing file is not an error."
  @callback delete(key()) :: :ok | {:error, term()}

  @doc "A URL the browser can load the file from."
  @callback url(key()) :: String.t()

  @doc "Stores `data` under `key`, replacing what was there."
  @spec put(key(), binary(), String.t()) :: :ok | {:error, term()}
  def put(key, data, content_type), do: adapter().put(key, data, content_type)

  @doc "Deletes the file at `key`. Deleting a missing file is not an error."
  @spec delete(key()) :: :ok | {:error, term()}
  def delete(key), do: adapter().delete(key)

  @doc "A URL the browser can load the file from."
  @spec url(key()) :: String.t()
  def url(key), do: adapter().url(key)

  defp adapter do
    :cookbook |> Application.fetch_env!(__MODULE__) |> Keyword.fetch!(:adapter)
  end
end
