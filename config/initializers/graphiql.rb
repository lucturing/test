if ENV['SERVER_ENV'] != 'production'
  GraphiQL::Rails.config.headers['Authorization'] = -> (context) do
    # "bearer #{context&.current_user&.auth_token}"
  end
end
