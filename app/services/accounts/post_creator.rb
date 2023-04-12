module Accounts
  class PostCreator
    attr_reader :account

    delegate :account_application, to: :account

    def initialize(account:)
      @account = account
    end

    def process
      account.users.map do |user|
        Notifications::Event.instrument(
          Notifications::Event::FRAUD_DATA_UPDATE,
          user_id: user.id
        )
      end
      enroll_in_monitoring
      track_product_test_events
      convert_referrals
      Referrals::CreateAccountLinks.new(account: account).process
    end

    def enroll_in_monitoring
      account_application.person_applications.each do |pa|
        PersonApplications::OfacEnrollmentJob.perform_later(
          person_application_id: pa.id
        )
      end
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
  end
end
