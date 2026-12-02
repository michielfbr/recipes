defmodule Cookbook.Storage.LocalTest do
  # Changes the application env, so not async.
  use ExUnit.Case, async: false

  alias Cookbook.Storage.Local

  @moduletag :tmp_dir

  setup %{tmp_dir: tmp_dir} do
    previous = Application.get_env(:cookbook, Local)
    Application.put_env(:cookbook, Local, dir: tmp_dir)

    on_exit(fn ->
      if previous,
        do: Application.put_env(:cookbook, Local, previous),
        else: Application.delete_env(:cookbook, Local)
    end)
  end

  test "put/3 writes the file, creating directories", %{tmp_dir: tmp_dir} do
    assert Local.put("recipes/1/photo.jpg", "jpeg bytes", "image/jpeg") == :ok

    assert File.read!(Path.join(tmp_dir, "recipes/1/photo.jpg")) == "jpeg bytes"
  end

  test "delete/1 removes the file, and is fine when it is already gone", %{tmp_dir: tmp_dir} do
    :ok = Local.put("recipes/1/photo.jpg", "jpeg bytes", "image/jpeg")

    assert Local.delete("recipes/1/photo.jpg") == :ok
    refute File.exists?(Path.join(tmp_dir, "recipes/1/photo.jpg"))
    assert Local.delete("recipes/1/photo.jpg") == :ok
  end

  test "url/1 is the path the endpoint serves the file at" do
    assert Local.url("recipes/1/photo.jpg") == "/uploads/recipes/1/photo.jpg"
  end

  test "origin/0 is nil, as the files are served by this app" do
    assert Local.origin() == nil
  end

  test "refuses keys that point outside the directory" do
    assert_raise ArgumentError, fn -> Local.put("../secrets", "x", "text/plain") end
    assert_raise ArgumentError, fn -> Local.delete("/etc/passwd") end
  end
end
