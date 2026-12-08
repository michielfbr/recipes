defmodule CookbookWeb.RecipeLive.SearchTest do
  use CookbookWeb.ConnCase

  import Phoenix.LiveViewTest
  import Cookbook.RecipesFixtures
  import Cookbook.TagsFixtures

  alias Cookbook.Recipes

  setup :register_and_log_in_user

  setup %{scope: scope} do
    soup = recipe_fixture(scope, %{title: "Tomatensoep"})

    pasta =
      recipe_fixture(scope, %{title: "Pasta", tag_ids: [tag_fixture(scope, name: "Snel").id]})

    %{soup: soup, pasta: pasta}
  end

  defp search(view, query) do
    view |> form("#recipe-search", search: %{query: query}) |> render_change()
  end

  test "shows all recipes until the query has 3 characters", %{conn: conn} = context do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    assert has_element?(view, "#recipe-search-input[phx-debounce]")
    assert has_element?(view, "#recipes-#{context.soup.id}")
    assert has_element?(view, "#recipes-#{context.pasta.id}")

    search(view, "to")

    assert has_element?(view, "#recipes-#{context.soup.id}")
    assert has_element?(view, "#recipes-#{context.pasta.id}")
    refute has_element?(view, "#recipe-search-count")
  end

  test "shows only the matching recipes", %{conn: conn} = context do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    search(view, "tom")

    assert has_element?(view, "#recipes-#{context.soup.id}")
    refute has_element?(view, "#recipes-#{context.pasta.id}")
    assert has_element?(view, "#recipe-search-count", "1 recipe found")

    search(view, "snel")

    refute has_element?(view, "#recipes-#{context.soup.id}")
    assert has_element?(view, "#recipes-#{context.pasta.id}")
  end

  test "shows a message when nothing matches", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    refute has_element?(view, "#recipe-search-empty")

    search(view, "kip")

    assert has_element?(view, "#recipe-search-empty")
    assert has_element?(view, "#recipe-search-count", "0 recipes found")
  end

  test "submitting searches too", %{conn: conn} = context do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    view |> form("#recipe-search", search: %{query: "tom"}) |> render_submit()

    refute has_element?(view, "#recipes-#{context.pasta.id}")
  end

  test "keeps the search when a recipe changes", %{conn: conn, scope: scope} = context do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    search(view, "soep")
    {:ok, _} = Recipes.update_recipe(scope, context.pasta, %{title: "Pastasoep"})
    new = recipe_fixture(scope, %{title: "Stamppot"})

    assert has_element?(view, "#recipes-#{context.pasta.id}")
    assert has_element?(view, "#recipes-#{context.soup.id}")
    refute has_element?(view, "#recipes-#{new.id}")
  end

  test "keeps the query in the URL", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    search(view, "tom")
    assert_patched(view, ~p"/recipes?q=tom")

    search(view, "  ")
    assert_patched(view, ~p"/recipes")
  end

  test "opening the URL with a query shows the search", %{conn: conn} = context do
    {:ok, view, _html} = live(conn, ~p"/recipes?q=tom")

    assert has_element?(view, "#recipe-search-input[value=tom]")
    assert has_element?(view, "#recipes-#{context.soup.id}")
    refute has_element?(view, "#recipes-#{context.pasta.id}")
  end

  test "remembers the list's path for the Back button on a recipe", %{conn: conn} = context do
    {:ok, view, _html} = live(conn, ~p"/recipes")
    assert_push_event(view, "remember-list-path", %{path: "/recipes"})

    search(view, "tom")
    assert_push_event(view, "remember-list-path", %{path: "/recipes?q=tom"})

    {:ok, show, _html} = live(conn, ~p"/recipes/#{context.soup}")
    assert has_element?(show, "#back-to-list[phx-hook][href='/recipes']")
  end

  test "has a button to clear the search", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes")

    assert has_element?(view, "#recipe-search-clear[type=button][phx-hook]")
  end
end
