module Mutations
  class EditBillPayment < BaseMutation
    description 'Edits a bill and updates any pending and future bill payments'

    argument :id, ID, required: true, description: 'The ID of the bill payment'
    argument :amount_in_cents,
             Integer,
             required: false,
             description: 'The updated amount of the bill payment'
    argument :due_date,
             GraphQL::Types::ISO8601Date,
             required: false,
             description: 'The updated due date of the bill payment'
    argument :name, String, required: false
    argument :notes, String, required: false
    argument :split_data,
             String,
             required: false,
             description:
               '[DEPRECATED] Formerly, a JSON string of an array of objects specifying the split schema'
    argument :status, Types::Enum::BillPaymentStatusType, required: false

    field :bill_payment, Types::BillPaymentType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      amount_in_cents: nil,
      due_date: nil,
      status: nil,
      notes: nil,
      split_data: nil,
      name: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      pmt = BillPayment.find_by(id:, bill_id: current_user.bills.pluck(:id))

      unless pmt
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      editor =
        ::BillPayments::Editor.new(
          bill_payment: pmt,
          editor: current_user,
          amount_in_cents:,
          due_date:,
          status:,
          name:,
          memo: notes
        )
      editor.process

      if editor.errors.present?
        log_event(
          name: 'bill-payment-failed',
          source: 'Mutations::EditBillPayment',
          data: {
            id:,
            amount_in_cents:
          }
        )

        return(
          OpenStruct.new(
            bill_payment: nil,
            errors:
              editor.errors.map { |e| error_response(e[:field], e[:error]) }
          )
        )
      end

      log_event(
        name: 'bill-payment-edited',
        source: 'Mutations::EditBillPayment',
        data: {
          id:,
          amount_in_cents:
        }
      )
      OpenStruct.new(bill_payment: pmt, errors: [])
    end
  end
end
