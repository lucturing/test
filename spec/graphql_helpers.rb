require 'support/mock_actioncable'

module GraphQL::TestHelpers
  attr_accessor :gql_response

  # The returned results of a GraphQL query
  # @return [data] this is the bulk of the return to test.
  # @return [error] any time a query, mutation, subscription throws and error
  class GQLResponse
    attr_reader :data, :errors

    def initialize(args)
      @data = args['data'] || nil
      @errors = args['errors'] || nil
    end

    # let(:subscription_update) { true } in specs to test subscription updates
    def subscription_update?
      return subscription_update if defined?(subscription_update)
      false
    end
  end

  # basic query to interact with the GraphQL API.
  # @param [query] required The query string that would be passed to the schema. Not provided for subscriptions
  def query(query = nil, variables: {}, context: {})
    converted =
      variables.deep_transform_keys! { |key| key.to_s.camelize(:lower) } || {}
    res =
      WasabiSchema.execute(
        query,
        variables: converted,
        context: { ip: nil }.merge(context),
        operation_name: nil
      )

    @gql_response = GQLResponse.new(res.to_h)
  end

  alias_method :mutation, :query
end
