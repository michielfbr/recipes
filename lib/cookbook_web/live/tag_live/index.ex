defmodule CookbookWeb.TagLive.Index do
  use CookbookWeb, :live_view

  import CookbookWeb.TagComponents

  alias Cookbook.Tags
  alias Cookbook.Tags.Tag

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.header>
        Tags
        <:subtitle>Shared by everyone, to group recipes like "Vegetarisch" or "Dessert".</:subtitle>
      </.header>

      <.form
        for={@new_form}
        id="new-tag-form"
        phx-change="validate_new"
        phx-submit="create"
        class="space-y-3 rounded-2xl border border-base-300 p-4"
      >
        <div class="flex items-start gap-2">
          <div class="flex-1">
            <.input
              field={@new_form[:name]}
              id="new-tag-name"
              placeholder="New tag"
              autocomplete="off"
              data-1p-ignore
              aria-label="Name"
            />
          </div>
          <.button id="create-tag" phx-disable-with="Adding…" class="btn btn-primary mt-1">
            <.icon name="hero-plus" class="size-4" /> Add
          </.button>
        </div>
        <.color_picker field={@new_form[:color]} />
      </.form>

      <ul id="tags" phx-update="stream" class="divide-y divide-base-300">
        <li id="tags-empty" class="hidden py-10 text-center text-base-content/60 only:block">
          No tags yet. Add your first one above.
        </li>
        <li :for={{id, tag} <- @streams.tags} id={id} class="group py-3">
          <%= if @editing_id == tag.id do %>
            <.form
              for={@edit_form}
              id="edit-tag-form"
              phx-change="validate_edit"
              phx-submit="update"
              phx-window-keydown="cancel_edit"
              phx-key="Escape"
              class="space-y-3"
            >
              <div class="flex items-start gap-2">
                <div class="flex-1">
                  <.input
                    field={@edit_form[:name]}
                    id="edit-tag-name"
                    autocomplete="off"
                    data-1p-ignore
                    aria-label="Name"
                    phx-mounted={JS.focus()}
                  />
                </div>
                <.button id="update-tag" phx-disable-with="Saving…" class="btn btn-primary mt-1">
                  Save
                </.button>
                <button
                  type="button"
                  id="cancel-edit-tag"
                  phx-click="cancel_edit"
                  class="btn btn-ghost mt-1"
                >
                  Cancel
                </button>
              </div>
              <.color_picker field={@edit_form[:color]} />
            </.form>
          <% else %>
            <div class="flex items-center gap-2">
              <.tag_badge tag={tag} />
              <div class="ml-auto flex gap-1 transition-opacity sm:opacity-0 sm:group-hover:opacity-100 sm:group-focus-within:opacity-100">
                <button
                  type="button"
                  id={"edit-tag-#{tag.id}"}
                  phx-click="edit"
                  phx-value-id={tag.id}
                  class="btn btn-ghost btn-sm btn-square"
                  aria-label={"Edit #{tag.name}"}
                >
                  <.icon name="hero-pencil-square" class="size-4" />
                </button>
                <button
                  type="button"
                  id={"delete-tag-#{tag.id}"}
                  phx-click="confirm_delete"
                  phx-value-id={tag.id}
                  class="btn btn-ghost btn-sm btn-square text-error hover:bg-error/10"
                  aria-label={"Delete #{tag.name}"}
                >
                  <.icon name="hero-trash" class="size-4" />
                </button>
              </div>
            </div>
          <% end %>
        </li>
      </ul>

      <div
        :if={@deleting}
        id="confirm-delete-tag-modal"
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="confirm-delete-tag-title"
        class="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4 backdrop-blur-sm transition-opacity duration-150 starting:opacity-0"
        phx-window-keydown="cancel_delete"
        phx-key="Escape"
      >
        <div
          class="w-full max-w-sm rounded-box bg-base-100 p-6 shadow-xl transition duration-150 starting:scale-95 starting:opacity-0"
          phx-click-away="cancel_delete"
        >
          <div class="flex items-start gap-4">
            <div class="flex size-10 shrink-0 items-center justify-center rounded-full bg-error/10">
              <.icon name="hero-exclamation-triangle" class="size-5 text-error" />
            </div>
            <div>
              <h2 id="confirm-delete-tag-title" class="text-base font-semibold">Delete tag?</h2>
              <p class="mt-1 text-sm text-base-content/70">
                <.tag_badge tag={@deleting} /> is removed for everyone.
              </p>
            </div>
          </div>
          <div class="mt-6 flex justify-end gap-2">
            <button
              type="button"
              id="cancel-delete-tag"
              phx-click="cancel_delete"
              class="btn btn-ghost"
            >
              Cancel
            </button>
            <button
              type="button"
              id="confirm-delete-tag"
              phx-click="delete"
              phx-disable-with="Deleting…"
              class="btn btn-error"
            >
              Delete
            </button>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope

    socket
    |> assign(:page_title, "Tags")
    |> assign(:editing_id, nil)
    |> assign(:edit_form, nil)
    |> assign(:deleting, nil)
    |> assign_new_form(Tags.change_tag(scope, %Tag{}))
    |> stream(:tags, Tags.list_tags(scope))
    |> ok()
  end

  @impl true
  def handle_event("validate_new", %{"tag" => params}, socket) do
    changeset = Tags.change_tag(socket.assigns.current_scope, %Tag{}, params)

    socket
    |> assign_new_form(Map.put(changeset, :action, :validate))
    |> noreply()
  end

  def handle_event("create", %{"tag" => params}, socket) do
    scope = socket.assigns.current_scope

    case Tags.create_tag(scope, params) do
      {:ok, tag} ->
        socket
        |> assign_new_form(Tags.change_tag(scope, %Tag{color: tag.color}))
        |> reset_tags()
        |> noreply()

      {:error, changeset} ->
        socket |> assign_new_form(changeset) |> noreply()
    end
  end

  def handle_event("edit", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope
    tag = Tags.get_tag!(scope, id)

    socket
    |> stop_editing()
    |> assign(:editing_id, tag.id)
    |> assign(:edit_form, to_form(Tags.change_tag(scope, tag)))
    |> stream_insert(:tags, tag)
    |> noreply()
  end

  def handle_event("validate_edit", %{"tag" => params}, socket) do
    scope = socket.assigns.current_scope
    tag = Tags.get_tag!(scope, socket.assigns.editing_id)
    changeset = Tags.change_tag(scope, tag, params)

    socket
    |> assign(:edit_form, to_form(changeset, action: :validate))
    |> noreply()
  end

  def handle_event("update", %{"tag" => params}, socket) do
    scope = socket.assigns.current_scope
    tag = Tags.get_tag!(scope, socket.assigns.editing_id)

    case Tags.update_tag(scope, tag, params) do
      {:ok, _tag} ->
        socket
        |> assign(:editing_id, nil)
        |> assign(:edit_form, nil)
        |> reset_tags()
        |> noreply()

      {:error, changeset} ->
        socket |> assign(:edit_form, to_form(changeset)) |> noreply()
    end
  end

  def handle_event("cancel_edit", _params, socket) do
    socket |> stop_editing() |> noreply()
  end

  def handle_event("confirm_delete", %{"id" => id}, socket) do
    socket
    |> assign(:deleting, Tags.get_tag!(socket.assigns.current_scope, id))
    |> noreply()
  end

  def handle_event("cancel_delete", _params, socket) do
    socket |> assign(:deleting, nil) |> noreply()
  end

  def handle_event("delete", _params, %{assigns: %{deleting: %Tag{} = tag}} = socket) do
    {:ok, _} = Tags.delete_tag(socket.assigns.current_scope, tag)

    socket =
      if socket.assigns.editing_id == tag.id,
        do: assign(socket, editing_id: nil, edit_form: nil),
        else: socket

    socket
    |> assign(:deleting, nil)
    |> stream_delete(:tags, tag)
    |> noreply()
  end

  defp assign_new_form(socket, changeset) do
    assign(socket, :new_form, to_form(changeset, id: "new-tag"))
  end

  # Shows the tag being edited as a badge again.
  defp stop_editing(%{assigns: %{editing_id: nil}} = socket), do: socket

  defp stop_editing(socket) do
    tag = Tags.get_tag!(socket.assigns.current_scope, socket.assigns.editing_id)

    socket
    |> assign(:editing_id, nil)
    |> assign(:edit_form, nil)
    |> stream_insert(:tags, tag)
  end

  # Re-streams all tags, to keep them ordered by name.
  defp reset_tags(socket) do
    stream(socket, :tags, Tags.list_tags(socket.assigns.current_scope), reset: true)
  end
end
