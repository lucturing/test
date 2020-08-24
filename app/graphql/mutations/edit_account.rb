module Mutations
  class EditAccount < BaseMutation
    description 'Edit account details'

    argument :id, ID, required: true
    argument :bill_reserve_target_in_cents, Integer, required: false

    field :account, Types::AccountType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, bill_reserve_target_in_cents: nil)
      unless current_user
        return(
          OpenStruct.new(
            account: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      account = current_user.accounts.find_by(id: id)

      unless account
        return(
          OpenStruct.new(
            account: nil, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      unless bill_reserve_target_in_cents.nil?
        if account.bill_reserve_target_in_cents != bill_reserve_target_in_cents
          account.bill_reserve_target_in_cents = bill_reserve_target_in_cents

          ::ActivityEvent.create(
            event: Activity::Accounts::BillReserveChanged::EVENT,
            user: current_user.partner,
            meta: { id: account.id, async: true }
          )
        end
      end
      account.save
      OpenStruct.new(account: account, errors: [])
    end
  end
end
