defmodule CookbookWeb.SettingsMenuTest do
  use CookbookWeb.ConnCase

  test "links to tags and account settings for a logged in user", %{conn: conn} do
    %{conn: conn} = register_and_log_in_user(%{conn: conn})

    document = conn |> get(~p"/recipes") |> html_response(200) |> LazyHTML.from_document()

    for selector <- [
          "#settings-menu-button[popovertarget=settings-menu]",
          ~s|#settings-menu[popover] a#settings-menu-tags[href="/tags"]|,
          ~s|#settings-menu[popover] a#settings-menu-account[href="/users/settings"]|
        ] do
      assert document |> LazyHTML.query(selector) |> Enum.count() == 1, selector
    end
  end

  test "is not shown when logged out", %{conn: conn} do
    document = conn |> get(~p"/users/log-in") |> html_response(200) |> LazyHTML.from_document()

    assert document |> LazyHTML.query("#settings-menu") |> Enum.empty?()
  end
end
