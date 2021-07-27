module FboMigration
  module Migrators
    class Base
      attr_reader :from_account, :to_account, :errors

      def initialize(user: nil, from_account: nil, to_account: nil)
        @user = user
        @from_account = from_account || to_account.migrated_from
        @to_account = to_account || @from_account.migrated_to
        @errors = []
      end

      def migrate!
        raise(
          NotImplementedError,
          "#migrate! is not implemented for #{self.class}"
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
          location: "#{self.class.name}#migrate!",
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
        [user, *user.partners].each do |u|
          unless u.fbo_pending_migration&.opt_in_complete?
            raise FboMigration::Error,
                  "User #{u.id} has not opted-in to FBO migration"
          end
          u.fbo_pending_migration.update(status: self.class::BEGINNING_STATUS)
        end
      end

      def complete_migration_status_change
        if errors.blank?
          user.fbo_pending_migration.update(status: self.class::SUCCESS_STATUS)
          user.partners.each do |p|
            p.fbo_pending_migration.update(status: self.class::SUCCESS_STATUS)
          end
          true
        else
          [user, *user.partners].each do |p|
            p.fbo_pending_migration&.update(status: self.class::ERROR_STATUS)
          end
          false
        end
      end
    end
  end
end
