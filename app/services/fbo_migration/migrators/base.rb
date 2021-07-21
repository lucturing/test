module FboMigration
  module Migrators
    class Base
      attr_reader :from_account, :to_account

      def initialize(user:, from_account:)
        @user = user
        @from_account = from_account
        @to_account = from_account.migrated_to
      end

      def migrate!
        raise(
          NotImplementedError,
          "#migrate! is not implemented for #{self.class}"
        )
      end

      private

      attr_reader :user
    end
  end
end
