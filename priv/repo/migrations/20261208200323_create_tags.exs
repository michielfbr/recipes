defmodule Cookbook.Repo.Migrations.CreateTags do
  use Ecto.Migration

  def change do
    create table(:tags) do
      add :name, :string, null: false
      add :color, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:tags, ["lower(name)"], name: :tags_name_index)
  end
end
