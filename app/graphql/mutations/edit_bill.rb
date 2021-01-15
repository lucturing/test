module Mutations
  class EditBill < BaseMutation
    description 'Edits a bill and updates any pending and future bill payments'

    argument :id, ID, required: true
    argument :amount_in_cents, Integer, required: false
    argument :day_one, Integer, required: false
    argument :day_two, Integer, required: false
    argument :month_one, Integer, required: false
    argument :month_two, Integer, required: false
    argument :notes, String, required: false

    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            bill: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      bill = Bill.find_by(id: id, account_id: current_user.accounts.pluck(:id))

      unless bill
        return(
          OpenStruct.new(
            bill: nil, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      editor =
        Bills::Editor.new(bill: bill, data: args.to_h, user: current_user)
      editor.process

      if editor.errors.present?
        log_event(
          name: 'bill-editing-failed',
          source: 'Mutations::EditBill',
          data: { errors: editor.errors.flatten }
        )
        OpenStruct.new(
          bill: bill.reload,
          errors:
            editor.errors.flatten.map do |e|
              error_response(e[:field], e[:error])
            end
        )
      else
        log_event(
          name: 'bill-edited',
          source: 'Mutations::EditBill',
          data: { id: bill.id }
        )
        OpenStruct.new(bill: bill.reload, errors: [])
      end
    end
  end
end
