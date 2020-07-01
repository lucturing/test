module Counterparties
  class TpEnroller
    attr_reader :counterparty, :ach_data

    def initialize(counterparty:, ach_data:)
      @counterparty = counterparty
      @ach_data = ach_data
    end

    def process
      response =
        Treasury::Counterparty.new(
          ach: format_ach_from_plaid_to_treasury,
          name_on_account: counterparty.name_on_account
        ).create
      if response && response['id'].present?
        counterparty.update(tp_id: response['id'])
        counterparty.process_holds
        return true
      else
        return false
      end
    end

    def format_ach_from_plaid_to_treasury
      {
        account_number: ach_data['account'],
        routing_number: ach_data['routing'],
        account_type: counterparty.account_type
      }
    end
  end
end
