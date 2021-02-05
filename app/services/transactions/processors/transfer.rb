module Transactions
  module Processors
    class Transfer
      attr_reader :tx, :category, :transfer

      def initialize(tx:, category: nil)
        @tx = tx
        @category =
          category ||
            tx.account.users.first.categories.find_by(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            )
        @transfer = tx.transfer
      end

      def process
        unless transfer && transfer.transfer_type != :book && category
          return false
        end
        tx.update(
          category: tx.category_editor_id.present? ? tx.category : category,
          original_category: tx.category.name,
          name: tx.name_editor_id.present? ? tx.name : name,
          original_name: tx.name,
          description: description,
          original_description: tx.description
        )
      end

      def name
        if transfer.from_type == 'Counterparty'
          "Deposit to #{to_name}"
        else
          "Withdrawal from #{from_name}"
        end
      end

      def from_name
        if transfer.from_type == 'Counterparty'
          transfer.from.plaid_institution_name
        else
          transfer.from.nickname
        end
      end

      def to_name
        return 'Zeta' if transfer.disbursements.length > 0
        if transfer.to_type == 'Counterparty'
          transfer.to.plaid_institution_name
        else
          transfer.to.nickname
        end
      end

      def description
        str =
          if transfer.creator.first_name.last == 's'
            "#{transfer.creator.first_name}'"
          else
            "#{transfer.creator.first_name}'s"
          end

        if transfer.recurring_transfer
          str += " #{transfer.frequency.humanize.downcase}"
        end

        str += " transfer from #{from_name} to #{to_name}"
        str
      end
    end
  end
end
