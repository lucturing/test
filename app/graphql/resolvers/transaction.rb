module Resolvers
  class Transaction < BaseResolver
    argument :id, ID, required: false

    type Types::TransactionType, null: true

    def resolve(id:)
      return Tran.none unless current_user

      ::Transactions::FilteredQuery
        .new(user: current_user, status: :all)
        .transactions
        .find_by(id: id)
    end
  end
end
