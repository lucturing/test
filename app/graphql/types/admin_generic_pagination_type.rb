module Types
  class AdminGenericPaginationType < BaseObject
    description 'Paginated results with page data'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :results, [Types::Union::AdminResultsType], null: true
    field :page_count, Integer, null: true
    field :total_count, Integer, null: true
  end
end
