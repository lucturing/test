module Mutations
  module Admin
    class LoginAdmin < BaseMutation
      description 'Logs in an admin'

      argument :email, String, required: true
      argument :password, String, required: true

      field :admin, Types::AdminType, null: true
      field :token, String, null: true
      field :errors, [Types::ErrorType], null: false

      def resolve(email:, password:)
        admin = ::Admin.find_by(email: email.downcase)
        unless admin && admin.valid_password?(password)
          return(
            OpenStruct.new(
              {
                admin: nil,
                token: nil,
                errors: [
                  error_response('password', 'Incorrect email or password')
                ]
              }
            )
          )
        end
        AdminLog.create(
          action: 'Mutations::Admin::LoginAdmin',
          admin: admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        return { admin: admin, token: admin.auth_token, errors: [] }
      end
    end
  end
end
