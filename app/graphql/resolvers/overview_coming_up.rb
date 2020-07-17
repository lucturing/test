module Resolvers
  class OverviewComingUp < BaseResolver
    type Types::OverviewComingUpType, null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            transfers: [], errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      OpenStruct.new(
        transfers:
          Transfer.where(
            creator_id: [current_user.id, current_user.partner&.id].compact
          ).where(
            'process_at >= ? AND process_at <= ?',
            (::Transfers::Processor.next_zeta_time - 2.hours),
            14.days.from_now.end_of_day
          ).unprocessed.order(:process_at).limit(4),
        errors: []
      )
    end
  end
end
