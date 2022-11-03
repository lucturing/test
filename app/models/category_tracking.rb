# == Schema Information
#
# Table name: category_trackings
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          default(0), not null
#  scope           :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  category_id     :integer          not null
#  creator_id      :integer          not null
#  last_editor_id  :integer          not null
#
# Indexes
#
#  index_category_trackings_on_category_id_and_scope  (category_id,scope) UNIQUE
#
class CategoryTracking < ApplicationRecord
  belongs_to :creator, class_name: 'User'
  belongs_to :last_editor, class_name: 'User'
  belongs_to :category
  has_one :team, through: :category

  scope :weekly, -> { where(scope: 'week') }
  scope :monthly, -> { where(scope: 'month') }
end
