module Mutations
  class SubscribeToList < BaseMutation
    description 'Subscribe an email to one of our lists'

    argument :email,
             String,
             required: true, description: 'The email to be subscribed'
    argument :list,
             Types::Enum::MailingListsType,
             required: true, description: 'The list to subscribe the email to'

    field :ok, Boolean, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(email:, list:)
      unless email.present? && email.include?('@')
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('email', 'must be valid')]
          )
        )
      end
      unless list.present?
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('list', 'must be present')]
          )
        )
      end

      lister = Lists::Mailchimp.new

      unless lister.valid_list?(list: list)
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('list', 'must be valid')]
          )
        )
      end

      lister.subscribe(email: email, list: list)

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
