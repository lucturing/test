module Transfers
  module Disbursers
    class General
      attr_reader :tx

      delegate :transfer, to: :tx

      delegate :disbursements,
               :from,
               :to,
               :from_type,
               :to_type,
               :from_id,
               :to_id,
               :amount_in_cents,
               :account,
               :astra_deposit?,
               to: :transfer

      def initialize(tx:)
        @tx = tx
      end

      def process
        if disbursements.present?
          disbursements.map { |disbursement| handle_disbursement(disbursement) }
        else
          handle_direct
        end
      end

      def child_base_attributes
        {
          occurred_at: tx.occurred_at,
          display_date: tx.display_date,
          processed_data_at: Time.current,
          code: 'subaccount_disbursement',
          account: tx.account,
          original_category: 'transfer',
          category:
            transfer.account&.team&.new_or_existing_category(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            ),
          pending: true,
          scheduled_settlement_at:
            transfer.scheduled_settlement || transfer.completion_estimate,
          parent: tx,
          transfer_id: tx.transfer_id
        }
      end

      # For transfers without multiple disbursement locations
      def handle_direct
        if ([to_type, from_type] & %w[Goal Subaccount BillReserve]).blank?
          return
        end

        direction =
          if from_type.in?(%w[Goal Subaccount BillReserve])
            Namers::Transfers::Base::DIRECTIONS[:outgoing]
          else
            Namers::Transfers::Base::DIRECTIONS[:incoming]
          end
        target =
          if direction == Namers::Transfers::Base::DIRECTIONS[:incoming]
            to
          else
            from
          end
        return unless account.subaccounts.active.find_by(id: target.id).present?

        amt =
          if direction == Namers::Transfers::Base::DIRECTIONS[:incoming]
            amount_in_cents
          else
            -amount_in_cents
          end

        astra_deposit_fee =
          if astra_deposit?
            fee =
              InternalAdjustments::ChargeCreator.new(source: transfer)
                .chargable_amount
          else
            0
          end
        adjusted_amt = astra_deposit? ? amt - astra_deposit_fee : amt

        return if tx.children.where(account: target).exists?
        name =
          Namers::Transfer.new(
            source:
              Transfer.new(
                from: from,
                to: to,
                amount_in_cents: adjusted_amt,
                provider: transfer.provider
              )
          ).name
        child =
          Tran.create(
            child_base_attributes.merge(
              name: name,
              description: name,
              amount_in_cents: adjusted_amt,
              subaccount: target
            )
          )

        if transfer.ach_pull?
          # for ACH Debit (funds coming in) the transaction is applied but a hold is put on the funds
          # for 2 days. Hold should release then. In the instance we're behind and the
          # scheduled settlement already occurred, immediately disburse
          if transfer.scheduled_settlement.present?
            if transfer.scheduled_settlement.before?(Time.current)
              Transactions::HoldReleaser.new(tx: child).process
            end
          else
            # sometimes theres no scheduled settlement b/c weird shit happens when a xfer is
            # processed over a weekend or holiday. try and get it.
            settlement = transfer.upstream_data&.scheduled_settlement
            if settlement.present?
              transfer.update(scheduled_settlement: settlement)
              if transfer.scheduled_settlement.before?(Time.current)
                Transactions::HoldReleaser.new(tx: child).process
              end
            end
          end
        else
          # for ACH Credit (funds going out) when the transaction shows up, the funds are accounted
          # for in the balance reduction, so immediately apply.
          Transactions::HoldReleaser.new(tx: child).process
        end
      end

      # Some transfers arent direct from to to target, they have multiple
      # disbursements, each to a different target
      # This currently is only used for credits - only counterparty pull transfers
      # can have multiple disbursements
      def handle_disbursement(disbursement)
        return if disbursement.processed_at

        disbursement.effects.map do |effect|
          unless effect &&
                   effect['to_type'].in?(%w[Goal BillReserve Subaccount])
            next
          end
          subaccount =
            tx.account.subaccounts.active.find_by(id: effect['to_id'])
          next unless subaccount

          name =
            Namers::Transfer.new(
              source:
                Transfer.new(
                  from: from,
                  to: subaccount,
                  amount_in_cents: effect['amount_in_cents'] || amount_in_cents,
                  provider: 'zeta_book'
                )
            ).name

          child =
            Tran.create(
              child_base_attributes.merge(
                name: name,
                description: name,
                amount_in_cents: effect['amount_in_cents'],
                subaccount: subaccount
              )
            )

          # instant release b/c of fbo it doesnt appear till after the hold is applied.
          Transactions::HoldReleaser.new(tx: child).process
        end
        disbursement.update(processed_at: Time.current)
      end
    end
  end
end
