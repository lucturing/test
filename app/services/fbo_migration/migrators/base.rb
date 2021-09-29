module FboMigration
  module Migrators
    class Base
      attr_reader :from_account, :to_account, :errors, :status

      def initialize(user: nil, from_account: nil, to_account: nil, status: nil)
        @user = user
        @from_account = from_account || to_account.migrated_from
        @to_account = to_account || @from_account.migrated_to
        @status = status
        @errors = []
      end

      def process
        raise(
          NotImplementedError,
          "#process is not implemented for #{self.class}"
        )
      end

      private

      attr_reader :user

      def update_fbo_migration
        begin_migration_status_change
        yield
      rescue FboMigration::Error => e
        @errors << e
        ErrorLog.create(
          location: "#{self.class.name}#process",
          message: error_message(e),
          data: {
            user_id: user&.id,
            from_account_id: from_account&.id,
            to_account_id: to_account&.id
          },
          source: from_account
        )
      ensure
        complete_migration_status_change
      end

      def begin_migration_status_change
        unless user.fbo_pending_migration&.opt_in_complete?
          raise FboMigration::Error,
                "User #{user.id} has not opted-in to FBO migration"
        end
        user.fbo_pending_migration.update!(status: beginning_status)
      end

      def complete_migration_status_change
        if errors.blank?
          user.fbo_pending_migration.update(status: success_status)
        else
          ErrorLog.create(
            location: "#{self.class}#complete_migration_status_change",
            message: "#{self.class} encountered an error during migration",
            data: {
              errors: errors
            }
          )
          [user, *user.partners].each do |p|
            p.fbo_pending_migration&.update(status: self.class::ERROR_STATUS)
          end
        end
      end

      def beginning_status
        self.class::BEGINNING_STATUS
      end

      def success_status
        self.class::SUCCESS_STATUS
      end
    end
  end
end
