CREATE TABLE IF NOT EXISTS users (
  id text PRIMARY KEY,                       -- "<platform>:<platform user id>", never a display name
  platform text NOT NULL, platform_user_id text NOT NULL,
  username text NOT NULL, nickname text NOT NULL, avatar_url text,
  created_at timestamptz NOT NULL DEFAULT now(), last_seen_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (platform, platform_user_id)
);
CREATE TABLE IF NOT EXISTS players (
  id serial PRIMARY KEY, user_id text NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  mode text NOT NULL CHECK (mode IN ('demo','live')), exp integer NOT NULL DEFAULT 0 CHECK (exp >= 0),
  level integer NOT NULL DEFAULT 1, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS characters (
  player_id integer PRIMARY KEY REFERENCES players(id) ON DELETE CASCADE,
  skin text NOT NULL DEFAULT 'classic', victory text NOT NULL DEFAULT 'victory_flex', vfx text NOT NULL DEFAULT 'fx_neon'
);
CREATE TABLE IF NOT EXISTS player_stats (
  player_id integer PRIMARY KEY REFERENCES players(id) ON DELETE CASCADE,
  wins integer NOT NULL DEFAULT 0, losses integer NOT NULL DEFAULT 0, battles integer NOT NULL DEFAULT 0,
  current_streak integer NOT NULL DEFAULT 0, longest_streak integer NOT NULL DEFAULT 0, joins integer NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS weapons (id text PRIMARY KEY, name text NOT NULL, code text NOT NULL, rarity text NOT NULL, unlock jsonb NOT NULL);
CREATE TABLE IF NOT EXISTS armor (id text PRIMARY KEY, name text NOT NULL, code text NOT NULL, slot text NOT NULL, rarity text NOT NULL, unlock jsonb NOT NULL);
CREATE TABLE IF NOT EXISTS skills (id text PRIMARY KEY, name text NOT NULL, trigger_text text NOT NULL, impact_ms integer NOT NULL);
CREATE TABLE IF NOT EXISTS maps (id text PRIMARY KEY, name text NOT NULL, image text NOT NULL);
CREATE TABLE IF NOT EXISTS inventory (
  player_id integer NOT NULL REFERENCES players(id) ON DELETE CASCADE, item_id text NOT NULL,
  unlocked_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (player_id, item_id)
);
CREATE TABLE IF NOT EXISTS equipment (
  player_id integer NOT NULL REFERENCES players(id) ON DELETE CASCADE, slot text NOT NULL, item_id text NOT NULL, PRIMARY KEY (player_id, slot)
);
CREATE TABLE IF NOT EXISTS live_sessions (
  id serial PRIMARY KEY, mode text NOT NULL, adapter text, streamer text, started_at timestamptz NOT NULL DEFAULT now(), ended_at timestamptz
);
CREATE TABLE IF NOT EXISTS matches (
  id serial PRIMARY KEY, live_session_id integer REFERENCES live_sessions(id) ON DELETE SET NULL, mode text NOT NULL, map_id text NOT NULL REFERENCES maps(id),
  player_a integer NOT NULL REFERENCES players(id), player_b integer NOT NULL REFERENCES players(id), winner_id integer REFERENCES players(id),
  reason text, hp_a integer, hp_b integer, duration_ms integer, seed bigint NOT NULL,
  started_at timestamptz NOT NULL DEFAULT now(), ended_at timestamptz
);
CREATE INDEX IF NOT EXISTS matches_a ON matches(player_a, id DESC);
CREATE INDEX IF NOT EXISTS matches_b ON matches(player_b, id DESC);
CREATE TABLE IF NOT EXISTS champions (
  id serial PRIMARY KEY, player_id integer NOT NULL REFERENCES players(id), mode text NOT NULL,
  streak integer NOT NULL DEFAULT 0, crowned_at timestamptz NOT NULL DEFAULT now(), dethroned_at timestamptz
);
CREATE TABLE IF NOT EXISTS win_streaks (
  id serial PRIMARY KEY, player_id integer NOT NULL REFERENCES players(id), mode text NOT NULL, length integer NOT NULL, ended_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS queue_entries (
  id serial PRIMARY KEY, player_id integer NOT NULL REFERENCES players(id), mode text NOT NULL,
  status text NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting','fighting','done','left','skipped','removed','cleared')),
  sort double precision NOT NULL, joined_at timestamptz NOT NULL DEFAULT now(), closed_at timestamptz
);
-- The database itself refuses a duplicate JOIN.
CREATE UNIQUE INDEX IF NOT EXISTS queue_one_open ON queue_entries(player_id) WHERE status IN ('waiting','fighting');
CREATE TABLE IF NOT EXISTS gift_effects (ability text PRIMARY KEY, config jsonb NOT NULL);
CREATE TABLE IF NOT EXISTS gift_mappings (
  id serial PRIMARY KEY, min_coins integer NOT NULL CHECK (min_coins >= 1), max_coins integer NOT NULL, ability text NOT NULL REFERENCES gift_effects(ability),
  enabled boolean NOT NULL DEFAULT true, CHECK (max_coins >= min_coins)
);
CREATE TABLE IF NOT EXISTS gift_events (
  event_id text PRIMARY KEY, user_id text NOT NULL REFERENCES users(id), mode text NOT NULL, simulated boolean NOT NULL,
  gift_id text NOT NULL, gift_name text NOT NULL, coin_value integer NOT NULL CHECK (coin_value >= 0), quantity integer NOT NULL CHECK (quantity >= 1),
  combo integer NOT NULL, target_player integer REFERENCES players(id), match_id integer REFERENCES matches(id), ability text, outcome text NOT NULL,
  sent_at timestamptz NOT NULL, received_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS gift_events_target ON gift_events(target_player);
CREATE TABLE IF NOT EXISTS supporters (
  user_id text NOT NULL REFERENCES users(id) ON DELETE CASCADE, mode text NOT NULL, total_coins bigint NOT NULL DEFAULT 0, gifts integer NOT NULL DEFAULT 0, PRIMARY KEY (user_id, mode)
);
CREATE TABLE IF NOT EXISTS admin_users (id serial PRIMARY KEY, username text NOT NULL UNIQUE, password_hash text NOT NULL, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE IF NOT EXISTS event_logs (
  id bigserial PRIMARY KEY, kind text NOT NULL, level text NOT NULL DEFAULT 'info', actor text, message text NOT NULL, data jsonb, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS event_logs_kind ON event_logs(kind, id DESC);
CREATE TABLE IF NOT EXISTS app_settings (key text PRIMARY KEY, value jsonb NOT NULL);
