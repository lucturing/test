module AccountApplications
  class Updater
    attr_reader :account_application
    attr_accessor :account

    delegate :vault_client, to: :account_application

    def initialize(account_application:)
      @account_application = account_application
    end

    ###########################################################################
    # #process will be called multiple times in the lifecycle during
    # application submission, polling, and status updates. Ensure idempotentcy.
    ###########################################################################
    def process
      return nil unless account_application && account_application.tp_id

      handle_success if response.success?
    end

    def response
      @response ||= account_application.tp_response
    end

    def store_original_status
      unless response.data&.status.in?(AccountApplication::ORIGINAL_STATUS_OPTS)
        return
      end
      unless account_application.original_status
        account_application.update(original_status: response.data&.status)
      end
    end

    def handle_success
      data = response.data

      unless data&.status
        UpdaterJob.perform_later(id: account_application.id)
        return
      end

      account_application.update(
        kyc_status: data.bankdata&.fetch('kyc_person_status', {}) || {}
      )

      if data.status == Treasury::Utils::REJECTED_STATUS
        account_application.update(status: data.status)
        store_original_status
        handle_rejection
      elsif data.status == Treasury::Utils::MANUAL_REVIEW
        account_application.update(status: data.status)
        store_original_status
        handle_manual_review
      elsif data.account_id
        # dont update status until account is brought online with ownerships and cards
        store_original_status
        handle_approved
      else
        UpdaterJob
          .set(wait_until: 30.seconds.from_now)
          .perform_later(id: account_application.id)
      end
    end

    def handle_rejection
      # if this is running "silently" from the user perspective, alert CX
      if account_application.skip_notifications?
        Canary::Escalations::Email.notify(
          issue_type: 'account application rejected',
          severity: :low,
          to: 'brett@askzeta.com',
          message:
            "An account application was rejected for users #{account_application.users.map(&:email).to_sentence}"
        )
        account_application.update(cx_notified_at: Time.current)
      else
        account_application.users.map do |u|
          event_already_exists =
            ActivityEvent
              .where(event: 'account_denied', user: u)
              .select { |ae| ae.meta['id'] == account_application.id }
              .present?

          next if event_already_exists
          ActivityEvent.create(
            event: 'account_denied',
            user: u,
            meta: {
              id: account_application.id
            }
          )
        end
        unless account_application.final_decisioned_at
          account_application.update(final_decisioned_at: Time.current)
        end
      end
    end

    def handle_manual_review
      unless account_application.created_at < 2.minutes.ago
        account_application.users.map do |u|
          AnalyticsEvent.create(
            user: u,
            pfm_identity: u.reportable_identity,
            name: 'application-submission-update',
            data: {
              response: 'manual-review'
            },
            source: 'ruby',
            target: 'system'
          )
        end
        account_application.person_applications.map do |pa|
          PersonApplications::KycJob.perform_later(id: pa.id)
        end
      end

      # if this is running "silently" from the user perspective, alert CX
      if account_application.skip_notifications? &&
           !account_application.cx_notified_at
        Canary::Escalations::Email.notify(
          issue_type: 'account application manual review',
          severity: :low,
          to: 'brett@askzeta.com',
          message:
            "An account application is in manual review for users #{account_application.users.map(&:email).to_sentence}"
        )

        account_application.update(cx_notified_at: Time.current)
      end
    end

    def handle_approved
      return if Account.not_demo.where(tp_id: response.data.account_id).exists?
      @account = create_account_from_approval

      unless account&.persisted?
        unless Account.not_demo.where(tp_id: response.data.account_id).exists?
          ErrorLog.create(
            data: {
              account_application_id: account_application.id
            },
            location: self.class.name,
            message: 'Account could not be created.',
            source: account_application
          )
        end
        return false
      end

      # account_application.person_applications.each do |pa|
      #   Alloy::OfacEnrollmentJob.perform_later(person_application_id: pa.id)
      # end

      account_application.users.each do |user|
        next unless user.monitoring_enrollment.enrolled_at.nil?
        pa = account_application.person_applications.find_by(id: user.id)
        Alloy::OfacEnrollmentJob.perform_later(person_application_id: pa.id)

        MonitoringEnrollment.find_or_create_by!(
          user: user,
          monitor_type: 'ofac',
          client: 'tp'
        )
      end

      account_application.update(account_id: account.id)
      Pods::Assigner.new(account: account).process
      account_application.users.map do |user|
        Fraud::SubmitOnboardingDataJob.perform_later(user_id: user.id)
        Accounts::OwnerAssigner.new(account: account, user: user).process
      end

      Teams::AccountApplicationHandler.new(account_application, account).assign!

      account.issue_cards if should_instant_issue_cards?
      account.issue_virtual_cards

      carry_over_bill_reserve(account) if account.migrated_from.present?
      HiddenTemple::Account.new(account: @account).upsert
      perform_post_approval_tasks
      unless account_application.skip_notifications?
        account_application.users.map do |user|
          Notifications::Event.instrument(
            Notifications::Event::ACCOUNT_APPROVED,
            account_id: account.id,
            user_id: user.id
          )
        end
        AccountApplications::ApprovedMailerJob
          .set(wait_until: 30.minutes.from_now)
          .perform_later(id: account.id)
      end

      params = { status: Treasury::Utils::APPROVED_STATUS }
      unless account_application.final_decisioned_at
        params[:final_decisioned_at] = Time.current
      end

      # This must be done last to not prematurely advance approval signals
      account_application.update(params)

      account.users.map do |user|
        Notifications::Event.instrument(
          Notifications::Event::FRAUD_DATA_UPDATE,
          user_id: user.id
        )
      end
      account
    end

    def create_account_from_approval
      return @account if @account
      account_data =
        vault_client.account_api.get(id: response.data.account_id)&.data
      return nil unless account_data&.id

      # bomb out if the account already exists
      return nil if Account.find_by(tp_id: account_data.id)

      begin
        @account =
          account_application.create_account(
            tp_id: account_data.id,
            mask: account_data.account_number.to_s.split('').last(4).join(''),
            last_available_balance: account_data.available_balance || 0,
            name: account_data.name,
            tp_funded: account_data.funded,
            tp_locked: account_data.locked,
            tp_type: account_data.account_type,
            status: account_data.status,
            initially_funded_at: nil,
            bank_client: account_application.bank_client,
            bank: Bank.find_by(bank_client: account_application.bank_client),
            account_type: account_application.account_type
          )
        @account.set_routing_number(account_data.routing_number)
        @account.set_account_number(account_data.account_number)
        @account
      rescue ActiveRecord::RecordNotUnique # its already in flight
        return nil
      end
    end

    def carry_over_bill_reserve(account)
      old_account = account.migrated_from
      account.update_bill_reserve_window(
        days: old_account.bill_reserve_window_days
      )
    end

    # TODO: Move this to an async job. These aren't time-sensitive
    def perform_post_approval_tasks
      track_product_test_events
      convert_referrals
      Referrals::CreateAccountLinks.new(account: account).process
    end

    def convert_referrals
      # TODO: Once we support multiple conversion/full conversion triggers, scope to
      # only ReferralLogs w/"account_approved" as payout or conversion trigger, and
      # use correct method (convert vs convert_full)
      most_recent_log =
        ReferralLog.for_referred(user_ids: [account.primary_user.id]).first
      return unless most_recent_log.present?
      Referrals::Conversion.new(
        user: most_recent_log.referred_user,
        account: account
      ).convert
    end

    def track_product_test_events
      manual_review =
        account_application.original_status == Treasury::Utils::MANUAL_REVIEW
      signup_flow =
        AnalyticsProfile
          .where.not(signup_flow: 'primary')
          .find_by(user: account_application.users)
          &.signup_flow
      user = account_application.users.first
      ProductTests::EventTracker.new(
        event: 'account-approved',
        user: user.reload,
        data: {
          manual_review: manual_review,
          signup_flow: signup_flow
        }
      ).process
    end

    def should_instant_issue_cards?
      # TODO: Once Funding Flow v6 is live, FUNDING_FLOW_V5_5 check can be removed within a day
      account_application.automatically_issue_cards? ||
        account.reload.product_test_participant?(
          test_name: ProductTests::Name::FUNDING_FLOW_V5_5,
          variant: 'test_b'
        )
    end
  end
end
