module Transactions
  module Processors
    class InternalAdjustment
      attr_reader :tx, :category, :transfer, :ia

      def initialize(tx:, category: nil)
        @tx = tx
        @category =
          category ||
            tx.account.team.new_or_existing_category(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            )
        @transfer = tx.transfer
        @ia = @transfer.source
      end

      def process
        return false unless transfer && ia && ia.is_a?(InternalAdjustment)

        tx.update(
          category: tx.category_editor_id.present? ? tx.category : category,
          original_category:
            if tx.original_category.present?
              tx.original_category
            else
              tx.category.name
            end,
          name: tx.name_editor_id.present? ? tx.name : name,
          name_is_stable: true,
          original_name: tx.name,
          description: description,
          original_description:
            if tx.original_description.present?
              tx.original_description
            else
              tx.description
            end
        )
      end

      def name
        if tx.credit?
          'Deposit from Zeta'
        elsif tx.debit?
          'Withdrawal from Zeta'
        end
      end

      def description
        return 'Deposit from adjustment' if tx.credit?

        str =
          if transfer.creator.first_name.last == 's'
            "#{transfer.creator.first_name}'"
          else
            "#{transfer.creator.first_name}'s"
          end

        if ia.code == Fee::WIRE_KEY
          return "Wire fee from #{str} wire"
        elsif ia.code == Fee::CHECK_ISSUE_KEY
          return "Check issue fee from #{str} check"
        else
          return ''
        end
      end
    end
  end
end
