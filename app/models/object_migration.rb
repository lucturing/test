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
# Indexes
#
#  index_object_migrations_on_from_id_and_from_type  (from_id,from_type) UNIQUE
#  index_object_migrations_on_to_id_and_to_type      (to_id,to_type) UNIQUE
#
class ObjectMigration < ApplicationRecord
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true, optional: true
  validates_uniqueness_of :from_id, scope: :from_type, allow_nil: true
  validates_uniqueness_of :to_id, scope: :to_type, allow_nil: true

  validate :migration_is_not_circular

  def started?
    started_at.present?
  end

  def completed?
    completed_at.present?
  end

  def mark_started!
    update!(started_at: started_at || Time.current)
  end

  def mark_completed!
    update!(
      started_at: started_at || Time.current,
      completed_at: completed_at || Time.current
    )
  end

  def migration_is_not_circular
    errors.add(:to, "can't be the same as from") if to.present? && to == from
  end
end
