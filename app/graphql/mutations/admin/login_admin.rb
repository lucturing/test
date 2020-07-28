module Mutations
  module Admin
    class LoginAdmin < BaseMutation
      description 'Logs in an admin'

      argument :email, String, required: true
      argument :password, String, required: true

      field :admin, Types::UserType, null: true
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

        return { admin: admin, token: admin.auth_token, errors: [] }
      end
    end
  end
end
