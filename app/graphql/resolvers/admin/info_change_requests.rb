module Resolvers
  module Admin
    class InfoChangeRequests < BaseResolver
      PER_PAGE = 25
      argument :page, Integer, required: false
      argument :status, String, required: false
      type Types::AdminInfoChangeRequestsPaginationType, null: true

      def resolve(status: :submitted, page: 1)
        unless current_admin
          return(
            OpenStruct.new(
              info_change_requests: ::InfoChangeRequest.none,
              page: page,
              page_count: 0,
              status: status
            )
          )
        end

        results =
          ::InfoChangeRequest.where(status: status).order(created_at: :desc)

        return(
          OpenStruct.new(
            info_change_requests:
              results.paginate(page: page, per_page: PER_PAGE),
            status: status,
            page: page,
            page_count: (results.count.to_f / PER_PAGE).ceil
          )
        )
      end
    end
  end
end
