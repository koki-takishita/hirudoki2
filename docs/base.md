# ベース

- 状態：土台まで作成済み（2026/12/19）

土台（`build-base` の S）で作った所だけを書いてある。「A で書く」の節は、`docs/features/questions.md` の「機能の分け方」「先に答えるもの」の答えがそろってから書く。

## 1. Rails アプリ
- アプリ名（英小文字とアンダースコア）：`hirudoki`
- 画像のアップロード（Active Storage）を使うか：使う（`docs/schema.md` の弁当の画像）
- Ruby 3.3.14、Rails 8.1.4.1
- ほかは `docs/patterns.md` の I-1〜I-9 のとおり（ここに書き写さない）
- I-2 と違う所：`compose.yaml` の `name` は `hirudoki2`（アプリ名の `hirudoki` だと、前の作業のコンテナ・ボリュームを使い回してしまうため）。DB 名は `hirudoki_development`・`hirudoki_test` のまま
- I-6 に足した所：`db/migrate/*` を `Metrics/MethodLength`・`Metrics/AbcSize` から、`config/environments/*` を `Metrics/BlockLength` から外した（理由は `.rubocop.yml` のコメント）

## 2. Gemfile
`docs/patterns.md` の I-5 のとおり。足すものがあるときだけ、下の表に書く（無ければ「なし」）。

なし

## 3. migration
`docs/schema.md` のとおり（ここに書き写さない）。作る順（外部キーの向き）：

1. `users`
2. `admins`
3. `bentos`
4. `delivery_areas`
5. `daily_menus`（`bentos`）
6. `subscriptions`（`users`、`delivery_areas`）
7. `orders`（`users`、`daily_menus`、`delivery_areas`、`subscriptions`）
8. `reviews`（`orders`）
9. Active Storage のテーブル（`bin/rails active_storage:install`）

## 4. モデルの関連
A で書く

## 5. routes
A で書く

## 6. 役割とログインの確認
A で書く

## 7. レイアウト
A で書く

## 8. 共通 partial・CSS の部品
A で書く

## 9. locale
A で書く

## 10. テストの土台
`spec/rails_helper.rb`（`spec/support/**/*.rb` の読み込み、FactoryBot、TimeHelpers）、`spec/support/system.rb`（I-7）。ファクトリは B で作る。

## 11. worktree の DB
`docs/patterns.md` の I-3 のとおり。

## 12. 進める順番
A で書く

## 13. ベースで作ったファイル
機能のブランチは、ここにあるファイルを触らない。触る必要が出たら止まる。

- `.dockerignore`
- `.gitattributes`
- `.github/dependabot.yml`
- `.github/workflows/ci.yml`
- `.gitignore`
- `.rspec`
- `.rubocop.yml`
- `.ruby-version`
- `Dockerfile`
- `Gemfile`
- `Gemfile.lock`
- `README.md`
- `Rakefile`
- `app/assets/images/.keep`
- `app/assets/stylesheets/application.css`
- `app/controllers/application_controller.rb`
- `app/controllers/concerns/.keep`
- `app/helpers/application_helper.rb`
- `app/javascript/application.js`
- `app/javascript/controllers/application.js`
- `app/javascript/controllers/hello_controller.js`
- `app/javascript/controllers/index.js`
- `app/jobs/application_job.rb`
- `app/mailers/application_mailer.rb`
- `app/models/application_record.rb`
- `app/models/concerns/.keep`
- `app/views/layouts/application.html.erb`
- `app/views/layouts/mailer.html.erb`
- `app/views/layouts/mailer.text.erb`
- `app/views/pwa/manifest.json.erb`
- `app/views/pwa/service-worker.js`
- `bin/brakeman`
- `bin/bundler-audit`
- `bin/ci`
- `bin/dev`
- `bin/docker-entrypoint`
- `bin/importmap`
- `bin/rails`
- `bin/rake`
- `bin/rubocop`
- `bin/setup`
- `bin/thrust`
- `compose.yaml`
- `config.ru`
- `config/application.rb`
- `config/boot.rb`
- `config/bundler-audit.yml`
- `config/cable.yml`
- `config/ci.rb`
- `config/credentials.yml.enc`
- `config/database.yml`
- `config/environment.rb`
- `config/environments/development.rb`
- `config/environments/production.rb`
- `config/environments/test.rb`
- `config/importmap.rb`
- `config/initializers/assets.rb`
- `config/initializers/content_security_policy.rb`
- `config/initializers/filter_parameter_logging.rb`
- `config/initializers/inflections.rb`
- `config/locales/en.yml`
- `config/puma.rb`
- `config/routes.rb`
- `config/storage.yml`
- `db/migrate/20261219003001_create_users.rb`
- `db/migrate/20261219003002_create_admins.rb`
- `db/migrate/20261219003003_create_bentos.rb`
- `db/migrate/20261219003004_create_delivery_areas.rb`
- `db/migrate/20261219003005_create_daily_menus.rb`
- `db/migrate/20261219003006_create_subscriptions.rb`
- `db/migrate/20261219003007_create_orders.rb`
- `db/migrate/20261219003008_create_reviews.rb`
- `db/migrate/20261219003009_create_active_storage_tables.active_storage.rb`
- `db/schema.rb`
- `db/seeds.rb`
- `"docs/\346\212\200\350\241\223\350\251\246\351\250\223 \350\252\262\351\241\214\343\201\250\343\203\254\343\202\256\343\203\245\343\203\254\343\203\274\343\202\267\343\203\247\343\203\263.pdf"`
- `lib/tasks/.keep`
- `log/.keep`
- `public/400.html`
- `public/404.html`
- `public/406-unsupported-browser.html`
- `public/422.html`
- `public/500.html`
- `public/icon.png`
- `public/icon.svg`
- `public/robots.txt`
- `render.yaml`
- `script/.keep`
- `spec/rails_helper.rb`
- `spec/spec_helper.rb`
- `spec/support/system.rb`
- `storage/.keep`
- `tmp/.keep`
- `tmp/pids/.keep`
- `tmp/storage/.keep`
- `vendor/.keep`
- `vendor/javascript/.keep`
