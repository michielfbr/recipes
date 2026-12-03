defmodule Cookbook.Recipes.ImageFile do
  @max_bytes 10_000_000

  @moduledoc """
  Checks that data, uploaded or downloaded, is an image a recipe can have.

  Only the contents count: the file name and the content type a browser or
  website gives can be wrong or made up. Accepted are JPEG, PNG and WebP,
  up to #{div(@max_bytes, 1_000_000)} MB.
  """

  alias Cookbook.Recipes.Import.Fetcher
  alias Cookbook.Recipes.Import.URL

  # Some servers send images as a generic download; the contents are checked anyway.
  @content_types ["image/", "application/octet-stream", "binary/octet-stream"]

  @type error :: :too_large | :unsupported
  @type image :: %{data: binary(), content_type: String.t()}

  @doc "The largest image accepted, in bytes."
  @spec max_bytes() :: pos_integer()
  def max_bytes, do: @max_bytes

  @doc """
  Returns the content type of the image in `data`.

  ## Examples

      iex> check(<<0xFF, 0xD8, 0xFF, 0xE0, "rest of a jpeg">>)
      {:ok, "image/jpeg"}

      iex> check("<html>not an image</html>")
      {:error, :unsupported}

  """
  @spec check(binary()) :: {:ok, String.t()} | {:error, error()}
  def check(data) when is_binary(data) and byte_size(data) > @max_bytes, do: {:error, :too_large}
  def check(<<0xFF, 0xD8, 0xFF, _rest::binary>>), do: {:ok, "image/jpeg"}
  def check(<<0x89, "PNG\r\n", 0x1A, "\n", _rest::binary>>), do: {:ok, "image/png"}
  def check(<<"RIFF", _size::binary-size(4), "WEBP", _rest::binary>>), do: {:ok, "image/webp"}
  def check(data) when is_binary(data), do: {:error, :unsupported}

  @doc """
  Downloads the image at `url` and checks it like `check/1`.

  The download is protected like a recipe page import, see
  `Cookbook.Recipes.Import.Fetcher`. Tracking parameters are removed from
  the URL first.
  """
  @spec fetch(String.t()) ::
          {:ok, image()} | {:error, error() | :invalid_url | Fetcher.error()}
  def fetch(url) when is_binary(url) do
    with {:ok, url} <- URL.clean(url),
         {:ok, data} <- Fetcher.fetch(url, content_types: @content_types, max_bytes: @max_bytes),
         {:ok, content_type} <- check(data) do
      {:ok, %{data: data, content_type: content_type}}
    end
  end
end
