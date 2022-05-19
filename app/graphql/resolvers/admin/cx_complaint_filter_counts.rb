module Resolvers
  module Admin
    class CxComplaintFilterCounts < BaseResolver
      type [Types::CxComplaintFilterType], null: true

      def resolve
        return nil unless current_admin

        all_complaints = ::CxComplaint.all

        [
          { title: 'all', count: all_complaints.count },
          { title: 'resolved', count: all_complaints.resolved.count },
          {
            title: 'unresolved',
            count: all_complaints.where.not(status: 'resolved').count
          }
        ]

        # [
        #   { title: 'all', count: all_complaints.count },
        #   {
        #     title: 'resolved',
        #     count: all_complaints.where(status: 'resolved').count
        #   },
        #   {
        #     title: 'unresolved',
        #     count: all_complaints.where.not(status: 'resolved').count
        #   }
        # ]
      end
    end
  end
end
