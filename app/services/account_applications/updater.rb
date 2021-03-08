module AccountApplications
  class Updater
    attr_reader :account_application, :response, :account

    def initialize(account_application:)
      @account_application = account_application
    end

    ###########################################################################
    # #process will be called multiple times in the lifecycle during
    # application submission, polling, and status updates. Ensure idempotentcy.
    ###########################################################################
    def process
      return nil unless account_application && account_application.tp_id

      @response = Treasury::Apply.new.retrieve(id: account_application.tp_id)

      handle_success if response.success?
    end

    def handle_success
      data = response.data

      unless data&.status
        UpdaterJob.set(wait_until: 2.seconds.from_now).perform_later(
          id: account_application.id
        )
      end

      account_application.update(
        status: data.status, kyc_status: (data.bankdata || {})['kyc_status']
      )

      if data.status == Treasury::Apply::REJECTED_STATUS
        handle_rejection
      elsif data.status == Treasury::Apply::MANUAL_REVIEW
        handle_manual_review
      elsif data.account_id
        handle_approved
      else
        UpdaterJob.set(wait_until: 2.seconds.from_now).perform_later(
          id: account_application.id
        )
      end
    end

    def handle_rejection
      account_application.users.map do |u|
        event_already_exists =
          ActivityEvent.where(event: 'account_denied', user: u).select do |ae|
            ae.meta['id'] == account_application.id
          end.present?

        next if event_already_exists
        ActivityEvent.create(
          event: 'account_denied', user: u, meta: { id: account_application.id }
        )
      end
    end

    def handle_manual_review
      unless account_application.created_at < 2.minutes.ago
        account_application.users.map do |u|
          AnalyticsEvent.create(
            user: u,
            pfm_identity: u.reportable_identity,
            name: 'application-submission-update',
            data: { response: 'manual-review' },
            source: 'ruby',
            target: 'system'
          )
        end
      end
      UpdaterJob.set(wait_until: 1.hour.from_now).perform_later(
        id: account_application.id
      )
    end

    def handle_approved
      return if Account.not_demo.where(tp_id: response.data.account_id).exists?

      @account =
        Treasury::Account.new.create_from_id(
          id: response.data.account_id, account_application: account_application
        )

      return false unless account&.persisted?
      account_application.update(account_id: account.id)
      notify_of_approval
    end

    def notify_of_approval
      primary_user = account.users.find_by(user_type: 'primary')

      user_has_been_notified =
        ActivityEvent.exists?(
          user: primary_user, event: Activity::Users::PartnerClaimed::EVENT
        )
      unless user_has_been_notified
        ActivityEvent.create(
          user: primary_user,
          event: Activity::Users::PartnerClaimed::EVENT,
          meta: { async: true }
        )
      end

      account_application.users.map do |u|
        approval_was_notified =
          ActivityEvent.exists?(
            user: u, event: Activity::Accounts::Approved::EVENT
          )
        next if approval_was_notified
        ActivityEvent.create(
          event: Activity::Accounts::Approved::EVENT,
          user: u,
          meta: { async: true }
        )
      end
    end
  end
end
