defmodule CookbookWeb.RecipeLive.ImageInput do
  @moduledoc """
  The image field of the recipe form, for an `:image` upload.
  """
  use CookbookWeb, :html

  alias Cookbook.Recipes.ImageFile

  attr :upload, Phoenix.LiveView.UploadConfig, required: true
  attr :image_url, :string, default: nil, doc: "the URL of the recipe's current image"
  attr :url_image, :map, default: nil, doc: "an image downloaded from a URL, not saved yet"
  attr :url_form, Phoenix.HTML.Form, required: true, doc: "the form of the image URL field"
  attr :downloading?, :boolean, default: false
  attr :error, :string, default: nil

  @doc """
  The recipe's image: a drop zone to add one, the current image, or a
  preview of the uploaded or downloaded one. The file input stays rendered
  for all of them, so the "Replace" button and the drop zone can use it.

  Below it is a field for the URL of an image to download. It belongs to the
  `#image-url-form` form, outside the recipe form, so Enter in it doesn't
  save the recipe.

  The section is the drop target, so a file can be dropped on any of them.
  """
  def image_input(assigns) do
    assigns = assign(assigns, :entry, List.first(assigns.upload.entries))

    ~H"""
    <section
      id="recipe-image"
      phx-drop-target={@upload.ref}
      class="group/drop mt-2 mb-4"
      aria-labelledby="recipe-image-label"
    >
      <h2 id="recipe-image-label" class="label mb-1 text-xs">Image</h2>
      <.live_file_input upload={@upload} class="sr-only" />
      <%= cond do %>
        <% @entry -> %>
          <figure
            id="recipe-image-preview"
            class="relative w-full max-w-md overflow-hidden rounded-box border border-base-300 bg-base-200 transition duration-200 starting:opacity-0"
          >
            <.live_img_preview
              entry={@entry}
              alt=""
              class={[
                "aspect-[4/3] w-full object-cover transition",
                !@entry.done? && "opacity-70"
              ]}
            />
            <div
              :if={!@entry.done?}
              id="recipe-image-progress"
              role="progressbar"
              aria-label="Uploading image"
              aria-valuenow={@entry.progress}
              aria-valuemin="0"
              aria-valuemax="100"
              class="absolute inset-x-0 bottom-0 h-1.5 bg-base-100/60"
            >
              <div
                class="h-full bg-primary transition-[width] duration-200"
                style={"width: #{@entry.progress}%"}
              >
              </div>
            </div>
            <button
              type="button"
              id="recipe-image-cancel"
              phx-click="cancel_image_upload"
              phx-value-ref={@entry.ref}
              title="Remove image"
              aria-label="Remove image"
              class="btn btn-circle btn-sm absolute top-2 right-2 border-0 bg-base-100/90 shadow backdrop-blur transition hover:bg-error hover:text-error-content"
            >
              <.icon name="hero-x-mark" class="size-4" />
            </button>
          </figure>
        <% @url_image -> %>
          <figure
            id="recipe-image-preview"
            class="relative w-full max-w-md overflow-hidden rounded-box border border-base-300 bg-base-200 transition duration-200 starting:opacity-0"
          >
            <img src={data_url(@url_image)} alt="" class="aspect-[4/3] w-full object-cover" />
            <button
              type="button"
              id="recipe-image-cancel"
              phx-click="cancel_image_url"
              title="Remove image"
              aria-label="Remove image"
              class="btn btn-circle btn-sm absolute top-2 right-2 border-0 bg-base-100/90 shadow backdrop-blur transition hover:bg-error hover:text-error-content"
            >
              <.icon name="hero-x-mark" class="size-4" />
            </button>
          </figure>
        <% @image_url -> %>
          <figure
            id="recipe-image-current"
            class="relative w-full max-w-md overflow-hidden rounded-box border border-base-300 bg-base-200"
          >
            <img src={@image_url} alt="" class="aspect-[4/3] w-full object-cover" />
            <div class="absolute top-2 right-2 flex gap-2">
              <label
                for={@upload.ref}
                id="recipe-image-replace"
                class="btn btn-sm border-0 bg-base-100/90 shadow backdrop-blur transition hover:bg-base-100"
              >
                <.icon name="hero-arrow-path" class="size-4" /> Replace
              </label>
              <button
                type="button"
                id="recipe-image-remove"
                phx-click="remove_image"
                title="Remove image"
                aria-label="Remove image"
                class="btn btn-circle btn-sm border-0 bg-base-100/90 shadow backdrop-blur transition hover:bg-error hover:text-error-content"
              >
                <.icon name="hero-trash" class="size-4" />
              </button>
            </div>
            <div class="pointer-events-none absolute inset-0 hidden items-center justify-center bg-primary/20 text-sm font-medium text-primary-content backdrop-blur-sm group-[.phx-drop-target-active]/drop:flex">
              Drop to replace
            </div>
          </figure>
        <% true -> %>
          <label
            for={@upload.ref}
            id="recipe-image-drop"
            class="flex h-36 w-full max-w-md cursor-pointer flex-col items-center justify-center gap-1.5 rounded-box border-2 border-dashed border-base-300 text-base-content/60 transition hover:border-primary/60 hover:bg-primary/5 hover:text-base-content group-[.phx-drop-target-active]/drop:scale-[1.01] group-[.phx-drop-target-active]/drop:border-primary group-[.phx-drop-target-active]/drop:bg-primary/10"
          >
            <.icon name="hero-photo" class="size-8" />
            <span class="text-sm font-medium">
              <span class="pointer-coarse:hidden">
                Drop a photo here or <span class="text-primary">browse</span>
              </span>
              <span class="pointer-fine:hidden text-primary">Choose a photo</span>
            </span>
            <span class="text-xs">JPEG, PNG or WebP, up to {div(ImageFile.max_bytes(), 1_000_000)} MB</span>
          </label>
      <% end %>
      <div :if={!@entry and !@url_image} id="recipe-image-url" class="mt-2 flex max-w-md gap-2">
        <div class="flex-1 [&_.fieldset]:mb-0">
          <.input
            field={@url_form[:url]}
            id="recipe-image-url-input"
            type="url"
            form="image-url-form"
            placeholder="…or paste the URL of an image"
            autocomplete="off"
            readonly={@downloading?}
            class={["w-full input input-sm transition", @downloading? && "opacity-60"]}
          />
        </div>
        <button
          type="submit"
          form="image-url-form"
          id="recipe-image-url-submit"
          class="btn btn-sm btn-soft btn-primary"
          disabled={@downloading?}
        >
          <%= if @downloading? do %>
            <.icon name="hero-arrow-path" class="size-4 animate-spin" /> Downloading…
          <% else %>
            <.icon name="hero-arrow-down-tray" class="size-4" /> Use
          <% end %>
        </button>
      </div>
      <p
        :if={@error}
        id="recipe-image-error"
        role="alert"
        class="mt-1.5 flex items-center gap-2 text-sm text-error"
      >
        <.icon name="hero-exclamation-circle" class="size-5" />
        {@error}
      </p>
    </section>
    """
  end

  # Shows a downloaded image before it's stored.
  defp data_url(%{data: data, content_type: content_type}),
    do: "data:#{content_type};base64,#{Base.encode64(data)}"

  @doc "Whether an image is still uploading."
  def uploading?(upload), do: Enum.any?(upload.entries, &(not &1.done?))
end
