defmodule Cookbook.TagsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Cookbook.Tags` context.
  """

  @doc """
  Generate a tag.
  """
  def tag_fixture(scope, attrs \\ %{}) do
    attrs = Enum.into(attrs, %{name: "Tag #{System.unique_integer([:positive])}", color: :green})

    {:ok, tag} = Cookbook.Tags.create_tag(scope, attrs)
    tag
  end
end
