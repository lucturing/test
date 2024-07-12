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

      def owner
        if is_user_attributable_zeta_fee_charge?
          if matched_transfer.source&.source&.respond_to?(:creator)
            matched_transfer.source&.source&.creator
          elsif matched_transfer.source&.source&.respond_to?(:user)
            matched_transfer.source&.source&.user
          end
        elsif matched_transfer.present? && matched_transfer.creator.is_a?(User)
          matched_transfer.creator
        elsif matched_card.present?
          # if its a companion card, return the companion id. if not, the owner id
          matched_card.companion || matched_card.user
        elsif matched_check.present?
          matched_check.creator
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
