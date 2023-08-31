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
    @senders =
      if digest.persisted?
        digest
          .comments
          .where.not(creator: @user)
          .map(&:creator)
          .sort { |c| c.is_a?(Admin) ? 0 : 1 }
          .map { |c| c.is_a?(Admin) ? 'Zeta Concierge' : c.first_name }
          .uniq
          .to_sentence(last_word_connector: ' & ')
          .presence || 'your partner'
      else
        'your partner'
      end

    mail(
      to: digest.user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "New message from #{@senders}"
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
      to: digest.user.email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'New message from Zeta'
    )
  end
end
