module Resolvers
  class Bill < BaseResolver
    argument :id, ID, required: true

    type Types::BillType, null: true

    def resolve(id:)
      return nil unless current_user

      ::Bill.find_by(id: id, account_id: current_user.accounts.map(&:id))
    end
  end
end
