module Resolvers
  class PaySomeone < BaseResolver
    type [Types::Union::PaySomeoneType], null: true

    argument :filter,
             String,
             required: false,
             description: 'The filtering of upcoming, pending, vs historical'
    argument :account_id, ID, required: false

    def resolve(filter: 'upcoming', account_id: nil)
      return nil unless current_user
      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end

      ::PaySomeone::Query.new(
        user: current_user,
        account: account,
        filter: filter
      ).results
    end
  end
end
