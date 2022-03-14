module Transactions
  module StatusTimeline
    #  This class determines the user-facing "steps" a transaction is expected to go through
    class Deriver
      include ApplicationHelper
      attr_reader :tran
      delegate :transfer, :check_deposit, :card, to: :tran

      def initialize(tran:)
        @tran = tran
      end

      def timeline
        items.compact
      end

      private

      def items
        case tran.transaction_type
        when Tran::CARD_TYPE
          if tran.pending?
            [card_swiped_item, tx_pending_item]
          else
            [card_swiped_item, tx_posted_item]
          end
        when Tran::CHECK_DEPOSIT_TYPE
          case check_deposit.reload.derived_release_status
          when 'completed'
            [mrdc_submitted_item, *mrdc_releases]
          else
            [mrdc_submitted_item, *mrdc_releases, mrdc_remaining_item]
          end
        when Tran::TRANSFER_TYPE
          [xfer_processed_item, tx_posted_item]
        when Tran::INTEREST_TYPE
          [
            {
              description: 'Zeta made you money',
              timestamp: tran.bank_timestamp || tran.occurred_at
            },
            tx_posted_item
          ]
        when Tran::FEE_TYPE
          [
            {
              description: 'Zeta charged a fee',
              timestamp: tran.bank_timestamp || tran.occurred_at
            },
            tx_posted_item
          ]
        else
          tran.pending? ? [tx_pending_item] : [tx_posted_item]
        end
      end

      def card_swiped_item
        card_w_type = card&.virtual? ? 'virtual card' : 'card'
        {
          description:
            if tran.owner&.first_name
              "#{tran.owner.first_name.possessive} #{card_w_type} swiped"
            else
              "#{card_w_type.capitalize} swiped"
            end,
          timestamp:
            tran
              .tran_events
              .order(extended_timestamp: :asc)
              .first
              &.extended_timestamp || tran.bank_timestamp
        }
      end

      def mrdc_submitted_item
        return unless check_deposit

        creator_name = check_deposit&.creator&.first_name
        {
          description:
            if creator_name
              "#{creator_name} deposited a check"
            else
              'Check deposited'
            end,
          timestamp: check_deposit.submitted_at
        }
      end

      def mrdc_releases
        return unless check_deposit

        check_deposit
          .tran_events
          .order(extended_timestamp: :asc)
          .map do |te|
            {
              description:
                "#{cents_to_dollars_string te.amount_in_cents} released",
              timestamp: te.extended_timestamp
            }
          end
      end

      def mrdc_remaining_item
        return unless check_deposit

        remaining =
          check_deposit.amount_in_cents -
            check_deposit.tran_events.sum(&:amount_in_cents)
        return nil if remaining <= 0

        {
          description:
            "#{cents_to_dollars_string remaining} still on bank hold",
          timestamp: nil
        }
      end

      def xfer_processed_item
        return unless transfer
        creator_name = transfer&.creator&.first_name
        {
          description:
            if creator_name
              "#{creator_name} initiated a transfer"
            else
              'Transfer initiated'
            end,
          timestamp: transfer.processed_at
        }
      end

      def tx_posted_item
        {
          description: 'Transaction posted',
          timestamp: tran.bank_timestamp || tran.occurred_at
        }
      end

      def tx_pending_item
        { description: 'Transaction pending', timestamp: nil }
      end
    end
  end
end
