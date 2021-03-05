module AccountApplications
  class Updater
    attr_reader :account_application, :response, :account

    def initialize(account_application:)
      @account_application = account_application
    end

    ########################################################################################
    # #process will be called multiple times in the lifecycle during application submission,
    # polling, and status updates. Make sure it doesnt over-notify, and is idempotent
    ########################################################################################
    def process
      return nil unless account_application && account_application.tp_id

      @response = Treasury::Apply.new.retrieve(id: account_application.tp_id)

      handle_success if response.success?
    end

    def handle_success
      data = response.data

      return false unless data&.status

      account_application.update(
        status: data.status, kyc_status: (data.bankdata || {})['kyc_status']
      )

      if data.status == Treasury::Apply::REJECTED_STATUS
        handle_rejection
      elsif data.status == Treasury::Apply::MANUAL_REVIEW
        handle_manual_review
      elsif data.account_id &&
            !Account.not_demo.where(tp_id: data.account_id).exists?
        handle_approved
      elsif data.status.in?(%w[unsubmitted submitted processing])
        UpdaterJob.set(wait_until: 2.seconds.from_now).perform_later(
          id: account_application.id
        )
      end
    end

    def handle_rejection
      account_application.users.map do |u|
        if ActivityEvent.where(event: 'account_denied', user: u).select do |ae|
             ae.meta['id'] == account_application.id
           end.present?
          next
        end
        ActivityEvent.create(
          event: 'account_denied', user: u, meta: { id: account_application.id }
        )
      end
    end

    def handle_manual_review
      account_application.users.map do |u|
        AnalyticsEvent.create(
          pfm_identity: u.reportable_identity,
          name: 'application-submitted',
          data: { response: 'manual-review' },
          source: 'ruby',
          target: 'mixpanel'
        )
      end
      UpdaterJob.set(wait_until: 1.hour.from_now).perform_later(
        id: account_application.id
      )
    end

    def handle_approved
      @account =
        Treasury::Account.new.create_from_id(
          id: response.data.account_id, account_application: account_application
        )
      return false unless account&.persisted?
      account_application.update(account_id: account.id)
      primary_user =
        account_application.users.first.relationships.active.last.primary_user

      unless ActivityEvent.exists?(
               user: primary_user, event: Activity::Users::PartnerClaimed::EVENT
             )
        ActivityEvent.create(
          user: primary_user,
          event: Activity::Users::PartnerClaimed::EVENT,
          meta: { async: true }
        )
      end

      account_application.users.map do |u|
        unless ActivityEvent.exists?(
                 user: primary_user, event: Activity::Accounts::Approved::EVENT
               )
          ActivityEvent.create(
            event: Activity::Accounts::Approved::EVENT,
            user: u,
            meta: { async: true }
          )
        end
      end
    end
  end
end
