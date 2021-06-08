module Resolvers
  class Goals < BaseResolver
    argument :account_ids, [ID], required: false
    type [Types::GoalType], null: true

    argument :include_archived, Boolean, required: false

    def resolve(include_archived: false, account_ids: [])
      return ::Goal.none unless current_user
      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          [account_ids].select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      # @todo - update to do account id specific query once supported
      include_archived ? current_user.goals : current_user.goals.active
    end
  end
end
