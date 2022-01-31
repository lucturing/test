module Mutations
  module Admin
    class EditReferralLog < BaseMutation
      description 'Edit a referral log'

      argument :id, ID, required: true
      argument :flag_level, String, required: false
      argument :invalidated_reason, String, required: false

      field :referral_log, Types::AdminReferralLogType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, flag_level: nil, invalidated_reason: nil)
        unless current_admin
          return(
            OpenStruct.new(
              referral_log: ::ReferralLog.none,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        rl = ::ReferralLog.find_by(id: id)

        unless rl
          return(
            OpenStruct.new(
              referral_log: ::ReferralLog.none,
              errors: [error_response('referral_log', 'cannot be found')]
            )
          )
        end

        if flag_level.present? && !rl.flagged_at.present?
          rl.update(flag_level: flag_level, flagged_at: Time.current)
        elsif rl.flag_level.present? && rl.flagged_at.present?
          previously_flagged_at = rl.flagged_at
          rl.update(
            previously_flagged_at: previously_flagged_at,
            flag_level: nil,
            flagged_at: nil
          )
        end

        if invalidated_reason.present? && !rl.invalidated_at.present?
          rl.update(
            invalidated_reason: invalidated_reason,
            invalidated_at: Time.current
          )
        end

        OpenStruct.new(referral_log: rl, errors: [])
      end
    end
  end
end
