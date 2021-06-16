module Canary
  class Feeder
    class << self
      def trigger(evt, args = {})
        domain = evt.split('.')[0]
        return false unless domain
        servicer =
          case domain
          when 'transfers'
            Domains::Transfers
          when 'recurring_transfers'
            Domains::RecurringTransfers
          when 'check_deposits'
            Domains::CheckDeposits
          when 'account_applications'
            Domains::AccountApplications
          when 'counterparties'
            Domains::Counterparties
          end

        if servicer
          servicer.new(evt, args).process
        else
          true
          # log this
        end
      end
    end
  end
end
