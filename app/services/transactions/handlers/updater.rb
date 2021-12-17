module Transactions
  module Handlers
    class Updater < Base
      attr_reader :tx, :data

      delegate :account, to: :tx

      def initialize(tx:, data:)
        @tx = tx
        @data = OpenStruct.new(data)
      end

      def process
        run_transfer_disbursements = false
        run_bill_payment_adjustments = false
        run_check_deposit_disbursements = false
        update_params =
          Presenters::BaseParamsFromTp.new.format(
            data: data,
            bank_client: tx.account.bank_client
          )

        return false if update_params[:amount_in_cents] == 0

        if matched_bill_payment
          update_params[:bill_payment_id] = matched_bill_payment&.id
        end

        if !tx.tp_billpay_payment_id && update_params[:tp_billpay_payment_id]
          update_params[:bill_payment_id] = matched_bill_payment&.id
          update_params[:goal_id] = goal&.id
          run_bill_payment_adjustments = true if goal
        elsif tx.tp_billpay_payment_id && !update_params[:tp_billpay_payment_id]
          log(
            "Tran ##{tx.id} attempt clear tp_billpay_payment_id from #{
              tx.tp_billpay_payment_id
            }",
            tx
          )
        elsif tx.tp_billpay_payment_id != update_params[:tp_billpay_payment_id]
          log(
            "Tran ##{tx.id} attempt to change tp_billpay_payment_id from #{
              tx.tp_billpay_payment_id
            } to #{update_params[:tp_billpay_payment_id]}",
            tx
          )
        end

        new_transfer_match =
          update_params[:tp_ach_id].present? ||
            update_params[:tp_book_id].present? ||
            update_params[:tp_check_id].present?
        tx_already_matched = tx.transfer_id.present?

        matched_transfer_is_different =
          if update_params[:tp_ach_id].present?
            update_params[:tp_ach_id] != tx.tp_ach_id
          elsif update_params[:tp_book_id]
            update_params[:tp_book_id] != tx.tp_book_id
          elsif update_params[:tp_check_id].present?
            update_params[:tp_check_id] != tx.tp_check_id
          else
            false
          end

        if !tx_already_matched && new_transfer_match
          update_params[:transfer_id] = matched_transfer&.id
          run_transfer_disbursements = true
        elsif tx_already_matched && !new_transfer_match
          if tx.tp_ach_id.present?
            log(
              "Tran ##{tx.id} attempt clear tp_ach_id from #{tx.tp_ach_id}",
              tx
            )
          elsif tx.check_id.present?
            log(
              "Tran ##{tx.id} attempt clear tp_check_id from #{tx.tp_check_id}",
              tx
            )
          else

          end
        elsif matched_transfer_is_different
          log(
            "Tran ##{tx.id} attempt to change tp_ach_id from #{tx.tp_ach_id} to #{
              update_params[:tp_ach_id]
            }",
            tx
          )
        end

        # TODO: Rejigger to use new fields from TP once RDC is alive
        # if !tx.tp_check_id && update_params[:tp_check_id]
        #   update_params[:check_deposit_id] = matched_check&.id
        #   update_params[:goal_id] = goal&.id
        #   run_check_deposit_disbursements = true
        # elsif tx.tp_check_id && !update_params[:tp_check_id]
        #   log(
        #     "Tran ##{tx.id} attempt clear tp_check_id from #{tx.tp_check_id}",
        #     tx
        #   )
        # elsif tx.tp_check_id != update_params[:tp_check_id]
        #   log(
        #     "Tran ##{tx.id} attempt to change tp_check_id from #{
        #       tx.tp_check_id
        #     } to #{update_params[:tp_check_id]}",
        #     tx
        #   )
        # end

        if tx.name_editor_id || tx.vendor_matcher_id ||
             update_params[:name] == tx.original_name
          update_params = update_params.except(:name)
        end

        # dont need to do the lookup every time
        if !tx.card_event_id
          update_params[:card_event_id] = matched_card_event&.id
        end

        update_params[:owner_id] = owner_id if tx.owner_id.blank?

        tx.update(update_params)

        if run_transfer_disbursements
          Transfers::Disburser.new(tx: tx).process
        elsif run_bill_payment_adjustments
          GoalAdjuster.new(tx: tx, goal: tx.goal).apply
        elsif run_check_deposit_disbursements
          CheckDeposits::Disburser.new(tx: tx).process
        end

        matched_bill_payment&.update(transaction_appeared_at: tx.occurred_at)
        tx
      end
    end
  end
end
