module Resolvers
  class Transfer < BaseResolver
    type Types::TransferType, null: true

    argument :id, ID, required: false

    def resolve(id:)
      return nil unless current_user
      user_ids = current_user.me_and_partners.map(&:id)
      ::Transfer.where(creator_id: user_ids).find_by(id: id)
    end
  end
end
