module Resolvers
  class InfoChangeRequest < BaseResolver
    type Types::InfoChangeRequestType, null: true

    def resolve
      return nil unless current_user

      current_user.info_change_requests.most_recent_incomplete
    end
  end
end
