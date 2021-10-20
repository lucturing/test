module Transactions
  module Processors
    class Transfer
      attr_reader :tx, :category, :transfer

      def initialize(tx:, category: nil)
        @tx = tx
        @category =
          category ||
            tx.account.users.first&.categories&.find_by(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            )
        @transfer = tx.transfer
      end

      def process
        unless transfer && transfer.provider != ::Transfer::ZETA_BOOK_KEY &&
                 category
          return false
        end

        Fraud::SubmitTransactionJob.perform_later(transaction_id: tx.id)

        tx.update(
          category: tx.category_editor_id.present? ? tx.category : category,
          original_category: tx.category.name,
          name: tx.name_editor_id.present? ? tx.name : name,
          original_name: tx.name,
          description: description,
          original_description: tx.description,
          recurring_transfer_frequency: recurring_transfer_frequency
        )
      end

      def name
        if transfer.to_type == 'Counterparty'
          "sent funds to #{to_name}"
        elsif transfer.from_type == 'Counterparty'
          "added funds to #{to_name}"
        elsif transfer.internal_book?
          "moved #{transfer.amount_in_dollars_string} to #{to_name}"
        else
          "moved funds from #{from_name}"
        end
      end

      def description
        str =
          if transfer.creator.first_name.last == 's'
            "#{transfer.creator.first_name}'"
          else
            "#{transfer.creator.first_name}'s"
          end

        str += " #{recurring_transfer_frequency}" if transfer.recurring_transfer

        str += " transfer from #{from_name} to #{to_name}"
        str
      end

      def from_name
        if transfer.from_type == 'Counterparty'
          transfer.from.plaid_institution_name || transfer.from.name
        else
          transfer.from.nickname
        end
      end

      def to_name
        if transfer.to_type == 'Counterparty'
          cp = transfer.to
          cp.plaid_institution_name || cp.name
        else
          return 'Zeta' if transfer.disbursements.count > 1
          unless transfer.disbursements.present? && transfer.disbursements.one?
            return transfer.to.nickname
          end

          disb = transfer.disbursements.first

          if disb.effects.one? && disb.effects.first['to_type'] == 'Goal'
            goal = Goal.find_by(id: disb.effects.first['to_id'])
            return goal ? goal.nickname : transfer.to.nickname
          else
            return 'Zeta'
          end
          transfer.to.nickname
        end
      end

      def recurring_transfer_frequency
        if transfer.recurring_transfer.present?
          transfer.frequency.humanize.downcase
        end
      end
    end
  end
end
