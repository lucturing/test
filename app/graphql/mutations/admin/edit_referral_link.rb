module Mutations
  module Admin
    class EditReferralLink < BaseMutation
      description 'Edit a referral link'

      argument :id, ID, required: true
      argument :status, String, required: true

      field :referral_link, Types::AdminReferralLinkType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, status:)
        unless current_admin
          return(
            OpenStruct.new(
              referral_link: ::ReferralLink.none,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        rl = ::ReferralLink.find_by(id: id)

        unless rl
          return(
            OpenStruct.new(
              referral_link: ::ReferralLink.none,
              errors: [error_response('referral_link', 'cannot be found')]
            )
          )
        end

        if status == 'deactivate' && !rl.deactivated_at.present?
          rl.update(deactivated_at: Time.current)
        elsif status == 'activate' && rl.deactivated_at.present?
          rl.update(deactivated_at: nil)
        end

        OpenStruct.new(referral_link: rl, errors: [])
      end
    end
  end
end
