#!/usr/bin/env ruby
# PostToolUse hook（Edit|Write|MultiEdit）：7アクション以外のアクション定義と、7アクションの外に出るルートを見つけたら差し戻す
# 編集のあとのファイルの中身を読んで確かめる。見つけたら exit 2（標準エラーの内容が Claude に返る）
require "json"
require_relative "lib/design_rules"

ROOT = File.expand_path(ENV.fetch("CLAUDE_PROJECT_DIR", File.expand_path("../..", __dir__)))

input = JSON.parse($stdin.read)
path = input.dig("tool_input", "file_path").to_s
exit 0 if path.empty?

absolute = File.expand_path(path, ROOT)
exit 0 unless File.file?(absolute)

relative = absolute.sub(%r{\A#{Regexp.escape(DesignRules.work_root(absolute, ROOT))}/}, "")

message =
  if DesignRules.controller_file?(relative)
    violations = DesignRules.controller_violations(absolute)
    DesignRules.controller_message(relative, violations) unless violations.empty?
  elsif relative == "config/routes.rb"
    violations = DesignRules.route_violations(absolute)
    DesignRules.route_message(relative, violations) unless violations.empty?
  end

exit 0 unless message

warn message
exit 2
