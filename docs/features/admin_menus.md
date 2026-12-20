# 管理：日別献立の管理（admin_menus）

- 仕様書の節：2-3、3-2、3-7、3-8、4（日別献立）
- 状態：下書き
- 未登録日を検知する画面・一括登録の仕組み：作らない

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/daily_menus` | `Admin::DailyMenusController#index` | 管理者 | B-1 |
| `GET /admin/daily_menus/new` | `Admin::DailyMenusController#new` | 管理者 | B-1 |
| `POST /admin/daily_menus` | `Admin::DailyMenusController#create` | 管理者 | B-1 |
| `GET /admin/daily_menus/:id/edit` | `Admin::DailyMenusController#edit` | 管理者 | B-1 |
| `PATCH /admin/daily_menus/:id` | `Admin::DailyMenusController#update` | 管理者 | B-1 |
| `DELETE /admin/daily_menus/:id` | `Admin::DailyMenusController#destroy` | 管理者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  resources :daily_menus, only: %i[index new create edit update destroy]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/daily_menus_controller.rb` | index | 登録済みの `DailyMenu` を出す。並び順・絞り込みは ？Q70。ページ送りは 20件（L-4） | L-1、L-6 |
| `app/controllers/admin/daily_menus_controller.rb` | new | 空の `DailyMenu` を作り、フォームを出す | F-1 |
| `app/controllers/admin/daily_menus_controller.rb` | create | 保存する。成功：一覧へ、flash は ？Q68。失敗：new を 422 で描く | F-2、FL-1、FL-2 |
| `app/controllers/admin/daily_menus_controller.rb` | edit | `DailyMenu.find` | F-1、B-4 |
| `app/controllers/admin/daily_menus_controller.rb` | update | 更新する。成功：一覧へ、flash は ？Q68。失敗：edit を 422 で描く。変えられる項目は ？Q72 | F-2、FL-1、FL-2 |
| `app/controllers/admin/daily_menus_controller.rb` | destroy | 削除する。成功：一覧へ、flash は ？Q68。注文が1件でもあって削除できないとき：一覧へ、alert はモデルのエラー（文言は ？Q68） | F-6、FL-1、FL-3 |

受け取るパラメータ（`params.expect` に書くもの）：`daily_menu: %i[served_on bento_id capacity]`。編集で受け取る項目は ？Q72

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `DailyMenu`（`daily_menus`） | `docs/schema.md` の「日別献立」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `DailyMenu` | `served_on` | 必須。日付。登録できる範囲（過去の日付など）は ？Q69 | 既定 | V-1 |
| `DailyMenu` | `bento` | 必須。同じ提供日で一意。非販売の弁当を登録できるかは ？Q73 | 既定 | V-1 |
| `DailyMenu` | `bento`（弁当タイプ） | 同じ提供日に、同じ弁当タイプの献立は1件まで。アプリケーション側の検証で表す（`docs/schema.md` の S1）。検証のメソッド名は ？Q71 | ？Q68（同じ弁当タイプが登録済みのときの文言） | ？Q71（U-8 と同じ `validate :〜` の形） |
| `DailyMenu` | `capacity` | 必須。整数。0以上、上限 ？Q69 | 既定 | V-1、V-2 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `DailyMenu` | `belongs_to :bento` |
| `DailyMenu` | `has_many :orders, dependent: :restrict_with_error`（注文が1件でもある献立は削除できない。キャンセル済みの注文も数える） |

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
| `app/views/admin/daily_menus/index.html.erb` | 見出し ？Q68、登録画面へのリンク ？Q68、絞り込み（置くかは ？Q70）、献立の一覧（出す項目は ？Q70。編集へのリンクにする要素は ？Q70）、削除ボタン ？Q68（確認の文言 ？Q68） | 0件：？Q68 | ？Q70（U-3 か U-4 か決まらない） | L-5、F-5、U-2、U-13、B-7、LY-5、LY-6、？Q70 |
| `app/views/admin/daily_menus/new.html.erb` | 見出し ？Q68、フォーム | なし | なし | LY-5 |
| `app/views/admin/daily_menus/edit.html.erb` | 見出し ？Q68、フォーム | なし | なし | LY-5 |
| `app/views/admin/daily_menus/_form.html.erb` | 提供日、弁当（選択肢に非販売の弁当を出すかは ？Q73）、提供数上限、送信ボタン ？Q68 | エラーは各項目の下。文言は 既定・？Q68 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5 |

\1
デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-menus.dc.html`、`docs/design/admin-menu-form.dc.html`、`docs/design/admin-m-menus.dc.html`、`docs/design/admin-m-menu-form.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/daily_menu_spec.rb` | 異常値 | 同じ提供日に、別の弁当タイプの献立は保存でき、同じ弁当タイプの別の弁当の献立は保存できないこと |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 別の提供日なら、同じ弁当タイプの献立を保存できること |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 登録済みの献立を、弁当を変えずに更新できること（自分自身と重複と判定しない） |
| system | `spec/system/admin/daily_menus_spec.rb` | 正常 | 提供日・弁当・提供数上限を入れて登録すると、一覧に入力した値が出て、？Q68（登録成功の文言）が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 正常 | 提供数上限を編集すると、一覧に変更後の値が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 正常 | 注文が無い献立を削除すると、一覧から消え、ほかの献立は残ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 異常値 | 同じ提供日に同じ弁当タイプの献立を登録すると、登録されず、？Q68（同じ弁当タイプが登録済みのときの文言）が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 異常値 | キャンセル済みの注文だけがある献立も、削除されず、？Q68（削除できないときの文言）が出ること |
| system | `spec/system/admin/daily_menus_spec.rb` | 権限 | ログインせずに一覧を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/daily_menus_controller.rb` | 新規 |
| `app/views/admin/daily_menus/`（index・new・edit・_form） | 新規 |
| `app/models/daily_menu.rb` | 変更 |
| `app/assets/stylesheets/components/？Q70（部品の名前）.css` | 新規 |
| `spec/models/daily_menu_spec.rb` | 新規（先に `menus` が入っていれば変更） |
| `spec/system/admin/daily_menus_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
| admin_bentos | `Bento` に書く、弁当タイプの enum |
