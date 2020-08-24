module Resolvers
  module Admin
    class AnalyticsEvents < BaseResolver
      PER_PAGE_DEFAULT = 500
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

      type Types::AnalyticsEventQueryType, null: true

      def resolve(user_id: nil, page: 1, per_page: PER_PAGE_DEFAULT)
        unless current_user
          return(
            OpenStruct.new(
              events: [], per_page: per_page, page: page, total_pages: 0
            )
          )
        end

        evts =
          if user_id
            user = User.find_by(id: user_id)
            user ? user.analytics_events : AnalyticsEvent.none
          else
            AnalyticsEvent.order(created_at: :desc)
          end

        OpenStruct.new(
          events: evts.paginate(page: page, per_page: per_page),
          per_page: per_page,
          page: page,
          total_pages: (evts.count.to_f / per_page).ceil
        )
      end
    end
  end
end
