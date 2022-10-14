# == Schema Information
#
# Table name: alerts
#
#  id           :bigint           not null, primary key
#  actioned_at  :datetime
#  context      :string           default("informative")
#  deleted_at   :datetime
#  dismissed_at :datetime
#  event        :string           not null
#  expired_at   :datetime
#  expires_at   :datetime
#  meta         :jsonb            not null
#  read_at      :datetime
#  source_type  :string
#  subtitle     :string
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  source_id    :integer
#  team_id      :integer
#  user_id      :integer          not null
#
# Indexes
#
#  index_alerts_on_actioned_at                (actioned_at)
#  index_alerts_on_dismissed_at               (dismissed_at)
#  index_alerts_on_event                      (event)
#  index_alerts_on_expired_at                 (expired_at)
#  index_alerts_on_expires_at                 (expires_at)
#  index_alerts_on_source_id_and_source_type  (source_id,source_type)
#  index_alerts_on_user_id                    (user_id)
#  index_alerts_on_user_id_and_team_id        (user_id,team_id)
#

class Alert < ApplicationRecord
  belongs_to :user
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :team, optional: true

  enum context: { informative: 'informative', actionable: 'actionable' }

  scope :active, -> { all.undismissed.unactioned.unexpired.undeleted }

  scope :undeleted, -> { where(deleted_at: nil) }
  scope :unread, -> { where(read_at: nil) }
  scope :undismissed, -> { where(dismissed_at: nil) }
  scope :unactioned, -> { where(actioned_at: nil) }
  scope :unexpired, -> { where(expired_at: nil) }

  scope :deleted, -> { where.not(deleted_at: nil) }
  scope :read, -> { where.not(read_at: nil) }
  scope :dismissed, -> { where.not(dismissed_at: nil) }
  scope :actioned, -> { where.not(actioned_at: nil) }
  scope :expired, -> { where.not(expired_at: nil) }
  scope :without_archived_team,
        -> { left_joins(:team).where(team: { archived_at: nil }) }

  scope :to_expire, -> { active.where('expires_at < ?', Time.current) }

  scope :todo, -> { active.actionable }
  scope :fyi, -> { unexpired.undeleted.where.not(id: todo.select(:id)) }

  before_create :set_long_range_expiration
  before_create :set_context

  def status
    return 'deleted' if deleted_at.present?
    return 'actioned' if actioned_at.present?
    return 'dismissed' if dismissed_at.present?
    return 'expired' if expired_at.present?
    return 'active'
  end

  def cta
    ::Alerts::Todo.cta_for(self)
  end

  def alert_context
    todo? ? 'todo' : 'fyi'
  end

  def todo?
    status == 'active' && actionable?
  end

  def dismiss!
    read!
    update(dismissed_at: Time.current)
  end

  def action!
    read!
    update(actioned_at: Time.current)
  end

  def read!
    update(read_at: read_at || Time.current)
  end

  def delete!
    read!
    update(deleted_at: Time.current)
  end

  def set_long_range_expiration
    self.expires_at = 1.year.from_now.end_of_day unless expires_at
  end

  def set_context
    self.context = :actionable if Alerts::Todo.is_todo?(self)
  end
end
