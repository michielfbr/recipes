# Cookbook

A tool to save, edit and browse through the recipes you collect.

This is a rebuild of the React/Express JS project I built years ago.

To start your Phoenix server:

- Start the database with `docker compose up -d`
- Run `mix setup` to install and setup dependencies
- Load the secrets from 1Password with `source secrets`
- Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

## Environment variables

| Variable                                     | Required             | Description                                                                                                                    |
| -------------------------------------------- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `OPENROUTER_API_KEY`                         | Yes, except in tests | [OpenRouter](https://openrouter.ai/settings/keys) API key, used to import recipes from text. The app doesn't start without it. |
| `RECIPE_IMPORT_MODEL`                        | No                   | OpenRouter model used for importing recipes. Defaults to `anthropic/claude-haiku-5.5`.                                         |
| `BUCKET_NAME`                                | Yes, in production   | Bucket for recipe images. Without it, development stores images in `tmp/uploads` instead.                                      |
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | With `BUCKET_NAME`   | Keys for the bucket.                                                                                                           |
| `AWS_ENDPOINT_URL_S3`                        | No                   | S3 endpoint of the bucket. Defaults to `https://fly.storage.tigris.dev`.                                                       |
| `AWS_REGION`                                 | No                   | Defaults to `auto`.                                                                                                            |

In production, `DATABASE_URL`, `SECRET_KEY_BASE` and `PHX_HOST` are needed as well. `PHX_HOST` is set in `fly.toml`. `DATABASE_URL` is set on the app by attaching the Managed Postgres cluster:

```sh
fly mpg attach <cluster-id> --app recipes-michiel
```

`SECRET_KEY_BASE` is a 1Password reference in `.env` (vault `recipes_${OP_ENV}`), synced to Fly with `OP_ENV=production` by the CD workflow on every deploy.

## Recipe images

Recipe images are stored in a private [Tigris](https://fly.io/docs/tigris/) bucket on Fly and shown with signed URLs. The bucket was created with:

```sh
fly storage create --name recipes-michiel-images --app recipes-michiel
```

This sets `BUCKET_NAME` and the `AWS_*` variables as secrets on the app directly, not through `.env`: the secret key is shown only once, so it's also kept in 1Password. The CD workflow's secrets sync only adds and updates secrets, so it leaves these alone.

To try the app against a real bucket in development, set `BUCKET_NAME` and the `AWS_*` variables of a separate bucket before starting the server.

## Deployment

To deploy the current `main`, run `make release` (or `bin/release`). It creates a GitHub release with a tag named after today's date, such as `v2026.12.03` (`v2026.12.03.2` for a second release that day), with notes generated from the merged PRs. Pushing the tag starts the CD workflow, which runs CI on the tagged commit and deploys it to Fly when the tests pass. Only commits on `main` are deployed.

To roll back, or redeploy without running CI, start the CD workflow from the Actions tab ("Run workflow") with the tag to deploy.

To deploy from your own machine, use `bin/fly-deploy` (not `fly deploy`): it builds the image with the Elixir/Erlang versions from `mise.toml`, the single place where these versions are set.

Ready to run in production? Please [check our deployment guides](https://hexdocs.pm/phoenix/deployment.html).

## Iex

To run an iex session on the deployed application:

```
fly ssh issue --agent
fly ssh console --pty -C "/app/bin/recipes remote"
```

## Learn more

- Official website: https://www.phoenixframework.org/
- Guides: https://hexdocs.pm/phoenix/overview.html
- Docs: https://hexdocs.pm/phoenix
- Forum: https://elixirforum.com/c/phoenix-forum
- Source: https://github.com/phoenixframework/phoenix
