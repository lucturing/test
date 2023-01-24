module Transfers
  module Handlers
    class InternalBook < Base
      include ApplicationHelper
      attr_reader :from_tx, :to_tx
      delegate :include_full_available_account_balance?, to: :transfer

      def validate_transfer
        unless from_has_funds
          cancel!(msg: 'insufficient funds', nsf: true)
          raise InsufficientGoalFundsError.new(
                  "#{from.nickname} balance is #{
                    cents_to_dollars_string(from_balance_in_cents)
                  }, and not enough for this transfer."
                )
        end
        unless from.can_transfer_to?(to)
          cancel!(msg: 'invalid transfer targets')
          raise FailedTransferError.new(
                  "#{from.class} #{from.id} and #{to.class} #{
                    to.id
                  } cannot transfer"
                )
        end
      end

      # For Goal -> Checking: adjust goal ledger for the debit, the credit is auto-available from reducing savings goals
      # For Checking -> Goal: adjust goal ledger for the credit, the debit is auto-tracked from increasing savings goals
      def process
        validate_transfer
        create_trans
        debit_from_goal if from.is_a?(Subaccount)
        credit_to_goal if to.is_a?(Subaccount)
        transfer.update(
          status: 'sent',
          processed_at: Time.now.utc,
          transaction_appeared_at: Time.now.utc
        )
        transfer
          .account
          .owners
          .where.not(id: transfer.creator_id)
          .map do |partner|
            ActivityEvent.create(
              event: Activity::Transfers::BookProcessed::EVENT,
              user: partner,
              meta: {
                id: transfer.id,
                async: true
              }
            )
          end
        transfer
      end

      def from_has_funds
        from_balance_in_cents >= amount_in_cents
      end

      def from_balance_in_cents
        @from_balance_in_cents ||=
          if from.is_a?(Account)
            bal_presenter = Accounts::BalancePresenter.new(account: from)

            # if include_full_available_account_balance?
            # bal_presenter.checking_balance
            # else
            bal_presenter.available_checking_balance
            # end
          elsif from.is_a?(Subaccount)
            from.balance_in_cents
          else
            0
          end
      end

      def cleanup_objects
        from_tx.destroy if from_tx.persisted?
        to_tx.destroy if to_tx.persisted?
        debit_from_goal.destroy if debit_from_goal&.persisted?
        transfer.cancel!
      end

      def debit_from_goal
        return nil unless from.is_a? Subaccount
        return @debit_from_goal if @debit_from_goal
        @debit_from_goal =
          from.ledger_items.create(
            debit_amount_in_cents: amount_in_cents.abs,
            source: from_tx,
            ending_balance_in_cents:
              from.balance_in_cents - amount_in_cents.abs,
            originated_from: 'Transfers::Handlers::InternalBook#debit_from_goal'
          )
        unless @debit_from_goal.persisted?
          cleanup_objects
          raise FailedTransferError.new(
                  "#{from.class} #{from.id} was unable to be transferred from"
                )
        end
        @debit_from_goal
      end

      def credit_to_goal
        return nil unless to.is_a? Subaccount
        return @credit_to_goal if @credit_to_goal
        @credit_to_goal =
          to.ledger_items.create(
            credit_amount_in_cents: amount_in_cents.abs,
            source: to_tx,
            ending_balance_in_cents: to.balance_in_cents + amount_in_cents.abs,
            originated_from: 'Transfers::Handlers::InternalBook#credit_to_goal'
          )
        unless @credit_to_goal.persisted?
          cleanup_objects
          raise FailedTransferError.new(
                  "#{to.class} #{to.id} was unable to be transferred to"
                )
        end
        @credit_to_goal
      end

      def create_trans
        namer = Namers::Transfer.new(source: transfer)
        name = namer.name

        from_args = {
          occurred_at: Time.current,
          processed_data_at: Time.current,
          transfer: transfer,
          code: 'book',
          name: name,
          description: name,
          owner: transfer.creator,
          account: from.is_a?(Account) ? from : to,
          amount_in_cents: amount_in_cents * -1,
          original_category: 'transfer',
          category:
            transfer.account&.team&.new_or_existing_category(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            ),
          recurring_transfer_frequency: namer.recurring_transfer_frequency,
          zeta_ownership: transfer.recurring_transfer_id.present? # if zeta did it from recurring, we own it
        }
        to_args = from_args.merge(amount_in_cents: amount_in_cents)

        if from.is_a?(Subaccount) && to.is_a?(Subaccount)
          @from_tx =
            Tran.create(
              from_args.merge(
                account: from.creator.accounts.first,
                subaccount: from
              )
            )
          @to_tx =
            Tran.create(
              to_args.merge(
                subaccount: to,
                account: from.creator.accounts.first
              )
            )
        elsif from.is_a?(Account) && to.is_a?(Subaccount)
          @from_tx = Tran.create(from_args) # account doesnt link to goal
          @to_tx = Tran.create(to_args.merge(subaccount: to))
        elsif from.is_a?(Subaccount) && to.is_a?(Account)
          @from_tx = Tran.create(from_args.merge(subaccount: from))
          @to_tx = Tran.create(to_args) # account doesnt link to goal
        end
      end
    end
  end
end
