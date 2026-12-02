defmodule Cookbook.Storage.Local do
  @moduledoc """
  Stores files in a directory on disk, for development without a bucket.

  The endpoint serves the directory at `/uploads` when it is configured
  (see `CookbookWeb.Endpoint`), so `url/1` is a path on this app.

  ## Configuration

      config :cookbook, Cookbook.Storage.Local, dir: "tmp/uploads"
  """

  @behaviour Cookbook.Storage

  @url_prefix "/uploads"

  @impl true
  def put(key, data, _content_type) do
    path = path!(key)

    with :ok <- File.mkdir_p(Path.dirname(path)) do
      File.write(path, data)
    end
  end

  @impl true
  def delete(key) do
    case File.rm(path!(key)) do
      :ok -> :ok
      {:error, :enoent} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  @impl true
  def url(key), do: "#{@url_prefix}/#{key}"

  @impl true
  def origin, do: nil

  # Keys are made by the app, but never let one point outside the directory.
  defp path!(key) do
    case Path.safe_relative(key) do
      {:ok, relative} -> Path.join(dir(), relative)
      :error -> raise ArgumentError, "unsafe storage key: #{inspect(key)}"
    end
  end

  defp dir do
    :cookbook |> Application.fetch_env!(__MODULE__) |> Keyword.fetch!(:dir)
  end
end
