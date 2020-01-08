module Galileo
  class Cards < Base
    attr_accessor :account, :response, :account_data

    def initialize(account:)
      @account = account
    end

    def update_cards
      return unless card_data['card_id']
      card = account.cards.find_by(galileo_id: card_data['card_id'])
      if card
        to_update = {
          pin_fail_count: card_data['pin_fail_count'],
          pin_fail_date: card_data['pin_fail_date'],
          freeze_info: card_data['freeze_info']
        }
        if card_data.dig('freeze_info', 'status') == 'Frozen'
          to_update[:status] = 'frozen'
        else
          to_update[:status] = 'active'
        end
        card.update(to_update)
      else
        false
      end
    end

    def card_data
      get_cards_data unless account_data.present?
      @card_data ||= account_data.dig('accounts', 'account', 'cards', 'card')
    end

    def get_cards_data
      request_log = GalileoApiLog.create(source: account).reload
      @response = client.post(
        resource: 'getAccountCards',
        data: {
          'transactionId' => request_log.transaction_id,
          'accountNo' => account.decrypted_account_number(
            decrypter: Admin.system_account,
            reason: 'cards query'
          ),
          'includeRelated' => 1
        }
      )

      @account_data = response.data.response['response_data']
    end
  end
end