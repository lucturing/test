module Resolvers
  class AccountApplication < BaseResolver
    argument :id, ID, required: true

    type Types::AccountApplicationType, null: true

    def resolve(id:)
      return nil unless current_user
      current_user.account_applications.find_by(id: id)
    end
  end
end
