module Resolvers
  module Admin
    class FakeGenerator < BaseResolver
      argument :id, ID, required: true

      type Types::FakeGeneratorType, null: true

      def resolve(id:)
        return OpenStruct.new(ok: false, result_data: nil) unless current_admin
        ::FakeGenerator.find(id)
      end
    end
  end
end
