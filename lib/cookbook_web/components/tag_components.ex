defmodule CookbookWeb.TagComponents do
  @moduledoc """
  Components to show tags, pick their color and put them on recipes.
  """
  use Phoenix.Component

  alias Cookbook.Tags.Tag
  alias Phoenix.LiveView.JS

  @doc """
  Renders a tag as a pill tinted with its color, readable in light and dark theme.

  ## Examples

      <.tag_badge tag={@tag} />
      <.tag_badge tag={@tag} size="sm" />
  """
  attr :tag, Tag, required: true
  attr :size, :string, default: "md", values: ~w(sm md)
  attr :class, :any, default: nil
  attr :rest, :global

  def tag_badge(assigns) do
    ~H"""
    <span
      class={[
        "tag-tint inline-flex items-center rounded-full font-medium whitespace-nowrap",
        @size == "md" && "gap-1.5 px-2.5 py-0.5 text-sm",
        @size == "sm" && "gap-1 px-2 py-px text-xs",
        @class
      ]}
      style={"--tag: #{Tag.hex(@tag.color)}"}
      {@rest}
    >
      <span class="size-2 rounded-full bg-(--tag)"></span>
      {@tag.name}
    </span>
    """
  end

  @doc """
  Renders a search field to put tags on, showing the selected tags as pills
  with a button to remove them. It scales to many tags: only the selected
  ones are shown, and the others are picked from a list filtered as you type.

  Every tag is a checkbox named `name`, so the form sends the selected ids
  like a list of checkboxes. An empty value is sent too, so no tags selected
  still sends the field. The search field isn't part of the form.

  ## Examples

      <.tag_picker id="recipe-tags" name="recipe[tag_ids][]" tags={@tags} selected_ids={[1]} />
  """
  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :tags, :list, required: true
  attr :selected_ids, :list, required: true
  slot :empty, doc: "shown when there are no tags"

  def tag_picker(assigns) do
    {selected, unselected} = Enum.split_with(assigns.tags, &(&1.id in assigns.selected_ids))
    assigns = assign(assigns, selected: selected, unselected: unselected)

    ~H"""
    <div id={@id} phx-hook=".TagPicker" class="mb-2">
      <span id={"#{@id}-label"} class="label mb-1 text-xs">Tags</span>
      <input type="hidden" name={@name} value="" />
      <p :if={@tags == []} class="text-sm text-base-content/60">{render_slot(@empty)}</p>
      <div :if={@tags != []} class="relative">
        <div
          data-tag-box
          class="flex min-h-10 w-full cursor-text flex-wrap items-center gap-1.5 rounded-field border border-base-content/20 bg-base-100 px-2 py-1.5 transition-colors focus-within:border-base-content/40"
        >
          <span
            :for={tag <- @selected}
            id={"#{@id}-selected-#{tag.id}"}
            class="tag-tint inline-flex items-center gap-1 rounded-full py-0.5 pr-1 pl-2.5 text-sm font-medium transition duration-150 starting:scale-90 starting:opacity-0"
            style={"--tag: #{Tag.hex(tag.color)}"}
          >
            <span class="size-2 rounded-full bg-(--tag)"></span>
            {tag.name}
            <label
              class="ml-0.5 flex size-5 cursor-pointer items-center justify-center rounded-full opacity-60 transition hover:bg-(--tag)/20 hover:opacity-100 has-focus-visible:opacity-100 has-focus-visible:outline-2 has-focus-visible:outline-(--tag)"
              title={"Remove #{tag.name}"}
            >
              <input
                type="checkbox"
                id={"#{@id}-#{tag.id}"}
                name={@name}
                value={tag.id}
                checked
                class="sr-only"
                aria-label={"Remove #{tag.name}"}
              />
              <span class="hero-x-mark-micro size-3.5"></span>
            </label>
          </span>
          <input
            type="text"
            id={"#{@id}-search"}
            form={"#{@id}-search-form"}
            placeholder={if @selected == [], do: "Add tags…", else: "Add…"}
            autocomplete="off"
            data-1p-ignore
            role="combobox"
            aria-labelledby={"#{@id}-label"}
            aria-autocomplete="list"
            aria-controls={"#{@id}-options"}
            aria-expanded="false"
            phx-mounted={JS.ignore_attributes(["aria-expanded", "aria-activedescendant"])}
            class="min-w-20 flex-1 bg-transparent py-0.5 text-sm outline-none placeholder:text-base-content/40"
          />
        </div>
        <ul
          id={"#{@id}-options"}
          role="listbox"
          aria-labelledby={"#{@id}-label"}
          hidden
          phx-mounted={JS.ignore_attributes(["hidden"])}
          class="absolute inset-x-0 top-full z-10 mt-1 max-h-60 overflow-auto rounded-box border border-base-300 bg-base-100 py-1 shadow-lg"
        >
          <li
            :for={tag <- @unselected}
            id={"#{@id}-option-#{tag.id}"}
            role="option"
            aria-selected="false"
            data-name={String.downcase(tag.name)}
            phx-mounted={JS.ignore_attributes(["hidden", "aria-selected"])}
            class="group/option"
          >
            <label class="flex cursor-pointer items-center gap-2 px-3 py-2 text-sm transition-colors hover:bg-base-200 group-aria-selected/option:bg-primary group-aria-selected/option:text-primary-content">
              <input
                type="checkbox"
                id={"#{@id}-#{tag.id}"}
                name={@name}
                value={tag.id}
                class="sr-only"
                tabindex="-1"
              />
              <span
                class="size-2 rounded-full group-aria-selected/option:ring-2 group-aria-selected/option:ring-primary-content"
                style={"background-color: #{Tag.hex(tag.color)}"}
              ></span>
              {tag.name}
            </label>
          </li>
          <li
            id={"#{@id}-no-match"}
            hidden={@unselected != []}
            phx-mounted={JS.ignore_attributes(["hidden"])}
            class="px-3 py-2 text-sm text-base-content/60"
          >
            <%= if @unselected == [] do %>
              All tags are added
            <% else %>
              No matching tags
            <% end %>
          </li>
        </ul>
      </div>
      <script :type={Phoenix.LiveView.ColocatedHook} name=".TagPicker">
        // Opens the list of tags while the search field has the focus, filters
        // it as you type and checks the picked tag's checkbox, which makes the
        // form send the change. The open state and filter live here: the
        // server leaves those attributes alone (see JS.ignore_attributes).
        export default {
          mounted() {
            this.el.addEventListener("focusin", (e) => {
              if (e.target === this.search()) this.open()
            })
            this.el.addEventListener("focusout", (e) => {
              if (!this.el.contains(e.relatedTarget)) this.close()
            })
            this.el.addEventListener("input", (e) => {
              if (e.target === this.search()) {
                this.filter()
                this.open()
              }
            })
            // keep the focus in the search field when picking a tag
            this.el.addEventListener("mousedown", (e) => {
              if (e.target.closest("[role=option]")) e.preventDefault()
            })
            this.el.addEventListener("click", (e) => {
              const option = e.target.closest("[role=option]")
              if (option) {
                e.preventDefault()
                this.pick(option)
              } else if (e.target.closest("[data-tag-box]") && !e.target.closest("label")) {
                this.search().focus()
              }
            })
            this.el.addEventListener("keydown", (e) => {
              if (e.target === this.search()) this.keydown(e)
            })
          },
          updated() {
            // a picked tag is no longer an option, and there may be new ones
            this.filter()
          },
          search() {
            return this.el.querySelector("[role=combobox]")
          },
          listbox() {
            return this.el.querySelector("[role=listbox]")
          },
          visibleOptions() {
            return [...this.el.querySelectorAll("[role=option]")].filter((o) => !o.hidden)
          },
          open() {
            if (!this.listbox()) return
            this.listbox().hidden = false
            this.search().setAttribute("aria-expanded", "true")
          },
          close() {
            if (!this.listbox()) return
            this.listbox().hidden = true
            this.search().setAttribute("aria-expanded", "false")
            this.highlight(null)
          },
          filter() {
            const search = this.search()
            if (!search) return
            const term = search.value.trim().toLowerCase()
            const options = [...this.el.querySelectorAll("[role=option]")]
            options.forEach((o) => (o.hidden = !o.dataset.name.includes(term)))
            document.getElementById(`${this.el.id}-no-match`).hidden =
              options.some((o) => !o.hidden) || (options.length > 0 && term === "")
            const current = this.el.querySelector("[role=option][aria-selected=true]")
            if (current?.hidden) this.highlight(null)
          },
          highlight(option) {
            this.el.querySelectorAll("[role=option][aria-selected=true]").forEach((o) => {
              o.setAttribute("aria-selected", "false")
            })
            if (option) {
              option.setAttribute("aria-selected", "true")
              this.search().setAttribute("aria-activedescendant", option.id)
              option.scrollIntoView({ block: "nearest" })
            } else {
              this.search()?.removeAttribute("aria-activedescendant")
            }
          },
          pick(option) {
            const checkbox = option.querySelector("input[type=checkbox]")
            checkbox.checked = true
            checkbox.dispatchEvent(new Event("input", { bubbles: true }))
            this.search().value = ""
            this.highlight(null)
          },
          keydown(e) {
            const options = this.visibleOptions()
            const current = options.findIndex((o) => o.getAttribute("aria-selected") === "true")

            switch (e.key) {
              case "ArrowDown":
              case "ArrowUp": {
                e.preventDefault()
                this.open()
                if (options.length === 0) return
                const step = e.key === "ArrowDown" ? 1 : -1
                const next = current === -1 && step === -1 ? options.length - 1 : current + step
                this.highlight(options[(next + options.length) % options.length])
                break
              }
              case "Enter":
                e.preventDefault()
                if (current !== -1) this.pick(options[current])
                else if (options.length === 1 && this.search().value.trim() !== "") this.pick(options[0])
                break
              case "Escape":
                if (!this.listbox().hidden) {
                  e.preventDefault()
                  e.stopPropagation()
                  this.close()
                }
                break
              case "Backspace": {
                if (this.search().value !== "") return
                const selected = this.el.querySelectorAll("[data-tag-box] input[type=checkbox]")
                const last = selected[selected.length - 1]
                if (last) {
                  last.checked = false
                  last.dispatchEvent(new Event("input", { bubbles: true }))
                }
                break
              }
            }
          },
        }
      </script>
    </div>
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
