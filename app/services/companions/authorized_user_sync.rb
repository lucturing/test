module Companions
  class AuthorizedUserSync
    attr_reader :account, :companion

    def initialize(account:, companion:)
      @account = account
      @companion = companion
    end

    def account_person_ids
      @account_person_ids ||=
        account
          .vault_client
          .account_api
          .get(account: account)
          &.data
          &.person_ids || []
    end

    def reenqueue
      AuthorizedUserSyncJob
        .set(wait_until: 20.seconds.from_now)
        .perform_later(account_id: account.id, companion_id: companion.id)
    end

    def process
      return true if companion.external_id.present?
      unless account_person_ids.present?
        reenqueue
        return false
      end

      person_app_id =
        AccountApplication
          .companion
          .where(account_id: account.id)
          .map(&:person_applications)
          .flatten
          .select do |pa|
            pa.user_type == Companion.name && pa.user_id == user.id
          end
          .last
          &.external_id

      unless person_app_id
        reenqueue
        Raven.capture_message(
          "Companion ##{
            companion.id
          } could not auto-match for external_id. Please assist."
        )
      end

      person_app =
        account.vault_client.person_application_api.get(id: person_app_id)&.data

      if person_app && person_app.person_id.present?
        companion.update(external_id: person_app.person_id)
        return true
      end

      reenqueue
      Raven.capture_message(
        "Companion ##{
          companion.id
        } could not auto-match for external_id. Please assist."
      )
    end
  end
end
