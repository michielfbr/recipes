defmodule CookbookWeb.TagComponents do
  @moduledoc """
  Components to show tags and pick their color.
  """
  use Phoenix.Component

  alias Cookbook.Tags.Tag

  @doc """
  Renders a tag as a pill tinted with its color, readable in light and dark theme.

  ## Examples

      <.tag_badge tag={@tag} />
  """
  attr :tag, Tag, required: true
  attr :rest, :global

  def tag_badge(assigns) do
    assigns = assign(assigns, :hex, Tag.hex(assigns.tag.color))

    ~H"""
    <span
      class="inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-sm font-medium"
      style={"background-color: color-mix(in oklab, #{@hex} 16%, transparent); color: color-mix(in oklab, #{@hex} 65%, var(--color-base-content))"}
      {@rest}
    >
      <span class="size-2 rounded-full" style={"background-color: #{@hex}"}></span>
      {@tag.name}
    </span>
    """
  end

  @doc """
  Renders the colors of `Cookbook.Tags.Tag.colors/0` as swatches to pick one from.

  ## Examples

      <.color_picker field={@form[:color]} />
  """
  attr :field, Phoenix.HTML.FormField, required: true

  def color_picker(assigns) do
    assigns = assign(assigns, :colors, Tag.colors())

    ~H"""
    <fieldset class="flex flex-wrap gap-2" id={"#{@field.id}-picker"}>
      <legend class="sr-only">Color</legend>
      <label :for={{color, hex} <- @colors} class="cursor-pointer" title={color}>
        <input
          type="radio"
          id={"#{@field.id}-#{color}"}
          name={@field.name}
          value={color}
          checked={to_string(@field.value) == to_string(color)}
          class="peer sr-only"
        />
        <span class="sr-only">{color}</span>
        <span
          class="block size-7 rounded-full ring-offset-2 ring-offset-base-100 transition duration-150 hover:scale-110 peer-checked:scale-110 peer-checked:ring-2 peer-checked:ring-base-content/70 peer-focus-visible:ring-2 peer-focus-visible:ring-primary"
          style={"background-color: #{hex}"}
          aria-hidden="true"
        ></span>
      </label>
    </fieldset>
    """
  end
end
