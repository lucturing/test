module Resolvers
  class Statement < BaseResolver
    argument :statement_id, ID, required: true

    type Types::StatementType, null: true

    def resolve(statement_id:)
      return nil unless current_user

      ::Statement.find_by(id: statement_id, account: current_user.accounts)
    end
  end
end
