module FboMigration
  module Migrators
    class Bills < Base
      def migrate!
        # If any of these migrations fail unexpectedly, roll back DB transaction
        # See this guide for nested transaction gotchas (and why requires_new is true here)
        # https://api.rubyonrails.org/v6.1.4/classes/ActiveRecord/Transactions/ClassMethods.html
        ActiveRecord::Base.transaction(requires_new: true) do
          from_account
            .bills
            .active
            .each do |bill|
              if bill.bill_counterparty.present?
                migrate_bcp(bill.bill_counterparty)
              end
              migrate(bill)
            end
        end

        errors.blank?
      rescue FboMigration::Error => e
        ErrorLog.create(
          message: e.message,
          source: source,
          location: "#{self.class.name}#migrate!"
        )
        false
      end

      private

      attr_reader :source

      def migrate(bill)
        new_bill = bill.dup
        new_bill.assign_attributes(account: to_account)
        if new_bill.save
          bill.complete_migration_to!(to: new_bill)

          ::Bills::Destroyer
            .new(bill: bill, user: user)
            .process(destroy_external_account: false)
        else
          log_error(bill, 'Could not save newly created bill.')
        end
      end

      def migrate_bcp(bill_counterparty)
        new_bcp_attributes =
          bill_counterparty.attributes.except(:tp_id, :account_id)

        new_bcp =
          BillCounterparties::ManualCreator.new.create(
            params: new_bcp_attributes,
            user: user,
            account: to_account
          )

        if new_bcp.persisted?
          bill_counterparty.mark_deleted(deleter: user)
          bill_counterparty.complete_migration_to!(to: new_bcp)
        else
          log_error(bill_counterparty, 'Could not migrate bill counterparty.')
        end
      end

      def log_error(source, message)
        @source = source
        errors << message
        raise FboMigration::Error, message
      end
    end
  end
end
