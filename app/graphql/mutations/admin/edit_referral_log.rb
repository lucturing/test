module Mutations
  module Admin
    class EditReferralLog < BaseMutation
      description 'Edit a referral log'

      argument :id, ID, required: true
      argument :flag, String, required: false
      argument :invalidate, String, required: false

      field :referral_log, Types::AdminReferralLogType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, flag: nil, invalidate: nil)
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

        if flag == 'flag' && !rl.flagged_at.present?
          rl.update(flagged_at: Time.current)
        elsif flag == 'unflag' && rl.flagged_at.present?
          previously_flagged_at = rl.flagged_at
          rl.update(
            previously_flagged_at: previously_flagged_at,
            flagged_at: nil
          )
        end

        if invalidate == 'invalidate' && !rl.invalidated_at.present?
          rl.update(invalidated_at: Time.current)
        elsif invalidate == 'revalidate' && rl.invalidated_at.present?
          rl.update(invalidated_at: nil)
        end

        OpenStruct.new(referral_log: rl, errors: [])
      end
    end
  end
end
