defmodule CookbookWeb.RecipeLiveTest do
  use CookbookWeb.ConnCase

  import Phoenix.LiveViewTest
  import Cookbook.RecipesFixtures

  # `steps` is rendered with `<.inputs_for>`, so the form submits it keyed by index
  # (`recipe[steps][0][...]`) instead of as a list.
  #
  # `Recipes.new_recipe/1` seeds the new-recipe form with a single empty step, so
  # @create_attrs may only address index 0.
  @create_attrs %{
    steps: %{"0" => %{instructions: "some instructions"}},
    source: "some source",
    title: "some title"
  }
  @update_attrs %{
    steps: %{
      "0" => %{instructions: "some updated instructions"},
      "1" => %{instructions: "even more updated instructions"}
    },
    source: "some other source",
    title: "some updated title"
  }
  @invalid_attrs %{steps: %{"0" => %{instructions: ""}}, title: nil, source: nil}

  setup :register_and_log_in_user

  defp create_recipe(%{scope: scope}) do
    recipe = recipe_fixture(scope)

    %{recipe: recipe}
  end

  describe "unknown recipe" do
    test "redirects show and edit to the listing with a flash", %{conn: conn} do
      other_recipe = recipe_fixture(Cookbook.AccountsFixtures.user_scope_fixture())

      for id <- [other_recipe.id + 1, other_recipe.id, "abc"],
          path <- [~p"/recipes/#{id}", ~p"/recipes/#{id}/edit"] do
        assert {:error,
                {:live_redirect, %{to: "/recipes", flash: %{"error" => "Recipe not found"}}}} =
                 live(conn, path)
      end
    end
  end

  describe "when logged out" do
    setup [:create_recipe]

    test "redirects every recipe route to log in", %{recipe: recipe} do
      conn = build_conn()

      for path <- [
            ~p"/recipes",
            ~p"/recipes/new",
            ~p"/recipes/#{recipe}",
            ~p"/recipes/#{recipe}/edit"
          ] do
        assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, path)
      end
    end
  end

  describe "Index" do
    setup [:create_recipe]

    test "lists all recipes", %{conn: conn, recipe: recipe} do
      {:ok, _index_live, html} = live(conn, ~p"/recipes")

      assert html =~ "Recipes"
      refute html =~ "Listing Recipes"
      assert html =~ recipe.title
    end

    test "New opens a modal with the ways to start a recipe", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      assert has_element?(index_live, "#new-recipe[phx-click]")
      assert has_element?(index_live, "#new-recipe-modal #new-recipe-modal-close")

      assert has_element?(index_live, "#new-recipe-modal button#new-from-website")
      assert has_element?(index_live, "#new-recipe-modal #import-url-form #import-url-input")

      assert has_element?(
               index_live,
               ~s(#new-recipe-modal a#new-from-text[href="/recipes/import"])
             )

      assert has_element?(
               index_live,
               ~s(#new-recipe-modal a#new-from-scratch[href="/recipes/new"])
             )
    end

    test "From website goes to the import page with the URL", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")
      url = "https://www.dekrat.nl/recept/paella?utm_source=x"

      assert {:error, {:live_redirect, %{to: to}}} =
               index_live
               |> form("#import-url-form", import: %{url: "  #{url} "})
               |> render_submit()

      assert to == ~p"/recipes/import?#{[url: url]}"
    end

    test "From website ignores a blank URL", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      index_live |> form("#import-url-form", import: %{url: " "}) |> render_submit()

      assert has_element?(index_live, "#import-url-form")
    end

    test "From text goes to the import page", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      assert {:ok, _form_live, _html} =
               index_live
               |> element("#new-from-text")
               |> render_click()
               |> follow_redirect(conn, ~p"/recipes/import")
    end

    test "saves new recipe", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      assert {:ok, form_live, _} =
               index_live
               |> element("#new-from-scratch")
               |> render_click()
               |> follow_redirect(conn, ~p"/recipes/new")

      assert render(form_live) =~ "New Recipe"

      assert form_live
             |> form("#recipe-form", recipe: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, index_live, _html} =
               form_live
               |> form("#recipe-form", recipe: @create_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/recipes")

      html = render(index_live)
      assert html =~ "Recipe created successfully"
      assert html =~ "some title"
    end

    test "updates recipe in listing", %{conn: conn, recipe: recipe} do
      {:ok, form_live, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

      assert render(form_live) =~ "Edit Recipe"

      assert form_live
             |> form("#recipe-form", recipe: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, index_live, _html} =
               form_live
               |> form("#recipe-form", recipe: @update_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/recipes")

      html = render(index_live)
      assert html =~ "Recipe updated successfully"
      assert html =~ "some updated title"
    end

    test "has no table header", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      refute has_element?(index_live, "table thead")
    end

    test "has no edit or delete action", %{conn: conn, recipe: recipe} do
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      refute has_element?(index_live, ~s(#recipes-#{recipe.id} a[href$="/edit"]))
      refute has_element?(index_live, "#recipes-#{recipe.id} a", "Delete")
    end

    test "shows the cooking time when there is one", %{conn: conn, scope: scope, recipe: recipe} do
      timed = recipe_fixture(scope, %{cooking_time: "1:30"})
      {:ok, index_live, _html} = live(conn, ~p"/recipes")

      assert index_live |> element("#recipe-cooking-time-#{timed.id}") |> render() =~ "1:30"
      refute has_element?(index_live, "#recipe-cooking-time-#{recipe.id}")
    end
  end

  describe "Form" do
    test "deletes the recipe from the edit page", %{conn: conn, scope: scope} do
      recipe = recipe_fixture(scope)
      {:ok, form_live, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

      refute has_element?(form_live, "#confirm-delete-modal")
      form_live |> element("#delete-recipe") |> render_click()
      assert has_element?(form_live, "#confirm-delete-modal")

      assert {:ok, index_live, _html} =
               form_live
               |> element("#confirm-delete")
               |> render_click()
               |> follow_redirect(conn, ~p"/recipes")

      assert render(index_live) =~ "Recipe deleted successfully"
      refute has_element?(index_live, "#recipes-#{recipe.id}")
      assert_raise Ecto.NoResultsError, fn -> Cookbook.Recipes.get_recipe!(scope, recipe.id) end
    end

    test "cancelling the delete confirmation keeps the recipe", %{conn: conn, scope: scope} do
      recipe = recipe_fixture(scope)
      {:ok, form_live, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

      form_live |> element("#delete-recipe") |> render_click()
      form_live |> element("#cancel-delete") |> render_click()

      refute has_element?(form_live, "#confirm-delete-modal")
      assert Cookbook.Recipes.get_recipe!(scope, recipe.id)

      form_live |> element("#delete-recipe") |> render_click()
      render_keydown(form_live, "cancel_delete", %{"key" => "Escape"})

      refute has_element?(form_live, "#confirm-delete-modal")
    end

    test "has no delete action when creating a recipe", %{conn: conn} do
      {:ok, form_live, _html} = live(conn, ~p"/recipes/new")

      refute has_element?(form_live, "#delete-recipe")
    end

    test "shows an error when saving without any filled in step", %{conn: conn} do
      {:ok, form_live, _html} = live(conn, ~p"/recipes/new")

      form_live
      |> form("#recipe-form",
        recipe: %{title: "some title", steps: %{"0" => %{instructions: ""}}}
      )
      |> render_submit()

      assert has_element?(form_live, "#recipe-steps-error")
      assert has_element?(form_live, "#recipe_steps_0_instructions")
    end

    test "edits the cooking time as hours and minutes", %{conn: conn, scope: scope} do
      recipe = recipe_fixture(scope, %{cooking_time: "8:35"})

      {:ok, form_live, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

      assert has_element?(form_live, "#recipe_cooking_time[value='8:35']")

      assert form_live
             |> form("#recipe-form", recipe: %{cooking_time: "8:5"})
             |> render_change() =~ "must be minutes or hours:minutes"

      assert has_element?(form_live, "#recipe_cooking_time[value='8:5']")

      form_live
      |> form("#recipe-form", recipe: %{cooking_time: "90"})
      |> render_change()

      assert has_element?(form_live, "#recipe_cooking_time[value='1:30']")
    end

    test "keeps one empty step at the end while typing", %{conn: conn} do
      {:ok, form_live, _html} = live(conn, ~p"/recipes/new")

      assert has_element?(form_live, "#recipe_steps_0_instructions")
      refute has_element?(form_live, "#recipe_steps_1_instructions")

      form_live
      |> form("#recipe-form", recipe: %{steps: %{"0" => %{instructions: "f"}}})
      |> render_change()

      assert has_element?(form_live, "#recipe_steps_1_instructions")
      refute has_element?(form_live, "#recipe_steps_2_instructions")

      form_live
      |> form("#recipe-form", recipe: %{steps: %{"0" => %{instructions: ""}}})
      |> render_change()

      refute has_element?(form_live, "#recipe_steps_1_instructions")
    end
  end

  describe "Show" do
    setup [:create_recipe]

    test "displays recipe", %{conn: conn, recipe: recipe} do
      {:ok, _show_live, html} = live(conn, ~p"/recipes/#{recipe}")

      assert html =~ "Show Recipe"
      assert html =~ recipe.title
    end

    test "shows the cooking time as hours and minutes", %{conn: conn, scope: scope} do
      recipe = recipe_fixture(scope, %{cooking_time: "0:20"})

      {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")

      assert show_live |> element("#recipe-cooking-time") |> render() =~ "0:20"
    end

    test "hides the cooking time when there is none", %{conn: conn, recipe: recipe} do
      {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")

      refute has_element?(show_live, "#recipe-cooking-time")
    end

    test "uses the recipe title as the page header", %{conn: conn, recipe: recipe} do
      {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")

      assert show_live |> element("header h1") |> render() =~ recipe.title
      refute has_element?(show_live, "header h1", "Recipe #{recipe.id}")
    end

    test "links a source that is a URL, opening in a new tab", %{conn: conn, scope: scope} do
      for {source, href} <- [
            {"https://example.com/soup", "https://example.com/soup"},
            {"http://example.com/soup", "http://example.com/soup"},
            {"www.example.com/soup", "https://www.example.com/soup"}
          ] do
        recipe = recipe_fixture(scope, %{source: source})
        {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")

        assert has_element?(show_live, ~s(a#source-link[href="#{href}"][target="_blank"]), source)
      end
    end

    test "shows a source that is not a URL as plain text", %{conn: conn, scope: scope} do
      recipe = recipe_fixture(scope, %{source: "Grandma's cookbook"})
      {:ok, show_live, html} = live(conn, ~p"/recipes/#{recipe}")

      refute has_element?(show_live, "#source-link")
      assert html =~ "Grandma&#39;s cookbook"
    end

    test "renders step and source labels in a muted style", %{conn: conn, recipe: recipe} do
      {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")

      assert has_element?(show_live, "#step-label-1.text-sm.text-base-content\\/60", "Step 1")
      assert has_element?(show_live, "#source-label.text-sm.text-base-content\\/60", "Source:")
    end

    test "lists the ingredients with their amounts", %{conn: conn, scope: scope} do
      recipe =
        recipe_fixture(scope, %{
          recipe_ingredients: [%{name: "Flour", amount: "500 gram"}, %{name: "salt"}]
        })

      {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")
      [flour, salt] = recipe.recipe_ingredients

      assert show_live |> element("#recipe-ingredient-#{flour.id}") |> render() =~ "500 g"
      assert show_live |> element("#recipe-ingredient-#{flour.id}") |> render() =~ "flour"
      assert has_element?(show_live, "#recipe-ingredient-#{salt.id}")
    end

    test "updates recipe and returns to show", %{conn: conn, recipe: recipe} do
      {:ok, show_live, _html} = live(conn, ~p"/recipes/#{recipe}")

      assert {:ok, form_live, _} =
               show_live
               |> element("a", ~r/^\s*Edit\s*$/)
               |> render_click()
               |> follow_redirect(conn, ~p"/recipes/#{recipe}/edit?return_to=show")

      assert render(form_live) =~ "Edit Recipe"

      assert form_live
             |> form("#recipe-form", recipe: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, show_live, _html} =
               form_live
               |> form("#recipe-form", recipe: @update_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/recipes/#{recipe}")

      html = render(show_live)
      assert html =~ "Recipe updated successfully"
      assert html =~ "some updated title"
    end
  end
end
