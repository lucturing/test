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

      conn =
        Faraday.new(url: ENV['HIVE_URL']) do |conn|
          conn.adapter Faraday.default_adapter
        end
      conn.post do |req|
        req.url '/subscribers/upsert'
        req.headers['Content-Type'] = 'application/json'
        req.body = {
          email: email,
          gender: gender,
          relationship_type: relationship_type,
          jc_interests: features.join(','),
          source: 'card-platform',
          jc_wt_sub: list == 'joint_account',
          jc_up_sub: list == 'joint_account'
        }.to_json
      end

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
