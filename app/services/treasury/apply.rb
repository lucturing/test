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

    def retrieve
      client.get(resource: RESOURCE + "/#{account_application.tp_id}")
    end

    def submit
      return false unless user && partner && !account_application
      return false if AccountApplication.where(user_ids: [user.id, partner.id]).exists?
      return false unless user.tp_id && partner.tp_id
      @account_application = AccountApplication.create(
        user_ids: [user.id, partner.id],
        status: 'pending'
        product: PRODUCT
      )

      reponse = client.post(resource: RESOURCE, data: {
        primary_person_application_id: user.tp_id,
        product: PRODUCT,
      })

      if response.success?
        d = OpenStruct.new(response.body)
        app.update(
          response: response.status,
          status: d.status,
          tp_id: d.id
        )
        if d.account_id.present?
          account_data = Account.new(account: OpenStruct.new(tp_id: d.account_id)).retrieve
          account = Account.new.create_from_response(account_data, [user, partner])
        end
      else
        raise AccountApplicationError.new(response.errors)
      end
    end
  end
end
