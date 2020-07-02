module Resolvers
  class Transfers < BaseResolver
    type [Types::TransferType], null: true

    argument :obj_type, String, required: false
    argument :obj_id, ID, required: false

    def resolve(obj_type: nil, obj_id: nil)
      return Transfer.none unless current_user

      user_ids = [current_user, current_user.partner&.id].compact
      if obj_type && obj_id
        Transfer.where(
          creator_id: user_ids, from_type: obj_type, from_id: obj_id
        ).or(
          Transfer.where(creator_id: user_ids, to_type: obj_type, to_id: obj_id)
        )
      else
        Transfer.where(creator_id: user_ids)
      end
    end
  end
end
