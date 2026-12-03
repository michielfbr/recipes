defmodule CookbookWeb.RecipeLive.ImageDisplayTest do
  use CookbookWeb.ConnCase

  import Phoenix.LiveViewTest
  import Cookbook.RecipesFixtures

  alias Cookbook.Recipes

  setup :register_and_log_in_user

  defp recipe_with_image(scope) do
    Req.Test.stub(Cookbook.Storage.S3, &Plug.Conn.send_resp(&1, 200, ""))
    recipe = recipe_fixture(scope, %{title: "Pannenkoeken"})
    {:ok, recipe} = Recipes.put_recipe_image(scope, recipe, "jpeg bytes", "image/jpeg")
    recipe
  end

  defp storage_url(recipe), do: "https://storage.test/test-bucket/#{recipe.image_key}?"

  describe "Show" do
    test "shows the image, described by the recipe title", %{conn: conn, scope: scope} do
      recipe = recipe_with_image(scope)
      {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}")

      assert has_element?(view, ~s(img#recipe-image[alt="Pannenkoeken"]))
      assert has_element?(view, ~s(img#recipe-image[src^="#{storage_url(recipe)}"]))
    end

    test "shows no image when the recipe has none", %{conn: conn, scope: scope} do
      {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe_fixture(scope)}")

      refute has_element?(view, "#recipe-image")
    end
  end

  describe "Index" do
    test "shows a thumbnail of each recipe's image, loaded lazily", %{conn: conn, scope: scope} do
      with_image = recipe_with_image(scope)
      without_image = recipe_fixture(scope)
      {:ok, view, _html} = live(conn, ~p"/recipes")

      assert has_element?(
               view,
               ~s(img#recipe-thumbnail-#{with_image.id}[loading="lazy"][src^="#{storage_url(with_image)}"])
             )

      refute has_element?(view, "#recipe-thumbnail-#{without_image.id}")
    end
  end
end
