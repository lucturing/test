module Transactions
  module Processors
    class CheckDeposit
      attr_reader :tx, :category

      delegate :check_deposit, to: :tx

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
          tx.category = category
          tx.original_category = category.name unless tx.original_category
        end

        unless tx.name_editor_id
          tx.name = check_deposit.derived_transaction_name
        end
        tx.owner_id = check_deposit.creator_id

        td.save

        if tx.check_deposit&.memo && tx.notes.empty?
          tx.notes.create(body: tx.check_deposit.memo)
        end
        check_deposit.update_release_status
      end
    end
  end
end
