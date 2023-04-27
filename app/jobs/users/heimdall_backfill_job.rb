module Users
  class HeimdallBackfillJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        user = User.find(id)
        pfm = PfmUser.find(user.pfm_user_id)
        user.update!(
          first_name: pfm.first_name,
          last_name: pfm.last_name,
          email: pfm.email,
          phone_number: pfm.phone_number,
          identity_id: pfm.universal_id,
          legal_first_name: user.profile.deprecated_legal_first_name
        )
        return if Heimdall::User.find_by_id(pfm.universal_id).data&.id
        response =
          Heimdall::User.backfill_create(
            data: {
              id: pfm.universal_id,
              preferred_first_name: pfm.first_name,
              legal_first_name: user.profile.deprecated_legal_first_name,
              last_name: pfm.last_name,
              email: pfm.email,
              phone_number: pfm.phone_number,
              encrypted_password: pfm.encrypted_password,
              created_at: pfm.created_at.iso8601
            }
          )
        unless response.data.success
          raise StandardError,
                "Heimdall backfill failed: #{response.data.errors}"
        end
      else
        User
          .order(id: :desc)
          .pluck(:id)
          .map { |id| HeimdallBackfillJob.perform_later(id: id) }
      end
    end
  end
end
