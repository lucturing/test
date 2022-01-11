module Resolvers
  class Statement < BaseResolver
    argument :id, ID, required: true

    type Types::StatementType, null: true

    def resolve(id:)
      return nil unless current_user

      ::Statement.find_by(id: id, account: current_user.accounts)
    end
  end
end
