module Mutations
  class SubscribeToList < BaseMutation
    description 'Subscribe an email to one of our lists'

    argument :email,
             String,
             required: true, description: 'The email to be subscribed'
    argument :list,
             Types::Enum::MailingListsType,
             required: true, description: 'The list to subscribe the email to'
    argument :gender,
             String,
             required: false, description: 'The subscribers gender'
    argument :relationship_type,
             String,
             required: false, description: 'The subscribers relationship type'
    argument :features,
             [String],
             required: false,
             description: 'Any features to convert to list merge vars'

    field :ok, Boolean, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(
      email:, list:, features: [], gender: nil, relationship_type: nil
    )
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

      merge_vars = {}
      merge_vars['GENDER'] = gender if gender.present?
      merge_vars['REL_TYPE'] = relationship_type if relationship_type.present?

      if features.present?
        merge_vars['BILLS_INT'] = features.include?('bills')
        merge_vars['GOALS_INT'] = features.include?('goals')
        merge_vars['CONC_INT'] = features.include?('concierge')
        merge_vars['FEES_INT'] = features.include?('no_fees')
      end

      lister.subscribe(email: email, list: list, merge_fields: merge_vars)

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
