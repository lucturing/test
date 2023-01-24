class MessageMailer < ApplicationMailer
  include RouteHelper
  include ApplicationHelper

  def message_digest(digest:)
    @user = digest.user
    @digest = digest
    @cta_url = messages_url

    EmailLog.create(
      user: @user,
      email: @user.email,
      mailer_class: 'MessageMailer',
      mailer: 'message_digest'
    )
    headers['X-MC-Tags'] = 'message-digest'
    @senders = digest.comments.where.not(creator_id: @user.id).map(&:creator)
    mail(
      to: digest.user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject:
        "New message from #{@senders.present? ? @senders.map(&:first_name).to_sentence(last_word_connector: ' & ') : 'your partner'}"
    )
  end

  def admin_message_digest(digest:, admin_view: false)
    @digest = digest
    @cta_url = messages_url

    return false unless digest
    unless admin_view
      EmailLog.create(
        user: digest.user,
        email: digest.user.email,
        mailer_class: 'MessageMailer',
        mailer: 'admin_message_digest'
      )
    end
    headers['X-MC-Tags'] = 'message-from-admin'
    mail(
      to: digest.user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'New message from Zeta'
    )
  end
end
