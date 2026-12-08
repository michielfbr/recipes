defmodule CookbookWeb.RecipeLive.Index do
  use CookbookWeb, :live_view

  alias Cookbook.Recipes
  alias Cookbook.Recipes.CookingTime
  alias Cookbook.Recipes.Search

  import CookbookWeb.TagComponents, only: [tag_badge: 1]

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Recipes
        <:actions>
          <.button
            id="new-recipe"
            variant="primary"
            phx-click={show_modal("new-recipe-modal")}
          >
            <.icon name="hero-plus" /> New
          </.button>
        </:actions>
      </.header>

      <.modal id="new-recipe-modal" title="New recipe">
        <:subtitle>How do you want to start?</:subtitle>
        <div class="flex flex-col gap-3">
          <.new_recipe_option
            id="new-from-website"
            icon="hero-globe-alt"
            title="From website"
            phx-click={show_url_form()}
          >
            Paste a link to a recipe. It's read and translated to Dutch for you.
          </.new_recipe_option>
          <.form
            for={@url_form}
            id="import-url-form"
            phx-submit="import_url"
            phx-hook=".FocusOnShow"
            class="hidden rounded-xl border border-primary/50 bg-primary/5 p-4 transition duration-200 ease-out starting:-translate-y-1 starting:opacity-0"
          >
            <div class="mb-3 flex items-center gap-4">
              <span class="flex size-11 shrink-0 items-center justify-center rounded-lg bg-primary text-primary-content">
                <.icon name="hero-globe-alt" class="size-6" />
              </span>
              <span class="font-medium">From website</span>
            </div>
            <.input
              field={@url_form[:url]}
              id="import-url-input"
              type="url"
              label="Link to the recipe"
              placeholder="https://"
              inputmode="url"
              autocomplete="off"
              required
            />
            <div class="mt-1 flex justify-end">
              <.button id="import-url-submit" variant="primary" phx-disable-with="Opening…">
                <.icon name="hero-arrow-down-tray" class="size-4" /> Import
              </.button>
            </div>
          </.form>
          <script :type={Phoenix.LiveView.ColocatedHook} name=".FocusOnShow">
            // JS.focus can't be used: hiding the clicked card moves the focus to
            // the body, which stops LiveView from retrying once the form is shown.
            export default {
              mounted() {
                this.el.addEventListener("phx:show-end", () => {
                  this.el.querySelector("input:not([type=hidden])")?.focus()
                })
              },
            }
          </script>
          <.new_recipe_option
            id="new-from-text"
            navigate={~p"/recipes/import"}
            icon="hero-clipboard-document-list"
            title="From text"
          >
            Paste a recipe from a website, email or note. It's translated to Dutch for you.
          </.new_recipe_option>
          <.new_recipe_option
            id="new-from-scratch"
            navigate={~p"/recipes/new"}
            icon="hero-pencil-square"
            title="From scratch"
          >
            Start with an empty recipe.
          </.new_recipe_option>
        </div>
      </.modal>

      <%!-- As wide as the recipe titles in the table (without the thumbnail
           and the Edit column), but centered. --%>
      <.form
        for={@search_form}
        id="recipe-search"
        phx-change="search"
        phx-submit="search"
        role="search"
        class="mb-2 px-18"
        phx-hook=".RememberListPath"
      >
        <div class="group relative">
          <.icon
            name="hero-magnifying-glass"
            class="pointer-events-none absolute top-1/2 left-4 z-10 size-5 -translate-y-1/2 text-base-content/40"
          />
          <.input
            field={@search_form[:query]}
            id="recipe-search-input"
            type="search"
            placeholder="Search by title, ingredient or tag"
            aria-label="Search recipes"
            autocomplete="off"
            phx-debounce="300"
            class="input w-full rounded-full pr-10 pl-11 transition focus:border-primary [&::-webkit-search-cancel-button]:appearance-none"
          />
          <%!-- Replaces the browser's own clear button, which differs per browser.
               Hidden while the field is empty, which shows the placeholder. --%>
          <button
            type="button"
            id="recipe-search-clear"
            phx-hook=".ClearSearch"
            aria-label="Clear search"
            class="absolute top-1/2 right-2 z-10 flex -translate-y-1/2 cursor-pointer rounded-full text-base-content/40 transition hover:scale-110 hover:text-base-content/70 focus-visible:outline-2 focus-visible:outline-primary group-has-[input:placeholder-shown]:hidden"
          >
            <.icon name="hero-x-circle-solid" class="size-6" />
          </button>
          <script :type={Phoenix.LiveView.ColocatedHook} name=".ClearSearch">
            // Empties the field and submits right away, skipping the debounce.
            export default {
              mounted() {
                this.el.addEventListener("click", () => {
                  const input = document.getElementById("recipe-search-input")
                  input.value = ""
                  input.focus()
                  input.form.requestSubmit()
                })
              },
            }
          </script>
        </div>
        <p
          :if={@searching?}
          id="recipe-search-count"
          class="px-4 text-sm text-base-content/60"
          aria-live="polite"
        >
          {ngettext("1 recipe found", "%{count} recipes found", @recipe_count)}
        </p>
      </.form>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".RememberListPath">
        // Remembers the list's path with its search, for the Back button on a
        // recipe to return to (see RecipeLive.Show's .BackToList hook).
        export default {
          mounted() {
            this.handleEvent("remember-list-path", ({path}) => {
              sessionStorage.setItem("recipes-list-path", path)
            })
          },
        }
      </script>

      <div
        :if={@searching? and @recipe_count == 0}
        id="recipe-search-empty"
        class="flex flex-col items-center gap-2 py-12 text-center text-base-content/60"
      >
        <.icon name="hero-face-frown" class="size-8 text-base-content/30" />
        <p>No recipes match “{@search_form[:query].value}”.</p>
      </div>

      <.table
        id="recipes"
        rows={@streams.recipes}
        row_click={fn {_id, recipe} -> JS.navigate(~p"/recipes/#{recipe}") end}
      >
        <:col :let={{_id, recipe}}>
          <div class="flex items-center gap-3">
            <.thumbnail recipe={recipe} />
            <div class="flex min-w-0 flex-1 items-center gap-2">
              <span>{recipe.title}</span>
              <.recipe_tags :if={recipe.tags != []} recipe={recipe} />
            </div>
          </div>
        </:col>
        <:col :let={{_id, recipe}}>
          <span
            :if={recipe.cooking_time}
            id={"recipe-cooking-time-#{recipe.id}"}
            class="flex items-center justify-end gap-2 text-sm whitespace-nowrap text-base-content/50"
          >
            <.icon name="hero-clock" class="size-4" />
            <span class="tabular-nums">{CookingTime.format(recipe.cooking_time)}</span>
          </span>
        </:col>
        <:action :let={{_id, recipe}}>
          <div class="sr-only">
            <.link navigate={~p"/recipes/#{recipe}"}>Show</.link>
          </div>
        </:action>
      </.table>
    </Layouts.app>
    """
  end

  attr :recipe, Cookbook.Recipes.Recipe, required: true

  # The tags next to the title: the first 3, then the 4th fading out to show
  # there are more. They get the space the title leaves, and fade out at the
  # end when even those don't fit. Hovering the row shows them all.
  defp recipe_tags(assigns) do
    ~H"""
    <div
      id={"recipe-#{@recipe.id}-tags"}
      class="flex w-0 min-w-0 flex-1 gap-1 overflow-hidden [mask-image:linear-gradient(to_right,black_calc(100%_-_1.5rem),transparent)] in-[tr:hover]:flex-wrap in-[tr:hover]:[mask-image:none]"
    >
      <.tag_badge
        :for={{tag, index} <- Enum.with_index(@recipe.tags)}
        id={"recipe-#{@recipe.id}-tag-#{tag.id}"}
        tag={tag}
        size="sm"
        class={[
          index == 3 &&
            "[mask-image:linear-gradient(to_right,black,transparent)] in-[tr:hover]:[mask-image:none]",
          index > 3 && "hidden! in-[tr:hover]:inline-flex!"
        ]}
      />
    </div>
    """
  end

  attr :recipe, Cookbook.Recipes.Recipe, required: true

  # The original image, scaled down by the browser; loaded once it scrolls into view.
  defp thumbnail(assigns) do
    ~H"""
    <%= if @recipe.image_key do %>
      <img
        id={"recipe-thumbnail-#{@recipe.id}"}
        src={Recipes.recipe_image_url(@recipe)}
        alt=""
        loading="lazy"
        decoding="async"
        class="size-10 shrink-0 rounded-lg bg-base-200 object-cover"
      />
    <% else %>
      <span class="flex size-10 shrink-0 items-center justify-center rounded-lg bg-base-200 text-base-content/30">
        <.icon name="hero-photo" class="size-5" />
      </span>
    <% end %>
    """
  end

  attr :id, :string, required: true
  attr :navigate, :string, default: nil, doc: "renders a link; without it a button"
  attr :icon, :string, required: true
  attr :title, :string, required: true
  attr :rest, :global
  slot :inner_block, required: true

  defp new_recipe_option(%{navigate: nil} = assigns) do
    ~H"""
    <button type="button" id={@id} class={option_class()} {@rest}>
      <.new_recipe_option_content icon={@icon} title={@title}>
        {render_slot(@inner_block)}
      </.new_recipe_option_content>
    </button>
    """
  end

  defp new_recipe_option(assigns) do
    ~H"""
    <.link id={@id} navigate={@navigate} class={option_class()} {@rest}>
      <.new_recipe_option_content icon={@icon} title={@title}>
        {render_slot(@inner_block)}
      </.new_recipe_option_content>
    </.link>
    """
  end

  defp option_class do
    "group flex w-full items-center gap-4 rounded-xl border border-base-300 p-4 text-left transition duration-200 hover:-translate-y-0.5 hover:border-primary/50 hover:bg-primary/5 hover:shadow-md focus-visible:outline-2 focus-visible:outline-primary"
  end

  attr :icon, :string, required: true
  attr :title, :string, required: true
  slot :inner_block, required: true

  defp new_recipe_option_content(assigns) do
    ~H"""
    <span class="flex size-11 shrink-0 items-center justify-center rounded-lg bg-primary/10 text-primary transition group-hover:bg-primary group-hover:text-primary-content">
      <.icon name={@icon} class="size-6" />
    </span>
    <span class="min-w-0 flex-1">
      <span class="block font-medium">{@title}</span>
      <span class="block text-sm text-base-content/70">{render_slot(@inner_block)}</span>
    </span>
    <.icon
      name="hero-chevron-right"
      class="size-5 text-base-content/40 transition group-hover:translate-x-0.5 group-hover:text-primary"
    />
    """
  end

  defp show_url_form do
    JS.hide(to: "#new-from-website")
    # The form animates in with CSS `starting:` classes, and its
    # .FocusOnShow hook focuses the URL field.
    |> JS.show(to: "#import-url-form")
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Recipes.subscribe_recipes(socket.assigns.current_scope)
    end

    socket
    |> assign(:page_title, "Recipes")
    |> assign(:url_form, to_form(%{"url" => ""}, as: :import))
    |> ok()
  end

  # The query is kept in the URL, so going back to the list shows the same search.
  @impl true
  def handle_params(params, _uri, socket) do
    query =
      case params do
        %{"q" => query} when is_binary(query) -> query
        _ -> ""
      end

    socket
    |> assign_search(query)
    |> push_event("remember-list-path", %{path: search_path(query)})
    |> noreply()
  end

  @impl true
  def handle_event("search", %{"search" => %{"query" => query}}, socket) do
    {:noreply, push_patch(socket, to: search_path(query), replace: true)}
  end

  def handle_event("import_url", %{"import" => %{"url" => url}}, socket) do
    case String.trim(url) do
      "" -> {:noreply, socket}
      url -> {:noreply, push_navigate(socket, to: ~p"/recipes/import?#{[url: url]}")}
    end
  end

  @impl true
  def handle_info({type, %Cookbook.Recipes.Recipe{}}, socket)
      when type in [:created, :updated, :deleted] do
    socket
    |> assign_search(socket.assigns.search_form[:query].value)
    |> noreply()
  end

  defp search_path(query) do
    case String.trim(query) do
      "" -> ~p"/recipes"
      _ -> ~p"/recipes?#{[q: query]}"
    end
  end

  # Shows the recipes matching the query, all of them when it's too short to search.
  defp assign_search(socket, query) do
    recipes = Recipes.search_recipes(socket.assigns.current_scope, query)

    socket
    |> assign(:search_form, to_form(%{"query" => query}, as: :search))
    |> assign(:searching?, Search.searching?(query))
    |> assign(:recipe_count, length(recipes))
    |> stream(:recipes, recipes, reset: true)
  end
end
