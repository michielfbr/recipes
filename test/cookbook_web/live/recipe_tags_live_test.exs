defmodule CookbookWeb.RecipeTagsLiveTest do
  use CookbookWeb.ConnCase

  import Phoenix.LiveViewTest
  import Cookbook.RecipesFixtures
  import Cookbook.TagsFixtures

  alias Cookbook.Recipes

  setup :register_and_log_in_user

  setup %{scope: scope} do
    %{dessert: tag_fixture(scope, name: "Dessert"), snel: tag_fixture(scope, name: "Snel")}
  end

  test "the form shows every tag, with the recipe's tags checked", %{
    conn: conn,
    scope: scope,
    dessert: dessert,
    snel: snel
  } do
    recipe = recipe_fixture(scope, tag_ids: [snel.id])

    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

    assert has_element?(view, "#recipe-tags-#{dessert.id}:not([checked])")
    assert has_element?(view, "#recipe-tags-#{snel.id}[checked]")
  end

  test "saves the checked tags", %{conn: conn, scope: scope, dessert: dessert, snel: snel} do
    recipe = recipe_fixture(scope, tag_ids: [snel.id])
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

    view
    |> form("#recipe-form", recipe: %{tag_ids: ["", "#{dessert.id}"]})
    |> render_submit()

    assert Recipes.get_recipe!(scope, recipe.id).tags == [dessert]
  end

  test "saves a recipe without tags when all are unchecked", %{
    conn: conn,
    scope: scope,
    snel: snel
  } do
    recipe = recipe_fixture(scope, tag_ids: [snel.id])
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

    view
    |> form("#recipe-form", recipe: %{tag_ids: [""]})
    |> render_submit()

    assert Recipes.get_recipe!(scope, recipe.id).tags == []
  end

  test "keeps the checked tags while validating", %{conn: conn, dessert: dessert} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    view
    |> form("#recipe-form", recipe: %{title: "Taart", tag_ids: ["", "#{dessert.id}"]})
    |> render_change()

    assert has_element?(view, "#recipe-tags-#{dessert.id}[checked]")
  end

  test "links to the tags page when there are no tags", %{conn: conn, scope: scope} do
    for tag <- Cookbook.Tags.list_tags(scope), do: Cookbook.Tags.delete_tag(scope, tag)

    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    assert has_element?(view, ~s|#recipe-tags a[href="/tags"]|)
  end

  test "shows the tags on the listing and the recipe", %{
    conn: conn,
    scope: scope,
    dessert: dessert
  } do
    recipe = recipe_fixture(scope, tag_ids: [dessert.id])

    {:ok, index, _html} = live(conn, ~p"/recipes")
    assert has_element?(index, "#recipe-#{recipe.id}-tag-#{dessert.id}", "Dessert")

    {:ok, show, _html} = live(conn, ~p"/recipes/#{recipe}")
    assert has_element?(show, "#recipe-tags #recipe-tag-#{dessert.id}", "Dessert")
  end
end
