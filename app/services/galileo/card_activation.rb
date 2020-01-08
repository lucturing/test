module Galileo
  class CardActivation < Base
    attr_reader :card, :response, :request_log

    def initialize(card:)
      @card = card
    end

    def activate(provided_expiration_date: )
      @request_log = GalileoApiLog.create(source: card).reload
      @response = client.post(
        resource: 'activateCard',
        data: {
          'transactionId' => request_log.transaction_id,
          'accountNo' => card.account.decrypted_account_number(
            decrypter: Admin.system_account,
            reason: "activation of card - #{card.number.last(4)}"
          ),
          'cardExpiryDate' => provided_expiration_date.strftime("%Y-%m")
        }
      )

      GalileoApiLog.create(
        transaction_id: request_log.transaction_id,
        source: card,
        status: response.data.status,
        status_code: response.data.status_code,
        response_data: response.data
      )

      if response.success?
        card.update(activated_at: Time.now.utc)
      else
        return false
      end
    end

  end
end