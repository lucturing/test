module Treasury
  class Apply < Base
    RESOURCE = '/apply/account_application'
    PRODUCT = 'personal_checking'
    REJECTED_STATUS = 'rejected'
    APPROVED_STATUS = 'approved'
    EQUIFAX_DECLINE = 'Equifax Related Decline'
    OTHER_DECLINE = 'ID Not Validated Decline'
    MANUAL_REVIEW = 'manual_review'
    DELAYED_STATUS = 'delayed'

    attr_reader :user, :partner, :account_application

    def initialize(user: nil, partner: nil, account_application: nil)
      @user = user
      @partner = partner
      @account_application = account_application
    end

    def update_from_source
      return false unless account_application
      data = retrieve

      if data && data.status
        account_application.update(
          status: data.status, kyc_status: (data.bankdata || {})['kyc_status']
        )

        if data.status == REJECTED_STATUS
          account_application.users.map do |u|
            ActivityEvent.create(
              event: 'account_denied',
              user: u,
              meta: { id: account_application.id }
            )
          end
        elsif data.status == MANUAL_REVIEW
          account_application.users.map do |u|
            unless account_application.created_at > 5.minutes.ago # this re-triggers for syncing
              AnalyticsEvent.create(
                pfm_identity: u.reportable_identity,
                name: 'application-submitted',
                data: { response: 'other' },
                source: 'ruby',
                target: 'mixpanel'
              )
            end
          end
        end

        if data.account_id.present? && account_application.account.nil?
          if ::Account.not_demo.where(id: data.account_id).exists?
            return account_application
          end
          acc =
            Account.new.create_from_id(
              id: data.account_id, account_application: account_application
            )
          return account_application unless acc && acc.persisted?
          account_application.update(account_id: acc.id)
          ActivityEvent.create(
            user:
              account_application.users.first.relationships.active.last
                .primary_user,
            event: 'partner_claimed',
            meta: { async: true }
          )
          account_application.users.map do |u|
            ActivityEvent.create(
              event: Activity::Accounts::Approved::EVENT,
              user: u,
              meta: { async: true }
            )
          end
        end
      end
      account_application
    end

    def retrieve
      response =
        client.get(resource: RESOURCE + "/#{account_application.tp_id}")
      if response.success?
        response.data
      else
        Raven.capture_message(
          "Account Application #{
            account_application.tp_id
          } could not be retrieved from TP",
          extra: { account_application_id: account_application.id }
        )
        return OpenStruct.new
      end
    end

    def submit
      return nil unless user && !account_application
      return nil unless user.tp_id.present? && partner.tp_id.present?

      @account_application =
        AccountApplication.create(
          user_ids: [user.id, partner.id].compact,
          status: 'pending',
          product: PRODUCT
        )

      response =
        client.post(
          resource: RESOURCE,
          data: {
            primary_person_application_id: user.tp_id,
            product: PRODUCT,
            person_applications: [
              { id: user.tp_id, roles: %w[owner signer] },
              { id: partner.tp_id, roles: %w[owner signer] }
            ]
          }
        )

      if response.success?
        @account_application.update(
          response: response.status,
          status: response.data.status,
          tp_id: response.data.id
        )
        account_application.users.map(&:profile).map(&:scrub_sensitive_data)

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
        else
          if account_application.persisted?
            AccountApplications::SubmissionJob.perform_later(
              id: account_application.id
            )
          end
        end
        account_application
      else
        raise ::Treasury::Errors::AccountApplicationError.new(response.errors)
      end
    end
  end
end
