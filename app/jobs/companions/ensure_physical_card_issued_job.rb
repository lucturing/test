module Companions
  class EnsurePhysicalCardIssuedJob < ActiveJob::Base
    queue_as :urgent

    def perform(companion_id:)
      RedisMutex.with_lock("Companion.physical-card-issue.#{companion_id}") do
        companion = Companion.find_by(id: companion_id)

        unless companion.present?
          raise StandardError,
                "Cannot issue physical card for companion ##{companion_id}"
        end

        if companion.external_id.blank?
          raise SafeJobRetryError,
                "TP ID not yet set for companion ##{companion_id}"
        end

        return if companion.host_user.info_change_requests.incomplete.exists?

        return true if companion.cards.exists?

        issuer =
          Cards::PhysicalIssuer.new(
            account: companion.account,
            user: companion.host_user,
            companion:
          )
        return unless issuer.validator.allowed?

        issuer.process

        if issuer.card
          companion.account.owners.each do |owner|
            ActivityEvent.create(
              user: owner,
              event: Activity::Companions::CardIssued::EVENT,
              meta: {
                account_id: companion.account.id,
                companion_id: companion.id
              }
            )
          end
        end
      end
    end
  end
end
