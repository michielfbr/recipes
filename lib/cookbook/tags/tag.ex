defmodule Cookbook.Tags.Tag do
  @moduledoc """
  A tag to put on recipes, such as "Vegetarisch" or "Dessert". Tags are
  shared by all users.

  The color is one of `colors/0`, stored as its hex value. Names are stored
  with a capital first letter, and are unique ignoring case.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @colors [
    red: "#ef4444",
    orange: "#f97316",
    amber: "#f59e0b",
    lime: "#84cc16",
    green: "#22c55e",
    teal: "#14b8a6",
    cyan: "#06b6d4",
    blue: "#3b82f6",
    indigo: "#6366f1",
    purple: "#a855f7",
    pink: "#ec4899",
    slate: "#64748b"
  ]

  schema "tags" do
    field :name, :string
    field :color, Ecto.Enum, values: @colors, default: :green

    timestamps(type: :utc_datetime)
  end

  @doc """
  The colors a tag can have, as `{name, hex}` pairs.
  """
  def colors, do: @colors

  @doc """
  The hex value of a color, e.g. `"#22c55e"` for `:green`.
  """
  def hex(color), do: Keyword.fetch!(@colors, color)

  @doc false
  def changeset(tag, attrs) do
    tag
    |> cast(attrs, [:name, :color])
    |> update_change(:name, &normalize_name/1)
    |> validate_required([:name, :color])
    |> validate_length(:name, max: 40)
    |> unique_constraint(:name, name: :tags_name_index, message: "already exists")
  end

  @doc """
  Trims a tag name and makes its first letter a capital, leaving the rest
  as typed.

  ## Examples

      iex> Cookbook.Tags.Tag.normalize_name("  vegetarisch ")
      "Vegetarisch"

      iex> Cookbook.Tags.Tag.normalize_name("bbq")
      "Bbq"

      iex> Cookbook.Tags.Tag.normalize_name("BBQ")
      "BBQ"

  """
  def normalize_name(nil), do: nil

  def normalize_name(name) do
    case name |> String.trim() |> String.next_grapheme() do
      {first, rest} -> String.upcase(first) <> rest
      nil -> ""
    end
  end
end
