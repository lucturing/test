module Mutations
  module Admin
    class ExpungeUserData < BaseMutation
      graphql_name 'AdminExpungeUserData'
      description 'Nullify user/invitation data in our DB'

      argument :user_id, ID, required: false
      argument :email, String, required: false
      argument :phone_number, String, required: false

      field :ok, Boolean, null: true
      field :results, [Types::Union::AdminExpungedDataType], null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(email: nil, phone_number: nil, user_id: nil)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              results: [],
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        user = User.find_by(id: user_id)

        if user.blank? && email.blank? && phone_number.blank?
          return(
            OpenStruct.new(
              ok: false,
              results: [],
              errors: [
                error_response(
                  'email',
                  "Can't very well expunge emails or phone numbers without you providing either now can I 👀"
                )
              ]
            )
          )
        end

        eraser =
          ::Users::IdentityEraser.new(
            admin: current_admin,
            email: email,
            phone_number: phone_number,
            user: user
          )
        eraser.process

        AdminLog.create(
          action: self.class.name,
          params: {
            email: email,
            phone_number: phone_number
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        if eraser.errors.present?
          return(
            OpenStruct.new(
              ok: false,
              results: eraser.erased,
              errors: eraser.errors.map { |e| error_response('result', e) }
            )
          )
        end

        OpenStruct.new(ok: true, results: eraser.erased, errors: [])
      end
    end
  end
end
