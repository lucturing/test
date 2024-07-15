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
        @timeline ||=
          begin
            if items.any? { |item| item[:active].present? }
              items.map.with_index do |item, index|
                item.merge(position: index + 1, active: !!item[:active])
              end
            else
              active_index = items.rindex { |item| item[:timestamp].present? }
              items.map.with_index do |item, index|
                item.merge(position: index + 1, active: index == active_index)
              end
            end
          end
      end

      private

      def items
        case tran.transaction_type
        when Tran::CARD_TYPE
          if tran.pending?
            if tran.tp_ach_id.present?
              [tx_pending_item]
            else
              [card_swiped_item, tx_pending_item]
            end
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
        when Tran::TRANSFER_TYPE, Tran::BILLPAY_TYPE, Tran::PAYDAY_TYPE
          [xfer_processed_item, tx_posted_item, ach_hold_or_hold_released_item]
        when Tran::INTEREST_TYPE
          [
            {
              description: 'Zeta made you money',
              timestamp: tran.bank_timestamp || tran.occurred_at
            },
            tx_posted_item
          ]
        when Tran::FEE_TYPE
          if tran.transfer&.source&.code == Fee::CARD_REPLACEMENT_KEY
            [
              {
                description:
                  "#{tran.owner&.first_name || 'You'} replaced their card",
                timestamp: tran.bank_timestamp || tran.occurred_at
              },
              tx_posted_item
            ]
          elsif tran.transfer&.source&.code == Fee::CHECK_ISSUE_KEY
            [
              {
                description:
                  "#{tran.owner&.first_name || 'You'} mailed a check",
                timestamp: tran.bank_timestamp || tran.occurred_at
              },
              tx_posted_item
            ]
          else
            [
              {
                description: 'Zeta charged a fee',
                timestamp: tran.bank_timestamp || tran.occurred_at
              },
              tx_posted_item
            ]
          end
        else
          tran.pending? ? [tx_pending_item] : [tx_posted_item]
        end.compact
      end

      def card_swiped_item
        card_w_type = card&.virtual? ? 'virtual card' : 'card'
        {
          description:
            if creator_name
              "#{creator_name.possessive} #{card_w_type} swiped"
            else
              "#{card_w_type.capitalize} swiped"
            end,
          timestamp:
            tran.tran_events.minimum(:extended_timestamp) ||
              tran.bank_timestamp || tran.occurred_at
        }
      end

      def mrdc_submitted_item
        return unless check_deposit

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
            action = te.amount_in_cents.positive? ? 'released' : 'reversed'
            {
              description:
                "#{cents_to_dollars_string te.amount_in_cents} #{action}",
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

        {
          description: xfer_creation_description,
          timestamp: transfer.processed_at
        }
      end

      def ach_hold_or_hold_released_item
        return unless tran.subject_to_bank_hold?

        if tran.hold_type.present?
          {
            description: 'Bank hold will be released',
            timestamp:
              tran
                .hold_release_date
                .in_time_zone('Eastern Time (US & Canada)')
                .change(hour: 18, min: 0, sec: 0)
          }
        else
          {
            description: 'Bank hold released',
            timestamp: tran.hold_release_date
          }
        end
      end

      def tx_posted_item
        {
          description: 'Transaction posted',
          timestamp:
            tran.bank_timestamp || tran.transfer&.transaction_appeared_at ||
              tran.occurred_at,
          active:
            tran.subject_to_bank_hold? && tran.hold_type.present? ? true : nil
        }
      end

      def tx_pending_item
        { description: 'Transaction pending', timestamp: nil }
      end

      def xfer_creation_description
        if initiator.present?
          if transfer.context == 'paysomeone'
            case transfer.provider
            when Transfer::ACH_KEY
              "#{initiator} sent an ACH payment#{on_behalf_of}"
            when Transfer::WIRE_KEY
              "#{initiator} sent a wire payment#{on_behalf_of}"
            when Transfer::CHECK_ISSUE_KEY
              "#{initiator} mailed a check#{on_behalf_of}"
            else
              "#{initiator} sent a payment#{on_behalf_of}"
            end
          else
            "#{initiator} initiated a transfer#{on_behalf_of}"
          end
        else
          if transfer.context == 'paysomeone'
            case transfer.provider
            when Transfer::ACH_KEY
              'ACH payment sent'
            when Transfer::WIRE_KEY
              'Wire payment sent'
            when Transfer::CHECK_ISSUE_KEY
              'Check mailed'
            else
              'Payment sent'
            end
          else
            'Transfer initiated'
          end
        end
      end

      def initiator
        if transfer&.recurring_transfer_id || transfer&.zeta_pay?
          'Zeta'
        else
          creator_name
        end
      end

      def on_behalf_of
        return '' if transfer&.zeta_pay?
        " for #{creator_name}" if initiator == 'Zeta'
      end

      def creator_name
        case tran.transaction_type
        when Tran::CARD_TYPE
          card&.companion? ? card.companion.first_name : card&.user&.first_name
        when Tran::CHECK_DEPOSIT_TYPE
          check_deposit&.creator&.first_name
        when Tran::TRANSFER_TYPE
          transfer&.creator&.first_name
        else
          tran.owner&.first_name
        end
      end
    end
  end
end
