module Webhooks
  class Register
    RESOURCE = '/webhook'
    ALL_EVENTS = %w[
      account.update
      ach.create
      ach.update
      apply.account-application.create
      apply.account-application.update
      apply.additional-person-application.update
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
      card_event.create
      check.create
      check_deposit.create
      check_deposit.update
      check_deposit_person.update
      counterparty.create
      counterparty.update
      file.create
      incoming_ach.create
      person.update
      tax_document.update
      webhook.create
      webhook.delete
      webhook.update
      wire.create
      wire.update
    ]

    def enroll_one(event)
      client.post(
        resource: RESOURCE,
        data: {
          event:,
          url: ENV['TP_WEBHOOK_URL'],
          basic_user: ENV['TP_BASIC_UN'],
          basic_secret: ENV['TP_BASIC_PW']
        }
      )
    end

    def enroll
      ALL_EVENTS.map do |evt|
        Rails.logger.debug("Enrolling #{evt}")
        client.post(
          resource: RESOURCE,
          data: {
            event: evt,
            url: ENV['TP_WEBHOOK_URL'],
            basic_user: ENV['TP_BASIC_UN'],
            basic_secret: ENV['TP_BASIC_PW']
          }
        )
        Rails.logger.debug("Enrolled #{evt}")
      end
    end

    def update_hooks
      hooks = client.get(resource: RESOURCE).data.data
      hooks.map do |hook|
        id = hook['id']
        client.patch(
          resource: "#{RESOURCE}/#{id}",
          data: {
            url: ENV['TP_WEBHOOK_URL'],
            basic_user: ENV['TP_BASIC_UN'],
            basic_secret: ENV['TP_BASIC_PW']
          }
        )
      end
    end

    def client
      @client ||= Vault::Client.new(context: 'fbo').treasury_adapter
    end
  end
end
