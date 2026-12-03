import Config

# Only in tests, remove the complexity from the password hashing algorithm
config :bcrypt_elixir, :log_rounds, 1

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :cookbook, Cookbook.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "cookbook_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :cookbook, CookbookWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "JkA2S/xu4nuoIyaCVRhdGQOlW4PNhurYh4WuAaT0LMMN8hKx4X1lomFMUQ75b5uY",
  server: false

# In test we don't send emails
config :cookbook, Cookbook.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Stub OpenRouter HTTP calls with Req.Test
config :cookbook, Cookbook.AI.OpenRouter,
  api_key: "test-key",
  model: "test/model",
  plug: {Req.Test, Cookbook.AI.OpenRouter}

# Stub recipe page fetches with Req.Test and resolve hosts without DNS
config :cookbook, Cookbook.Recipes.Import.Fetcher,
  plug: {Req.Test, Cookbook.Recipes.Import.Fetcher},
  resolver: Cookbook.Recipes.Import.TestResolver

# Stub the storage bucket with Req.Test
config :cookbook, Cookbook.Storage, adapter: Cookbook.Storage.S3

config :cookbook, Cookbook.Storage.S3,
  bucket: "test-bucket",
  endpoint: "https://storage.test",
  region: "auto",
  access_key_id: "test-access-key",
  secret_access_key: "test-secret-key",
  plug: {Req.Test, Cookbook.Storage.S3}

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true
