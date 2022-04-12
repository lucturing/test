module Mutations
  class EditBillPayment < BaseMutation
    description 'Edits a bill and updates any pending and future bill payments'

    argument :id, ID, required: true, description: 'The ID of the bill payment'
    argument :amount_in_cents,
             Integer,
             required: false,
             description: 'The updated amount of the bill payment'
    argument :name, String, required: false
    argument :notes, String, required: false
    argument :split_data,
             String,
             required: false,
             description:
               'A JSON string of an array of objects specifying the split schema'

    field :bill_payment, Types::BillPaymentType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      amount_in_cents: nil,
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

      pmt = BillPayment.find_by(id: id, bill_id: current_user.bills.map(&:id))

      unless pmt
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if amount_in_cents != nil && amount_in_cents.to_i == 0
        return(
          OpenStruct.new(
            bill_payment: nil,
            errors: [
              error_response('amount_in_cents', 'Must be a positive amount')
            ]
          )
        )
      end

      if amount_in_cents
        unless pmt.editable?
          return(
            OpenStruct.new(
              bill_payment: nil,
              errors: [error_response('id', 'Can no longer be edited')]
            )
          )
        end
        pmt.update_amount_and_reissue(
          amount_in_cents: amount_in_cents,
          user_edited: true
        )
        if pmt.errors.present?
          return OpenStruct.new(bill_payment: nil, errors: model_errors(pmt))
        end
      end

      pmt.memo = notes unless notes.nil?

      if pmt.bill
        pmt.bill.name = name if name != nil
        pmt.bill.notes = notes unless notes.nil?
        if split_data && split_data.length > 0
          pmt.bill.split_data = JSON.parse(split_data)
        end

        pmt.bill.save
      end

      if pmt.save
        log_event(
          name: 'bill-payment-edited',
          source: 'Mutations::EditBillPayment',
          data: {
            id: id,
            amount_in_cents: amount_in_cents
          }
        )
        OpenStruct.new(bill_payment: pmt, errors: [])
      else
        log_event(
          name: 'bill-payment-failed',
          source: 'Mutations::EditBillPayment',
          data: {
            id: id,
            amount_in_cents: amount_in_cents
          }
        )
        OpenStruct.new(
          bill_payment: pmt,
          errors: [error_response('id', 'could not be saved')]
        )
      end
    end
  end
end
