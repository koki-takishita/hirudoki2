class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  PER_PAGE = 20

  scope :page, ->(number) { limit(PER_PAGE).offset(PER_PAGE * (page_number(number) - 1)) }

  # ページ番号が不正（文字・0・負の数）なら、1ページ目にする
  def self.page_number(number)
    [number.to_i, 1].max
  end

  def self.total_pages
    (count.to_f / PER_PAGE).ceil
  end
end
