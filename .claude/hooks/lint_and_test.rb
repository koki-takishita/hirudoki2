#!/usr/bin/env ruby
# PostToolUse hook（Edit|Write|MultiEdit）：編集したファイルに rubocop -a をかけ、対応する spec を実行する
# - Ruby のファイル → bin/rubocop -a（自動で直せない違反があれば差し戻す）
# - spec のファイル → その spec。app/models/x.rb → spec/models/x_spec.rb（あれば）
# - rspec の全体は、終了の前に run_tests_before_stop.rb が実行する
# 成功したら何も出さない。Rails アプリがまだ無いとき（bin/rubocop・Gemfile が無い）は何もしない
require "json"
require "open3"
require "timeout"
require_relative "lib/design_rules"

ROOT = File.expand_path(ENV.fetch("CLAUDE_PROJECT_DIR", File.expand_path("../..", __dir__)))
RUBY_FILES = %r{(\.(rb|rake|ru)|/(Gemfile|Rakefile))\z}.freeze
SPEC_TIMEOUT_SECONDS = 240

def spec_for(relative)
  return relative if relative.match?(%r{\Aspec/.+_spec\.rb\z})

  model = relative[%r{\Aapp/models/(.+)\.rb\z}, 1]
  model && "spec/models/#{model}_spec.rb"
end

input = JSON.parse($stdin.read)
path = input.dig("tool_input", "file_path").to_s
exit 0 if path.empty?

absolute = File.expand_path(path, ROOT)
exit 0 unless File.file?(absolute)

root = DesignRules.work_root(absolute, ROOT)
exit 0 unless absolute.start_with?("#{root}/")

relative = absolute.sub(%r{\A#{Regexp.escape(root)}/}, "")

if absolute.match?(RUBY_FILES) && File.executable?(File.join(root, "bin/rubocop"))
  out, err, status = Open3.capture3("bin/rubocop", "-a", "--force-exclusion", "--format", "simple", absolute, chdir: root)
  unless status.success?
    warn <<~MSG
      #{relative} に、rubocop が自動で直せない違反があります。直してから進めてください。
      .rubocop.yml を緩めて通さないこと。パターン集どおりに書くと当たるなら、書かずに止まって返す（AGENTS.md「止まるルール」）。

      #{(out + err).strip.lines.last(40).join}
    MSG
    exit 2
  end
end

spec = spec_for(relative)
exit 0 unless spec && File.file?(File.join(root, spec)) && File.file?(File.join(root, "Gemfile"))

begin
  out, err, status = Timeout.timeout(SPEC_TIMEOUT_SECONDS) do
    Open3.capture3("bundle", "exec", "rspec", spec, "--format", "progress", chdir: root)
  end
rescue Timeout::Error
  warn "#{spec} が #{SPEC_TIMEOUT_SECONDS} 秒で終わりませんでした。終わらない example がないか確かめてください。"
  exit 2
end
exit 0 if status.success?

warn <<~MSG
  #{spec} が落ちています（#{relative} を編集したあと）。
  - 先に spec を書いた直後で、まだ実装していないための失敗なら、そのまま実装に進む
  - それ以外なら、直してから進める。spec を消す・skip する・期待値を実装に合わせて通さないこと

  #{(out + err).strip.lines.last(40).join}
MSG
exit 2
