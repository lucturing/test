module FboMigration
  module Migrators
    class Subaccounts < Base
      def migrate!
        return true if subaccounts.empty?
        ActiveRecord::Base.transaction(requires_new: true) do
          subaccounts
            .map { |subaccount| migrate_subaccount(subaccount) }
            .all?(&:present?)
        end
      rescue FboMigration::Error => e
        error =
          ErrorLog.create(
            message: e.message,
            source: source,
            data: data,
            location: "#{self.class.name}#migrate!"
          )
        false
      end

      private

      attr_reader :source, :data

      def migrate_subaccount(subaccount)
        return true if subaccount.migrated_to.present?

        # Create new goal only copying metadata (no ledger)
        new_obj = subaccount.dup
        new_obj.account = to_account

        unless new_obj.save
          log_error(
            subaccount,
            "Could not save duplicate of #{subaccount.class.name}",
            data: new_obj.errors.full_messages
          )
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
            ::Transfer.create(
              amount_in_cents: subaccount.balance_in_cents,
              creator: user,
              from: subaccount,
              to: from_account,
              service: 'standard',
              skip_notifications: true
            )
          ::Transfers::Processor.new(transfer: xfer).process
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

      def log_error(source, message, data:)
        @source = source
        @data = data
        errors << message
        raise FboMigration::Error, message
      end
    end
  end
end
