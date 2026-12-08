defmodule Cookbook.Recipes.Search do
  @moduledoc """
  Filters recipes by a search query, looking at the title, the ingredients
  and the tags, in that order.

  The query is split into words, and a recipe matches when every word is
  found in it. Words shorter than `min_length/0` are left out, so the search
  only starts from that length. Case and accents are ignored.

  A word is found when it is part of a word in the recipe ("tom" finds
  "tomaten"), or similar to one, to allow typos ("tomaaten" finds "tomaten",
  "tomst" finds "tomaten" while typing). Similarity is the
  `String.jaro_distance/2` with the recipe's word, or with its start when it
  is longer than the query word.

  Matches are ordered title first, then ingredients, then tags, and exact
  matches before similar ones in each. Recipes that score the same keep
  their order.
  """

  alias Cookbook.Recipes.Recipe

  @min_length 3
  @similar_jaro_distance 0.85

  @doc """
  The length from which a query word is searched for.
  """
  def min_length, do: @min_length

  @doc """
  Whether the query has a word to search for. When not, `filter/2` returns
  all recipes.
  """
  def searching?(query), do: terms(query) != []

  @doc """
  The recipes matching the query, best matches first. Expects the recipes'
  tags and ingredients to be preloaded.
  """
  def filter(recipes, query) when is_list(recipes) do
    case terms(query) do
      [] ->
        recipes

      terms ->
        recipes
        |> Enum.flat_map(fn recipe ->
          case score(recipe, terms) do
            nil -> []
            score -> [{score, recipe}]
          end
        end)
        |> Enum.sort_by(&elem(&1, 0))
        |> Enum.map(&elem(&1, 1))
    end
  end

  defp terms(nil), do: []

  defp terms(query) do
    query
    |> normalize()
    |> String.split()
    |> Enum.filter(&(String.length(&1) >= @min_length))
    |> Enum.uniq()
  end

  # The sum of the terms' scores, lower is better; nil when a term isn't found.
  defp score(%Recipe{} = recipe, terms) do
    fields = fields(recipe)

    Enum.reduce_while(terms, 0, fn term, total ->
      case term_score(term, fields) do
        nil -> {:halt, nil}
        score -> {:cont, total + score}
      end
    end)
  end

  # The words of the title, the ingredients and the tags, in the order they're scored in.
  defp fields(recipe) do
    ingredients =
      for %{ingredient: %{name: name}} <- recipe.recipe_ingredients, do: name

    tags = for tag <- recipe.tags, do: tag.name

    Enum.map([[recipe.title], ingredients, tags], fn texts ->
      texts |> Enum.reject(&is_nil/1) |> Enum.flat_map(&(&1 |> normalize() |> String.split()))
    end)
  end

  # 0 for an exact match in the title, 1 for a similar one, 2 for an exact
  # match in an ingredient, and so on.
  defp term_score(term, fields) do
    fields
    |> Enum.with_index()
    |> Enum.find_value(fn {words, index} ->
      cond do
        Enum.any?(words, &String.contains?(&1, term)) -> index * 2
        Enum.any?(words, &similar?(&1, term)) -> index * 2 + 1
        true -> nil
      end
    end)
  end

  defp similar?(word, term) do
    String.jaro_distance(word, term) >= @similar_jaro_distance or
      (String.length(word) > String.length(term) and
         word |> String.slice(0, String.length(term)) |> String.jaro_distance(term) >=
           @similar_jaro_distance)
  end

  # Lowercase, without accents: "Crème brûlée" becomes "creme brulee".
  defp normalize(text) do
    text
    |> String.normalize(:nfd)
    |> String.replace(~r/\p{Mn}/u, "")
    |> String.downcase()
  end
end
