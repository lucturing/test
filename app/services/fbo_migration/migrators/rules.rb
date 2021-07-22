module FboMigration
  module Migrators
    class Rules < Base
      def migrate!
        from_account
          .rules
          .where.not("account_ids @> '{#{to_account.id}}'")
          .update_all(
            "account_ids = array_append(account_ids, '#{to_account.id}')"
          )
        success?
      end

      private

      def success?
        from_account.rules.pluck(:id) == to_account.reload.rules.pluck(:id)
      end
    end
  end
end
