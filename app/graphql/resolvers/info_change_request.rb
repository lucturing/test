module Resolvers
  class InfoChangeRequest < BaseResolver
    type Types::InfoChangeRequestType, null: true

    def resolve
      return nil unless current_user

      # most recent incomplete change request
      current_user
        .info_change_requests
        .incomplete
        .order(created_at: :desc)
        .first
    end
  end
end
