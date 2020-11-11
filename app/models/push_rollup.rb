# == Schema Information
#
# Table name: push_rollups
#
#  id              :bigint           not null, primary key
#  delivered_at    :datetime
#  delivered_body  :string
#  delivered_meta  :jsonb            not null
#  delivered_title :string
#  enqueued_at     :datetime
#  event           :string           not null
#  status          :string           default("pending"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  user_id         :integer          not null
#
# Indexes
#
#  index_push_rollups_on_event    (event)
#  index_push_rollups_on_user_id  (user_id)
#

class PushRollup < ApplicationRecord
  ADMIN_ONLY_EVENTS = %w[]

  has_many :push_events
  belongs_to :user
  has_many :push_notification_logs

  scope :undelivered, -> { not_in_delivery_progress.where(delivered_at: nil) }
  scope :not_in_delivery_progress, -> { where.not(status: 'delivering') }

  def enqueue_for_delivery(deliver_at: nil)
    update(status: 'scheduling')
    PushNotifications::RollupScheduler.new(push_rollup: self).enqueue(
      deliver_at: deliver_at
    )
  end

  def deliver
    if push_events.count.zero? || !user || user.push_tokens.empty?
      update(delivered_at: Time.now.utc)
      return
    end
    return if status != 'enqueued'

    self.delivered_title = title
    self.delivered_body = body
    self.delivered_meta = meta

    update(status: 'delivering') # this prevents a double send
    if user_should_receive?
      update_args = {
        status: deliver_to_push_tokens, delivered_at: Time.now.utc
      }
    else
      update_args = { status: 'skipped', delivered_at: Time.now.utc }
    end

    update(update_args)
    status == 'delivered'
  end

  def user_should_receive?
    event.in?(ADMIN_ONLY_EVENTS) ? user.admin? : true
  end

  def expo_adapter
    @expo_adapter ||= ExpoAdapter.new
  end

  def title
    PushNotifications::TitleRollup.new(push_rollup: self).to_s
  end

  def body
    PushNotifications::BodyRollup.new(push_rollup: self).to_s
  end

  def meta
    PushNotifications::MetaRollup.new(push_rollup: self).to_h
  end

  private

  def deliver_to_push_tokens
    deliveries = []
    user.push_tokens.map do |token|
      deliveries <<
        expo_adapter.deliver(
          token: token,
          title: delivered_title,
          body: delivered_body,
          type: event,
          data: delivered_meta,
          rollup: self
        )
    end
    if deliveries.empty?
      'no_tokens'
    elsif deliveries.include?(true)
      'delivered'
    else
      'failed'
    end
  end
end
