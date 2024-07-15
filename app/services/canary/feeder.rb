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
          when 'fbo_migrations'
            Domains::FboMigrations
          when 'bills'
            Domains::Bills
          when 'fraud_sync'
            Domains::FraudSync
          when 'card_events'
            Domains::CardEvents
          when 'cards'
            Domains::Cards
          when 'automation_rules'
            Domains::AutomationRules
          when 'companions'
            Domains::Companions
          end

        if servicer
          servicer.new(evt, args).process
        else
          ErrorLog.create(
            data: {
              evt: evt,
              args: args
            },
            location: self.class.name,
            message: "Undefined domain ##{domain}"
          )
        end
      end
    end
  end
end
