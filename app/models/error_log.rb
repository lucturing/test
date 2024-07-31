# == Schema Information
#
# Table name: error_logs
#
#  id          :bigint           not null, primary key
#  data        :jsonb            not null
#  escalation  :string           default("none"), not null
#  location    :string
#  message     :text             not null
#  no_notify   :boolean          default(FALSE)
#  reviewed_at :datetime
#  source_type :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  source_id   :integer
#
# Indexes
#
#  index_error_logs_on_source_id_and_source_type  (source_id,source_type)
#
class ErrorLog < ApplicationRecord
  SRE_ESCALATION = 'sre'.freeze
  CX_ESCALATION = 'cx'.freeze
  DEFAULT_ESCALATION = 'none'.freeze

  belongs_to :source, polymorphic: true, optional: true

  after_create :notify_admin

  def notify_admin
    return if no_notify

    if escalation == SRE_ESCALATION
      Canary::Escalations::Sre.notify(message, data)
    elsif escalation == CX_ESCALATION
      Canary::Escalations::Cx.notify(summary: message, data:)
    else
      Canary::Escalations::Slack.notify(
        "#{message} : Log ##{id}",
        channel: :eng
      )
    end
  rescue StandardError
    true
  end
end
