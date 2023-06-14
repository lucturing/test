module Resolvers
  module Admin
    class ComingUpItems < BaseResolver
      graphql_name 'AdminComingUpItems'

      argument :account_id, ID, required: true
      argument :user_id, ID, required: false
      type Types::OverviewComingUpType, null: true

      def resolve(account_id:, user_id: nil)
        unless current_admin
          return(
            OpenStruct.new(
              transfers: [],
              possible_transactions: [],
              errors: [
                { path: %w[attributes user], message: 'must be signed in' }
              ]
            )
          )
        end

        account = ::Account.find_by(id: account_id)

        unless account
          return(
            OpenStruct.new(
              transfers: [],
              possible_transactions: [],
              errors: [
                { path: %w[attributes account], message: 'could not be found' }
              ]
            )
          )
        end

        # Just need a user to slot in for `current_user`
        user = account.users.find_by(id: user_id) || account.users.first

        Resolvers::OverviewComingUp
          .new(object: nil, field: nil, context: { current_user: user })
          .resolve(account_id: account_id)
      end
    end
  end
end
