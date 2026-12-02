import Config

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/cookbook start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.

if config_env() in [:dev, :test] and System.get_env("ENV_SECRETS_LOADED") != "true" do
  reraise("Secrets not loaded.\nRun `source secrets` first.", [])
end

if System.get_env("PHX_SERVER") do
  config :cookbook, CookbookWeb.Endpoint, server: true
end

config :cookbook, CookbookWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

# Tests configure a fake key and stub HTTP in config/test.exs.
if config_env() != :test do
  config :cookbook, Cookbook.AI.OpenRouter,
    api_key:
      System.get_env("OPENROUTER_API_KEY") ||
        raise("""
        environment variable OPENROUTER_API_KEY is missing.
        Create a key at https://openrouter.ai/settings/keys
        """),
    model: System.get_env("RECIPE_IMPORT_MODEL", "anthropic/claude-haiku-5.5")
end

# The storage bucket. `fly storage create` sets these variables on the app.
# Without BUCKET_NAME, development stores files on disk (see config/dev.exs).
# Tests stub the bucket in config/test.exs.
case {config_env(), System.get_env("BUCKET_NAME")} do
  {:test, _bucket} ->
    :ok

  {:prod, nil} ->
    raise """
    environment variable BUCKET_NAME is missing.
    Create a bucket with `fly storage create`, which sets it and the AWS_* variables.
    """

  {:dev, nil} ->
    :ok

  {_env, bucket} ->
    config :cookbook, Cookbook.Storage, adapter: Cookbook.Storage.S3

    config :cookbook, Cookbook.Storage.S3,
      bucket: bucket,
      endpoint: System.get_env("AWS_ENDPOINT_URL_S3", "https://fly.storage.tigris.dev"),
      region: System.get_env("AWS_REGION", "auto"),
      access_key_id:
        System.get_env("AWS_ACCESS_KEY_ID") ||
          raise("environment variable AWS_ACCESS_KEY_ID is missing."),
      secret_access_key:
        System.get_env("AWS_SECRET_ACCESS_KEY") ||
          raise("environment variable AWS_SECRET_ACCESS_KEY is missing.")
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  # TLS with certificate and hostname verification. Set DATABASE_SSL=false
  # only when the database is reached over a private network without TLS.
  database_ssl = System.get_env("DATABASE_SSL", "true") not in ~w(false 0)

  # See https://docs.fly.io/postgres/client-configuration/ for Fly Managed Postgres.
  config :cookbook, Cookbook.Repo,
    ssl: database_ssl,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    # On Fly plans above Developer, DATABASE_URL goes through PgBouncer, which doesn't
    # support named prepared statements in transaction pooling mode.
    prepare: :unnamed,
    # Recycle connections (with jitter) before Fly's proxy closes them after 10 minutes.
    max_lifetime: 540_000..600_000,
    # For machines with several cores, consider starting multiple pools of `pool_size`
    # pool_count: 4,
    socket_options: maybe_ipv6

  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :cookbook, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :cookbook, CookbookWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # Enable IPv6 and bind on all interfaces.
      # Set it to  {0, 0, 0, 0, 0, 0, 0, 1} for local network only access.
      # See the documentation on https://hexdocs.pm/bandit/Bandit.html#t:options/0
      # for details about using IPv6 vs IPv4 and loopback vs public addresses.
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :cookbook, CookbookWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://hexdocs.pm/plug/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :cookbook, CookbookWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.

  # ## Configuring the mailer
  #
  # In production you need to configure the mailer to use a different adapter.
  # Here is an example configuration for Mailgun:
  #
  #     config :cookbook, Cookbook.Mailer,
  #       adapter: Swoosh.Adapters.Mailgun,
  #       api_key: System.get_env("MAILGUN_API_KEY"),
  #       domain: System.get_env("MAILGUN_DOMAIN")
  #
  # Most non-SMTP adapters require an API client. Swoosh supports Req, Hackney,
  # and Finch out-of-the-box. This configuration is typically done at
  # compile-time in your config/prod.exs:
  #
  #     config :swoosh, :api_client, Swoosh.ApiClient.Req
  #
  # See https://hexdocs.pm/swoosh/Swoosh.html#module-installation for details.
end
