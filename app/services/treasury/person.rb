module Treasury
  class Person < Base
    RESOURCE = '/person'

    attr_reader :response

    def retrieve(id:)
      @response = client.get(resource: RESOURCE + "/#{id}")
      if response.success?
        response.data
      else
        raise ::Treasury::Errors::PersonError.new(
                "Cannot retrieve a Person #{id}"
              )
      end
    end

    def update_local_person_ids_from_account(account:)
      account_data = Account.new(account: account).retrieve

      if account_data.person_ids
        account_data.person_ids.map do |p_id|
          p_data = client.get(resource: RESOURCE + "/#{p_id}").data

          if p_data && p_data.email
            user = account.users.select { |u| u.email == p_data.email }.first
            if user
              user.update(tp_person_id: p_id)
              # ISSUE THE USERS CARD. THIS WILL CHANGE LATER
              ::Cards::IssueCardJob.perform_later(
                user_id: user.id, account_id: account.id
              )
            end
          end
        end
      end
    end
  end
end
