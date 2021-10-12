module Resolvers
  module Admin
    class Wires < BaseResolver
      PER_PAGE = 25
      argument :page, Integer, required: false
      argument :filter, String, required: false

      type Types::AdminTransfersPaginationType, null: true

      def resolve(filter: nil, page: 1)
        unless current_admin
          return OpenStruct.new(transfers: ::Transfer.none, page_count: 1)
        end

        wires =
          if filter.present?
            ::Transfer.where(provider: 'wire', status: filter)
          else
            ::Transfer.where(provider: 'wire')
          end

        OpenStruct.new(
          transfers:
            wires
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (wires.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
