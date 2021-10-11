module Mutations
  class CreateBillPayment < BaseMutation
    description 'Creates a bill payment from the checkbook'

    argument :bill_counterparty_id, ID, required: true
    argument :amount_in_cents, Int, required: true
    argument :send_date, String, required: true
    argument :memo, String, required: false
    argument :context, String, required: false

    # use account_id OR from_id + from_type
    # @todo: Check in June for Deprecation of #account_id
    argument :account_id, ID, required: false
    argument :from_id, ID, required: false
    argument :from_type, String, required: false

    field :bill_payment, Types::BillPaymentType, null: true
    field :send_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_id: nil,
      amount_in_cents:,
      bill_counterparty_id:,
      context: 'checkbook',
      from_id: nil,
      from_type: nil,
      memo: nil,
      send_date:
    )
      unless current_user
        return(
          OpenStruct.new(
            bill_payment: nil,
            send_status: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      from =
        if account_id
          current_user.accounts.find_by(id: account_id)
        elsif from_type && from_id
          if from_type == 'Goal'
            Goal.find_by(
              creator: [current_user, current_user&.partner].compact,
              id: from_id
            )
          elsif from_type == 'Account'
            current_user.accounts.find_by(id: from_id)
          end
        end

      unless from
        field = account_id ? 'account_id' : 'from_id'
        return(
          OpenStruct.new(
            bill_payment: nil,
            send_status: nil,
            errors: [
              error_response(
                field,
                "aSorry, we're having trouble scheduling this payment. If the problem persists, please reach out to your concierge."
              )
            ]
          )
        )
      end

      account = from.is_a?(Account) ? from : from&.main_account
      bcp =
        BillCounterparty.find_by(
          id: bill_counterparty_id,
          creator: account.users
        )
      unless bcp
        return(
          OpenStruct.new(
            bill_payment: nil,
            send_status: nil,
            errors: [
              error_response(
                'bill_counterparty_id',
                "Sorry, we're having trouble scheduling this payment. If the problem persists, please reach out to your concierge."
              )
            ]
          )
        )
      end

      creator = BillPayments::Creator.new
      bill_payment =
        creator.create(
          user: current_user,
          account: account,
          from: from,
          params: {
            amount_in_cents: amount_in_cents,
            memo: memo,
            send_date: Date.parse(send_date),
            bill_counterparty: bcp,
            context: context
          }
        )

      if bill_payment && bill_payment.persisted? && creator.errors.empty?
        log_event(
          name: 'bill-payment-created',
          source: 'Mutations::CreateBillPayment',
          data: {
            id: bill_payment.id
          }
        )
        if bill_payment.context == PaySomeone::Query::CONTEXT
          ActivityEvent.create(
            user: bill_payment.creator,
            event: Activity::PaySomeone::Sent::EVENT,
            meta: {
              id: bill_payment.id,
              source_type: 'billpay'
            }
          )
        end
        send_status =
          if bill_payment.tp_id.present? &&
               bill_payment.send_date == Date.current
            'sent'
          else
            'scheduled'
          end
        OpenStruct.new(
          bill_payment: bill_payment,
          send_status: send_status,
          errors: []
        )
      else
        log_event(
          name: 'bill-payment-creation-failed',
          source: 'Mutations::CreateBillPayment',
          data: {
            errors: creator.errors.flatten
          }
        )
        OpenStruct.new(
          bill_payment: nil,
          send_status: nil,
          errors:
            creator
              .errors
              .flatten
              .map { |e| error_response(e[:field], e[:error]) }
        )
      end
    end
  end
end
