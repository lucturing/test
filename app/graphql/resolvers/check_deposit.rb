module Resolvers
  class CheckDeposit < BaseResolver
    argument :id, ID, required: false

    type Types::CheckDepositType, null: true

    def resolve(id:)
      return nil unless current_user

      current_user.check_deposits.find_by(id: id)
    end
  end
end
