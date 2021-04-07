module Counterparties
  class TpEnroller
    attr_reader :counterparty, :ach_data

    def initialize(counterparty:, ach_data:)
      @counterparty = counterparty
      @ach_data = ach_data
    end

    def process
      unless counterparty.name_on_account.present?
        counterparty.update(name_on_account: counterparty.creator.full_name)
      end
      response =
        Treasury::Counterparty.new(
          ach: format_ach_from_plaid_to_treasury,
          name_on_account: counterparty.name_on_account
        ).create
      if response && response['id'].present?
        counterparty.tp_id = response['id']
        unless counterparty.auth_passed?
          counterparty.plaid_verification_status = 'verified'
        end
        counterparty.save
        counterparty.process_holds
        return true
      else
        Raven.capture_message(
          "Counterparty ##{counterparty.id} could not be TP Enrolled",
          extra: response
        )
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
