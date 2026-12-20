# 献立の閲覧（menus）

- 仕様書の節：1-1、3-2、4（弁当・日別献立）
- 状態：下書き

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /daily_menus` | `DailyMenusController#index` | ？Q36（ログインが要るか） | B-1 |
| `GET /daily_menus/:id` | `DailyMenusController#show` | ？Q36（ログインが要るか） | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resources :daily_menus, only: %i[index show]
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/daily_menus_controller.rb` | index | 販売中の弁当の献立を、提供日と弁当タイプで絞って出す。指定が無いときに出すもの・出す提供日の範囲・並び順は ？Q38。ページ送りは なし | L-1、L-2、L-3、L-6 |
| `app/controllers/daily_menus_controller.rb` | show | 販売中の弁当の献立だけから探す（非販売は 404）。平均評価と評価の一覧を出す。評価の一覧はページ送り 20件（L-4） | V-7、L-6、M-9 |

受け取るパラメータ（`params.expect` に書くもの）：なし（絞り込みは GET の `params[:served_on]`・`params[:bento_type]`）

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| なし（`admin_bentos`・`admin_menus` のテンプレ） | なし | なし | なし | なし | なし |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| なし | なし | なし | なし | なし |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| なし | なし |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| `DailyMenu` | ？Q40（提供日で絞る scope の名前） | 提供日（文字） | 空なら絞らない。日付にできない文字なら該当なし | L-2、L-3 |
| `DailyMenu` | ？Q40（弁当タイプで絞る scope の名前） | 弁当タイプ（文字） | 空なら絞らない。選択肢にない値なら該当なし | L-2、L-3 |
| `DailyMenu` | ？Q40（販売中の弁当の献立だけにする scope の名前） | なし | `bentos.on_sale` が true の献立 | L-2、M-8 |
| `DailyMenu` | `remaining_quantity` | なし | `capacity` −（キャンセル済みを除く注文の `quantity` の合計）。0未満は0 | M-5 |
| `Bento` | ？Q40（平均評価のメソッドの名前） | なし | その弁当の注文に付いた評価の `rating` の平均。0件のときに返すものは ？Q41 | M-5 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/daily_menus/index.html.erb` | 見出し ？Q37、絞り込みフォーム（提供日、弁当タイプ、絞り込みボタン ？Q37）、献立の一覧（弁当名・弁当タイプ・価格・画像・残数）。弁当名か カード全体を詳細へのリンクにする（U-13）。注文へのリンクは ？Q42 | 0件：？Q37。画像が無い弁当：同じ大きさの「画像なし」の枠 | ？Q39（U-3 か U-4 か決まらない） | L-2、L-5、U-8、U-13、B-7、LY-5、？Q39 |
| `app/views/daily_menus/show.html.erb` | 見出し（弁当名）、説明、弁当タイプ、価格（税抜）、画像（1枚）、平均評価、投稿された評価の一覧（出す項目と並び順は ？Q41）。注文へのリンクは ？Q42 | 評価が0件：？Q41。画像が無い：同じ大きさの「画像なし」の枠 | ？Q39（並びがパターン集から決まらない） | U-5、U-8、B-7、LY-5、？Q39 |

\1
デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/Main.dc.html`、`docs/design/menu-empty.dc.html`、`docs/design/bento.dc.html`、`docs/design/bento-soldout.dc.html`、`docs/design/pc-menu.dc.html`、`docs/design/pc-menu-empty.dc.html`、`docs/design/pc-bento.dc.html`、`docs/design/pc-bento-soldout.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/daily_menu_spec.rb` | 正常 | 提供日を指定すると、その提供日の献立が返り、別の提供日の献立は返らないこと |
| model | `spec/models/daily_menu_spec.rb` | 異常値 | 提供日に日付でない文字を渡すと、該当なしになること（例外にならない） |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 弁当タイプを指定すると、そのタイプの献立が返り、別のタイプの献立は返らないこと |
| model | `spec/models/daily_menu_spec.rb` | 異常値 | 弁当タイプに選択肢にない値を渡すと、該当なしになること（例外にならない） |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 販売中の弁当の献立は返り、非販売の弁当の献立は返らないこと |
| model | `spec/models/daily_menu_spec.rb` | 正常 | 提供数上限10、注文が3個と2個のとき、残数は5であること |
| model | `spec/models/daily_menu_spec.rb` | 正常 | キャンセル済みの注文の個数は、残数に数えないこと |
| model | `spec/models/daily_menu_spec.rb` | 境界 | 注文の個数の合計が提供数上限と同じとき残数は0、超えているときも0（負にならない）であること |
| model | `spec/models/bento_spec.rb` | 正常 | 評価が4と5のとき、平均評価は4.5であること |
| model | `spec/models/bento_spec.rb` | 境界 | 評価が0件のとき、平均評価は ？Q41 であること |
| system | `spec/system/daily_menus_spec.rb` | 正常 | 一覧に、販売中の弁当の献立の弁当名・弁当タイプ・価格・残数が出て、非販売の弁当の献立は出ないこと |
| system | `spec/system/daily_menus_spec.rb` | 正常 | 提供日と弁当タイプで絞ると、該当する献立が出て、該当しない献立は出ないこと |
| system | `spec/system/daily_menus_spec.rb` | 正常 | 一覧から詳細を開くと、弁当名・説明・弁当タイプ・価格・平均評価・評価の一覧が出ること |
| system | `spec/system/daily_menus_spec.rb` | 異常値 | URL の提供日に日付でない文字を入れて開くと、エラーにならず、？Q37（0件のときの文言）が出ること |
| system | `spec/system/daily_menus_spec.rb` | 権限 | 非販売の弁当の詳細の URL を開くと、404 になること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/daily_menus_controller.rb` | 変更（ベースに見出しだけの仮の画面がある） |
| `app/views/daily_menus/index.html.erb` | 変更（ベースに見出しだけの仮の画面がある） |
| `app/views/daily_menus/show.html.erb` | 新規 |
| `app/models/daily_menu.rb` | 変更 |
| `app/models/bento.rb` | 変更 |
| `app/assets/stylesheets/components/？Q39（部品の名前）.css` | 新規 |
| `spec/models/daily_menu_spec.rb` | 新規（先に `admin_menus` が入っていれば変更） |
| `spec/models/bento_spec.rb` | 新規（先に `admin_bentos` が入っていれば変更） |
| `spec/system/daily_menus_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_bentos | `Bento` に書く、弁当タイプの enum と画像 |
| user_login | ログイン（？Q36 でログインが要るとなった場合だけ） |
