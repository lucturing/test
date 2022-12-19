module Resolvers
  class AffirmStatus < BaseResolver
    type Types::AffirmStatusType, null: true

    argument :force_refresh, Boolean, required: false

    def resolve(force_refresh: false)
      return nil unless current_user

      if force_refresh
        # force a reload
      end
    end

    private

    def status
      @status ||= ::Affirm::Status.new(user: current_user)
    end
  end
end
