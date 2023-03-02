module Mutations
  module Admin
    class EditReferralLink < BaseMutation
      description 'Edit a referral link'

      argument :id, ID, required: true
      argument :status, String, required: false
      argument :flag_level, String, required: false
      argument :snooze_until, GraphQL::Types::ISO8601Date, required: false
      argument :reason, String, required: false

      field :referral_link, Types::AdminReferralLinkType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        status: nil,
        flag_level: nil,
        snooze_until: nil,
        reason: nil
      )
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

        if status.present?
          if status == 'deactivate' && !rl.deactivated_at.present?
            # If Admin is deactivating link manually, send user deactivation notification via email
            rl.deactivate(reason: reason, fraud_suspected: true)
          elsif status == 'activate' && rl.deactivated_at.present?
            rl.reactivate(reason: reason)
          end
        end

        rl.flag(level: flag_level, reason: reason) if flag_level.present?

        if snooze_until.present?
          if rl.snoozed?
            return(
              OpenStruct.new(
                referral_link: ::ReferralLink.none,
                errors: [error_response('referral_link', 'is already snoozed')]
              )
            )
          else
            rl.snooze(until_time: snooze_until, reason: reason)
          end
        end

        OpenStruct.new(referral_link: rl, errors: [])
      end
    end
  end
end
