# == Schema Information
#
# Table name: categories
#
#  id                 :bigint           not null, primary key
#  budget_target      :string           default("spend")
#  hashtag            :string
#  maps_to            :string
#  name               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  category_set_id    :integer          not null
#  creator_id         :integer
#  source_category_id :integer
#
# Indexes
#
#  index_categories_on_budget_target    (budget_target)
#  index_categories_on_category_set_id  (category_set_id)
#  index_categories_on_maps_to          (maps_to)
#  index_categories_on_name             (name)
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
