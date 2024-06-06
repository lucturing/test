module Transactions
  module Handlers
    class Base
      def log(msg, tx)
        ErrorLog.create(
          source: tx,
          message: msg,
          location: "#{self.class.name}#process"
        )
      end

      def matched_transfer
        @matched_transfer ||=
          if data.ach_id || data&.trace_id&.starts_with?('ach_')
            Transfer.find_by(
              tp_id:
                if data&.trace_id&.starts_with?('ach_')
                  data.trace_id
                else
                  data.ach_id
                end
            )
          elsif data.book_id
            Transfer.find_by(tp_id: data.book_id)
          elsif data.wire_id
            Transfer.find_by(tp_id: data.wire_id)
          elsif data.issued_check_id
            Transfer.find_by(tp_id: data.issued_check_id)
          elsif Transactions::Matchers::AstraTransfer.match?(data)
            Transactions::Matchers::AstraTransfer.new(
              data: data,
              account: account
            ).transfer
          else
            nil
          end
      end

      def matched_check
        return nil unless data.check_id
        @matched_check ||=
          data.check_id ? CheckDeposit.find_by(tp_id: data.check_id) : nil
      end

      def matched_card
        return nil unless data.card_id
        @matched_card ||= Card.find_by(tp_id: data.card_id)
      end

      def is_user_attributable_zeta_fee_charge?
        matched_transfer.present? &&
          matched_transfer.from_internal_adjustment? &&
          matched_transfer.source.code&.in?(Fee::USER_ATTRIBUTABLE_FEES)
      end

      def owner_id
        if is_user_attributable_zeta_fee_charge?
          if matched_transfer.source&.source&.respond_to?(:creator_id)
            matched_transfer.source&.source&.creator_id
          elsif matched_transfer.source&.source&.respond_to?(:user_id)
            matched_transfer.source&.source&.user_id
          end
        elsif matched_transfer.present? && matched_transfer.creator.is_a?(User)
          matched_transfer.creator_id
        elsif matched_card.present?
          matched_card.user&.id
        elsif matched_check.present?
          matched_check.creator_id
        end
      end

      # don't match Transfers. They all get run through the Disburser, both
      # direct and multi-disbursement which always spawns a child transaction
      def goal
        if matched_check && matched_check.to.is_a?(Subaccount)
          matched_check.to
        else
          nil
        end
      end

      def matched_incoming_ach_datum
        @matched_incoming_ach_datum ||=
          IncomingAchDatum.find_by(original_transaction_id: data.id)
      end
    end
  end
end
