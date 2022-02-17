# == Schema Information
#
# Table name: cx_emails
#
#  id              :bigint           not null, primary key
#  archived_at     :datetime
#  content         :text             not null
#  context         :string           not null
#  delivered_at    :datetime
#  direction       :string           not null
#  from            :string           not null
#  sender_type     :string
#  status_code     :integer
#  subject         :string           not null
#  to              :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  archived_by_id  :integer
#  conversation_id :integer
#  root_email_id   :integer
#  sender_id       :integer
#
# Indexes
#
#  index_cx_emails_on_archived_at                (archived_at)
#  index_cx_emails_on_conversation_id            (conversation_id)
#  index_cx_emails_on_from                       (from)
#  index_cx_emails_on_root_email_id              (root_email_id)
#  index_cx_emails_on_sender_type_and_sender_id  (sender_type,sender_id)
#
class CxEmail < ApplicationRecord
  INTERNAL_TEAM =
    if ENV.fetch('SERVER_ENV', '') == 'production'
      'cx@askzeta.com'
    else
      "test+TP.#{ENV['SERVER_ENV'].downcase}@cx.askzeta.com"
    end

  DEFAULT_TO =
    if ENV.fetch('SERVER_ENV', '') == 'production'
      ENV.fetch('RADIUS_CX_EMAIL')
    else
      "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"
    end
  DEFAULT_FROM =
    if ENV.fetch('SERVER_ENV', '') == 'production'
      ENV.fetch('RADIUS_CX_SENDER')
    else
      "test+#{ENV['SERVER_ENV'].downcase}@cx.askzeta.com"
    end

  TREASURY_CX_TO =
    if ENV.fetch('SERVER_ENV', '') == 'production'
      'help@treasuryprime.com'
    else
      "test+TP.#{ENV['SERVER_ENV'].downcase}@cx.askzeta.com"
    end

  belongs_to :conversation, optional: true
  belongs_to :sender, optional: true, polymorphic: true
  belongs_to :root_email, class_name: 'CxEmail', optional: true
  belongs_to :archiver,
             class_name: 'Admin',
             foreign_key: :archived_by_id,
             optional: true
  has_many :replies, class_name: 'CxEmail', foreign_key: :root_email_id
  has_many :cx_attachments

  def deliver
    response =
      MailgunClient.new.send(
        from: from,
        to: delivery_email,
        subject: subject,
        content: content,
        attachments: cx_attachments
      )
    update(
      status_code: response.code,
      delivered_at: response.code.to_s.in?(%w[200 201 202]) ? Time.now.utc : nil
    )
  end

  def delivery_email
    ENV['SERVER_ENV'] == 'production' ? to : 'engineering+preprod@askzeta.com'
  end

  def inbox_url
    "https://jarvis.askzeta.com/inbox/show?id=#{id}"
  end

  def convo_url
    "https://jarvis.askzeta.com/support-session?id=#{
      conversation.id
    }&commsTab=radius&tab=communications"
  end

  def notify_zeta_of_convo_update
    if conversation && conversation.assigned_admin
      SlackNotifier.send(
        "Email - #{subject} for #{conversation.assigned_admin.first_name} at #{
          convo_url
        }"
      )
    elsif conversation
      SlackNotifier.send("Email\nSubject: #{subject}\n#{convo_url}")
    else
      SlackNotifier.send("Email (orphaned)\nSubject: #{subject}\n#{inbox_url}")
    end

    update_status_with_response_from_tp
  end

  def notify_zeta_of_orphan
    SlackNotifier.send(
      "Email (orphaned)\nSubject: #{subject}\nSender: #{from}\n#{inbox_url}"
    )
    update_status_with_response_from_tp
  end

  def update_status_with_response_from_tp
    conversation.update(status: 'tp responded')
  end
end

def notify_zeta_of_convo_update
  unless conversation
    SlackNotifier.send("Email (orphaned)\nSubject: #{subject}\n#{inbox_url}")
    return
  end

  msg =
    if conversation.assigned_admin
      "Email - #{subject} for #{conversation.assigned_admin.first_name} at #{
        convo_url
      }"
    else
      "Email\nSubject: #{subject}\n#{convo_url}"
    end
  update_status_with_response_from_tp
  SlackNotifier.send(msg)
end
