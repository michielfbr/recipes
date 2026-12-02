defmodule Cookbook.Recipes.ImageFileTest do
  use ExUnit.Case, async: true

  alias Cookbook.Recipes.ImageFile

  doctest ImageFile, import: true

  @jpeg <<0xFF, 0xD8, 0xFF, 0xE0, 0, 16, "JFIF", 0>>
  @png <<0x89, "PNG", 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13, "IHDR">>
  @webp <<"RIFF", 36::32-little, "WEBPVP8 ">>

  describe "check/1" do
    test "recognises JPEG, PNG and WebP by their contents" do
      assert ImageFile.check(@jpeg) == {:ok, "image/jpeg"}
      assert ImageFile.check(@png) == {:ok, "image/png"}
      assert ImageFile.check(@webp) == {:ok, "image/webp"}
    end

    test "refuses other files, even when they look a bit like an image" do
      gif = "GIF89a" <> <<1, 0, 1, 0>>
      svg = ~s(<svg xmlns="http://www.w3.org/2000/svg"></svg>)
      riff_audio = <<"RIFF", 36::32-little, "WAVEfmt ">>

      for data <- [gif, svg, riff_audio, "", <<0xFF, 0xD8>>, "%PDF-1.7"] do
        assert ImageFile.check(data) == {:error, :unsupported}, inspect(data)
      end
    end

    test "accepts images up to the maximum size" do
      padding = ImageFile.max_bytes() - byte_size(@jpeg)

      assert ImageFile.check(@jpeg <> :binary.copy(<<0>>, padding)) == {:ok, "image/jpeg"}

      assert ImageFile.check(@jpeg <> :binary.copy(<<0>>, padding + 1)) ==
               {:error, :too_large}
    end
  end
end
