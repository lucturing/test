module Companions
  class AuthorizedUserSync
    attr_reader :companion

    delegate :account, to: :companion

    def initialize(companion:)
      @companion = companion
    end

    def account_person_ids
      @account_person_ids ||=
        account
        .vault_client
        .account_api
        .get(account:)
        &.data
        &.person_ids || []
    end

    def reenqueue
      AuthorizedUserSyncJob.perform_later(companion_id: companion.id)
    end

    def process(no_retry: false)
      return true if companion.external_id.present?

      unless account_person_ids.present?
        reenqueue unless no_retry
        return false
      end

      person_application =
        AccountApplication
        .companion
        .where(account_id: account.id)
        .map(&:person_applications)
        .flatten
        .select do |pa|
          pa.user_type == Companion.name && pa.user_id == companion.id
        end
          .last
      person_app_id = person_application&.external_id

      unless person_app_id
        reenqueue unless no_retry

        # give TP time to catch up
        if person_application.created_at.before?(1.minutes.ago)
          Sentry.capture_message(
            "Companion ##{
              companion.id
            } could not auto-match for external_id. Please assist."
          )
        end
      end

      person_app =
        account.vault_client.person_application_api.get(id: person_app_id)&.data

      if person_app && person_app.person_id.present?
        companion.update(external_id: person_app.person_id)
        return true
      end

      reenqueue unless no_retry
      return unless person_application.created_at.before?(1.minutes.ago)

      Sentry.capture_message(
        "Companion ##{
            companion.id
          } could not auto-match for external_id. Please assist."
      )
    end
  end
end
