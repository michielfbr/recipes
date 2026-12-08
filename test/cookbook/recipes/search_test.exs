defmodule Cookbook.Recipes.SearchTest do
  use ExUnit.Case, async: true

  alias Cookbook.Recipes.{Ingredient, Recipe, RecipeIngredient, Search}
  alias Cookbook.Tags.Tag

  defp recipe(title, opts \\ []) do
    %Recipe{
      title: title,
      recipe_ingredients:
        for(
          name <- Keyword.get(opts, :ingredients, []),
          do: %RecipeIngredient{ingredient: %Ingredient{name: name}}
        ),
      tags: for(name <- Keyword.get(opts, :tags, []), do: %Tag{name: name})
    }
  end

  defp titles(recipes, query), do: recipes |> Search.filter(query) |> Enum.map(& &1.title)

  describe "filter/2" do
    test "returns all recipes when no query word has 3 characters" do
      recipes = [recipe("Pasta"), recipe("Soep")]

      assert Search.filter(recipes, nil) == recipes
      assert Search.filter(recipes, "") == recipes
      assert Search.filter(recipes, " pa ") == recipes
      assert Search.filter(recipes, "pa so") == recipes
    end

    test "finds a word within the title, ignoring case and accents" do
      recipes = [recipe("Crème brûlée"), recipe("Tomatensoep"), recipe("Pasta")]

      assert titles(recipes, "tom") == ["Tomatensoep"]
      assert titles(recipes, "SOEP") == ["Tomatensoep"]
      assert titles(recipes, "creme") == ["Crème brûlée"]
      assert titles(recipes, "brûl") == ["Crème brûlée"]
    end

    test "finds similar words, to allow typos" do
      recipes = [recipe("Tomatensoep"), recipe("Pasta pesto")]

      assert titles(recipes, "pastaa") == ["Pasta pesto"]
      assert titles(recipes, "psta") == ["Pasta pesto"]
      assert titles(recipes, "tomst") == ["Tomatensoep"]
      assert titles(recipes, "kip") == []
    end

    test "finds ingredients and tags" do
      recipes = [
        recipe("Stamppot", ingredients: ["boerenkool", "rookworst"], tags: ["Winter"]),
        recipe("Salade", ingredients: ["sla"], tags: ["Vegetarisch"])
      ]

      assert titles(recipes, "rookworst") == ["Stamppot"]
      assert titles(recipes, "vegetar") == ["Salade"]
      assert titles(recipes, "boerenkool winter") == ["Stamppot"]
    end

    test "needs every word to be found" do
      recipes = [
        recipe("Kip curry", ingredients: ["rijst"]),
        recipe("Kip saté", ingredients: ["pindakaas"])
      ]

      assert titles(recipes, "kip rijst") == ["Kip curry"]
      assert titles(recipes, "kip pasta") == []
    end

    test "orders title matches first, then ingredients, then tags" do
      recipes = [
        recipe("Salade", tags: ["Tomaat"]),
        recipe("Pasta", ingredients: ["tomaat"]),
        recipe("Tomatensoep"),
        recipe("Soep", ingredients: ["tomaat"])
      ]

      assert titles(recipes, "toma") == ["Tomatensoep", "Pasta", "Soep", "Salade"]
    end

    test "orders exact matches before similar ones" do
      recipes = [recipe("Tomatensoep"), recipe("Tomaatsoep")]

      assert titles(recipes, "tomaatsoep") == ["Tomaatsoep", "Tomatensoep"]
    end
  end

  test "searching?/1 is true from a word of 3 characters" do
    refute Search.searching?(nil)
    refute Search.searching?(" ab cd ")
    assert Search.searching?("ab cde")
  end
end
