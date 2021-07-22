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
    end
  end
end
