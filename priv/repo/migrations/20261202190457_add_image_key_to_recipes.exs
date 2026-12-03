defmodule Cookbook.Repo.Migrations.AddImageKeyToRecipes do
  use Ecto.Migration

  def change do
    alter table(:recipes) do
      add :image_key, :string
    end
  end
end
