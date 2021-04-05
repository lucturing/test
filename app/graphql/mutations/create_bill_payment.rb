module Mutations
  class CreateBillPayment < BaseMutation
    description 'Creates a bill payment from the checkbook'

    argument :bill_counterparty_id, ID, required: true
    argument :account_id, ID, required: true
    argument :amount_in_cents, Int, required: true
    argument :send_date, String, required: true
    argument :memo, String, required: false
    argument :context, String, required: false

    field :bill_payment, Types::BillPaymentType, null: true
    field :send_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      bill_counterparty_id:,
      account_id:,
      amount_in_cents:,
      send_date:,
      memo: nil,
      context: 'checkbook'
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

      unless account = current_user.accounts.find_by(id: account_id)
        return(
          OpenStruct.new(
            bill_payment: nil,
            send_status: nil,
            errors: [error_response('account_id', 'could not be found')]
          )
        )
      end

      unless bcp =
               BillCounterparty.find_by(
                 id: bill_counterparty_id, account_id: account.id
               )
        return(
          OpenStruct.new(
            bill_payment: nil,
            send_status: nil,
            errors: [
              error_response('bill_counterparty_id', 'could not be found')
            ]
          )
        )
      end

      creator = BillPayments::Creator.new
      bill_payment =
        creator.create(
          user: current_user,
          account: account,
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
          data: { id: bill_payment.id }
        )
        send_status =
          if bill_payment.tp_id.present? && bill_payment.send_date == Date.today
            'sent'
          else
            'scheduled'
          end
        OpenStruct.new(
          bill_payment: bill_payment, send_status: send_status, errors: []
        )
      else
        log_event(
          name: 'bill-payment-creation-failed',
          source: 'Mutations::CreateBillPayment',
          data: { errors: creator.errors.flatten }
        )
        OpenStruct.new(
          bill_payment: nil,
          send_status: nil,
          errors:
            creator.errors.flatten.map do |e|
              error_response(e[:field], e[:error])
            end
        )
      end
    end
  end
end
