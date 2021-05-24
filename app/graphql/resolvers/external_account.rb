module Resolvers
  class ExternalAccount < BaseResolver
    argument :id, ID, required: true

    type Types::ExternalAccountType, null: true

    def resolve(id:)
      return nil unless current_user

      ::ExternalAccount.where(account_id: current_user.accounts.pluck(:id))
        .find_by(id: id)
    end
  end
end
