class WasabiSchema < GraphQL::Schema
  disable_introspection_entry_points if ENV['SERVER_ENV'] == 'production'

  use GraphQL::Tracing::NewRelicTracing, set_transaction_name: true

  # use GraphQL::Execution::Interpreter
  # use GraphQL::Analysis::AST
  # use GraphQL::Subscriptions::ActionCableSubscriptions,
  #     redis: Redis.new(ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE })

  mutation(Types::MutationType)
  query(Types::QueryType)
  subscription(Types::SubscriptionType)

  def self.type_error(err, ctx)
    if err.is_a?(GraphQL::IntegerEncodingError)
      # Preserve the previous unbounded behavior
      # by returning the out-of-bounds value
      err.integer_value
    else
      super
    end
  end
end
