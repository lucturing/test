module Mutations
  class EditBill < BaseMutation
    description 'Edits a bill and updates any pending and future bill payments'

    argument :id, ID, required: true
    argument :amount_in_cents, Integer, required: false
    argument :starts_on, GraphQL::Types::ISO8601Date, required: false
    argument :day_one, Integer, required: false
    argument :day_two, Integer, required: false
    argument :month_one, Integer, required: false
    argument :month_two, Integer, required: false
    argument :name, String, required: false
    argument :reserve_mode, Types::Enum::BillReserveModeType, required: false
    argument :notes, String, required: false
    argument :emoji,
             String,
             required: false,
             description: 'An unicode emoji representing the bill'
    argument :split_data,
             String,
             required: false,
             description:
               'A JSON string of an array of objects specifying the split schema'
    argument :amount_basis,
             Types::Enum::ExternalAccountPaymentBasisType,
             required: false,
             description:
               'The bill payment basis of the credit card balance - options are current, mininum, statement or other'
    argument :counterparty_id,
             ID,
             required: false,
             description:
               'The ID of a counterparty that will be used to autopay this bill'
    argument :autopay,
             Boolean,
             required: false,
             description:
               'Whether or not Zeta will send automatic payments for this bill'
    argument :from_id,
             ID,
             required: false,
             description:
               '[DEPRECATED] The ID of the account or subaccount to issue autopay payments from'
    argument :from_type,
             String,
             required: false,
             description:
               '[DEPRECATED] The type of the account or subaccount to issue autopay payments from'
    argument :bureau_vendor_id,
             ID,
             required: false,
             description: 'The ID of the bureau vendor of this bill merchant'
    argument :clear_bureau_vendor_id,
             Boolean,
             required: false,
             description: 'If you want to nullify the Bureau Vendor ID'

    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      bill = Bill.find_by(id:, account_id: current_user.accounts.pluck(:id))

      unless bill
        return(
          OpenStruct.new(
            bill: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if args[:amount_basis] == 'other' && args[:amount_in_cents].to_i <= 0
        return(
          OpenStruct.new(
            bill: nil,
            errors: [
              error_response(
                'amount_in_cents',
                'must be a positive amount in cents when choosing a custom amount'
              )
            ]
          )
        )
      end

      editor =
        Bills::Editor.new(bill:, data: args.to_h, user: current_user)
      editor.process

      if editor.errors.present?
        log_event(
          name: 'bill-editing-failed',
          source: 'Mutations::EditBill',
          data: {
            errors: editor.errors.flatten
          }
        )
        OpenStruct.new(
          bill: bill.reload,
          errors:
            editor
              .errors
              .flatten
              .map { |e| error_response(e[:field], e[:error]) }
        )
      else
        log_event(
          name: 'bill-edited',
          source: 'Mutations::EditBill',
          data: {
            id: bill.id
          }
        )
        bill
          .reload
          &.bill_payments
          &.next_in_window(timezone: current_user.timezone)
          &.reload
        bill.next_autopay_bill_payment&.reload
        OpenStruct.new(bill:, errors: [])
      end
    end
  end
end
