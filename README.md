# sequel-listen_job

A Sequel extension that adds `Database#listen_job` — a structured loop over
PostgreSQL `LISTEN`/`NOTIFY`, built on Sequel's native `:loop` and
`:after_listen` hooks.

The block fires once per notification, once per timeout (with nils), and
optionally once at startup. One `LISTEN` stays open across all iterations on a
single backend connection.

## Installation

```ruby
# Gemfile
gem 'sequel-listen_job'
gem 'pg'
```

```sh
bundle install
```

## Usage

Activate on your Sequel database:

```ruby
require 'sequel/extensions/listen_job'
DB.extension :listen_job
```

Listen on one or more channels:

```ruby
DB.listen_job([:orders, :payments], timeout: 10, loop: true, warmup: true) do |channel, pid, payload|
  if channel.nil?
    # warmup tick (at startup) or 10s timeout — useful as a heartbeat
    reconcile_pending
  else
    process(channel, payload)
  end
end
```

## Options

| Keyword    | Default | Meaning                                                                |
|------------|---------|------------------------------------------------------------------------|
| `:timeout` | `5`     | Seconds to wait for a notification before yielding `(nil, nil, nil)`.  |
| `:loop`    | `false` | Keep processing after the first iteration.                             |
| `:warmup`  | `false` | When paired with `loop: true`, invoke the block once with `(nil, nil, nil)` immediately after `LISTEN` is sent, before any waiting. Ignored when `:loop` is false. |

The block receives:

- `channel` — the channel name as a string, or `nil` on timeout/warmup.
- `pid` — backend PID that sent the notification, or `nil`.
- `payload` — the `NOTIFY` payload as a string, or `nil`.

`break` from inside the block exits the loop. Cleanup (`UNLISTEN *` and
draining pending notifications) is handled by Sequel's own `ensure`.

## Example: ping/pong worker

```ruby
require 'sequel'
require 'sequel/extensions/listen_job'

DB = Sequel.connect(ENV.fetch('DATABASE_URL'))
DB.extension :listen_job

stop = false
trap('TERM') { stop = true }
trap('INT')  { stop = true }

DB.listen_job(:ping, timeout: 5, loop: true) do |channel, _pid, payload|
  break if stop
  if channel
    puts "received: #{payload}"
  else
    puts "tick at #{Time.now.utc.iso8601}"
  end
end
```

Trigger from psql:

```sql
NOTIFY ping, 'hi';
```

## How it works

`Database#listen_job` is a thin wrapper around
`Sequel::Postgres::Database#listen`:

- The supplied block is invoked from Sequel's `:loop` callable, which fires
  after every `wait_for_notify` return — both real notifications and
  timeouts. A captured-value flag lets the block see notification args on
  notify and nils on timeout in a single call site.
- `warmup: true` wires to Sequel's `:after_listen` hook, which runs once with
  the live connection right after `LISTEN` is sent and before any waiting.
- One `LISTEN` stays open across iterations on a single backend connection;
  no per-iteration `LISTEN`/`UNLISTEN` churn.

## Requirements

- Ruby ≥ 3.4
- Sequel ≥ 5.0
- A PostgreSQL database (and the `pg` gem in your project)

## Development

```sh
git clone <repo>
cd sequel-listen_job
bundle install
bundle exec rspec
```

The test suite uses `Sequel.mock` and does not require a real PostgreSQL
database.

## License

MIT. See [LICENSE.txt](LICENSE.txt).
