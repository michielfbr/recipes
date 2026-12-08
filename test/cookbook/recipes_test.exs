defmodule Cookbook.RecipesTest do
  use Cookbook.DataCase

  alias Cookbook.Recipes

  describe "recipes" do
    alias Cookbook.Recipes.Recipe

    import Cookbook.AccountsFixtures, only: [user_scope_fixture: 0]
    import Cookbook.RecipesFixtures

    @invalid_attrs %{steps: nil, title: nil, source: nil}

    test "list_recipes/1 returns all scoped recipes" do
      scope = user_scope_fixture()
      other_scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      other_recipe = recipe_fixture(other_scope)
      assert Recipes.list_recipes(scope) == [recipe]
      assert Recipes.list_recipes(other_scope) == [other_recipe]
    end

    test "search_recipes/2 searches the scoped recipes" do
      scope = user_scope_fixture()
      other_scope = user_scope_fixture()
      soup = recipe_fixture(scope, %{title: "Tomatensoep"})
      _pasta = recipe_fixture(scope, %{title: "Pasta"})
      _other_soup = recipe_fixture(other_scope, %{title: "Tomatensoep"})

      assert Recipes.search_recipes(scope, "tomaten") == [soup]
      assert length(Recipes.search_recipes(scope, "")) == 2
    end

    test "get_recipe!/2 returns the recipe with given id" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      other_scope = user_scope_fixture()
      assert Recipes.get_recipe!(scope, recipe.id) == recipe
      assert_raise Ecto.NoResultsError, fn -> Recipes.get_recipe!(other_scope, recipe.id) end
    end

    test "get_recipe/2 returns the recipe, or nil when it can't be found" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      other_scope = user_scope_fixture()

      assert Recipes.get_recipe(scope, recipe.id) == recipe
      assert Recipes.get_recipe(scope, "#{recipe.id}") == recipe
      assert Recipes.get_recipe(other_scope, recipe.id) == nil
      assert Recipes.get_recipe(scope, recipe.id + 1) == nil
      assert Recipes.get_recipe(scope, "abc") == nil
    end

    test "create_recipe/2 with valid data creates a recipe" do
      valid_attrs = recipe_attrs()

      scope = user_scope_fixture()

      assert {:ok, %Recipe{} = recipe} = Recipes.create_recipe(scope, valid_attrs)

      assert recipe.title == "some title"
      assert recipe.source == "some source"
      assert recipe.user_id == scope.user.id

      assert Enum.map(recipe.steps, &Map.take(&1, [:no, :instructions])) == valid_attrs.steps
    end

    test "create_recipe/2 stores the cooking time in minutes" do
      scope = user_scope_fixture()

      assert {:ok, %Recipe{cooking_time: 90}} =
               Recipes.create_recipe(scope, recipe_attrs(%{cooking_time: "1:30"}))

      assert {:error, changeset} =
               Recipes.create_recipe(scope, recipe_attrs(%{cooking_time: "1:75"}))

      assert %{cooking_time: [_]} = errors_on(changeset)
    end

    test "create_recipe/2 with invalid data returns error changeset" do
      scope = user_scope_fixture()
      assert {:error, %Ecto.Changeset{}} = Recipes.create_recipe(scope, @invalid_attrs)
    end

    test "update_recipe/3 with valid data updates the recipe" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      update_attrs = %{
        steps: [
          %{no: 1, instructions: "some updated instructions"},
          %{no: 2, instructions: "even more updated instructions"}
        ],
        source: "some other source",
        title: "some new title"
      }

      assert {:ok, %Recipe{} = recipe} = Recipes.update_recipe(scope, recipe, update_attrs)

      assert recipe.title == update_attrs.title
      assert recipe.source == update_attrs.source

      assert Enum.map(recipe.steps, &Map.take(&1, [:no, :instructions])) == update_attrs.steps
    end

    test "update_recipe/3 with invalid scope raises" do
      scope = user_scope_fixture()
      other_scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      assert_raise MatchError, fn ->
        Recipes.update_recipe(other_scope, recipe, %{})
      end
    end

    test "update_recipe/3 with invalid data returns error changeset" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      assert {:error, %Ecto.Changeset{}} = Recipes.update_recipe(scope, recipe, @invalid_attrs)
      assert recipe == Recipes.get_recipe!(scope, recipe.id)
    end

    test "delete_recipe/2 deletes the recipe" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      assert {:ok, %Recipe{}} = Recipes.delete_recipe(scope, recipe)
      assert_raise Ecto.NoResultsError, fn -> Recipes.get_recipe!(scope, recipe.id) end
    end

    test "delete_recipe/2 with invalid scope raises" do
      scope = user_scope_fixture()
      other_scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      assert_raise MatchError, fn -> Recipes.delete_recipe(other_scope, recipe) end
    end

    test "change_recipe/2 returns a recipe changeset" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      assert %Ecto.Changeset{} = Recipes.change_recipe(scope, recipe)
    end

    test "change_recipe/3 numbers steps by their position, ignoring the given no" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      changeset =
        Recipes.change_recipe(scope, recipe, %{
          steps: %{
            "0" => %{no: 1, instructions: "first"},
            "2" => %{no: 3, instructions: "third"}
          }
        })

      assert [{1, "first"}, {2, "third"}] =
               changeset
               |> Ecto.Changeset.get_field(:steps)
               |> Enum.map(&{&1.no, &1.instructions})
    end

    test "put_empty_last_recipe_step/1 adds step 1 to a recipe without steps" do
      scope = user_scope_fixture()
      recipe = %Recipe{user_id: scope.user.id, steps: []}

      changeset = scope |> Recipes.change_recipe(recipe) |> Recipes.put_empty_last_recipe_step()

      assert [%Recipe.Step{no: 1}] = Ecto.Changeset.get_field(changeset, :steps)
    end

    test "put_empty_last_recipe_step/1 appends an empty step after a filled in last step" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      changeset =
        scope
        |> Recipes.change_recipe(recipe, %{title: nil})
        |> Recipes.put_empty_last_recipe_step()

      assert [{1, _}, {2, _}, {3, nil}] = steps(changeset)
    end

    test "put_empty_last_recipe_step/1 keeps a single empty last step" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      changeset =
        scope
        |> Recipes.change_recipe(recipe, %{
          steps: [%{instructions: "first"}, %{instructions: " "}]
        })
        |> Recipes.put_empty_last_recipe_step()

      assert [{1, "first"}, {2, nil}] = steps(changeset)
    end

    test "put_empty_last_recipe_step/1 collapses empty last steps into one" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      changeset =
        scope
        |> Recipes.change_recipe(recipe, %{
          steps: [
            %{instructions: ""},
            %{instructions: "second"},
            %{instructions: ""},
            %{instructions: ""}
          ]
        })
        |> Recipes.put_empty_last_recipe_step()

      assert [{1, nil}, {2, "second"}, {3, nil}] = steps(changeset)
    end

    test "change_recipe/3 keeps empty steps while editing" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      changeset =
        Recipes.change_recipe(scope, recipe, %{
          steps: [%{instructions: "first"}, %{instructions: ""}]
        })

      assert changeset.valid?
      assert [1, 2] = changeset |> Ecto.Changeset.get_field(:steps) |> Enum.map(& &1.no)
    end

    test "create_recipe/2 drops empty steps and renumbers the rest" do
      scope = user_scope_fixture()

      attrs =
        recipe_attrs(%{
          steps: [
            %{instructions: "first"},
            %{instructions: ""},
            %{instructions: "   "},
            %{instructions: "fourth"}
          ]
        })

      assert {:ok, %Recipe{} = recipe} = Recipes.create_recipe(scope, attrs)
      assert [{1, "first"}, {2, "fourth"}] = Enum.map(recipe.steps, &{&1.no, &1.instructions})
    end

    test "create_recipe/2 with only empty steps returns an error on steps" do
      scope = user_scope_fixture()
      attrs = recipe_attrs(%{steps: [%{instructions: ""}, %{instructions: " "}]})

      assert {:error, changeset} = Recipes.create_recipe(scope, attrs)
      assert %{steps: ["needs at least one step"]} = errors_on(changeset)
    end

    test "update_recipe/3 drops empty steps and renumbers the rest" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      attrs = %{steps: [%{instructions: ""}, %{instructions: "second"}]}

      assert {:ok, %Recipe{} = recipe} = Recipes.update_recipe(scope, recipe, attrs)
      assert [{1, "second"}] = Enum.map(recipe.steps, &{&1.no, &1.instructions})
      assert recipe == Recipes.get_recipe!(scope, recipe.id)
    end

    defp steps(changeset) do
      changeset
      |> Ecto.Changeset.get_field(:steps)
      |> Enum.map(&{&1.no, &1.instructions})
    end
  end

  describe "recipe images" do
    alias Cookbook.Recipes.Recipe

    import Cookbook.AccountsFixtures, only: [user_scope_fixture: 0]
    import Cookbook.RecipesFixtures

    @describetag :capture_log

    # Stubs the storage bucket: answers with `status` and sends every request
    # to the test as {method, path}.
    defp stub_storage(status \\ 200) do
      test_pid = self()

      Req.Test.stub(Cookbook.Storage.S3, fn conn ->
        send(test_pid, {conn.method, conn.request_path})
        Plug.Conn.send_resp(conn, status, "")
      end)
    end

    defp with_image(scope) do
      recipe = recipe_fixture(scope)
      stub_storage()
      {:ok, recipe} = Recipes.put_recipe_image(scope, recipe, "old bytes", "image/png")
      assert_receive {"PUT", _path}
      recipe
    end

    test "put_recipe_image/4 stores the image and its key" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      stub_storage()

      assert {:ok, %Recipe{image_key: key}} =
               Recipes.put_recipe_image(scope, recipe, "jpeg bytes", "image/jpeg")

      assert key =~ ~r"^recipes/#{recipe.id}/[0-9a-f-]{36}\.jpg$"
      assert_receive {"PUT", "/test-bucket/" <> ^key}
      assert Recipes.get_recipe!(scope, recipe.id).image_key == key
    end

    test "put_recipe_image/4 replaces the old image under a new key and deletes the old one" do
      scope = user_scope_fixture()
      recipe = with_image(scope)
      old_key = recipe.image_key

      assert {:ok, %Recipe{image_key: new_key}} =
               Recipes.put_recipe_image(scope, recipe, "webp bytes", "image/webp")

      assert new_key =~ ~r"\.webp$"
      refute new_key == old_key
      assert_receive {"PUT", "/test-bucket/" <> ^new_key}
      assert_receive {"DELETE", "/test-bucket/" <> ^old_key}
    end

    test "put_recipe_image/4 broadcasts the update" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)
      stub_storage()
      Recipes.subscribe_recipes(scope)

      {:ok, %Recipe{image_key: key}} =
        Recipes.put_recipe_image(scope, recipe, "jpeg bytes", "image/jpeg")

      assert_receive {:updated, %Recipe{image_key: ^key}}
    end

    test "put_recipe_image/4 keeps the old image when storing fails" do
      scope = user_scope_fixture()
      recipe = with_image(scope)
      stub_storage(500)

      assert {:error, {:status, 500}} =
               Recipes.put_recipe_image(scope, recipe, "jpeg bytes", "image/jpeg")

      assert Recipes.get_recipe!(scope, recipe.id).image_key == recipe.image_key
      refute_receive {"DELETE", _path}
    end

    test "put_recipe_image/4 still succeeds when the old image can't be deleted" do
      scope = user_scope_fixture()
      recipe = with_image(scope)
      test_pid = self()

      Req.Test.stub(Cookbook.Storage.S3, fn conn ->
        send(test_pid, {conn.method, conn.request_path})
        Plug.Conn.send_resp(conn, if(conn.method == "DELETE", do: 500, else: 200), "")
      end)

      assert {:ok, %Recipe{}} =
               Recipes.put_recipe_image(scope, recipe, "jpeg bytes", "image/jpeg")
    end

    test "put_recipe_image/4 with invalid scope raises" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      assert_raise MatchError, fn ->
        Recipes.put_recipe_image(user_scope_fixture(), recipe, "jpeg bytes", "image/jpeg")
      end
    end

    test "remove_recipe_image/2 clears the key and deletes the image" do
      scope = user_scope_fixture()
      recipe = with_image(scope)
      key = recipe.image_key

      assert {:ok, %Recipe{image_key: nil}} = Recipes.remove_recipe_image(scope, recipe)
      assert_receive {"DELETE", "/test-bucket/" <> ^key}
      assert Recipes.get_recipe!(scope, recipe.id).image_key == nil
    end

    test "remove_recipe_image/2 does nothing without an image" do
      scope = user_scope_fixture()
      recipe = recipe_fixture(scope)

      assert {:ok, ^recipe} = Recipes.remove_recipe_image(scope, recipe)
    end

    test "delete_recipe/2 deletes the image too" do
      scope = user_scope_fixture()
      recipe = with_image(scope)
      key = recipe.image_key

      assert {:ok, %Recipe{}} = Recipes.delete_recipe(scope, recipe)
      assert_receive {"DELETE", "/test-bucket/" <> ^key}
    end

    test "recipe_image_url/1 is the storage URL, or nil without an image" do
      scope = user_scope_fixture()

      assert Recipes.recipe_image_url(recipe_fixture(scope)) == nil

      assert "https://storage.test/test-bucket/recipes/" <> _ =
               scope |> with_image() |> Recipes.recipe_image_url()
    end
  end

  describe "recipe tags" do
    import Cookbook.AccountsFixtures, only: [user_scope_fixture: 0]
    import Cookbook.RecipesFixtures
    import Cookbook.TagsFixtures

    setup do
      scope = user_scope_fixture()
      # tags are shared, so another user's tags can be used too
      other_scope = user_scope_fixture()

      %{
        scope: scope,
        dessert: tag_fixture(other_scope, name: "Dessert"),
        snel: tag_fixture(scope, name: "Snel")
      }
    end

    test "create_recipe/2 sets the tags from tag_ids, ignoring blank and unknown ids", %{
      scope: scope,
      dessert: dessert,
      snel: snel
    } do
      recipe =
        recipe_fixture(scope, %{
          tag_ids: ["", "#{snel.id}", "#{dessert.id}", "#{snel.id + 1000}", "abc"]
        })

      assert recipe.tags == [dessert, snel]
      assert Recipes.get_recipe!(scope, recipe.id).tags == [dessert, snel]
      assert Recipes.list_recipes(scope) |> hd() |> Map.fetch!(:tags) == [dessert, snel]
    end

    test "update_recipe/3 replaces the tags, or keeps them without tag_ids", %{
      scope: scope,
      dessert: dessert,
      snel: snel
    } do
      recipe = recipe_fixture(scope, tag_ids: [dessert.id])

      assert {:ok, %{tags: [^dessert]} = recipe} =
               Recipes.update_recipe(scope, recipe, %{title: "other"})

      assert {:ok, %{tags: [^snel]} = recipe} =
               Recipes.update_recipe(scope, recipe, %{"tag_ids" => ["", "#{snel.id}"]})

      assert {:ok, %{tags: []}} = Recipes.update_recipe(scope, recipe, %{"tag_ids" => [""]})
      assert Recipes.get_recipe!(scope, recipe.id).tags == []
    end

    test "deleting a tag removes it from its recipes", %{scope: scope, dessert: dessert} do
      recipe = recipe_fixture(scope, tag_ids: [dessert.id])

      {:ok, _} = Cookbook.Tags.delete_tag(scope, dessert)

      assert Recipes.get_recipe!(scope, recipe.id).tags == []
    end

    test "change_recipe/3 puts the tags of tag_ids in the changeset", %{scope: scope, snel: snel} do
      changeset =
        Recipes.change_recipe(scope, Recipes.new_recipe(scope), %{"tag_ids" => ["#{snel.id}"]})

      assert Ecto.Changeset.get_field(changeset, :tags) == [snel]
    end
  end
end
