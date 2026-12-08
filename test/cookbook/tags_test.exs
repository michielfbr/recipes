defmodule Cookbook.TagsTest do
  use Cookbook.DataCase

  import Cookbook.AccountsFixtures, only: [user_scope_fixture: 0]
  import Cookbook.TagsFixtures

  alias Cookbook.Tags
  alias Cookbook.Tags.Tag

  doctest Tag

  test "list_tags/1 returns every user's tags, ordered by name" do
    scope = user_scope_fixture()
    hoofdgerecht = tag_fixture(user_scope_fixture(), name: "hoofdgerecht")
    dessert = tag_fixture(scope, name: "Dessert")

    assert Tags.list_tags(scope) == [dessert, hoofdgerecht]
  end

  test "get_tag!/2 returns the tag with the given id" do
    tag = tag_fixture(user_scope_fixture())

    assert Tags.get_tag!(user_scope_fixture(), tag.id) == tag
    assert_raise Ecto.NoResultsError, fn -> Tags.get_tag!(user_scope_fixture(), tag.id + 1) end
  end

  test "create_tag/2 capitalizes the name and stores the color as its hex value" do
    scope = user_scope_fixture()

    assert {:ok, %Tag{} = tag} = Tags.create_tag(scope, %{name: " vegetarisch ", color: "pink"})
    assert tag.name == "Vegetarisch"
    assert tag.color == :pink

    assert Repo.one(from t in "tags", where: t.id == ^tag.id, select: t.color) == "#ec4899"
  end

  test "create_tag/2 rejects a blank name and an unknown color" do
    scope = user_scope_fixture()

    assert {:error, changeset} = Tags.create_tag(scope, %{name: " ", color: "brown"})
    assert %{name: ["can't be blank"], color: ["is invalid"]} = errors_on(changeset)
  end

  test "create_tag/2 rejects a name that already exists, ignoring case" do
    tag_fixture(user_scope_fixture(), name: "BBQ")

    assert {:error, changeset} =
             Tags.create_tag(user_scope_fixture(), %{name: "bbq", color: :red})

    assert %{name: ["already exists"]} = errors_on(changeset)
  end

  test "update_tag/3 changes the name and color" do
    scope = user_scope_fixture()
    tag = tag_fixture(scope)

    assert {:ok, %Tag{name: "Snel", color: :blue}} =
             Tags.update_tag(scope, tag, %{name: "snel", color: "blue"})
  end

  test "delete_tag/2 deletes the tag" do
    scope = user_scope_fixture()
    tag = tag_fixture(scope)

    assert {:ok, %Tag{}} = Tags.delete_tag(scope, tag)
    assert Tags.list_tags(scope) == []
  end

  test "change_tag/2 returns a changeset" do
    scope = user_scope_fixture()

    assert %Ecto.Changeset{} = Tags.change_tag(scope, %Tag{})
  end
end
