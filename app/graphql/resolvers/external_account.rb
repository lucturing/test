module Resolvers
  class ExternalAccount < BaseResolver
    argument :id, ID, required: true

    type Types::ExternalAccountType, null: true

    def resolve(id:)
      return nil unless current_user

      ::ExternalAccount
        .where(creator_id: current_user.all_relationship_user_ids)
        .find_by(id: id)
    end
  end
end
