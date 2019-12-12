if Rails.env.development?
  GraphiQL::Rails.config.headers['Authorization'] = -> (context) do
    "bearer #{context.current_admin&.auth_token}"
  end
end
