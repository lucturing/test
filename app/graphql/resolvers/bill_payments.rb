module Resolvers
  class BillPayments < BaseResolver
    argument :account_ids, [ID], required: false
    argument :limit, Integer, required: false
    argument :context,
             String,
             required: false,
             description:
               'The context to filter by. e.g. checkbook, billpay, associatable'
    type [Types::BillPaymentType], null: true

    def resolve(limit: nil, context: 'checkbook', account_ids: [])
      return ::BillPayment.none unless current_user

      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          account_ids.select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      base =
        if context == 'associatable'
          ::BillPayment.eligible_for_transaction_association.where(
            account_id: account_ids_to_query
          ).includes(:trans)
        else
          ::BillPayment.where(
            account_id: account_ids_to_query, context: context
          ).includes(:trans)
        end

      if limit
        # all pending and hold
        ids =
          base.where(tp_status: [nil, 'pending', 'hold', 'processing']).pluck(
            :id
          )

        # all sent that have no transaction yet (not cashed)
        ids <<
          base.where(tp_status: 'sent').map do |bp|
            bp.trans.present? ? nil : bp.id
          end.compact

        # Limited Historical
        limited_ids = []

        # Get ids of payments with a transaction (cashed)
        limited_ids <<
          base.where(tp_status: 'sent').map do |bp|
            bp.trans.present? ? bp.id : nil
          end
        # Get ids of payments that are canceled or errored
        limited_ids << base.where(tp_status: %w[canceled error]).pluck(:id)

        # Get ids of the newest LIMIT bill payments
        ids <<
          ::BillPayment.where(id: limited_ids.flatten.uniq).order(
            send_date: :desc
          ).limit(limit).pluck(:id)

        # Return bill payments for all the collected ids
        ::BillPayment.where(id: ids.flatten).order(send_date: :desc)
      else
        base
      end
    end
  end
end
