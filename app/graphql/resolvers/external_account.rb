module Resolvers
  class ExternalAccount < BaseResolver
    argument :id, ID, required: true

    type Types::ExternalAccountType, null: true

    def resolve(id:)
      return nil unless current_user

      ::ExternalAccount
        .where(creator: current_user.me_and_partners)
        .find_by(id: id)
    end
  end
end
