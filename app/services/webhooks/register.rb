module Webhooks
  class Register
    RESOURCE = '/webhook'
    ALL_EVENTS = %w[
      account.update
      ach.create
      ach.update
      apply.account-application.create
      apply.account-application.update
      apply.account.create
      apply.account.update
      apply.deposit.create
      apply.parent-business.create
      apply.person-application.create
      apply.person.create
      billpay_payment.create
      billpay_payment.update
      billpay_rule.create
      billpay_rule.update
      book.create
      book.update
      business.update
      check.create
      check.update
      check_deposit.create
      check_deposit.update
      check_deposit_person.update
      counterparty.create
      counterparty.update
      file.create
      person.update
      setting.update
      token.create
      webhook.create
      webhook.delete
      webhook.update
      wire.create
      wire.update
    ]
    NEEDED_EVENTS = %w[
      account.update
      ach.update
      apply.account-application.update
      apply.account.update
      billpay_payment.update
      billpay_rule.update
      check.update
      check_deposit.update
      counterparty.update
      person.update
      setting.update
      wire.update
    ]

    def webhook_url
      @webhook_url ||= "https://#{ENV['HOST']}/webhooks/tp"
    end

    def enroll
      NEEDED_EVENTS.map do |evt|
        Rails.logger.debug("Enrolling #{evt}")
        client.post(
          resource: RESOURCE,
          data: {
            event: evt,
            url: webhook_url,
            basic_user: ENV['TP_BASIC_UN'],
            basic_secret: ENV['TP_BASIC_PW']
          }
        )
        Rails.logger.debug("Enrolled #{evt}")
      end
    end

    def client
      @client ||= Treasury::Client.new
    end
  end
end
