# 管理者ログイン（admin_login）

- 仕様書の節：1-0、4（管理者）、5
- 状態：実装済み（2026/12/19）
- この機能を作るか：作る
- ログアウト（`destroy`）：作る。文言は「ログアウト」。画面の左下に置く（PC はサイドバー、SP はハンバーガーメニュー）。ログアウト後は管理者のログイン画面へ、flash は「ログアウトしました」
- 管理者の画面のトップに出す画面：製造・配達リスト

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/session/new` | `Admin::SessionsController#new` | 不要 | B-1、B-13 |
| `POST /admin/session` | `Admin::SessionsController#create` | 不要 | B-1、B-13 |
| `DELETE /admin/session` | `Admin::SessionsController#destroy` | 管理者 | B-1、B-13 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  resource :session, only: %i[new create destroy]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/sessions_controller.rb` | new | ログインのフォームを出す | B-13、B-8 |
| `app/controllers/admin/sessions_controller.rb` | create | `Admin.authenticate_by` で確かめる。成功：`reset_session` して `session[:admin_id]` に入れ、製造・配達リスト（`/admin`）へ、flash は「ログインしました」。失敗：`flash.now[:alert]` に「メールアドレスまたはパスワードが違います」（メールアドレスとパスワードのどちらが違っても同じ文言）、new を 422 で描く | B-13、B-9 |
| `app/controllers/admin/sessions_controller.rb` | destroy | `reset_session`。管理者のログイン画面へ、flash は「ログアウトしました」 | B-13 |

受け取るパラメータ（`params.expect` に書くもの）：`params[:email]`・`params[:password]`（B-13）

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `Admin`（`admins`） | `docs/schema.md` の「管理者」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `Admin` | `name` | 必須 | 既定 | V-1 |
| `Admin` | `email` | 必須。一意。前後の空白を除き小文字にする | 既定 | V-1、V-4、B-13 |
| `Admin` | `password` | `has_secure_password` | 既定 | B-13 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| なし | なし |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| なし | なし | なし | なし | なし |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/admin/sessions/new.html.erb` | ページのタイトルは「管理者ログイン」。画面の中央に白いカード（`.admin-login`）を置き、その中に上から、見出し（`h1`）「ひるどき 管理」（「管理」は小さい灰色の文字）、メールアドレス、パスワード、ログインボタン「ログイン」。フォームは利用者ログインと同じ書き方（Q34）で、送り先は `admin_session_path`。フォームの下の導線は置かない。サイドバーは出さない | ログイン失敗：flash の alert（FL-4） | ラベルは欄の上、欄は幅 100%（U-6） | B-13、F-3、U-2、U-6、LY-5、LY-6 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_flash`（FL-4）、`application/_password_field`（目のマークで表示を切り替えるパスワード欄。U-15）、`.field`（U-6）、`.button`（U-2）、`.admin-login`（ログイン画面のカード。ベース）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/admin/sessions_spec.rb` | 正常 | 管理者のメールアドレスとパスワードでログインすると、製造・配達リスト（`/admin`）に移り、「ログインしました」が出ること |
| system | `spec/system/admin/sessions_spec.rb` | 正常 | ログインしてからメニューの「ログアウト」を押すと、管理者のログイン画面に移り、「ログアウトしました」が出ること |
| system | `spec/system/admin/sessions_spec.rb` | 異常値 | パスワードが違うと、ログインできず、「メールアドレスまたはパスワードが違います」が出ること |
| system | `spec/system/admin/sessions_spec.rb` | 権限 | 利用者のメールアドレスとパスワードでは、管理者としてログインできず、「メールアドレスまたはパスワードが違います」が出ること |
| system | `spec/system/admin/sessions_spec.rb` | 権限 | ログインせずに管理者の画面（製造・配達リスト `/admin`）を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |
| system | `spec/system/admin/sessions_spec.rb` | 権限 | 利用者としてログインしていても、管理者の画面（製造・配達リスト `/admin`）を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/sessions_controller.rb` | 新規 |
| `app/views/admin/sessions/new.html.erb` | 新規 |
| `app/models/admin.rb` | 変更 |
| `spec/system/admin/sessions_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| なし | なし |
