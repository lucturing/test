module Resolvers
  module Admin
    class AnalyticsEvents < BaseResolver
      PER_PAGE_DEFAULT = 100
      argument :user_id,
               ID,
               required: false,
               description: 'The id of a user to filter events by'
      argument :per_page,
               Integer,
               required: false,
               description:
                 "How many results per page. Default is #{PER_PAGE_DEFAULT}"
      argument :page,
               Integer,
               required: false, description: 'What page of results'

      type Types::AnalyticsEventPaginationType, null: true

      def resolve(user_id: nil, page: 1, per_page: PER_PAGE_DEFAULT)
        unless current_admin
          return OpenStruct.new(events: [], page_count: 1, user: nil)
        end
        user = nil
        evts =
          if user_id
            user = ::User.find_by(id: user_id)
            user ? user.analytics_events : AnalyticsEvent.none
          else
            AnalyticsEvent.all
          end.order(id: :desc)

        OpenStruct.new(
          events: evts.paginate(page: page, per_page: per_page),
          page_count: (evts.count.to_f / per_page).ceil,
          user: user
        )
      end
    end
  end
end
