defmodule CookbookWeb.RecipeLive.IngredientRow do
  @moduledoc """
  An ingredient row of the recipe form.
  """
  use CookbookWeb, :html

  attr :ri, Phoenix.HTML.Form, required: true
  attr :last?, :boolean, required: true
  attr :search, :map, doc: "the open ingredient search, if any: `%{index: index, results: [...]}`"

  @doc """
  An ingredient row of the recipe form: the name, with search results and
  "did you mean" suggestions, the amount, and a button to remove the row.

  The buttons and options with `data-fill-id` are handled by the
  `.IngredientRows` hook of `CookbookWeb.RecipeLive.Form`.
  """
  def ingredient_row(assigns) do
    name = assigns.ri[:name]
    results = if assigns.search[:index] == assigns.ri.index, do: assigns.search.results, else: []

    assigns =
      assign(assigns,
        name: name,
        amount: assigns.ri[:amount],
        listbox_id: "#{name.id}-options",
        results: results,
        name_suggestions: suggestions(assigns.ri, :name),
        amount_suggestions: suggestions(assigns.ri, :amount)
      )

    ~H"""
    <div id={"recipe-ingredient-#{@ri.index}"} class="flex items-start gap-2">
      <.input field={@ri[:confirmed_name]} type="hidden" />
      <div class="relative flex-1" data-combobox>
        <.input
          field={@name}
          type="text"
          placeholder="Ingredient"
          autocomplete="off"
          phx-debounce="200"
          role="combobox"
          aria-autocomplete="list"
          aria-controls={@listbox_id}
          aria-expanded={to_string(@results != [])}
        />
        <ul
          :if={@results != []}
          id={@listbox_id}
          role="listbox"
          class="absolute inset-x-0 top-11 z-10 max-h-60 overflow-auto rounded-box border border-base-300 bg-base-100 py-1 shadow-lg"
        >
          <li
            :for={ingredient <- @results}
            id={"#{@name.id}-option-#{ingredient.id}"}
            role="option"
            aria-selected="false"
            data-fill-id={@name.id}
            data-fill-value={ingredient.name}
            class="cursor-pointer px-3 py-2 text-sm transition-colors hover:bg-base-200 aria-selected:bg-primary aria-selected:text-primary-content"
          >
            {ingredient.name}
          </li>
        </ul>
        <div :for={suggestion <- @name_suggestions} class="-mt-1 mb-2 flex flex-wrap gap-2">
          <button
            type="button"
            id={"#{@name.id}-use-suggestion"}
            class="btn btn-xs btn-primary"
            data-fill-id={@name.id}
            data-fill-value={suggestion}
          >
            Use {suggestion}
          </button>
          <button
            type="button"
            id={"#{@name.id}-keep-new"}
            class="btn btn-xs btn-ghost"
            data-fill-id={@ri[:confirmed_name].id}
            data-fill-value={@name.value}
            data-dispatch-id={@name.id}
          >
            Add "{@name.value}" as new ingredient
          </button>
        </div>
      </div>
      <div class="w-36">
        <.input field={@amount} type="text" placeholder="250 g" phx-debounce="200" />
        <button
          :for={suggestion <- @amount_suggestions}
          type="button"
          id={"#{@amount.id}-use-suggestion"}
          class="btn btn-xs btn-primary -mt-1 mb-2"
          data-fill-id={@amount.id}
          data-fill-value={suggestion}
        >
          Use {suggestion}
        </button>
      </div>
      <label
        :if={not @last?}
        id={"recipe-ingredient-#{@ri.index}-remove"}
        class="btn btn-ghost btn-square text-base-content/60 transition hover:text-error"
        title="Remove ingredient"
      >
        <input
          type="checkbox"
          name="recipe[recipe_ingredients_drop][]"
          value={@ri.index}
          class="hidden"
        />
        <.icon name="hero-x-mark" class="size-5" />
      </label>
      <span :if={@last?} class="w-10 shrink-0"></span>
    </div>
    """
  end

  # The values suggested by "did you mean" errors on a field.
  defp suggestions(form, field) do
    for {^field, {_message, opts}} <- form.errors, suggestion = opts[:suggestion], do: suggestion
  end
end
