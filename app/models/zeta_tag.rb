# == Schema Information
#
# Table name: zeta_tags
#
#  id         :bigint           not null, primary key
#  deleted_at :datetime
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_zeta_tags_on_deleted_at  (deleted_at)
#  index_zeta_tags_on_lower_name  (lower((name)::text)) UNIQUE
#  index_zeta_tags_on_user_id     (user_id) UNIQUE WHERE (deleted_at IS NULL)
#
class ZetaTag < ApplicationRecord
  belongs_to :user
  validates :user, presence: true
  validates :name,
            presence: true,
            uniqueness: {
              case_sensitive: false,
              message: 'is not available'
            },
            length: {
              maximum: 45
            }

  scope :active, -> { where(deleted_at: nil) }
end
