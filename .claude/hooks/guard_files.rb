#!/usr/bin/env ruby
# PreToolUse hook（Edit|Write|MultiEdit）：作ってはいけない場所・名前への書き込みを止める
# 止めるときは exit 2。標準エラーの内容が Claude に返る
require "json"
require_relative "lib/design_rules"

ROOT = File.expand_path(ENV.fetch("CLAUDE_PROJECT_DIR", File.expand_path("../..", __dir__)))

input = JSON.parse($stdin.read)
path = input.dig("tool_input", "file_path").to_s
exit 0 if path.empty?

absolute = File.expand_path(path, ROOT)
relative = absolute.sub(%r{\A#{Regexp.escape(DesignRules.work_root(absolute, ROOT))}/}, "")
name = File.basename(relative)
app_dir = relative[%r{\Aapp/([^/]+)/}, 1]

message =
  if app_dir && !DesignRules::APP_DIRS.include?(app_dir)
    <<~MSG
      app/#{app_dir} には書き込めません。Service クラスなどの新しい概念は作りません（AGENTS.md「設計思想」）。
      app/ の直下に置けるのは #{DesignRules::APP_DIRS.join("・")} だけです。
      代わりにどうするか：処理は、機能テンプレに書かれたモデルのメソッドにする（docs/patterns.md B-3）。
      機能テンプレに置き場所が無ければ、書かずに止まって返す（AGENTS.md「止まるルール」）。
    MSG
  elsif relative.start_with?("app/") && relative.match?(DesignRules::PATTERN_FILE)
    <<~MSG
      #{relative} は作れません。Service・Form・Presenter・Decorator・Policy・Query などのパターンは作りません（AGENTS.md「設計思想」）。
      代わりにどうするか：機能テンプレに書かれたモデル・コントローラーのファイルだけを作る。
      テンプレに無いクラスが要るなら、書かずに止まって返す。
    MSG
  elsif relative.match?(%r{\Aconfig/(credentials(/.*)?\.yml\.enc|credentials/.*\.key|master\.key)\z}) ||
        name == ".envrc" || name == ".env" || name.start_with?(".env.")
    <<~MSG
      #{relative} は編集できません（秘密の情報が入るため）。
      代わりにどうするか：必要な設定の名前と用途を、人に伝えて止まる。
    MSG
  end

exit 0 unless message

warn message
exit 2
