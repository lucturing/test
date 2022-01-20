module Mutations
  module Referrals
    class TrackReferral < BaseMutation
      description 'Creates a new impression for a visit to a referrals landing page'

      argument :slug,
               String,
               required: false,
               description:
                 'Slug that identifies the owner of this referral link'

      field :referrer_name, String, null: true
      field :referral_token, String, null: true
      field :referred_amount_in_cents, Integer, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(slug: nil)
        link = ReferralLink.find_by(slug: slug)
        if link.blank?
          return(
            OpenStruct.new(
              errors: [error_response(:referral_link, 'Could not be found')]
            )
          )
        end

        creator =
          Referrals::CreateReferralLog.new(
            link: link,
            ip_address: request_ip,
            user_agent: request_user_agent
          )
        log = creator.process

        if log.persisted?
          OpenStruct.new(
            referrer_name: log.owner.name,
            referral_token: log.token,
            referred_amount_in_cents: link.offer.referred_payout_in_cents
          )
        else
          OpenStruct.new(
            errors: [error_response(:referral_link, 'Could not be found')]
          )
        end
      end
    end
  end
end
