defmodule Cookbook.Tags do
  @moduledoc """
  The Tags context: the tags to put on recipes.

  Tags are shared by all users, so every user can see and change them. The
  functions take the scope anyway, so they can be limited to admins later.
  """

  import Ecto.Query, warn: false
  alias Cookbook.Repo

  alias Cookbook.Accounts.Scope
  alias Cookbook.Tags.Tag

  @doc """
  Returns all tags, ordered by name.

  ## Examples

      iex> list_tags(scope)
      [%Tag{}, ...]

  """
  def list_tags(%Scope{}) do
    Repo.all(from t in Tag, order_by: [asc: fragment("lower(?)", t.name)])
  end

  @doc """
  Gets a single tag.

  Raises `Ecto.NoResultsError` if the tag does not exist.

  ## Examples

      iex> get_tag!(scope, 123)
      %Tag{}

  """
  def get_tag!(%Scope{}, id) do
    Repo.get!(Tag, id)
  end

  @doc """
  Creates a tag.

  ## Examples

      iex> create_tag(scope, %{name: "Dessert", color: :pink})
      {:ok, %Tag{}}

      iex> create_tag(scope, %{name: ""})
      {:error, %Ecto.Changeset{}}

  """
  def create_tag(%Scope{}, attrs) do
    %Tag{}
    |> Tag.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a tag.

  ## Examples

      iex> update_tag(scope, tag, %{color: :blue})
      {:ok, %Tag{}}

  """
  def update_tag(%Scope{}, %Tag{} = tag, attrs) do
    tag
    |> Tag.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a tag.

  ## Examples

      iex> delete_tag(scope, tag)
      {:ok, %Tag{}}

  """
  def delete_tag(%Scope{}, %Tag{} = tag) do
    Repo.delete(tag)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking tag changes.

  ## Examples

      iex> change_tag(scope, tag)
      %Ecto.Changeset{data: %Tag{}}

  """
  def change_tag(%Scope{}, %Tag{} = tag, attrs \\ %{}) do
    Tag.changeset(tag, attrs)
  end
end
