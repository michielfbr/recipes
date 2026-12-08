defmodule CookbookWeb.TagLiveTest do
  use CookbookWeb.ConnCase

  import Phoenix.LiveViewTest
  import Cookbook.TagsFixtures

  alias Cookbook.Tags

  setup :register_and_log_in_user

  test "requires a logged in user" do
    assert {:error, {:redirect, %{to: "/users/log-in"}}} =
             live(Phoenix.ConnTest.build_conn(), ~p"/tags")
  end

  test "lists the tags of every user", %{conn: conn} do
    tag = tag_fixture(Cookbook.AccountsFixtures.user_scope_fixture(), name: "Dessert")

    {:ok, view, _html} = live(conn, ~p"/tags")

    assert has_element?(view, "#tags-#{tag.id}", "Dessert")
    refute has_element?(view, "#tags-empty:only-child")
  end

  test "adds a tag with a color", %{conn: conn, scope: scope} do
    {:ok, view, _html} = live(conn, ~p"/tags")

    view
    |> form("#new-tag-form", tag: %{name: "vegetarisch", color: "lime"})
    |> render_submit()

    assert [%{name: "Vegetarisch", color: :lime} = tag] = Tags.list_tags(scope)
    assert has_element?(view, "#tags-#{tag.id}", "Vegetarisch")
  end

  test "shows an error for a name that already exists", %{conn: conn, scope: scope} do
    tag_fixture(scope, name: "Dessert")
    {:ok, view, _html} = live(conn, ~p"/tags")

    view
    |> form("#new-tag-form", tag: %{name: "dessert"})
    |> render_submit()

    assert has_element?(view, "#new-tag-form", "already exists")
  end

  test "edits a tag in place", %{conn: conn, scope: scope} do
    tag = tag_fixture(scope, name: "Snel", color: :green)
    {:ok, view, _html} = live(conn, ~p"/tags")

    view |> element("#edit-tag-#{tag.id}") |> render_click()
    assert has_element?(view, "#tags-#{tag.id} #edit-tag-form")

    view
    |> form("#edit-tag-form", tag: %{name: "Supersnel", color: "red"})
    |> render_submit()

    refute has_element?(view, "#edit-tag-form")
    assert has_element?(view, "#tags-#{tag.id}", "Supersnel")
    assert %{name: "Supersnel", color: :red} = Tags.get_tag!(scope, tag.id)
  end

  test "cancels editing a tag", %{conn: conn, scope: scope} do
    tag = tag_fixture(scope)
    {:ok, view, _html} = live(conn, ~p"/tags")

    view |> element("#edit-tag-#{tag.id}") |> render_click()
    view |> element("#cancel-edit-tag") |> render_click()

    refute has_element?(view, "#edit-tag-form")
    assert has_element?(view, "#edit-tag-#{tag.id}")
  end

  test "cancels editing a tag with Escape", %{conn: conn, scope: scope} do
    tag = tag_fixture(scope)
    {:ok, view, _html} = live(conn, ~p"/tags")

    view |> element("#edit-tag-#{tag.id}") |> render_click()
    view |> element("#edit-tag-form") |> render_keydown(%{"key" => "Escape"})

    refute has_element?(view, "#edit-tag-form")
  end

  test "deletes a tag after confirming", %{conn: conn, scope: scope} do
    tag = tag_fixture(scope)
    {:ok, view, _html} = live(conn, ~p"/tags")

    view |> element("#delete-tag-#{tag.id}") |> render_click()
    view |> element("#cancel-delete-tag") |> render_click()
    refute has_element?(view, "#confirm-delete-tag-modal")
    assert has_element?(view, "#tags-#{tag.id}")

    view |> element("#delete-tag-#{tag.id}") |> render_click()
    view |> element("#confirm-delete-tag") |> render_click()

    refute has_element?(view, "#tags-#{tag.id}")
    assert Tags.list_tags(scope) == []
  end
end
