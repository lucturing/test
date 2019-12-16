if Rails.env.development?
  GraphiQL::Rails.config.headers['Authorization'] = -> (context) do
    # "bearer #{context&.current_user&.auth_token}"
  end
end
