module FboMigration
  module Migrators
    class Bills < Base
      def migrate!
        from_account
          .bills
          .active
          .each do |bill|
            if bill.bill_counterparty.present?
              migrate_bcp(bill.bill_counterparty)
            end
            migrate(bill)
          end
        errors.blank?
      end

      private

      def migrate(bill)
        new_bill = bill.dup
        new_bill.assign_attributes(account: to_account)
        if new_bill.save
          ::Bills::Destroyer.new(bill: bill, user: user).process
        else
          errors << 'Could not save newly created bill.'
        end
      end

      def migrate_bcp(bill_counterparty)
        new_bcp =
          bill_counterparty.dup.tap do |bcp|
            bcp.assign_attributes(account: to_account, tp_id: nil)
          end

        bill_counterparty.mark_deleted(deleter: user) if new_bcp.save
      end
    end
  end
end
