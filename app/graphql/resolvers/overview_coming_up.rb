module Resolvers
  class OverviewComingUp < BaseResolver
    argument :limit, Integer, required: false
    type Types::OverviewComingUpType, null: true

    def resolve(limit: 4)
      unless current_user
        return(
          OpenStruct.new(
            transfers: [], errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      base =
        ::Transfer.where(
          creator_id: [current_user.id, current_user.partner&.id].compact
        ).not_completed.order(:process_at)

      base = base.limit(limit) if limit

      OpenStruct.new(transfers: base, errors: [])
    end
  end
end
