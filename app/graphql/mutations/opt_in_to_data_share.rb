module Mutations
  class OptInToDataShare < BaseMutation
    description 'Record a users decision to share data w/an external partner'

    argument :partner, Types::Enum::DataSharingPartnerType, required: true

    # For other future partners, update this return type
    field :data_sharing_opt_in, Types::AffirmStatusType, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(partner:)
      unless current_user.present?
        return(
          OpenStruct.new(
            data_sharing_opt_in: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if recorder.process && recorder.errors.blank?
        status.refresh
        OpenStruct.new(data_sharing_opt_in: recorder.opt_in_record, errors: [])
      else
        OpenStruct.new(
          data_sharing_opt_in: nil,
          errors: [
            error_response(
              'data_sharing_opt_in',
              "We were unable to share your data with #{partner.titleize} at this time. Please try again later"
            )
          ]
        )
      end
    end

    private

    # Will need to support other integrations when we add new partners
    def recorder
      @recorder ||=
        Affirm::OptInRecorder.new(user: current_user, status: status)
    end

    def status
      @status ||= Affirm::Status.new(user: current_user)
    end
  end
end
