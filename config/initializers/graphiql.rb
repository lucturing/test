if ENV['SERVER_ENV'] != 'production' && ENV['GRAPHIQL_JWT'].present?
  GraphiQL::Rails.config.headers['Authorization'] = -> (context) do
    "bearer #{ENV['GRAPHIQL_JWT']}"
  end
end
