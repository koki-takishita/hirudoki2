#!/usr/bin/env ruby
# Stop hook：作業を終える前に、設計のルール・rubocop・rspec の全体を確かめ、落ちていたら差し戻す
# - 設計のルール：app/ の直下のフォルダ、全 Controller のアクション、routes.rb（シェルや rails g で作られたものも拾う）
# - rubocop と rspec は、コードの変更があるときだけ。Rails アプリがまだ無いときは何もしない
# - 差し戻しは1回だけ。2回目（stop_hook_active）は止めず、直せない失敗は人に報告させる
require "json"
require "open3"
require "timeout"
require_relative "lib/design_rules"

ROOT = File.expand_path(ENV.fetch("CLAUDE_PROJECT_DIR", File.expand_path("../..", __dir__)))
CODE = %r{\A(app|config|db|lib|spec)/|\A(Gemfile|Gemfile\.lock)\z}.freeze
TIMEOUT_SECONDS = 600

input = JSON.parse($stdin.read)
exit 0 if input["stop_hook_active"]

# 設計のルール
messages = []
extra = DesignRules.extra_app_dirs(ROOT)
messages << DesignRules.app_dir_message(extra) unless extra.empty?

Dir.glob(File.join(ROOT, "app/controllers/**/*_controller.rb")).sort.each do |path|
  relative = path.sub("#{ROOT}/", "")
  next unless DesignRules.controller_file?(relative)

  violations = DesignRules.controller_violations(path)
  messages << DesignRules.controller_message(relative, violations) unless violations.empty?
end

routes = File.join(ROOT, "config/routes.rb")
if File.file?(routes)
  violations = DesignRules.route_violations(routes)
  messages << DesignRules.route_message("config/routes.rb", violations) unless violations.empty?
end

unless messages.empty?
  warn messages.join("\n")
  exit 2
end

exit 0 unless File.file?(File.join(ROOT, "Gemfile"))

# main との差分（コミット済み・未コミット）のファイル。main が無い・git が使えないときは、未コミットのファイルだけ
def changed_files
  base, status = Open3.capture2("git", "merge-base", "HEAD", "main", chdir: ROOT, err: File::NULL)
  committed = ""
  committed, = Open3.capture2("git", "diff", "--name-only", base.strip, "HEAD", chdir: ROOT, err: File::NULL) if status.success?
  working, = Open3.capture2("git", "status", "--porcelain", "--untracked-files=all", chdir: ROOT, err: File::NULL)
  committed.lines.map(&:strip) + working.lines.map { |line| line[3..-1].to_s.strip.split(" -> ").last }
end

files = changed_files.compact.uniq.select { |file| File.file?(File.join(ROOT, file)) }
exit 0 if files.none? { |file| file.match?(CODE) }

ruby_files = files.grep(/(\.(rb|rake|ru)|\A(Gemfile|Rakefile))\z/)
if !ruby_files.empty? && File.executable?(File.join(ROOT, "bin/rubocop"))
  out, err, status = Open3.capture3("bin/rubocop", "--force-exclusion", "--format", "simple", *ruby_files, chdir: ROOT)
  unless status.success?
    warn <<~MSG
      変更したファイルに rubocop の違反があります。直してから終えてください（自動で直せるものは bin/rubocop -a）。
      .rubocop.yml を緩めて通さないこと。

      #{(out + err).strip.lines.last(40).join}
    MSG
    exit 2
  end
end

exit 0 unless File.directory?(File.join(ROOT, "spec"))

begin
  out, err, status = Timeout.timeout(TIMEOUT_SECONDS) do
    Open3.capture3("bundle", "exec", "rspec", "--format", "progress", chdir: ROOT)
  end
rescue Timeout::Error
  warn "rspec が #{TIMEOUT_SECONDS} 秒で終わりませんでした。終わらない example がないか確かめ、直せなければ人に報告してください。"
  exit 2
end
exit 0 if status.success?

lines = (out + err).strip.lines
start = lines.index { |line| line.start_with?("Failures:") }
excerpt = start && lines.size - start > 60 ? "#{lines[start, 45].join}  …（途中は省略）…\n#{lines.last(15).join}" : lines.last(60).join
warn <<~MSG
  rspec が落ちています。直してから終えてください。
  直せない場合は、どの example がなぜ落ちているかを人に報告して止まる（spec を消す・skip する・期待値を実装に合わせて通さないこと）。

  #{excerpt}
MSG
exit 2
