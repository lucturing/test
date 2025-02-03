module Users
  class OwnerSync
    attr_reader :account, :user

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def account_owner_ids
      @account_owner_ids ||=
        account
        .vault_client
        .account_api
        .get(account:)
        &.data
        &.person_ids || []
    end

    def reenqueue
      OwnerSyncJob
        .set(wait_until: 4.seconds.from_now)
        .perform_later(account_id: account.id, user_id: user.id)
    end

    def process
      return true if user.owner_id_for_account(account).present?

      unless account_owner_ids.present?
        reenqueue
        return false
      end

      # find normal person applications from originating account application
      person_app_id =
        account
        .account_application
        .person_applications
        .find_by(user:)
        &.external_id

      # find additional owner applications
      person_app_id ||= AccountApplication
                        .additional
                        .where(account_id: account.id)
                        .map(&:person_applications)
                        .flatten
                        .select { |pa| pa.user_type == User.name && pa.user_id == user.id }
                        .last
                        &.external_id

      return false unless person_app_id

      person_app =
        account.vault_client.person_application_api.get(id: person_app_id)&.data

      if person_app && person_app.person_id.present?
        user.set_owner_id_for_account(account, person_app.person_id)
        return true
      end

      persons = []
      account_owner_ids.map do |owner_id|
        person = account.vault_client.person_api.get(id: owner_id)&.data
        persons << person if person && person.id
      end

      unless persons.present?
        reenqueue
        return false
      end

      matching_person =
        persons.select do |person|
          (person.email.present? && person.email == user.email) ||
            (
              person.phone_number.present? &&
                person.phone_number == user.phone_number
            ) ||
            (
              person.tin_last4.present? &&
                person.tin_last4 == user.profile.ssn_last_4
            )
        end.first

      if matching_person
        user.set_owner_id_for_account(account, matching_person.id)
      else
        reenqueue
        Sentry.capture_message(
          "User ##{
            user.id
          } could not auto-match for external_id. Please assist."
        )
      end
    end
  end
end
