defmodule CookbookWeb.RecipeLive.ImportComponents do
  @moduledoc """
  The parts of the recipe form for importing a recipe, from text or a web page.
  """
  use CookbookWeb, :html

  attr :form, Phoenix.HTML.Form, required: true
  attr :reading?, :boolean, required: true
  attr :error, :string, default: nil

  @doc "The form to paste a recipe's text in, to import it."
  def import_text(assigns) do
    ~H"""
    <.form for={@form} id="import-text-form" phx-change="import_change" phx-submit="import">
      <.input
        field={@form[:text]}
        type="textarea"
        label="Recipe text"
        rows="8"
        required
        readonly={@reading?}
        placeholder="Paste the recipe here: the title, ingredients and steps"
        phx-debounce="200"
        class={[
          "w-full textarea sm:min-h-80 font-mono text-sm leading-relaxed transition",
          @reading? && "opacity-60"
        ]}
      />

      <div
        :if={@error}
        id="import-error"
        role="alert"
        class="mb-4 flex flex-col gap-3 rounded-xl border border-error/30 bg-error/5 p-4 sm:flex-row sm:items-center"
      >
        <p class="flex flex-1 items-center gap-2 text-sm">
          <.icon name="hero-exclamation-triangle" class="size-5 shrink-0 text-error" />
          {@error}
        </p>
        <.button id="import-start-from-scratch" navigate={~p"/recipes/new"} class="btn btn-sm">
          Start from scratch
        </.button>
      </div>

      <.import_reading :if={@reading?}>Reading recipe…</.import_reading>

      <footer class="flex items-center gap-2">
        <.button
          id="import-submit"
          variant="primary"
          disabled={@reading? or blank?(@form[:text].value)}
        >
          <%= if @reading? do %>
            <.icon name="hero-arrow-path" class="size-4 animate-spin" /> Reading…
          <% else %>
            <.icon name="hero-sparkles" class="size-4" /> Read recipe
          <% end %>
        </.button>
        <.button navigate={~p"/recipes"}>Cancel</.button>
      </footer>
    </.form>
    """
  end

  attr :host, :string, required: true
  attr :reading?, :boolean, required: true
  attr :error, :string, default: nil

  @doc "The progress and errors of importing a recipe from a web page."
  def import_url(assigns) do
    ~H"""
    <div id="import-url">
      <.import_reading :if={@reading?}>Reading recipe from {@host}…</.import_reading>

      <div
        :if={@error}
        id="import-error"
        role="alert"
        class="mb-4 rounded-xl border border-error/30 bg-error/5 p-4 transition duration-200 starting:opacity-0"
      >
        <p class="flex items-start gap-2 text-sm">
          <.icon name="hero-exclamation-triangle" class="mt-0.5 size-5 shrink-0 text-error" />
          <span>
            {@error}
            <span class="mt-0.5 block text-base-content/60">{@host}</span>
          </span>
        </p>
        <div class="mt-4 flex flex-col gap-2 sm:flex-row">
          <.button id="import-paste-text" variant="primary" navigate={~p"/recipes/import"}>
            <.icon name="hero-clipboard-document-list" class="size-4" /> Paste text instead
          </.button>
          <.button id="import-start-from-scratch" navigate={~p"/recipes/new"}>
            Start from scratch
          </.button>
        </div>
      </div>

      <footer :if={@reading?} class="flex items-center gap-2">
        <.button navigate={~p"/recipes"}>Cancel</.button>
      </footer>
    </div>
    """
  end

  slot :inner_block, required: true

  defp import_reading(assigns) do
    ~H"""
    <div id="import-reading" aria-live="polite" class="mb-4 rounded-xl border border-base-300 p-4">
      <p class="mb-3 flex items-center gap-2 text-sm font-medium">
        <.icon name="hero-sparkles" class="size-5 shrink-0 animate-pulse text-primary" />
        <span class="min-w-0 truncate">{render_slot(@inner_block)}</span>
      </p>
      <div class="space-y-2 animate-pulse" aria-hidden="true">
        <div class="h-4 w-1/2 rounded bg-base-300"></div>
        <div class="h-3 w-1/3 rounded bg-base-200"></div>
        <div class="h-3 w-2/5 rounded bg-base-200"></div>
        <div class="h-3 w-5/6 rounded bg-base-200"></div>
        <div class="h-3 w-3/4 rounded bg-base-200"></div>
      </div>
    </div>
    """
  end

  defp blank?(value), do: value in [nil, ""] or String.trim(value) == ""
end
