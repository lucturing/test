module TranEvents
  module Processors
    class Clearance
      attr_reader :tran_event, :data

      def initialize(tran_event:, data:)
        @tran_event = tran_event
        @data = data
      end

      def tx
        @tx ||= Tran.pending.find_by(external_trace_id: tran_event.trace_id)
      end

      def card_event
        @card_event ||= CardEvent.find_by(trace_id: tran_event.trace_id)
      end

      def process
        return nil if tran_event.processed_at.present?
        unless tx
          if card_event&.auto_clear?
            @tx =
              Transactions::Upserter.new(
                account: tran_event.account,
                data: data
              ).process
          end
        end

        unless tx
          # Some transactions have a trace id, but no holds and hold_release transactions
          # that came before it. In this case, we create the transaction at this step and
          # rely on unique index of Tran#external_trace_id to prevent duplicates. The
          # data at this stage is its final form, and the previous stage processors need
          # to know to not overwrite the tx information so as to preserve the final stage.
          @tx =
            begin
              Transactions::Handlers::Creator.new(
                data: data,
                account: tran_event.account
              ).process
            rescue ActiveRecord::RecordNotUnique
              return nil
            end

          unless tx
            ErrorLog.create(
              source: tran_event,
              location: "#{self.class}#process",
              message:
                'Could not handle clearance for TranEvent - root tx doesnt exist',
              data: {
                tran_event_id: tran_event&.id
              }
            )
            return nil
          end
        end

        tx.update(
          tp_id: tran_event.external_id,
          tp_type: tran_event.external_type,
          account_balance_in_cents: tran_event.account_balance_in_cents,
          pending: false
        )

        update_tx_amount if tran_event.amount_in_cents != tx.amount_in_cents

        tran_event.update(processed_at: Time.current, tran: tx)

        tx
      end

      def update_tx_amount
        if tx.goal && tx.goal.active?
          # the tx has been applied to a goal, and the goal is still active
          # we need to make the ledger whole for the amount difference
          adjuster = Transactions::GoalAdjuster.new(tx: tx, goal: tx.goal)
          adjuster.revert(allow_credit: true)

          tx.update(amount_in_cents: tran_event.amount_in_cents)

          adjuster.apply(allow_credit: true)
        elsif tx.bill_payment
          # the tx has been applied to a bill payment
          # Right now this doesnt need to do anything, but in future
          # states where reserve is a subaccount, this will need to
          # do a subaccount adjustment like we do for goals
        else
          tx.update(amount_in_cents: tran_event.amount_in_cents)
        end
      end
    end
  end
end
