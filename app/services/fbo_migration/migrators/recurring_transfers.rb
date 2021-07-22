module FboMigration
  module Migrators
    class RecurringTransfers < Base
      include Utils::DisbursementMigrator

      def migrate!
        # binding.pry
        recurrings.map do |rt|
          next if rt.deleted_at.present?
          migrate_recurring(rt)
        end
        errors.blank?
      end

      private

      def recurrings
        @recurrings ||=
          RecurringTransfer.where(creator: user, account_id: from_account.id)
            .active
      end

      def migrate_recurring(rt)
        new_from = new_obj_for(rt.from)

        unless new_from
          log =
            ErrorLog.create(
              message:
                'Could not save newly migrated recurring transfer - failed to find new from object',
              data: {
                id: rt.id
              },
              location: "#{self.class}#migrate_recurring",
              source: rt
            )
          errors << log.message
          return false
        end

        new_to = new_obj_for(rt.to)

        unless new_to
          log =
            ErrorLog.create(
              message:
                'Could not save newly migrated recurring transfer - failed to find new to object',
              data: {
                id: rt.id
              },
              location: "#{self.class}#migrate_recurring",
              source: rt
            )
          errors << log.message

          return false
        end

        new_rt = rt.dup
        new_rt.account = to_account
        new_rt.from = new_from
        new_rt.to = new_to

        unless new_rt.save
          log =
            ErrorLog.create(
              message:
                'Could not save newly migrated recurring transfer - failed to save',
              data: {
                id: rt.id,
                errors: new_rt.errors.full_messages
              },
              location: "#{self.class}#migrate_recurring",
              source: rt
            )
          errors << log.message
          return false
        end

        # Migrate disbursements
        migrate_disbursements(from: rt, to: new_rt)

        # Create migration mapping from old goal to new goal
        rt.complete_migration_to!(to: new_rt)

        # Archive the existing recurring, which needs to cancel all future recurrings
        ::RecurringTransfers::Destroyer.new(
          recurring_transfer: rt,
          user: rt.creator
        ).process
      end
    end
  end
end
