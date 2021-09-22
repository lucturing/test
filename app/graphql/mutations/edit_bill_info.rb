module Mutations
  class EditBillInfo < BaseMutation
    description 'Edit a users bill info'

    argument :id, ID, required: true
    argument :shared_split_data,
             String,
             required: false,
             description:
               'An array of objects with specific split schema - must be JSON encoded'
    argument :data,
             String,
             required: false,
             description:
               'An array of objects with specific bill schema - must be JSON encoded'

    field :bill_info, Types::BillInfoType, null: true
    field :account, Types::AccountType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, shared_split_data: nil, data: nil)
      unless current_user
        return(
          OpenStruct.new(
            bill_info: nil,
            account: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      bill_info = BillInfo.find_by(id: id)
      unless bill_info &&
               bill_info.account.users.map(&:id).include?(current_user.id)
        return(
          OpenStruct.new(
            bill_info: nil,
            account: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if shared_split_data && shared_split_data.length > 0
        bill_info.update(shared_split_data: JSON.parse(shared_split_data))
      end

      if data
        updated_data = JSON.parse(data)
        amounts = updated_data.map { |seg| seg['amountInCents'] }.map(&:to_i)
        bill_target = amounts.sum
        bill_info.update(data: updated_data)
        bill_info.account.update(bill_reserve_target_in_cents: bill_target)
      end

      OpenStruct.new(
        bill_info: bill_info,
        account: bill_info.account,
        errors: []
      )
    end
  end
end
