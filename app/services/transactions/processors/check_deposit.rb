module Transactions
  module Processors
    class CheckDeposit
      attr_reader :tx, :category

      def initialize(tx:, category: nil)
        @tx = tx
        @category =
          category ||
            tx.account.users.first.categories.find_by(
              name: ::Transactions::Enricher::OTHER_INCOME_CAT_NAME
            )
      end

      def process
        unless tx.category_editor_id
          tx.update(category: category, original_category: category.name)
        end
        if tx.check_deposit&.memo && tx.notes.empty?
          tx.notes.create(body: tx.check_deposit.memo)
        end
      end
    end
  end
end
