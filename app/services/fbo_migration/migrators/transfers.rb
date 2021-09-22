module FboMigration
  module Migrators
    class Transfers
      include Utils::DisbursementMigrator
      attr_reader :user

      def initialize(user:)
        @user = user
      end

      def transfers
        @transfers ||=
          Transfer
            .where(
              creator: user,
              recurring_transfer_id: nil,
              transaction_appeared_at: nil,
              processed_at: nil
            )
            .where('process_on > ?', Date.current + 1.day)
            .not_canceled
      end

      def process
        transfers.map do |xfer|
          next if xfer.status != 'hold'
          migrate_transfer(xfer)
        end
      end

      def migrate_transfer(xfer)
        new_from = new_obj_for(xfer.from)

        unless new_from
          ErrorLog.create(
            message:
              'Could not save newly migrated transfer - failed to find new from object',
            data: {
              id: xfer.id
            },
            location: "#{self.class}#migrate_transfer",
            source: xfer
          )
          return false
        end

        new_to = new_obj_for(xfer.to)

        unless new_to
          ErrorLog.create(
            message:
              'Could not save newly migrated transfer - failed to find new to object',
            data: {
              id: xfer.id
            },
            location: "#{self.class}#migrate_transfer",
            source: xfer
          )
          return false
        end

        new_xfer = xfer.dup
        new_xfer.assign_attributes(
          skip_notifications: true,
          from: new_from,
          to: new_to,
          account: xfer.account.migrated_to,
          idempotency_key: SecureRandom.hex
        )

        unless new_xfer.save
          ErrorLog.create(
            message: 'Could not save newly migrated transfer',
            data: {
              id: xfer.id,
              errors: new_xfer.errors.full_messages
            },
            location: "#{self.class}#migrate_transfer",
            source: xfer
          )
          return false
        end

        # Migrate disbursements
        migrate_disbursements(from: xfer, to: new_xfer)

        # Create migration mapping from old transfer to new transfer
        xfer.complete_migration_to!(to: new_xfer)

        xfer.cancel!(by_user: false)
      end
    end
  end
end
