# == Schema Information
#
# Table name: categories
#
#  id         :bigint           not null, primary key
#  custom     :boolean          default(FALSE), not null
#  grouping   :string           default("spend"), not null
#  hashtag    :string           not null
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_categories_on_custom    (custom)
#  index_categories_on_grouping  (grouping)
#  index_categories_on_hashtag   (hashtag) UNIQUE
#  index_categories_on_name      (name) UNIQUE
#
class Category < ApplicationRecord
  GROUPINGS = %w[spend deposit transfer]

  has_many :user_categories
  has_many :users, through: :user_categories

  before_create :ensure_hashtag
  before_save :ensure_hashtag

  # validates :grouping, inclusion: GROUPINGS

  scope :spend, -> { where(grouping: 'spend') }
  scope :deposit, -> { where(grouping: 'deposit') }
  scope :transfer, -> { where(grouping: 'transfer') }

  def ensure_hashtag
    self.hashtag = Hashtag.to_hashtag(name) unless hashtag.present?
  end
end
