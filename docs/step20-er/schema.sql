-- サバゲー戦績記録アプリ ER図用（PostgreSQL）
-- DrawSQL の「Import」に、このファイルの中身をそのまま貼り付けて使う

-- 利用者（管理者も同じテーブル。is_admin が true の人だけ管理画面に入れる）
-- ゲストログインは、共用のゲスト用ユーザーを1人用意して使う（カラムは増やさない）
CREATE TABLE users (
    id BIGSERIAL PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    is_admin BOOLEAN NOT NULL DEFAULT FALSE,
    remember_token VARCHAR(100),
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);

-- サバゲーフィールド（削除せず、is_published で公開／非公開を切り替える）
-- has_parking / has_shuttle の NULL は「不明」
CREATE TABLE fields (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    prefecture VARCHAR(10) NOT NULL,
    address VARCHAR(255) NOT NULL,
    latitude DECIMAL(9, 6) NOT NULL,
    longitude DECIMAL(9, 6) NOT NULL,
    official_url TEXT,
    business_hours TEXT,
    indoor_outdoor VARCHAR(10) NOT NULL CHECK (indoor_outdoor IN ('indoor', 'outdoor', 'both')),
    has_parking BOOLEAN,
    has_shuttle BOOLEAN,
    is_published BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);

-- フィールド情報の取得元（AIで集めたデータの出どころの記録。fields と1対1。取得元を入力しないフィールドには行を作らない）
CREATE TABLE field_sources (
    id BIGSERIAL PRIMARY KEY,
    field_id BIGINT NOT NULL UNIQUE REFERENCES fields (id),
    source_url TEXT NOT NULL,
    fetched_on DATE NOT NULL,
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);

-- 1日ぶんの記録（同じ人・同じ日・同じフィールドの行は1つだけ）
CREATE TABLE battle_days (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users (id),
    field_id BIGINT NOT NULL REFERENCES fields (id),
    played_on DATE NOT NULL,
    comment TEXT,
    created_at TIMESTAMP,
    updated_at TIMESTAMP,
    UNIQUE (user_id, played_on, field_id)
);
CREATE INDEX battle_days_field_id_index ON battle_days (field_id);

-- 1ゲームの記録（キル数・デス数は0以上。勝敗は win / lose / draw / unknown の4択）
CREATE TABLE games (
    id BIGSERIAL PRIMARY KEY,
    battle_day_id BIGINT NOT NULL REFERENCES battle_days (id) ON DELETE CASCADE,
    first_half_kills INTEGER NOT NULL DEFAULT 0 CHECK (first_half_kills >= 0),
    first_half_deaths INTEGER NOT NULL DEFAULT 0 CHECK (first_half_deaths >= 0),
    first_half_result VARCHAR(10) NOT NULL DEFAULT 'unknown' CHECK (first_half_result IN ('win', 'lose', 'draw', 'unknown')),
    second_half_kills INTEGER NOT NULL DEFAULT 0 CHECK (second_half_kills >= 0),
    second_half_deaths INTEGER NOT NULL DEFAULT 0 CHECK (second_half_deaths >= 0),
    second_half_result VARCHAR(10) NOT NULL DEFAULT 'unknown' CHECK (second_half_result IN ('win', 'lose', 'draw', 'unknown')),
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);
CREATE INDEX games_battle_day_id_index ON games (battle_day_id);

-- お問い合わせ（送信日時は created_at）
CREATE TABLE inquiries (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL REFERENCES users (id),
    category VARCHAR(20) NOT NULL CHECK (category IN ('bug', 'request', 'other')),
    body TEXT NOT NULL,
    user_agent TEXT,
    status VARCHAR(20) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_progress', 'done')),
    admin_memo TEXT,
    created_at TIMESTAMP,
    updated_at TIMESTAMP
);
