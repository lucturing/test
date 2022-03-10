module TranEvents
  module Processors
    class Clearance < Base
      attr_reader :tran_event, :data

      def initialize(tran_event:, data:)
        @tran_event = tran_event
        @data = OpenStruct.new(data)
      end

      def tx
        @tx ||= Tran.find_by(external_trace_id: tran_event.trace_id)
      end

      def process
        return nil if tran_event.processed_at.present?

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

        create_params =
          Transactions::Presenters::BaseParamsFromTp.new.format(
            data: data,
            bank_client: tx.account.bank_client
          )

        update_args = {
          tp_id: tran_event.external_id,
          tp_type: tran_event.external_type,
          account_balance_in_cents: tran_event.account_balance_in_cents,
          pending: false,
          description: create_params[:description],
          archived_at: nil,
          archived_reason: nil,
          posted_at: posted_at,
          charged_at: charged_at
        }

        update_args[:name] =
          if tx.name_editor_id || tx.vendor_matcher_id
            tx.name
          else
            create_params[:name]
          end

        unless tx.clearance_processed_at
          update_args[:clearance_processed_at] = Time.current
        end

        tx.update(update_args)

        update_tx_amount if clearance_amount != tx.amount_in_cents

        tran_event.update(processed_at: Time.current, tran: tx)

        tx
      end

      # sometimes something messed up happens where we have _multiple_ clearance events for
      # a single trace id. e.g. I go to an atm, i pull 400.00 + a 3.00 service fee. The ATM
      # approves the transaction, but only has 260.00 in it. it creates a tran event for -403.00
      # but then only disburses 260.00 to me, and then it deposits back 143.00 in the same trace id
      # the 143.00 is the 140.00 remainder + a service fee refund. Our transaction rollup SHOULD
      # reflect the sum of the clearance events, -403.00 + 143.00 yielding -260.00. This happens in _rare_
      # circumstances, but it does occur.
      def clearance_amount
        @clearance_amount ||=
          TranEvent
            .where(trace_id: tran_event.trace_id)
            .where.not(
              external_type: [HoldRelease::EXTERNAL_TYPE, Hold::EXTERNAL_TYPE]
            )
            .sum(:amount_in_cents)
      end

      def update_tx_amount
        if tx.goal && tx.goal.active?
          # the tx has been applied to a goal, and the goal is still active
          # we need to make the ledger whole for the amount difference
          adjuster = Transactions::GoalAdjuster.new(tx: tx, goal: tx.goal)
          adjuster.revert(allow_credit: true)

          tx.update(amount_in_cents: clearance_amount)

          adjuster.apply(allow_credit: true)
        elsif tx.bill_payment
          # the tx has been applied to a bill payment
          # Right now this doesnt need to do anything, but in future
          # states where reserve is a subaccount, this will need to
          # do a subaccount adjustment like we do for goals
        else
          tx.update(amount_in_cents: clearance_amount)
        end
      end
    end
  end
end
