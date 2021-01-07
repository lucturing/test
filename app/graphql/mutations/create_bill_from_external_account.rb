module Mutations
  class CreateBill < BaseMutation
    description 'Creates recurring (or onetime) bill for an account'

    argument :external_account_id,
             Integer,
             required: true,
             description:
               'The external account (e.g. credit card) the bill is being tied to'
    argument :amount_basis,
             String,
             required: true,
             description:
               'The bill payment basis of the credit card balance - options are current, mininum or statement'

    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            bill: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      creator = Bills::Creator.new(data: args.to_h, user: current_user)
      creator.create
      if creator.bill.persisted?
        log_event(
          name: 'bill-created',
          source: 'Mutations::CreateBill',
          data: { id: creator.bill.id }
        )
        OpenStruct.new(bill: creator.bill.reload, errors: [])
      else
        log_event(
          name: 'bill-creation-failed',
          source: 'Mutations::CreateBill',
          data: { errors: creator.errors.flatten }
        )
        OpenStruct.new(
          bill: nil,
          errors:
            creator.errors.flatten.map do |e|
              error_response(e[:field], e[:error])
            end
        )
      end
    end
  end
end
