module Mutations
  module Admin
    class ReviewPersonApplication < BaseMutation
      description 'Approve or Decline a person application'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the account the user wants to close'
      argument :outcome,
               String,
               required: true,
               description: 'If you want to approve or decline.'

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, outcome:)
        if ENV['SERVER_ENV'] == 'production'

          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin',
                                      'This is not allowed in production environments.')]
            )
          )
        end

        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        person_application = ::PersonApplication.find_by(id:)
        unless person_application
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end
        unless person_application.kyc_status == 'manual_review'
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('id', 'is not in manual review status.')]
            )
          )
        end
        d = Vault::Client.new.alloy_journey_api.get(id: person_application.kyc_journey_token).data
        case_token = d._embedded['events'].map do |e|
          e['case_token']
        end.compact.uniq.last

        unless case_token
          return OpenStruct.new(ok: false,
                                errors: [error_response(
                                  'case_token', 'could not be found'
                                )])
        end

        Vault::Client.new.alloy_journey_api.review(
          id: person_application.kyc_journey_token,
          case_token:,
          outcome: outcome == 'approved' ? 'Approved' : 'Denied',
          reason: outcome == 'approved' ? 'ID Verified' : 'potential fraud'
        )

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
