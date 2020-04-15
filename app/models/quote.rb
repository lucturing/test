# == Schema Information
#
# Table name: quotes
#
#  id         :bigint           not null, primary key
#  author     :string           not null
#  title      :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_quotes_on_title  (title) UNIQUE
#

class Quote < ApplicationRecord
  MIN_TITLE_LENGTH = 1
  MAX_TITLE_LENGTH = 84

  validates_length_of :title, minimum: MIN_TITLE_LENGTH, maximum: MAX_TITLE_LENGTH, allow_blank: false
  validates :title, :author, presence: true
end
