module FboMigration
  module Migrators
    class Subaccounts < Base
      def migrate!
        return true if subaccounts.empty?
        subaccounts
          .map { |subaccount| migrate_subaccount(subaccount) }
          .all?(&:present?)
      end

      private

      def migrate_subaccount(subaccount)
        # Create new goal only copying metadata (no ledger)
        new_obj = subaccount.dup
        new_obj.account = to_account

        unless new_obj.save
          error =
            ErrorLog.create(
              message: "Could not save duplicate of #{subaccount.class.name}",
              source: subaccount,
              data: new_obj.errors.full_messages
            )
          errors << error.message
        end

        # Create migration mapping from old goal to new goal
        subaccount.complete_migration_to!(to: new_obj)

        # Capture closing balance
        subaccount.update(
          balance_in_cents_at_close: subaccount.balance_in_cents
        )

        # Return funds from goal to ATS for future transfer across accounts
        if subaccount.balance_in_cents > 0
          xfer =
            Transfer.create(
              amount_in_cents: subaccount.balance_in_cents,
              creator: user,
              from: subaccount,
              to: from_account,
              service: 'standard',
              skip_notifications: true
            )
          Transfers::Processor.new(transfer: xfer).process
        end

        # Mark goal archived, but dont use archiver because the transfers will need to still be active for
        # future migration steps
        subaccount.tap do |sa|
          sa.update(archived_at: Time.current, archiver: subaccount.creator)
        end
      end

      def subaccounts
        @subaccounts ||= from_account.subaccounts.active
      end
    end
  end
end
