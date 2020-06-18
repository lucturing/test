module Treasury
  class Apply < Base
    RESOURCE = '/apply/account_application'
    PRODUCT = 'personal_checking'
    attr_reader :user, :partner, :account_application

    def initialize(user: nil, partner: nil, account_application: nil)
      @user = user
      @partner = partner
      @account_application = account_application
    end

    def update_from_source
      return false unless account_application
      data = retrieve
      account_application.update(status: data.status)

      if data.account_id.present? && account_application.account.nil?
        Account.new.create_from_id(
          id: data.account_id, account_application: account_application
        )
      end
      account_application
    end

    def retrieve
      response =
        client.get(resource: RESOURCE + "/#{account_application.tp_id}")
      if response.success?
        response.data
      else
        raise ::Treasury::Errors::PersonApplicationError.new(response.data)
      end
    end

    def submit
      return nil unless user && !account_application
      return nil if user.account_applications.present?
      if user.tp_id.nil?
        PersonApplication.new.create_from_user(user: user)
        user.reload
      end

      if partner && partner.tp_id.nil?
        PersonApplication.new.create_from_user(user: partner)
        partner.reload
      end

      return nil unless user.tp_id #&& partner.tp_id
      @account_application =
        AccountApplication.create(
          user_ids: [user.id, partner&.id].compact,
          status: 'pending',
          product: PRODUCT
        )

      response =
        client.post(
          resource: RESOURCE,
          data: { primary_person_application_id: user.tp_id, product: PRODUCT }
        )

      if response.success?
        @account_application.update(
          response: response.status,
          status: response.data.status,
          tp_id: response.data.id
        )
        if response.data.account_id.present?
          account_data =
            Account.new(
              account: OpenStruct.new(tp_id: response.data.account_id)
            ).retrieve
          account =
            Account.new.create_from_response(
              account_data,
              [user, partner].compact
            )
        end
        account_application
      else
        raise ::Treasury::Errors::AccountApplicationError.new(response.errors)
      end
    end
  end
end
