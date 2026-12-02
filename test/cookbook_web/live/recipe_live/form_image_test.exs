defmodule CookbookWeb.RecipeLive.FormImageTest do
  use CookbookWeb.ConnCase

  import Phoenix.LiveViewTest
  import Cookbook.RecipesFixtures

  alias Cookbook.Recipes
  alias Cookbook.Recipes.ImageFile

  @moduletag :capture_log

  @jpeg <<0xFF, 0xD8, 0xFF, 0xE0, 0, 16, "JFIF", 0, "rest of the photo">>

  setup :register_and_log_in_user

  # Stubs the storage bucket: answers with `status` and sends every request
  # to the test as {method, path}.
  defp stub_storage(status \\ 200) do
    test_pid = self()

    Req.Test.stub(Cookbook.Storage.S3, fn conn ->
      send(test_pid, {conn.method, conn.request_path})
      Plug.Conn.send_resp(conn, status, "")
    end)
  end

  defp image_input(view, name, content, type \\ "image/jpeg") do
    file_input(view, "#recipe-form", :image, [%{name: name, content: content, type: type}])
  end

  defp upload(view, name, content \\ @jpeg) do
    view |> image_input(name, content) |> render_upload(name)
  end

  # Picks a file the upload refuses. In the browser, picking a file also
  # triggers the form's phx-change, which `render_upload/2` doesn't.
  defp pick_refused(view, name, content, type) do
    assert {:error, [[_ref, _reason]]} =
             view |> image_input(name, content, type) |> render_upload(name)

    view |> form("#recipe-form") |> render_change(%{"_target" => ["image"]})
  end

  defp save(view) do
    view
    |> form("#recipe-form", recipe: %{title: "soup", steps: %{"0" => %{instructions: "cook"}}})
    |> render_submit()
  end

  defp recipe_with_image(scope) do
    stub_storage()
    recipe = recipe_fixture(scope)
    {:ok, recipe} = Recipes.put_recipe_image(scope, recipe, @jpeg, "image/jpeg")
    assert_receive {"PUT", _path}
    recipe
  end

  test "shows a drop zone when the recipe has no image", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    assert has_element?(view, "#recipe-image[phx-drop-target]")
    assert has_element?(view, "#recipe-image-drop")
    refute has_element?(view, "#recipe-image-current")
  end

  test "stores the uploaded image when creating a recipe", %{conn: conn, scope: scope} do
    stub_storage()
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    upload(view, "photo.jpg")
    assert has_element?(view, "#recipe-image-preview")

    assert {:ok, _index, _html} = view |> save() |> follow_redirect(conn, ~p"/recipes")

    [recipe] = Recipes.list_recipes(scope)
    assert recipe.image_key =~ ~r"^recipes/#{recipe.id}/.+\.jpg$"
    key = recipe.image_key
    assert_receive {"PUT", "/test-bucket/" <> ^key}
  end

  test "shows the current image and replaces it", %{conn: conn, scope: scope} do
    recipe = recipe_with_image(scope)
    old_key = recipe.image_key
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

    assert has_element?(view, "#recipe-image-current img")
    assert has_element?(view, "#recipe-image-replace")

    upload(view, "new.jpg")
    assert has_element?(view, "#recipe-image-preview")
    refute has_element?(view, "#recipe-image-current")

    save(view)

    new_key = Recipes.get_recipe!(scope, recipe.id).image_key
    refute new_key == old_key
    assert_receive {"PUT", "/test-bucket/" <> ^new_key}
    assert_receive {"DELETE", "/test-bucket/" <> ^old_key}
  end

  test "removes the image when saved", %{conn: conn, scope: scope} do
    recipe = recipe_with_image(scope)
    key = recipe.image_key
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

    view |> element("#recipe-image-remove") |> render_click()
    assert has_element?(view, "#recipe-image-drop")

    save(view)

    assert Recipes.get_recipe!(scope, recipe.id).image_key == nil
    assert_receive {"DELETE", "/test-bucket/" <> ^key}
  end

  test "keeps the image when it's removed and the edit is cancelled", %{conn: conn, scope: scope} do
    recipe = recipe_with_image(scope)
    {:ok, view, _html} = live(conn, ~p"/recipes/#{recipe}/edit")

    view |> element("#recipe-image-remove") |> render_click()

    assert Recipes.get_recipe!(scope, recipe.id).image_key == recipe.image_key
    refute_receive {"DELETE", _path}
  end

  test "cancels an uploaded image before saving", %{conn: conn, scope: scope} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    upload(view, "photo.jpg")
    view |> element("#recipe-image-cancel") |> render_click()
    refute has_element?(view, "#recipe-image-preview")

    save(view)

    assert [%{image_key: nil}] = Recipes.list_recipes(scope)
    refute_receive {"PUT", _path}
  end

  test "refuses a file that isn't really an image", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    upload(view, "photo.jpg", "<html>not a photo</html>")

    assert has_element?(view, "#recipe-image-error")
    refute has_element?(view, "#recipe-image-preview")
  end

  test "refuses other file types", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    pick_refused(view, "animation.gif", "GIF89a", "image/gif")

    assert has_element?(view, "#recipe-image-error")
    refute has_element?(view, "#recipe-image-preview")
  end

  test "refuses images over the size limit", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")
    too_large = @jpeg <> :binary.copy(<<0>>, ImageFile.max_bytes())

    pick_refused(view, "huge.jpg", too_large, "image/jpeg")

    assert has_element?(view, "#recipe-image-error")
    refute has_element?(view, "#recipe-image-preview")
  end

  test "saves the recipe and says so when storing the image fails", %{conn: conn, scope: scope} do
    stub_storage(500)
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    upload(view, "photo.jpg")

    assert {:ok, index, _html} = view |> save() |> follow_redirect(conn, ~p"/recipes")

    assert [%{image_key: nil}] = Recipes.list_recipes(scope)
    assert render(index) =~ "the image couldn&#39;t be saved"
  end

  test "shows the upload progress", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    view |> image_input("photo.jpg", @jpeg) |> render_upload("photo.jpg", 50)

    assert has_element?(view, ~s(#recipe-image-progress[aria-valuenow="50"] [style="width: 50%"]))
  end

  test "doesn't save while the image is still uploading", %{conn: conn, scope: scope} do
    {:ok, view, _html} = live(conn, ~p"/recipes/new")

    view |> image_input("photo.jpg", @jpeg) |> render_upload("photo.jpg", 50)
    assert has_element?(view, "#save-recipe[disabled]")

    save(view)

    assert has_element?(view, "#recipe-image-error")
    assert Recipes.list_recipes(scope) == []
  end
end
