module Transfers
  module ProcessingHelpers
    module AstraCounterparty
      extend ActiveSupport::Concern

      included do
        DEFAULT_CANCEL_MESSAGE =
          'Your linked card cannot be used for a transfer currently. Please contact your concierge for help.'

        def validate_counterparty
          if counterparty.astra_status != Astra::Utils::ACTIVE_CARD_STATUS
            cancel!(msg: DEFAULT_CANCEL_MESSAGE)
            raise Transfers::ProcessingError.new(DEFAULT_CANCEL_MESSAGE)
          end
        end

        def validate_counterparty_blacklist
          if counterparty.blacklisted?
            cancel!(
              msg: 'There was a problem with your linked card',
              cancelation_code: Transfer::COUNTERPARTY_BLACKLISTED_CODE
            )
            raise Transfers::ProcessingError.new('Counterparty Blacklisted')
          end
        end
      end
    end
  end
end
