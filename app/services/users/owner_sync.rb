module Users
  class OwnerSync
    attr_reader :account, :user

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def account_owner_ids
      @account_owner_ids ||=
        account.vault_client.account_api.get(id: account.tp_id)&.data
          &.person_ids || []
    end

    def reenqueue
      OwnerSyncJob.set(wait_until: 20.seconds.from_now).perform_later(
        account_id: account.id, user_id: user.id
      )
    end

    def process
      return true if user.tp_person_id
      unless account_owner_ids.present?
        reenqueue
        return false
      end

      person_app = account.vault_client.person_application_api.get(id: user.tp_id)&.data

      if person_app && person_app.person_id.present?
        user.update(tp_person_id: person_app.person_id)
        return true
      end

      persons = []
      account_owner_ids.map do |owner_id|
        person = account.vault_client.person_api.get(id: owner_id)
        persons << person if person&data&..id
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
        user.update(tp_person_id: matching_person.id)
      else
        reenqueue
        Raven.capture_message(
          "User ##{user.id} could not auto-match for person_id. Please assist."
        )
      end
    end
  end
end
