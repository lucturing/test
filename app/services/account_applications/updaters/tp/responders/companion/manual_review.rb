module AccountApplications
  module Updaters
    module Tp
      module Responders
        module Companion
          class ManualReview
            attr_reader :account_application, :data
            attr_accessor :account

            delegate :vault_client, to: :account_application

            def initialize(account_application:, data:)
              @account_application = account_application
              @data = data
            end

            def process
              return unless data.status == Treasury::Utils::MANUAL_REVIEW

              account_application.update(
                status: data.status,
                original_status: Treasury::Utils::MANUAL_REVIEW
              )

              unless account_application.manual_review_mailers_sent_at.present?
                account_application.person_applications.map do |pa|
                  PersonApplications::KycJob.perform_later(id: pa.id)
                end
              end
              ::Kyc::NotifierJob
                .set(wait_until: 2.minutes.from_now)
                .perform_later(account_application_id: account_application.id)
            end
          end
        end
      end
    end
  end
end
