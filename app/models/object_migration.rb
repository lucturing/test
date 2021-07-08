# == Schema Information
#
# Table name: object_migrations
#
#  id           :bigint           not null, primary key
#  completed_at :datetime
#  from_type    :string
#  started_at   :datetime
#  to_type      :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  from_id      :integer
#  to_id        :integer
#
class ObjectMigration < ApplicationRecord
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  validates_uniqueness_of :from_id, scope: :from_type
  validates_uniqueness_of :to_id, scope: :to_type

  validate :migration_is_not_circular

  def migration_is_not_circular
    errors.add(:to, "can't be the same as from") if to.present? && to == from
  end
end
