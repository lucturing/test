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
      field :referrer_type, String, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(slug: nil)
        cookie_token = cookies['ZJCReferrerToken']
        existing_log =
          if cookie_token.present?
            ReferralLog.valid.impressions.find_by(
              token: cookie_token,
              created_at: 1.week.ago..Time.current
            )
          else
            nil
          end

        link =
          if existing_log
            existing_log.referral_link
          else
            ReferralLink.find_by(slug: slug)
          end

        if link.blank?
          return(
            OpenStruct.new(
              referrer_name: nil,
              referral_token: nil,
              referred_amount_in_cents: nil,
              referrer_type: nil,
              errors: [error_response(:referral_link, 'Could not be found')]
            )
          )
        end

        if link.deactivated? || link.consumed_at?
          return(
            OpenStruct.new(
              referrer_name: nil,
              referral_token: nil,
              referred_amount_in_cents: nil,
              referrer_type: nil,
              errors: [error_response(:referral_link, 'Is invalid')]
            )
          )
        end

        if existing_log.present? && link.id == existing_log.referral_link_id
          owner = existing_log.referral_link.owner
          return(
            OpenStruct.new(
              referrer_name: owner.is_a?(User) ? owner.first_name : owner.name,
              referral_token: existing_log.token,
              referred_amount_in_cents:
                existing_log.referral_offer.referred_payout_in_cents,
              referrer_type: owner.class.to_s,
              errors: []
            )
          )
        end

        creator =
          ::Referrals::CreateReferralLog.new(
            link: link,
            ip_address: request_ip,
            user_agent: request_user_agent
          )
        log = creator.process

        if log.persisted?
          OpenStruct.new(
            referrer_name: log.referrer_name,
            referral_token: log.token,
            referred_amount_in_cents:
              link.referral_offer.referred_payout_in_cents,
            referrer_type: log.referral_link.owner&.class.to_s,
            errors: []
          )
        else
          OpenStruct.new(
            referrer_name: nil,
            referral_token: nil,
            referred_amount_in_cents: nil,
            referrer_type: nil,
            errors: [error_response(:referral_link, 'Something went wrong')]
          )
        end
      end
    end
  end
end
